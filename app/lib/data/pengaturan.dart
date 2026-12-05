import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../util/format.dart';

/// Pilihan tampilan yang disimpan di HP ini saja (bukan di server).
class Pengaturan extends ChangeNotifier {
  static const _kunciSembunyi = 'sembunyikan_nominal';
  static const _kunciSaldo = 'saldo_beranda';

  /// Nominal di Beranda diganti titik-titik, misalnya saat HP dipinjam orang.
  bool sembunyikan = false;

  /// Saldo yang tampil besar di Beranda: `kekayaan`, `dompet` (total semua dompet),
  /// `dompet:<id>`, atau `celengan:<id>`.
  String saldoBeranda = 'kekayaan';

  static const _kunciPanduan = 'panduan_dilihat';

  /// Slide perkenalan sudah pernah dilihat di HP ini. Bawaannya `true` supaya slide tidak muncul
  /// kalau pengaturan gagal dibaca; baru `false` setelah terbukti belum pernah dilihat.
  bool panduanDilihat = true;

  /// Membaca pilihan yang tersimpan. Kalau gagal (misalnya di test), pakai bawaan.
  Future<void> muat() async {
    try {
      final p = await SharedPreferences.getInstance();
      sembunyikan = p.getBool(_kunciSembunyi) ?? false;
      saldoBeranda = p.getString(_kunciSaldo) ?? 'kekayaan';
      panduanDilihat = p.getBool(_kunciPanduan) ?? false;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> tandaiPanduanDilihat() async {
    panduanDilihat = true;
    try {
      await (await SharedPreferences.getInstance()).setBool(_kunciPanduan, true);
    } catch (_) {}
  }

  Future<void> aturSaldoBeranda(String v) async {
    saldoBeranda = v;
    notifyListeners();
    try {
      await (await SharedPreferences.getInstance()).setString(_kunciSaldo, v);
    } catch (_) {}
  }

  Future<void> aturSembunyikan(bool v) async {
    sembunyikan = v;
    notifyListeners();
    try {
      await (await SharedPreferences.getInstance()).setBool(_kunciSembunyi, v);
    } catch (_) {}
  }

  /// Rupiah, atau "Rp••••" kalau nominal disembunyikan.
  String uang(num n) => sembunyikan ? 'Rp••••' : rupiah(n);
}
