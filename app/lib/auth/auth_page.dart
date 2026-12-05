import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'layanan_auth.dart';
import 'validasi.dart';

enum ModeAuth { masuk, daftar }

/// Layar Masuk dan Daftar dengan email + password.
class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.layanan});

  final LayananAuth layanan;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  ModeAuth _mode = ModeAuth.masuk;
  bool _sembunyikan = true;
  bool _memproses = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _gantiMode(ModeAuth m) {
    setState(() {
      _mode = m;
      _error = null;
      _info = null;
    });
  }

  Future<void> _kirim() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _info = null;
    });
    if (!_form.currentState!.validate()) return;

    setState(() => _memproses = true);
    try {
      if (_mode == ModeAuth.masuk) {
        await widget.layanan.masuk(email: _email.text, password: _password.text);
        // Berhasil: AuthGate otomatis pindah ke beranda.
      } else {
        final hasil = await widget.layanan.daftar(
          nama: _nama.text,
          email: _email.text,
          password: _password.text,
        );
        if (!mounted) return;
        switch (hasil) {
          case HasilDaftar.langsungMasuk:
            break; // AuthGate pindah ke beranda.
          case HasilDaftar.perluKonfirmasiEmail:
            setState(() {
              _mode = ModeAuth.masuk;
              _password.clear();
              _info = 'Akun dibuat. Kami mengirim link konfirmasi ke ${_email.text.trim()}. '
                  'Buka link itu, lalu masuk di sini.';
            });
          case HasilDaftar.sudahTerdaftar:
            setState(() {
              _mode = ModeAuth.masuk;
              _error = 'Email ini sudah terdaftar. Silakan masuk.';
            });
        }
      }
    } catch (e) {
      if (mounted) setState(() => _error = pesanErrorAuth(e));
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final daftar = _mode == ModeAuth.daftar;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AutofillGroup(
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('DuitChat',
                          style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Warna.utama)),
                      const SizedBox(height: 4),
                      const Text('Catat keuangan cukup dengan ngobrol.',
                          style: TextStyle(fontSize: 15, color: Warna.tinta2)),
                      const SizedBox(height: 28),
                      SegmentedButton<ModeAuth>(
                        segments: const [
                          ButtonSegment(value: ModeAuth.masuk, label: Text('Masuk')),
                          ButtonSegment(value: ModeAuth.daftar, label: Text('Daftar')),
                        ],
                        selected: {_mode},
                        showSelectedIcon: false,
                        onSelectionChanged: _memproses ? null : (s) => _gantiMode(s.first),
                      ),
                      const SizedBox(height: 20),
                      if (daftar) ...[
                        TextFormField(
                          controller: _nama,
                          decoration: const InputDecoration(labelText: 'Nama panggilan'),
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.name],
                          validator: Validasi.nama,
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextFormField(
                        controller: _email,
                        decoration: const InputDecoration(labelText: 'Email'),
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        validator: Validasi.email,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _password,
                        obscureText: _sembunyikan,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          helperText: daftar ? 'Minimal 8 karakter' : null,
                          suffixIcon: IconButton(
                            tooltip: _sembunyikan ? 'Tampilkan password' : 'Sembunyikan password',
                            icon: Icon(_sembunyikan ? Icons.visibility : Icons.visibility_off),
                            onPressed: () => setState(() => _sembunyikan = !_sembunyikan),
                          ),
                        ),
                        textInputAction: TextInputAction.done,
                        autofillHints: [daftar ? AutofillHints.newPassword : AutofillHints.password],
                        onFieldSubmitted: (_) => _memproses ? null : _kirim(),
                        validator: daftar ? Validasi.passwordDaftar : Validasi.passwordMasuk,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 16),
                        _Pesan(teks: _error!, error: true),
                      ],
                      if (_info != null) ...[
                        const SizedBox(height: 16),
                        _Pesan(teks: _info!, error: false),
                      ],
                      const SizedBox(height: 22),
                      FilledButton(
                        onPressed: _memproses ? null : _kirim,
                        child: _memproses
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                              )
                            : Text(daftar ? 'Buat akun' : 'Masuk'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pesan extends StatelessWidget {
  const _Pesan({required this.teks, required this.error});

  final String teks;
  final bool error;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: error ? Warna.merahLembut : Warna.mint,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(error ? Icons.error_outline : Icons.mark_email_read_outlined,
                color: error ? Warna.merah : Warna.utama, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(teks, style: TextStyle(color: error ? const Color(0xFF7A1A12) : const Color(0xFF24401F))),
            ),
          ],
        ),
      ),
    );
  }
}
