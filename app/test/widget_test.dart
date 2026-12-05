import 'package:flutter_test/flutter_test.dart';

import 'package:duitchat/main.dart';

void main() {
  testWidgets('Tanpa env.json, aplikasi menjelaskan cara menjalankannya', (tester) async {
    // Saat test, --dart-define-from-file tidak dipakai, jadi pengaturan Supabase kosong.
    await tester.pumpWidget(const DuitChatApp());

    expect(find.text('Pengaturan Supabase belum ada'), findsOneWidget);
    expect(find.textContaining('--dart-define-from-file=env.json'), findsOneWidget);
  });
}
