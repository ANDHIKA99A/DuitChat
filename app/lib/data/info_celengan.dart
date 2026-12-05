import '../util/format.dart';
import 'model.dart';

enum StatusTanggal {
  /// Di luar periode target.
  luar,

  /// Setoran tanggal itu sudah mencapai nominal harian.
  tercoret,

  /// Tanggal sudah lewat dan setorannya kurang.
  terlewat,

  /// Hari ini, sudah setor tapi belum cukup.
  sebagian,

  /// Hari ini, belum setor.
  belum,

  /// Belum waktunya.
  nanti,
}

/// Ringkasan satu target celengan, dihitung dari setorannya.
class InfoCelengan {
  InfoCelengan._(this.celengan, this.perTanggal, this.total, this.hariIni);

  factory InfoCelengan.hitung(Celengan c, Iterable<Setoran> semuaSetoran, {DateTime? acuan}) {
    final per = <DateTime, int>{};
    var total = 0;
    for (final s in semuaSetoran) {
      if (s.celenganId != c.id) continue;
      final t = tanggalSaja(s.tanggal);
      per[t] = (per[t] ?? 0) + s.nominal;
      total += s.nominal;
    }
    return InfoCelengan._(c, per, total, tanggalSaja(acuan ?? DateTime.now()));
  }

  final Celengan celengan;
  final Map<DateTime, int> perTanggal;
  final int total;
  final DateTime hariIni;

  bool get tercapai => total >= celengan.target;
  int get persen => tercapai ? 100 : (total * 100 ~/ celengan.target);
  int get sisaUang => tercapai ? 0 : celengan.target - total;

  int setoranPada(DateTime t) => perTanggal[tanggalSaja(t)] ?? 0;
  int get setorHariIni => setoranPada(hariIni);
  int get kurangHariIni => (celengan.harian - setorHariIni).clamp(0, celengan.harian);

  /// Hari ini masih di dalam periode target.
  bool get bisaSetorHariIni =>
      !tercapai && !hariIni.isBefore(celengan.mulai) && !hariIni.isAfter(celengan.sampai);

  StatusTanggal status(DateTime t) {
    final d = tanggalSaja(t);
    if (d.isBefore(celengan.mulai) || d.isAfter(celengan.sampai)) return StatusTanggal.luar;
    final got = setoranPada(d);
    if (got >= celengan.harian) return StatusTanggal.tercoret;
    if (d.isBefore(hariIni)) return StatusTanggal.terlewat;
    if (d.isAfter(hariIni)) return StatusTanggal.nanti;
    return got > 0 ? StatusTanggal.sebagian : StatusTanggal.belum;
  }

  /// Banyaknya tanggal tercoret dan terlewat dalam periode target.
  ({int tercoret, int terlewat}) hitungTanggal() {
    var coret = 0, lewat = 0;
    for (var d = celengan.mulai; !d.isAfter(celengan.sampai); d = DateTime(d.year, d.month, d.day + 1)) {
      final s = status(d);
      if (s == StatusTanggal.tercoret) coret++;
      if (s == StatusTanggal.terlewat) lewat++;
    }
    return (tercoret: coret, terlewat: lewat);
  }

  /// Hari tersisa sampai tanggal target (termasuk hari ini).
  int get sisaHari {
    if (tercapai) return 0;
    final dari = hariIni.isAfter(celengan.mulai) ? hariIni : celengan.mulai;
    final n = celengan.sampai.difference(dari).inDays + 1;
    return n < 0 ? 0 : n;
  }
}
