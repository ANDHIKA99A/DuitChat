import 'package:material_ui/material_ui.dart';

import '../chat/jago.dart';
import '../data/info_celengan.dart';
import '../data/model.dart';
import '../data/toko_keuangan.dart';
import '../theme.dart';
import '../transaksi/widget_transaksi.dart' show KotakKosong;
import '../util/format.dart';
import 'form_celengan.dart';
import 'setor_celengan.dart';
import 'widget_celengan.dart';

void _tampilkan(BuildContext context, String? pesan) {
  if (pesan == null) return;
  // Pesan lama diganti, bukan diantrekan, supaya hasil setoran langsung terlihat.
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(pesan)));
}

/// Membuka kalender satu target. Dipakai dari tab Celengan dan dari chat.
Future<void> bukaDetailCelengan(BuildContext context, TokoKeuangan toko, String id) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DetailCelenganPage(toko: toko, id: id)));

/// Tab Celengan: daftar target nabung.
class CelenganPage extends StatelessWidget {
  const CelenganPage({super.key, required this.toko});

  final TokoKeuangan toko;

  Future<void> _buat(BuildContext context) async {
    final pesan = await bukaFormCelengan(context, toko);
    if (context.mounted) _tampilkan(context, pesan);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: toko,
      builder: (context, _) {
        final list = toko.celengan;
        return RefreshIndicator(
          onRefresh: toko.muat,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Target nabung',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Warna.tinta)),
                  ),
                  if (list.isNotEmpty)
                    FilledButton.tonal(
                      onPressed: () => _buat(context),
                      // Tema bawaan tombol selebar layar; di dalam Row harus diberi ukuran sendiri.
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                      child: const Text('Buat target'),
                    ),
                ],
              ),
              if (list.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text('Total di celengan ${rupiah(toko.totalDiCelengan)}. Uang ini tidak dihitung di saldo dompet.',
                    style: const TextStyle(color: Warna.tinta2)),
              ],
              const SizedBox(height: 12),
              if (list.isEmpty)
                KotakKosong(
                  judul: 'Belum ada target',
                  teks: 'Contoh: "HP baru", total Rp1.500.000, nabung Rp20.000 per hari. '
                      'Aku hitung kapan selesai, lalu tiap tanggal yang sudah disetor dicoret.',
                  aksi: FilledButton(onPressed: () => _buat(context), child: const Text('Buat target pertama')),
                )
              else
                for (final c in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: KartuTarget(toko: toko, info: toko.infoCelengan(c)),
                  ),
            ],
          ),
        );
      },
    );
  }
}

/// Kartu satu target: dipakai di tab Celengan dan Beranda.
class KartuTarget extends StatelessWidget {
  const KartuTarget({super.key, required this.toko, required this.info});

  final TokoKeuangan toko;
  final InfoCelengan info;

  @override
  Widget build(BuildContext context) {
    final c = info.celengan;
    final tgl = info.hitungTanggal();
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Warna.garis),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => bukaDetailCelengan(context, toko, c.id),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Jago(ukuran: 52, senang: info.tercapai),
              const SizedBox(width: 12),
              Expanded(child: _Ringkasan(info: info, keterangan: '${tgl.tercoret} tercoret · ${tgl.terlewat} terlewat')),
            ],
          ),
        ),
      ),
    );
  }
}

/// Nama, persen, jumlah terkumpul, progress, dan keterangan bawah.
class _Ringkasan extends StatelessWidget {
  const _Ringkasan({required this.info, required this.keterangan, this.judulBesar = false});

  final InfoCelengan info;
  final String keterangan;
  final bool judulBesar;

  @override
  Widget build(BuildContext context) {
    final c = info.celengan;
    const abu = TextStyle(fontSize: 13, color: Warna.tinta2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(c.nama,
                  style: TextStyle(fontSize: judulBesar ? 20 : 16, fontWeight: FontWeight.w800, color: Warna.tinta)),
            ),
            Text('${info.persen}%',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Warna.utama)),
          ],
        ),
        const SizedBox(height: 2),
        Text.rich(
          TextSpan(children: [
            TextSpan(
                text: rupiah(info.total),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Warna.tinta)),
            TextSpan(text: ' dari ${rupiah(c.target)} · ${rupiah(c.harian)}/hari'),
          ]),
          style: abu,
        ),
        const SizedBox(height: 10),
        BarProgres(persen: info.persen),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: Text(keterangan, style: abu)),
            Text(info.tercapai ? 'Target tercapai' : 'Sisa ${info.sisaHari} hari', style: abu),
          ],
        ),
      ],
    );
  }
}

/// Kalender satu target: coret tanggal tiap kali setor.
class DetailCelenganPage extends StatefulWidget {
  const DetailCelenganPage({super.key, required this.toko, required this.id});

  final TokoKeuangan toko;
  final String id;

  @override
  State<DetailCelenganPage> createState() => _DetailCelenganPageState();
}

class _DetailCelenganPageState extends State<DetailCelenganPage> {
  DateTime? _bulan;

  Future<void> _setor(Celengan c, DateTime t) async {
    final pesan = await bukaSetor(context, widget.toko, c, t);
    if (mounted) _tampilkan(context, pesan);
  }

  Future<void> _edit(Celengan c) async {
    final messenger = ScaffoldMessenger.of(context);
    final pesan = await bukaFormCelengan(context, widget.toko, celengan: c);
    if (!mounted) return;
    // Target dihapus: kembali ke daftar, pesannya tampil di sana.
    if (widget.toko.celenganById(widget.id) == null) Navigator.of(context).pop();
    if (pesan != null) messenger.showSnackBar(SnackBar(content: Text(pesan)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Warna.latar,
        surfaceTintColor: Colors.transparent,
        title: const Text('Celengan'),
        titleTextStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Warna.tinta),
      ),
      body: ListenableBuilder(
        listenable: widget.toko,
        builder: (context, _) {
          final c = widget.toko.celenganById(widget.id);
          if (c == null) return const Center(child: Text('Target ini sudah dihapus.'));
          final info = widget.toko.infoCelengan(c);
          final awalBulan = DateTime(c.mulai.year, c.mulai.month);
          final akhirBulan = DateTime(c.sampai.year, c.sampai.month);
          final hariIni = info.hariIni;
          final bulan = _bulan ??
              (hariIni.isBefore(c.mulai) || hariIni.isAfter(c.sampai) ? awalBulan : DateTime(hariIni.year, hariIni.month));
          final (judul, kalimat) = kataJago(info);
          final tgl = info.hitungTanggal();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Jago(ukuran: 76, senang: info.tercapai || info.setorHariIni >= c.harian),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Warna.garis),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(judul, style: const TextStyle(fontWeight: FontWeight.w800, color: Warna.tinta)),
                            Text(kalimat, style: const TextStyle(color: Warna.tinta2)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _Kartu(
                child: _Ringkasan(
                  info: info,
                  judulBesar: true,
                  keterangan: '${rentangTanggal(c.mulai, c.sampai)} · ${tgl.tercoret} tercoret',
                ),
              ),
              const SizedBox(height: 12),
              _Kartu(
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton.outlined(
                          tooltip: 'Bulan sebelumnya',
                          onPressed: bulan.isAfter(awalBulan)
                              ? () => setState(() => _bulan = DateTime(bulan.year, bulan.month - 1))
                              : null,
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Expanded(
                          child: Text(namaBulan(bulan),
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Warna.tinta)),
                        ),
                        IconButton.outlined(
                          tooltip: 'Bulan berikutnya',
                          onPressed: bulan.isBefore(akhirBulan)
                              ? () => setState(() => _bulan = DateTime(bulan.year, bulan.month + 1))
                              : null,
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    KalenderCelengan(info: info, bulan: bulan, onTapTanggal: (t) => _setor(c, t)),
                    const SizedBox(height: 6),
                    const _Keterangan(),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: info.bisaSetorHariIni ? () => _setor(c, hariIni) : null,
                child: Text(info.setorHariIni > 0 ? 'Tambah setoran hari ini' : 'Setor hari ini'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => _edit(c),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                child: const Text('Edit target'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Kartu extends StatelessWidget {
  const _Kartu({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Warna.garis),
        ),
        child: child,
      );
}

class _Keterangan extends StatelessWidget {
  const _Keterangan();

  @override
  Widget build(BuildContext context) {
    Widget item(Color isi, Color garis, String teks, {bool tebal = false}) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: isi,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: garis, width: tebal ? 2 : 1.5),
              ),
            ),
            const SizedBox(width: 6),
            Text(teks, style: const TextStyle(fontSize: 13, color: Warna.tinta2)),
          ],
        );
    return ExcludeSemantics(
      child: Wrap(
        spacing: 14,
        runSpacing: 6,
        children: [
          item(Warna.utama, Warna.utama, 'Tercoret'),
          item(Warna.merahLembut, Warna.merah, 'Terlewat, ketuk untuk rapel'),
          item(Colors.white, Warna.tinta, 'Hari ini', tebal: true),
        ],
      ),
    );
  }
}
