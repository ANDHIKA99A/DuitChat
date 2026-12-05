import 'package:supabase_flutter/supabase_flutter.dart';

/// Aturan isian form Masuk/Daftar. Mengembalikan pesan error, atau null kalau benar.
class Validasi {
  static final _polaEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return 'Email belum diisi.';
    if (!_polaEmail.hasMatch(s)) return 'Format email belum benar, contoh: nama@gmail.com';
    return null;
  }

  static String? passwordMasuk(String? v) {
    if ((v ?? '').isEmpty) return 'Password belum diisi.';
    return null;
  }

  static String? passwordDaftar(String? v) {
    final s = v ?? '';
    if (s.isEmpty) return 'Password belum diisi.';
    if (s.length < 8) return 'Password minimal 8 karakter.';
    return null;
  }

  static String? nama(String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return 'Nama belum diisi.';
    if (s.length > 60) return 'Nama maksimal 60 karakter.';
    return null;
  }
}

/// Ubah error dari Supabase Auth menjadi kalimat yang mudah dipahami.
String pesanErrorAuth(Object e) {
  if (e is AuthRetryableFetchException) {
    return 'Tidak bisa menghubungi server. Cek koneksi internet, lalu coba lagi.';
  }
  if (e is AuthException) {
    switch (e.code) {
      case 'invalid_credentials':
        return 'Email atau password salah.';
      case 'email_not_confirmed':
        return 'Email belum dikonfirmasi. Buka link konfirmasi di email kamu dulu.';
      case 'user_already_exists':
      case 'email_exists':
        return 'Email ini sudah terdaftar. Silakan masuk.';
      case 'weak_password':
        return 'Password terlalu lemah. Pakai minimal 8 karakter dengan campuran huruf dan angka.';
      case 'email_address_invalid':
        return 'Alamat email tidak bisa dipakai. Cek lagi penulisannya.';
      case 'over_email_send_rate_limit':
      case 'over_request_rate_limit':
        return 'Terlalu banyak percobaan. Tunggu beberapa menit, lalu coba lagi.';
      case 'signup_disabled':
        return 'Pendaftaran akun baru sedang ditutup.';
    }
    return 'Gagal: ${e.message}';
  }
  return 'Terjadi kesalahan. Coba lagi.';
}
