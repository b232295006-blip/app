import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';

import 'login_page.dart';

const String _kAvatarAsset = 'assets/image/avatar.png';
const Color _kCreamCard = Color(0xFFF6EFE2);
const Color _kNavyDarkText = Color(0xFF101828);
const Color _kBgTop = Color(0xFF284374);
const Color _kBgMid = Color(0xFF112447);
const Color _kBgBottom = Color(0xFF071124);

class _WelcomeSlide {
  final String title;
  final String subtitle;
  final String assetPath;

  const _WelcomeSlide({
    required this.title,
    required this.subtitle,
    required this.assetPath,
  });
}

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  late final AnimationController _floatController;
  int _currentIndex = 0;

  static const double _avatarScale = 1.2;

  final List<_WelcomeSlide> _slides = const [
    _WelcomeSlide(
      title: 'Ирээдүйгээ\nхамтдаа бүтээе',
      subtitle: 'Залуучуудын хөгжил, сургалт, нөхөрлөлийн\nнэгдсэн орон зайд тавтай морил.',
      assetPath: _kAvatarAsset,
    ),
    _WelcomeSlide(
      title: 'Ур чадвараа\nөдөр бүр ахиул',
      subtitle: 'Богино хичээл, даалгавар болон хамтын\nхөтөлбөрүүдээр өөрийгөө сорь.',
      assetPath: _kAvatarAsset,
    ),
    _WelcomeSlide(
      title: 'Шинэ найзуудтай\nнэг баг бол',
      subtitle:
          '18–25 насны залуучуудтай санал бодлоо\nхуваалцаж, хамтдаа урагшил.',
      assetPath: _kAvatarAsset,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  void _onActionPressed() {
    if (_currentIndex < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const LoginPage()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_kBgTop, _kBgMid, _kBgBottom],
            stops: [0.0, 0.58, 1.0],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            child: Column(
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _PillBadge(label: 'YDP'),
                    _PillBadge(label: '18–25 нас'),
                  ],
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _slides.length,
                    onPageChanged: (i) => setState(() => _currentIndex = i),
                    itemBuilder: (context, index) {
                      final slide = _slides[index];
                      return Column(
                        children: [
                          const Spacer(flex: 1),
                          AnimatedBuilder(
                            animation: _floatController,
                            builder: (context, child) {
                              final dy = (_floatController.value - 0.5) * 10;
                              return Transform.translate(
                                offset: Offset(0, dy),
                                child: child,
                              );
                            },
                            child: SizedBox(
                              width: 280,
                              height: 280,
                              child: Transform.scale(
                                scale: _avatarScale,
                                child: Image.asset(
                                  slide.assetPath,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) => const Center(
                                    child: Text(
                                      'YDP',
                                      style: TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const Spacer(flex: 1),
                          Text(
                            slide.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              height: 1.12,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            slide.subtitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.84),
                              fontSize: 14,
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Spacer(flex: 2),
                        ],
                      );
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_slides.length, (i) {
                    final active = i == _currentIndex;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: active ? 22 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: active
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _onActionPressed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _kCreamCard,
                      foregroundColor: _kNavyDarkText,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _currentIndex == _slides.length - 1
                              ? 'Эхлэх'
                              : 'Үргэлжлүүлэх',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward, size: 18),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PillBadge extends StatelessWidget {
  final String label;
  const _PillBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: _kCreamCard,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: _kNavyDarkText,
          fontWeight: FontWeight.w800,
          fontSize: 12.5,
        ),
      ),
    );
  }
}
