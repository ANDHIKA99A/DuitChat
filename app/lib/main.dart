import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth/auth_gate.dart';
import 'config.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (AppConfig.isLengkap) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
    );
  }
  runApp(const DuitChatApp());
}

class DuitChatApp extends StatelessWidget {
  const DuitChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DuitChat',
      debugShowCheckedModeBanner: false,
      theme: temaDuitChat(),
      // Bahasa Indonesia untuk kalender, tombol bawaan, dsb.
      locale: const Locale('id'),
      supportedLocales: const [Locale('id')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: AppConfig.isLengkap ? const AuthGate() : const ConfigKurangPage(),
    );
  }
}

/// Muncul kalau aplikasi dijalankan tanpa --dart-define-from-file=env.json.
class ConfigKurangPage extends StatelessWidget {
  const ConfigKurangPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Pengaturan Supabase belum ada',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              SizedBox(height: 12),
              Text('Jalankan aplikasi dengan perintah:\n'
                  'flutter run --dart-define-from-file=env.json\n\n'
                  'File env.json dibuat dari contoh env.example.json.'),
            ],
          ),
        ),
      ),
    );
  }
}
