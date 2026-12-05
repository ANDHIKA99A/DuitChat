import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'layanan_ai.dart';

/// Lembar "Cek koneksi AI": menunjukkan bagian mana yang bermasalah kalau AI lambat atau gagal.
Future<void> bukaCekAi(BuildContext context, LayananAi? ai) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Warna.latar,
      builder: (_) => CekAiSheet(ai: ai),
    );

class CekAiSheet extends StatefulWidget {
  const CekAiSheet({super.key, required this.ai});

  final LayananAi? ai;

  @override
  State<CekAiSheet> createState() => _CekAiSheetState();
}

class _CekAiSheetState extends State<CekAiSheet> {
  InfoServerAi? _info;
  String? _gagalServer;
  bool _cekServer = true;

  bool _tesJalan = false;
  String? _hasilTes;
  bool _tesBerhasil = false;

  @override
  void initState() {
    super.initState();
    _jalankanCekServer();
  }

  Future<void> _jalankanCekServer() async {
    final ai = widget.ai;
    if (ai == null) {
      setState(() => _cekServer = false);
      return;
    }
    setState(() {
      _cekServer = true;
      _gagalServer = null;
    });
    try {
      final info = await ai.cekServer();
      if (mounted) setState(() => _info = info);
    } on GagalAi catch (e) {
      if (mounted) setState(() => _gagalServer = '${e.pesan} (kode: ${e.kode})');
    } catch (e) {
      if (mounted) setState(() => _gagalServer = 'Tidak bisa menghubungi server. ($e)');
    } finally {
      if (mounted) setState(() => _cekServer = false);
    }
  }

  Future<void> _tesJawaban() async {
    setState(() {
      _tesJalan = true;
      _hasilTes = null;
    });
    final jam = Stopwatch()..start();
    try {
      await widget.ai!.tanya('Tes koneksi: jawab satu kata "siap".', const {'tes': true});
      _tesBerhasil = true;
      _hasilTes = 'AI menjawab dalam ${_detik(jam.elapsedMilliseconds)}.';
    } on GagalAi catch (e) {
      _tesBerhasil = false;
      _hasilTes = '${e.pesan} (kode: ${e.kode}, ${_detik(jam.elapsedMilliseconds)})';
    } catch (e) {
      _tesBerhasil = false;
      _hasilTes = 'Gagal: $e';
    }
    if (mounted) setState(() => _tesJalan = false);
  }

  static String _detik(int ms) => '${(ms / 1000).toStringAsFixed(1).replaceAll('.', ',')} detik';

  @override
  Widget build(BuildContext context) {
    final info = _info;
    final siapTes = info != null && !info.versiLama && info.geminiSiap;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Cek koneksi AI', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Warna.tinta)),
          const SizedBox(height: 4),
          const Text('Memeriksa server jago-ai di Supabase dan Gemini, satu per satu.',
              style: TextStyle(color: Warna.tinta2)),
          const SizedBox(height: 16),
          if (widget.ai == null)
            const _Baris(ok: false, judul: 'AI tidak aktif', isi: 'Aplikasi berjalan tanpa server AI.')
          else if (_cekServer)
            const _Memuat('Menghubungi server AI…')
          else if (_gagalServer != null)
            _Baris(ok: false, judul: 'Server jago-ai', isi: _gagalServer!)
          else if (info != null) ...[
            _Baris(ok: true, judul: 'Server jago-ai', isi: 'Tersambung, menjawab dalam ${_detik(info.ms)}.'),
            _Baris(
              ok: !info.versiLama,
              judul: 'Versi kode server',
              isi: info.versiLama
                  ? 'Masih versi lama. Deploy ulang supabase/functions/jago-ai/index.ts supaya scan struk jalan dan AI lebih cepat.'
                  : 'Terbaru (versi ${info.versi}).',
            ),
            if (!info.versiLama)
              _Baris(
                ok: info.geminiSiap,
                judul: 'Kunci Gemini',
                isi: info.geminiSiap ? 'Sudah diatur.' : 'Belum diatur. Isi secret GEMINI_API_KEY di Supabase.',
              ),
          ],
          if (siapTes) ...[
            const SizedBox(height: 8),
            if (_tesJalan)
              const _Memuat('Menunggu jawaban AI…')
            else if (_hasilTes != null)
              _Baris(ok: _tesBerhasil, judul: 'Jawaban AI', isi: _hasilTes!),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _tesJalan ? null : _tesJawaban,
              icon: const Icon(Icons.bolt_outlined),
              label: const Text('Tes kecepatan AI (pakai 1 kuota)'),
            ),
          ],
          if (!_cekServer && widget.ai != null) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _jalankanCekServer,
              icon: const Icon(Icons.refresh),
              label: const Text('Cek ulang'),
            ),
          ],
        ],
      ),
    );
  }
}

class _Memuat extends StatelessWidget {
  const _Memuat(this.teks);
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          const SizedBox.square(
              dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Warna.utama)),
          const SizedBox(width: 12),
          Text(teks, style: const TextStyle(color: Warna.tinta2)),
        ],
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris({required this.ok, required this.judul, required this.isi});
  final bool ok;
  final String judul;
  final String isi;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ok ? Icons.check_circle : Icons.error, color: ok ? Warna.utama : Warna.merah, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(judul, style: const TextStyle(fontWeight: FontWeight.w800, color: Warna.tinta)),
                const SizedBox(height: 2),
                Text(isi, style: const TextStyle(color: Warna.tinta2)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
