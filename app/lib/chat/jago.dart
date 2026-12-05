import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Jago, celengan ayam tanah liat. Digambar ulang dari SVG prototipe (kotak 120×120).
class Jago extends StatelessWidget {
  const Jago({super.key, this.ukuran = 40, this.senang = false});

  final double ukuran;

  /// Mata tersenyum, misalnya setelah transaksi tersimpan.
  final bool senang;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(dimension: ukuran, child: CustomPaint(painter: _PelukisJago(senang))),
    );
  }
}

class _PelukisJago extends CustomPainter {
  _PelukisJago(this.senang);

  final bool senang;

  static Paint _isi(int warna, [double opasitas = 1]) =>
      Paint()..color = Color(warna).withValues(alpha: opasitas);

  static Paint _garis(int warna, double tebal) => Paint()
    ..color = Color(warna)
    ..style = PaintingStyle.stroke
    ..strokeWidth = tebal
    ..strokeCap = StrokeCap.round;

  void _elips(Canvas c, double cx, double cy, double rx, double ry, Paint p, {double putar = 0}) {
    c.save();
    c.translate(cx, cy);
    if (putar != 0) c.rotate(putar * math.pi / 180);
    c.drawOval(Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2), p);
    c.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 120, size.height / 120);
    const badan = 0xFFF4A47C, merah = 0xFFE85D5D, kuning = 0xFFF2B53A;

    _elips(canvas, 60, 108, 34, 5, _isi(0xFF1F2A1E, .12)); // bayangan
    _elips(canvas, 22, 50, 8, 17, _isi(0xFF2E9E6A), putar: -32); // ekor
    _elips(canvas, 30, 42, 7, 16, _isi(kuning), putar: -8);
    _elips(canvas, 18, 62, 7, 13, _isi(0xFFE86A6A), putar: -62);
    _elips(canvas, 60, 100, 25, 7, _isi(0xFFD9825B)); // alas
    _elips(canvas, 58, 72, 34, 28, _isi(badan)); // badan
    _elips(canvas, 76, 56, 16, 15, _isi(badan)); // leher
    canvas.drawCircle(const Offset(84, 42), 17, _isi(badan)); // kepala
    for (final (x, y, r) in const [(77.0, 25.5, 5.0), (84.5, 22.5, 5.8), (92.0, 26.5, 5.0)]) {
      canvas.drawCircle(Offset(x, y), r, _isi(merah)); // jengger
    }
    canvas.drawPath(
      Path()
        ..moveTo(99.5, 39)
        ..lineTo(111, 43.5)
        ..lineTo(99.5, 48)
        ..close(),
      _isi(kuning),
    ); // paruh
    _elips(canvas, 98.5, 53, 3.6, 5.2, _isi(merah)); // pial
    if (senang) {
      canvas.drawPath(
        Path()
          ..moveTo(84.5, 39.5)
          ..quadraticBezierTo(88, 35.5, 91.5, 39.5),
        _garis(0xFF1F2A24, 2.6),
      );
    } else {
      canvas.drawCircle(const Offset(88, 39), 3.4, _isi(0xFF1F2A24));
      canvas.drawCircle(const Offset(89.2, 37.8), 1.1, _isi(0xFFFFFFFF));
    }
    _elips(canvas, 83, 48.5, 4.2, 2.6, _isi(0xFFE86A6A, .55)); // pipi
    canvas.save(); // lubang koin
    canvas.translate(55, 46);
    canvas.rotate(-10 * math.pi / 180);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-9, -2, 18, 4.5), const Radius.circular(2.2)),
      _isi(0xFF8A4B2E),
    );
    canvas.restore();
    _elips(canvas, 55, 74, 15, 10, _isi(0xFFE88E66), putar: -14); // sayap
    canvas.drawPath(
      Path()
        ..moveTo(32, 84)
        ..quadraticBezierTo(58, 97, 84, 84),
      _garis(0xFF4A7642, 3.6),
    );
    canvas.drawPath(
      Path()
        ..moveTo(37, 92)
        ..quadraticBezierTo(58, 100, 79, 92),
      _garis(kuning, 3.2),
    );
    for (final (x, y) in const [(44.0, 62.0), (68.0, 64.0), (36.0, 72.0)]) {
      canvas.drawCircle(Offset(x, y), 2.2, _isi(0xFFFFFFFF, .7)); // titik hias
    }
  }

  @override
  bool shouldRepaint(_PelukisJago old) => old.senang != senang;
}
