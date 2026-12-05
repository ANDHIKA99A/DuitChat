import 'package:supabase_flutter/supabase_flutter.dart';

import 'model.dart';

/// Pintu ke data keuangan. Dibuat abstrak supaya test bisa memakai versi palsu tanpa internet.
abstract class RepoKeuangan {
  Future<String> ambilNama();
  Future<List<Kategori>> ambilKategori();
  Future<List<Dompet>> ambilDompet();
  Future<List<Transaksi>> ambilTransaksi();
  Future<void> tambah(DraftTransaksi d);
  Future<void> ubah(String id, DraftTransaksi d);

  /// Hapus lunak: baris tetap ada di database dengan `deleted_at` terisi, jadi bisa dibatalkan.
  Future<void> hapus(String id);
  Future<void> batalHapus(String id);
}

class RepoSupabase implements RepoKeuangan {
  RepoSupabase([SupabaseClient? klien]) : _db = klien ?? Supabase.instance.client;

  final SupabaseClient _db;

  String get _uid => _db.auth.currentUser!.id;

  @override
  Future<String> ambilNama() async {
    final p = await _db.from('profiles').select('nama').eq('id', _uid).maybeSingle();
    return (p?['nama'] as String?) ?? '';
  }

  @override
  Future<List<Kategori>> ambilKategori() async {
    final rows = await _db.from('categories').select('id, nama, jenis, ikon, warna, urutan').order('urutan');
    return rows.map(Kategori.dariMap).toList();
  }

  @override
  Future<List<Dompet>> ambilDompet() async {
    final rows = await _db.from('wallets').select('id, nama, tipe, saldo_awal').order('created_at');
    return rows.map(Dompet.dariMap).toList();
  }

  @override
  Future<List<Transaksi>> ambilTransaksi() async {
    // Supabase membatasi 1000 baris per permintaan, jadi diambil per halaman.
    const halaman = 1000;
    final semua = <Transaksi>[];
    for (var dari = 0;; dari += halaman) {
      final rows = await _db
          .from('transactions')
          .select(Transaksi.kolom)
          .isFilter('deleted_at', null)
          .order('tanggal', ascending: false)
          .order('created_at', ascending: false)
          .range(dari, dari + halaman - 1);
      semua.addAll(rows.map(Transaksi.dariMap));
      if (rows.length < halaman) break;
    }
    return semua;
  }

  @override
  Future<void> tambah(DraftTransaksi d) =>
      _db.from('transactions').insert({...d.keMap(), 'user_id': _uid, 'sumber': 'manual'});

  @override
  Future<void> ubah(String id, DraftTransaksi d) => _db.from('transactions').update(d.keMap()).eq('id', id);

  @override
  Future<void> hapus(String id) => _db
      .from('transactions')
      .update({'deleted_at': DateTime.now().toUtc().toIso8601String()}).eq('id', id);

  @override
  Future<void> batalHapus(String id) => _db.from('transactions').update({'deleted_at': null}).eq('id', id);
}
