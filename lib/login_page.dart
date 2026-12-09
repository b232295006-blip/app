import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_background.dart';
import 'services/auth_service.dart';

const String _kAvatarAsset = 'assets/image/avatar.png';
const Color _kCreamCardTop = Color(0xFFFAF5EC);
const Color _kCreamCard = Color(0xFFF6EFE2);
const Color _kCreamField = Color(0xFFEDE4D5);
const Color _kNavyGlow = Color(0xFF2308C4);
const Color _kNavyPrimary = Color(0xFF140094);
const Color _kNavyDarkText = Color(0xFF101828);
const Color _kMutedText = Color(0xFF667085);

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  int _selectedRole = 0;
  bool _obscurePassword = true;
  bool _isSubmitting = false;

  static const double _avatarScale = 1.0;
  static const double _avatarOffsetY = -150;
  static const double _cardTopPadding = 168;

  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showNotice(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _handleLogin() async {
    final identifier = _identifierController.text.trim();
    final password = _passwordController.text;

    if (identifier.isEmpty || password.isEmpty) {
      _showNotice('И-мэйл эсвэл ID болон нууц үгээ оруулна уу.');
      return;
    }

    setState(() => _isSubmitting = true);
    final err = await context.read<AuthService>().signIn(
      identifier: identifier,
      password: password,
      role: _selectedRole == 1 ? 'faci' : 'student',
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (err != null) {
      _showNotice(err);
      return;
    }
    // AuthGate нь нэвтэрсэн төлөвийг хараад HomePage руу шилжүүлнэ.
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<void> _forgotPassword() async {
    final ctrl = TextEditingController(
      text: _identifierController.text.contains('@')
          ? _identifierController.text.trim()
          : '',
    );
    final email = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Нууц үг сэргээх'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(hintText: tr('И-мэйл хаяг')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Болих'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, ctrl.text.trim()),
            child: const Text('Илгээх'),
          ),
        ],
      ),
    );
    if (email == null || email.isEmpty) return;
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(email);
      _showNotice('Сэргээх холбоосыг $email хаяг руу илгээлээ.');
    } catch (_) {
      _showNotice('Илгээж чадсангүй. И-мэйлээ шалгаад дахин оролдоно уу.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        darkOverlayOpacity: 0.16,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      alignment: Alignment.topCenter,
                      clipBehavior: Clip.none,
                      children: [
                        Transform.translate(
                          offset: const Offset(0, _avatarOffsetY),
                          child: SizedBox(
                            width: 450,
                            height: 450,
                            child: Transform.scale(
                              scale: _avatarScale,
                              child: Image.asset(
                                _kAvatarAsset,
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
                        Padding(
                          padding: const EdgeInsets.only(top: _cardTopPadding),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  _kCreamCardTop.withValues(alpha: 0.98),
                                  _kCreamCard.withValues(alpha: 0.95),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.78),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF040B1A)
                                      .withValues(alpha: 0.34),
                                  blurRadius: 26,
                                  spreadRadius: -2,
                                  offset: const Offset(0, 12),
                                ),
                                BoxShadow(
                                  color: _kNavyPrimary.withValues(alpha: 0.14),
                                  blurRadius: 20,
                                  spreadRadius: -4,
                                  offset: const Offset(0, 6),
                                ),
                                BoxShadow(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  blurRadius: 10,
                                  offset: const Offset(0, -1),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _SlidingRoleSwitcher(
                                  selectedIndex: _selectedRole,
                                  onChanged: (index) =>
                                      setState(() => _selectedRole = index),
                                ),
                                const SizedBox(height: 18),
                                const Text(
                                  'И-мэйл эсвэл ID',
                                  style: TextStyle(
                                    color: _kNavyDarkText,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 7),
                                TextField(
                                  controller: _identifierController,
                                  keyboardType: TextInputType.emailAddress,
                                  style: const TextStyle(
                                    color: _kNavyDarkText,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  decoration: InputDecoration(
                                    filled: true,
                                    fillColor: _kCreamField,
                                    hintText: tr('И-мэйл эсвэл YDP ID'),
                                    hintStyle: const TextStyle(
                                      color: _kMutedText,
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: BorderSide(
                                        color: _kNavyDarkText.withValues(
                                          alpha: 0.12,
                                        ),
                                        width: 1,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: _kNavyPrimary,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                const Text(
                                  'Нууц үг',
                                  style: TextStyle(
                                    color: _kNavyDarkText,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 7),
                                TextField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  style: const TextStyle(
                                    color: _kNavyDarkText,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1.5,
                                  ),
                                  decoration: InputDecoration(
                                    filled: true,
                                    fillColor: _kCreamField,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    suffixIcon: IconButton(
                                      onPressed: () => setState(
                                        () => _obscurePassword =
                                            !_obscurePassword,
                                      ),
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        color: _kMutedText,
                                        size: 20,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: BorderSide(
                                        color: _kNavyDarkText.withValues(
                                          alpha: 0.12,
                                        ),
                                        width: 1,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: _kNavyPrimary,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: _forgotPassword,
                                    style: TextButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      minimumSize: const Size(0, 28),
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: const Text(
                                      'Нууц үгээ мартсан уу?',
                                      style: TextStyle(
                                        color: _kNavyPrimary,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  height: 50,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: _isSubmitting
                                          ? [
                                              _kNavyGlow.withValues(
                                                alpha: 0.55,
                                              ),
                                              _kNavyPrimary.withValues(
                                                alpha: 0.55,
                                              ),
                                            ]
                                          : const [_kNavyGlow, _kNavyPrimary],
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.28,
                                      ),
                                      width: 1,
                                    ),
                                    boxShadow: _isSubmitting
                                        ? null
                                        : [
                                            BoxShadow(
                                              color: _kNavyPrimary.withValues(
                                                alpha: 0.50,
                                              ),
                                              blurRadius: 20,
                                              spreadRadius: -1,
                                              offset: const Offset(0, 7),
                                            ),
                                          ],
                                  ),
                                  child: ElevatedButton(
                                    onPressed: _isSubmitting
                                        ? null
                                        : _handleLogin,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.transparent,
                                      shadowColor: Colors.transparent,
                                      disabledBackgroundColor:
                                          Colors.transparent,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                    ),
                                    child: _isSubmitting
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Text(
                                            'Нэвтрэх',
                                            style: TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Divider(
                                        color: Colors.black.withValues(
                                          alpha: 0.14,
                                        ),
                                        thickness: 1,
                                      ),
                                    ),
                                    const Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      child: Text(
                                        'Эсвэл',
                                        style: TextStyle(
                                          color: _kMutedText,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Divider(
                                        color: Colors.black.withValues(
                                          alpha: 0.14,
                                        ),
                                        thickness: 1,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _SocialAuthButton(
                                        label: 'Google',
                                        leading: const _GoogleColorLogo(
                                          size: 18,
                                        ),
                                        onTap: () => _showNotice(
                                          'Google нэвтрэлтийг дараа холбоно.',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: _SocialAuthButton(
                                        label: 'Apple',
                                        leading: const Icon(
                                          Icons.apple,
                                          color: _kNavyDarkText,
                                          size: 20,
                                        ),
                                        onTap: () => _showNotice(
                                          'Apple нэвтрэлтийг дараа холбоно.',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'YDP Монгол · 18–25 насны оюутнуудад',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.80),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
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

class _SlidingRoleSwitcher extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const _SlidingRoleSwitcher({
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _kCreamField,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: _kNavyDarkText.withValues(alpha: 0.10),
          width: 1,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double halfWidth = constraints.maxWidth / 2;

          return Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                alignment: selectedIndex == 0
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: Container(
                  width: halfWidth,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_kNavyGlow, _kNavyPrimary],
                    ),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.28),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _kNavyPrimary.withValues(alpha: 0.42),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _RoleOptionItem(
                      label: 'Сурагч',
                      selected: selectedIndex == 0,
                      onTap: () => onChanged(0),
                    ),
                  ),
                  Expanded(
                    child: _RoleOptionItem(
                      label: 'Фаси',
                      selected: selectedIndex == 1,
                      onTap: () => onChanged(1),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RoleOptionItem extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _RoleOptionItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Center(
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          style: TextStyle(
            color: selected ? Colors.white : _kMutedText,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
          child: Text(label, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}

class _GoogleColorLogo extends StatelessWidget {
  final double size;
  const _GoogleColorLogo({this.size = 18});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.width * 0.21;
    final radius = (size.width - strokeWidth) / 2;
    final center = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(center: center, radius: radius);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -math.pi * 0.72, math.pi * 0.52, false, paint);

    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, math.pi * 0.80, math.pi * 0.36, false, paint);

    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, math.pi * 0.16, math.pi * 0.64, false, paint);

    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -math.pi * 0.20, math.pi * 0.36, false, paint);

    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..strokeWidth = strokeWidth * 0.92
      ..strokeCap = StrokeCap.butt;
    canvas.drawLine(
      Offset(size.width * 0.52, size.height * 0.50),
      Offset(size.width * 0.92, size.height * 0.50),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SocialAuthButton extends StatelessWidget {
  final String label;
  final Widget leading;
  final VoidCallback onTap;

  const _SocialAuthButton({
    required this.label,
    required this.leading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor: _kCreamField,
          foregroundColor: _kNavyDarkText,
          side: BorderSide(
            color: _kNavyDarkText.withValues(alpha: 0.12),
            width: 1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            leading,
            const SizedBox(width: 7),
            Text(
              label,
              style: const TextStyle(
                color: _kNavyDarkText,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
