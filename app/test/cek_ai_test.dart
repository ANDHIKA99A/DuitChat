import 'package:duitchat/chat/cek_ai.dart';
import 'package:duitchat/chat/layanan_ai.dart';
import 'package:duitchat/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'ai_test.dart' show AiPalsu;

class _AiServer extends AiPalsu {
  _AiServer(this.info);
  final InfoServerAi info;

  @override
  Future<InfoServerAi> cekServer() async => info;
}

Future<void> buka(WidgetTester t, LayananAi ai) async {
  await t.pumpWidget(MaterialApp(theme: temaDuitChat(), home: Scaffold(body: CekAiSheet(ai: ai))));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('cek AI: server versi lama disuruh deploy ulang', (t) async {
    await buka(t, _AiServer(const InfoServerAi(versi: null, geminiSiap: false, ms: 900)));
    expect(find.textContaining('Masih versi lama'), findsOneWidget);
    expect(find.textContaining('Tes kecepatan AI'), findsNothing);
  });

  testWidgets('cek AI: server terbaru bisa dites dan menampilkan lama jawaban', (t) async {
    final ai = _AiServer(const InfoServerAi(versi: InfoServerAi.versiTerbaru, geminiSiap: true, ms: 300));
    await buka(t, ai);
    expect(find.textContaining('Terbaru'), findsOneWidget);
    expect(find.text('Sudah diatur.'), findsOneWidget);
    await t.tap(find.textContaining('Tes kecepatan AI'));
    await t.pumpAndSettle();
    expect(find.textContaining('AI menjawab dalam'), findsOneWidget);
  });

  testWidgets('cek AI: kegagalan Gemini menampilkan kodenya', (t) async {
    final ai = _AiServer(const InfoServerAi(versi: InfoServerAi.versiTerbaru, geminiSiap: true, ms: 300))
      ..gagal = const GagalAi('ai_lambat');
    await buka(t, ai);
    await t.tap(find.textContaining('Tes kecepatan AI'));
    await t.pumpAndSettle();
    expect(find.textContaining('kode: ai_lambat'), findsOneWidget);
  });
}
