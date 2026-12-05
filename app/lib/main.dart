import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (AppConfig.isLengkap) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
    );
  }
  runApp(const DuitChatApp());
}

/// Hijau sage yang sama dengan prototipe (lihat prototype/CATATAN-DESAIN.md).
const warnaUtama = Color(0xFF4A7642);

class DuitChatApp extends StatelessWidget {
  const DuitChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DuitChat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: warnaUtama, primary: warnaUtama),
        scaffoldBackgroundColor: const Color(0xFFF4F6F1),
      ),
      home: AppConfig.isLengkap ? const StatusKoneksiPage() : const ConfigKurangPage(),
    );
  }
}

/// Muncul kalau aplikasi dijalankan tanpa --dart-define-from-file=env.json.
class ConfigKurangPage extends StatelessWidget {
  const ConfigKurangPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Pengaturan Supabase belum ada',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              SizedBox(height: 12),
              Text('Jalankan aplikasi dengan perintah:\n'
                  'flutter run --dart-define-from-file=env.json\n\n'
                  'File env.json dibuat dari contoh env.example.json.'),
            ],
          ),
        ),
      ),
    );
  }
}

/// Layar sementara: memastikan aplikasi bisa menghubungi server Supabase.
/// Diganti layar login di langkah berikutnya.
class StatusKoneksiPage extends StatefulWidget {
  const StatusKoneksiPage({super.key});

  @override
  State<StatusKoneksiPage> createState() => _StatusKoneksiPageState();
}

enum _Status { memeriksa, tersambung, gagal }

class _StatusKoneksiPageState extends State<StatusKoneksiPage> {
  _Status _status = _Status.memeriksa;
  String _detail = '';

  @override
  void initState() {
    super.initState();
    _periksa();
  }

  Future<void> _periksa() async {
    setState(() {
      _status = _Status.memeriksa;
      _detail = '';
    });
    try {
      await Supabase.instance.client.from('categories').select('id').limit(1);
      // Kalau ini berhasil tanpa login, berarti data terbuka untuk umum: harus diperbaiki.
      setState(() {
        _status = _Status.gagal;
        _detail = 'Server menjawab, tapi data bisa dibaca tanpa login. Cek izin tabel di Supabase.';
      });
    } on PostgrestException catch (e) {
      // 42501 = permission denied: server terjangkau dan data terkunci untuk yang belum login.
      final aman = e.code == '42501';
      setState(() {
        _status = aman ? _Status.tersambung : _Status.gagal;
        _detail = aman
            ? 'Server Supabase menjawab. Data terkunci sampai kamu login.'
            : 'Server menjawab dengan error: ${e.message}';
      });
    } catch (e) {
      setState(() {
        _status = _Status.gagal;
        _detail = 'Tidak bisa menghubungi server. Cek koneksi internet.\n($e)';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final (judul, ikon, warna) = switch (_status) {
      _Status.memeriksa => ('Memeriksa koneksi...', Icons.sync, Colors.grey.shade700),
      _Status.tersambung => ('Tersambung ke Supabase', Icons.check_circle, warnaUtama),
      _Status.gagal => ('Belum tersambung', Icons.error, const Color(0xFFB42318)),
    };
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('DuitChat', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
              const SizedBox(height: 24),
              Row(children: [
                Icon(ikon, color: warna, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(judul,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: warna)),
                ),
              ]),
              const SizedBox(height: 8),
              Text(_detail),
              const SizedBox(height: 24),
              if (_status != _Status.memeriksa)
                FilledButton(onPressed: _periksa, child: const Text('Periksa lagi')),
            ],
          ),
        ),
      ),
    );
  }
}
