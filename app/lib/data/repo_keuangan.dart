import 'package:supabase_flutter/supabase_flutter.dart';

import '../util/format.dart';
import 'model.dart';

/// Pintu ke data keuangan. Dibuat abstrak supaya test bisa memakai versi palsu tanpa internet.
abstract class RepoKeuangan {
  Future<String> ambilNama();
  Future<List<Kategori>> ambilKategori();
  Future<List<KataKunci>> ambilKataKunci();
  Future<List<Dompet>> ambilDompet();
  Future<List<Transaksi>> ambilTransaksi();
  Future<List<Transfer>> ambilTransfer();

  /// Mengembalikan id transaksi baru.
  Future<String> tambah(DraftTransaksi d, {String sumber = 'manual', String? pesanChatId});
  Future<void> ubah(String id, DraftTransaksi d);

  /// Hapus lunak: baris tetap ada di database dengan `deleted_at` terisi, jadi bisa dibatalkan.
  Future<void> hapus(String id);
  Future<void> batalHapus(String id);

  /// Simpan kata kunci pribadi (dari koreksi). Kalau kata itu sudah ada, kategorinya diganti.
  Future<void> simpanKataKunci(String kata, String kategoriId);

  Future<void> tambahDompet({required String nama, required String tipe, required int saldoAwal});
  Future<void> ubahDompet(String id, {required String nama, required String tipe, required int saldoAwal});
  Future<void> hapusDompet(String id);

  /// [dariId] `null` = isi saldo dari luar DuitChat.
  Future<String> tambahTransfer({
    required String? dariId,
    required String keId,
    required int nominal,
    required DateTime tanggal,
  });
  Future<void> hapusTransfer(String id);

  /// Pesan chat terbaru, diurutkan dari yang paling lama.
  Future<List<PesanChat>> ambilChat({int batas = 200});
  Future<PesanChat> tambahChat({required Peran peran, required String isi, String? intent, Map<String, dynamic>? payload});
  Future<void> ubahPayloadChat(String id, Map<String, dynamic> payload);

  /// Hapus semua pesan chat. Transaksi yang dicatat lewat chat tetap ada.
  Future<void> hapusRiwayatChat();

  /// Mulai dari nol: hapus transaksi, transfer, dan chat; saldo awal semua dompet jadi 0.
  /// Akun, daftar dompet, dan kamus kata pribadi tetap.
  Future<void> resetDataKeuangan();
}

class RepoSupabase implements RepoKeuangan {
  RepoSupabase([SupabaseClient? klien]) : _db = klien ?? Supabase.instance.client;

  final SupabaseClient _db;

  String get _uid => _db.auth.currentUser!.id;

  /// Supabase membatasi 1000 baris per permintaan, jadi data diambil per halaman.
  Future<List<Map<String, dynamic>>> _semuaHalaman(
    PostgrestTransformBuilder<List<Map<String, dynamic>>> Function(int dari, int sampai) ambil,
  ) async {
    const halaman = 1000;
    final semua = <Map<String, dynamic>>[];
    for (var dari = 0;; dari += halaman) {
      final rows = await ambil(dari, dari + halaman - 1);
      semua.addAll(rows);
      if (rows.length < halaman) break;
    }
    return semua;
  }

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
  Future<List<KataKunci>> ambilKataKunci() async {
    final rows = await _semuaHalaman(
      (a, b) => _db.from('category_keywords').select('keyword, category_id, user_id').order('keyword').range(a, b),
    );
    return rows.map(KataKunci.dariMap).toList();
  }

  @override
  Future<List<Dompet>> ambilDompet() async {
    final rows = await _db.from('wallets').select('id, nama, tipe, saldo_awal').order('created_at');
    return rows.map(Dompet.dariMap).toList();
  }

  @override
  Future<List<Transaksi>> ambilTransaksi() async {
    final rows = await _semuaHalaman(
      (a, b) => _db
          .from('transactions')
          .select(Transaksi.kolom)
          .isFilter('deleted_at', null)
          .order('tanggal', ascending: false)
          .order('created_at', ascending: false)
          .range(a, b),
    );
    return rows.map(Transaksi.dariMap).toList();
  }

  @override
  Future<List<Transfer>> ambilTransfer() async {
    final rows = await _semuaHalaman(
      (a, b) => _db
          .from('transfers')
          .select(Transfer.kolom)
          .order('tanggal', ascending: false)
          .order('created_at', ascending: false)
          .range(a, b),
    );
    return rows.map(Transfer.dariMap).toList();
  }

  @override
  Future<String> tambah(DraftTransaksi d, {String sumber = 'manual', String? pesanChatId}) async {
    final row = await _db
        .from('transactions')
        .insert({
          ...d.keMap(),
          'user_id': _uid,
          'sumber': sumber,
          'chat_message_id': ?pesanChatId,
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  @override
  Future<void> ubah(String id, DraftTransaksi d) => _db.from('transactions').update(d.keMap()).eq('id', id);

  @override
  Future<void> hapus(String id) => _db
      .from('transactions')
      .update({'deleted_at': DateTime.now().toUtc().toIso8601String()}).eq('id', id);

  @override
  Future<void> batalHapus(String id) => _db.from('transactions').update({'deleted_at': null}).eq('id', id);

  @override
  Future<void> simpanKataKunci(String kata, String kategoriId) => _db.from('category_keywords').upsert(
        {'user_id': _uid, 'keyword': kata, 'category_id': kategoriId, 'sumber': 'koreksi'},
        onConflict: 'user_id,keyword',
      );

  @override
  Future<void> tambahDompet({required String nama, required String tipe, required int saldoAwal}) =>
      _db.from('wallets').insert({'user_id': _uid, 'nama': nama.trim(), 'tipe': tipe, 'saldo_awal': saldoAwal});

  @override
  Future<void> ubahDompet(String id, {required String nama, required String tipe, required int saldoAwal}) =>
      _db.from('wallets').update({'nama': nama.trim(), 'tipe': tipe, 'saldo_awal': saldoAwal}).eq('id', id);

  @override
  Future<void> hapusDompet(String id) => _db.from('wallets').delete().eq('id', id);

  @override
  Future<String> tambahTransfer({
    required String? dariId,
    required String keId,
    required int nominal,
    required DateTime tanggal,
  }) async {
    final row = await _db
        .from('transfers')
        .insert({
          'user_id': _uid,
          'dari_wallet_id': dariId,
          'ke_wallet_id': keId,
          'nominal': nominal,
          'tanggal': tanggalISO(tanggal),
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  @override
  Future<void> hapusTransfer(String id) => _db.from('transfers').delete().eq('id', id);

  @override
  Future<List<PesanChat>> ambilChat({int batas = 200}) async {
    final rows = await _db
        .from('chat_messages')
        .select(PesanChat.kolom)
        .order('created_at', ascending: false)
        .limit(batas);
    return rows.map(PesanChat.dariMap).toList().reversed.toList();
  }

  @override
  Future<PesanChat> tambahChat({
    required Peran peran,
    required String isi,
    String? intent,
    Map<String, dynamic>? payload,
  }) async {
    final row = await _db
        .from('chat_messages')
        .insert({'user_id': _uid, 'peran': peran.name, 'isi': isi, 'intent': ?intent, 'payload': ?payload})
        .select(PesanChat.kolom)
        .single();
    return PesanChat.dariMap(row);
  }

  @override
  Future<void> ubahPayloadChat(String id, Map<String, dynamic> payload) =>
      _db.from('chat_messages').update({'payload': payload}).eq('id', id);

  // Satu panggilan fungsi database (migrasi 005): semua terhapus sekaligus atau tidak sama sekali.
  @override
  Future<void> hapusRiwayatChat() => _db.rpc('hapus_riwayat_chat');

  @override
  Future<void> resetDataKeuangan() => _db.rpc('reset_data_keuangan');
}
