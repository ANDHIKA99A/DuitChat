import 'package:supabase_flutter/supabase_flutter.dart';

enum HasilDaftar { langsungMasuk, perluKonfirmasiEmail, sudahTerdaftar }

/// Pembungkus Supabase Auth. Dibuat terpisah supaya layar bisa diuji dengan versi palsu.
abstract class LayananAuth {
  Future<void> masuk({required String email, required String password});
  Future<HasilDaftar> daftar({required String nama, required String email, required String password});
  Future<void> keluar();
}

class LayananAuthSupabase implements LayananAuth {
  GoTrueClient get _auth => Supabase.instance.client.auth;

  @override
  Future<void> masuk({required String email, required String password}) async {
    await _auth.signInWithPassword(email: email.trim(), password: password);
  }

  @override
  Future<HasilDaftar> daftar({required String nama, required String email, required String password}) async {
    final res = await _auth.signUp(
      email: email.trim(),
      password: password,
      // full_name dibaca trigger handle_new_user untuk mengisi profiles.nama
      data: {'full_name': nama.trim()},
    );
    if (res.session != null) return HasilDaftar.langsungMasuk;
    // Kalau konfirmasi email aktif dan email sudah pernah terdaftar, Supabase tidak
    // mengembalikan error (supaya daftar email tidak bisa ditebak), tapi identities kosong.
    final identities = res.user?.identities;
    if (identities != null && identities.isEmpty) return HasilDaftar.sudahTerdaftar;
    return HasilDaftar.perluKonfirmasiEmail;
  }

  @override
  Future<void> keluar() => _auth.signOut();
}
