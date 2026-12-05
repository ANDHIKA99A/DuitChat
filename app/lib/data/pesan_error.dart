import 'package:supabase_flutter/supabase_flutter.dart';

/// Ubah error dari database jadi kalimat yang bisa dipahami pengguna.
String pesanErrorData(Object e, {String aksi = 'menyimpan'}) {
  if (e is PostgrestException) {
    switch (e.code) {
      case '23505': // unique_violation
        return 'Nama itu sudah dipakai. Pilih nama lain.';
      case '23503': // foreign_key_violation
        return 'Masih ada transaksi atau transfer yang memakai data ini (termasuk yang sudah dihapus).';
      case '23514': // check_violation
        return 'Isian belum sesuai aturan. Cek lagi lalu coba simpan.';
      case '42501': // insufficient_privilege (RLS)
        return 'Kamu tidak punya izin untuk data ini. Coba keluar lalu masuk lagi.';
    }
  }
  return 'Gagal $aksi. Cek koneksi internet, lalu coba lagi.';
}
