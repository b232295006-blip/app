import 'package:flutter/material.dart' hide Text;
import '../i18n.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data_service.dart';

/// Апп нээлттэй байхад `notifications` хүснэгтэд шинэ мөр орвол
/// дэлгэцийн дээд хэсэгт мэдэгдэл харуулна, мөн Home-ийн улаан цэгийг шинэчилнэ.
///
/// Анхаар: апп хаалттай үед утсанд ирэх push мэдэгдэл (Firebase FCM) нь
/// backend талын серверийг шаарддаг тул энэ нь тусдаа ажил юм.
class NotificationWatcher extends ChangeNotifier {
  NotificationWatcher._();
  static final NotificationWatcher instance = NotificationWatcher._();

  final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  RealtimeChannel? _ch;
  String? _uid;

  void start(String uid) {
    if (_uid == uid && _ch != null) return;
    stop();
    _uid = uid;
    final client = Supabase.instance.client;
    _ch = client
        .channel('notif-$uid-${DateTime.now().microsecondsSinceEpoch}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: uid,
          ),
          callback: (payload) => _onInsert(payload.newRecord),
        )
        .subscribe();
  }

  void stop() {
    final ch = _ch;
    if (ch != null) {
      Supabase.instance.client.removeChannel(ch);
    }
    _ch = null;
    _uid = null;
  }

  void _onInsert(Map<String, dynamic> row) {
    try {
      final n = AppNotification.fromMap(row);
      messengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 5),
            backgroundColor: const Color(0xFF101828),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  n.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (n.body != null && n.body!.isNotEmpty)
                  Text(
                    n.body!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70),
                  ),
              ],
            ),
          ),
        );
    } catch (_) {}
    notifyListeners();
  }
}
