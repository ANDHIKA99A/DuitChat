import 'package:duitchat/auth/layanan_auth.dart';
import 'package:duitchat/chat/pengendali_chat.dart';
import 'package:duitchat/data/model.dart';
import 'package:duitchat/data/toko_keuangan.dart';
import 'package:duitchat/shell/shell_page.dart';
import 'package:duitchat/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

RepoPalsu _repoBerisi() {
  final r = RepoPalsu([
    tx('t1', Jenis.keluar, 20000, 'k-makan', 'w-cash', DateTime(2026, 12, 1), 'nasi'),
    tx('t2', Jenis.masuk, 500000, 'k-gaji', 'w-bca', DateTime(2026, 12, 2), 'gaji'),
  ]);
  r.transfer = [
    Transfer(id: 'tf1', dariId: null, keId: 'w-bca', nominal: 50000, tanggal: DateTime(2026, 12, 3), catatan: '',
        dibuat: DateTime(2026, 12, 3)),
  ];
  r.chat = [PesanChat(id: 'm1', peran: Peran.user, isi: 'makan 20k', payload: null, dibuat: DateTime(2026, 12, 1))];
  return r;
}

void main() {
  test('reset data keuangan mengosongkan transaksi, transfer, chat, dan saldo', () async {
    final repo = _repoBerisi();
    final toko = TokoKeuangan(repo);
    await toko.muat();
    expect(toko.totalSaldo, greaterThan(0));

    await toko.resetDataKeuangan();

    expect(toko.transaksi, isEmpty);
    expect(toko.transfer, isEmpty);
    expect(toko.totalSaldo, 0);
    expect(repo.chat, isEmpty);
    // Dompet dan kamus kata tetap ada.
    expect(toko.dompet.map((d) => d.nama), ['Cash', 'BCA']);
    expect(repo.kamus, isNotEmpty);
  });

  test('hapus riwayat chat tidak menyentuh transaksi', () async {
    final repo = _repoBerisi();
    final toko = TokoKeuangan(repo);
    await toko.muat();
    final chat = PengendaliChat(toko);
    await chat.muat();
    expect(chat.pesan, hasLength(1));

    await chat.hapusRiwayat();

    expect(chat.pesan, isEmpty);
    expect(repo.chat, isEmpty);
    expect(toko.transaksi, hasLength(2));
  });

  testWidgets('menu Reset baru aktif setelah mengetik RESET', (t) async {
    final repo = _repoBerisi();
    await t.pumpWidget(MaterialApp(theme: temaDuitChat(), home: ShellPage(layanan: _AuthDiam(), repo: repo)));
    await t.pumpAndSettle();

    await t.tap(find.byTooltip('Menu lainnya'));
    await t.pumpAndSettle();
    await t.tap(find.text('Reset data keuangan'));
    await t.pumpAndSettle();

    TextButton tombolReset() => t.widget<TextButton>(find.widgetWithText(TextButton, 'Reset'));
    expect(tombolReset().onPressed, isNull);

    await t.enterText(find.byType(TextField), 'reset');
    await t.pump();
    expect(tombolReset().onPressed, isNotNull);

    await t.tap(find.widgetWithText(TextButton, 'Reset'));
    await t.pumpAndSettle();

    expect(repo.data, isEmpty);
    expect(repo.transfer, isEmpty);
    expect(find.text('Data keuangan direset. Mulai lagi dari nol.'), findsOneWidget);
  });

  testWidgets('batal hapus chat tidak menghapus apa pun', (t) async {
    final repo = _repoBerisi();
    await t.pumpWidget(MaterialApp(theme: temaDuitChat(), home: ShellPage(layanan: _AuthDiam(), repo: repo)));
    await t.pumpAndSettle();

    await t.tap(find.byTooltip('Menu lainnya'));
    await t.pumpAndSettle();
    await t.tap(find.text('Hapus riwayat chat'));
    await t.pumpAndSettle();
    expect(find.text('Hapus riwayat chat?'), findsOneWidget);

    await t.tap(find.text('Batal'));
    await t.pumpAndSettle();
    expect(repo.chat, hasLength(1));

    await t.tap(find.byTooltip('Menu lainnya'));
    await t.pumpAndSettle();
    await t.tap(find.text('Hapus riwayat chat'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(TextButton, 'Hapus'));
    await t.pumpAndSettle();
    expect(repo.chat, isEmpty);
    expect(repo.data, hasLength(2));
  });
}
