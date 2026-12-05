import 'package:material_ui/material_ui.dart';

import 'model.dart';
import 'repo_keuangan.dart';

enum StatusMuat { memuat, siap, gagal }

/// Menyimpan data keuangan pengguna di memori dan memberi tahu layar saat data berubah.
/// Beranda dan halaman Transaksi membaca dari sini, jadi angkanya selalu sama.
class TokoKeuangan extends ChangeNotifier {
  TokoKeuangan(this.repo);

  final RepoKeuangan repo;

  StatusMuat status = StatusMuat.memuat;
  String nama = '';
  List<Kategori> kategori = const [];
  List<Dompet> dompet = const [];

  /// Urut dari yang terbaru (tanggal, lalu waktu dibuat).
  List<Transaksi> transaksi = const [];

  Future<void> muat() async {
    status = StatusMuat.memuat;
    notifyListeners();
    try {
      final hasil = await Future.wait([
        repo.ambilNama(),
        repo.ambilKategori(),
        repo.ambilDompet(),
        repo.ambilTransaksi(),
      ]);
      nama = hasil[0] as String;
      kategori = hasil[1] as List<Kategori>;
      dompet = hasil[2] as List<Dompet>;
      transaksi = hasil[3] as List<Transaksi>;
      status = StatusMuat.siap;
    } catch (_) {
      status = StatusMuat.gagal;
    }
    notifyListeners();
  }

  /// Muat ulang transaksi saja (setelah tambah/ubah/hapus). Error diteruskan ke pemanggil.
  Future<void> _segarkanTransaksi() async {
    transaksi = await repo.ambilTransaksi();
    notifyListeners();
  }

  Future<void> tambah(DraftTransaksi d) async {
    await repo.tambah(d);
    await _segarkanTransaksi();
  }

  Future<void> ubah(String id, DraftTransaksi d) async {
    await repo.ubah(id, d);
    await _segarkanTransaksi();
  }

  Future<void> hapus(String id) async {
    await repo.hapus(id);
    await _segarkanTransaksi();
  }

  Future<void> batalHapus(String id) async {
    await repo.batalHapus(id);
    await _segarkanTransaksi();
  }

  // ---------------- Bantuan ----------------

  Kategori? kategoriById(String id) {
    for (final k in kategori) {
      if (k.id == id) return k;
    }
    return null;
  }

  Dompet? dompetById(String id) {
    for (final d in dompet) {
      if (d.id == id) return d;
    }
    return null;
  }

  List<Kategori> kategoriJenis(Jenis j) => kategori.where((k) => k.jenis == j).toList();

  /// Kategori diurutkan dari yang paling sering dipakai, supaya pilihan favorit ada di depan.
  List<Kategori> kategoriFavorit(Jenis j) {
    final pakai = <String, int>{};
    for (final t in transaksi) {
      if (t.jenis == j) pakai[t.kategoriId] = (pakai[t.kategoriId] ?? 0) + 1;
    }
    final list = kategoriJenis(j);
    list.sort((a, b) {
      final beda = (pakai[b.id] ?? 0) - (pakai[a.id] ?? 0);
      return beda != 0 ? beda : a.urutan - b.urutan;
    });
    return list;
  }

  /// Dompet yang terakhir dipakai, supaya form langsung terisi dompet yang biasa.
  String? dompetDefault() {
    if (transaksi.isNotEmpty && dompetById(transaksi.first.dompetId) != null) {
      return transaksi.first.dompetId;
    }
    return dompet.isEmpty ? null : dompet.first.id;
  }

  /// Saldo = saldo awal + pemasukan − pengeluaran. (Transfer antardompet menyusul.)
  int saldoDompet(String id) {
    final d = dompetById(id);
    var saldo = d?.saldoAwal ?? 0;
    for (final t in transaksi) {
      if (t.dompetId == id) saldo += t.bertanda;
    }
    return saldo;
  }

  int get totalSaldo => dompet.fold(0, (a, d) => a + saldoDompet(d.id));

  /// Total pemasukan dan pengeluaran pada bulan [acuan].
  ({int masuk, int keluar}) ringkasBulan(DateTime acuan) {
    var masuk = 0, keluar = 0;
    for (final t in transaksi) {
      if (t.tanggal.year != acuan.year || t.tanggal.month != acuan.month) continue;
      if (t.jenis == Jenis.masuk) {
        masuk += t.nominal;
      } else {
        keluar += t.nominal;
      }
    }
    return (masuk: masuk, keluar: keluar);
  }

  /// Judul baris transaksi: catatan, atau nama kategori kalau catatan kosong.
  String judul(Transaksi t) =>
      t.deskripsi.trim().isNotEmpty ? t.deskripsi.trim() : (kategoriById(t.kategoriId)?.nama ?? 'Transaksi');
}
