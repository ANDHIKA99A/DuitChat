import 'package:material_ui/material_ui.dart';

import '../chat/daftar_perintah.dart';
import '../chat/jago.dart';
import '../theme.dart';
import '../util/ikon3d.dart';

/// Satu topik bantuan: judul, ikon 3D, ringkasan, langkah-langkah bernomor, dan catatan.
class TopikPanduan {
  const TopikPanduan({
    required this.judul,
    required this.ikon,
    required this.ringkas,
    required this.langkah,
    this.catatan,
  });

  final String judul;
  final String ikon;
  final String ringkas;
  final List<String> langkah;
  final String? catatan;
}

const topikPanduan = [
  TopikPanduan(
    judul: 'Catat lewat chat',
    ikon: 'chat',
    ringkas: 'Ketik seperti ngobrol, Jago yang memecahnya.',
    langkah: [
      'Buka menu Chat (gambar Jago di menu bawah).',
      'Ketik seperti ngobrol, misalnya "makan siang 25k, parkir 2rb". Beberapa transaksi sekaligus juga bisa.',
      'Jago menampilkan kartu konfirmasi. Cek nominal, kategori, dompet, dan tanggalnya.',
      'Tekan Simpan. Kalau ada yang salah, tekan Edit dulu.',
    ],
    catatan: 'Penulisan nominal yang dikenali: 25k, 25rb, 4,5jt, goceng, ceban. Kata "kemarin" juga dikenali. '
        'Sebut dompetnya kalau bukan dompet utama, misalnya "kopi 18k pakai gopay".',
  ),
  TopikPanduan(
    judul: 'Scan struk belanja',
    ikon: 'struk',
    ringkas: 'Foto struk, total dan tokonya terisi sendiri.',
    langkah: [
      'Tekan tombol Scan bulat di tengah menu bawah.',
      'Pilih "Foto pakai kamera" atau "Pilih dari galeri".',
      'Tunggu Jago membaca struknya, biasanya 5 sampai 15 detik.',
      'Cek nama toko, daftar barang, dan total yang dibayar.',
      'Tekan "Cek & simpan pengeluaran", ubah kalau perlu, lalu tekan Simpan.',
    ],
    catatan: 'Butuh internet. Foto hanya dikirim ke AI untuk dibaca dan tidak disimpan. '
        'Satu scan memakai 1 dari 30 kuota AI per hari.',
  ),
  TopikPanduan(
    judul: 'Catat manual dengan tombol Catat',
    ikon: 'tunai',
    ringkas: 'Isi form sendiri tanpa chat.',
    langkah: [
      'Di Beranda atau Transaksi, tekan tombol Catat di kanan bawah.',
      'Pilih Pengeluaran atau Pemasukan.',
      'Isi nominal, pilih kategori, dompet, dan tanggal.',
      'Tekan Simpan transaksi.',
      'Untuk mengubah atau menghapus, ketuk transaksinya di daftar.',
    ],
  ),
  TopikPanduan(
    judul: 'Dompet, isi saldo, dan transfer',
    ikon: 'bank',
    ringkas: 'Tunai, rekening bank, dan e-wallet.',
    langkah: [
      'Di Beranda bagian Dompet, tekan "+ Dompet" untuk menambah tunai, bank, atau e-wallet.',
      'Ketuk salah satu dompet untuk mengubah nama, saldo awal, atau mengisi saldo.',
      'Untuk memindahkan uang antardompet, ketik di chat: "transfer 100k dari bca ke gopay".',
    ],
    catatan: 'Transfer dan isi saldo tidak dihitung sebagai pengeluaran atau pemasukan.',
  ),
  TopikPanduan(
    judul: 'Celengan kalender',
    ikon: 'kalender',
    ringkas: 'Target harian, tanggal yang disetor dicoret.',
    langkah: [
      'Buka menu Celengan, lalu tekan Buat target.',
      'Isi nama target, total, nominal per hari, dan tanggal mulai.',
      'Ketuk tanggal di kalender untuk setor, lalu pilih dompet asal uangnya.',
      'Tanggal yang setorannya sudah cukup akan dicoret.',
    ],
    catatan: 'Lewat chat juga bisa: "nabung 10k". Menghapus target mengembalikan semua setorannya ke dompet asal.',
  ),
  TopikPanduan(
    judul: 'Aset dan kekayaan bersih',
    ikon: 'kekayaan',
    ringkas: 'Emas, motor, rumah, dan investasi ikut dihitung.',
    langkah: [
      'Di Beranda bagian Aset, tekan Tambah aset.',
      'Pilih jenisnya: emas, kendaraan, properti, investasi, atau lainnya.',
      'Isi perkiraan nilainya kalau dijual hari ini, lalu simpan.',
    ],
    catatan: 'Kekayaan bersih = saldo semua dompet + uang di celengan + nilai aset. '
        'Tanya Jago: "berapa kekayaan bersihku?"',
  ),
  TopikPanduan(
    judul: 'Laporan dan grafik',
    ikon: 'laporan',
    ringkas: 'Arus uang naik-turun dan diagram per kategori.',
    langkah: [
      'Di Beranda, lihat kartu Arus uang. Pilih 7 hari, Bulan ini, atau 6 bulan.',
      'Ketuk titik di grafik untuk melihat angka hari atau bulan itu.',
      'Tekan "Laporan lengkap" untuk melihat diagram per kategori.',
      'Di halaman laporan, bagikan sebagai teks atau PDF.',
    ],
  ),
  TopikPanduan(
    judul: 'Atur saldo di Beranda',
    ikon: 'ewallet',
    ringkas: 'Pilih angka besar yang tampil, atau sembunyikan.',
    langkah: [
      'Di kartu saldo putih di Beranda, tekan tombol titik tiga.',
      'Pilih total kekayaan bersih, total dompet, satu dompet, atau satu celengan.',
      'Tekan Simpan. Pilihan ini tersimpan di HP.',
      'Tekan ikon mata untuk menyembunyikan semua nominal, misalnya saat HP dipinjam.',
    ],
  ),
  TopikPanduan(
    judul: 'Tanya Jago soal keuanganmu',
    ikon: 'naik',
    ringkas: 'Saldo, kategori paling boros, rata-rata harian.',
    langkah: [
      'Buka Chat, lalu ketik pertanyaan, misalnya "kategori apa paling boros bulan ini?".',
      'Pertanyaan umum seperti saldo dan total dihitung langsung di HP.',
      'Pertanyaan lain dijawab AI dari ringkasan angka, bukan dari catatan per transaksi.',
    ],
    catatan: 'AI bisa dipakai 30 kali sehari, termasuk untuk scan struk.',
  ),
  TopikPanduan(
    judul: 'Hapus riwayat chat dan reset data',
    ikon: 'lainnya',
    ringkas: 'Mulai bersih lagi dari nol.',
    langkah: [
      'Di Beranda, tekan titik tiga di kanan atas.',
      '"Hapus riwayat chat": semua pesan dihapus, transaksinya tetap ada.',
      '"Reset data keuangan": semua transaksi, transfer, celengan, dan aset dihapus. Ketik RESET untuk memastikan.',
    ],
    catatan: 'Reset tidak bisa dibatalkan. Akun dan daftar dompet tetap ada.',
  ),
];

/// Halaman bantuan: daftar topik, diketuk untuk melihat langkah-langkahnya.
class PanduanPage extends StatelessWidget {
  const PanduanPage({super.key});

  static Future<void> buka(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PanduanPage()));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Warna.latar,
      appBar: AppBar(title: const Text('Panduan'), backgroundColor: Warna.latar),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Warna.mint, borderRadius: BorderRadius.circular(20)),
            child: Row(
              children: [
                const Jago(ukuran: 56, senang: true),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text('Pilih topik untuk melihat langkah-langkahnya.',
                      style: TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta)),
                ),
                TextButton(
                  onPressed: () => PerkenalanPage.buka(context),
                  child: const Text('Lihat slide'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: Warna.garisMint, width: 1.5),
            ),
            child: ListTile(
              minTileHeight: 72,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              leading: const KotakIkon3D('chat', ukuran: 44),
              title: const Text('Daftar perintah chat', style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: const Text('Semua kalimat yang dipahami Jago, dikelompokkan per kegunaan.'),
              trailing: const Icon(Icons.chevron_right, color: Warna.tinta2),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DaftarPerintahPage())),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Warna.garis),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  for (var i = 0; i < topikPanduan.length; i++) ...[
                    if (i > 0) const Divider(height: 1, indent: 72, color: Warna.garis),
                    ListTile(
                      minTileHeight: 68,
                      contentPadding: const EdgeInsets.only(left: 14, right: 8),
                      leading: KotakIkon3D(topikPanduan[i].ikon, ukuran: 44),
                      title: Text(topikPanduan[i].judul, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(topikPanduan[i].ringkas),
                      trailing: const Icon(Icons.chevron_right, color: Warna.tinta2),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => DetailPanduanPage(topik: topikPanduan[i])),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Satu artikel bantuan: langkah bernomor seperti halaman bantuan bank digital.
class DetailPanduanPage extends StatelessWidget {
  const DetailPanduanPage({super.key, required this.topik});

  final TopikPanduan topik;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: Colors.white, title: const Text('Panduan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Ikon3D(topik.ikon, ukuran: 72),
          const SizedBox(height: 12),
          Text(topik.judul, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Warna.tinta)),
          const SizedBox(height: 4),
          Text(topik.ringkas, style: const TextStyle(color: Warna.tinta2)),
          const SizedBox(height: 20),
          for (var i = 0; i < topik.langkah.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: Warna.utama, shape: BoxShape.circle),
                    child: Text('${i + 1}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(topik.langkah[i], style: const TextStyle(fontSize: 15, color: Warna.tinta, height: 1.4)),
                    ),
                  ),
                ],
              ),
            ),
          if (topik.catatan != null) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Warna.mint2, borderRadius: BorderRadius.circular(16)),
              child: Text(topik.catatan!, style: const TextStyle(color: Warna.tinta2, height: 1.4)),
            ),
          ],
        ],
      ),
    );
  }
}

class _Slide {
  const _Slide(this.ikon, this.judul, this.teks);
  final String ikon;
  final String judul;
  final String teks;
}

const _slide = [
  _Slide('chat', 'Catat cukup lewat chat',
      'Ketik seperti ngobrol, misalnya "kopi 18k, bensin 50rb". Jago memecahnya jadi transaksi dan minta kamu cek dulu.'),
  _Slide('struk', 'Scan struk belanja',
      'Tekan tombol Scan di tengah menu bawah, lalu foto struknya. Total, toko, dan tanggal terisi sendiri.'),
  _Slide('kalender', 'Celengan kalender',
      'Buat target dengan nominal harian. Tiap kali setor, tanggalnya dicoret di kalender.'),
  _Slide('laporan', 'Grafik dan laporan',
      'Lihat pemasukan dan pengeluaran naik-turun, diagram per kategori, dan laporan PDF.'),
  _Slide('kekayaan', 'Kekayaan bersih',
      'Dompet, celengan, dan aset dijumlah jadi satu angka. Kamu bisa memilih saldo yang tampil di Beranda.'),
];

/// Slide perkenalan yang muncul sekali saat pertama masuk. Bisa dilewati, dan dibuka lagi dari Panduan.
class PerkenalanPage extends StatefulWidget {
  const PerkenalanPage({super.key});

  static Future<void> buka(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const PerkenalanPage()));

  @override
  State<PerkenalanPage> createState() => _PerkenalanPageState();
}

class _PerkenalanPageState extends State<PerkenalanPage> {
  final _halaman = PageController();
  int _aktif = 0;

  @override
  void dispose() {
    _halaman.dispose();
    super.dispose();
  }

  void _lanjut() {
    if (_aktif == _slide.length - 1) {
      Navigator.of(context).pop();
    } else {
      _halaman.nextPage(duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final terakhir = _aktif == _slide.length - 1;
    return Scaffold(
      backgroundColor: Warna.utama,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  child: const Text('Lewati'),
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _halaman,
                onPageChanged: (i) => setState(() => _aktif = i),
                children: [
                  for (final s in _slide)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 168,
                            height: 168,
                            padding: const EdgeInsets.all(30),
                            decoration: const BoxDecoration(color: Color(0x2EFFFFFF), shape: BoxShape.circle),
                            child: Ikon3D(s.ikon, ukuran: 108),
                          ),
                          const SizedBox(height: 32),
                          Text(s.judul,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 12),
                          Text(s.teks,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Color(0xFFF0F6EC), fontSize: 16, height: 1.45)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            ExcludeSemantics(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _slide.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _aktif ? 22 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: i == _aktif ? Colors.white : Colors.white.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
              child: FilledButton(
                onPressed: _lanjut,
                style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Warna.utama),
                child: Text(terakhir ? 'Mulai pakai DuitChat' : 'Lanjut'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
