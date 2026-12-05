import 'dart:typed_data';

import 'package:duitchat/chat/layanan_ai.dart';
import 'package:duitchat/chat/parser.dart';
import 'package:duitchat/chat/pengendali_chat.dart';
import 'package:duitchat/data/model.dart';
import 'package:duitchat/data/toko_keuangan.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repo_palsu.dart';

final jam = DateTime(2026, 12, 5, 10);

/// AI palsu: mengembalikan jawaban yang sudah disiapkan, atau melempar [gagal].
class AiPalsu implements LayananAi {
  List<TransaksiAi> transaksi = [];
  String balasan = '';
  String jawaban = 'Jawaban AI';
  GagalAi? gagal;
  final kalimatDibaca = <String>[];
  Map<String, dynamic>? ringkasanTerakhir;

  /// jenis_balasan dari server untuk mode catat.
  String jenis = 'bingung';
  Map<String, dynamic>? ringkasanCatat;

  @override
  Future<HasilBacaAi> bacaKalimat(String teks,
      {required List<Kategori> kategori,
      required List<Dompet> dompet,
      required DateTime hariIni,
      Map<String, dynamic>? ringkasan}) async {
    kalimatDibaca.add(teks);
    ringkasanCatat = ringkasan;
    if (gagal != null) throw gagal!;
    return HasilBacaAi(transaksi: transaksi, balasan: balasan, jenis: jenis);
  }

  @override
  Future<InfoServerAi> cekServer() async => const InfoServerAi(versi: InfoServerAi.versiTerbaru, geminiSiap: true, ms: 120);

  @override
  Future<String> tanya(String pertanyaan, Map<String, dynamic> ringkasan) async {
    ringkasanTerakhir = ringkasan;
    if (gagal != null) throw gagal!;
    return jawaban;
  }

  HasilStruk struk = const HasilStruk(struk: null, balasan: 'Ini bukan struk.');
  int strukDibaca = 0;

  @override
  Future<HasilStruk> bacaStruk(Uint8List gambar,
      {required List<Kategori> kategori, required List<Dompet> dompet, required DateTime hariIni}) async {
    strukDibaca++;
    if (gagal != null) throw gagal!;
    return struk;
  }
}

TransaksiAi aiTx(int nominal, String kategoriId, String kata, {Jenis jenis = Jenis.keluar}) => TransaksiAi(
      jenis: jenis,
      nominal: nominal,
      kategoriId: kategoriId,
      dompetId: null,
      deskripsi: 'Sepatu',
      tanggal: DateTime(2026, 12, 5),
      kataKunci: kata,
    );

Future<(PengendaliChat, TokoKeuangan, RepoPalsu, AiPalsu)> siapkan({List<Transaksi> data = const [], bool pakaiAi = true}) async {
  final repo = RepoPalsu([...data]);
  final toko = TokoKeuangan(repo);
  await toko.muat();
  final ai = AiPalsu();
  final chat = PengendaliChat(toko, jam: () => jam, ai: pakaiAi ? ai : null);
  await chat.muat();
  return (chat, toko, repo, ai);
}

void main() {
  group('AI menebak kategori kata baru', () {
    test('"sepatu 250k": AI menebak Belanja, setelah disimpan katanya diingat', () async {
      final (chat, toko, repo, ai) = await siapkan();
      ai.transaksi = [aiTx(250000, 'k-belanja', 'sepatu')];
      await chat.kirim('sepatu 250k');
      final kartu = chat.pesan.last;
      final d = PengendaliChat.drafDari(kartu).single;
      expect((d.kategoriId, d.tebakanAi, d.kata, d.nominal), ('k-belanja', true, 'sepatu', 250000));

      await chat.simpanDraf(kartu, d.id);
      expect(repo.kamus.where((k) => k.pribadi).map((k) => (k.kata, k.kategoriId)), [('sepatu', 'k-belanja')]);

      // Kalimat berikutnya dikenali kamus pribadi, AI tidak dipanggil lagi.
      await chat.kirim('sepatu lari 300k');
      expect(ai.kalimatDibaca, ['sepatu 250k']);
    });

    test('AI gagal: draf tetap muncul di Lainnya', () async {
      final (chat, _, _, ai) = await siapkan();
      ai.gagal = const GagalAi('ai_gagal');
      await chat.kirim('sepatu 250k');
      final d = PengendaliChat.drafDari(chat.pesan.last).single;
      expect((d.kategoriId, d.tebakanAi), ('k-lain-k', false));
    });

    test('kata yang sudah ada di kamus tidak memanggil AI', () async {
      final (chat, _, _, ai) = await siapkan();
      await chat.kirim('kopi 18k');
      expect(ai.kalimatDibaca, isEmpty);
    });
  });

  group('AI membaca kalimat yang tidak dipahami', () {
    test('"beli sepatu dua ratus ribu" jadi kartu dengan label AI', () async {
      final (chat, _, _, ai) = await siapkan();
      ai.transaksi = [aiTx(200000, 'k-belanja', 'sepatu')];
      await chat.kirim('beli sepatu dua ratus ribu');
      final kartu = chat.pesan.last;
      expect(kartu.payload!['ai'], true);
      final d = PengendaliChat.drafDari(kartu).single;
      expect((d.nominal, d.kategoriId, d.kategoriOtomatisId, d.dompetId), (200000, 'k-belanja', 'k-lain-k', 'w-cash'));
    });

    test('AI tidak menemukan transaksi: balasannya dipakai', () async {
      final (chat, _, _, ai) = await siapkan();
      ai.balasan = 'Aku belum lihat nominalnya. Coba tulis "bakso 15rb".';
      await chat.kirim('blablabla dua ratus');
      expect(chat.pesan.last.isi, 'Aku belum lihat nominalnya. Coba tulis "bakso 15rb".');
      expect(chat.pesan.last.payload!['saran'], contohKalimat);
    });

    test('kuota habis: diberi tahu, lalu contoh kalimat', () async {
      final (chat, _, _, ai) = await siapkan();
      ai.gagal = const GagalAi('kuota_habis');
      await chat.kirim('blablabla dua ratus');
      expect(chat.pesan.last.isi, startsWith('Kuota AI hari ini sudah habis'));
      expect(chat.pesan.last.isi, contains('belum menangkap'));
    });
  });

  group('Tanya jawab', () {
    final data = [
      tx('a', Jenis.keluar, 60000, 'k-makan', 'w-cash', DateTime(2026, 12, 1)),
      tx('b', Jenis.keluar, 40000, 'k-trans', 'w-cash', DateTime(2026, 12, 5)),
    ];

    test('pertanyaan umum dijawab langsung tanpa AI', () async {
      final (chat, _, _, ai) = await siapkan(data: data);
      Future<String> tanya(String t) async {
        await chat.kirim(t);
        return chat.pesan.last.isi;
      }

      expect(await tanya('saldo bca berapa?'), 'Saldo BCA sekarang Rp0.');
      expect(await tanya('saldo semua dompet berapa?'), 'Total saldo semua dompet Rp0: Cash Rp0, BCA Rp0.');
      expect(await tanya('kategori apa paling boros bulan ini?'),
          'Pengeluaran terbesar bulan ini: Makan & Minum Rp60.000 (60% dari total Rp100.000).');
      expect(await tanya('berapa habis buat makan bulan ini?'),
          'Pengeluaran Makan & Minum bulan ini Rp60.000 dari 1 transaksi (60% dari total pengeluaran).');
      expect(await tanya('rata-rata pengeluaran per hari?'),
          'Rata-rata pengeluaran per hari bulan ini Rp20.000, dari 5 hari yang sudah lewat.');
      expect(await tanya('berapa pengeluaran hari ini?'), 'Pengeluaran hari ini Rp40.000 dari 1 transaksi.');
      expect(ai.ringkasanTerakhir, isNull);
    });

    test('pertanyaan bebas dikirim ke AI dengan ringkasan angka saja', () async {
      final (chat, _, _, ai) = await siapkan(data: data);
      ai.jawaban = 'Bulan ini pengeluaranmu Rp100.000, paling banyak untuk makan.';
      await chat.kirim('kenapa aku boros?');
      expect(chat.pesan.last.isi, ai.jawaban);
      expect(chat.pesan.last.payload!['ai'], true);
      final r = ai.ringkasanTerakhir!;
      expect((r['bulan_ini'] as Map)['pengeluaran'], 100000);
      expect(r.toString(), isNot(contains('deskripsi')));
    });

    test('permintaan tanpa angka ("kasih saran hemat") dijawab AI, bukan dicatat', () async {
      final (chat, _, _, ai) = await siapkan(data: data);
      ai.jawaban = 'Kurangi jajan makan di luar, itu pengeluaran terbesarmu.';
      await chat.kirim('kasih saran hemat buat bulan ini');
      expect(ai.kalimatDibaca, isEmpty);
      expect(ai.ringkasanTerakhir, isNotNull);
      expect(chat.pesan.last.isi, ai.jawaban);
    });

    test('obrolan keuangan apa pun: AI membaca dengan ringkasan lalu menjawab tanpa contoh kalimat', () async {
      final (chat, _, _, ai) = await siapkan(data: data);
      ai
        ..jenis = 'jawaban'
        ..balasan = 'Bisa, mulai sisihkan sedikit tiap gajian ya.';
      await chat.kirim('aku pengen punya rumah tapi gajiku pas-pasan');
      expect(ai.kalimatDibaca, ['aku pengen punya rumah tapi gajiku pas-pasan']);
      expect((ai.ringkasanCatat!['bulan_ini'] as Map)['pengeluaran'], 100000);
      expect(chat.pesan.last.isi, ai.balasan);
      expect(chat.pesan.last.payload!['ai'], true);
      expect(chat.pesan.last.payload!['saran'], isNull);
    });

    test('pertanyaan yang menyebut angka tidak dicatat sebagai transaksi', () async {
      final (chat, _, _, ai) = await siapkan(data: data);
      ai.jawaban = 'Idealnya sisihkan 10-20% dari gaji.';
      await chat.kirim('kalau gaji 5jt idealnya nabung berapa?');
      expect(ai.ringkasanTerakhir, isNotNull);
      expect(chat.pesan.last.isi, ai.jawaban);
      expect(chat.pesan.last.payload!['jenis'], isNot('draf'));
    });

    test('tanpa AI: pertanyaan bebas diberi contoh pertanyaan', () async {
      final (chat, _, _, _) = await siapkan(data: data, pakaiAi: false);
      await chat.kirim('kenapa aku boros?');
      expect(chat.pesan.last.payload!['saran'], contohPertanyaan);
    });
  });
}
