import 'package:material_ui/material_ui.dart';

import '../util/format.dart';

enum Jenis {
  keluar('Pengeluaran'),
  masuk('Pemasukan');

  const Jenis(this.label);
  final String label;

  static Jenis dari(String s) => s == 'masuk' ? Jenis.masuk : Jenis.keluar;
}

class Kategori {
  const Kategori({
    required this.id,
    required this.nama,
    required this.jenis,
    required this.ikon,
    required this.warna,
    required this.urutan,
  });

  final String id;
  final String nama;
  final Jenis jenis;
  final String ikon;
  final Color warna;
  final int urutan;

  factory Kategori.dariMap(Map<String, dynamic> m) => Kategori(
        id: m['id'] as String,
        nama: m['nama'] as String,
        jenis: Jenis.dari(m['jenis'] as String),
        ikon: (m['ikon'] as String?) ?? 'lain',
        warna: _warnaHex(m['warna'] as String?),
        urutan: (m['urutan'] as num?)?.toInt() ?? 0,
      );

  static Color _warnaHex(String? hex) {
    if (hex == null || hex.length != 7) return const Color(0xFF6B7280);
    return Color(int.parse('FF${hex.substring(1)}', radix: 16));
  }
}

class Dompet {
  const Dompet({required this.id, required this.nama, required this.tipe, required this.saldoAwal});

  final String id;
  final String nama;
  final String tipe; // tunai, bank, ewallet
  final int saldoAwal;

  String get labelTipe => switch (tipe) {
        'tunai' => 'Tunai',
        'bank' => 'Bank',
        'ewallet' => 'E-wallet',
        _ => tipe,
      };

  factory Dompet.dariMap(Map<String, dynamic> m) => Dompet(
        id: m['id'] as String,
        nama: m['nama'] as String,
        tipe: m['tipe'] as String,
        saldoAwal: (m['saldo_awal'] as num).toInt(),
      );
}

/// Isi form transaksi: dipakai untuk tambah maupun ubah.
class DraftTransaksi {
  const DraftTransaksi({
    required this.jenis,
    required this.nominal,
    required this.kategoriId,
    required this.dompetId,
    required this.deskripsi,
    required this.tanggal,
  });

  final Jenis jenis;
  final int nominal;
  final String kategoriId;
  final String dompetId;
  final String deskripsi;
  final DateTime tanggal;

  Map<String, dynamic> keMap() => {
        'jenis': jenis.name,
        'nominal': nominal,
        'category_id': kategoriId,
        'wallet_id': dompetId,
        'deskripsi': deskripsi.trim(),
        'tanggal': tanggalISO(tanggal),
      };
}

class Transaksi {
  const Transaksi({
    required this.id,
    required this.jenis,
    required this.nominal,
    required this.kategoriId,
    required this.dompetId,
    required this.deskripsi,
    required this.tanggal,
    required this.sumber,
    required this.dibuat,
  });

  final String id;
  final Jenis jenis;
  final int nominal;
  final String kategoriId;
  final String dompetId;
  final String deskripsi;
  final DateTime tanggal;
  final String sumber; // manual, chat, notif_bank, struk
  final DateTime dibuat;

  /// Nominal bertanda: pemasukan positif, pengeluaran negatif.
  int get bertanda => jenis == Jenis.masuk ? nominal : -nominal;

  String get labelSumber => switch (sumber) {
        'manual' => 'Input manual',
        'chat' => 'Chat',
        'notif_bank' => 'Notifikasi bank',
        'struk' => 'Scan struk',
        _ => sumber,
      };

  static const kolom = 'id, jenis, nominal, category_id, wallet_id, deskripsi, tanggal, sumber, created_at';

  factory Transaksi.dariMap(Map<String, dynamic> m) => Transaksi(
        id: m['id'] as String,
        jenis: Jenis.dari(m['jenis'] as String),
        nominal: (m['nominal'] as num).toInt(),
        kategoriId: m['category_id'] as String,
        dompetId: m['wallet_id'] as String,
        deskripsi: (m['deskripsi'] as String?) ?? '',
        tanggal: bacaTanggalISO(m['tanggal'] as String),
        sumber: (m['sumber'] as String?) ?? 'manual',
        dibuat: DateTime.parse(m['created_at'] as String),
      );
}

/// Satu kata kunci di kamus: bawaan (dipakai semua orang) atau pribadi (dari koreksimu).
class KataKunci {
  const KataKunci({required this.kata, required this.kategoriId, required this.pribadi});

  final String kata;
  final String kategoriId;
  final bool pribadi;

  factory KataKunci.dariMap(Map<String, dynamic> m) => KataKunci(
        kata: m['keyword'] as String,
        kategoriId: m['category_id'] as String,
        pribadi: m['user_id'] != null,
      );
}

/// Pindah uang antardompet. Tidak dihitung sebagai pemasukan atau pengeluaran.
class Transfer {
  const Transfer({
    required this.id,
    required this.dariId,
    required this.keId,
    required this.nominal,
    required this.tanggal,
    required this.catatan,
    required this.dibuat,
  });

  final String id;

  /// Dompet asal. `null` berarti isi saldo dari luar DuitChat (bukan pemasukan).
  final String? dariId;
  final String keId;
  final int nominal;
  final DateTime tanggal;
  final String catatan;
  final DateTime dibuat;

  static const kolom = 'id, dari_wallet_id, ke_wallet_id, nominal, tanggal, catatan, created_at';

  bool get isiSaldo => dariId == null;

  factory Transfer.dariMap(Map<String, dynamic> m) => Transfer(
        id: m['id'] as String,
        dariId: m['dari_wallet_id'] as String?,
        keId: m['ke_wallet_id'] as String,
        nominal: (m['nominal'] as num).toInt(),
        tanggal: bacaTanggalISO(m['tanggal'] as String),
        catatan: (m['catatan'] as String?) ?? '',
        dibuat: DateTime.parse(m['created_at'] as String),
      );
}

enum Peran { user, bot }

/// Satu pesan di chat. Isi kartu (draf transaksi, transfer) disimpan di [payload].
class PesanChat {
  const PesanChat({required this.id, required this.peran, required this.isi, required this.payload, required this.dibuat});

  final String id;
  final Peran peran;
  final String isi;
  final Map<String, dynamic>? payload;
  final DateTime dibuat;

  PesanChat denganPayload(Map<String, dynamic> p) =>
      PesanChat(id: id, peran: peran, isi: isi, payload: p, dibuat: dibuat);

  static const kolom = 'id, peran, isi, payload, created_at';

  factory PesanChat.dariMap(Map<String, dynamic> m) => PesanChat(
        id: m['id'] as String,
        peran: m['peran'] == 'user' ? Peran.user : Peran.bot,
        isi: m['isi'] as String,
        payload: (m['payload'] as Map?)?.cast<String, dynamic>(),
        dibuat: DateTime.parse(m['created_at'] as String),
      );
}

/// Target celengan: nabung [harian] per hari sampai terkumpul [target].
class Celengan {
  const Celengan({
    required this.id,
    required this.nama,
    required this.target,
    required this.harian,
    required this.mulai,
    required this.dibuat,
  });

  final String id;
  final String nama;
  final int target;
  final int harian;
  final DateTime mulai;
  final DateTime dibuat;

  /// Banyaknya hari yang dibutuhkan: Rp1.500.000 dengan Rp20.000/hari = 75 hari.
  int get jumlahHari => (target + harian - 1) ~/ harian;

  /// Tanggal terakhir. Disimpan juga di database (`tanggal_target`).
  DateTime get sampai => DateTime(mulai.year, mulai.month, mulai.day + jumlahHari - 1);

  static const kolom = 'id, nama, target_total, nominal_harian, tanggal_mulai, created_at';

  factory Celengan.dariMap(Map<String, dynamic> m) => Celengan(
        id: m['id'] as String,
        nama: m['nama'] as String,
        target: (m['target_total'] as num).toInt(),
        harian: (m['nominal_harian'] as num).toInt(),
        mulai: bacaTanggalISO(m['tanggal_mulai'] as String),
        dibuat: DateTime.parse(m['created_at'] as String),
      );
}

/// Uang yang dimasukkan ke celengan. Mengurangi saldo [dompetId], bukan pengeluaran.
class Setoran {
  const Setoran({
    required this.id,
    required this.celenganId,
    required this.dompetId,
    required this.tanggal,
    required this.nominal,
    required this.dibuat,
  });

  final String id;
  final String celenganId;
  final String dompetId;
  final DateTime tanggal;
  final int nominal;
  final DateTime dibuat;

  static const kolom = 'id, goal_id, wallet_id, tanggal, nominal, created_at';

  factory Setoran.dariMap(Map<String, dynamic> m) => Setoran(
        id: m['id'] as String,
        celenganId: m['goal_id'] as String,
        dompetId: m['wallet_id'] as String,
        tanggal: bacaTanggalISO(m['tanggal'] as String),
        nominal: (m['nominal'] as num).toInt(),
        dibuat: DateTime.parse(m['created_at'] as String),
      );
}

/// Barang berharga dengan nilai perkiraan (kalau dijual hari ini). Ikut dihitung di kekayaan bersih.
class Aset {
  const Aset({required this.id, required this.nama, required this.jenis, required this.nilai});

  final String id;
  final String nama;

  /// emas, kendaraan, properti, investasi, lainnya (enum `jenis_aset` di database).
  final String jenis;
  final int nilai;

  static const kolom = 'id, nama, jenis, nilai';

  static const jenisLabel = {
    'emas': 'Emas',
    'kendaraan': 'Kendaraan',
    'properti': 'Properti',
    'investasi': 'Investasi',
    'lainnya': 'Lainnya',
  };

  String get labelJenis => jenisLabel[jenis] ?? jenis;

  factory Aset.dariMap(Map<String, dynamic> m) => Aset(
        id: m['id'] as String,
        nama: m['nama'] as String,
        jenis: m['jenis'] as String,
        nilai: (m['nilai'] as num).toInt(),
      );
}
