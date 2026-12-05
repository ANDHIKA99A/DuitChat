import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/layanan_auth.dart';
import '../theme.dart';

/// Format rupiah sederhana: 1500000 -> Rp1.500.000
String rupiah(num n) {
  final s = n.round().abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return '${n < 0 ? '-' : ''}Rp$buf';
}

/// Beranda sementara setelah login. Diganti beranda lengkap (gaya prototipe) di langkah berikutnya.
class BerandaPage extends StatefulWidget {
  const BerandaPage({super.key, required this.layanan});

  final LayananAuth layanan;

  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  late Future<_DataBeranda> _data = _muat();

  Future<_DataBeranda> _muat() async {
    final db = Supabase.instance.client;
    final uid = db.auth.currentUser!.id;
    final profil = await db.from('profiles').select('nama').eq('id', uid).maybeSingle();
    final dompet = await db.from('wallets').select('nama, tipe, saldo_awal').order('created_at');
    final jmlKategori = await db.from('categories').select('id').count(CountOption.exact);
    return _DataBeranda(
      nama: (profil?['nama'] as String?) ?? '',
      dompet: List<Map<String, dynamic>>.from(dompet),
      jumlahKategori: jmlKategori.count,
    );
  }

  Future<void> _keluar() async {
    try {
      await widget.layanan.keluar();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal keluar. Cek koneksi internet, lalu coba lagi.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = Supabase.instance.client.auth.currentUser?.email ?? '';
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Warna.utama,
        foregroundColor: Colors.white,
        title: const Text('DuitChat', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          TextButton.icon(
            onPressed: _keluar,
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            icon: const Icon(Icons.logout),
            label: const Text('Keluar'),
          ),
        ],
      ),
      body: FutureBuilder<_DataBeranda>(
        future: _data,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Data belum bisa dimuat. Cek koneksi internet.', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => setState(() => _data = _muat()),
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            );
          }
          final d = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(d.nama.isEmpty ? 'Halo!' : 'Halo, ${d.nama}!',
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('Masuk sebagai $email', style: const TextStyle(color: Warna.tinta2)),
              const SizedBox(height: 24),
              const Text('Dompet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Card(
                color: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: Warna.garis),
                ),
                child: Column(
                  children: [
                    for (final w in d.dompet)
                      ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Warna.mint,
                          child: Icon(Icons.account_balance_wallet_outlined, color: Warna.utama),
                        ),
                        title: Text(w['nama'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(_labelTipe(w['tipe'] as String)),
                        trailing: Text(rupiah(w['saldo_awal'] as num),
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text('${d.jumlahKategori} kategori siap dipakai.', style: const TextStyle(color: Warna.tinta2)),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Warna.mint, borderRadius: BorderRadius.circular(14)),
                child: const Text(
                  'Ini beranda sementara untuk memastikan login dan database berjalan. '
                  'Beranda lengkap seperti prototipe dibuat di langkah berikutnya.',
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  static String _labelTipe(String t) => switch (t) {
        'tunai' => 'Tunai',
        'bank' => 'Bank',
        'ewallet' => 'E-wallet',
        _ => t,
      };
}

class _DataBeranda {
  _DataBeranda({required this.nama, required this.dompet, required this.jumlahKategori});

  final String nama;
  final List<Map<String, dynamic>> dompet;
  final int jumlahKategori;
}
