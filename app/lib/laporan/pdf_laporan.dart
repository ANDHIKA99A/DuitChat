import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../data/model.dart';
import '../util/format.dart';
import 'laporan.dart';

const _hijau = PdfColor.fromInt(0xFF4A7642);
const _tinta = PdfColor.fromInt(0xFF1F2A1E);
const _tinta2 = PdfColor.fromInt(0xFF4F5A52);
const _garis = PdfColor.fromInt(0xFFE3E8DE);

/// Font bawaan PDF (Helvetica) hanya punya huruf Latin. Karakter lain (emoji, dll.) dibuang
/// supaya PDF tetap jadi.
String _aman(String s) => s.replaceAll(RegExp(r'[^\x20-\x7E\xA0-\xFF\n]'), '').trim();

/// Nama file: "DuitChat-Laporan-2026-12-01_2026-12-31.pdf"
String namaFilePdf(Laporan l) => 'DuitChat-Laporan-${tanggalISO(l.mulai)}_${tanggalISO(l.akhir)}.pdf';

/// Membuat file PDF laporan: ringkasan, diagram lingkaran, dan tabel per kategori.
Future<Uint8List> buatPdfLaporan(Laporan l, {String nama = '', DateTime? dibuat}) {
  // PDF 1.4 (tabel xref biasa), bukan 1.5: pratinjau WhatsApp dan WPS Office di Android
  // gagal membuka xref terkompresi bawaan paket pdf.
  final doc = pw.Document(title: 'Laporan DuitChat', author: 'DuitChat', version: PdfVersion.pdf_1_4);
  final waktu = dibuat ?? DateTime.now();

  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(40),
    footer: (c) => pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text('Dibuat dengan DuitChat, ${_aman(tanggalPanjang(waktu))}',
            style: const pw.TextStyle(fontSize: 9, color: _tinta2)),
        pw.Text('Halaman ${c.pageNumber} dari ${c.pagesCount}', style: const pw.TextStyle(fontSize: 9, color: _tinta2)),
      ],
    ),
    build: (c) => [
      pw.Text('Laporan Keuangan', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: _tinta)),
      pw.SizedBox(height: 4),
      pw.Text(_aman('${l.periode.label}: ${rentangTanggal(l.mulai, l.akhir)}${nama.isEmpty ? '' : '  |  $nama'}'),
          style: const pw.TextStyle(fontSize: 12, color: _tinta2)),
      pw.SizedBox(height: 18),
      _ringkasan(l),
      if (l.kosong)
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 24),
          child: pw.Text('Belum ada transaksi di periode ini.', style: const pw.TextStyle(color: _tinta2)),
        ),
      for (final j in Jenis.values)
        if (l.perKategori(j).isNotEmpty) ..._bagian(j, l.perKategori(j), j == Jenis.keluar ? l.keluar : l.masuk),
      if (l.keluar > 0)
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 18),
          child: pw.Text(
            'Rata-rata pengeluaran per hari: ${rupiah(l.rataKeluarPerHari)} (${l.hariBerjalan} hari).',
            style: const pw.TextStyle(color: _tinta),
          ),
        ),
    ],
  ));
  return doc.save();
}

pw.Widget _ringkasan(Laporan l) {
  pw.Widget kotak(String label, String nilai, {bool utama = false}) => pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: utama ? _hijau : PdfColors.white,
            border: pw.Border.all(color: utama ? _hijau : _garis),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(label, style: pw.TextStyle(fontSize: 10, color: utama ? PdfColors.white : _tinta2)),
              pw.SizedBox(height: 4),
              pw.Text(nilai,
                  style: pw.TextStyle(
                      fontSize: 15, fontWeight: pw.FontWeight.bold, color: utama ? PdfColors.white : _tinta)),
            ],
          ),
        ),
      );
  return pw.Row(children: [
    kotak('Pemasukan', rupiah(l.masuk)),
    pw.SizedBox(width: 10),
    kotak('Pengeluaran', rupiah(l.keluar)),
    pw.SizedBox(width: 10),
    kotak('Selisih', '${l.selisih > 0 ? '+' : ''}${rupiah(l.selisih)}', utama: true),
  ]);
}

List<pw.Widget> _bagian(Jenis j, List<BarisKategori> baris, int total) {
  PdfColor warna(BarisKategori b) => PdfColor.fromInt(b.kategori.warna.toARGB32());
  return [
    pw.SizedBox(height: 26),
    pw.Text('${j.label} per kategori', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: _tinta)),
    pw.SizedBox(height: 12),
    pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.SizedBox(
          width: 150,
          height: 150,
          child: pw.Chart(
            grid: pw.PieGrid(),
            datasets: [
              for (final b in baris)
                pw.PieDataSet(value: b.total, color: warna(b), legendPosition: pw.PieLegendPosition.none),
            ],
          ),
        ),
        pw.SizedBox(width: 24),
        pw.Expanded(
          child: pw.Table(
            columnWidths: const {
              0: pw.FixedColumnWidth(16),
              1: pw.FlexColumnWidth(),
              2: pw.IntrinsicColumnWidth(),
              3: pw.FixedColumnWidth(40),
            },
            children: [
              for (final b in baris)
                pw.TableRow(
                  verticalAlignment: pw.TableCellVerticalAlignment.middle,
                  decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: _garis))),
                  children: [
                    pw.Align(
                      alignment: pw.Alignment.centerLeft,
                      child: pw.Container(width: 8, height: 8, color: warna(b)),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 5),
                      child: pw.Text(_aman('${b.kategori.nama} (${b.jumlah}x)'), style: const pw.TextStyle(fontSize: 10)),
                    ),
                    pw.Text(rupiah(b.total), style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                    pw.Text(Laporan.persenTeks(b.persen),
                        textAlign: pw.TextAlign.right, style: const pw.TextStyle(fontSize: 10, color: _tinta2)),
                  ],
                ),
              pw.TableRow(verticalAlignment: pw.TableCellVerticalAlignment.middle, children: [
                pw.SizedBox(),
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 5),
                  child: pw.Text('Total', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                ),
                pw.Text(rupiah(total), style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                pw.Text('100%', textAlign: pw.TextAlign.right, style: const pw.TextStyle(fontSize: 10)),
              ]),
            ],
          ),
        ),
      ],
    ),
  ];
}
