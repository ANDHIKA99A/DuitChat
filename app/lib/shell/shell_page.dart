import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../auth/layanan_auth.dart';
import '../beranda/beranda_page.dart';
import '../celengan/celengan_page.dart';
import '../chat/chat_page.dart';
import '../chat/jago.dart';
import '../chat/cek_ai.dart';
import '../chat/layanan_ai.dart';
import '../chat/pengendali_chat.dart';
import '../data/model.dart';
import '../data/pengaturan.dart';
import '../data/pesan_error.dart';
import '../data/repo_keuangan.dart';
import '../data/toko_keuangan.dart';
import '../panduan/panduan.dart';
import '../scan/scan_struk.dart';
import '../theme.dart';
import '../transaksi/form_transaksi.dart';
import '../transaksi/transaksi_page.dart';
import 'dialog_data.dart';

enum Tab { beranda, transaksi, chat, celengan }

enum _Menu { panduan, cekAi, hapusChat, reset, keluar }

/// Kerangka setelah login: menu bawah Beranda · Transaksi · [Scan] · Chat · Celengan.
/// Scan bukan halaman: tombol bulat di tengah yang langsung membuka kamera atau galeri.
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
  late final LayananAi? _ai = widget.ai ?? (widget.repo == null ? LayananAiSupabase() : null);
  late final PengendaliChat _chat = PengendaliChat(_toko, ai: _ai);
  final Pengaturan _atur = Pengaturan();
  Tab _tab = Tab.beranda;
  Jenis _jenisTransaksi = Jenis.keluar;

  /// Chat baru dibuat saat pertama kali dibuka, supaya riwayatnya tidak dimuat kalau tidak dipakai.
  bool _chatPernahDibuka = false;

  @override
  void initState() {
    super.initState();
    // Nyalakan server AI sejak awal, supaya pesan chat pertama tidak menunggu server bangun (cold start).
    _panaskan();
    _siklus = AppLifecycleListener(
      onResume: () {
        _panaskan();
        _aturJagaHangat();
      },
      onPause: () => _jagaHangat?.cancel(),
    );
    _atur.muat().then((_) {
      // Slide perkenalan hanya sekali per HP, langsung ditandai supaya tidak muncul lagi walau dilewati.
      if (!mounted || _atur.panduanDilihat) return;
      _atur.tandaiPanduanDilihat();
      PerkenalanPage.buka(context);
    });
  }

  @override
  void dispose() {
    _jagaHangat?.cancel();
    _siklus.dispose();
    _chat.dispose();
    _toko.dispose();
    _atur.dispose();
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
      case _Menu.panduan:
        await PanduanPage.buka(context);
      case _Menu.cekAi:
        await bukaCekAi(context, _ai);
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

  late final AppLifecycleListener _siklus;
  Timer? _jagaHangat;
  DateTime? _terakhirPanas;

  /// Menyalakan server AI (tanpa Gemini, tanpa kuota). Paling sering sekali per menit.
  void _panaskan() {
    final ai = _ai;
    if (ai == null) return;
    final kini = DateTime.now();
    if (_terakhirPanas != null && kini.difference(_terakhirPanas!) < const Duration(minutes: 1)) return;
    _terakhirPanas = kini;
    ai.cekServer().ignore();
  }

  /// Selama tab Chat terbuka, server dijaga tetap menyala supaya jawaban AI tidak kadang lambat.
  void _aturJagaHangat() {
    _jagaHangat?.cancel();
    _jagaHangat = _tab == Tab.chat && _ai != null
        ? Timer.periodic(const Duration(minutes: 2), (_) => _panaskan())
        : null;
  }

  void _pindah(Tab t) {
    // Pesan bawah dari tab lain (mis. "Transaksi dihapus.") jangan sampai menutupi kotak ketik chat.
    if (t == Tab.chat) ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() {
      _tab = t;
      if (t == Tab.chat) _chatPernahDibuka = true;
    });
    if (t == Tab.chat) _panaskan();
    _aturJagaHangat();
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
    // Di Beranda, bilah atas ikut hijau supaya menyatu dengan header.
    final hijau = _tab == Tab.beranda;
    return AppBar(
      backgroundColor: hijau ? Warna.utama : (_tab == Tab.chat ? Colors.white : Warna.latar),
      foregroundColor: hijau ? Colors.white : null,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: hijau ? Colors.white : Warna.tinta),
      title: judul,
      actions: [
        if (_tab == Tab.beranda || _tab == Tab.chat)
          PopupMenuButton<_Menu>(
            tooltip: 'Menu lainnya',
            onSelected: _pilihMenu,
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: _Menu.panduan,
                child: ListTile(
                    contentPadding: EdgeInsets.zero, leading: Icon(Icons.help_outline), title: Text('Panduan')),
              ),
              const PopupMenuItem(
                value: _Menu.cekAi,
                child: ListTile(
                    contentPadding: EdgeInsets.zero, leading: Icon(Icons.wifi_tethering), title: Text('Cek koneksi AI')),
              ),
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
            BerandaPage(
              toko: _toko,
              pengaturan: _atur,
              onLihatSemua: () => _pindah(Tab.transaksi),
              onBukaTransaksi: (j) {
                _jenisTransaksi = j;
                _pindah(Tab.transaksi);
              },
              onBukaCelengan: () => _pindah(Tab.celengan),
            ),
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
      bottomNavigationBar: _MenuBawah(
        tab: _tab,
        onTab: _pindah,
        onScan: () {
          _panaskan();
          bukaScanStruk(context, _toko, _ai);
        },
      ),
    );
  }
}

/// Menu bawah lima tombol. Scan di tengah: lingkaran hijau yang menonjol ke atas.
class _MenuBawah extends StatelessWidget {
  const _MenuBawah({required this.tab, required this.onTab, required this.onScan});

  final Tab tab;
  final ValueChanged<Tab> onTab;
  final VoidCallback onScan;

  Widget _item(Tab t, Widget ikon, Widget ikonAktif, String label) => _ItemMenu(
        ikon: ikon,
        ikonAktif: ikonAktif,
        label: label,
        aktif: tab == t,
        onTap: () => onTab(t),
      );

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Warna.garis)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 72,
          child: Row(
            children: [
              _item(Tab.beranda, const Icon(Icons.home_outlined), const Icon(Icons.home), 'Beranda'),
              _item(Tab.transaksi, const Icon(Icons.receipt_long_outlined), const Icon(Icons.receipt_long), 'Transaksi'),
              Expanded(child: _TombolScan(onTap: onScan)),
              _item(Tab.chat, const Jago(ukuran: 30), const Jago(ukuran: 30, senang: true), 'Chat'),
              _item(Tab.celengan, const Icon(Icons.savings_outlined), const Icon(Icons.savings), 'Celengan'),
            ],
          ),
        ),
      ),
    );
  }
}

class _ItemMenu extends StatelessWidget {
  const _ItemMenu({
    required this.ikon,
    required this.ikonAktif,
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  final Widget ikon;
  final Widget ikonAktif;
  final String label;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: aktif,
        label: label,
        excludeSemantics: true,
        child: InkResponse(
          onTap: onTap,
          radius: 36,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 56,
                height: 32,
                decoration: BoxDecoration(
                  color: aktif ? Warna.mint : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: IconTheme(
                  data: IconThemeData(color: aktif ? Warna.utama : Warna.tinta2, size: 24),
                  child: Center(child: aktif ? ikonAktif : ikon),
                ),
              ),
              const SizedBox(height: 4),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: aktif ? FontWeight.w800 : FontWeight.w600,
                    color: aktif ? Warna.tinta : Warna.tinta2,
                  )),
            ],
          ),
        ),
      ),
    );
  }
}

class _TombolScan extends StatelessWidget {
  const _TombolScan({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Scan struk',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            // Naik 18 px dari garis atas menu supaya menonjol; cincin putih memisahkannya dari isi halaman.
            Positioned(
              top: -18,
              child: Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: Warna.utama,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 4),
                  boxShadow: const [BoxShadow(color: Color(0x29000000), blurRadius: 10, offset: Offset(0, 3))],
                ),
                child: const Icon(Icons.document_scanner_outlined, color: Colors.white, size: 26),
              ),
            ),
            const Positioned(
              bottom: 9,
              child: Text('Scan',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Warna.utama)),
            ),
          ],
        ),
      ),
    );
  }
}
