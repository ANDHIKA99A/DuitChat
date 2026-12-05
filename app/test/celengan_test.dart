import 'package:duitchat/celengan/celengan_page.dart';
import 'package:duitchat/chat/parser.dart';
import 'package:duitchat/chat/pengendali_chat.dart';
import 'package:duitchat/data/info_celengan.dart';
import 'package:duitchat/data/model.dart';
import 'package:duitchat/data/toko_keuangan.dart';
import 'package:duitchat/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'repo_palsu.dart';

final jam = DateTime(2026, 12, 5, 10);
final hari = DateTime(2026, 12, 5);

Celengan hp({String id = 'c-hp', String nama = 'HP baru', DateTime? mulai}) => Celengan(
      id: id,
      nama: nama,
      target: 100000,
      harian: 20000,
      mulai: mulai ?? DateTime(2026, 12, 3),
      dibuat: DateTime(2026, 12, 3),
    );

Setoran setor(String id, DateTime t, int n, {String c = 'c-hp', String dompet = 'w-cash'}) =>
    Setoran(id: id, celenganId: c, dompetId: dompet, tanggal: t, nominal: n, dibuat: t);

Future<(PengendaliChat, TokoKeuangan, RepoPalsu)> siapkan(RepoPalsu r) async {
  final toko = TokoKeuangan(r);
  await toko.muat();
  final chat = PengendaliChat(toko, jam: () => jam);
  await chat.muat();
  return (chat, toko, r);
}

ParserChat parser(List<Dompet> dompet) =>
    ParserChat(
      kategori: const [makan, lainK, gaji, lainM],
      kataKunci: kamusBawaan,
      dompet: dompet,
      dompetDefaultId: 'w-cash',
      acuan: jam,
    );

void main() {
  group('Info celengan', () {
    test('jumlah hari, tanggal akhir, dan status tiap tanggal', () {
      final c = hp();
      expect(c.jumlahHari, 5);
      expect(c.sampai, DateTime(2026, 12, 7));
      final i = InfoCelengan.hitung(c, [
        setor('s1', DateTime(2026, 12, 3), 20000),
        setor('s2', DateTime(2026, 12, 5), 5000),
        setor('s3', DateTime(2026, 12, 5), 5000),
      ], acuan: hari);
      expect(i.total, 30000);
      expect(i.persen, 30);
      expect(i.status(DateTime(2026, 12, 2)), StatusTanggal.luar);
      expect(i.status(DateTime(2026, 12, 3)), StatusTanggal.tercoret);
      expect(i.status(DateTime(2026, 12, 4)), StatusTanggal.terlewat);
      expect(i.status(DateTime(2026, 12, 5)), StatusTanggal.sebagian);
      expect(i.status(DateTime(2026, 12, 6)), StatusTanggal.nanti);
      expect(i.kurangHariIni, 10000);
      expect(i.sisaHari, 3);
      expect(i.hitungTanggal(), (tercoret: 1, terlewat: 1));
    });

    test('target harian tidak habis dibagi tetap dibulatkan ke atas', () {
      final c = Celengan(id: 'x', nama: 'x', target: 1500000, harian: 20000, mulai: hari, dibuat: hari);
      expect(c.jumlahHari, 75);
      final c2 = Celengan(id: 'x', nama: 'x', target: 100000, harian: 30000, mulai: hari, dibuat: hari);
      expect(c2.jumlahHari, 4);
    });
  });

  group('Saldo dompet', () {
    test('setoran mengurangi saldo dompet, hapus target mengembalikannya', () async {
      final r = RepoPalsu([])..celengan = [hp()];
      final toko = TokoKeuangan(r);
      await toko.muat();
      expect(toko.saldoDompet('w-cash'), 100000);

      await toko.tambahSetoran(celenganId: 'c-hp', dompetId: 'w-cash', nominal: 20000, tanggal: hari);
      expect(toko.saldoDompet('w-cash'), 80000);
      expect(toko.totalDiCelengan, 20000);
      expect(toko.pemakaianDompet('w-cash'), 1);
      // Bukan pengeluaran.
      expect(toko.ringkasBulan(hari).keluar, 0);

      await toko.hapusCelengan('c-hp');
      expect(toko.saldoDompet('w-cash'), 100000);
      expect(toko.totalDiCelengan, 0);
    });

    test('setoran ditolak kalau saldo kurang atau melebihi sisa target', () async {
      final r = RepoPalsu([])..celengan = [hp()];
      final toko = TokoKeuangan(r);
      await toko.muat();
      final c = toko.celengan.single;
      expect(toko.alasanTolakSetoran(c, 'w-bca', 10000, acuan: hari), contains('Saldo BCA cuma Rp0'));
      expect(toko.alasanTolakSetoran(c, 'w-cash', 150000, acuan: hari), contains('tinggal Rp100.000'));
      expect(toko.alasanTolakSetoran(c, 'w-cash', 20000, acuan: hari), isNull);
    });
  });

  group('Parser nabung', () {
    test('nominal, dompet, dan tanggal terbaca', () {
      final j = parser([cash, bca]).jawab('kemarin nabung 15rb pakai bca');
      expect(j, isA<JawabanNabung>());
      j as JawabanNabung;
      expect(j.nominal, 15000);
      expect(j.dompetId, 'w-bca');
      expect(j.tanggal, DateTime(2026, 12, 4));
    });

    test('tanpa nominal ditanya, setor tunai bukan celengan, tambah ke celengan masuk celengan', () {
      final p = parser([cash, bca]);
      expect((p.jawab('nabung') as JawabanTeks).teks, contains('Mau nabung berapa'));
      expect(p.jawab('setor tunai 100k ke bca'), isNot(isA<JawabanNabung>()));
      expect(p.jawab('tambah 10k ke celengan'), isA<JawabanNabung>());
    });
  });

  group('Chat nabung', () {
    test('belum ada target: diminta membuat dulu', () async {
      final (chat, _, r) = await siapkan(RepoPalsu([]));
      await chat.kirim('nabung 10k');
      expect(chat.pesan.last.isi, contains('belum punya target'));
      expect(r.setoran, isEmpty);
    });

    test('satu target: langsung disetor, tanggal tercoret, ada tombol kalender', () async {
      final (chat, toko, r) = await siapkan(RepoPalsu([])..celengan = [hp()]);
      await chat.kirim('nabung 20k');
      expect(r.setoran.single.nominal, 20000);
      expect(r.setoran.single.dompetId, 'w-cash');
      expect(chat.pesan.last.isi, contains('Tanggal 5 sudah tercoret'));
      expect(chat.pesan.last.payload, {'jenis': JenisPayload.celengan, 'id': 'c-hp'});
      expect(toko.saldoDompet('w-cash'), 80000);
    });

    test('saldo dompet kurang: ditolak dengan alasan', () async {
      final (chat, _, r) = await siapkan(RepoPalsu([])..celengan = [hp()]);
      await chat.kirim('nabung 10k pakai bca');
      expect(r.setoran, isEmpty);
      expect(chat.pesan.last.isi, contains('Saldo BCA cuma Rp0'));
    });

    test('dua target: ditanya yang mana, lalu nama target dipakai', () async {
      final r = RepoPalsu([])..celengan = [hp(), hp(id: 'c-lap', nama: 'Laptop')];
      final (chat, _, _) = await siapkan(r);
      await chat.kirim('nabung 10k');
      expect(chat.pesan.last.isi, contains('target yang mana'));
      expect(r.setoran, isEmpty);

      await chat.kirim('nabung 10k laptop');
      expect(r.setoran.single.celenganId, 'c-lap');
    });
  });

  group('Halaman celengan', () {
    testWidgets('buat target, buka kalender, lalu setor hari ini', (t) async {
      final r = RepoPalsu([]);
      final toko = TokoKeuangan(r);
      await toko.muat();
      await t.pumpWidget(MaterialApp(theme: temaDuitChat(), home: Scaffold(body: CelenganPage(toko: toko))));

      await t.tap(find.text('Buat target pertama'));
      await t.pumpAndSettle();
      await t.enterText(find.widgetWithText(TextFormField, 'Nama target'), 'Sepeda');
      await t.enterText(find.widgetWithText(TextFormField, 'Total target'), '60000');
      await t.enterText(find.widgetWithText(TextFormField, 'Nabung per hari'), '20000');
      await t.pump();
      expect(find.textContaining('Selesai dalam 3 hari'), findsOneWidget);
      await t.tap(find.text('Buat target'));
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();

      expect(r.celengan.single.nama, 'Sepeda');
      expect(find.text('Sepeda'), findsOneWidget);

      await t.tap(find.text('Sepeda'));
      await t.pumpAndSettle();
      expect(find.text('Celengan'), findsOneWidget);
      final detail = find.descendant(of: find.byType(DetailCelenganPage), matching: find.byType(Scrollable)).first;

      await t.scrollUntilVisible(find.text('Setor hari ini'), 200, scrollable: detail);
      await t.ensureVisible(find.text('Setor hari ini'));
      await t.pumpAndSettle();
      await t.tap(find.text('Setor hari ini'));
      await t.pumpAndSettle();
      // Nominal sudah terisi sesuai target harian, dompet bawaan Cash.
      await t.ensureVisible(find.widgetWithText(FilledButton, 'Setor'));
      await t.tap(find.widgetWithText(FilledButton, 'Setor'));
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();

      expect(r.setoran.single.nominal, 20000);
      expect(find.textContaining('tercoret'), findsWidgets);
      await t.scrollUntilVisible(find.text('Tambah setoran hari ini'), 200, scrollable: detail);
    });
  });
}
