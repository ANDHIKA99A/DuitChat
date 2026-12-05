import 'package:duitchat/auth/auth_page.dart';
import 'package:duitchat/auth/layanan_auth.dart';
import 'package:duitchat/auth/validasi.dart';
import 'package:duitchat/beranda/beranda_page.dart';
import 'package:duitchat/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Layanan login palsu: tidak menghubungi server, hasilnya bisa diatur dari test.
class LayananPalsu implements LayananAuth {
  Object? errorMasuk;
  HasilDaftar hasilDaftar = HasilDaftar.langsungMasuk;
  final panggilan = <String>[];

  @override
  Future<void> masuk({required String email, required String password}) async {
    panggilan.add('masuk:$email');
    if (errorMasuk != null) throw errorMasuk!;
  }

  @override
  Future<HasilDaftar> daftar({required String nama, required String email, required String password}) async {
    panggilan.add('daftar:$nama:$email');
    return hasilDaftar;
  }

  @override
  Future<void> keluar() async {}
}

Widget bungkus(LayananAuth l) => MaterialApp(theme: temaDuitChat(), home: AuthPage(layanan: l));

void main() {
  group('Validasi', () {
    test('email', () {
      expect(Validasi.email(''), isNotNull);
      expect(Validasi.email('budi'), isNotNull);
      expect(Validasi.email('budi@gmail'), isNotNull);
      expect(Validasi.email(' budi@gmail.com '), isNull);
    });
    test('password daftar minimal 8 karakter', () {
      expect(Validasi.passwordDaftar('1234567'), isNotNull);
      expect(Validasi.passwordDaftar('12345678'), isNull);
    });
    test('nama wajib dan maksimal 60', () {
      expect(Validasi.nama('  '), isNotNull);
      expect(Validasi.nama('a' * 61), isNotNull);
      expect(Validasi.nama('Andhika'), isNull);
    });
  });

  group('Pesan error', () {
    test('kredensial salah', () {
      expect(pesanErrorAuth(const AuthException('x', code: 'invalid_credentials')), 'Email atau password salah.');
    });
    test('tanpa internet', () {
      expect(pesanErrorAuth(AuthRetryableFetchException()), contains('koneksi internet'));
    });
  });

  test('format rupiah', () {
    expect(rupiah(0), 'Rp0');
    expect(rupiah(25000), 'Rp25.000');
    expect(rupiah(1500000), 'Rp1.500.000');
    expect(rupiah(-47000), '-Rp47.000');
  });

  group('Layar Masuk/Daftar', () {
    testWidgets('form kosong menampilkan pesan dan tidak memanggil server', (t) async {
      final l = LayananPalsu();
      await t.pumpWidget(bungkus(l));
      await t.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await t.pump();
      expect(find.text('Email belum diisi.'), findsOneWidget);
      expect(find.text('Password belum diisi.'), findsOneWidget);
      expect(l.panggilan, isEmpty);
    });

    testWidgets('masuk dengan password salah menampilkan pesan yang jelas', (t) async {
      final l = LayananPalsu()..errorMasuk = const AuthException('Invalid login', code: 'invalid_credentials');
      await t.pumpWidget(bungkus(l));
      await t.enterText(find.widgetWithText(TextFormField, 'Email'), 'budi@gmail.com');
      await t.enterText(find.widgetWithText(TextFormField, 'Password'), 'salah123');
      await t.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await t.pumpAndSettle();
      expect(l.panggilan, ['masuk:budi@gmail.com']);
      expect(find.text('Email atau password salah.'), findsOneWidget);
    });

    testWidgets('daftar: password pendek ditolak, lalu konfirmasi email diminta', (t) async {
      final l = LayananPalsu()..hasilDaftar = HasilDaftar.perluKonfirmasiEmail;
      await t.pumpWidget(bungkus(l));
      await t.tap(find.text('Daftar'));
      await t.pumpAndSettle();
      expect(find.widgetWithText(FilledButton, 'Buat akun'), findsOneWidget);

      await t.enterText(find.widgetWithText(TextFormField, 'Nama panggilan'), 'Budi');
      await t.enterText(find.widgetWithText(TextFormField, 'Email'), 'budi@gmail.com');
      await t.enterText(find.widgetWithText(TextFormField, 'Password'), '123');
      await t.tap(find.widgetWithText(FilledButton, 'Buat akun'));
      await t.pump();
      expect(find.text('Password minimal 8 karakter.'), findsOneWidget);
      expect(l.panggilan, isEmpty);

      await t.enterText(find.widgetWithText(TextFormField, 'Password'), 'rahasia123');
      await t.tap(find.widgetWithText(FilledButton, 'Buat akun'));
      await t.pumpAndSettle();
      expect(l.panggilan, ['daftar:Budi:budi@gmail.com']);
      expect(find.textContaining('link konfirmasi'), findsOneWidget);
      // Kembali ke mode Masuk supaya pengguna bisa langsung login setelah konfirmasi.
      expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
    });
  });
}
