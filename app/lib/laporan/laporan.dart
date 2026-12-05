import '../data/model.dart';
import '../data/toko_keuangan.dart';
import '../transaksi/periode.dart';
import '../util/format.dart';

/// Periode yang bisa dipilih untuk laporan.
const periodeLaporan = [Periode.mingguIni, Periode.bulanIni, Periode.bulanLalu];

/// Total satu kategori dalam laporan.
class BarisKategori {
  const BarisKategori({required this.kategori, required this.total, required this.jumlah, required this.persen});

  final Kategori kategori;
  final int total;

  /// Banyaknya transaksi.
  final int jumlah;

  /// 0-100, dari total jenisnya (pengeluaran atau pemasukan).
  final double persen;
}

/// Ringkasan keuangan satu periode. Dihitung dari data di [TokoKeuangan], tanpa memanggil server.
class Laporan {
  Laporan._({
    required this.periode,
    required this.acuan,
    required this.mulai,
    required this.akhir,
    required this.masuk,
    required this.keluar,
    required this.jumlahTransaksi,
    required this.perKategoriKeluar,
    required this.perKategoriMasuk,
  });

  final Periode periode;
  final DateTime acuan;
  final DateTime mulai;
  final DateTime akhir;
  final int masuk;
  final int keluar;
  final int jumlahTransaksi;
  final List<BarisKategori> perKategoriKeluar;
  final List<BarisKategori> perKategoriMasuk;

  int get selisih => masuk - keluar;
  bool get kosong => jumlahTransaksi == 0;

  List<BarisKategori> perKategori(Jenis j) => j == Jenis.keluar ? perKategoriKeluar : perKategoriMasuk;

  /// "Bulan ini (Desember 2026)" atau "Minggu ini (30 Nov - 6 Des 2026)".
  String get judulPeriode => switch (periode) {
        Periode.bulanIni || Periode.bulanLalu => '${periode.label} (${namaBulan(mulai)})',
        _ => '${periode.label} (${rentangTanggal(mulai, akhir)})',
      };

  /// Hari yang sudah dilewati dalam periode ini, sampai hari [acuan].
  int get hariBerjalan {
    final ujung = tanggalSaja(acuan).isBefore(akhir) ? tanggalSaja(acuan) : akhir;
    return ujung.difference(mulai).inDays + 1;
  }

  int get rataKeluarPerHari => hariBerjalan <= 0 ? 0 : (keluar / hariBerjalan).round();

  factory Laporan.hitung(TokoKeuangan toko, Periode periode, DateTime acuan) {
    final r = periode.rentang(acuan)!;
    var masuk = 0, keluar = 0, jumlah = 0;
    final total = <String, int>{}, banyak = <String, int>{};
    for (final t in toko.transaksi) {
      if (!periode.memuat(t.tanggal, acuan)) continue;
      jumlah++;
      if (t.jenis == Jenis.masuk) {
        masuk += t.nominal;
      } else {
        keluar += t.nominal;
      }
      total[t.kategoriId] = (total[t.kategoriId] ?? 0) + t.nominal;
      banyak[t.kategoriId] = (banyak[t.kategoriId] ?? 0) + 1;
    }

    List<BarisKategori> baris(Jenis j, int semua) {
      final hasil = <BarisKategori>[];
      for (final e in total.entries) {
        final k = toko.kategoriById(e.key);
        if (k == null || k.jenis != j) continue;
        hasil.add(BarisKategori(kategori: k, total: e.value, jumlah: banyak[e.key]!, persen: e.value * 100 / semua));
      }
      return hasil..sort((a, b) => b.total.compareTo(a.total));
    }

    return Laporan._(
      periode: periode,
      acuan: acuan,
      mulai: r.mulai,
      akhir: r.akhir,
      masuk: masuk,
      keluar: keluar,
      jumlahTransaksi: jumlah,
      perKategoriKeluar: baris(Jenis.keluar, keluar),
      perKategoriMasuk: baris(Jenis.masuk, masuk),
    );
  }

  /// Persen dibulatkan: 12,4 -> "12%", di bawah 1 -> "<1%".
  static String persenTeks(double p) => p > 0 && p < 1 ? '<1%' : '${p.round()}%';

  /// Satu kalimat untuk balasan chat.
  String get kalimatSingkat {
    if (kosong) return 'Belum ada transaksi di ${periode.label.toLowerCase()} (${rentangTanggal(mulai, akhir)}).';
    final b = StringBuffer('Laporan ${judulPeriode.replaceFirst(periode.label, periode.label.toLowerCase())}: '
        'pengeluaran ${rupiah(keluar)}, pemasukan ${rupiah(masuk)}.');
    if (perKategoriKeluar.isNotEmpty) {
      final top = perKategoriKeluar.first;
      b.write(' Pengeluaran terbesar ${top.kategori.nama} (${persenTeks(top.persen)}).');
    }
    return b.toString();
  }

  /// Laporan teks yang bisa dibagikan, misalnya ke WhatsApp.
  String teks({String nama = ''}) {
    final b = StringBuffer()
      ..writeln('Laporan Keuangan DuitChat${nama.isEmpty ? '' : ' - $nama'}')
      ..writeln('${periode.label}: ${rentangTanggal(mulai, akhir)}')
      ..writeln()
      ..writeln('Pemasukan: ${rupiah(masuk)}')
      ..writeln('Pengeluaran: ${rupiah(keluar)}')
      ..writeln('Selisih: ${selisih > 0 ? '+' : ''}${rupiah(selisih)}');
    if (kosong) {
      b
        ..writeln()
        ..write('Belum ada transaksi di periode ini.');
      return b.toString();
    }
    for (final j in Jenis.values) {
      final list = perKategori(j);
      if (list.isEmpty) continue;
      b
        ..writeln()
        ..writeln('${j.label} per kategori:');
      for (var i = 0; i < list.length; i++) {
        final r = list[i];
        b.writeln('${i + 1}. ${r.kategori.nama}: ${rupiah(r.total)} (${persenTeks(r.persen)})');
      }
    }
    if (keluar > 0) {
      b
        ..writeln()
        ..write('Rata-rata pengeluaran per hari: ${rupiah(rataKeluarPerHari)} ($hariBerjalan hari).');
    }
    return b.toString().trimRight();
  }
}
