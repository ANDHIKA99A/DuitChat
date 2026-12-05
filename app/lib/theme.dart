import 'package:material_ui/material_ui.dart';

/// Warna dari prototipe (lihat prototype/CATATAN-DESAIN.md).
class Warna {
  static const utama = Color(0xFF4A7642); // hijau sage, kontras 5,3:1 dengan putih
  static const utamaGelap = Color(0xFF3B5F34);
  static const latar = Color(0xFFF4F6F1);
  static const tinta = Color(0xFF1F2A1E);
  static const tinta2 = Color(0xFF4F5A52);
  static const garis = Color(0xFFE3E8DE);
  static const merah = Color(0xFFB42318);
  static const merahLembut = Color(0xFFFDE8E4);
  static const mint = Color(0xFFE3EEDC);
  static const mint2 = Color(0xFFF1F6EE);
  static const garisMint = Color(0xFFC5D9BB);
  static const peach2 = Color(0xFFFFF3EA);
  static const garisPeach = Color(0xFFF6C6A7);

  // Aksen kuning: hanya untuk uang yang terkumpul (coretan kalender, ujung progress celengan).
  static const kuning = Color(0xFFF2B53A);
  static const kuningGelap = Color(0xFFC98A12);
  static const jalur = Color(0xFFE6EBE1);
}

ThemeData temaDuitChat() {
  final skema = ColorScheme.fromSeed(
    seedColor: Warna.utama,
    primary: Warna.utama,
    error: Warna.merah,
    surface: Colors.white,
  );
  final sudut = BorderRadius.circular(14);
  return ThemeData(
    colorScheme: skema,
    scaffoldBackgroundColor: Warna.latar,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: sudut),
      enabledBorder: OutlineInputBorder(
        borderRadius: sudut,
        borderSide: const BorderSide(color: Color(0xFF8A918C), width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: sudut),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
  );
}
