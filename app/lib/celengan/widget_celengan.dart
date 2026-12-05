import 'package:material_ui/material_ui.dart';

import '../data/info_celengan.dart';
import '../theme.dart';
import '../util/format.dart';

/// Progress celengan: jalur abu, isi hijau, koin kuning di ujungnya.
class BarProgres extends StatelessWidget {
  const BarProgres({super.key, required this.persen});

  final int persen;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Progres $persen persen',
      child: SizedBox(
        height: 20,
        child: LayoutBuilder(builder: (context, c) {
          final lebar = (c.maxWidth * persen / 100).clamp(14.0, c.maxWidth);
          return Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 14,
                decoration: BoxDecoration(color: Warna.jalur, borderRadius: BorderRadius.circular(7)),
              ),
              Container(
                width: lebar,
                height: 14,
                decoration: BoxDecoration(color: Warna.utama, borderRadius: BorderRadius.circular(7)),
              ),
              Positioned(
                left: (lebar - 17).clamp(0.0, c.maxWidth - 20),
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: Warna.kuning,
                    shape: BoxShape.circle,
                    border: Border.all(color: Warna.kuningGelap, width: 2),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

/// Kalender satu bulan. Tanggal yang setorannya cukup dicoret kuning.
class KalenderCelengan extends StatelessWidget {
  const KalenderCelengan({super.key, required this.info, required this.bulan, required this.onTapTanggal});

  final InfoCelengan info;

  /// Tanggal 1 bulan yang ditampilkan.
  final DateTime bulan;
  final ValueChanged<DateTime> onTapTanggal;

  static const _namaHari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  @override
  Widget build(BuildContext context) {
    final jumlahHari = DateTime(bulan.year, bulan.month + 1, 0).day;
    final kosongAwal = DateTime(bulan.year, bulan.month, 1).weekday - 1;
    final sel = <Widget>[
      for (var i = 0; i < kosongAwal; i++) const SizedBox.shrink(),
      for (var d = 1; d <= jumlahHari; d++) _Tanggal(info: info, tanggal: DateTime(bulan.year, bulan.month, d), onTap: onTapTanggal),
    ];
    while (sel.length % 7 != 0) {
      sel.add(const SizedBox.shrink());
    }
    return Column(
      children: [
        Row(
          children: [
            for (final h in _namaHari)
              Expanded(
                child: ExcludeSemantics(
                  child: Text(h,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Warna.tinta2)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (var r = 0; r < sel.length; r += 7)
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Row(
              children: [
                for (var k = r; k < r + 7; k++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2.5),
                      child: AspectRatio(aspectRatio: 1, child: sel[k]),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Tanggal extends StatelessWidget {
  const _Tanggal({required this.info, required this.tanggal, required this.onTap});

  final InfoCelengan info;
  final DateTime tanggal;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final s = info.status(tanggal);
    final hariIni = tanggal == info.hariIni;
    final got = info.setoranPada(tanggal);
    final (Color latar, Color garis, Color teks) = switch (s) {
      StatusTanggal.luar => (Colors.transparent, Colors.transparent, Warna.tinta2),
      StatusTanggal.tercoret => (Warna.utama, Warna.utama, Colors.white),
      StatusTanggal.terlewat => (Warna.merahLembut, Warna.merah, Warna.merah),
      StatusTanggal.sebagian => (Warna.mint, Warna.garisMint, Warna.tinta),
      _ => (Warna.latar, Warna.garis, Warna.tinta),
    };
    final keterangan = switch (s) {
      StatusTanggal.luar => 'di luar periode target',
      StatusTanggal.tercoret => 'sudah setor ${rupiah(got)}, tercoret',
      StatusTanggal.terlewat => got > 0 ? 'baru setor ${rupiah(got)}, terlewat' : 'terlewat, belum setor',
      StatusTanggal.sebagian => 'baru setor ${rupiah(got)}',
      StatusTanggal.belum => 'belum setor',
      StatusTanggal.nanti => 'belum waktunya',
    };
    final bisaDiketuk = s != StatusTanggal.luar && s != StatusTanggal.nanti;
    final kotak = Container(
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(12),
        border: hariIni
            ? Border.all(color: Warna.tinta, width: 2)
            : Border.all(color: garis, width: 1.5),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (s == StatusTanggal.tercoret) const CustomPaint(painter: _Coretan()),
          Center(
            child: Text(
              '${tanggal.day}',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: teks),
            ),
          ),
        ],
      ),
    );
    return Semantics(
      button: bisaDiketuk,
      label: '${tanggal.day} ${namaBulan(tanggal)}${hariIni ? ' (hari ini)' : ''}, $keterangan',
      excludeSemantics: true,
      child: bisaDiketuk
          ? InkWell(borderRadius: BorderRadius.circular(12), onTap: () => onTap(tanggal), child: kotak)
          : kotak,
    );
  }
}

/// Garis coretan kuning dari kiri bawah ke kanan atas, seperti mencoret tanggal di kalender kertas.
class _Coretan extends CustomPainter {
  const _Coretan();

  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = Warna.kuning
      ..strokeWidth = s.width * 0.11
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(s.width * 0.2, s.height * 0.78)
      ..quadraticBezierTo(s.width * 0.5, s.height * 0.5, s.width * 0.8, s.height * 0.22);
    c.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant _Coretan old) => false;
}

/// Kalimat Jago di atas kalender, sesuai keadaan target.
(String, String) kataJago(InfoCelengan i) {
  final c = i.celengan;
  if (i.tercapai) return ('Target tercapai!', 'Perutku penuh. Hebat, kamu konsisten sampai akhir.');
  if (i.hariIni.isBefore(c.mulai)) return ('Siap-siap ya', 'Target ini mulai ${tanggalPanjang(c.mulai)}.');
  if (i.setorHariIni >= c.harian) return ('Hari ini sudah dicoret', 'Sudah ${i.persen}%. Besok isi lagi ya.');
  final lewat = i.hitungTanggal().terlewat;
  if (lewat > 0) {
    return ('Sudah ${i.persen}%', 'Ada $lewat tanggal terlewat. Ketuk tanggal merah untuk rapel.');
  }
  if (i.hariIni.isAfter(c.sampai)) {
    return ('Sudah ${i.persen}%', 'Periode target sudah lewat. Edit target untuk memperpanjang.');
  }
  return ('Sudah ${i.persen}%', 'Hari ini belum setor. Isi ${rupiah(i.kurangHariIni)} supaya tanggalnya tercoret.');
}
