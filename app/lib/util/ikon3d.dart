import 'package:material_ui/material_ui.dart';

/// Ikon 3D dari 3dicons (CC0). File di assets/ikon/, 128 px WebP.
///
/// Nama yang diawali `logo:` (misalnya `logo:bca`) memakai logo bank/e-wallet di assets/logo/.
class Ikon3D extends StatelessWidget {
  const Ikon3D(this.nama, {super.key, this.ukuran = 40});

  /// Nama file tanpa ekstensi: tunai, bank, ewallet, emas, kendaraan, properti, investasi,
  /// lainnya, kekayaan, laporan, naik, turun, struk, kamera, chat, kalender. Atau `logo:<merek>`.
  final String nama;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    final logo = nama.startsWith('logo:');
    final path = logo ? 'assets/logo/${nama.substring(5)}.webp' : 'assets/ikon/$nama.webp';
    // cacheWidth: gambar disimpan di memori seukuran tampilannya saja, bukan ukuran file penuh.
    final px = (ukuran * MediaQuery.devicePixelRatioOf(context)).round().clamp(16, logo ? 192 : 128);
    return Image.asset(
      path,
      width: ukuran,
      height: ukuran,
      cacheWidth: px,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => SizedBox.square(dimension: ukuran),
    );
  }
}

/// Merek bank/e-wallet yang logonya tersedia, ditebak dari nama dompet. null kalau tidak dikenal.
String? logoDompet(String nama, {String tipe = ''}) {
  final n = nama.toLowerCase();
  bool ada(String pola) => RegExp(pola).hasMatch(n);
  if (ada(r'\bbca\b')) return 'bca';
  if (ada(r'\bbri(mo)?\b')) return 'bri';
  if (ada(r'\bbni\b')) return 'bni';
  if (ada(r'\b(mandiri|livin)\b') && !ada(r'syariah')) return 'mandiri';
  if (ada(r'\bbsi\b|syariah indonesia')) return 'bsi';
  if (ada(r'\bgo ?-?pay\b')) return 'gopay';
  if (ada(r'\bovo\b')) return 'ovo';
  // "Dana" juga kata biasa (dana darurat), jadi hanya untuk dompet bertipe e-wallet.
  if (tipe == 'ewallet' && ada(r'\bdana\b')) return 'dana';
  if (ada(r'\bjago\b')) return 'jago';
  if (ada(r'\b(cimb|octo)\b')) return 'cimb';
  if (ada(r'\bpermata\b')) return 'permata';
  return null;
}

/// Ikon dompet: logo asli kalau namanya dikenali, kalau tidak ikon 3D sesuai tipe.
String ikon3dDompet(String tipe, [String nama = '']) {
  final logo = logoDompet(nama, tipe: tipe);
  if (logo != null) return 'logo:$logo';
  return switch (tipe) {
    'bank' => 'bank',
    'ewallet' => 'ewallet',
    _ => 'tunai',
  };
}

String ikon3dAset(String jenis) => switch (jenis) {
      'emas' => 'emas',
      'kendaraan' => 'kendaraan',
      'properti' => 'properti',
      'investasi' => 'investasi',
      _ => 'lainnya',
    };

/// Kotak lembut berisi ikon 3D atau logo merek, untuk awal baris daftar.
/// Logo (latar transparan) masuk ke kotak hijau muda yang sama dengan ikon 3D, tanpa latar putih.
class KotakIkon3D extends StatelessWidget {
  const KotakIkon3D(this.nama, {super.key, this.ukuran = 44});

  final String nama;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ukuran,
      height: ukuran,
      padding: EdgeInsets.all(ukuran * 0.14),
      decoration: BoxDecoration(color: const Color(0xFFF1F6EE), borderRadius: BorderRadius.circular(ukuran * 0.32)),
      child: Ikon3D(nama, ukuran: ukuran * 0.72),
    );
  }
}
