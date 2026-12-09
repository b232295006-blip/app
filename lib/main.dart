import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_config.dart';
import 'auth_gate.dart';
import 'services/auth_service.dart';
import 'services/notification_watcher.dart';

const Color _kBgMid = Color(0xFF112447);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Lang.instance.load();
  try {
    await Supabase.initialize(url: kSupabaseUrl, anonKey: kSupabaseKey);
  } catch (e) {
    debugPrint('Supabase init failed: $e');
    runApp(_StartupError('$e'));
    return;
  }
  runApp(
    ChangeNotifierProvider(create: (_) => AuthService(), child: const YdpApp()),
  );
}

class YdpApp extends StatelessWidget {
  const YdpApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Lang.instance,
      builder: (context, _) => _buildApp(),
    );
  }

  Widget _buildApp() {
    return MaterialApp(
      key: ValueKey(Lang.instance.isEn),
      title: 'YDP',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: NotificationWatcher.instance.messengerKey,
      navigatorKey: NotificationWatcher.instance.navKey,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _kBgMid,
        useMaterial3: true,
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          },
        ),
      ),
      home: const AuthGate(),
    );
  }
}

class _StartupError extends StatelessWidget {
  const _StartupError(this.msg);
  final String msg;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(brightness: Brightness.dark, useMaterial3: true),
    home: Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Supabase-тэй холбогдож чадсангүй.\n$msg',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ),
  );
}
