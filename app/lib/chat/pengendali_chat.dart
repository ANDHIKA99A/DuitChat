import 'package:material_ui/material_ui.dart';

import '../data/model.dart';
import '../data/toko_keuangan.dart';
import '../laporan/laporan.dart';
import '../util/format.dart';
import 'layanan_ai.dart';
import 'parser.dart';
import 'tanya_lokal.dart';

/// Isi payload pesan bot.
abstract final class JenisPayload {
  static const teks = 'teks';
  static const draf = 'draf';
  static const transfer = 'transfer';
  static const laporan = 'laporan';
  static const celengan = 'celengan';
}

/// Mengatur alur chat: kirim pesan, baca dengan parser, simpan kartu ke database.
/// Kalimat yang tidak dipahami parser dan pertanyaan bebas diteruskan ke [ai] (kalau ada).
class PengendaliChat extends ChangeNotifier {
  PengendaliChat(this.toko, {DateTime Function()? jam, this.ai}) : _jam = jam ?? DateTime.now;

  final TokoKeuangan toko;
  final DateTime Function() _jam;

  /// `null` = chat hanya memakai kamus, tanpa AI.
  final LayananAi? ai;

  List<PesanChat> pesan = const [];
  StatusMuat status = StatusMuat.memuat;
  bool mengirim = false;
  bool _sudahDimuat = false;

  /// Kartu yang sedang diproses, supaya tombol tidak bisa ditekan dua kali.
  final Set<String> sedangDiproses = {};

  Future<void> muatSekaliSaja() async {
    if (_sudahDimuat) return;
    await muat();
  }

  Future<void> muat() async {
    status = StatusMuat.memuat;
    notifyListeners();
    try {
      pesan = await toko.repo.ambilChat();
      status = StatusMuat.siap;
      _sudahDimuat = true;
    } catch (_) {
      status = StatusMuat.gagal;
    }
    notifyListeners();
  }

  /// Hapus semua pesan chat di server, lalu kosongkan layar chat.
  Future<void> hapusRiwayat() async {
    await toko.repo.hapusRiwayatChat();
    kosongkan();
  }

  /// Kosongkan pesan di memori tanpa memuat ulang (dipakai setelah riwayat dihapus atau data direset).
  void kosongkan() {
    pesan = const [];
    sedangDiproses.clear();
    status = StatusMuat.siap;
    _sudahDimuat = true;
    notifyListeners();
  }

  ParserChat _parser() => ParserChat(
        kategori: toko.kategori,
        kataKunci: toko.kataKunci,
        dompet: toko.dompet,
        dompetDefaultId: toko.dompetDefault() ?? '',
        acuan: _jam(),
      );

  Future<void> _tambah(PesanChat p) async {
    pesan = [...pesan, p];
    notifyListeners();
  }

  Future<void> _botBilang(String teks,
      {List<String> saran = const [], String intent = 'lainnya', bool dariAi = false}) async {
    await _tambah(await toko.repo.tambahChat(
      peran: Peran.bot,
      isi: teks,
      intent: intent,
      payload: {'jenis': JenisPayload.teks, if (saran.isNotEmpty) 'saran': saran, if (dariAi) 'ai': true},
    ));
  }

  Future<void> _kirimDraf(List<DrafChat> draf, {String? isi, bool dariAi = false}) async {
    await _tambah(await toko.repo.tambahChat(
      peran: Peran.bot,
      isi: isi ?? 'Aku menemukan ${draf.length} transaksi. Cek dulu sebelum disimpan ya.',
      intent: 'catat',
      payload: {
        'jenis': JenisPayload.draf,
        'draf': [for (final d in draf) d.keJson()],
        'diringkas': false,
        if (dariAi) 'ai': true,
      },
    ));
  }

  /// Kirim pesan pengguna lalu balas. Melempar error kalau gagal tersimpan, supaya teks tidak hilang.
  Future<void> kirim(String teks) async {
    final t = teks.trim();
    if (t.isEmpty || mengirim) return;
    mengirim = true;
    notifyListeners();
    try {
      final parser = _parser();
      final jawaban = parser.jawab(t);
      await _tambah(await toko.repo.tambahChat(peran: Peran.user, isi: t, intent: jawaban.intent));
      switch (jawaban) {
        case JawabanDraf(:final draf):
          await _tebakKategori(t, draf);
          await _kirimDraf(draf);
        case JawabanTransfer(:final dariId, :final keId, :final nominal, :final tanggal):
          await _tambah(await toko.repo.tambahChat(
            peran: Peran.bot,
            isi: dariId == null ? 'Aku menemukan 1 isi saldo. Cek dulu ya.' : 'Aku menemukan 1 transfer. Cek dulu ya.',
            intent: 'transfer',
            payload: {
              'jenis': JenisPayload.transfer,
              'dari': dariId,
              'ke': keId,
              'nominal': nominal,
              'tanggal': tanggalISO(tanggal),
              'status': 'draf',
            },
          ));
        case JawabanLaporan(:final periode):
          final l = Laporan.hitung(toko, periode, _jam());
          await _tambah(await toko.repo.tambahChat(
            peran: Peran.bot,
            isi: l.kalimatSingkat,
            intent: 'laporan',
            payload: {'jenis': JenisPayload.laporan, 'periode': periode.name, 'acuan': tanggalISO(_jam())},
          ));
        case JawabanNabung(:final nominal, :final tanggal, :final dompetId):
          await _nabung(t, nominal, tanggal, dompetId);
        case JawabanTeks(intent: 'tanya'):
          await _jawabPertanyaan(t, parser, jawaban);
        case JawabanTeks(bingung: true) when ai != null:
          await _bacaDenganAi(t, jawaban);
        case JawabanTeks(:final teks, :final saran, :final intent):
          await _botBilang(teks, saran: saran, intent: intent);
      }
    } finally {
      mengirim = false;
      notifyListeners();
    }
  }

  // ---------------- Celengan ----------------

  /// "nabung 10k": langsung disetor ke target celengan (bisa dihapus lagi dari kalender).
  /// Target dipilih dari nama yang disebut, atau satu-satunya target yang belum tercapai.
  Future<void> _nabung(String t, int nominal, DateTime tanggal, String? dompetId) async {
    final acuan = tanggalSaja(_jam());
    if (toko.celengan.isEmpty) {
      await _botBilang('Kamu belum punya target celengan. Buat dulu di menu Celengan, '
          'misalnya "HP baru" Rp1.500.000 dengan Rp20.000 per hari.', intent: 'nabung');
      return;
    }
    final kecil = t.toLowerCase();
    final disebut = [for (final c in toko.celengan) if (kecil.contains(c.nama.toLowerCase())) c];
    final aktif = [for (final c in toko.celengan) if (!toko.infoCelengan(c, acuan: acuan).tercapai) c];
    final Celengan? c = disebut.length == 1 ? disebut.first : (aktif.length == 1 ? aktif.first : null);
    if (c == null) {
      if (aktif.isEmpty) {
        await _botBilang('Semua target celenganmu sudah tercapai. Buat target baru di menu Celengan.', intent: 'nabung');
      } else {
        final nama = aktif.map((x) => x.nama).join(', ');
        await _botBilang('Mau nabung ke target yang mana? Sebut namanya, misalnya '
            '"nabung ${angkaRibuan(nominal)} ${aktif.first.nama.toLowerCase()}". Targetmu: $nama.', intent: 'nabung');
      }
      return;
    }
    if (tanggal.isBefore(c.mulai) || tanggal.isAfter(c.sampai) || tanggal.isAfter(acuan)) {
      await _botBilang('Tanggal ${tanggalRelatif(tanggal, acuan: acuan).toLowerCase()} di luar periode target '
          '"${c.nama}" (${rentangTanggal(c.mulai, c.sampai)}).', intent: 'nabung');
      return;
    }
    final dompet = dompetId ?? toko.dompetDefault();
    final tolak = dompet == null ? 'Kamu belum punya dompet.' : toko.alasanTolakSetoran(c, dompet, nominal, acuan: acuan);
    if (tolak != null) {
      await _botBilang(tolak, intent: 'nabung');
      return;
    }
    await toko.tambahSetoran(celenganId: c.id, dompetId: dompet!, nominal: nominal, tanggal: tanggal);
    final info = toko.infoCelengan(c, acuan: acuan);
    final got = info.setoranPada(tanggal);
    final hari = tanggal == acuan ? 'hari ini' : 'tanggal ${tanggal.day}';
    final b = StringBuffer('Masuk ${rupiah(nominal)} ke celengan "${c.nama}" dari ${toko.dompetById(dompet)?.nama}. ');
    if (info.tercapai) {
      b.write('Target tercapai! ');
    } else if (got >= c.harian) {
      b.write('Tanggal ${tanggal.day} sudah tercoret. ');
    } else {
      b.write('Setoran $hari ${rupiah(got)}, kurang ${rupiah(c.harian - got)} lagi supaya tercoret. ');
    }
    b.write('Progres ${info.persen}% (${rupiah(info.total)} dari ${rupiah(c.target)}).');
    await _tambah(await toko.repo.tambahChat(
      peran: Peran.bot,
      isi: b.toString(),
      intent: 'nabung',
      payload: {'jenis': JenisPayload.celengan, 'id': c.id},
    ));
  }

  // ---------------- AI ----------------

  /// Kata yang belum ada di kamus ("sepatu 250k"): minta AI menebak kategorinya.
  /// Nominal dan tanggal tetap dari parser. Kalau AI gagal, draf tetap masuk Lainnya.
  Future<void> _tebakKategori(String t, List<DrafChat> draf) async {
    final ai = this.ai;
    final perlu = draf.where((d) => d.takDikenal).toList();
    if (ai == null || perlu.isEmpty) return;
    final HasilBacaAi hasil;
    try {
      // Hanya menebak kategori: kalau AI lambat, jangan buat pengguna menunggu. Draf tetap muncul di Lainnya.
      hasil = await ai.bacaKalimat(t, kategori: toko.kategori, dompet: toko.dompet, hariIni: tanggalSaja(_jam()))
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      return;
    }
    final sisa = [...hasil.transaksi];
    for (final d in perlu) {
      final i = sisa.indexWhere((x) => x.nominal == d.nominal && x.jenis == d.jenis);
      if (i < 0) continue;
      final x = sisa.removeAt(i);
      final k = toko.kategoriById(x.kategoriId);
      if (k == null || k.jenis != d.jenis || k.ikon == 'lain') continue;
      d.kategoriId = k.id;
      d.tebakanAi = true;
      if (x.kataKunci.isNotEmpty) d.kata = x.kataKunci;
    }
  }

  /// Kalimat yang sama sekali tidak dipahami parser ("beli sepatu dua ratus ribu"): AI membaca semuanya.
  Future<void> _bacaDenganAi(String t, JawabanTeks cadangan) async {
    final HasilBacaAi hasil;
    try {
      // Ringkasan angka ikut dikirim, supaya AI bisa langsung menjawab kalau ternyata ini pertanyaan atau minta saran.
      hasil = await ai!.bacaKalimat(t,
          kategori: toko.kategori,
          dompet: toko.dompet,
          hariIni: tanggalSaja(_jam()),
          ringkasan: ringkasanUntukAi(toko, _jam()));
    } on GagalAi catch (e) {
      await _botBilang('${e.pesan} ${cadangan.teks}', saran: cadangan.saran);
      return;
    } catch (_) {
      await _botBilang('${const GagalAi('ai_gagal').pesan} ${cadangan.teks}', saran: cadangan.saran);
      return;
    }
    final hariIni = tanggalSaja(_jam());
    final dompetUtama = toko.dompetDefault() ?? (toko.dompet.isEmpty ? '' : toko.dompet.first.id);
    final cap = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final draf = <DrafChat>[];
    for (final x in hasil.transaksi) {
      final k = toko.kategoriById(x.kategoriId);
      if (k == null || k.jenis != x.jenis || x.nominal <= 0 || x.nominal > 999999999999) continue;
      final deskripsi = x.deskripsi.trim().isEmpty ? k.nama : x.deskripsi.trim();
      draf.add(DrafChat(
        id: 'ai$cap${draf.length}',
        jenis: k.jenis,
        nominal: x.nominal,
        kategoriId: k.id,
        // Patokannya Lainnya: kalau disimpan dengan kategori lain, kata kuncinya diingat untuk lain kali.
        kategoriOtomatisId: toko.kategoriLainnya(k.jenis)?.id ?? k.id,
        dompetId: toko.dompetById(x.dompetId ?? '') != null ? x.dompetId! : dompetUtama,
        deskripsi: deskripsi.length > 60 ? deskripsi.substring(0, 60).trim() : deskripsi,
        tanggal: x.tanggal.isAfter(hariIni) ? hariIni : tanggalSaja(x.tanggal),
        kata: x.kataKunci.isNotEmpty ? x.kataKunci : deskripsi.toLowerCase(),
        tebakanAi: true,
      ));
    }
    if (draf.isEmpty) {
      if (hasil.jenis == 'jawaban' && hasil.balasan.isNotEmpty) {
        // Pertanyaan, minta saran, atau obrolan: sudah dijawab AI, tidak perlu contoh kalimat.
        await _botBilang(hasil.balasan, intent: 'tanya', dariAi: true);
        return;
      }
      await _botBilang(hasil.balasan.isEmpty ? cadangan.teks : hasil.balasan, saran: cadangan.saran, dariAi: true);
      return;
    }
    await _kirimDraf(draf,
        isi: 'Aku membaca kalimatmu dengan bantuan AI dan menemukan ${draf.length} transaksi. '
            'Cek nominal dan kategorinya dulu ya.',
        dariAi: true);
  }

  /// Pertanyaan umum dijawab langsung dari catatan. Sisanya ke AI dengan ringkasan angka.
  Future<void> _jawabPertanyaan(String t, ParserChat parser, JawabanTeks cadangan) async {
    final lokal = jawabLokal(t, toko, parser, _jam());
    if (lokal != null) {
      await _botBilang(lokal, intent: 'tanya');
      return;
    }
    final ai = this.ai;
    if (ai == null) {
      await _botBilang(cadangan.teks, saran: cadangan.saran, intent: 'tanya');
      return;
    }
    String jawaban;
    try {
      jawaban = await ai.tanya(t, ringkasanUntukAi(toko, _jam()));
    } catch (e) {
      final g = e is GagalAi ? e : const GagalAi('ai_gagal');
      await _botBilang('${g.pesan} ${cadangan.teks}', saran: cadangan.saran, intent: 'tanya');
      return;
    }
    await _botBilang(jawaban, intent: 'tanya', dariAi: true);
  }

  // ---------------- Kartu draf transaksi ----------------

  static List<DrafChat> drafDari(PesanChat p) =>
      [for (final m in (p.payload?['draf'] as List? ?? const [])) DrafChat.dariJson((m as Map).cast<String, dynamic>())];

  Future<PesanChat> _simpanDraf(PesanChat p, List<DrafChat> draf, {bool? diringkas}) async {
    final payload = {
      ...?p.payload,
      'draf': [for (final d in draf) d.keJson()],
      'diringkas': ?diringkas,
    };
    final baru = p.denganPayload(payload);
    pesan = [for (final x in pesan) x.id == p.id ? baru : x];
    notifyListeners();
    await toko.repo.ubahPayloadChat(p.id, payload);
    return baru;
  }

  Future<T> _proses<T>(String kunci, Future<T> Function() kerja) async {
    sedangDiproses.add(kunci);
    notifyListeners();
    try {
      return await kerja();
    } finally {
      sedangDiproses.remove(kunci);
      notifyListeners();
    }
  }

  /// Simpan satu draf jadi transaksi. [ubahan] diisi kalau pengguna mengedit lewat form.
  Future<void> simpanDraf(PesanChat p, String drafId, {DraftTransaksi? ubahan}) => _proses(drafId, () async {
        final semua = drafDari(_terbaru(p));
        final d = semua.firstWhere((x) => x.id == drafId);
        if (!d.terbuka) return;
        if (ubahan != null) d.terapkan(ubahan);
        d.transaksiId = await toko.tambah(d.keDraftTransaksi(), sumber: 'chat', pesanChatId: p.id);
        d.status = 'tersimpan';
        var terkini = await _simpanDraf(_terbaru(p), semua);

        // Kategori diganti pengguna: ingat kata kuncinya untuk lain kali.
        final kata = d.kata.trim().toLowerCase();
        if (d.kategoriId != d.kategoriOtomatisId && kata.isNotEmpty && kata.length <= 40) {
          try {
            await toko.ingatKataKunci(kata, d.kategoriId);
            final nama = toko.kategoriById(d.kategoriId)?.nama ?? 'kategori itu';
            await _botBilang('Siap, mulai sekarang "$kata" aku catat sebagai $nama.');
          } catch (_) {
            // Transaksinya sudah tersimpan; gagal mengingat kata kunci tidak perlu menggagalkan semuanya.
          }
        }
        terkini = _terbaru(terkini);
        await _ringkasKalauSelesai(terkini);
      });

  Future<void> batalDraf(PesanChat p, String drafId) => _proses(drafId, () async {
        final semua = drafDari(_terbaru(p));
        final d = semua.firstWhere((x) => x.id == drafId);
        if (!d.terbuka) return;
        d.status = 'batal';
        await _ringkasKalauSelesai(await _simpanDraf(_terbaru(p), semua));
      });

  PesanChat _terbaru(PesanChat p) => pesan.firstWhere((x) => x.id == p.id, orElse: () => p);

  Future<void> _ringkasKalauSelesai(PesanChat p) async {
    final semua = drafDari(p);
    if (p.payload?['diringkas'] == true || semua.any((d) => d.terbuka)) return;
    await _simpanDraf(p, semua, diringkas: true);
    final tersimpan = semua.where((d) => d.status == 'tersimpan').length;
    if (tersimpan == 0) {
      await _botBilang('Oke, semua dibatalkan. Tidak ada yang dicatat.');
      return;
    }
    final hariIni = toko.keluarPadaTanggal(tanggalSaja(_jam()));
    await _botBilang('$tersimpan transaksi tersimpan. Pengeluaran hari ini ${rupiah(hariIni.total)} '
        'dari ${hariIni.jumlah} transaksi.');
  }

  // ---------------- Kartu transfer ----------------

  Future<void> simpanTransfer(PesanChat p) => _proses(p.id, () async {
        final terkini = _terbaru(p);
        final m = terkini.payload!;
        if (m['status'] != 'draf') return;
        final dariId = m['dari'] as String?;
        final nominal = (m['nominal'] as num).toInt();
        final id = await toko.tambahTransfer(
          dariId: dariId,
          keId: m['ke'] as String,
          nominal: nominal,
          tanggal: bacaTanggalISO(m['tanggal'] as String),
        );
        await _ubahTransfer(terkini, {'status': 'tersimpan', 'transfer_id': id});
        final ke = toko.dompetById(m['ke'] as String);
        final saldoKe = rupiah(toko.saldoDompet(ke?.id ?? ''));
        if (dariId == null) {
          await _botBilang('Saldo ${ke?.nama} bertambah ${rupiah(nominal)}, sekarang $saldoKe. '
              'Tidak dihitung sebagai pemasukan.');
          return;
        }
        final dari = toko.dompetById(dariId);
        await _botBilang('Transfer tercatat. Saldo ${dari?.nama} sekarang ${rupiah(toko.saldoDompet(dariId))}, '
            '${ke?.nama} $saldoKe.');
      });

  Future<void> batalTransfer(PesanChat p) => _proses(p.id, () async {
        final terkini = _terbaru(p);
        if (terkini.payload!['status'] != 'draf') return;
        await _ubahTransfer(terkini, {'status': 'batal'});
        await _botBilang(terkini.payload!['dari'] == null
            ? 'Oke, isi saldonya tidak dicatat.'
            : 'Oke, transfernya tidak dicatat.');
      });

  Future<void> _ubahTransfer(PesanChat p, Map<String, dynamic> ubah) async {
    final payload = {...?p.payload, ...ubah};
    pesan = [for (final x in pesan) x.id == p.id ? p.denganPayload(payload) : x];
    notifyListeners();
    await toko.repo.ubahPayloadChat(p.id, payload);
  }
}
