import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StreakInfo {
  final int count;
  final int best;
  const StreakInfo(this.count, this.best);
}

/// Өдөр дараалан орсон тоог төхөөрөмж дээр хадгална (backend хэрэггүй).
class StreakService {
  static String _d(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static Future<StreakInfo> touch(String userId) async {
    try {
      final p = await SharedPreferences.getInstance();
      final key = 'streak_$userId';
      final now = DateTime.now();
      final today = _d(now);
      final yesterday = _d(now.subtract(const Duration(days: 1)));
      final parts = (p.getString(key) ?? '').split('|');
      var last = parts.isNotEmpty ? parts[0] : '';
      var count = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
      var best = parts.length > 2 ? int.tryParse(parts[2]) ?? 0 : 0;
      if (last != today) {
        count = last == yesterday ? count + 1 : 1;
        if (count > best) best = count;
        await p.setString(key, '$today|$count|$best');
      }
      if (count == 0) count = 1;
      return StreakInfo(count, best < count ? count : best);
    } catch (_) {
      return const StreakInfo(1, 1);
    }
  }
}

class AppBadge {
  final IconData icon;
  final Color color;
  final String title;
  final bool unlocked;
  const AppBadge(this.icon, this.color, this.title, this.unlocked);
}

List<AppBadge> badgesFor({
  required int streak,
  required int doneLessons,
  required int progress,
}) => [
  AppBadge(Icons.flag_rounded, const Color(0xFF2308C4), 'Эхний хичээл', doneLessons >= 1),
  AppBadge(Icons.local_fire_department_rounded, const Color(0xFFFF5A3C), '3 өдөр', streak >= 3),
  AppBadge(Icons.bolt_rounded, const Color(0xFFFFB400), '7 өдөр', streak >= 7),
  AppBadge(Icons.menu_book_rounded, const Color(0xFF5E8F00), '5 хичээл', doneLessons >= 5),
  AppBadge(Icons.emoji_events_rounded, const Color(0xFFE0A100), '100% дууссан', progress >= 100),
];
