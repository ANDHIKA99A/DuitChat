import 'package:material_ui/material_ui.dart';

import '../auth/layanan_auth.dart';
import '../beranda/beranda_page.dart';
import '../celengan/celengan_page.dart';
import '../chat/chat_page.dart';
import '../chat/jago.dart';
import '../chat/layanan_ai.dart';
import '../chat/pengendali_chat.dart';
import '../data/model.dart';
import '../data/pesan_error.dart';
import '../data/repo_keuangan.dart';
import '../data/toko_keuangan.dart';
import '../theme.dart';
import '../transaksi/form_transaksi.dart';
import '../transaksi/transaksi_page.dart';
import 'dialog_data.dart';

enum Tab { beranda, transaksi, chat, celengan }

enum _Menu { hapusChat, reset, keluar }

/// Kerangka setelah login: menu bawah Beranda · Transaksi · Chat · Celengan (Chat di tengah, seperti prototipe).
class ShellPage extends StatefulWidget {
  const ShellPage({super.key, required this.layanan, this.repo, this.ai});

  final LayananAuth layanan;

  /// Bisa diganti versi palsu saat test.
  final RepoKeuangan? repo;

  /// AI untuk chat. Bawaan: Edge Function Supabase (kalau repo asli), tanpa AI saat test dengan repo palsu.
  final LayananAi? ai;

  @override
  State<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends State<ShellPage> {
  late final TokoKeuangan _toko = TokoKeuangan(widget.repo ?? RepoSupabase())..muat();
  late final PengendaliChat _chat =
      PengendaliChat(_toko, ai: widget.ai ?? (widget.repo == null ? LayananAiSupabase() : null));
  Tab _tab = Tab.beranda;
  Jenis _jenisTransaksi = Jenis.keluar;

  /// Chat baru dibuat saat pertama kali dibuka, supaya riwayatnya tidak dimuat kalau tidak dipakai.
  bool _chatPernahDibuka = false;

  @override
  void dispose() {
    _chat.dispose();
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

  void _pesan(String teks) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));

  Future<void> _pilihMenu(_Menu m) async {
    switch (m) {
      case _Menu.keluar:
        await _keluar();
      case _Menu.hapusChat:
        if (await konfirmasiHapusChat(context) != true) return;
        try {
          await _chat.hapusRiwayat();
          if (mounted) _pesan('Riwayat chat dihapus.');
        } catch (e) {
          if (mounted) _pesan(pesanErrorData(e, aksi: 'menghapus'));
        }
      case _Menu.reset:
        if (await konfirmasiReset(context) != true) return;
        try {
          await _toko.resetDataKeuangan();
          _chat.kosongkan();
          if (mounted) _pesan('Data keuangan direset. Mulai lagi dari nol.');
        } catch (e) {
          if (mounted) _pesan(pesanErrorData(e, aksi: 'mereset data'));
        }
    }
  }

  void _pindah(Tab t) {
    // Pesan bawah dari tab lain (mis. "Transaksi dihapus.") jangan sampai menutupi kotak ketik chat.
    if (t == Tab.chat) ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() {
      _tab = t;
      if (t == Tab.chat) _chatPernahDibuka = true;
    });
  }

  void _catatManual() {
    if (_toko.status != StatusMuat.siap) return;
    // Di tab Pemasukan, tombol Catat langsung membuka form pemasukan.
    bukaFormTransaksi(context, _toko, jenis: _tab == Tab.transaksi ? _jenisTransaksi : Jenis.keluar);
  }

  PreferredSizeWidget _appBar() {
    final judul = switch (_tab) {
      Tab.beranda => const Text('DuitChat'),
      Tab.transaksi => const Text('Transaksi'),
      Tab.celengan => const Text('Celengan'),
      Tab.chat => const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Jago(ukuran: 32, senang: true),
            SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Jago'),
                Text('Asisten pencatat',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Warna.tinta2)),
              ],
            ),
          ],
        ),
    };
    return AppBar(
      backgroundColor: _tab == Tab.chat ? Colors.white : Warna.latar,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Warna.tinta),
      title: judul,
      actions: [
        if (_tab == Tab.beranda || _tab == Tab.chat)
          PopupMenuButton<_Menu>(
            tooltip: 'Menu lainnya',
            onSelected: _pilihMenu,
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: _Menu.hapusChat,
                child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.delete_sweep_outlined),
                    title: Text('Hapus riwayat chat')),
              ),
              if (_tab == Tab.beranda) ...[
                const PopupMenuItem(
                  value: _Menu.reset,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.restart_alt, color: Warna.merah),
                    title: Text('Reset data keuangan', style: TextStyle(color: Warna.merah)),
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: _Menu.keluar,
                  child: ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.logout), title: Text('Keluar')),
                ),
              ],
            ],
          ),
        const SizedBox(width: 4),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _appBar(),
      floatingActionButton: _tab == Tab.chat || _tab == Tab.celengan
          ? null
          : FloatingActionButton.extended(
              onPressed: _catatManual,
              icon: const Icon(Icons.add),
              label: const Text('Catat'),
              backgroundColor: Warna.utama,
              foregroundColor: Colors.white,
            ),
      body: ListenableBuilder(
        listenable: _toko,
        // Tab-tab diberikan sebagai `child`: saat data berubah, kerangka ini tidak membangun ulang
        // semuanya. Tiap tab sudah mendengarkan perubahan datanya sendiri.
        child: IndexedStack(
          index: _tab.index,
          children: [
            BerandaPage(toko: _toko, onLihatSemua: () => _pindah(Tab.transaksi)),
            TransaksiPage(
              toko: _toko,
              jenis: _jenisTransaksi,
              onGantiJenis: (j) => setState(() => _jenisTransaksi = j),
            ),
            _chatPernahDibuka ? ChatPage(chat: _chat) : const SizedBox.shrink(),
            CelenganPage(toko: _toko),
          ],
        ),
        builder: (context, tab) {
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
          return tab!;
        },
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        selectedIndex: _tab.index,
        onDestinationSelected: (i) => _pindah(Tab.values[i]),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Transaksi',
          ),
          NavigationDestination(
            icon: Jago(ukuran: 34),
            selectedIcon: Jago(ukuran: 34, senang: true),
            label: 'Chat',
            tooltip: 'Chat dengan Jago',
          ),
          NavigationDestination(
            icon: Icon(Icons.savings_outlined),
            selectedIcon: Icon(Icons.savings),
            label: 'Celengan',
          ),
        ],
      ),
    );
  }
}
