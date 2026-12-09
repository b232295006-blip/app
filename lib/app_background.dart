import 'package:flutter/material.dart';
import 'anim.dart';

const String kAppBackgroundAsset = 'assets/image/bg_main.jpg';

class AppBackground extends StatelessWidget {
  final Widget child;
  final double darkOverlayOpacity;

  const AppBackground({
    super.key,
    required this.child,
    this.darkOverlayOpacity = 0.14,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          kAppBackgroundAsset,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF284374),
                  Color(0xFF112447),
                  Color(0xFF071124),
                ],
                stops: [0.0, 0.58, 1.0],
              ),
            ),
          ),
        ),
        if (darkOverlayOpacity > 0)
          ColoredBox(color: Colors.black.withValues(alpha: darkOverlayOpacity)),
        const GlowBlobs(),
        child,
      ],
    );
  }
}
