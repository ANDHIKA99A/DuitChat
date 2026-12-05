import '../util/format.dart';

/// Pilihan periode di halaman Transaksi. Minggu dihitung Senin sampai Minggu.
enum Periode {
  mingguIni('Minggu ini'),
  bulanIni('Bulan ini'),
  bulanLalu('Bulan lalu'),
  semua('Semua waktu');

  const Periode(this.label);
  final String label;

  /// Rentang tanggal (termasuk ujungnya). `null` berarti tanpa batas.
  ({DateTime mulai, DateTime akhir})? rentang(DateTime acuan) {
    final a = tanggalSaja(acuan);
    switch (this) {
      case Periode.mingguIni:
        final mulai = DateTime(a.year, a.month, a.day - (a.weekday - 1));
        return (mulai: mulai, akhir: DateTime(mulai.year, mulai.month, mulai.day + 6));
      case Periode.bulanIni:
        return (mulai: DateTime(a.year, a.month, 1), akhir: DateTime(a.year, a.month + 1, 0));
      case Periode.bulanLalu:
        return (mulai: DateTime(a.year, a.month - 1, 1), akhir: DateTime(a.year, a.month, 0));
      case Periode.semua:
        return null;
    }
  }

  bool memuat(DateTime tanggal, DateTime acuan) {
    final r = rentang(acuan);
    if (r == null) return true;
    final t = tanggalSaja(tanggal);
    return !t.isBefore(r.mulai) && !t.isAfter(r.akhir);
  }
}
