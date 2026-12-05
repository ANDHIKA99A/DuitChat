import 'package:material_ui/material_ui.dart';

import '../data/model.dart';
import '../data/toko_keuangan.dart';
import '../util/format.dart';
import 'parser.dart';

/// Isi payload pesan bot.
abstract final class JenisPayload {
  static const teks = 'teks';
  static const draf = 'draf';
  static const transfer = 'transfer';
}

/// Mengatur alur chat: kirim pesan, baca dengan parser, simpan kartu ke database.
class PengendaliChat extends ChangeNotifier {
  PengendaliChat(this.toko, {DateTime Function()? jam}) : _jam = jam ?? DateTime.now;

  final TokoKeuangan toko;
  final DateTime Function() _jam;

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

  Future<void> _botBilang(String teks, {List<String> saran = const [], String intent = 'lainnya'}) async {
    await _tambah(await toko.repo.tambahChat(
      peran: Peran.bot,
      isi: teks,
      intent: intent,
      payload: {'jenis': JenisPayload.teks, if (saran.isNotEmpty) 'saran': saran},
    ));
  }

  /// Kirim pesan pengguna lalu balas. Melempar error kalau gagal tersimpan, supaya teks tidak hilang.
  Future<void> kirim(String teks) async {
    final t = teks.trim();
    if (t.isEmpty || mengirim) return;
    mengirim = true;
    notifyListeners();
    try {
      final jawaban = _parser().jawab(t);
      await _tambah(await toko.repo.tambahChat(peran: Peran.user, isi: t, intent: jawaban.intent));
      switch (jawaban) {
        case JawabanDraf(:final draf):
          final n = draf.length;
          await _tambah(await toko.repo.tambahChat(
            peran: Peran.bot,
            isi: 'Aku menemukan $n transaksi. Cek dulu sebelum disimpan ya.',
            intent: 'catat',
            payload: {'jenis': JenisPayload.draf, 'draf': [for (final d in draf) d.keJson()], 'diringkas': false},
          ));
        case JawabanTransfer(:final dariId, :final keId, :final nominal, :final tanggal):
          await _tambah(await toko.repo.tambahChat(
            peran: Peran.bot,
            isi: 'Aku menemukan 1 transfer. Cek dulu ya.',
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
        case JawabanTeks(:final teks, :final saran, :final intent):
          await _botBilang(teks, saran: saran, intent: intent);
      }
    } finally {
      mengirim = false;
      notifyListeners();
    }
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
        final id = await toko.tambahTransfer(
          dariId: m['dari'] as String,
          keId: m['ke'] as String,
          nominal: (m['nominal'] as num).toInt(),
          tanggal: bacaTanggalISO(m['tanggal'] as String),
        );
        await _ubahTransfer(terkini, {'status': 'tersimpan', 'transfer_id': id});
        final dari = toko.dompetById(m['dari'] as String), ke = toko.dompetById(m['ke'] as String);
        await _botBilang('Transfer tercatat. Saldo ${dari?.nama} sekarang ${rupiah(toko.saldoDompet(dari?.id ?? ''))}, '
            '${ke?.nama} ${rupiah(toko.saldoDompet(ke?.id ?? ''))}.');
      });

  Future<void> batalTransfer(PesanChat p) => _proses(p.id, () async {
        final terkini = _terbaru(p);
        if (terkini.payload!['status'] != 'draf') return;
        await _ubahTransfer(terkini, {'status': 'batal'});
        await _botBilang('Oke, transfernya tidak dicatat.');
      });

  Future<void> _ubahTransfer(PesanChat p, Map<String, dynamic> ubah) async {
    final payload = {...?p.payload, ...ubah};
    pesan = [for (final x in pesan) x.id == p.id ? p.denganPayload(payload) : x];
    notifyListeners();
    await toko.repo.ubahPayloadChat(p.id, payload);
  }
}
