import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Konfirmasi hapus riwayat chat. `true` = pengguna setuju.
Future<bool?> konfirmasiHapusChat(BuildContext context) => showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus riwayat chat?'),
        content: const Text(
          'Semua pesan dengan Jago dihapus supaya chat tidak menumpuk. '
          'Transaksi yang sudah dicatat lewat chat tetap ada. Tindakan ini tidak bisa dibatalkan.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            style: TextButton.styleFrom(foregroundColor: Warna.merah),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

/// Konfirmasi reset data keuangan. Pengguna harus mengetik RESET, supaya tidak terhapus karena salah ketuk.
Future<bool?> konfirmasiReset(BuildContext context) =>
    showDialog<bool>(context: context, builder: (_) => const _DialogReset());

class _DialogReset extends StatefulWidget {
  const _DialogReset();

  @override
  State<_DialogReset> createState() => _DialogResetState();
}

class _DialogResetState extends State<_DialogReset> {
  final _ketik = TextEditingController();

  bool get _cocok => _ketik.text.trim().toUpperCase() == 'RESET';

  @override
  void dispose() {
    _ketik.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const tebal = TextStyle(fontWeight: FontWeight.w700);
    return AlertDialog(
      title: const Text('Reset data keuangan?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Yang dihapus:', style: tebal),
            const Text('• Semua transaksi pengeluaran dan pemasukan\n'
                '• Semua transfer dan isi saldo\n'
                '• Semua target celengan dan setorannya\n'
                '• Semua aset\n'
                '• Riwayat chat\n'
                '• Saldo awal semua dompet jadi Rp0'),
            const SizedBox(height: 8),
            const Text('Yang tetap:', style: tebal),
            const Text('• Akun dan daftar dompet\n• Kata yang sudah diingat Jago'),
            const SizedBox(height: 12),
            const Text('Data yang dihapus tidak bisa dikembalikan. Ketik RESET untuk melanjutkan.',
                style: TextStyle(color: Warna.merah)),
            const SizedBox(height: 8),
            TextField(
              controller: _ketik,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(hintText: 'RESET'),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
        TextButton(
          onPressed: _cocok ? () => Navigator.pop(context, true) : null,
          style: TextButton.styleFrom(foregroundColor: Warna.merah),
          child: const Text('Reset'),
        ),
      ],
    );
  }
}
