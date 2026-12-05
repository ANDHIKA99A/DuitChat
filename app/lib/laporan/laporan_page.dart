import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../data/model.dart';
import '../data/toko_keuangan.dart';
import '../theme.dart';
import '../transaksi/periode.dart';
import '../util/format.dart';
import 'laporan.dart';
import 'pdf_laporan.dart';

typedef Bagikan = Future<void> Function(ShareParams params);

Future<void> _bagikanBawaan(ShareParams p) => SharePlus.instance.share(p);

/// Membuka halaman laporan. [acuan] = tanggal patokan periode (bawaan: hari ini).
Future<void> bukaLaporan(BuildContext context, TokoKeuangan toko, {Periode periode = Periode.bulanIni, DateTime? acuan}) =>
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => LaporanPage(toko: toko, periode: periode, acuan: acuan),
    ));

/// Laporan per periode: ringkasan, diagram lingkaran per kategori, dan tombol bagikan teks/PDF.
class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key, required this.toko, this.periode = Periode.bulanIni, this.acuan, this.bagikan});

  final TokoKeuangan toko;
  final Periode periode;
  final DateTime? acuan;

  /// Bisa diganti saat test, supaya lembar bagikan Android tidak benar-benar dibuka.
  final Bagikan? bagikan;

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  late Periode _periode = periodeLaporan.contains(widget.periode) ? widget.periode : Periode.bulanIni;
  late final DateTime _acuan = widget.acuan ?? DateTime.now();
  Jenis _jenis = Jenis.keluar;
  bool _membuatPdf = false;

  Bagikan get _bagikan => widget.bagikan ?? _bagikanBawaan;

  void _pesan(String teks) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));

  Future<void> _bagikanTeks(Laporan l) async {
    try {
      await _bagikan(ShareParams(text: l.teks(nama: widget.toko.nama), subject: 'Laporan DuitChat'));
    } catch (_) {
      if (mounted) _pesan('Lembar bagikan tidak bisa dibuka.');
    }
  }

  Future<void> _bagikanPdf(Laporan l) async {
    setState(() => _membuatPdf = true);
    try {
      final data = await buatPdfLaporan(l, nama: widget.toko.nama);
      await _bagikan(ShareParams(
        files: [XFile.fromData(data, mimeType: 'application/pdf')],
        fileNameOverrides: [namaFilePdf(l)],
        subject: 'Laporan DuitChat',
      ));
    } catch (_) {
      if (mounted) _pesan('PDF gagal dibuat atau dibagikan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _membuatPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.toko,
      builder: (context, _) {
        final l = Laporan.hitung(widget.toko, _periode, _acuan);
        final baris = l.perKategori(_jenis);
        final total = _jenis == Jenis.keluar ? l.keluar : l.masuk;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Laporan'),
            backgroundColor: Warna.latar,
            surfaceTintColor: Colors.transparent,
            titleTextStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Warna.tinta),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              SegmentedButton<Periode>(
                segments: [for (final p in periodeLaporan) ButtonSegment(value: p, label: Text(p.label))],
                selected: {_periode},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setState(() => _periode = s.first),
              ),
              const SizedBox(height: 8),
              Text(rentangTanggal(l.mulai, l.akhir),
                  textAlign: TextAlign.center, style: const TextStyle(color: Warna.tinta2)),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _Angka(label: 'Pemasukan', nilai: rupiah(l.masuk))),
                  const SizedBox(width: 8),
                  Expanded(child: _Angka(label: 'Pengeluaran', nilai: rupiah(l.keluar))),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Angka(label: 'Selisih', nilai: '${l.selisih > 0 ? '+' : ''}${rupiah(l.selisih)}', utama: true),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<Jenis>(
                      segments: [for (final j in Jenis.values) ButtonSegment(value: j, label: Text(j.label))],
                      selected: {_jenis},
                      showSelectedIcon: false,
                      onSelectionChanged: (s) => setState(() => _jenis = s.first),
                    ),
                    if (baris.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 36),
                        child: Text(
                          'Belum ada ${_jenis.label.toLowerCase()} di periode ini.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Warna.tinta2),
                        ),
                      )
                    else ...[
                      const SizedBox(height: 12),
                      _Donat(baris: baris, total: total, jenis: _jenis),
                      const SizedBox(height: 12),
                      for (final b in baris) _BarisLegenda(b),
                    ],
                  ],
                ),
              ),
              if (l.keluar > 0) ...[
                const SizedBox(height: 14),
                Text(
                  'Rata-rata pengeluaran ${rupiah(l.rataKeluarPerHari)} per hari, '
                  'dihitung dari ${l.hariBerjalan} hari yang sudah lewat di periode ini.',
                  style: const TextStyle(color: Warna.tinta2),
                ),
              ],
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _bagikanTeks(l),
                      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                      icon: const Icon(Icons.notes),
                      label: const Text('Bagikan teks'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _membuatPdf ? null : () => _bagikanPdf(l),
                      icon: _membuatPdf
                          ? const SizedBox(
                              width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                          : const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('Bagikan PDF'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Angka extends StatelessWidget {
  const _Angka({required this.label, required this.nilai, this.utama = false});

  final String label;
  final String nilai;
  final bool utama;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: utama ? Warna.utama : Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: utama ? const Color(0xFFF0F6EC) : Warna.tinta2)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(nilai,
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w800, color: utama ? Colors.white : Warna.tinta)),
          ),
        ],
      ),
    );
  }
}

/// Diagram lingkaran berlubang. Angka lengkapnya ada di daftar di bawahnya,
/// jadi warna bukan satu-satunya penanda.
class _Donat extends StatelessWidget {
  const _Donat({required this.baris, required this.total, required this.jenis});

  final List<BarisKategori> baris;
  final int total;
  final Jenis jenis;

  @override
  Widget build(BuildContext context) {
    final ringkas = baris.map((b) => '${b.kategori.nama} ${Laporan.persenTeks(b.persen)}').join(', ');
    return Semantics(
      label: 'Diagram ${jenis.label.toLowerCase()} per kategori. Total ${rupiah(total)}. $ringkas',
      excludeSemantics: true,
      child: SizedBox(
        height: 210,
        child: Stack(
          alignment: Alignment.center,
          children: [
            PieChart(
              PieChartData(
                startDegreeOffset: -90,
                sectionsSpace: 2,
                centerSpaceRadius: 62,
                pieTouchData: PieTouchData(enabled: false),
                sections: [
                  for (final b in baris)
                    PieChartSectionData(value: b.total.toDouble(), color: b.kategori.warna, radius: 34, showTitle: false),
                ],
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Total ${jenis.label.toLowerCase()}', style: const TextStyle(fontSize: 12, color: Warna.tinta2)),
                SizedBox(
                  width: 112,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(rupiah(total),
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Warna.tinta)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BarisLegenda extends StatelessWidget {
  const _BarisLegenda(this.b);

  final BarisKategori b;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        children: [
          Row(
            children: [
              Container(width: 12, height: 12, decoration: BoxDecoration(color: b.kategori.warna, shape: BoxShape.circle)),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(TextSpan(children: [
                  TextSpan(text: b.kategori.nama, style: const TextStyle(fontWeight: FontWeight.w700)),
                  TextSpan(text: '  ${b.jumlah}x', style: const TextStyle(color: Warna.tinta2, fontSize: 12)),
                ])),
              ),
              Text(rupiah(b.total), style: const TextStyle(fontWeight: FontWeight.w800)),
              SizedBox(
                width: 46,
                child: Text(Laporan.persenTeks(b.persen),
                    textAlign: TextAlign.right, style: const TextStyle(color: Warna.tinta2)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: b.persen / 100,
              minHeight: 5,
              color: b.kategori.warna,
              backgroundColor: Warna.mint2,
            ),
          ),
        ],
      ),
    );
  }
}
