import 'package:duitchat/chat/daftar_perintah.dart';
import 'package:duitchat/chat/parser.dart';
import 'package:duitchat/chat/tanya_lokal.dart';
import 'package:duitchat/data/model.dart';
import 'package:duitchat/data/toko_keuangan.dart';
import 'package:duitchat/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'repo_palsu.dart';

const gopay = Dompet(id: 'w-gopay', nama: 'GoPay', tipe: 'ewallet', saldoAwal: 0);

/// Kata kunci yang dipakai contoh, sama seperti kamus bawaan di database.
const kamus = [
  KataKunci(kata: 'kopi', kategoriId: 'k-jajan', pribadi: false),
  KataKunci(kata: 'bensin', kategoriId: 'k-trans', pribadi: false),
  KataKunci(kata: 'parkir', kategoriId: 'k-trans', pribadi: false),
  KataKunci(kata: 'beras', kategoriId: 'k-belanja', pribadi: false),
  KataKunci(kata: 'listrik', kategoriId: 'k-lain-k', pribadi: false),
  KataKunci(kata: 'makan', kategoriId: 'k-makan', pribadi: false),
  KataKunci(kata: 'gajian', kategoriId: 'k-gaji', pribadi: false),
  KataKunci(kata: 'bonus', kategoriId: 'k-lain-m', pribadi: false),
];

void main() {
  test('setiap contoh di daftar perintah dipahami tanpa AI', () async {
    final toko = TokoKeuangan(RepoPalsu([], dompet: [cash, bca, gopay]));
    await toko.muat();
    final acuan = DateTime(2026, 12, 5, 10);
    final parser = ParserChat(
      kategori: toko.kategori,
      kataKunci: kamus,
      dompet: toko.dompet,
      dompetDefaultId: 'w-cash',
      acuan: acuan,
    );

    var jumlah = 0;
    for (final k in daftarPerintah) {
      for (final p in k.perintah) {
        jumlah++;
        final j = parser.jawab(p.contoh);
        switch (p.hasil) {
          case HasilPerintah.catat:
            expect(j, isA<JawabanDraf>(), reason: p.contoh);
            expect((j as JawabanDraf).draf.where((d) => d.takDikenal), isEmpty,
                reason: '${p.contoh}: kata tidak dikenal akan memanggil AI');
          case HasilPerintah.transfer:
            expect(j, isA<JawabanTransfer>(), reason: p.contoh);
          case HasilPerintah.nabung:
            expect(j, isA<JawabanNabung>(), reason: p.contoh);
          case HasilPerintah.laporan:
            expect(j, isA<JawabanLaporan>(), reason: p.contoh);
          case HasilPerintah.tanya:
            expect(jawabLokal(p.contoh, toko, parser, acuan), isNotNull, reason: p.contoh);
        }
      }
    }
    expect(jumlah, greaterThan(15));
  });

  testWidgets('daftar perintah: contoh diketuk dikembalikan untuk kotak ketik', (t) async {
    String? dipilih;
    await t.pumpWidget(MaterialApp(
      theme: temaDuitChat(),
      home: Scaffold(
        body: Builder(
          builder: (c) => TextButton(
            onPressed: () async => dipilih = await bukaDaftarPerintah(c),
            child: const Text('buka'),
          ),
        ),
      ),
    ));
    await t.tap(find.text('buka'));
    await t.pumpAndSettle();
    expect(find.text('Catat pengeluaran'), findsOneWidget);
    await t.tap(find.text('"kopi 18k"'));
    await t.pumpAndSettle();
    expect(dipilih, 'kopi 18k');
  });
}
