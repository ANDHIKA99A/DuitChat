import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../chat/jago.dart';
import '../chat/layanan_ai.dart';
import '../data/model.dart';
import '../data/toko_keuangan.dart';
import '../theme.dart';
import '../transaksi/form_transaksi.dart';
import '../util/format.dart';
import '../util/ikon3d.dart';

/// Mengambil foto dari kamera atau galeri. Bisa diganti versi palsu saat test.
typedef AmbilFoto = Future<Uint8List?> Function(ImageSource sumber);

/// Foto diperkecil di HP dulu (sisi terpanjang 1600 px, JPEG 80%), jadi sekitar 150-400 KB.
/// Cukup tajam untuk dibaca AI dan hemat kuota internet.
Future<Uint8List?> ambilFotoBawaan(ImageSource sumber) async {
  final f = await ImagePicker().pickImage(source: sumber, maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
  return f?.readAsBytes();
}

/// Alur scan struk: pilih Kamera/Galeri, Jago membaca fotonya, lalu pengguna mengecek dan menyimpan.
Future<void> bukaScanStruk(BuildContext context, TokoKeuangan toko, LayananAi? ai, {AmbilFoto? ambil}) async {
  final messenger = ScaffoldMessenger.of(context);
  void pesan(String t) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(t)));

  if (toko.status != StatusMuat.siap) return;
  if (ai == null) {
    pesan('Scan struk butuh AI, dan AI belum aktif di aplikasi ini.');
    return;
  }
  while (true) {
    if (!context.mounted) return;
    final sumber = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => const _LembarSumber(),
    );
    if (sumber == null) return;
    Uint8List? gambar;
    try {
      gambar = await (ambil ?? ambilFotoBawaan)(sumber);
    } catch (_) {
      pesan(sumber == ImageSource.camera ? 'Kamera tidak bisa dibuka.' : 'Galeri tidak bisa dibuka.');
      return;
    }
    if (gambar == null || !context.mounted) return;
    final ulang = await Navigator.of(context).push<bool>(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => HasilScanPage(toko: toko, ai: ai, gambar: gambar!),
    ));
    // "Foto ulang" kembali ke pilihan Kamera/Galeri.
    if (ulang != true) return;
  }
}

class _LembarSumber extends StatelessWidget {
  const _LembarSumber();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Scan struk belanja',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Warna.tinta)),
          const SizedBox(height: 4),
          const Text(
            'Jago membaca total, nama toko, dan tanggalnya. Kamu tetap mengecek dulu sebelum disimpan.',
            style: TextStyle(color: Warna.tinta2),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _TombolSumber(
                  ikon: 'kamera',
                  label: 'Foto pakai kamera',
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TombolSumber(
                  ikon: 'struk',
                  label: 'Pilih dari galeri',
                  onTap: () => Navigator.pop(context, ImageSource.gallery),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Warna.mint2, borderRadius: BorderRadius.circular(14)),
            child: const Text(
              'Tips: letakkan struk di tempat rata dan terang, lalu pastikan tulisan TOTAL ikut terfoto.',
              style: TextStyle(fontSize: 13, color: Warna.tinta2),
            ),
          ),
        ],
      ),
    );
  }
}

class _TombolSumber extends StatelessWidget {
  const _TombolSumber({required this.ikon, required this.label, required this.onTap});

  final String ikon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bentuk = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: Warna.garis),
    );
    return Material(
      color: Colors.white,
      shape: bentuk,
      child: InkWell(
        customBorder: bentuk,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
          child: Column(
            children: [
              Ikon3D(ikon, ukuran: 48),
              const SizedBox(height: 10),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Layar hasil scan: foto, status membaca, lalu ringkasan struk dan tombol cek & simpan.
/// Kembali dengan `true` kalau pengguna memilih foto ulang.
class HasilScanPage extends StatefulWidget {
  const HasilScanPage({super.key, required this.toko, required this.ai, required this.gambar});

  final TokoKeuangan toko;
  final LayananAi ai;
  final Uint8List gambar;

  @override
  State<HasilScanPage> createState() => _HasilScanPageState();
}

class _HasilScanPageState extends State<HasilScanPage> {
  bool _memuat = true;
  HasilStruk? _hasil;
  String? _error;

  @override
  void initState() {
    super.initState();
    _baca();
  }

  Future<void> _baca() async {
    setState(() {
      _memuat = true;
      _error = null;
    });
    try {
      final h = await widget.ai.bacaStruk(
        widget.gambar,
        kategori: widget.toko.kategori,
        dompet: widget.toko.dompet,
        hariIni: hariIni(),
      );
      if (mounted) setState(() => _hasil = h);
    } on GagalAi catch (e) {
      // Kode ikut ditampilkan supaya penyebabnya bisa dilacak kalau dilaporkan.
      if (mounted) setState(() => _error = '${e.pesan}\n(kode: ${e.kode})');
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Struk belum bisa dibaca. Cek koneksi internet, lalu coba lagi.\n(kode: ${e.runtimeType})');
      }
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  Future<void> _simpan(StrukAi s) async {
    final toko = widget.toko;
    final kategori = toko.kategoriById(s.kategoriId) ?? toko.kategoriLainnya(Jenis.keluar);
    final dompet = s.dompetId != null && toko.dompetById(s.dompetId!) != null ? s.dompetId : toko.dompetDefault();
    if (kategori == null || dompet == null) return;
    final hasil = await bukaFormTransaksi(
      context,
      toko,
      isiAwal: DraftTransaksi(
        jenis: Jenis.keluar,
        nominal: s.total,
        kategoriId: kategori.id,
        dompetId: dompet,
        deskripsi: s.deskripsi.isNotEmpty ? s.deskripsi : (s.toko.isEmpty ? 'Belanja' : s.toko),
        tanggal: s.tanggal,
      ),
      onSimpan: (d) async {
        await toko.tambah(d, sumber: 'struk');
      },
    );
    if (hasil == HasilForm.disimpan && mounted) Navigator.of(context).pop(false);
  }

  void _catatManual() {
    final nav = Navigator.of(context);
    final toko = widget.toko;
    final konteks = nav.context;
    nav.pop(false);
    bukaFormTransaksi(konteks, toko);
  }

  @override
  Widget build(BuildContext context) {
    final s = _hasil?.struk;
    return Scaffold(
      backgroundColor: Warna.latar,
      appBar: AppBar(title: const Text('Scan struk'), backgroundColor: Warna.latar),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Container(
              color: Colors.black,
              height: 220,
              child: Image.memory(
                widget.gambar,
                fit: BoxFit.contain,
                cacheWidth: 900,
                semanticLabel: 'Foto struk',
                errorBuilder: (_, _, _) => const Center(
                  child: Text('Foto tidak bisa ditampilkan', style: TextStyle(color: Colors.white)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_memuat)
            const _Memuat()
          else if (_error != null)
            _Pesan(
              teks: _error!,
              aksi: [
                FilledButton(onPressed: _baca, child: const Text('Coba lagi')),
                OutlinedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Foto ulang')),
              ],
            )
          else if (s == null)
            _Pesan(
              teks: (_hasil?.balasan.isNotEmpty ?? false)
                  ? _hasil!.balasan
                  : 'Jago tidak menemukan total belanja di foto ini. Coba foto lebih dekat dan terang.',
              aksi: [
                FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Foto ulang')),
                OutlinedButton(onPressed: _catatManual, child: const Text('Catat manual')),
              ],
            )
          else ...[
            _KartuStruk(toko: widget.toko, struk: s),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => _simpan(s), child: const Text('Cek & simpan pengeluaran')),
            const SizedBox(height: 8),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Foto ulang')),
          ],
          const SizedBox(height: 12),
          const Text(
            'Foto hanya dikirim ke AI untuk dibaca dan tidak disimpan. Satu scan memakai 1 dari 30 kuota AI harian.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Warna.tinta2),
          ),
        ],
      ),
    );
  }
}

class _Memuat extends StatelessWidget {
  const _Memuat();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Warna.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Jago(ukuran: 48, senang: true),
              const SizedBox(width: 12),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Jago sedang membaca struk…',
                          style: TextStyle(fontWeight: FontWeight.w800, color: Warna.tinta)),
                      Text('Biasanya 5 sampai 15 detik.', style: TextStyle(color: Warna.tinta2)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: const LinearProgressIndicator(minHeight: 6, color: Warna.utama, backgroundColor: Warna.mint),
          ),
        ],
      ),
    );
  }
}

class _Pesan extends StatelessWidget {
  const _Pesan({required this.teks, required this.aksi});

  final String teks;
  final List<Widget> aksi;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Warna.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Jago(ukuran: 44),
              const SizedBox(width: 12),
              Expanded(child: Text(teks, style: const TextStyle(color: Warna.tinta))),
            ],
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < aksi.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            aksi[i],
          ],
        ],
      ),
    );
  }
}

class _KartuStruk extends StatelessWidget {
  const _KartuStruk({required this.toko, required this.struk});

  final TokoKeuangan toko;
  final StrukAi struk;

  @override
  Widget build(BuildContext context) {
    final kategori = toko.kategoriById(struk.kategoriId)?.nama;
    final dompet = struk.dompetId == null ? null : toko.dompetById(struk.dompetId!)?.nama;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Warna.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const KotakIkon3D('struk', ukuran: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(struk.toko.isEmpty ? 'Struk belanja' : struk.toko,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Warna.tinta)),
                    Text(tanggalPanjang(struk.tanggal), style: const TextStyle(color: Warna.tinta2)),
                  ],
                ),
              ),
            ],
          ),
          if (struk.item.isNotEmpty) ...[
            const Divider(height: 24, color: Warna.garis),
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                struk.totalBarang == struk.item.length
                    ? '${struk.totalBarang} barang'
                    : '${struk.totalBarang} barang (${struk.item.length} jenis)',
                style: const TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta2),
              ),
            ),
            for (final i in struk.item)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 36,
                      child: Text('${i.jumlah}×',
                          style: const TextStyle(fontWeight: FontWeight.w700, color: Warna.utama)),
                    ),
                    Expanded(child: Text(i.nama, style: const TextStyle(color: Warna.tinta))),
                    const SizedBox(width: 12),
                    Text(rupiah(i.harga), style: const TextStyle(color: Warna.tinta2)),
                  ],
                ),
              ),
          ],
          const Divider(height: 24, color: Warna.garis),
          Row(
            children: [
              const Expanded(
                child: Text('Total dibayar', style: TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta2)),
              ),
              Text(rupiah(struk.total),
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Warna.tinta)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            [
              'Kategori: ${kategori ?? 'Lainnya'}',
              if (dompet != null) 'dibayar pakai $dompet',
            ].join(' · '),
            style: const TextStyle(fontSize: 13, color: Warna.tinta2),
          ),
        ],
      ),
    );
  }
}
