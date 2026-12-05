import 'package:duitchat/data/model.dart';
import 'package:duitchat/data/repo_keuangan.dart';
import 'package:duitchat/data/toko_keuangan.dart';
import 'package:duitchat/theme.dart';
import 'package:duitchat/transaksi/form_transaksi.dart';
import 'package:duitchat/transaksi/periode.dart';
import 'package:duitchat/transaksi/transaksi_page.dart';
import 'package:duitchat/util/format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _makan = Kategori(id: 'k-makan', nama: 'Makan & Minum', jenis: Jenis.keluar, ikon: 'makan', warna: Color(0xFFB4461A), urutan: 1);
const _transport = Kategori(id: 'k-trans', nama: 'Transport', jenis: Jenis.keluar, ikon: 'transport', warna: Color(0xFF1D4ED8), urutan: 4);
const _gaji = Kategori(id: 'k-gaji', nama: 'Gaji', jenis: Jenis.masuk, ikon: 'gaji', warna: Color(0xFF4A7642), urutan: 11);
const _cash = Dompet(id: 'w-cash', nama: 'Cash', tipe: 'tunai', saldoAwal: 100000);
const _bca = Dompet(id: 'w-bca', nama: 'BCA', tipe: 'bank', saldoAwal: 0);

Transaksi tx(String id, Jenis j, int n, String kat, String dompet, DateTime tgl, [String desk = '']) => Transaksi(
      id: id,
      jenis: j,
      nominal: n,
      kategoriId: kat,
      dompetId: dompet,
      deskripsi: desk,
      tanggal: tgl,
      sumber: 'manual',
      dibuat: tgl,
    );

/// Repo palsu di memori: tidak menghubungi Supabase.
class RepoPalsu implements RepoKeuangan {
  RepoPalsu(this.data);

  List<Transaksi> data;
  final dihapus = <String>{};
  final ditambah = <DraftTransaksi>[];
  bool gagal = false;

  @override
  Future<String> ambilNama() async => 'Dika';
  @override
  Future<List<Kategori>> ambilKategori() async => [_makan, _transport, _gaji];
  @override
  Future<List<Dompet>> ambilDompet() async => [_cash, _bca];
  @override
  Future<List<Transaksi>> ambilTransaksi() async => data.where((t) => !dihapus.contains(t.id)).toList();

  @override
  Future<void> tambah(DraftTransaksi d) async {
    if (gagal) throw Exception('offline');
    ditambah.add(d);
    data = [
      tx('baru${ditambah.length}', d.jenis, d.nominal, d.kategoriId, d.dompetId, d.tanggal, d.deskripsi),
      ...data,
    ];
  }

  @override
  Future<void> ubah(String id, DraftTransaksi d) async {
    data = [
      for (final t in data) t.id == id ? tx(id, d.jenis, d.nominal, d.kategoriId, d.dompetId, d.tanggal, d.deskripsi) : t,
    ];
  }

  @override
  Future<void> hapus(String id) async => dihapus.add(id);
  @override
  Future<void> batalHapus(String id) async => dihapus.remove(id);
}

void main() {
  group('Format', () {
    test('angka ribuan dan baca nominal', () {
      expect(angkaRibuan(1500000), '1.500.000');
      expect(angkaRibuan(999), '999');
      expect(bacaNominal('25.000'), 25000);
      expect(bacaNominal(''), isNull);
    });

    test('FormatRibuan menambah titik dan membuang nol di depan', () {
      const f = FormatRibuan();
      TextEditingValue ketik(String s) =>
          f.formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: s, selection: TextSelection.collapsed(offset: s.length)));
      expect(ketik('25000').text, '25.000');
      expect(ketik('0012').text, '12');
      expect(ketik('abc').text, '');
    });

    test('tanggal relatif', () {
      final acuan = DateTime(2026, 12, 5);
      expect(tanggalRelatif(DateTime(2026, 12, 5), acuan: acuan), 'Hari ini');
      expect(tanggalRelatif(DateTime(2026, 12, 4), acuan: acuan), 'Kemarin');
      expect(tanggalRelatif(DateTime(2026, 12, 1), acuan: acuan), 'Sel, 1 Des');
      expect(tanggalRelatif(DateTime(2025, 12, 1), acuan: acuan), 'Sen, 1 Des 2025');
      expect(tanggalPanjang(DateTime(2026, 12, 5)), 'Sabtu, 5 Desember 2026');
    });
  });

  group('Periode', () {
    test('minggu ini dari Senin sampai Minggu', () {
      final r = Periode.mingguIni.rentang(DateTime(2026, 12, 2))!; // Rabu
      expect(r.mulai, DateTime(2026, 11, 30));
      expect(r.akhir, DateTime(2026, 12, 6));
    });

    test('bulan lalu dari Januari adalah Desember tahun sebelumnya', () {
      final r = Periode.bulanLalu.rentang(DateTime(2027, 1, 15))!;
      expect(r.mulai, DateTime(2026, 12, 1));
      expect(r.akhir, DateTime(2026, 12, 31));
    });

    test('semua waktu memuat tanggal apa pun', () {
      expect(Periode.semua.memuat(DateTime(2001, 1, 1), DateTime(2026, 12, 5)), isTrue);
    });
  });

  group('Toko', () {
    test('saldo dompet = saldo awal + masuk − keluar, dan bisa dibatalkan setelah hapus', () async {
      final h = hariIni();
      final repo = RepoPalsu([
        tx('a', Jenis.keluar, 18000, 'k-makan', 'w-cash', h, 'Kopi'),
        tx('b', Jenis.masuk, 50000, 'k-gaji', 'w-cash', h),
        tx('c', Jenis.keluar, 20000, 'k-trans', 'w-bca', h),
      ]);
      final toko = TokoKeuangan(repo);
      await toko.muat();
      expect(toko.status, StatusMuat.siap);
      expect(toko.saldoDompet('w-cash'), 132000);
      expect(toko.saldoDompet('w-bca'), -20000);
      expect(toko.totalSaldo, 112000);
      expect(toko.ringkasBulan(h), (masuk: 50000, keluar: 38000));

      await toko.hapus('a');
      expect(toko.saldoDompet('w-cash'), 150000);
      await toko.batalHapus('a');
      expect(toko.saldoDompet('w-cash'), 132000);
    });

    test('kategori yang sering dipakai muncul di depan', () async {
      final h = hariIni();
      final toko = TokoKeuangan(RepoPalsu([
        tx('a', Jenis.keluar, 1000, 'k-trans', 'w-cash', h),
        tx('b', Jenis.keluar, 1000, 'k-trans', 'w-cash', h),
      ]));
      await toko.muat();
      expect(toko.kategoriFavorit(Jenis.keluar).first.id, 'k-trans');
      expect(toko.judul(toko.transaksi.first), 'Transport'); // catatan kosong -> nama kategori
    });
  });

  group('Halaman Transaksi', () {
    Future<TokoKeuangan> pasang(WidgetTester t, RepoPalsu repo) async {
      final toko = TokoKeuangan(repo);
      await toko.muat();
      var jenis = Jenis.keluar;
      await t.pumpWidget(MaterialApp(
        theme: temaDuitChat(),
        home: StatefulBuilder(
          builder: (c, set) => Scaffold(
            body: TransaksiPage(toko: toko, jenis: jenis, onGantiJenis: (j) => set(() => jenis = j)),
          ),
        ),
      ));
      return toko;
    }

    testWidgets('tab dan pencarian menyaring daftar, total ikut berubah', (t) async {
      final h = hariIni();
      await pasang(t, RepoPalsu([
        tx('a', Jenis.keluar, 18000, 'k-makan', 'w-cash', h, 'Kopi susu'),
        tx('b', Jenis.keluar, 20000, 'k-trans', 'w-cash', h, 'Ojek'),
        tx('c', Jenis.masuk, 4500000, 'k-gaji', 'w-bca', h, 'Gajian'),
      ]));
      expect(find.text('Kopi susu'), findsOneWidget);
      expect(find.text('Ojek'), findsOneWidget);
      expect(find.text('Gajian'), findsNothing);
      expect(find.text('Rp38.000'), findsWidgets);

      await t.enterText(find.byType(TextField), 'kopi');
      await t.pump();
      expect(find.text('Ojek'), findsNothing);
      expect(find.text('Rp18.000'), findsWidgets);

      await t.tap(find.text('Pemasukan'));
      await t.pump();
      expect(find.text('Gajian'), findsNothing); // masih tersaring kata "kopi"
      expect(find.text('Tidak ada yang cocok'), findsOneWidget);
      await t.tap(find.text('Hapus filter'));
      await t.pump();
      expect(find.text('Gajian'), findsOneWidget);
    });

    testWidgets('belum ada transaksi menampilkan ajakan mencatat', (t) async {
      await pasang(t, RepoPalsu([]));
      expect(find.text('Belum ada pengeluaran'), findsOneWidget);
      expect(find.text('Catat pengeluaran'), findsOneWidget);
    });
  });

  group('Form catat', () {
    Future<(TokoKeuangan, RepoPalsu)> bukaForm(WidgetTester t) async {
      await t.binding.setSurfaceSize(const Size(420, 1000));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final repo = RepoPalsu([]);
      final toko = TokoKeuangan(repo);
      await toko.muat();
      await t.pumpWidget(MaterialApp(
        theme: temaDuitChat(),
        home: Scaffold(
          body: Builder(
            builder: (c) => TextButton(onPressed: () => bukaFormTransaksi(c, toko), child: const Text('buka')),
          ),
        ),
      ));
      await t.tap(find.text('buka'));
      await t.pumpAndSettle();
      expect(find.byType(FormTransaksi), findsOneWidget);
      return (toko, repo);
    }

    testWidgets('nominal dan kategori wajib, lalu tersimpan', (t) async {
      final (toko, repo) = await bukaForm(t);
      await t.tap(find.text('Simpan transaksi'));
      await t.pump();
      expect(find.text('Isi nominal lebih dari 0.'), findsOneWidget);
      expect(find.text('Pilih kategori.'), findsOneWidget);
      expect(repo.ditambah, isEmpty);

      await t.enterText(find.widgetWithText(TextFormField, 'Nominal'), '25000');
      await t.pump();
      expect(find.text('25.000'), findsOneWidget);
      await t.tap(find.text('Transport'));
      await t.enterText(find.widgetWithText(TextFormField, 'Catatan (opsional)'), 'Ojek ke kampus');
      await t.tap(find.text('Simpan transaksi'));
      await t.pumpAndSettle();

      expect(repo.ditambah, hasLength(1));
      final d = repo.ditambah.single;
      expect((d.jenis, d.nominal, d.kategoriId, d.dompetId, d.deskripsi), (Jenis.keluar, 25000, 'k-trans', 'w-cash', 'Ojek ke kampus'));
      expect(d.tanggal, hariIni());
      expect(toko.saldoDompet('w-cash'), 75000);
      expect(find.byType(FormTransaksi), findsNothing); // form tertutup
      expect(find.text('Transaksi dicatat.'), findsOneWidget);
    });

    testWidgets('gagal menyimpan menampilkan pesan, data tidak hilang', (t) async {
      final (_, repo) = await bukaForm(t);
      repo.gagal = true;
      await t.enterText(find.widgetWithText(TextFormField, 'Nominal'), '5000');
      await t.tap(find.text('Makan & Minum'));
      await t.tap(find.text('Simpan transaksi'));
      await t.pumpAndSettle();
      expect(find.textContaining('Gagal menyimpan'), findsOneWidget);
      expect(find.text('5.000'), findsOneWidget);
    });

    testWidgets('ganti ke Pemasukan menampilkan kategori pemasukan saja', (t) async {
      await bukaForm(t);
      await t.tap(find.text('Transport'));
      await t.tap(find.text('Pemasukan'));
      await t.pump();
      expect(find.text('Gaji'), findsOneWidget);
      expect(find.text('Transport'), findsNothing);
    });
  });
}
