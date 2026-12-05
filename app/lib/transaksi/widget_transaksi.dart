import 'package:material_ui/material_ui.dart';

import '../data/model.dart';
import '../data/toko_keuangan.dart';
import '../theme.dart';
import '../util/format.dart';

/// Ikon Material untuk kode `ikon` di tabel categories.
IconData ikonKategori(String kode) => switch (kode) {
      'makan' => Icons.restaurant,
      'jajan' => Icons.local_cafe_outlined,
      'pokok' => Icons.shopping_basket_outlined,
      'transport' => Icons.two_wheeler,
      'tagihan' => Icons.receipt_long_outlined,
      'belanja' => Icons.shopping_bag_outlined,
      'kesehatan' => Icons.medical_services_outlined,
      'hiburan' => Icons.movie_outlined,
      'pendidikan' => Icons.school_outlined,
      'gaji' => Icons.work_outline,
      'saku' => Icons.volunteer_activism_outlined,
      'usaha' => Icons.storefront_outlined,
      'bonus' => Icons.redeem_outlined,
      _ => Icons.more_horiz,
    };

/// Kotak ikon kategori berwarna lembut, seperti di prototipe.
class IkonKategori extends StatelessWidget {
  const IkonKategori({super.key, required this.kategori, this.ukuran = 42});

  final Kategori? kategori;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    final warna = kategori?.warna ?? const Color(0xFF6B7280);
    return Container(
      width: ukuran,
      height: ukuran,
      decoration: BoxDecoration(
        color: Color.alphaBlend(warna.withValues(alpha: 0.14), Colors.white),
        borderRadius: BorderRadius.circular(ukuran / 3),
      ),
      child: Icon(ikonKategori(kategori?.ikon ?? 'lain'), color: warna, size: ukuran * 0.52),
    );
  }
}

/// Nominal dengan tanda dan warna: +Rp25.000 (hijau) atau −Rp18.000 (merah).
class NominalBertanda extends StatelessWidget {
  const NominalBertanda({super.key, required this.jenis, required this.nominal, this.ukuran = 15});

  final Jenis jenis;
  final int nominal;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    final masuk = jenis == Jenis.masuk;
    return Text(
      '${masuk ? '+' : '−'}${rupiah(nominal)}',
      style: TextStyle(
        fontSize: ukuran,
        fontWeight: FontWeight.w800,
        color: masuk ? Warna.utama : Warna.merah,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

/// Satu baris transaksi: ikon, judul, "Kategori · Dompet", dan nominal.
class BarisTransaksi extends StatelessWidget {
  const BarisTransaksi({
    super.key,
    required this.toko,
    required this.transaksi,
    required this.onTap,
    this.tampilkanTanggal = false,
  });

  final TokoKeuangan toko;
  final Transaksi transaksi;
  final VoidCallback onTap;
  final bool tampilkanTanggal;

  @override
  Widget build(BuildContext context) {
    final t = transaksi;
    final k = toko.kategoriById(t.kategoriId);
    final meta = [
      k?.nama ?? 'Tanpa kategori',
      toko.dompetById(t.dompetId)?.nama ?? 'Dompet terhapus',
      if (tampilkanTanggal) tanggalRelatif(t.tanggal),
    ].join(' · ');
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              IkonKategori(kategori: k),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(toko.judul(t),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta)),
                    const SizedBox(height: 2),
                    Text(meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: Warna.tinta2)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              NominalBertanda(jenis: t.jenis, nominal: t.nominal),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu putih bergaris tipis untuk membungkus daftar.
class KartuDaftar extends StatelessWidget {
  const KartuDaftar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Warna.garis),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const Divider(height: 1, thickness: 1, color: Color(0xFFEEF1EA)),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// Kotak "belum ada data" bergaris putus-putus, dengan tombol aksi.
class KotakKosong extends StatelessWidget {
  const KotakKosong({super.key, required this.judul, required this.teks, this.aksi});

  final String judul;
  final String teks;
  final Widget? aksi;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Warna.garisMint, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(judul, style: const TextStyle(fontWeight: FontWeight.w800, color: Warna.tinta)),
          const SizedBox(height: 4),
          Text(teks, style: const TextStyle(color: Warna.tinta2)),
          if (aksi != null) ...[const SizedBox(height: 12), aksi!],
        ],
      ),
    );
  }
}
