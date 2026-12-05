import '../data/model.dart';
import '../transaksi/periode.dart';
import '../util/format.dart';

// Dipindahkan dari parser prototipe (prototype/index.html), logikanya sama.

/// Bahasa gaul untuk nominal.
const _slang = [
  ('setengah juta', 500000), ('cepekceng', 100000), ('sejuta', 1000000), ('goban', 50000),
  ('ceban', 10000), ('goceng', 5000), ('noceng', 2000), ('seceng', 1000), ('seribu', 1000),
  ('gopek', 500), ('cepek', 100),
];

/// Kata yang menandakan pemasukan.
const _kataMasuk = [
  'gajian', 'gaji', 'dapat', 'dapet', 'dikasih', 'dikirim', 'kiriman', 'terima', 'nerima', 'pemasukan',
  'masuk', 'bonus', 'thr', 'laku', 'cair', 'untung', 'transferan', 'angpao', 'angpau', 'cashback',
  'hadiah', 'jualan', 'honor', 'upah', 'freelance', 'omzet',
];

/// Nama dompet populer: kalau disebut tapi belum dibuat, pengguna diberi tahu.
const dompetPopuler = [
  'gopay', 'ovo', 'dana', 'shopeepay', 'linkaja', 'bca', 'bri', 'bni', 'mandiri', 'jago', 'seabank',
  'blu', 'jenius', 'cimb', 'permata', 'btn',
];

/// Kata pengisi yang dibuang dari catatan.
const _kataPengisi = [
  'hari ini', 'kemarin lusa', 'kemarin', 'kemaren', 'kmrn', 'tadi', 'barusan', 'pagi', 'siang', 'sore',
  'malam', 'keluar', 'pengeluaran', 'pemasukan', 'buat', 'untuk', 'utk', 'bwt', 'beli', 'bayar', 'bayarin',
  'isi', 'habis', 'abis', 'dapat', 'dapet', 'terima', 'nerima', 'masuk', 'rp', 'sebesar', 'seharga', 'harga',
  'aku', 'saya', 'gue', 'gw', 'tuh', 'nih', 'yang', 'yg', 'di', 'ke', 'dari', 'tambah', 'total', 'sekitar',
  'uang', 'duit', 'lagi', 'juga', 'pakai', 'pake', 'via', 'lewat', 'cash', 'tunai',
];

String _escRe(String s) => s.replaceAllMapped(RegExp(r'[.*+?^${}()|[\]\\]'), (m) => '\\${m[0]}');

/// Apakah [kata] muncul sebagai kata utuh di [t] (bukan potongan kata lain).
bool adaKata(String t, String kata) => RegExp('(^|[^a-z0-9])${_escRe(kata)}([^a-z0-9]|\$)').hasMatch(t);

String _kapital(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// Draf transaksi hasil membaca chat. Disimpan di payload pesan bot, jadi bisa dibuat ulang dari JSON.
class DrafChat {
  DrafChat({
    required this.id,
    required this.jenis,
    required this.nominal,
    required this.kategoriId,
    required this.kategoriOtomatisId,
    required this.dompetId,
    required this.deskripsi,
    required this.tanggal,
    required this.kata,
    this.takDikenal = false,
    this.diasumsikan = false,
    this.dariKamusPribadi = false,
    this.dompetAsing,
    this.tebakanAi = false,
    this.status = 'draf',
    this.transaksiId,
  });

  final String id;
  Jenis jenis;
  int nominal;
  String kategoriId;

  /// Kategori tebakan awal. Kalau pengguna menggantinya, kata kuncinya diingat.
  final String kategoriOtomatisId;
  String dompetId;
  String deskripsi;
  DateTime tanggal;

  /// Kata yang dipakai untuk menebak kategori (atau catatan kalau tidak ada yang cocok).
  String kata;
  final bool takDikenal;
  final bool diasumsikan;
  final bool dariKamusPribadi;
  final String? dompetAsing;

  /// Kategori (atau seluruh draf) ditebak AI. Kalau disimpan, kata kuncinya diingat.
  bool tebakanAi;

  /// draf, tersimpan, batal
  String status;
  String? transaksiId;

  bool get terbuka => status == 'draf';

  DraftTransaksi keDraftTransaksi() => DraftTransaksi(
        jenis: jenis,
        nominal: nominal,
        kategoriId: kategoriId,
        dompetId: dompetId,
        deskripsi: deskripsi,
        tanggal: tanggal,
      );

  void terapkan(DraftTransaksi d) {
    jenis = d.jenis;
    nominal = d.nominal;
    kategoriId = d.kategoriId;
    dompetId = d.dompetId;
    deskripsi = d.deskripsi.trim();
    tanggal = d.tanggal;
  }

  Map<String, dynamic> keJson() => {
        'id': id,
        'jenis': jenis.name,
        'nominal': nominal,
        'kategori_id': kategoriId,
        'kategori_otomatis_id': kategoriOtomatisId,
        'dompet_id': dompetId,
        'deskripsi': deskripsi,
        'tanggal': tanggalISO(tanggal),
        'kata': kata,
        'tak_dikenal': takDikenal,
        'diasumsikan': diasumsikan,
        'dari_kamus_pribadi': dariKamusPribadi,
        'dompet_asing': dompetAsing,
        'tebakan_ai': tebakanAi,
        'status': status,
        'transaksi_id': transaksiId,
      };

  factory DrafChat.dariJson(Map<String, dynamic> m) => DrafChat(
        id: m['id'] as String,
        jenis: Jenis.dari(m['jenis'] as String),
        nominal: (m['nominal'] as num).toInt(),
        kategoriId: m['kategori_id'] as String,
        kategoriOtomatisId: m['kategori_otomatis_id'] as String,
        dompetId: m['dompet_id'] as String,
        deskripsi: m['deskripsi'] as String,
        tanggal: bacaTanggalISO(m['tanggal'] as String),
        kata: m['kata'] as String,
        takDikenal: m['tak_dikenal'] as bool? ?? false,
        diasumsikan: m['diasumsikan'] as bool? ?? false,
        dariKamusPribadi: m['dari_kamus_pribadi'] as bool? ?? false,
        dompetAsing: m['dompet_asing'] as String?,
        tebakanAi: m['tebakan_ai'] as bool? ?? false,
        status: m['status'] as String? ?? 'draf',
        transaksiId: m['transaksi_id'] as String?,
      );
}

/// Jawaban bot untuk satu pesan.
sealed class Jawaban {
  const Jawaban(this.intent);

  /// Sesuai enum intent_chat di database: catat, laporan, nabung, tanya, transfer, lainnya.
  final String intent;
}

class JawabanDraf extends Jawaban {
  const JawabanDraf(this.draf) : super('catat');
  final List<DrafChat> draf;
}

class JawabanTransfer extends Jawaban {
  const JawabanTransfer({required this.dariId, required this.keId, required this.nominal, required this.tanggal})
      : super('transfer');

  /// `null` = isi saldo dari luar DuitChat ("tambah 100k ke gopay"), bukan pemasukan.
  final String? dariId;
  final String keId;
  final int nominal;
  final DateTime tanggal;
}

class JawabanLaporan extends Jawaban {
  const JawabanLaporan(this.periode) : super('laporan');
  final Periode periode;
}

/// "nabung 10k", "nabung 20rb hp baru pakai gopay". Target celengannya dipilih oleh pengendali chat.
class JawabanNabung extends Jawaban {
  const JawabanNabung({required this.nominal, required this.tanggal, required this.dompetId}) : super('nabung');
  final int nominal;
  final DateTime tanggal;

  /// Dompet yang disebut di kalimat, atau `null` (pakai dompet bawaan).
  final String? dompetId;
}

class JawabanTeks extends Jawaban {
  const JawabanTeks(this.teks, {String intent = 'lainnya', this.saran = const [], this.bingung = false})
      : super(intent);
  final String teks;

  /// Parser tidak menangkap maksud kalimatnya. Kalau AI aktif, kalimatnya dikirim ke AI.
  final bool bingung;

  /// Contoh kalimat yang bisa diketuk.
  final List<String> saran;
}

const contohKalimat = [
  'hari ini keluar 25k buat beras, bensin 50k',
  'kopi 18k pakai gopay',
  'gajian 4,5jt',
  'kemarin makan siang 32rb',
  'transfer 100k dari bca ke gopay',
  'laporan bulan ini',
  'nabung 10k',
];

const contohPertanyaan = [
  'saldo semua dompet berapa?',
  'kategori apa paling boros bulan ini?',
  'berapa habis buat makan minggu ini?',
  'rata-rata pengeluaran per hari?',
  'berapa kekayaan bersihku?',
];

/// Membaca kalimat chat dan mengubahnya jadi draf transaksi, transfer, atau balasan teks.
class ParserChat {
  ParserChat({
    required this.kategori,
    required this.kataKunci,
    required this.dompet,
    required this.dompetDefaultId,
    required this.acuan,
    String Function()? buatId,
  }) : _buatId = buatId ?? _idAcak;

  final List<Kategori> kategori;
  final List<KataKunci> kataKunci;
  final List<Dompet> dompet;
  final String dompetDefaultId;

  /// "Hari ini" menurut parser. Dibuat parameter supaya test bisa memakai tanggal tetap.
  final DateTime acuan;
  final String Function() _buatId;

  static int _urut = 0;
  static String _idAcak() => '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${(_urut++).toRadixString(36)}';

  DateTime get _hariIni => tanggalSaja(acuan);

  Kategori? _kategori(String id) {
    for (final k in kategori) {
      if (k.id == id) return k;
    }
    return null;
  }

  Kategori? _lainnya(Jenis j) {
    final list = kategori.where((k) => k.jenis == j).toList();
    for (final k in list) {
      if (k.ikon == 'lain') return k;
    }
    return list.isEmpty ? null : list.last;
  }

  // ---------------- Tanggal ----------------

  ({DateTime tanggal, String mentah})? bacaTanggal(String t) {
    final h = _hariIni;
    DateTime geser(int hari) => DateTime(h.year, h.month, h.day - hari);
    RegExpMatch? m;
    if ((m = RegExp(r'(\d{1,2})\s*hari\s*(yang\s*|yg\s*)?lalu').firstMatch(t)) != null) {
      return (tanggal: geser(int.parse(m!.group(1)!)), mentah: m.group(0)!);
    }
    if ((m = RegExp(r'\b(kemarin|kemaren|kmrn)\s*lusa\b').firstMatch(t)) != null) {
      return (tanggal: geser(2), mentah: m!.group(0)!);
    }
    if ((m = RegExp(r'\b(kemarin|kemaren|kmrn)\b').firstMatch(t)) != null) {
      return (tanggal: geser(1), mentah: m!.group(0)!);
    }
    if ((m = RegExp(r'\b(?:tanggal|tgl)\.?\s*(\d{1,2})(?:\s*[/\-]\s*(\d{1,2}))?').firstMatch(t)) != null) {
      final d = _buatTanggal(int.parse(m!.group(1)!), m.group(2) == null ? null : int.parse(m.group(2)!));
      if (d != null) return (tanggal: d, mentah: m.group(0)!);
    }
    if ((m = RegExp(r'\b(\d{1,2})\s*/\s*(\d{1,2})\b').firstMatch(t)) != null) {
      final d = _buatTanggal(int.parse(m!.group(1)!), int.parse(m.group(2)!));
      if (d != null) return (tanggal: d, mentah: m.group(0)!);
    }
    if ((m = RegExp(r'\b(hari ini|tadi|barusan)\b').firstMatch(t)) != null) {
      return (tanggal: h, mentah: m!.group(0)!);
    }
    return null;
  }

  /// Tanggal [hari] (dan [bulan] kalau ada). Kalau jatuh di masa depan, dianggap bulan/tahun lalu.
  DateTime? _buatTanggal(int hari, int? bulan) {
    final h = _hariIni;
    DateTime? valid(int y, int mo) {
      if (mo < 1 || mo > 12) return null;
      final d = DateTime(y, mo, hari);
      return d.day == hari && d.month == mo ? d : null;
    }

    final mo = bulan ?? h.month;
    var d = valid(h.year, mo);
    if (d == null) return null;
    if (d.isAfter(h)) {
      d = bulan != null ? valid(h.year - 1, mo) : valid(mo == 1 ? h.year - 1 : h.year, mo == 1 ? 12 : mo - 1);
    }
    return d;
  }

  // ---------------- Nominal ----------------

  ({int nilai, String mentah, bool diasumsikan})? bacaNominal(String t) {
    for (final (kata, nilai) in _slang) {
      if (adaKata(t, kata)) return (nilai: nilai, mentah: kata, diasumsikan: false);
    }
    final re = RegExp(r'(\d+(?:[.,]\d+)*)\s*(k|rb|ribu|jt|juta)?(?![a-z0-9])', caseSensitive: false);
    ({String angka, String satuan, String mentah, int skor})? terbaik;
    for (final m in re.allMatches(t)) {
      final satuan = (m.group(2) ?? '').toLowerCase();
      final angka = m.group(1)!;
      final skor = satuan.isNotEmpty ? 3 : RegExp(r'[.,]\d{3}$').hasMatch(angka) ? 2 : 1;
      if (terbaik == null || skor >= terbaik.skor) {
        terbaik = (angka: angka, satuan: satuan, mentah: m.group(0)!, skor: skor);
      }
    }
    if (terbaik == null) return null;
    final kali = const {'k': 1e3, 'rb': 1e3, 'ribu': 1e3, 'jt': 1e6, 'juta': 1e6}[terbaik.satuan] ?? 1;
    double v;
    var diasumsikan = false;
    if (terbaik.satuan.isNotEmpty) {
      // "4,5jt" -> 4.5 juta; "1.500k" -> 1500 ribu
      final s = terbaik.angka.replaceAll(RegExp(r'\.(?=\d{3}(\D|$))'), '').replaceFirst(',', '.');
      v = _awalanDesimal(s) * kali;
    } else if (RegExp(r'^\d{1,3}([.,]\d{3})+$').hasMatch(terbaik.angka)) {
      v = double.parse(terbaik.angka.replaceAll(RegExp(r'[.,]'), '')); // "15.000"
    } else {
      v = _awalanDesimal(terbaik.angka.replaceFirst(',', '.'));
      if (v < 1000) {
        v *= 1000; // "bakso 15" -> Rp15.000
        diasumsikan = true;
      }
    }
    final bulat = v.round();
    return bulat > 0 ? (nilai: bulat, mentah: terbaik.mentah, diasumsikan: diasumsikan) : null;
  }

  static double _awalanDesimal(String s) {
    final m = RegExp(r'^\d+(\.\d+)?').firstMatch(s);
    return m == null ? 0 : double.parse(m.group(0)!);
  }

  // ---------------- Jenis, kategori, dompet ----------------

  Jenis? bacaJenis(String t) {
    if (RegExp(r'(^|[^a-z])(keluar|pengeluaran|beli|bayar|bayarin)([^a-z]|$)').hasMatch(t)) return Jenis.keluar;
    if (_kataMasuk.any((w) => adaKata(t, w))) return Jenis.masuk;
    return null;
  }

  /// Kata kunci terpanjang yang cocok. Kamus pribadi dicek lebih dulu.
  KataKunci? cariKataKunci(String t, Jenis? jenis) {
    KataKunci? pilih(Iterable<KataKunci> kandidat) {
      KataKunci? terbaik;
      for (final k in kandidat) {
        if (!adaKata(t, k.kata)) continue;
        if (jenis != null && _kategori(k.kategoriId)?.jenis != jenis) continue;
        if (terbaik == null || k.kata.length > terbaik.kata.length) terbaik = k;
      }
      return terbaik;
    }

    return pilih(kataKunci.where((k) => k.pribadi)) ?? pilih(kataKunci.where((k) => !k.pribadi));
  }

  /// Cara orang menyebut dompet: namanya, "cash"/"tunai" untuk dompet tunai, "bca" untuk "Bank BCA".
  static Set<String> _sebutan(Dompet d) {
    final nama = d.nama.toLowerCase();
    return {nama, if (d.tipe == 'tunai') ...['cash', 'tunai'], nama.replaceFirst(RegExp(r'^bank\s+'), '')}
      ..remove('');
  }

  ({Dompet dompet, String mentah})? cariDompet(String t) {
    ({Dompet dompet, String mentah})? terbaik;
    for (final d in dompet) {
      for (final s in _sebutan(d)) {
        if (s.isNotEmpty && adaKata(t, s) && (terbaik == null || s.length > terbaik.mentah.length)) {
          terbaik = (dompet: d, mentah: s);
        }
      }
    }
    return terbaik;
  }

  String _bersihkanCatatan(String t, List<String?> buang) {
    var s = ' $t ';
    for (final b in buang) {
      if (b != null && b.isNotEmpty) s = s.replaceFirst(b, ' ');
    }
    final pengisi = [..._kataPengisi]..sort((a, b) => b.length - a.length);
    for (final w in pengisi) {
      s = s.replaceAllMapped(RegExp('(^|[^a-z0-9])${_escRe(w)}(?=[^a-z0-9]|\$)'), (m) => '${m[1]} ');
    }
    return s.replaceAll(RegExp(r'[^a-z0-9&\-\s]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  // ---------------- Transaksi ----------------

  /// Satu kalimat bisa berisi beberapa transaksi: "beras 25k, bensin 50k".
  List<DrafChat> bacaTransaksi(String teks) {
    final potongan = teks.toLowerCase().split(RegExp(r',(?!\d)|[;\n]+|\s+(?:dan|terus|trus|lalu|sama|plus)\s+'));
    final hasil = <DrafChat>[];
    var sisa = '';
    DateTime? tanggalSebelumnya;
    for (var seg in potongan) {
      seg = seg.trim();
      if (seg.isEmpty) continue;
      final t0 = bacaTanggal(seg);
      final n0 = bacaNominal(t0 != null ? seg.replaceFirst(t0.mentah, ' ') : seg);
      if (n0 == null) {
        // Belum ada nominal: gabungkan dengan potongan berikutnya ("kopi sama roti 20k").
        sisa += ' $seg';
        continue;
      }
      seg = '$sisa $seg'.trim();
      sisa = '';
      final tgl = bacaTanggal(seg);
      final nominal = bacaNominal(tgl != null ? seg.replaceFirst(tgl.mentah, ' ') : seg)!;
      final tanggal = tgl?.tanggal ?? tanggalSebelumnya ?? _hariIni;
      tanggalSebelumnya = tanggal;

      final dp = cariDompet(seg);
      String? dompetAsing;
      if (dp == null) {
        for (final k in dompetPopuler) {
          if (adaKata(seg, k)) {
            dompetAsing = k;
            break;
          }
        }
      }
      final jenisTegas = bacaJenis(seg);
      var kk = cariKataKunci(seg, jenisTegas);
      final jenis = jenisTegas ?? (kk != null ? _kategori(kk.kategoriId)?.jenis ?? Jenis.keluar : Jenis.keluar);
      if (kk != null && _kategori(kk.kategoriId)?.jenis != jenis) kk = null;
      final kategoriId = kk?.kategoriId ?? _lainnya(jenis)?.id ?? '';

      var catatan = _bersihkanCatatan(seg, [nominal.mentah, tgl?.mentah, dp?.mentah, dompetAsing]);
      if (catatan.isEmpty) catatan = kk?.kata ?? (jenis == Jenis.masuk ? 'pemasukan' : 'pengeluaran');
      if (catatan.length > 60) catatan = catatan.substring(0, 60).trim();

      hasil.add(DrafChat(
        id: _buatId(),
        jenis: jenis,
        nominal: nominal.nilai,
        kategoriId: kategoriId,
        kategoriOtomatisId: kategoriId,
        dompetId: dp?.dompet.id ?? dompetDefaultId,
        deskripsi: _kapital(catatan),
        tanggal: tanggal,
        kata: kk?.kata ?? catatan,
        takDikenal: kk == null,
        diasumsikan: nominal.diasumsikan,
        dariKamusPribadi: kk?.pribadi ?? false,
        dompetAsing: dompetAsing,
      ));
    }
    return hasil;
  }

  // ---------------- Pintu masuk ----------------

  Jawaban jawab(String teks) {
    final t = teks.toLowerCase().trim();
    if (RegExp(r'\b(laporan|lapor|rekap|report)\b').hasMatch(t)) {
      final periode = RegExp(r'\bbulan\s+(lalu|kemarin|kemaren|kmrn)\b').hasMatch(t)
          ? Periode.bulanLalu
          : RegExp(r'\b(minggu|pekan|mingguan)\b').hasMatch(t)
              ? Periode.mingguIni
              : Periode.bulanIni;
      return JawabanLaporan(periode);
    }
    final tgl = bacaTanggal(t);
    final nominal = bacaNominal(tgl != null ? t.replaceFirst(tgl.mentah, ' ') : t);
    // Pertanyaan atau minta saran yang kebetulan menyebut angka ("kalau gaji 5jt idealnya nabung berapa?")
    // jangan sampai dicatat sebagai transaksi. Dijawab lokal kalau bisa, selain itu oleh AI.
    if (_pertanyaanBebas.hasMatch(t) || _mintaSaran.hasMatch(t)) {
      return const JawabanTeks(
        'Aku belum bisa menjawab pertanyaan itu. Coba pertanyaan seperti ini:',
        intent: 'tanya',
        saran: contohPertanyaan,
      );
    }
    // Dicek sebelum isi saldo, supaya "tambah 10k ke celengan" masuk celengan, bukan dompet.
    if (RegExp(r'\b(nabung|menabung|setor|celengan|tabung)\b').hasMatch(t) && !RegExp(r'\bsetor\s+tunai\b').hasMatch(t)) {
      if (nominal == null) {
        return const JawabanTeks('Mau nabung berapa? Contoh: "nabung 10k".', intent: 'nabung');
      }
      return JawabanNabung(nominal: nominal.nilai, tanggal: tgl?.tanggal ?? _hariIni, dompetId: cariDompet(t)?.dompet.id);
    }
    if (RegExp(r'\b(transfer|tf|pindah|pindahin|tarik tunai|tarik)\b').hasMatch(t) && nominal != null) {
      return _transfer(t, nominal.nilai, tgl?.tanggal ?? _hariIni);
    }
    if (nominal != null) {
      final isi = _isiSaldo(t, nominal.nilai, tgl?.tanggal ?? _hariIni);
      if (isi != null) return isi;
    }
    final tanya = RegExp(r'\?\s*$').hasMatch(t) ||
        RegExp(r'^(berapa|brp|apa|apakah|mana|kapan|gimana|bagaimana|kategori apa|saldo|sisa|total)\b').hasMatch(t) ||
        RegExp(r'(paling boros|rata-rata|rata2|habis berapa|kekayaan bersih)').hasMatch(t);
    if (tanya && (nominal == null || RegExp(r'^(berapa|brp|apa|kategori|saldo|total)').hasMatch(t))) {
      return const JawabanTeks(
        'Aku belum bisa menjawab pertanyaan itu. Coba pertanyaan seperti ini:',
        intent: 'tanya',
        saran: contohPertanyaan,
      );
    }
    final draf = bacaTransaksi(teks);
    if (draf.isNotEmpty) return JawabanDraf(draf);
    if (RegExp(r'\b(halo|hai|hi|hello|help|bantuan|bisa apa|cara)\b').hasMatch(t)) {
      return const JawabanTeks(
        'Halo! Tulis pengeluaran atau pemasukan seperti ngobrol biasa, nanti aku catat. Coba salah satu:',
        saran: contohKalimat,
      );
    }
    return const JawabanTeks(
      'Hmm, aku belum menangkap maksudnya. Pastikan ada nominal, misalnya "bakso 15rb" atau "gajian 3jt". Coba salah satu:',
      saran: contohKalimat,
      bingung: true,
    );
  }

  static final _pertanyaanBebas = RegExp(
      r'^(kalau|kalo|klo|gimana|bagaimana|apakah|kenapa|mengapa|knp|sebaiknya|idealnya|menurutmu|menurut kamu|enaknya|mending)\b');
  static final _mintaSaran = RegExp(r'\b(saran|tips|masukan|rekomendasi|analisa|analisis|evaluasi)\b');

  static const _kataIsi = r'(?:top\s?up|isi\s+ulang|isi|tambah|tambahin|masukin|masukkan)';
  static final _polaNominal =
      '(?:[\\d.,]+\\s*(?:k|rb|ribu|jt|juta)?|${_slang.map((e) => _escRe(e.$1)).join('|')})';

  /// Apakah [t] berbentuk isi saldo ke dompet yang disebut [s]:
  /// "isi gopay 100k", "top up saldo ovo 50rb", "tambah 100k ke gopay".
  /// Kata dompet harus langsung mengikuti kata isi (atau "nominal + ke"), supaya
  /// "isi bensin 50k pakai gopay" tetap dianggap pengeluaran.
  static bool _polaIsiSaldo(String t, String s) {
    final e = _escRe(s);
    const awal = '(?:^|[^a-z0-9])$_kataIsi';
    const akhir = r'(?:[^a-z0-9]|$)';
    return RegExp('$awal\\s+(?:saldo\\s+)?(?:ke\\s+)?$e$akhir').hasMatch(t) ||
        RegExp('$awal(?:\\s+saldo)?\\s+$_polaNominal\\s+(?:ke|di)\\s+(?:dalam\\s+)?$e$akhir').hasMatch(t);
  }

  Jawaban? _isiSaldo(String t, int nominal, DateTime tanggal) {
    if (!RegExp('(?:^|[^a-z])$_kataIsi(?:[^a-z]|\$)').hasMatch(t)) return null;
    Dompet? ke;
    var panjang = 0;
    for (final d in dompet) {
      for (final s in _sebutan(d)) {
        if (s.length > panjang && _polaIsiSaldo(t, s)) {
          ke = d;
          panjang = s.length;
        }
      }
    }
    if (ke == null) {
      for (final k in dompetPopuler) {
        if (_polaIsiSaldo(t, k)) {
          return JawabanTeks(
            'Dompet "$k" belum ada. Tambahkan dulu di Beranda, bagian Dompet, lalu kirim lagi kalimatnya.',
            intent: 'transfer',
          );
        }
      }
      return null;
    }
    // "top up gopay 100k dari bca" = transfer dari dompet lain yang juga dicatat.
    final m = RegExp(r'\bdari\s+(.+)').firstMatch(t);
    final dari = m == null ? null : cariDompet(m.group(1)!)?.dompet;
    return JawabanTransfer(
      dariId: dari != null && dari.id != ke.id ? dari.id : null,
      keId: ke.id,
      nominal: nominal,
      tanggal: tanggal,
    );
  }

  Jawaban _transfer(String t, int nominal, DateTime tanggal) {
    Dompet? dari, ke;
    final m = RegExp(r'dari\s+(.+?)\s+ke\s+(.+)').firstMatch(t);
    if (m != null) {
      dari = cariDompet(m.group(1)!)?.dompet;
      ke = cariDompet(m.group(2)!)?.dompet;
    } else if (RegExp(r'tarik').hasMatch(t)) {
      dari = cariDompet(t.replaceAll(RegExp(r'\b(tarik tunai|tunai|cash)\b'), ' '))?.dompet;
      for (final d in dompet) {
        if (d.tipe == 'tunai') {
          ke = d;
          break;
        }
      }
    } else {
      final k = RegExp(r'ke\s+(.+)').firstMatch(t);
      if (k != null) ke = cariDompet(k.group(1)!)?.dompet;
    }
    if (dari == null || ke == null || dari.id == ke.id) {
      final nama = dompet.map((d) => d.nama).join(', ');
      final contoh = dompet.length >= 2
          ? '"transfer 100k dari ${dompet[0].nama.toLowerCase()} ke ${dompet[1].nama.toLowerCase()}"'
          : '"transfer 100k dari bca ke gopay"';
      return JawabanTeks(
        'Aku belum tahu dompet asal dan tujuannya. Dompetmu sekarang: $nama. Contoh: $contoh. '
        'Dompet baru bisa ditambah di Beranda, bagian Dompet.',
        intent: 'transfer',
      );
    }
    return JawabanTransfer(dariId: dari.id, keId: ke.id, nominal: nominal, tanggal: tanggal);
  }
}
