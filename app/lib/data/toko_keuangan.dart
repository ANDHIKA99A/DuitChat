import 'package:material_ui/material_ui.dart';

import 'model.dart';
import 'repo_keuangan.dart';

enum StatusMuat { memuat, siap, gagal }

/// Menyimpan data keuangan pengguna di memori dan memberi tahu layar saat data berubah.
/// Beranda, Transaksi, dan Chat membaca dari sini, jadi angkanya selalu sama.
class TokoKeuangan extends ChangeNotifier {
  TokoKeuangan(this.repo);

  final RepoKeuangan repo;

  StatusMuat status = StatusMuat.memuat;
  String nama = '';
  List<Kategori> kategori = const [];
  List<KataKunci> kataKunci = const [];
  List<Dompet> dompet = const [];

  /// Urut dari yang terbaru (tanggal, lalu waktu dibuat).
  List<Transaksi> transaksi = const [];
  List<Transfer> transfer = const [];

  Future<void> muat() async {
    status = StatusMuat.memuat;
    notifyListeners();
    try {
      final hasil = await Future.wait([
        repo.ambilNama(),
        repo.ambilKategori(),
        repo.ambilKataKunci(),
        repo.ambilDompet(),
        repo.ambilTransaksi(),
        repo.ambilTransfer(),
      ]);
      nama = hasil[0] as String;
      kategori = hasil[1] as List<Kategori>;
      kataKunci = hasil[2] as List<KataKunci>;
      dompet = hasil[3] as List<Dompet>;
      transaksi = hasil[4] as List<Transaksi>;
      transfer = hasil[5] as List<Transfer>;
      status = StatusMuat.siap;
    } catch (_) {
      status = StatusMuat.gagal;
    }
    notifyListeners();
  }

  // Muat ulang sebagian data setelah berubah. Error diteruskan ke pemanggil.
  Future<void> _segarkanTransaksi() async {
    transaksi = await repo.ambilTransaksi();
    notifyListeners();
  }

  Future<void> _segarkanDompet() async {
    dompet = await repo.ambilDompet();
    notifyListeners();
  }

  Future<void> _segarkanTransfer() async {
    transfer = await repo.ambilTransfer();
    notifyListeners();
  }

  // ---------------- Transaksi ----------------

  Future<String> tambah(DraftTransaksi d, {String sumber = 'manual', String? pesanChatId}) async {
    final id = await repo.tambah(d, sumber: sumber, pesanChatId: pesanChatId);
    await _segarkanTransaksi();
    return id;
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

  // ---------------- Kamus kata kunci ----------------

  /// Ingat bahwa [kata] berarti [kategoriId]. Kamus pribadi selalu menang dari kamus bawaan.
  Future<void> ingatKataKunci(String kata, String kategoriId) async {
    final k = kata.trim().toLowerCase();
    if (k.isEmpty || k.length > 40) return;
    await repo.simpanKataKunci(k, kategoriId);
    kataKunci = [
      for (final x in kataKunci)
        if (!(x.pribadi && x.kata == k)) x,
      KataKunci(kata: k, kategoriId: kategoriId, pribadi: true),
    ];
    notifyListeners();
  }

  // ---------------- Dompet ----------------

  Future<void> tambahDompet({required String nama, required String tipe, required int saldoAwal}) async {
    await repo.tambahDompet(nama: nama, tipe: tipe, saldoAwal: saldoAwal);
    await _segarkanDompet();
  }

  Future<void> ubahDompet(String id, {required String nama, required String tipe, required int saldoAwal}) async {
    await repo.ubahDompet(id, nama: nama, tipe: tipe, saldoAwal: saldoAwal);
    await _segarkanDompet();
  }

  Future<void> hapusDompet(String id) async {
    await repo.hapusDompet(id);
    await _segarkanDompet();
  }

  // ---------------- Transfer ----------------

  Future<String> tambahTransfer({
    required String? dariId,
    required String keId,
    required int nominal,
    required DateTime tanggal,
  }) async {
    final id = await repo.tambahTransfer(dariId: dariId, keId: keId, nominal: nominal, tanggal: tanggal);
    await _segarkanTransfer();
    return id;
  }

  Future<void> hapusTransfer(String id) async {
    await repo.hapusTransfer(id);
    await _segarkanTransfer();
  }

  // ---------------- Reset ----------------

  /// Hapus semua transaksi, transfer, dan chat di server, saldo awal dompet jadi 0, lalu muat ulang.
  Future<void> resetDataKeuangan() async {
    await repo.resetDataKeuangan();
    final hasil = await Future.wait([repo.ambilDompet(), repo.ambilTransaksi(), repo.ambilTransfer()]);
    dompet = hasil[0] as List<Dompet>;
    transaksi = hasil[1] as List<Transaksi>;
    transfer = hasil[2] as List<Transfer>;
    notifyListeners();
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

  /// Kategori "Lainnya" untuk jenis ini: dipakai kalau kata kunci tidak dikenali.
  Kategori? kategoriLainnya(Jenis j) {
    final list = kategoriJenis(j);
    for (final k in list) {
      if (k.ikon == 'lain') return k;
    }
    return list.isEmpty ? null : list.last;
  }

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

  /// Saldo = saldo awal + pemasukan − pengeluaran + transfer masuk − transfer keluar.
  /// Dihitung sekali tiap datanya berubah (daftar diganti objek baru saat dimuat ulang),
  /// bukan setiap layar digambar ulang. Penting untuk HP murah dengan ribuan transaksi.
  int saldoDompet(String id) => _semuaSaldo()[id] ?? 0;

  int get totalSaldo => _semuaSaldo().values.fold(0, (a, b) => a + b);

  Map<String, int>? _cacheSaldo;
  List<Object>? _cacheSumber;

  Map<String, int> _semuaSaldo() {
    final sumber = <Object>[dompet, transaksi, transfer];
    final lama = _cacheSumber;
    if (_cacheSaldo != null && lama != null && identical(lama[0], dompet) && identical(lama[1], transaksi) &&
        identical(lama[2], transfer)) {
      return _cacheSaldo!;
    }
    final saldo = {for (final d in dompet) d.id: d.saldoAwal};
    for (final t in transaksi) {
      if (saldo.containsKey(t.dompetId)) saldo[t.dompetId] = saldo[t.dompetId]! + t.bertanda;
    }
    for (final t in transfer) {
      if (saldo.containsKey(t.keId)) saldo[t.keId] = saldo[t.keId]! + t.nominal;
      final dari = t.dariId;
      if (dari != null && saldo.containsKey(dari)) saldo[dari] = saldo[dari]! - t.nominal;
    }
    _cacheSumber = sumber;
    return _cacheSaldo = saldo;
  }

  /// Banyaknya transaksi dan transfer yang memakai dompet ini.
  int pemakaianDompet(String id) =>
      transaksi.where((t) => t.dompetId == id).length +
      transfer.where((t) => t.dariId == id || t.keId == id).length;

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

  /// Total pengeluaran pada tanggal [hari].
  ({int total, int jumlah}) keluarPadaTanggal(DateTime hari) {
    var total = 0, jumlah = 0;
    for (final t in transaksi) {
      if (t.jenis == Jenis.keluar &&
          t.tanggal.year == hari.year &&
          t.tanggal.month == hari.month &&
          t.tanggal.day == hari.day) {
        total += t.nominal;
        jumlah++;
      }
    }
    return (total: total, jumlah: jumlah);
  }

  /// Judul baris transaksi: catatan, atau nama kategori kalau catatan kosong.
  String judul(Transaksi t) =>
      t.deskripsi.trim().isNotEmpty ? t.deskripsi.trim() : (kategoriById(t.kategoriId)?.nama ?? 'Transaksi');
}
