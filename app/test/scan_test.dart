import 'dart:typed_data';

import 'package:duitchat/auth/layanan_auth.dart';
import 'package:duitchat/chat/layanan_ai.dart';
import 'package:duitchat/data/model.dart';
import 'package:duitchat/data/pengaturan.dart';
import 'package:duitchat/data/toko_keuangan.dart';
import 'package:duitchat/panduan/panduan.dart';
import 'package:duitchat/scan/scan_struk.dart';
import 'package:duitchat/shell/shell_page.dart';
import 'package:duitchat/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'repo_palsu.dart';

class _AuthDiam implements LayananAuth {
  @override
  Future<void> masuk({required String email, required String password}) async {}
  @override
  Future<HasilDaftar> daftar({required String nama, required String email, required String password}) async =>
      HasilDaftar.langsungMasuk;
  @override
  Future<void> keluar() async {}
}

class _AiStruk implements LayananAi {
  HasilStruk hasil = HasilStruk(
    struk: StrukAi(
      toko: 'Indomaret',
      tanggal: DateTime(2026, 12, 4),
      total: 87500,
      kategoriId: 'k-belanja',
      dompetId: 'w-bca',
      deskripsi: 'Indomaret: beras, sabun',
      item: const [(nama: 'Beras 5kg', jumlah: 1, harga: 75000), (nama: 'Sabun', jumlah: 2, harga: 12500)],
    ),
    balasan: 'Cek dulu ya.',
  );
  GagalAi? gagal;
  int dibaca = 0;

  @override
  Future<HasilStruk> bacaStruk(Uint8List gambar,
      {required List<Kategori> kategori, required List<Dompet> dompet, required DateTime hariIni}) async {
    dibaca++;
    if (gagal != null) throw gagal!;
    return hasil;
  }

  @override
  Future<HasilBacaAi> bacaKalimat(String teks,
          {required List<Kategori> kategori,
          required List<Dompet> dompet,
          required DateTime hariIni,
          Map<String, dynamic>? ringkasan}) async =>
      const HasilBacaAi(transaksi: [], balasan: '');

  @override
  Future<InfoServerAi> cekServer() async => const InfoServerAi(versi: InfoServerAi.versiTerbaru, geminiSiap: true, ms: 120);

  @override
  Future<String> tanya(String pertanyaan, Map<String, dynamic> ringkasan) async => '';
}

/// Halaman berisi satu tombol yang memulai alur scan dengan foto palsu.
Future<(TokoKeuangan, RepoPalsu)> pasangScan(WidgetTester t, LayananAi? ai) async {
  final repo = RepoPalsu([]);
  final toko = TokoKeuangan(repo);
  await toko.muat();
  await t.pumpWidget(MaterialApp(
    theme: temaDuitChat(),
    home: Scaffold(
      body: Builder(
        builder: (c) => Center(
          child: TextButton(
            onPressed: () => bukaScanStruk(c, toko, ai, ambil: (_) async => Uint8List.fromList(List.filled(64, 1))),
            child: const Text('mulai'),
          ),
        ),
      ),
    ),
  ));
  await t.tap(find.text('mulai'));
  await t.pumpAndSettle();
  return (toko, repo);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('scan struk: hasil dibaca, dicek, lalu disimpan sebagai pengeluaran dari struk', (t) async {
    final ai = _AiStruk();
    final (toko, repo) = await pasangScan(t, ai);
    expect(find.text('Scan struk belanja'), findsOneWidget);

    await t.tap(find.text('Foto pakai kamera'));
    await t.pumpAndSettle();
    expect(ai.dibaca, 1);
    expect(find.text('Indomaret'), findsOneWidget);
    expect(find.text('Beras 5kg'), findsOneWidget);
    expect(find.text('3 barang (2 jenis)'), findsOneWidget);
    expect(find.text('2×'), findsOneWidget);
    expect(find.text('Rp87.500'), findsOneWidget);
    expect(find.textContaining('dibayar pakai BCA'), findsOneWidget);

    await t.ensureVisible(find.text('Cek & simpan pengeluaran'));
    await t.pumpAndSettle();
    await t.tap(find.text('Cek & simpan pengeluaran'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Simpan transaksi'));
    await t.pumpAndSettle();
    await t.tap(find.text('Simpan transaksi'));
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();

    final baru = toko.transaksi.first;
    expect(baru.nominal, 87500);
    expect(baru.sumber, 'struk');
    expect(baru.dompetId, 'w-bca');
    expect(baru.kategoriId, 'k-belanja');
    expect(baru.tanggal, DateTime(2026, 12, 4));
    expect(repo.data.length, 1);
    // Halaman hasil scan tertutup setelah disimpan.
    expect(find.text('Scan struk'), findsNothing);
  });

  testWidgets('foto bukan struk: pesan Jago dan tombol foto ulang', (t) async {
    final ai = _AiStruk()..hasil = const HasilStruk(struk: null, balasan: 'Sepertinya ini bukan struk.');
    await pasangScan(t, ai);
    await t.tap(find.text('Pilih dari galeri'));
    await t.pumpAndSettle();
    expect(find.text('Sepertinya ini bukan struk.'), findsOneWidget);

    // Foto ulang kembali ke pilihan Kamera/Galeri.
    await t.tap(find.text('Foto ulang'));
    await t.pumpAndSettle();
    expect(find.text('Scan struk belanja'), findsOneWidget);
  });

  testWidgets('kuota AI habis: pesan jelas dan bisa coba lagi', (t) async {
    final ai = _AiStruk()..gagal = const GagalAi('kuota_habis');
    await pasangScan(t, ai);
    await t.tap(find.text('Foto pakai kamera'));
    await t.pumpAndSettle();
    expect(find.textContaining('Kuota AI hari ini sudah habis'), findsOneWidget);

    ai.gagal = null;
    await t.tap(find.text('Coba lagi'));
    await t.pumpAndSettle();
    expect(ai.dibaca, 2);
    expect(find.text('Indomaret'), findsOneWidget);
  });

  testWidgets('tanpa AI: scan memberi tahu, tidak membuka kamera', (t) async {
    await pasangScan(t, null);
    expect(find.text('Scan struk belanja'), findsNothing);
    expect(find.textContaining('Scan struk butuh AI'), findsOneWidget);
  });

  testWidgets('tombol Scan di tengah menu bawah membuka pilihan kamera/galeri', (t) async {
    await t.pumpWidget(MaterialApp(
      theme: temaDuitChat(),
      home: ShellPage(layanan: _AuthDiam(), repo: RepoPalsu([]), ai: _AiStruk()),
    ));
    await t.pumpAndSettle();
    // Slide perkenalan muncul sekali; lewati dulu.
    await t.tap(find.text('Lewati'));
    await t.pumpAndSettle();

    await t.tap(find.bySemanticsLabel('Scan struk'));
    await t.pumpAndSettle();
    expect(find.text('Scan struk belanja'), findsOneWidget);
    expect(find.byType(ImagePicker), findsNothing);
  });

  testWidgets('slide perkenalan hanya muncul sekali per HP', (t) async {
    await t.pumpWidget(MaterialApp(theme: temaDuitChat(), home: ShellPage(layanan: _AuthDiam(), repo: RepoPalsu([]))));
    await t.pumpAndSettle();
    expect(find.text('Catat cukup lewat chat'), findsOneWidget);

    await t.tap(find.text('Lanjut'));
    await t.pumpAndSettle();
    expect(find.text('Scan struk belanja'), findsOneWidget);
    await t.tap(find.text('Lewati'));
    await t.pumpAndSettle();
    expect(find.text('Catat cukup lewat chat'), findsNothing);

    final atur = Pengaturan();
    await atur.muat();
    expect(atur.panduanDilihat, isTrue);

    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(MaterialApp(theme: temaDuitChat(), home: ShellPage(layanan: _AuthDiam(), repo: RepoPalsu([]))));
    await t.pumpAndSettle();
    expect(find.text('Catat cukup lewat chat'), findsNothing);
  });

  testWidgets('halaman Panduan: topik dibuka jadi langkah bernomor', (t) async {
    await t.pumpWidget(MaterialApp(theme: temaDuitChat(), home: const PanduanPage()));
    await t.tap(find.text('Scan struk belanja'));
    await t.pumpAndSettle();
    expect(find.text('Tekan tombol Scan bulat di tengah menu bawah.'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.textContaining('tidak disimpan'), findsOneWidget);
  });
}
