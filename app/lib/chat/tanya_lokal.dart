import '../data/model.dart';
import '../data/toko_keuangan.dart';
import '../laporan/laporan.dart';
import '../transaksi/periode.dart';
import '../util/format.dart';
import 'parser.dart';

/// Periode yang disebut di pertanyaan. Bawaan: bulan ini.
Periode periodeDari(String t) {
  if (RegExp(r'\bbulan\s+(lalu|kemarin|kemaren|kmrn)\b').hasMatch(t)) return Periode.bulanLalu;
  if (RegExp(r'\b(minggu|pekan)\b').hasMatch(t)) return Periode.mingguIni;
  return Periode.bulanIni;
}

/// Menjawab pertanyaan umum langsung dari catatan, tanpa AI.
/// Mengembalikan `null` kalau pertanyaannya tidak dikenali (lalu diteruskan ke AI).
String? jawabLokal(String teks, TokoKeuangan toko, ParserChat parser, DateTime acuan) {
  final t = teks.toLowerCase().trim();
  final periode = periodeDari(t);
  final namaPeriode = periode.label.toLowerCase();
  final hariIniDisebut = RegExp(r'\bhari\s+ini\b').hasMatch(t);

  // Kekayaan bersih / aset
  if (RegExp(r'\b(kekayaan|harta|aset|asset)\b').hasMatch(t)) {
    final bagian = [
      'dompet ${rupiah(toko.totalSaldo)}',
      if (toko.totalDiCelengan > 0) 'celengan ${rupiah(toko.totalDiCelengan)}',
      'aset ${rupiah(toko.totalAset)}',
    ].join(' + ');
    final saran = toko.aset.isEmpty ? ' Aset bisa ditambah di Beranda, bagian Aset.' : '';
    return 'Kekayaan bersihmu ${rupiah(toko.kekayaanBersih)}: $bagian.$saran';
  }

  // Saldo
  if (RegExp(r'\b(saldo|sisa uang|sisa duit|uangku|duitku)\b').hasMatch(t) &&
      !RegExp(r'\b(kenapa|mengapa|gimana|bagaimana|cara)\b').hasMatch(t)) {
    final d = parser.cariDompet(t)?.dompet;
    if (d != null) return 'Saldo ${d.nama} sekarang ${rupiah(toko.saldoDompet(d.id))}.';
    final rincian = toko.dompet.map((d) => '${d.nama} ${rupiah(toko.saldoDompet(d.id))}').join(', ');
    return 'Total saldo semua dompet ${rupiah(toko.totalSaldo)}${rincian.isEmpty ? '' : ': $rincian'}.';
  }

  // Kategori paling boros
  if (RegExp(r'(paling boros|paling banyak|terbesar|paling besar|terboros)').hasMatch(t)) {
    final l = Laporan.hitung(toko, periode, acuan);
    if (l.perKategoriKeluar.isEmpty) return 'Belum ada pengeluaran di $namaPeriode.';
    final b = l.perKategoriKeluar.first;
    return 'Pengeluaran terbesar $namaPeriode: ${b.kategori.nama} ${rupiah(b.total)} '
        '(${Laporan.persenTeks(b.persen)} dari total ${rupiah(l.keluar)}).';
  }

  // Rata-rata
  if (RegExp(r'(rata-rata|rata2|rerata)').hasMatch(t)) {
    final l = Laporan.hitung(toko, periode, acuan);
    return 'Rata-rata pengeluaran per hari $namaPeriode ${rupiah(l.rataKeluarPerHari)}, '
        'dari ${l.hariBerjalan} hari yang sudah lewat.';
  }

  final soalKeluar = RegExp(r'\b(pengeluaran|keluar|habis|abis|belanja|jajan|spend)\b').hasMatch(t);
  final soalMasuk = RegExp(r'\b(pemasukan|masuk|pendapatan|penghasilan)\b').hasMatch(t);
  if (!soalKeluar && !soalMasuk && !RegExp(r'^(berapa|brp)\b').hasMatch(t)) return null;

  // Satu kategori: "berapa habis buat jajan bulan ini?"
  Kategori? kategori;
  for (final k in toko.kategori) {
    if (adaKata(t, k.nama.toLowerCase())) {
      kategori = k;
      break;
    }
  }
  kategori ??= toko.kategoriById(parser.cariKataKunci(t, null)?.kategoriId ?? '');
  if (kategori != null && kategori.ikon != 'lain') {
    if (hariIniDisebut) {
      final h = tanggalSaja(acuan);
      final list = toko.transaksi.where((x) => x.kategoriId == kategori!.id && tanggalSaja(x.tanggal) == h);
      final total = list.fold(0, (a, x) => a + x.nominal);
      return '${kategori.jenis.label} ${kategori.nama} hari ini ${rupiah(total)} dari ${list.length} transaksi.';
    }
    final l = Laporan.hitung(toko, periode, acuan);
    final b = l.perKategori(kategori.jenis).where((x) => x.kategori.id == kategori!.id).firstOrNull;
    if (b == null) return 'Belum ada ${kategori.jenis.label.toLowerCase()} ${kategori.nama} di $namaPeriode.';
    return '${kategori.jenis.label} ${kategori.nama} $namaPeriode ${rupiah(b.total)} dari ${b.jumlah} transaksi '
        '(${Laporan.persenTeks(b.persen)} dari total ${kategori.jenis.label.toLowerCase()}).';
  }

  // Total pengeluaran / pemasukan
  if (hariIniDisebut && !soalMasuk) {
    final h = toko.keluarPadaTanggal(tanggalSaja(acuan));
    return 'Pengeluaran hari ini ${rupiah(h.total)} dari ${h.jumlah} transaksi.';
  }
  if (soalKeluar || soalMasuk) {
    final l = Laporan.hitung(toko, periode, acuan);
    return soalMasuk && !soalKeluar
        ? 'Pemasukan $namaPeriode ${rupiah(l.masuk)}.'
        : 'Pengeluaran $namaPeriode ${rupiah(l.keluar)}, pemasukan ${rupiah(l.masuk)}.';
  }
  return null;
}

/// Ringkasan angka yang dikirim ke AI untuk menjawab pertanyaan bebas.
/// Hanya total per kategori dan saldo, tanpa catatan/deskripsi transaksi.
Map<String, dynamic> ringkasanUntukAi(TokoKeuangan toko, DateTime acuan) {
  Map<String, dynamic> periode(Periode p) {
    final l = Laporan.hitung(toko, p, acuan);
    List<Map<String, dynamic>> baris(Jenis j) => [
          for (final b in l.perKategori(j)) {'kategori': b.kategori.nama, 'total': b.total, 'jumlah_transaksi': b.jumlah},
        ];
    return {
      'rentang': '${tanggalISO(l.mulai)} s.d. ${tanggalISO(l.akhir)}',
      'hari_berjalan': l.hariBerjalan,
      'pemasukan': l.masuk,
      'pengeluaran': l.keluar,
      'pengeluaran_per_kategori': baris(Jenis.keluar),
      'pemasukan_per_kategori': baris(Jenis.masuk),
    };
  }

  final hari = toko.keluarPadaTanggal(tanggalSaja(acuan));
  return {
    'hari_ini': tanggalISO(acuan),
    'pengeluaran_hari_ini': hari.total,
    'minggu_ini': periode(Periode.mingguIni),
    'bulan_ini': periode(Periode.bulanIni),
    'bulan_lalu': periode(Periode.bulanLalu),
    'dompet': [for (final d in toko.dompet) {'nama': d.nama, 'tipe': d.labelTipe, 'saldo': toko.saldoDompet(d.id)}],
    'total_saldo': toko.totalSaldo,
    'uang_di_celengan': toko.totalDiCelengan,
    // Hanya total per jenis, tanpa nama aset.
    'aset_per_jenis': {
      for (final j in Aset.jenisLabel.keys)
        if (toko.aset.any((a) => a.jenis == j))
          Aset.jenisLabel[j]: toko.aset.where((a) => a.jenis == j).fold<int>(0, (s, a) => s + a.nilai),
    },
    'total_aset': toko.totalAset,
    'kekayaan_bersih': toko.kekayaanBersih,
  };
}
