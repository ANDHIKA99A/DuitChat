import 'package:duitchat/beranda/beranda_page.dart';
import 'package:duitchat/chat/pengendali_chat.dart';
import 'package:duitchat/data/model.dart';
import 'package:duitchat/data/pengaturan.dart';
import 'package:duitchat/data/toko_keuangan.dart';
import 'package:duitchat/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'repo_palsu.dart';

final hari = DateTime(2026, 12, 5);

void main() {
  test('kekayaan bersih = dompet + celengan + aset', () async {
    final r = RepoPalsu([])
      ..aset = [const Aset(id: 'a1', nama: 'Emas 2 gram', jenis: 'emas', nilai: 2600000)]
      ..celengan = [Celengan(id: 'c1', nama: 'HP', target: 100000, harian: 20000, mulai: hari, dibuat: hari)]
      ..setoran = [Setoran(id: 's1', celenganId: 'c1', dompetId: 'w-cash', tanggal: hari, nominal: 20000, dibuat: hari)];
    final toko = TokoKeuangan(r);
    await toko.muat();
    // Cash 100.000 − 20.000 disetor, BCA 0.
    expect(toko.totalSaldo, 80000);
    expect(toko.totalDiCelengan, 20000);
    expect(toko.totalAset, 2600000);
    expect(toko.kekayaanBersih, 2700000);

    await toko.ubahAset('a1', nama: 'Emas 2 gram', jenis: 'emas', nilai: 2800000);
    expect(toko.kekayaanBersih, 2900000);
    await toko.hapusAset('a1');
    expect(toko.kekayaanBersih, 100000);
  });

  test('chat menjawab kekayaan bersih tanpa AI', () async {
    final r = RepoPalsu([])..aset = [const Aset(id: 'a1', nama: 'Motor', jenis: 'kendaraan', nilai: 9000000)];
    final toko = TokoKeuangan(r);
    await toko.muat();
    final chat = PengendaliChat(toko, jam: () => DateTime(2026, 12, 5, 10));
    await chat.muat();
    await chat.kirim('berapa kekayaan bersihku?');
    expect(chat.pesan.last.isi, 'Kekayaan bersihmu Rp9.100.000: dompet Rp100.000 + aset Rp9.000.000.');
  });

  testWidgets('tambah aset dari Beranda, kekayaan bersih muncul', (t) async {
    final r = RepoPalsu([]);
    final toko = TokoKeuangan(r);
    await toko.muat();
    await t.pumpWidget(MaterialApp(
      theme: temaDuitChat(),
      home: Scaffold(body: BerandaPage(toko: toko, pengaturan: Pengaturan(), onLihatSemua: () {})),
    ));
    expect(find.text('Rp100.000'), findsWidgets);

    await t.scrollUntilVisible(find.text('Tambah aset'), 200, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(find.text('Tambah aset'));
    await t.pumpAndSettle();
    await t.tap(find.text('Tambah aset'));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextFormField, 'Nama aset'), 'Motor');
    await t.tap(find.text('Kendaraan'));
    final nilai = find.widgetWithText(TextFormField, 'Nilai perkiraan');
    await t.ensureVisible(nilai);
    await t.enterText(nilai, '9000000');
    await t.ensureVisible(find.text('Simpan aset'));
    await t.tap(find.text('Simpan aset'));
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();

    expect(r.aset.single.jenis, 'kendaraan');
    expect(find.text('Motor'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Total kekayaan bersih'), -200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Rp9.100.000'), findsOneWidget);
    expect(find.text('Dompet Rp100.000 + aset Rp9.000.000'), findsOneWidget);
  });
}
