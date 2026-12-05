import 'package:duitchat/chat/pengendali_chat.dart';
import 'package:duitchat/data/model.dart';
import 'package:duitchat/data/toko_keuangan.dart';
import 'package:duitchat/laporan/laporan.dart';
import 'package:duitchat/laporan/laporan_page.dart';
import 'package:duitchat/laporan/pdf_laporan.dart';
import 'package:duitchat/theme.dart';
import 'package:duitchat/transaksi/periode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'repo_palsu.dart';

/// Sabtu, 5 Desember 2026
final acuan = DateTime(2026, 12, 5, 10);

Future<TokoKeuangan> tokoContoh() async {
  final toko = TokoKeuangan(RepoPalsu([
    tx('a', Jenis.keluar, 60000, 'k-makan', 'w-cash', DateTime(2026, 12, 1)),
    tx('b', Jenis.keluar, 30000, 'k-makan', 'w-cash', DateTime(2026, 12, 4)),
    tx('c', Jenis.keluar, 10000, 'k-trans', 'w-cash', DateTime(2026, 12, 5)),
    tx('d', Jenis.masuk, 4500000, 'k-gaji', 'w-bca', DateTime(2026, 12, 1)),
    tx('e', Jenis.keluar, 99000, 'k-belanja', 'w-cash', DateTime(2026, 11, 20)),
  ]));
  await toko.muat();
  return toko;
}

void main() {
  group('Hitung laporan', () {
    test('bulan ini: total, per kategori urut terbesar, persen, rata-rata harian', () async {
      final l = Laporan.hitung(await tokoContoh(), Periode.bulanIni, acuan);
      expect((l.masuk, l.keluar, l.selisih, l.jumlahTransaksi), (4500000, 100000, 4400000, 4));
      expect(l.perKategoriKeluar.map((b) => (b.kategori.nama, b.total, b.jumlah, b.persen)), [
        ('Makan & Minum', 90000, 2, 90.0),
        ('Transport', 10000, 1, 10.0),
      ]);
      expect(l.hariBerjalan, 5); // 1-5 Desember
      expect(l.rataKeluarPerHari, 20000);
      expect(l.judulPeriode, 'Bulan ini (Desember 2026)');
    });

    test('bulan lalu dan minggu ini memakai rentangnya sendiri', () async {
      final toko = await tokoContoh();
      final lalu = Laporan.hitung(toko, Periode.bulanLalu, acuan);
      expect((lalu.keluar, lalu.hariBerjalan), (99000, 30));
      final minggu = Laporan.hitung(toko, Periode.mingguIni, acuan);
      expect(minggu.judulPeriode, 'Minggu ini (30 Nov - 6 Des 2026)');
      expect(minggu.keluar, 100000);
    });

    test('teks laporan siap dibagikan', () async {
      final teks = Laporan.hitung(await tokoContoh(), Periode.bulanIni, acuan).teks(nama: 'Dika');
      expect(teks, startsWith('Laporan Keuangan DuitChat - Dika\nBulan ini: 1 - 31 Des 2026'));
      expect(teks, contains('Selisih: +Rp4.400.000'));
      expect(teks, contains('1. Makan & Minum: Rp90.000 (90%)'));
      expect(teks, contains('1. Gaji: Rp4.500.000 (100%)'));
      expect(teks, endsWith('Rata-rata pengeluaran per hari: Rp20.000 (5 hari).'));
    });

    test('periode kosong', () async {
      final toko = TokoKeuangan(RepoPalsu([]));
      await toko.muat();
      final l = Laporan.hitung(toko, Periode.bulanIni, acuan);
      expect(l.kosong, isTrue);
      expect(l.kalimatSingkat, 'Belum ada transaksi di bulan ini (1 - 31 Des 2026).');
      expect(l.teks(), endsWith('Belum ada transaksi di periode ini.'));
    });

    test('PDF jadi dan diawali tanda file PDF', () async {
      final l = Laporan.hitung(await tokoContoh(), Periode.bulanIni, acuan);
      final data = await buatPdfLaporan(l, nama: 'Dika 😀', dibuat: acuan);
      expect(String.fromCharCodes(data.take(8)), '%PDF-1.4');
      expect(namaFilePdf(l), 'DuitChat-Laporan-2026-12-01_2026-12-31.pdf');
    });
  });

  group('Laporan dari chat', () {
    test('"laporan bulan ini" membalas ringkasan dan kartu laporan', () async {
      final toko = await tokoContoh();
      final chat = PengendaliChat(toko, jam: () => acuan);
      await chat.muat();
      await chat.kirim('laporan bulan ini');
      final p = chat.pesan.last;
      expect(p.payload, {'jenis': 'laporan', 'periode': 'bulanIni', 'acuan': '2026-12-05'});
      expect(p.isi,
          'Laporan bulan ini (Desember 2026): pengeluaran Rp100.000, pemasukan Rp4.500.000. '
          'Pengeluaran terbesar Makan & Minum (90%).');
    });
  });

  group('Halaman laporan', () {
    testWidgets('ganti periode dan jenis, lalu bagikan teks', (t) async {
      await t.binding.setSurfaceSize(const Size(420, 1000));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final toko = await tokoContoh();
      final dibagikan = <ShareParams>[];
      await t.pumpWidget(MaterialApp(
        theme: temaDuitChat(),
        home: LaporanPage(toko: toko, acuan: acuan, bagikan: (p) async => dibagikan.add(p)),
      ));
      await t.pumpAndSettle();
      expect(find.textContaining('Makan & Minum', findRichText: true), findsOneWidget);
      expect(find.text('90%'), findsOneWidget);

      await t.tap(find.text('Pemasukan').last);
      await t.pumpAndSettle();
      expect(find.textContaining('Gaji', findRichText: true), findsOneWidget);

      await t.tap(find.text('Bulan lalu'));
      await t.pumpAndSettle();
      expect(find.text('Belum ada pemasukan di periode ini.'), findsOneWidget);

      await t.tap(find.text('Bagikan teks'));
      await t.pump();
      expect(dibagikan.single.text, contains('Bulan lalu: 1 - 30 Nov 2026'));
    });
  });
}
