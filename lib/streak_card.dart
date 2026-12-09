import 'package:flutter/material.dart' hide Text;

import 'glass_card.dart';
import 'i18n.dart';
import 'services/streak_service.dart';

const Color _navy = Color(0xFF140094);
const Color _dark = Color(0xFF101828);
const Color _muted = Color(0xFF667085);

/// Дараалсан өдрийн streak болон шагналын тэмдгүүд.
class StreakCard extends StatelessWidget {
  const StreakCard({
    super.key,
    required this.streak,
    required this.best,
    required this.badges,
  });
  final int streak;
  final int best;
  final List<AppBadge> badges;

  @override
  Widget build(BuildContext context) {
    final unlocked = badges.where((b) => b.unlocked).length;
    return GlassCard(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFAF5EC), Color(0xFFF6EFE2)],
      ),
      radius: 26,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      borderColor: Colors.white.withValues(alpha: 0.72),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF8A5C), Color(0xFFFF5A3C)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$streak өдөр дараалан',
                      style: const TextStyle(
                        color: _dark,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'Шилдэг: $best өдөр · $unlocked/${badges.length} тэмдэг',
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final b in badges)
                Expanded(
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: b.unlocked
                              ? b.color.withValues(alpha: 0.16)
                              : const Color(0xFFE4DDD0),
                          border: Border.all(
                            color: b.unlocked ? b.color : const Color(0xFFCFC7B8),
                            width: 1.6,
                          ),
                        ),
                        child: Icon(
                          b.unlocked ? b.icon : Icons.lock_rounded,
                          size: 20,
                          color: b.unlocked ? b.color : const Color(0xFFA39B8B),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        b.title,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: b.unlocked ? _navy : _muted,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
