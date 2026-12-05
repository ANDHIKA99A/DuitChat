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
  const HasilBacaAi({required this.transaksi, required this.balasan});
  final List<TransaksiAi> transaksi;
  final String balasan;
}

/// Alasan AI tidak bisa dipakai. [pesan] siap ditampilkan ke pengguna.
class GagalAi implements Exception {
  const GagalAi(this.kode);

  /// kuota_habis, belum_diatur, belum_login, atau ai_gagal.
  final String kode;

  String get pesan => switch (kode) {
        'kuota_habis' => 'Kuota AI hari ini sudah habis (30 kali sehari). Besok bisa dipakai lagi.',
        'belum_diatur' => 'AI belum diaktifkan di server.',
        'belum_login' => 'Sesi login berakhir. Coba keluar lalu masuk lagi.',
        _ => 'AI sedang tidak bisa dihubungi.',
      };

  @override
  String toString() => 'GagalAi($kode)';
}

/// Pemanggil AI. Dibuat abstrak supaya test bisa memakai versi palsu.
abstract class LayananAi {
  /// Membaca kalimat yang tidak dipahami kamus jadi transaksi.
  Future<HasilBacaAi> bacaKalimat(
    String teks, {
    required List<Kategori> kategori,
    required List<Dompet> dompet,
    required DateTime hariIni,
  });

  /// Menjawab pertanyaan bebas dari [ringkasan] angka keuangan (bukan daftar transaksi lengkap).
  Future<String> tanya(String pertanyaan, Map<String, dynamic> ringkasan);
}

/// Memanggil Edge Function `jago-ai` di Supabase. Kunci Gemini hanya ada di server.
class LayananAiSupabase implements LayananAi {
  LayananAiSupabase([SupabaseClient? klien]) : _klien = klien ?? Supabase.instance.client;

  final SupabaseClient _klien;

  Future<Map<String, dynamic>> _panggil(Map<String, dynamic> body) async {
    try {
      final res = await _klien.functions.invoke('jago-ai', body: body).timeout(const Duration(seconds: 40));
      final data = res.data;
      if (data is! Map) throw const GagalAi('ai_gagal');
      return data.cast<String, dynamic>();
    } on FunctionException catch (e) {
      final detail = e.details;
      final kode = detail is Map ? detail['error'] : null;
      throw GagalAi(kode is String ? kode : 'ai_gagal');
    } on GagalAi {
      rethrow;
    } catch (_) {
      throw const GagalAi('ai_gagal');
    }
  }

  @override
  Future<HasilBacaAi> bacaKalimat(
    String teks, {
    required List<Kategori> kategori,
    required List<Dompet> dompet,
    required DateTime hariIni,
  }) async {
    final data = await _panggil({
      'mode': 'catat',
      'teks': teks,
      'konteks': {
        'hari_ini': tanggalISO(hariIni),
        'kategori': [for (final k in kategori) {'id': k.id, 'nama': k.nama, 'jenis': k.jenis.name}],
        'dompet': [for (final d in dompet) {'id': d.id, 'nama': d.nama}],
      },
    });
    final list = data['transaksi'] is List ? data['transaksi'] as List : const [];
    return HasilBacaAi(
      transaksi: [
        for (final m in list)
          if (m is Map) ?TransaksiAi.dariMap(m.cast<String, dynamic>()),
      ],
      balasan: (data['balasan'] as String?)?.trim() ?? '',
    );
  }

  @override
  Future<String> tanya(String pertanyaan, Map<String, dynamic> ringkasan) async {
    final data = await _panggil({'mode': 'tanya', 'teks': pertanyaan, 'konteks': ringkasan});
    final j = (data['jawaban'] as String?)?.trim() ?? '';
    if (j.isEmpty) throw const GagalAi('ai_gagal');
    return j;
  }
}
