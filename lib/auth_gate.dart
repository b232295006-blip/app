import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'home_page.dart';
import 'services/auth_service.dart';
import 'services/extra_service.dart';
import 'services/notification_watcher.dart';
import 'welcome_page.dart';

/// Нэвтэрсэн эсэхээс хамаарч Welcome эсвэл Home харуулна.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    if (auth.loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final p = auth.profile;
    if (p == null) {
      presence.stop();
      NotificationWatcher.instance.stop();
      return const WelcomePage();
    }
    presence.start(p.id);
    NotificationWatcher.instance.start(p.id);
    return const HomePage();
  }
}
