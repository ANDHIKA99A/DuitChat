import 'package:duitchat/data/model.dart';
import 'package:duitchat/data/repo_keuangan.dart';
import 'package:material_ui/material_ui.dart';

// Data contoh yang dipakai bersama oleh semua test.

const makan = Kategori(id: 'k-makan', nama: 'Makan & Minum', jenis: Jenis.keluar, ikon: 'makan', warna: Color(0xFFB4461A), urutan: 1);
const jajan = Kategori(id: 'k-jajan', nama: 'Jajan', jenis: Jenis.keluar, ikon: 'jajan', warna: Color(0xFFA86A00), urutan: 2);
const transport = Kategori(id: 'k-trans', nama: 'Transport', jenis: Jenis.keluar, ikon: 'transport', warna: Color(0xFF1D4ED8), urutan: 4);
const belanja = Kategori(id: 'k-belanja', nama: 'Belanja', jenis: Jenis.keluar, ikon: 'belanja', warna: Color(0xFFBE185D), urutan: 6);
const lainK = Kategori(id: 'k-lain-k', nama: 'Lainnya', jenis: Jenis.keluar, ikon: 'lain', warna: Color(0xFF6B7280), urutan: 10);
const gaji = Kategori(id: 'k-gaji', nama: 'Gaji', jenis: Jenis.masuk, ikon: 'gaji', warna: Color(0xFF4A7642), urutan: 11);
const lainM = Kategori(id: 'k-lain-m', nama: 'Lainnya', jenis: Jenis.masuk, ikon: 'lain', warna: Color(0xFF6B7280), urutan: 15);

const cash = Dompet(id: 'w-cash', nama: 'Cash', tipe: 'tunai', saldoAwal: 100000);
const bca = Dompet(id: 'w-bca', nama: 'BCA', tipe: 'bank', saldoAwal: 0);

const kamusBawaan = [
  KataKunci(kata: 'makan', kategoriId: 'k-makan', pribadi: false),
  KataKunci(kata: 'kopi', kategoriId: 'k-jajan', pribadi: false),
  KataKunci(kata: 'bensin', kategoriId: 'k-trans', pribadi: false),
  KataKunci(kata: 'ojek', kategoriId: 'k-trans', pribadi: false),
  KataKunci(kata: 'gajian', kategoriId: 'k-gaji', pribadi: false),
];

Transaksi tx(String id, Jenis j, int n, String kat, String dompet, DateTime tgl, [String desk = '', String sumber = 'manual']) =>
    Transaksi(
      id: id,
      jenis: j,
      nominal: n,
      kategoriId: kat,
      dompetId: dompet,
      deskripsi: desk,
      tanggal: tgl,
      sumber: sumber,
      dibuat: tgl,
    );

/// Repo palsu di memori: tidak menghubungi Supabase. [gagal] = pura-pura tidak ada internet saat menyimpan.
class RepoPalsu implements RepoKeuangan {
  RepoPalsu(this.data, {List<Dompet>? dompet}) : dompet = dompet ?? [cash, bca];

  List<Transaksi> data;
  List<Dompet> dompet;
  List<Transfer> transfer = [];
  List<KataKunci> kamus = [...kamusBawaan];
  List<PesanChat> chat = [];
  final dihapus = <String>{};
  final ditambah = <DraftTransaksi>[];
  final sumberTambah = <String>[];
  bool gagal = false;
  int _urut = 0;

  String _id(String awalan) => '$awalan${++_urut}';

  void _cekGagal() {
    if (gagal) throw Exception('offline');
  }

  @override
  Future<String> ambilNama() async => 'Dika';
  @override
  Future<List<Kategori>> ambilKategori() async => [makan, jajan, transport, belanja, lainK, gaji, lainM];
  @override
  Future<List<KataKunci>> ambilKataKunci() async => [...kamus];
  @override
  Future<List<Dompet>> ambilDompet() async => [...dompet];
  @override
  Future<List<Transaksi>> ambilTransaksi() async => data.where((t) => !dihapus.contains(t.id)).toList();
  @override
  Future<List<Transfer>> ambilTransfer() async => [...transfer];

  @override
  Future<String> tambah(DraftTransaksi d, {String sumber = 'manual', String? pesanChatId}) async {
    _cekGagal();
    ditambah.add(d);
    sumberTambah.add(sumber);
    final id = _id('tx');
    data = [tx(id, d.jenis, d.nominal, d.kategoriId, d.dompetId, d.tanggal, d.deskripsi, sumber), ...data];
    return id;
  }

  @override
  Future<void> ubah(String id, DraftTransaksi d) async {
    _cekGagal();
    data = [
      for (final t in data) t.id == id ? tx(id, d.jenis, d.nominal, d.kategoriId, d.dompetId, d.tanggal, d.deskripsi) : t,
    ];
  }

  @override
  Future<void> hapus(String id) async => dihapus.add(id);
  @override
  Future<void> batalHapus(String id) async => dihapus.remove(id);

  @override
  Future<void> simpanKataKunci(String kata, String kategoriId) async {
    _cekGagal();
    kamus = [
      for (final k in kamus)
        if (!(k.pribadi && k.kata == kata)) k,
      KataKunci(kata: kata, kategoriId: kategoriId, pribadi: true),
    ];
  }

  @override
  Future<void> tambahDompet({required String nama, required String tipe, required int saldoAwal}) async {
    _cekGagal();
    dompet = [...dompet, Dompet(id: _id('w'), nama: nama.trim(), tipe: tipe, saldoAwal: saldoAwal)];
  }

  @override
  Future<void> ubahDompet(String id, {required String nama, required String tipe, required int saldoAwal}) async {
    _cekGagal();
    dompet = [for (final d in dompet) d.id == id ? Dompet(id: id, nama: nama, tipe: tipe, saldoAwal: saldoAwal) : d];
  }

  @override
  Future<void> hapusDompet(String id) async {
    _cekGagal();
    dompet = dompet.where((d) => d.id != id).toList();
  }

  @override
  Future<String> tambahTransfer({
    required String? dariId,
    required String keId,
    required int nominal,
    required DateTime tanggal,
  }) async {
    _cekGagal();
    final id = _id('tf');
    transfer = [
      Transfer(id: id, dariId: dariId, keId: keId, nominal: nominal, tanggal: tanggal, catatan: '', dibuat: tanggal),
      ...transfer,
    ];
    return id;
  }

  @override
  Future<void> hapusTransfer(String id) async => transfer = transfer.where((t) => t.id != id).toList();

  @override
  Future<List<PesanChat>> ambilChat({int batas = 200}) async => [...chat];

  @override
  Future<PesanChat> tambahChat({
    required Peran peran,
    required String isi,
    String? intent,
    Map<String, dynamic>? payload,
  }) async {
    _cekGagal();
    final p = PesanChat(id: _id('m'), peran: peran, isi: isi, payload: payload, dibuat: DateTime.now());
    chat = [...chat, p];
    return p;
  }

  @override
  Future<void> ubahPayloadChat(String id, Map<String, dynamic> payload) async {
    _cekGagal();
    chat = [for (final p in chat) p.id == id ? p.denganPayload(payload) : p];
  }

  List<Celengan> celengan = [];
  List<Setoran> setoran = [];

  @override
  Future<List<Celengan>> ambilCelengan() async => [...celengan];
  @override
  Future<List<Setoran>> ambilSetoran() async => [...setoran];

  @override
  Future<void> tambahCelengan({required String nama, required int target, required int harian, required DateTime mulai}) async {
    _cekGagal();
    celengan = [...celengan, Celengan(id: _id('c'), nama: nama.trim(), target: target, harian: harian, mulai: mulai, dibuat: mulai)];
  }

  @override
  Future<void> ubahCelengan(String id,
      {required String nama, required int target, required int harian, required DateTime mulai}) async {
    _cekGagal();
    celengan = [
      for (final c in celengan)
        c.id == id ? Celengan(id: id, nama: nama.trim(), target: target, harian: harian, mulai: mulai, dibuat: c.dibuat) : c,
    ];
  }

  @override
  Future<void> hapusCelengan(String id) async {
    _cekGagal();
    celengan = celengan.where((c) => c.id != id).toList();
    setoran = setoran.where((s) => s.celenganId != id).toList();
  }

  @override
  Future<String> tambahSetoran({
    required String celenganId,
    required String dompetId,
    required int nominal,
    required DateTime tanggal,
  }) async {
    _cekGagal();
    final id = _id('s');
    setoran = [
      ...setoran,
      Setoran(id: id, celenganId: celenganId, dompetId: dompetId, tanggal: tanggal, nominal: nominal, dibuat: tanggal),
    ];
    return id;
  }

  @override
  Future<void> hapusSetoran(String id) async {
    _cekGagal();
    setoran = setoran.where((s) => s.id != id).toList();
  }

  List<Aset> aset = [];

  @override
  Future<List<Aset>> ambilAset() async => [...aset];

  @override
  Future<void> tambahAset({required String nama, required String jenis, required int nilai}) async {
    _cekGagal();
    aset = [...aset, Aset(id: _id('a'), nama: nama.trim(), jenis: jenis, nilai: nilai)];
  }

  @override
  Future<void> ubahAset(String id, {required String nama, required String jenis, required int nilai}) async {
    _cekGagal();
    aset = [for (final a in aset) a.id == id ? Aset(id: id, nama: nama.trim(), jenis: jenis, nilai: nilai) : a];
  }

  @override
  Future<void> hapusAset(String id) async {
    _cekGagal();
    aset = aset.where((a) => a.id != id).toList();
  }

  @override
  Future<void> hapusRiwayatChat() async {
    _cekGagal();
    chat = [];
  }

  @override
  Future<void> resetDataKeuangan() async {
    _cekGagal();
    data = [];
    dihapus.clear();
    transfer = [];
    chat = [];
    celengan = [];
    setoran = [];
    aset = [];
    dompet = [for (final d in dompet) Dompet(id: d.id, nama: d.nama, tipe: d.tipe, saldoAwal: 0)];
  }
}
