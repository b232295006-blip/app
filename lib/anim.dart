import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import 'i18n.dart';

/// Карт анх харагдахад доороос зөөлөн гарч ирнэ. Нэг frame-д олон карт
/// гарвал дарааллаар (stagger) гарна. Timer ашиглахгүй тул тестэд аюулгүй.
class Entrance extends StatefulWidget {
  const Entrance({super.key, required this.child});
  final Widget child;

  static int _slot = 0;
  static bool _reset = false;

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _a;

  @override
  void initState() {
    super.initState();
    final slot = Entrance._slot.clamp(0, 7);
    Entrance._slot++;
    if (!Entrance._reset) {
      Entrance._reset = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Entrance._slot = 0;
        Entrance._reset = false;
      });
    }
    final delayMs = slot * 70;
    const durMs = 480;
    _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: delayMs + durMs),
    )..forward();
    _a = CurvedAnimation(
      parent: _c,
      curve: Interval(
        delayMs / (delayMs + durMs),
        1,
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _a,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _a.value,
        child: Transform.translate(
          offset: Offset(0, 22 * (1 - _a.value)),
          child: child,
        ),
      ),
    );
  }
}

/// Дарах үед жаахан жижгэрнэ (InkWell-тэй зөрчилдөхгүй).
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child});
  final Widget child;
  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;
  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) {
        HapticFeedback.selectionClick();
        _set(true);
      },
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Дээш доош зөөлөн хөвнө (mascot зэрэгт).
class FloatY extends StatefulWidget {
  const FloatY({super.key, required this.child, this.amplitude = 6});
  final Widget child;
  final double amplitude;
  @override
  State<FloatY> createState() => _FloatYState();
}

class _FloatYState extends State<FloatY> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) => Transform.translate(
        offset: Offset(
          0,
          -widget.amplitude * Curves.easeInOut.transform(_c.value),
        ),
        child: child,
      ),
    );
  }
}

/// Явцын зураас 0-ээс утга хүртэл урсан өснө.
class AnimatedProgress extends StatelessWidget {
  const AnimatedProgress({
    super.key,
    required this.value,
    required this.color,
    required this.backgroundColor,
  });
  final double value;
  final Color color;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => LinearProgressIndicator(
        value: v,
        backgroundColor: backgroundColor,
        valueColor: AlwaysStoppedAnimation<Color>(color),
      ),
    );
  }
}

/// Дэвсгэр дээрх удаан хөдөлдөг өнгөт гэрэл.
class GlowBlobs extends StatefulWidget {
  const GlowBlobs({super.key});
  @override
  State<GlowBlobs> createState() => _GlowBlobsState();
}

class _GlowBlobsState extends State<GlowBlobs>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _blob(Color color, double size, Alignment a) => Align(
    alignment: a,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withValues(alpha: 0.42), color.withValues(alpha: 0)],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value * 2 * math.pi;
            return Stack(
              fit: StackFit.expand,
              children: [
                _blob(
                  const Color(0xFFA7D44B),
                  300,
                  Alignment(0.9 + 0.15 * math.sin(t), -0.8 + 0.1 * math.cos(t)),
                ),
                _blob(
                  const Color(0xFFFF5A3C),
                  280,
                  Alignment(-1.0 + 0.15 * math.cos(t), 0.15 + 0.12 * math.sin(t)),
                ),
                _blob(
                  const Color(0xFF5B3CFF),
                  340,
                  Alignment(0.8 + 0.12 * math.sin(t + 2), 0.95 + 0.05 * math.cos(t)),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ───────────────────────── Skeleton loading ─────────────────────────

class SkeletonBox extends StatefulWidget {
  const SkeletonBox({super.key, this.height = 90, this.radius = 24});
  final double height;
  final double radius;
  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final x = -1.0 + 3.0 * _c.value;
        return Container(
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(x - 1, 0),
              end: Alignment(x + 1, 0),
              colors: [
                Colors.white.withValues(alpha: 0.10),
                Colors.white.withValues(alpha: 0.24),
                Colors.white.withValues(alpha: 0.10),
              ],
            ),
          ),
        );
      },
    );
  }
}

class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 3, this.height = 110});
  final int count;
  final double height;
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < count; i++) ...[
          SkeletonBox(height: height),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}

// ───────────────────────── Хоосон байдал ─────────────────────────

class EmptyState extends StatelessWidget {
  const EmptyState(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 12),
      child: Column(
        children: [
          FloatY(
            amplitude: 5,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(
                'assets/image/avatar.png',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.inbox_rounded,
                  color: Colors.white70,
                  size: 44,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _T(
            text,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 14,
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

/// anim.dart дотор орчуулдаг Text ашиглахын тулд (i18n импорт цикл үүсгэхгүй).
class _T extends StatelessWidget {
  const _T(this.text, {this.style});
  final String text;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) =>
      Text(tr(text), textAlign: TextAlign.center, style: style);
}

// ───────────────────────── Баярын confetti ─────────────────────────

void celebrate(BuildContext context) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  HapticFeedback.mediumImpact();
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Confetti(onDone: () => entry.remove()),
  );
  overlay.insert(entry);
}

class _Confetti extends StatefulWidget {
  const _Confetti({required this.onDone});
  final VoidCallback onDone;
  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<_Confetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  final _rnd = math.Random();
  late final List<_Piece> _p;

  @override
  void initState() {
    super.initState();
    const colors = [
      Color(0xFFA7D44B),
      Color(0xFFFF5A3C),
      Color(0xFF2308C4),
      Color(0xFFFFD166),
      Color(0xFF5B3CFF),
      Colors.white,
    ];
    _p = List.generate(
      48,
      (i) => _Piece(
        x: _rnd.nextDouble(),
        delay: _rnd.nextDouble() * 0.25,
        speed: 0.7 + _rnd.nextDouble() * 0.6,
        sway: (_rnd.nextDouble() - 0.5) * 0.25,
        size: 6 + _rnd.nextDouble() * 6,
        rot: _rnd.nextDouble() * math.pi,
        color: colors[i % colors.length],
      ),
    );
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(_p, _c.value),
        ),
      ),
    );
  }
}

class _Piece {
  _Piece({
    required this.x,
    required this.delay,
    required this.speed,
    required this.sway,
    required this.size,
    required this.rot,
    required this.color,
  });
  final double x, delay, speed, sway, size, rot;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.pieces, this.t);
  final List<_Piece> pieces;
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    for (final p in pieces) {
      final k = ((t - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (k <= 0) continue;
      final y = -20 + (size.height + 40) * Curves.easeIn.transform(k) * p.speed;
      final x = size.width * (p.x + p.sway * math.sin(k * 9));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.rot + k * 8);
      final paint = Paint()..color = p.color.withValues(alpha: 1 - k * 0.5);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.6),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

// ───────────────────────── Навигацийн товчны хөдөлгөөн ─────────────────────────

class NavPop extends StatelessWidget {
  const NavPop({super.key, required this.selected, required this.child});
  final bool selected;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => HapticFeedback.selectionClick(),
      child: selected
          ? TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.6, end: 1),
              duration: const Duration(milliseconds: 520),
              curve: Curves.elasticOut,
              builder: (context, v, c) => Transform.scale(scale: v, child: c),
              child: child,
            )
          : child,
    );
  }
}

// ───────────────────────── Mascot мэдэгдэл (toast) ─────────────────────────

OverlayEntry? _toastEntry;

enum ToastKind { auto, info, success, error }

ToastKind _detectKind(String s) {
  final l = s.toLowerCase();
  const err = ['чадсангүй', 'алдаа', 'буруу', 'олдсонгүй', 'таарахгүй', 'error', 'эрхгүй', 'заавал'];
  const ok = ['амжилттай', 'хадгалагдлаа', 'илгээгдлээ', 'шинэчлэгдлээ', 'нэмэгдлээ', 'илгээлээ'];
  if (err.any(l.contains)) return ToastKind.error;
  if (ok.any(l.contains)) return ToastKind.success;
  return ToastKind.info;
}

/// Бүх мэдэгдлийг нэг загвараар (mascot-той хөөс) харуулна.
void showMascotToast(
  BuildContext context,
  String text, {
  ToastKind kind = ToastKind.auto,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  showMascotToastOn(overlay, text, kind: kind);
}

void showMascotToastOn(
  OverlayState overlay,
  String text, {
  ToastKind kind = ToastKind.auto,
}) {
  HapticFeedback.lightImpact();
  _toastEntry?.remove();
  final k = kind == ToastKind.auto ? _detectKind(text) : kind;
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _MascotToast(
      text: tr(text),
      kind: k,
      onDone: () {
        if (_toastEntry == entry) _toastEntry = null;
        entry.remove();
      },
    ),
  );
  _toastEntry = entry;
  overlay.insert(entry);
}

class _MascotToast extends StatefulWidget {
  const _MascotToast({required this.text, required this.onDone, required this.kind});
  final String text;
  final ToastKind kind;
  final VoidCallback onDone;
  @override
  State<_MascotToast> createState() => _MascotToastState();
}

class _MascotToastState extends State<_MascotToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    late final List<Color> grad;
    late final Color glow, fg;
    late final IconData badge;
    switch (widget.kind) {
      case ToastKind.error:
        grad = const [Color(0xFFFF7A5C), Color(0xFFFF5A3C)];
        glow = const Color(0xFFFF5A3C);
        fg = Colors.white;
        badge = Icons.error_rounded;
      case ToastKind.success:
        grad = const [Color(0xFFBBE364), Color(0xFFA7D44B)];
        glow = const Color(0xFFA7D44B);
        fg = const Color(0xFF101828);
        badge = Icons.check_circle_rounded;
      default:
        grad = const [Color(0xFF2308C4), Color(0xFF140094)];
        glow = const Color(0xFF2308C4);
        fg = Colors.white;
        badge = Icons.info_rounded;
    }
    return Positioned(
      top: top + 74,
      left: 18,
      right: 18,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, child) {
            final v = _c.value;
            // 0-12%: гарч ирнэ, 88-100%: алга болно
            final inK = Curves.easeOutBack.transform((v / 0.12).clamp(0.0, 1.0));
            final outK = ((v - 0.88) / 0.12).clamp(0.0, 1.0);
            return Opacity(
              opacity: (inK.clamp(0.0, 1.0)) * (1 - outK),
              child: Transform.translate(
                offset: Offset(0, -26 * (1 - inK) - 10 * outK),
                child: Transform.scale(scale: 0.92 + 0.08 * inK, child: child),
              ),
            );
          },
          child: Material(
            color: Colors.transparent,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(10, 10, 18, 10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: grad,
                        ),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.75),
                          width: 1.4,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: glow.withValues(alpha: 0.5),
                            blurRadius: 22,
                            offset: const Offset(0, 8),
                          ),
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.25),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFFFAF5EC),
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Image.asset(
                              'assets/image/avatar.png',
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.emoji_emotions_rounded,
                                color: Color(0xFF140094),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              widget.text,
                              style: TextStyle(
                                color: fg,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                height: 1.25,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(badge, color: fg.withValues(alpha: 0.9), size: 22),
                        ],
                      ),
                    ),
                    // Хөөсний сүүл (mascot руу заана)
                    Positioned(
                      left: 24,
                      top: -6,
                      child: Transform.rotate(
                        angle: math.pi / 4,
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: grad.first,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
