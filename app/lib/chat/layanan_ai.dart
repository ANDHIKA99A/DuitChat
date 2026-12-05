import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/model.dart';
import '../util/format.dart';

/// Satu transaksi hasil bacaan AI. Sudah dicek ulang oleh Edge Function, tapi tetap dicek lagi di aplikasi.
class TransaksiAi {
  const TransaksiAi({
    required this.jenis,
    required this.nominal,
    required this.kategoriId,
    required this.dompetId,
    required this.deskripsi,
    required this.tanggal,
    required this.kataKunci,
  });

  final Jenis jenis;
  final int nominal;
  final String kategoriId;
  final String? dompetId;
  final String deskripsi;
  final DateTime tanggal;
  final String kataKunci;

  static TransaksiAi? dariMap(Map<String, dynamic> m) {
    try {
      return TransaksiAi(
        jenis: Jenis.dari(m['jenis'] as String),
        nominal: (m['nominal'] as num).toInt(),
        kategoriId: m['kategori_id'] as String,
        dompetId: m['dompet_id'] as String?,
        deskripsi: (m['deskripsi'] as String?) ?? '',
        tanggal: bacaTanggalISO(m['tanggal'] as String),
        kataKunci: (m['kata_kunci'] as String?) ?? '',
      );
    } catch (_) {
      return null;
    }
  }
}

class HasilBacaAi {
  const HasilBacaAi({required this.transaksi, required this.balasan, this.jenis = 'bingung'});
  final List<TransaksiAi> transaksi;
  final String balasan;

  /// transaksi, jawaban (pertanyaan/saran/obrolan sudah dijawab di [balasan]), atau bingung (perlu contoh kalimat).
  final String jenis;
}

/// Hasil membaca foto struk: satu pengeluaran plus daftar barangnya (hanya untuk ditampilkan).
class HasilStruk {
  const HasilStruk({required this.struk, required this.balasan});

  /// null kalau foto bukan struk atau totalnya tidak terbaca.
  final StrukAi? struk;
  final String balasan;
}

class StrukAi {
  const StrukAi({
    required this.toko,
    required this.tanggal,
    required this.total,
    required this.kategoriId,
    required this.dompetId,
    required this.deskripsi,
    required this.item,
  });

  final String toko;
  final DateTime tanggal;
  final int total;
  final String kategoriId;
  final String? dompetId;
  final String deskripsi;
  /// [jumlah] = banyaknya barang di baris itu, [harga] = harga total baris itu.
  final List<({String nama, int jumlah, int harga})> item;

  /// Total barang yang dibeli (jumlah semua baris).
  int get totalBarang => item.fold(0, (n, i) => n + i.jumlah);

  static StrukAi? dariMap(Map<String, dynamic> m) {
    try {
      final item = m['item'] is List ? m['item'] as List : const [];
      return StrukAi(
        toko: (m['toko'] as String?) ?? '',
        tanggal: bacaTanggalISO(m['tanggal'] as String),
        total: (m['total'] as num).toInt(),
        kategoriId: m['kategori_id'] as String,
        dompetId: m['dompet_id'] as String?,
        deskripsi: (m['deskripsi'] as String?) ?? '',
        item: [
          for (final i in item)
            if (i is Map && i['nama'] is String && i['harga'] is num)
              (
                nama: i['nama'] as String,
                jumlah: i['jumlah'] is num ? (i['jumlah'] as num).toInt().clamp(1, 9999) : 1,
                harga: (i['harga'] as num).toInt(),
              ),
        ],
      );
    } catch (_) {
      return null;
    }
  }
}

/// Hasil cek server AI. [versi] null berarti kode jago-ai di Supabase masih versi lama.
class InfoServerAi {
  const InfoServerAi({required this.versi, required this.geminiSiap, required this.ms});
  final int? versi;
  final bool geminiSiap;

  /// Lama server menjawab, dalam milidetik.
  final int ms;

  /// Versi jago-ai yang dibutuhkan aplikasi ini.
  static const versiTerbaru = 5;
  bool get versiLama => versi == null || versi! < versiTerbaru;
}

/// Alasan AI tidak bisa dipakai. [pesan] siap ditampilkan ke pengguna.
class GagalAi implements Exception {
  const GagalAi(this.kode);

  /// kuota_habis, belum_diatur, belum_login, format, waktu_habis, tanpa_internet, `http_<status>`, atau ai_gagal.
  final String kode;

  String get pesan => switch (kode) {
        'kuota_habis' => 'Kuota AI hari ini sudah habis (30 kali sehari). Besok bisa dipakai lagi.',
        'belum_diatur' => 'AI belum diaktifkan di server.',
        'belum_login' => 'Sesi login berakhir. Coba keluar lalu masuk lagi.',
        'format' => 'Server AI menolak permintaan ini. Kemungkinan kode jago-ai di Supabase belum diperbarui.',
        'waktu_habis' => 'AI terlalu lama menjawab. Cek internet, lalu coba lagi.',
        'ai_lambat' => 'Server AI Google sedang lambat. Coba lagi sebentar lagi.',
        'tanpa_internet' => 'Tidak ada koneksi internet.',
        'http_404' => 'Fungsi jago-ai tidak ditemukan di Supabase.',
        _ => 'AI sedang tidak bisa dihubungi.',
      };

  @override
  String toString() => 'GagalAi($kode)';
}

/// Pemanggil AI. Dibuat abstrak supaya test bisa memakai versi palsu.
abstract class LayananAi {
  /// Membaca kalimat yang tidak dipahami kamus. Kalau berisi transaksi, jadi daftar transaksi.
  /// Kalau berupa pertanyaan, minta saran, atau obrolan soal uang, dijawab dari [ringkasan] di [HasilBacaAi.balasan].
  Future<HasilBacaAi> bacaKalimat(
    String teks, {
    required List<Kategori> kategori,
    required List<Dompet> dompet,
    required DateTime hariIni,
    Map<String, dynamic>? ringkasan,
  });

  /// Menjawab pertanyaan bebas dari [ringkasan] angka keuangan (bukan daftar transaksi lengkap).
  Future<String> tanya(String pertanyaan, Map<String, dynamic> ringkasan);

  /// Menyalakan server AI lebih awal dan mengecek versinya. Tidak memakai kuota AI.
  Future<InfoServerAi> cekServer();

  /// Membaca foto struk belanja ([gambar] JPEG yang sudah diperkecil) jadi satu pengeluaran.
  Future<HasilStruk> bacaStruk(
    Uint8List gambar, {
    required List<Kategori> kategori,
    required List<Dompet> dompet,
    required DateTime hariIni,
  });
}

/// Memanggil Edge Function `jago-ai` di Supabase. Kunci Gemini hanya ada di server.
class LayananAiSupabase implements LayananAi {
  LayananAiSupabase([SupabaseClient? klien]) : _klien = klien ?? Supabase.instance.client;

  final SupabaseClient _klien;

  /// Server menyerah di 14 detik (teks) atau 40 detik (foto); aplikasi menunggu sedikit lebih lama.
  Future<Map<String, dynamic>> _panggil(Map<String, dynamic> body, {Duration batasWaktu = const Duration(seconds: 18)}) async {
    try {
      final res = await _klien.functions.invoke('jago-ai', body: body).timeout(batasWaktu);
      final data = res.data;
      if (data is! Map) throw const GagalAi('ai_gagal');
      return data.cast<String, dynamic>();
    } on FunctionException catch (e) {
      final detail = e.details;
      final kode = detail is Map ? detail['error'] : null;
      throw GagalAi(kode is String ? kode : 'http_${e.status}');
    } on GagalAi {
      rethrow;
    } on TimeoutException {
      throw const GagalAi('waktu_habis');
    } on SocketException {
      throw const GagalAi('tanpa_internet');
    } catch (e) {
      throw GagalAi('ai_gagal_${e.runtimeType}');
    }
  }

  @override
  Future<HasilBacaAi> bacaKalimat(
    String teks, {
    required List<Kategori> kategori,
    required List<Dompet> dompet,
    required DateTime hariIni,
    Map<String, dynamic>? ringkasan,
  }) async {
    final data = await _panggil({
      'mode': 'catat',
      'teks': teks,
      'konteks': {
        'hari_ini': tanggalISO(hariIni),
        'kategori': [for (final k in kategori) {'id': k.id, 'nama': k.nama, 'jenis': k.jenis.name}],
        'dompet': [for (final d in dompet) {'id': d.id, 'nama': d.nama}],
        'ringkasan': ?ringkasan,
      },
    });
    final list = data['transaksi'] is List ? data['transaksi'] as List : const [];
    return HasilBacaAi(
      transaksi: [
        for (final m in list)
          if (m is Map) ?TransaksiAi.dariMap(m.cast<String, dynamic>()),
      ],
      balasan: (data['balasan'] as String?)?.trim() ?? '',
      jenis: (data['jenis_balasan'] as String?) ?? 'bingung',
    );
  }

  @override
  Future<HasilStruk> bacaStruk(
    Uint8List gambar, {
    required List<Kategori> kategori,
    required List<Dompet> dompet,
    required DateTime hariIni,
  }) async {
    final data = await _panggil({
      'mode': 'struk',
      'gambar': base64Encode(gambar),
      'konteks': {
        'hari_ini': tanggalISO(hariIni),
        'kategori': [
          for (final k in kategori)
            if (k.jenis == Jenis.keluar) {'id': k.id, 'nama': k.nama, 'jenis': k.jenis.name},
        ],
        'dompet': [for (final d in dompet) {'id': d.id, 'nama': d.nama}],
      },
    }, batasWaktu: const Duration(seconds: 48));
    final s = data['struk'];
    return HasilStruk(
      struk: s is Map ? StrukAi.dariMap(s.cast<String, dynamic>()) : null,
      balasan: (data['balasan'] as String?)?.trim() ?? '',
    );
  }

  @override
  Future<InfoServerAi> cekServer() async {
    final jam = Stopwatch()..start();
    try {
      final data = await _panggil({'mode': 'ping'}, batasWaktu: const Duration(seconds: 15));
      final v = data['versi'];
      return InfoServerAi(versi: v is int ? v : null, geminiSiap: data['gemini_siap'] == true, ms: jam.elapsedMilliseconds);
    } on GagalAi catch (e) {
      // Kode lama belum kenal mode "ping" dan menolaknya dengan "format".
      if (e.kode == 'format' || e.kode == 'belum_login') {
        return InfoServerAi(versi: null, geminiSiap: false, ms: jam.elapsedMilliseconds);
      }
      rethrow;
    }
  }

  @override
  Future<String> tanya(String pertanyaan, Map<String, dynamic> ringkasan) async {
    final data = await _panggil({'mode': 'tanya', 'teks': pertanyaan, 'konteks': ringkasan});
    final j = (data['jawaban'] as String?)?.trim() ?? '';
    if (j.isEmpty) throw const GagalAi('ai_gagal');
    return j;
  }
}
