import 'package:flutter/services.dart';

/// Angka dengan titik ribuan: 1500000 -> 1.500.000
String angkaRibuan(int n) {
  final s = n.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return '${n < 0 ? '-' : ''}$buf';
}

/// Format rupiah: 1500000 -> Rp1.500.000, -47000 -> -Rp47.000
String rupiah(num n) {
  final v = n.round();
  return '${v < 0 ? '-' : ''}Rp${angkaRibuan(v.abs())}';
}

/// Ambil angka dari teks bertitik ribuan: "25.000" -> 25000. Kosong -> null.
int? bacaNominal(String teks) {
  final d = teks.replaceAll(RegExp(r'\D'), '');
  if (d.isEmpty) return null;
  return int.tryParse(d);
}

/// Saat mengetik nominal, titik ribuan muncul otomatis (25000 -> 25.000).
class FormatRibuan extends TextInputFormatter {
  const FormatRibuan({this.maksDigit = 12});

  final int maksDigit;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue lama, TextEditingValue baru) {
    var d = baru.text.replaceAll(RegExp(r'\D'), '');
    if (d.length > maksDigit) return lama;
    d = d.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (d.isEmpty) return const TextEditingValue();
    final teks = angkaRibuan(int.parse(d));
    // Kursor dijaga di posisi yang sama dihitung dari kanan.
    final dariKanan = baru.text.length - baru.selection.end.clamp(0, baru.text.length);
    final posisi = (teks.length - dariKanan).clamp(0, teks.length);
    return TextEditingValue(text: teks, selection: TextSelection.collapsed(offset: posisi));
  }
}

// ---------------- Tanggal ----------------

const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _hariPendek = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const _bulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];
const _bulanPendek = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

/// Tanggal tanpa jam.
DateTime tanggalSaja(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime hariIni() => tanggalSaja(DateTime.now());

/// Format untuk kolom `date` di database: 2026-12-05
String tanggalISO(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime bacaTanggalISO(String s) {
  final p = s.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

/// "Hari ini", "Kemarin", atau "Sen, 1 Des" (tahun ditambahkan kalau bukan tahun ini).
String tanggalRelatif(DateTime d, {DateTime? acuan}) {
  final a = tanggalSaja(acuan ?? DateTime.now());
  final t = tanggalSaja(d);
  final selisih = a.difference(t).inDays;
  if (selisih == 0) return 'Hari ini';
  if (selisih == 1) return 'Kemarin';
  final dasar = '${_hariPendek[t.weekday - 1]}, ${t.day} ${_bulanPendek[t.month - 1]}';
  return t.year == a.year ? dasar : '$dasar ${t.year}';
}

/// "Sabtu, 5 Desember 2026"
String tanggalPanjang(DateTime d) => '${_hari[d.weekday - 1]}, ${d.day} ${_bulan[d.month - 1]} ${d.year}';

/// "Desember 2026"
String namaBulan(DateTime d) => '${_bulan[d.month - 1]} ${d.year}';

/// "1 - 31 Des 2026", "30 Nov - 6 Des 2026", atau "29 Des 2025 - 4 Jan 2026".
String rentangTanggal(DateTime a, DateTime b) {
  final kanan = '${b.day} ${_bulanPendek[b.month - 1]} ${b.year}';
  if (a.year == b.year && a.month == b.month) return '${a.day} - $kanan';
  if (a.year == b.year) return '${a.day} ${_bulanPendek[a.month - 1]} - $kanan';
  return '${a.day} ${_bulanPendek[a.month - 1]} ${a.year} - $kanan';
}
