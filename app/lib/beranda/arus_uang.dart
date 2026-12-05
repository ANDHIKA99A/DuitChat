import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../data/model.dart';
import '../data/toko_keuangan.dart';
import '../theme.dart';
import '../util/format.dart';

enum RentangArus {
  tujuhHari('7 hari'),
  bulanIni('Bulan ini'),
  enamBulan('6 bulan');

  const RentangArus(this.label);
  final String label;
}

typedef TitikArus = ({String label, int masuk, int keluar});

const _hari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

/// Total pemasukan dan pengeluaran per hari (7 hari / bulan ini) atau per bulan (6 bulan),
/// sampai [hari] ini. Satu kali lewat daftar transaksi.
List<TitikArus> arusUang(TokoKeuangan toko, RentangArus r, DateTime hari) {
  final h = tanggalSaja(hari);
  final List<DateTime> kunci;
  switch (r) {
    case RentangArus.tujuhHari:
      kunci = [for (var i = 6; i >= 0; i--) DateTime(h.year, h.month, h.day - i)];
    case RentangArus.bulanIni:
      kunci = [for (var d = 1; d <= h.day; d++) DateTime(h.year, h.month, d)];
    case RentangArus.enamBulan:
      kunci = [for (var i = 5; i >= 0; i--) DateTime(h.year, h.month - i)];
  }
  final perBulan = r == RentangArus.enamBulan;
  final indeks = {for (var i = 0; i < kunci.length; i++) kunci[i]: i};
  final masuk = List.filled(kunci.length, 0), keluar = List.filled(kunci.length, 0);
  for (final t in toko.transaksi) {
    final k = perBulan ? DateTime(t.tanggal.year, t.tanggal.month) : tanggalSaja(t.tanggal);
    final i = indeks[k];
    if (i == null) continue;
    if (t.jenis == Jenis.masuk) {
      masuk[i] += t.nominal;
    } else {
      keluar[i] += t.nominal;
    }
  }
  String label(DateTime d) => switch (r) {
        RentangArus.tujuhHari => _hari[d.weekday - 1],
        RentangArus.bulanIni => '${d.day}',
        RentangArus.enamBulan => _bulan[d.month - 1],
      };
  return [for (var i = 0; i < kunci.length; i++) (label: label(kunci[i]), masuk: masuk[i], keluar: keluar[i])];
}

/// Pengeluaran bulan ini sampai hari ini, dibanding bulan lalu sampai tanggal yang sama.
({int ini, int lalu}) bandingPengeluaran(TokoKeuangan toko, DateTime h) {
  final awalIni = DateTime(h.year, h.month, 1);
  final awalLalu = DateTime(h.year, h.month - 1, 1);
  final hariBulanLalu = DateTime(h.year, h.month, 0).day;
  final akhirLalu = DateTime(h.year, h.month - 1, h.day > hariBulanLalu ? hariBulanLalu : h.day);
  var ini = 0, lalu = 0;
  for (final t in toko.transaksi) {
    if (t.jenis != Jenis.keluar) continue;
    final d = t.tanggal;
    if (!d.isBefore(awalIni) && !d.isAfter(h)) ini += t.nominal;
    if (!d.isBefore(awalLalu) && !d.isAfter(akhirLalu)) lalu += t.nominal;
  }
  return (ini: ini, lalu: lalu);
}

/// Kalimat perbandingan pengeluaran dengan bulan lalu.
String kalimatBanding(({int ini, int lalu}) b) {
  if (b.lalu <= 0) return 'Belum ada pengeluaran bulan lalu untuk dibandingkan.';
  final persen = ((b.ini - b.lalu) * 100 / b.lalu).round();
  if (persen == 0) return 'Pengeluaran sama dengan bulan lalu di tanggal yang sama.';
  return 'Pengeluaran ${persen > 0 ? 'naik' : 'turun'} ${persen.abs()}% dari bulan lalu di tanggal yang sama.';
}

/// Angka pendek untuk sumbu grafik: 1500000 -> 1,5jt, 250000 -> 250rb.
String angkaPendek(num n) {
  String satu(double v) {
    final s = v.toStringAsFixed(v < 10 && v != v.roundToDouble() ? 1 : 0);
    return s.replaceAll('.', ',');
  }

  if (n >= 1000000000) return '${satu(n / 1000000000)}M';
  if (n >= 1000000) return '${satu(n / 1000000)}jt';
  if (n >= 1000) return '${satu(n / 1000)}rb';
  return '${n.round()}';
}

/// Kartu grafik naik-turun pemasukan (hijau) dan pengeluaran (merah).
class KartuArusUang extends StatefulWidget {
  const KartuArusUang({super.key, required this.toko, required this.sembunyikan, this.onLaporan});

  final TokoKeuangan toko;
  final bool sembunyikan;
  final VoidCallback? onLaporan;

  @override
  State<KartuArusUang> createState() => _KartuArusUangState();
}

class _KartuArusUangState extends State<KartuArusUang> {
  RentangArus _rentang = RentangArus.tujuhHari;

  String _uang(int n) => widget.sembunyikan ? 'Rp••••' : rupiah(n);

  @override
  Widget build(BuildContext context) {
    final data = arusUang(widget.toko, _rentang, hariIni());
    final totalMasuk = data.fold<int>(0, (a, d) => a + d.masuk);
    final totalKeluar = data.fold<int>(0, (a, d) => a + d.keluar);
    final puncak = data.fold<int>(0, (a, d) => [a, d.masuk, d.keluar].reduce((x, y) => x > y ? x : y));
    final kosong = totalMasuk == 0 && totalKeluar == 0;
    final langkahLabel = data.length > 10 ? (data.length / 5).ceil() : 1;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Warna.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Arus uang', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Warna.tinta)),
              ),
              if (widget.onLaporan != null)
                TextButton(onPressed: widget.onLaporan, child: const Text('Laporan lengkap')),
            ],
          ),
          const SizedBox(height: 6),
          SegmentedButton<RentangArus>(
            segments: [for (final r in RentangArus.values) ButtonSegment(value: r, label: Text(r.label))],
            selected: {_rentang},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _rentang = s.first),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _Total(warna: Warna.utama, label: 'Masuk', nilai: _uang(totalMasuk))),
              const SizedBox(width: 10),
              Expanded(child: _Total(warna: Warna.merah, label: 'Keluar', nilai: _uang(totalKeluar))),
            ],
          ),
          if (_rentang == RentangArus.bulanIni) ...[
            const SizedBox(height: 8),
            Text(kalimatBanding(bandingPengeluaran(widget.toko, hariIni())),
                style: const TextStyle(fontSize: 13, color: Warna.tinta2)),
          ],
          const SizedBox(height: 14),
          SizedBox(
            height: 170,
            child: kosong
                ? const Center(
                    child: Text('Belum ada transaksi di rentang ini.', style: TextStyle(color: Warna.tinta2)),
                  )
                : Semantics(
                    label: 'Grafik ${_rentang.label}: masuk ${_uang(totalMasuk)}, keluar ${_uang(totalKeluar)}',
                    excludeSemantics: true,
                    child: LineChart(
                      duration: Duration.zero,
                      LineChartData(
                        minY: 0,
                        maxY: puncak == 0 ? 1 : puncak * 1.15,
                        gridData: FlGridData(
                          drawVerticalLine: false,
                          getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFFEEF1EA), strokeWidth: 1),
                        ),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(),
                          rightTitles: const AxisTitles(),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: !widget.sembunyikan,
                              reservedSize: 40,
                              getTitlesWidget: (v, meta) => v == meta.max
                                  ? const SizedBox.shrink()
                                  : SideTitleWidget(
                                      meta: meta,
                                      child: Text(angkaPendek(v),
                                          style: const TextStyle(fontSize: 11, color: Warna.tinta2)),
                                    ),
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              interval: 1,
                              reservedSize: 24,
                              getTitlesWidget: (v, meta) {
                                final i = v.round();
                                if (i < 0 || i >= data.length || (i % langkahLabel != 0 && i != data.length - 1)) {
                                  return const SizedBox.shrink();
                                }
                                return SideTitleWidget(
                                  meta: meta,
                                  child: Text(data[i].label, style: const TextStyle(fontSize: 11, color: Warna.tinta2)),
                                );
                              },
                            ),
                          ),
                        ),
                        lineTouchData: LineTouchData(
                          enabled: !widget.sembunyikan,
                          touchTooltipData: LineTouchTooltipData(
                            getTooltipColor: (_) => Warna.tinta,
                            getTooltipItems: (titik) => [
                              for (final s in titik)
                                LineTooltipItem(
                                  '${s.barIndex == 0 ? 'Masuk' : 'Keluar'} ${data[s.x.round()].label}\n${rupiah(s.y)}',
                                  const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                                ),
                            ],
                          ),
                        ),
                        lineBarsData: [
                          _garis([for (var i = 0; i < data.length; i++) FlSpot(i.toDouble(), data[i].masuk.toDouble())],
                              Warna.utama),
                          _garis([for (var i = 0; i < data.length; i++) FlSpot(i.toDouble(), data[i].keluar.toDouble())],
                              Warna.merah),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  LineChartBarData _garis(List<FlSpot> titik, Color warna) => LineChartBarData(
        spots: titik,
        isCurved: true,
        preventCurveOverShooting: true,
        color: warna,
        barWidth: 3,
        isStrokeCapRound: true,
        dotData: FlDotData(show: titik.length <= 7),
        belowBarData: BarAreaData(
          show: true,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [warna.withValues(alpha: 0.18), warna.withValues(alpha: 0)],
          ),
        ),
      );
}

class _Total extends StatelessWidget {
  const _Total({required this.warna, required this.label, required this.nilai});

  final Color warna;
  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: warna, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, color: Warna.tinta2)),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(nilai, style: const TextStyle(fontWeight: FontWeight.w800, color: Warna.tinta)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
