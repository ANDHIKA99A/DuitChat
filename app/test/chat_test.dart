import 'package:duitchat/chat/chat_page.dart';
import 'package:duitchat/chat/pengendali_chat.dart';
import 'package:duitchat/data/model.dart';
import 'package:duitchat/data/toko_keuangan.dart';
import 'package:duitchat/dompet/form_dompet.dart';
import 'package:duitchat/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'repo_palsu.dart';

final jam = DateTime(2026, 12, 5, 10);

Future<(PengendaliChat, TokoKeuangan, RepoPalsu)> siapkan({RepoPalsu? repo}) async {
  final r = repo ?? RepoPalsu([]);
  final toko = TokoKeuangan(r);
  await toko.muat();
  final chat = PengendaliChat(toko, jam: () => jam);
  await chat.muat();
  return (chat, toko, r);
}

void main() {
  group('Pengendali chat', () {
    test('kirim kalimat jadi kartu, simpan satu, batal satu, lalu diringkas', () async {
      final (chat, toko, repo) = await siapkan();
      await chat.kirim('kopi 18k, bensin 50k');
      expect(chat.pesan.map((p) => p.peran), [Peran.user, Peran.bot]);
      final kartu = chat.pesan.last;
      final draf = PengendaliChat.drafDari(kartu);
      expect(draf.map((d) => (d.nominal, d.kategoriId)), [(18000, 'k-jajan'), (50000, 'k-trans')]);

      await chat.simpanDraf(kartu, draf[0].id);
      expect(repo.sumberTambah, ['chat']);
      expect(toko.saldoDompet('w-cash'), 82000);
      expect(chat.pesan, hasLength(2)); // belum diringkas, masih ada kartu terbuka

      await chat.batalDraf(chat.pesan[1], draf[1].id);
      expect(PengendaliChat.drafDari(chat.pesan[1]).map((d) => d.status), ['tersimpan', 'batal']);
      expect(chat.pesan.last.isi, '1 transaksi tersimpan. Pengeluaran hari ini Rp18.000 dari 1 transaksi.');

      // Menekan Simpan lagi pada kartu yang sudah selesai tidak membuat transaksi ganda.
      await chat.simpanDraf(chat.pesan[1], draf[0].id);
      expect(repo.ditambah, hasLength(1));
    });

    test('kategori yang dikoreksi diingat untuk kalimat berikutnya', () async {
      final (chat, toko, repo) = await siapkan();
      await chat.kirim('sepatu 250k');
      final kartu = chat.pesan.last;
      final d = PengendaliChat.drafDari(kartu).single;
      expect((d.kategoriId, d.takDikenal), ('k-lain-k', true));

      await chat.simpanDraf(kartu, d.id, ubahan: DraftTransaksi(
        jenis: Jenis.keluar,
        nominal: 250000,
        kategoriId: 'k-belanja',
        dompetId: 'w-cash',
        deskripsi: 'Sepatu',
        tanggal: DateTime(2026, 12, 5),
      ));
      expect(repo.kamus.where((k) => k.pribadi).map((k) => (k.kata, k.kategoriId)), [('sepatu', 'k-belanja')]);
      expect(chat.pesan.map((p) => p.isi), contains('Siap, mulai sekarang "sepatu" aku catat sebagai Belanja.'));

      await chat.kirim('sepatu futsal 100k');
      final lagi = PengendaliChat.drafDari(chat.pesan.last).single;
      expect((lagi.kategoriId, lagi.dariKamusPribadi), ('k-belanja', true));
    });

    test('transfer mengubah saldo kedua dompet tanpa jadi pengeluaran', () async {
      final (chat, toko, _) = await siapkan();
      await chat.kirim('transfer 40k dari cash ke bca');
      final kartu = chat.pesan.last;
      expect(kartu.payload!['jenis'], JenisPayload.transfer);
      await chat.simpanTransfer(kartu);
      expect((toko.saldoDompet('w-cash'), toko.saldoDompet('w-bca')), (60000, 40000));
      expect(toko.ringkasBulan(jam).keluar, 0);
      expect(chat.pesan.last.isi, 'Transfer tercatat. Saldo Cash sekarang Rp60.000, BCA Rp40.000.');
    });

    test('isi saldo menambah saldo dompet tanpa jadi pemasukan', () async {
      final (chat, toko, repo) = await siapkan();
      await chat.kirim('tambah 100k ke bca');
      final kartu = chat.pesan.last;
      expect(kartu.isi, 'Aku menemukan 1 isi saldo. Cek dulu ya.');
      await chat.simpanTransfer(kartu);
      expect(repo.transfer.single.isiSaldo, isTrue);
      expect((toko.saldoDompet('w-bca'), toko.saldoDompet('w-cash')), (100000, 100000));
      expect(toko.ringkasBulan(jam).masuk, 0);
      expect(chat.pesan.last.isi,
          'Saldo BCA bertambah Rp100.000, sekarang Rp100.000. Tidak dihitung sebagai pemasukan.');
    });

    test('internet putus: error diteruskan dan tidak ada pesan setengah jadi', () async {
      final (chat, _, repo) = await siapkan();
      repo.gagal = true;
      await expectLater(chat.kirim('kopi 18k'), throwsException);
      expect(chat.pesan, isEmpty);
      expect(chat.mengirim, isFalse);
    });
  });

  group('Layar chat', () {
    testWidgets('sapaan, ketuk contoh, lalu simpan kartu', (t) async {
      await t.binding.setSurfaceSize(const Size(420, 900));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final (chat, _, repo) = await siapkan();
      await t.pumpWidget(MaterialApp(theme: temaDuitChat(), home: Scaffold(body: ChatPage(chat: chat))));
      await t.pump();
      expect(find.text('Halo, aku Jago'), findsOneWidget);

      await t.tap(find.text('gajian 4,5jt'));
      await t.pumpAndSettle();
      expect(find.text('+Rp4.500.000'), findsOneWidget);
      expect(find.text('Gaji'), findsOneWidget);

      await t.tap(find.widgetWithText(FilledButton, 'Simpan'));
      await t.pumpAndSettle();
      expect(find.text('Tercatat'), findsOneWidget);
      expect(repo.ditambah.single.nominal, 4500000);
    });

    testWidgets('mengetik di kotak lalu kirim', (t) async {
      final (chat, _, _) = await siapkan();
      await t.pumpWidget(MaterialApp(theme: temaDuitChat(), home: Scaffold(body: ChatPage(chat: chat))));
      await t.pump();
      await t.enterText(find.byType(TextField), 'halo');
      await t.tap(find.byTooltip('Kirim'));
      await t.pumpAndSettle();
      expect(find.text('halo'), findsOneWidget);
      expect(find.textContaining('Tulis pengeluaran atau pemasukan'), findsOneWidget);
    });
  });

  group('Dompet', () {
    testWidgets('tambah dompet e-wallet dengan saldo awal', (t) async {
      await t.binding.setSurfaceSize(const Size(420, 1000));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final repo = RepoPalsu([]);
      final toko = TokoKeuangan(repo);
      await toko.muat();
      await t.pumpWidget(MaterialApp(
        theme: temaDuitChat(),
        home: Scaffold(
          body: Builder(builder: (c) => TextButton(onPressed: () => bukaFormDompet(c, toko), child: const Text('buka'))),
        ),
      ));
      await t.tap(find.text('buka'));
      await t.pumpAndSettle();

      await t.tap(find.widgetWithText(FilledButton, 'Tambah dompet'));
      await t.pump();
      expect(find.text('Isi nama dompet.'), findsOneWidget);

      await t.enterText(find.widgetWithText(TextFormField, 'Nama dompet'), 'GoPay');
      await t.tap(find.text('E-wallet'));
      await t.enterText(find.widgetWithText(TextFormField, 'Saldo awal'), '50000');
      await t.tap(find.widgetWithText(FilledButton, 'Tambah dompet'));
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();

      final baru = toko.dompet.last;
      expect((baru.nama, baru.tipe, baru.saldoAwal), ('GoPay', 'ewallet', 50000));
      expect(find.text('Dompet GoPay ditambahkan.'), findsOneWidget);
    });

    testWidgets('form dompet menampilkan saldo awal dan bisa isi saldo', (t) async {
      await t.binding.setSurfaceSize(const Size(420, 1000));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final repo = RepoPalsu([]);
      final toko = TokoKeuangan(repo);
      await toko.muat();
      await t.pumpWidget(MaterialApp(
        theme: temaDuitChat(),
        home: Scaffold(
          body: Builder(
              builder: (c) => TextButton(onPressed: () => bukaFormDompet(c, toko, dompet: cash), child: const Text('buka'))),
        ),
      ));
      await t.tap(find.text('buka'));
      await t.pumpAndSettle();
      expect(find.text('Saldo awal yang diisi: Rp100.000'), findsOneWidget);

      await t.tap(find.widgetWithText(OutlinedButton, 'Isi saldo'));
      await t.pumpAndSettle();
      await t.enterText(find.widgetWithText(TextFormField, 'Nominal'), '25000');
      await t.tap(find.widgetWithText(TextButton, 'Isi saldo'));
      await t.pumpAndSettle();

      expect(toko.saldoDompet('w-cash'), 125000);
      expect(find.text('Saldo sekarang Rp125.000'), findsOneWidget);
      expect(find.text('Saldo Cash bertambah Rp25.000.'), findsOneWidget);
      expect(find.text('Isi saldo'), findsWidgets);
    });

    test('dompet yang sudah dipakai terhitung pemakaiannya', () async {
      final toko = TokoKeuangan(RepoPalsu([tx('a', Jenis.keluar, 1000, 'k-makan', 'w-bca', jam)]));
      await toko.muat();
      expect(toko.pemakaianDompet('w-bca'), 1);
      expect(toko.pemakaianDompet('w-cash'), 0);
    });
  });
}
