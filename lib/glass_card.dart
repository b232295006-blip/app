import 'package:flutter/material.dart';
import 'anim.dart';

class GlassCard extends StatelessWidget {
  final Widget child;
  final Color? color;
  final Gradient? gradient;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final VoidCallback? onTap;
  final Color? glowColor;
  final double glowOpacity;
  final double glowBlur;

  const GlassCard({
    super.key,
    required this.child,
    this.color,
    this.gradient,
    this.radius = 26,
    this.padding = const EdgeInsets.all(16),
    this.borderColor,
    this.onTap,
    this.glowColor,
    this.glowOpacity = 0.24,
    this.glowBlur = 22,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveGlow = glowColor ?? const Color(0xFF040B1A);
    final hasCustomGlow = glowColor != null;

    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null
            ? (color ?? const Color(0xFFF6EFE2).withValues(alpha: 0.94))
            : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor ?? Colors.white.withValues(alpha: 0.65),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: effectiveGlow.withValues(
              alpha: hasCustomGlow ? glowOpacity : 0.28,
            ),
            blurRadius: hasCustomGlow ? glowBlur : 20,
            spreadRadius: hasCustomGlow ? -1 : -2,
            offset: Offset(0, hasCustomGlow ? 8 : 10),
          ),
          if (hasCustomGlow)
            BoxShadow(
              color: const Color(0xFF040B1A).withValues(alpha: 0.22),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
        ],
      ),
      child: child,
    );

    if (onTap == null) return Entrance(child: box);

    return Entrance(
      child: PressScale(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(radius),
            child: box,
          ),
        ),
      ),
    );
  }
}

/// Идэвхтэй үндсэн товч болон XP/явцын өргөлтөд зориулсан Glow + Gradient контейнер
class GlowPillButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final List<Color> gradientColors;
  final Color glowColor;
  final double height;
  final double radius;

  const GlowPillButton({
    super.key,
    required this.child,
    required this.onTap,
    this.gradientColors = const [Color(0xFF2308C4), Color(0xFF140094)],
    this.glowColor = const Color(0xFF140094),
    this.height = 48,
    this.radius = 999,
  });

  @override
  Widget build(BuildContext context) {
    final active = onTap != null;

    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: active
              ? gradientColors
              : gradientColors.map((c) => c.withValues(alpha: 0.5)).toList(),
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: Colors.white.withValues(alpha: active ? 0.30 : 0.14),
          width: 1,
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: glowColor.withValues(alpha: 0.45),
                  blurRadius: 18,
                  spreadRadius: -1,
                  offset: const Offset(0, 7),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius),
          child: Center(child: child),
        ),
      ),
    );
  }
}
