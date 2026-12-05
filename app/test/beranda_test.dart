import 'package:duitchat/beranda/arus_uang.dart';
import 'package:duitchat/beranda/beranda_page.dart';
import 'package:duitchat/data/model.dart';
import 'package:duitchat/data/pengaturan.dart';
import 'package:duitchat/data/toko_keuangan.dart';
import 'package:duitchat/theme.dart';
import 'package:duitchat/util/ikon3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'repo_palsu.dart';

Future<(TokoKeuangan, Pengaturan, List<Jenis>)> pasang(WidgetTester t, RepoPalsu r) async {
  final toko = TokoKeuangan(r);
  await toko.muat();
  final atur = Pengaturan();
  final dibuka = <Jenis>[];
  await t.pumpWidget(MaterialApp(
    theme: temaDuitChat(),
    home: Scaffold(
      body: BerandaPage(toko: toko, pengaturan: atur, onLihatSemua: () {}, onBukaTransaksi: dibuka.add),
    ),
  ));
  return (toko, atur, dibuka);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('logo dompet ditebak dari nama, sisanya ikon 3D sesuai tipe', () {
    expect(ikon3dDompet('bank', 'BCA'), 'logo:bca');
    expect(ikon3dDompet('bank', 'Bank Mandiri'), 'logo:mandiri');
    expect(ikon3dDompet('bank', 'BRImo'), 'logo:bri');
    expect(ikon3dDompet('ewallet', 'GoPay'), 'logo:gopay');
    expect(ikon3dDompet('ewallet', 'DANA'), 'logo:dana');
    expect(ikon3dDompet('tunai', 'Dana darurat'), 'tunai');
    expect(ikon3dDompet('bank', 'Bank Lokal'), 'bank');
    expect(ikon3dDompet('ewallet', 'ShopeePay'), 'ewallet');
    expect(ikon3dDompet('tunai', 'Cash'), 'tunai');
  });

  test('pengeluaran dibanding bulan lalu sampai tanggal yang sama', () async {
    final r = RepoPalsu([
      tx('a', Jenis.keluar, 30000, 'k-makan', 'w-cash', DateTime(2026, 12, 3)),
      tx('b', Jenis.keluar, 20000, 'k-makan', 'w-cash', DateTime(2026, 11, 4)),
      // Sesudah tanggal 5 November: tidak ikut dibandingkan.
      tx('c', Jenis.keluar, 90000, 'k-makan', 'w-cash', DateTime(2026, 11, 20)),
      tx('d', Jenis.masuk, 500000, 'k-gaji', 'w-cash', DateTime(2026, 11, 2)),
    ]);
    final toko = TokoKeuangan(r);
    await toko.muat();
    expect(bandingPengeluaran(toko, DateTime(2026, 12, 5)), (ini: 30000, lalu: 20000));
  });

  test('pilihan sembunyikan nominal tersimpan di HP', () async {
    final a = Pengaturan();
    await a.muat();
    expect(a.sembunyikan, isFalse);
    await a.aturSembunyikan(true);
    expect(a.uang(25000), 'Rp••••');
    final b = Pengaturan();
    await b.muat();
    expect(b.sembunyikan, isTrue);
  });

  testWidgets('tombol mata menyembunyikan semua nominal', (t) async {
    await pasang(t, RepoPalsu([]));
    expect(find.text('Rp100.000'), findsWidgets);

    await t.tap(find.byTooltip('Sembunyikan nominal'));
    await t.pump();
    expect(find.text('Rp100.000'), findsNothing);
    expect(find.text('Rp••••'), findsWidgets);

    await t.tap(find.byTooltip('Tampilkan nominal'));
    await t.pump();
    expect(find.text('Rp100.000'), findsWidgets);
  });

  test('arus uang dikelompokkan per hari dan per bulan', () async {
    final r = RepoPalsu([
      tx('a', Jenis.keluar, 30000, 'k-makan', 'w-cash', DateTime(2026, 12, 3)),
      tx('b', Jenis.keluar, 5000, 'k-makan', 'w-cash', DateTime(2026, 12, 3)),
      tx('c', Jenis.masuk, 500000, 'k-gaji', 'w-cash', DateTime(2026, 12, 1)),
      tx('d', Jenis.keluar, 20000, 'k-makan', 'w-cash', DateTime(2026, 11, 4)),
      tx('e', Jenis.keluar, 70000, 'k-makan', 'w-cash', DateTime(2026, 5, 4)), // di luar 6 bulan
    ]);
    final toko = TokoKeuangan(r);
    await toko.muat();
    final h = DateTime(2026, 12, 5);

    final tujuh = arusUang(toko, RentangArus.tujuhHari, h);
    expect(tujuh.length, 7);
    expect(tujuh.last.label, 'Sab'); // 5 Desember 2026 hari Sabtu
    expect(tujuh[4], (label: 'Kam', masuk: 0, keluar: 35000));
    expect(tujuh[2].masuk, 500000);

    final bulan = arusUang(toko, RentangArus.bulanIni, h);
    expect(bulan.map((d) => d.label), ['1', '2', '3', '4', '5']);
    expect(bulan.fold<int>(0, (a, d) => a + d.keluar), 35000);

    final enam = arusUang(toko, RentangArus.enamBulan, h);
    expect(enam.map((d) => d.label), ['Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des']);
    expect(enam[4].keluar, 20000);
    expect(enam.fold<int>(0, (a, d) => a + d.keluar), 55000);

    expect(angkaPendek(1500000), '1,5jt');
    expect(angkaPendek(250000), '250rb');
    expect(kalimatBanding((ini: 30000, lalu: 20000)), contains('naik 50%'));
  });

  testWidgets('pilih saldo dari titik tiga, pilihan tersimpan', (t) async {
    final (_, atur, dibuka) = await pasang(t, RepoPalsu([]));
    expect(find.text('Total kekayaan bersih'), findsOneWidget);

    await t.tap(find.byTooltip('Pilih saldo yang ditampilkan'));
    await t.pumpAndSettle();
    expect(find.text('Pilih saldo yang ditampilkan'), findsOneWidget);
    final lembar = find.byType(BottomSheet);
    await t.tap(find.descendant(of: lembar, matching: find.text('BCA')));
    await t.tap(find.descendant(of: lembar, matching: find.text('Simpan')));
    await t.pumpAndSettle();

    expect(atur.saldoBeranda, 'dompet:w-bca');
    expect(find.text('Total kekayaan bersih'), findsNothing);
    expect(find.text('Saldo Bank'), findsOneWidget);
    final baru = Pengaturan();
    await baru.muat();
    expect(baru.saldoBeranda, 'dompet:w-bca');

    await t.tap(find.text('Keluar bulan ini'));
    expect(dibuka, [Jenis.keluar]);
  });

  testWidgets('saldo pilihan yang sudah dihapus kembali ke kekayaan bersih', (t) async {
    SharedPreferences.setMockInitialValues({'saldo_beranda': 'dompet:tidak-ada'});
    final (_, atur, _) = await pasang(t, RepoPalsu([]));
    await atur.muat();
    await t.pump();
    expect(find.text('Total kekayaan bersih'), findsOneWidget);
  });
}
