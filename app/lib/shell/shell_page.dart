import 'package:material_ui/material_ui.dart';

import '../auth/layanan_auth.dart';
import '../beranda/beranda_page.dart';
import '../data/model.dart';
import '../data/repo_keuangan.dart';
import '../data/toko_keuangan.dart';
import '../theme.dart';
import '../transaksi/form_transaksi.dart';
import '../transaksi/transaksi_page.dart';

/// Kerangka setelah login: menu bawah Beranda · Catat · Transaksi.
/// Menu Celengan dan Lainnya ditambahkan saat fiturnya sudah dibuat.
class ShellPage extends StatefulWidget {
  const ShellPage({super.key, required this.layanan, this.repo});

  final LayananAuth layanan;

  /// Bisa diganti versi palsu saat test.
  final RepoKeuangan? repo;

  @override
  State<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends State<ShellPage> {
  late final TokoKeuangan _toko = TokoKeuangan(widget.repo ?? RepoSupabase())..muat();
  int _tab = 0; // 0 = Beranda, 1 = Transaksi
  Jenis _jenisTransaksi = Jenis.keluar;

  @override
  void dispose() {
    _toko.dispose();
    super.dispose();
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

  void _catat() {
    if (_toko.status != StatusMuat.siap) return;
    // Di tab Pemasukan, tombol Catat langsung membuka form pemasukan.
    bukaFormTransaksi(context, _toko, jenis: _tab == 1 ? _jenisTransaksi : Jenis.keluar);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Warna.latar,
        surfaceTintColor: Colors.transparent,
        title: Text(_tab == 0 ? 'DuitChat' : 'Transaksi',
            style: const TextStyle(fontWeight: FontWeight.w800, color: Warna.tinta)),
        actions: [
          TextButton.icon(onPressed: _keluar, icon: const Icon(Icons.logout), label: const Text('Keluar')),
          const SizedBox(width: 4),
        ],
      ),
      body: ListenableBuilder(
        listenable: _toko,
        builder: (context, _) {
          final kosong = _toko.kategori.isEmpty && _toko.dompet.isEmpty;
          if (_toko.status == StatusMuat.memuat && kosong) {
            return const Center(child: CircularProgressIndicator());
          }
          if (_toko.status == StatusMuat.gagal && kosong) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Data belum bisa dimuat. Cek koneksi internet.', textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: _toko.muat, child: const Text('Coba lagi')),
                  ],
                ),
              ),
            );
          }
          return IndexedStack(
            index: _tab,
            children: [
              BerandaPage(toko: _toko, onLihatSemua: () => setState(() => _tab = 1)),
              TransaksiPage(
                toko: _toko,
                jenis: _jenisTransaksi,
                onGantiJenis: (j) => setState(() => _jenisTransaksi = j),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        selectedIndex: _tab == 0 ? 0 : 2,
        onDestinationSelected: (i) {
          if (i == 1) {
            _catat();
          } else {
            setState(() => _tab = i == 0 ? 0 : 1);
          }
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(color: Warna.utama, shape: BoxShape.circle),
              child: const Icon(Icons.add, color: Colors.white, size: 28),
            ),
            label: 'Catat',
            tooltip: 'Catat transaksi',
          ),
          const NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Transaksi',
          ),
        ],
      ),
    );
  }
}
