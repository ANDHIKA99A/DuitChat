import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Lama minimal putaran loading tampil. Server biasanya menjawab dalam sepersekian detik,
/// jadi tanpa ini loading hanya berkedip dan pengguna ragu apakah tombolnya bekerja.
const loadingMinimal = Duration(milliseconds: 800);

/// Lama tanda "Tersimpan" tampil sebelum form ditutup.
const jedaTersimpan = Duration(milliseconds: 550);

/// Dipanggil setelah penyimpanan berhasil: menunggu sisa [loadingMinimal] sejak [sejak] mulai,
/// lalu menjalankan [tandaiBerhasil] (menampilkan "Tersimpan") dan menunggu [jedaTersimpan].
Future<void> jedaSelesai(Stopwatch sejak, VoidCallback tandaiBerhasil) async {
  final sisa = loadingMinimal - sejak.elapsed;
  if (sisa > Duration.zero) await Future<void>.delayed(sisa);
  tandaiBerhasil();
  await Future<void>.delayed(jedaTersimpan);
}

/// Isi tombol simpan: teks biasa, putaran loading + "Menyimpan…", atau centang + "Tersimpan".
/// Putaran dan centang berwarna hijau karena tombol yang sedang nonaktif berlatar abu-abu muda.
class IsiTombol extends StatelessWidget {
  const IsiTombol(
    this.teks, {
    super.key,
    required this.memproses,
    this.berhasil = false,
    this.teksProses = 'Menyimpan…',
  });

  final String teks;
  final bool memproses;
  final bool berhasil;
  final String teksProses;

  @override
  Widget build(BuildContext context) {
    final Widget isi;
    if (berhasil) {
      isi = const Row(
        key: ValueKey('berhasil'),
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle, color: Warna.utama, size: 22),
          SizedBox(width: 10),
          Text('Tersimpan', style: TextStyle(color: Warna.utama, fontWeight: FontWeight.w800)),
        ],
      );
    } else if (memproses) {
      isi = Row(
        key: const ValueKey('proses'),
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2.5, color: Warna.utama),
          ),
          const SizedBox(width: 12),
          Text(teksProses, style: const TextStyle(color: Warna.tinta2)),
        ],
      );
    } else {
      isi = Text(teks, key: const ValueKey('teks'));
    }
    return Semantics(
      liveRegion: memproses || berhasil,
      child: AnimatedSwitcher(duration: const Duration(milliseconds: 180), child: isi),
    );
  }
}
