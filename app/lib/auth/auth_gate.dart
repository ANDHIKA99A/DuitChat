import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../shell/shell_page.dart';
import 'auth_page.dart';
import 'layanan_auth.dart';

/// Menentukan layar pertama: Masuk/Daftar kalau belum login, Beranda kalau sudah.
/// Sesi login disimpan otomatis oleh Supabase, jadi pengguna tidak perlu login ulang
/// setiap membuka aplikasi.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Supabase.instance.client.auth;
    final layanan = LayananAuthSupabase();
    return StreamBuilder<AuthState>(
      stream: auth.onAuthStateChange,
      builder: (context, _) {
        final sesi = auth.currentSession;
        return sesi == null ? AuthPage(layanan: layanan) : ShellPage(key: ValueKey(sesi.user.id), layanan: layanan);
      },
    );
  }
}
