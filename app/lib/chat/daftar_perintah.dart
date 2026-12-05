import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../util/ikon3d.dart';

/// Apa yang terjadi saat perintah dikirim. Dipakai test untuk memastikan daftarnya benar.
enum HasilPerintah { catat, transfer, nabung, laporan, tanya }

class Perintah {
  const Perintah(this.contoh, this.arti, this.hasil);

  /// Kalimat contoh yang bisa langsung dikirim/diubah.
  final String contoh;

  /// Apa yang dicek atau dicatat oleh perintah ini.
  final String arti;
  final HasilPerintah hasil;
}

class KelompokPerintah {
  const KelompokPerintah(this.judul, this.ikon, this.keterangan, this.perintah);

  final String judul;
  final String ikon;
  final String keterangan;
  final List<Perintah> perintah;
}

/// Semua contoh di sini dijawab langsung di HP (tanpa AI), jadi hasilnya cepat.
const daftarPerintah = [
  KelompokPerintah('Catat pengeluaran', 'turun', 'Muncul kartu konfirmasi dulu, lalu disimpan sebagai pengeluaran.', [
    Perintah('kopi 18k', 'Satu pengeluaran, kategorinya ditebak otomatis', HasilPerintah.catat),
    Perintah('bensin 50k, parkir 2rb', 'Beberapa pengeluaran sekaligus', HasilPerintah.catat),
    Perintah('kopi 18k pakai gopay', 'Sebut dompetnya kalau bukan dompet utama', HasilPerintah.catat),
    Perintah('kemarin beli beras 60rb', 'Pengeluaran kemarin', HasilPerintah.catat),
    Perintah('tgl 3 bayar listrik 150rb', 'Pengeluaran di tanggal tertentu', HasilPerintah.catat),
  ]),
  KelompokPerintah('Catat pemasukan', 'naik', 'Gaji, bonus, atau uang masuk lainnya.', [
    Perintah('gajian 4,5jt', 'Pemasukan gaji', HasilPerintah.catat),
    Perintah('bonus 500rb', 'Pemasukan lain-lain', HasilPerintah.catat),
  ]),
  KelompokPerintah('Dompet dan transfer', 'bank', 'Memindahkan uang tidak dihitung sebagai pengeluaran.', [
    Perintah('transfer 100k dari bca ke gopay', 'Pindah uang antardompet', HasilPerintah.transfer),
    Perintah('isi saldo gopay 50rb', 'Tambah saldo dompet dari luar DuitChat', HasilPerintah.transfer),
  ]),
  KelompokPerintah('Celengan', 'kalender', 'Uang diambil dari dompet dan tanggalnya dicoret di kalender.', [
    Perintah('nabung 10k', 'Setor ke target celengan hari ini', HasilPerintah.nabung),
    Perintah('nabung 20rb hp baru pakai gopay', 'Pilih target dan dompet asal uangnya', HasilPerintah.nabung),
  ]),
  KelompokPerintah('Cek saldo dan kekayaan', 'kekayaan', 'Untuk mengecek uang yang kamu punya sekarang.', [
    Perintah('saldo semua dompet berapa?', 'Saldo tiap dompet dan totalnya', HasilPerintah.tanya),
    Perintah('saldo gopay berapa?', 'Saldo satu dompet', HasilPerintah.tanya),
    Perintah('berapa kekayaan bersihku?', 'Dompet + celengan + aset', HasilPerintah.tanya),
  ]),
  KelompokPerintah('Cek pengeluaran dan pemasukan', 'laporan', 'Untuk mengecek uang keluar dan masuk per periode.', [
    Perintah('pengeluaran hari ini berapa?', 'Total pengeluaran hari ini', HasilPerintah.tanya),
    Perintah('pengeluaran bulan ini berapa?', 'Total pengeluaran bulan ini', HasilPerintah.tanya),
    Perintah('pemasukan bulan lalu berapa?', 'Total pemasukan bulan lalu', HasilPerintah.tanya),
    Perintah('berapa habis buat makan minggu ini?', 'Pengeluaran satu kategori', HasilPerintah.tanya),
    Perintah('kategori apa paling boros bulan ini?', 'Kategori dengan pengeluaran terbesar', HasilPerintah.tanya),
    Perintah('rata-rata pengeluaran per hari?', 'Rata-rata pengeluaran harian', HasilPerintah.tanya),
  ]),
  KelompokPerintah('Laporan', 'struk', 'Ringkasan dan diagram per kategori, bisa dibagikan sebagai PDF.', [
    Perintah('laporan minggu ini', 'Laporan 7 hari terakhir', HasilPerintah.laporan),
    Perintah('laporan bulan ini', 'Laporan bulan berjalan', HasilPerintah.laporan),
    Perintah('laporan bulan lalu', 'Laporan bulan sebelumnya', HasilPerintah.laporan),
  ]),
];

/// Lembar daftar perintah di chat. Mengembalikan contoh yang diketuk (untuk diisi ke kotak ketik).
Future<String?> bukaDaftarPerintah(BuildContext context) => showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Warna.latar,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        builder: (c, gulir) => IsiDaftarPerintah(
          pengendali: gulir,
          onPilih: (teks) => Navigator.pop(c, teks),
        ),
      ),
    );

/// Halaman daftar perintah (dari Panduan). Contoh di sini hanya untuk dibaca.
class DaftarPerintahPage extends StatelessWidget {
  const DaftarPerintahPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Warna.latar,
      appBar: AppBar(title: const Text('Daftar perintah chat'), backgroundColor: Warna.latar),
      body: const IsiDaftarPerintah(),
    );
  }
}

class IsiDaftarPerintah extends StatelessWidget {
  const IsiDaftarPerintah({super.key, this.onPilih, this.pengendali});

  /// Kalau diisi, contoh bisa diketuk untuk dipakai di kotak ketik.
  final ValueChanged<String>? onPilih;
  final ScrollController? pengendali;

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: pengendali,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        if (onPilih != null) ...[
          const Text('Daftar perintah',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Warna.tinta)),
          const SizedBox(height: 4),
        ],
        Text(
          onPilih != null
              ? 'Ketuk contoh untuk memakainya, lalu ubah angkanya sebelum dikirim.'
              : 'Ketik kalimat seperti contoh ini di Chat. Angka dan nama barangnya bebas diganti.',
          style: const TextStyle(color: Warna.tinta2),
        ),
        const SizedBox(height: 6),
        const Text(
          'Semua perintah ini dijawab langsung di HP tanpa AI, jadi hasilnya instan.',
          style: TextStyle(fontSize: 13, color: Warna.utama, fontWeight: FontWeight.w700),
        ),
        for (final k in daftarPerintah) ...[
          const SizedBox(height: 18),
          Row(
            children: [
              KotakIkon3D(k.ikon, ukuran: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(k.judul, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Warna.tinta)),
                    Text(k.keterangan, style: const TextStyle(fontSize: 13, color: Warna.tinta2)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Warna.garis),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  for (var i = 0; i < k.perintah.length; i++) ...[
                    if (i > 0) const Divider(height: 1, color: Warna.garis),
                    ListTile(
                      onTap: onPilih == null ? null : () => onPilih!(k.perintah[i].contoh),
                      title: Text('"${k.perintah[i].contoh}"',
                          style: const TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta)),
                      subtitle: Text(k.perintah[i].arti),
                      trailing: onPilih == null ? null : const Icon(Icons.north_west, size: 18, color: Warna.tinta2),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
