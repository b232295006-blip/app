import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart' hide Text;
import 'anim.dart';
import 'services/streak_service.dart';
import 'streak_card.dart';
import 'i18n.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'anon_page.dart';
import 'app_background.dart';
import 'chat_page.dart';
import 'glass_card.dart';
import 'learn_page.dart';
import 'models/profile.dart';
import 'services/auth_service.dart';
import 'services/course_service.dart';
import 'services/extra_service.dart';

const String _kAvatarAsset = 'assets/image/avatar.png';

const Color _kLimeCard = Color(0xFFA7D44B);
const Color _kPeachCard = Color(0xFFFDE8E2);
const Color _kPeachTop = Color(0xFFFFF1EC);
const Color _kCreamCard = Color(0xFFF6EFE2);
const Color _kCreamTop = Color(0xFFFAF5EC);
const Color _kFieldFill = Color(0xFFECE5D8);
const Color _kCoralAccent = Color(0xFFFF5A3C);
const Color _kNavyPrimary = Color(0xFF140094);
const Color _kNavyGlow = Color(0xFF2308C4);
const Color _kNavyDarkText = Color(0xFF101828);
const Color _kMutedText = Color(0xFF667085);

class _WeeklyXpBar {
  final String day;
  final int xp;
  final bool highlight;

  const _WeeklyXpBar({
    required this.day,
    required this.xp,
    this.highlight = false,
  });
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final TextEditingController _fullNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _isPickingImage = false;
  bool _savingInfo = false;
  bool _savingPassword = false;

  final int _navIndex = 4;

  List<_WeeklyXpBar> _weeklyBars = const [];
  int _avgProgress = 0;
  int _tab = 0;
  StreakInfo _streak = const StreakInfo(1, 1);

  Profile get _me => context.read<AuthService>().profile!;

  @override
  void initState() {
    super.initState();
    final p = context.read<AuthService>().profile!;
    _fullNameController = TextEditingController(text: p.fullName);
    _emailController = TextEditingController(text: p.email);
    _phoneController = TextEditingController(text: p.phone ?? '');
    _loadProgress();
    StreakService.touch(p.id).then((s) {
      if (mounted) setState(() => _streak = s);
    });
  }

  Future<void> _loadProgress() async {
    try {
      final courses = await CourseService.coursesWithProgress(_me.id);
      final bars = <_WeeklyXpBar>[];
      var best = -1, bestIdx = 0, sum = 0;
      for (var i = 0; i < courses.length && i < 5; i++) {
        final pr = (courses[i]['progress'] as int?) ?? 0;
        final title = '${courses[i]['title'] ?? ''}'.trim();
        if (pr > best) {
          best = pr;
          bestIdx = i;
        }
        bars.add(
          _WeeklyXpBar(
            day: title.isEmpty
                ? '${i + 1}'
                : title.substring(0, title.length < 3 ? title.length : 3),
            xp: pr,
          ),
        );
      }
      for (final c in courses) {
        sum += (c['progress'] as int?) ?? 0;
      }
      if (bars.isNotEmpty) {
        bars[bestIdx] = _WeeklyXpBar(
          day: bars[bestIdx].day,
          xp: bars[bestIdx].xp,
          highlight: true,
        );
      }
      if (!mounted) return;
      setState(() {
        _weeklyBars = bars;
        _avgProgress = courses.isEmpty ? 0 : (sum / courses.length).round();
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _showNotice(String message) {
    showMascotToast(context, message);
  }

  Future<void> _pickAvatarFromGallery() async {
    if (_isPickingImage) return;
    setState(() => _isPickingImage = true);
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      if (res == null || res.files.isEmpty) return;
      final f = res.files.first;
      if (f.size > 2 * 1024 * 1024) {
        _showNotice('Зураг 2MB-аас бага байх ёстой.');
        return;
      }
      final me = _me;
      final ext = (f.extension ?? 'jpg').toLowerCase();
      final url = await CourseService.upload(
        'avatars',
        'avatars/${me.id}.$ext',
        f,
      );
      // Нэг замд дарж бичдэг тул кэшээс зайлсхийхийн тулд хувилбар нэмнэ.
      final versioned = '$url?t=${DateTime.now().millisecondsSinceEpoch}';
      await Supabase.instance.client
          .from('profiles')
          .update({'avatar_url': versioned})
          .eq('id', me.id);
      if (!mounted) return;
      await context.read<AuthService>().loadProfile();
      if (mounted) _showNotice('Профайлын зураг шинэчлэгдлээ.');
    } catch (_) {
      if (mounted) _showNotice('Зураг оруулахад алдаа гарлаа.');
    } finally {
      if (mounted) setState(() => _isPickingImage = false);
    }
  }

  Future<void> _saveInfo() async {
    final name = _fullNameController.text.trim();
    final phone = _phoneController.text.trim();
    if (name.isEmpty) {
      _showNotice('Нэрээ оруулна уу.');
      return;
    }
    if (phone.isNotEmpty && !RegExp(r'^[0-9+ \-]{6,20}$').hasMatch(phone)) {
      _showNotice('Утасны дугаар буруу байна.');
      return;
    }
    setState(() => _savingInfo = true);
    try {
      await Supabase.instance.client
          .from('profiles')
          .update({'full_name': name, 'phone': phone.isEmpty ? null : phone})
          .eq('id', _me.id);
      if (!mounted) return;
      await context.read<AuthService>().loadProfile();
      if (mounted) _showNotice('Мэдээлэл хадгалагдлаа.');
    } catch (_) {
      if (mounted) _showNotice('Хадгалахад алдаа гарлаа.');
    } finally {
      if (mounted) setState(() => _savingInfo = false);
    }
  }

  void _openAvatarActions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _kCreamCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Профайлын зураг',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _kNavyDarkText,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _pickAvatarFromGallery();
                  },
                  icon: const Icon(Icons.photo_library_rounded, size: 18),
                  label: Text(
                    (_me.avatarUrl == null) ? 'Зураг нэмэх' : 'Зураг солих',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kNavyPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _updatePassword() async {
    final p1 = _newPasswordController.text;
    final p2 = _confirmPasswordController.text;

    if (p1.isEmpty || p2.isEmpty) {
      _showNotice('Шинэ нууц үгээ хоёр удаа зөв оруулна уу.');
      return;
    }
    if (p1.length < 6) {
      _showNotice('Нууц үг хамгийн багадаа 6 тэмдэгт байна.');
      return;
    }
    if (p1 != p2) {
      _showNotice('Нууц үг хоорондоо таарахгүй байна.');
      return;
    }
    setState(() => _savingPassword = true);
    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(password: p1),
      );
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      _showNotice('Нууц үг амжилттай шинэчлэгдлээ.');
    } on AuthException catch (e) {
      _showNotice(e.message);
    } catch (_) {
      _showNotice('Нууц үг солиход алдаа гарлаа.');
    } finally {
      if (mounted) setState(() => _savingPassword = false);
    }
  }

  void _confirmLogout() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _kCreamCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text(
            'Системээс гарах',
            style: TextStyle(
              color: _kNavyDarkText,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
          content: const Text(
            'Та системээс гарахдаа итгэлтэй байна уу?',
            style: TextStyle(color: _kNavyDarkText, fontSize: 13.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(
                'Болих',
                style: TextStyle(
                  color: _kMutedText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                final nav = Navigator.of(context);
                presence.stop();
                try {
                  await context.read<AuthService>().signOut();
                } catch (_) {}
                // AuthGate нь Welcome руу шилжүүлнэ.
                nav.popUntil((route) => route.isFirst);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _kCoralAccent,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              child: const Text(
                'Гарах',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        darkOverlayOpacity: 0.16,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  Expanded(
                    child: ScrollConfiguration(
                      behavior: ScrollBehavior().copyWith(scrollbars: false),
                      child: RefreshIndicator(
                        onRefresh: () async {
                          await context.read<AuthService>().loadProfile();
                          await _loadProgress();
                        },
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildTopHeader(),
                              const SizedBox(height: 16),
                              _buildIdentityCard(),
                              const SizedBox(height: 14),
                              _buildTabSwitcher(),
                              const SizedBox(height: 14),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 260),
                                switchInCurve: Curves.easeOutCubic,
                                child: Column(
                                  key: ValueKey(_tab),
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: _tab == 0
                                      ? [
                                          _buildWeeklyXpCard(),
                                          const SizedBox(height: 14),
                                          StreakCard(
                                            streak: _streak.count,
                                            best: _streak.best,
                                            badges: badgesFor(
                                              streak: _streak.count,
                                              doneLessons: _weeklyBars
                                                  .where((b) => b.xp > 0)
                                                  .length,
                                              progress: _avgProgress,
                                            ),
                                          ),
                                          const SizedBox(height: 14),
                                          _buildPersonalInfoCard(),
                                        ]
                                      : [
                                          _buildLanguageCard(),
                                          const SizedBox(height: 14),
                                          _buildPasswordCard(),
                                          const SizedBox(height: 14),
                                          _buildLogoutButton(),
                                        ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  _buildBottomNav(context),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Text(
          'Профайл',
          style: TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.4,
            height: 1.05,
          ),
        ),
      ],
    );
  }

  Widget _buildAvatarPicker({double size = 62}) {
    final avatarUrl = _me.avatarUrl;
    final Widget imageWidget = (avatarUrl != null && avatarUrl.isNotEmpty)
        ? Image.network(
            avatarUrl,
            key: ValueKey(avatarUrl),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                const Icon(Icons.person, color: _kNavyDarkText, size: 28),
          )
        : Image.asset(
            _kAvatarAsset,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                const Icon(Icons.person, color: _kNavyDarkText, size: 28),
          );

    return InkWell(
      onTap: _openAvatarActions,
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          children: [
            Container(
              width: size - 4,
              height: size - 4,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFB8E2C8),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.85),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF040B1A).withValues(alpha: 0.18),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: imageWidget,
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: size * 0.26,
                height: size * 0.26,
                decoration: BoxDecoration(
                  color: _kNavyPrimary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.8),
                  boxShadow: [
                    BoxShadow(
                      color: _kNavyPrimary.withValues(alpha: 0.38),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  _me.avatarUrl == null
                      ? Icons.add_a_photo_rounded
                      : Icons.edit_rounded,
                  color: Colors.white,
                  size: size * 0.13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIdentityCard() {
    return GlassCard(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          _kCreamTop.withValues(alpha: 0.97),
          _kCreamCard.withValues(alpha: 0.94),
        ],
      ),
      radius: 26,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      borderColor: Colors.white.withValues(alpha: 0.72),
      child: Row(
        children: [
          SizedBox(
            width: 62,
            height: 62,
            child: OverflowBox(
              alignment: Alignment.centerLeft,
              maxWidth: 88,
              maxHeight: 88,
              child: _buildAvatarPicker(size: 88),
            ),
          ),
          const SizedBox(width: 40),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _me.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _kNavyDarkText,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_me.customId} · ${_me.roleText}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _kMutedText,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: _openAvatarActions,
                  borderRadius: BorderRadius.circular(999),
                  child: Text(
                    _me.avatarUrl == null ? '+ Зураг нэмэх' : 'Зураг солих',
                    style: const TextStyle(
                      color: _kNavyPrimary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabSwitcher() {
    Widget opt(String label, IconData icon, int i) {
      final sel = _tab == i;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _tab = i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            height: 42,
            decoration: BoxDecoration(
              color: sel ? _kLimeCard : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 17,
                  color: sel ? _kNavyDarkText : Colors.white70,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: sel ? _kNavyDarkText : Colors.white70,
                    fontSize: 13.5,
                    fontWeight: sel ? FontWeight.w900 : FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.26),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        children: [
          opt('Миний мэдээлэл', Icons.person_rounded, 0),
          opt('Тохиргоо', Icons.settings_rounded, 1),
        ],
      ),
    );
  }

  Widget _buildWeeklyXpCard() {
    return GlassCard(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          _kPeachTop.withValues(alpha: 0.97),
          _kPeachCard.withValues(alpha: 0.94),
        ],
      ),
      radius: 26,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      borderColor: Colors.white.withValues(alpha: 0.72),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_kNavyGlow, _kNavyPrimary],
                  ),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                    width: 1,
                  ),
                ),
                child: const Icon(
                  Icons.bar_chart_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Курсийн ахиц',
                  style: TextStyle(
                    color: _kNavyDarkText,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '$_avgProgress%',
                style: const TextStyle(
                  color: _kNavyDarkText,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: _weeklyBars.isEmpty
                ? [
                    const Expanded(
                      child: Center(
                        child: Text(
                          'Одоогоор курс алга.',
                          style: TextStyle(color: _kMutedText),
                        ),
                      ),
                    ),
                  ]
                : _weeklyBars.map((bar) {
                    final double pillHeight = bar.highlight
                        ? 76
                        : (38 + (bar.xp * 0.55)).clamp(42, 66).toDouble();
                    final Color pillColor = bar.highlight
                        ? _kNavyPrimary
                        : _kCoralAccent;

                    return Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            width: 50,
                            height: pillHeight,
                            alignment: Alignment.topCenter,
                            padding: const EdgeInsets.only(top: 10),
                            decoration: BoxDecoration(
                              color: pillColor,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.25),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: pillColor.withValues(alpha: 0.36),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Text(
                              '${bar.xp}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            bar.day,
                            style: TextStyle(
                              color: bar.highlight
                                  ? _kNavyDarkText
                                  : _kMutedText,
                              fontSize: 11.5,
                              fontWeight: bar.highlight
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalInfoCard() {
    return GlassCard(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          _kCreamTop.withValues(alpha: 0.97),
          _kCreamCard.withValues(alpha: 0.94),
        ],
      ),
      radius: 26,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      borderColor: Colors.white.withValues(alpha: 0.72),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Хувийн мэдээлэл',
            style: TextStyle(
              color: _kNavyDarkText,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 14),
          _buildLabeledInput(
            label: 'Овог нэр',
            controller: _fullNameController,
          ),
          const SizedBox(height: 14),
          _buildLabeledInput(
            label: 'И-мэйл',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            readOnly: true,
          ),
          const SizedBox(height: 14),
          _buildLabeledInput(
            label: 'Утас',
            controller: _phoneController,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 18),
          Container(
            height: 46,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_kNavyGlow, _kNavyPrimary],
              ),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.25),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: _kNavyPrimary.withValues(alpha: 0.42),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ElevatedButton(
              onPressed: _savingInfo ? null : _saveInfo,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              child: Text(
                _savingInfo ? 'Хадгалж байна...' : 'Хадгалах',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageCard() {
    final en = Lang.instance.isEn;
    Widget opt(String label, bool selected, bool toEn) {
      return Expanded(
        child: GestureDetector(
          onTap: () => Lang.instance.setEn(toEn),
          child: Container(
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? _kLimeCard : _kFieldFill,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: _kNavyDarkText,
                fontSize: 14,
                fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
              ),
            ),
          ),
        ),
      );
    }

    return GlassCard(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          _kCreamTop.withValues(alpha: 0.97),
          _kCreamCard.withValues(alpha: 0.94),
        ],
      ),
      radius: 26,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      borderColor: Colors.white.withValues(alpha: 0.72),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Хэл',
            style: TextStyle(
              color: _kNavyDarkText,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              opt('Монгол', !en, false),
              const SizedBox(width: 10),
              opt('English', en, true),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordCard() {
    return GlassCard(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          _kCreamTop.withValues(alpha: 0.97),
          _kCreamCard.withValues(alpha: 0.94),
        ],
      ),
      radius: 26,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      borderColor: Colors.white.withValues(alpha: 0.72),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Нууц үг солих',
            style: TextStyle(
              color: _kNavyDarkText,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 14),
          _buildLabeledInput(
            label: 'Шинэ нууц үг',
            controller: _newPasswordController,
            obscureText: true,
            hintText: '•••••••••',
          ),
          const SizedBox(height: 14),
          _buildLabeledInput(
            label: 'Нууц үг давтах',
            controller: _confirmPasswordController,
            obscureText: true,
            hintText: '•••••••••',
          ),
          const SizedBox(height: 18),
          Container(
            height: 46,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_kNavyGlow, _kNavyPrimary],
              ),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.25),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: _kNavyPrimary.withValues(alpha: 0.42),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ElevatedButton(
              onPressed: _savingPassword ? null : _updatePassword,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              child: const Text(
                'Шинэчлэх',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabeledInput({
    required String label,
    required TextEditingController controller,
    bool obscureText = false,
    String? hintText,
    TextInputType? keyboardType,
    bool readOnly = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _kNavyDarkText,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 7),
        Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: _kFieldFill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _kNavyDarkText.withValues(alpha: 0.12),
              width: 1,
            ),
          ),
          alignment: Alignment.centerLeft,
          child: TextField(
            controller: controller,
            obscureText: obscureText,
            readOnly: readOnly,
            keyboardType: keyboardType,
            style: const TextStyle(
              color: _kNavyDarkText,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: tr(hintText ?? ""),
              hintStyle: const TextStyle(
                color: _kMutedText,
                fontSize: 13,
                letterSpacing: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLogoutButton() {
    return InkWell(
      onTap: _confirmLogout,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _kCreamCard.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.68),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF040B1A).withValues(alpha: 0.22),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: const Text(
          'Системээс гарах',
          style: TextStyle(
            color: _kCoralAccent,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    final icons = <IconData>[
      Icons.home_rounded,
      Icons.school_outlined,
      Icons.chat_bubble_outline_rounded,
      Icons.favorite_border_rounded,
      Icons.person_outline_rounded,
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 14),
      child: Container(
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: _kNavyPrimary,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.22),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.32),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(icons.length, (index) {
            final selected = index == _navIndex;
            return InkWell(
              onTap: () {
                if (index == 0) {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                } else if (index == 1) {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const LearnPage()),
                  );
                } else if (index == 2) {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const ChatPage()),
                  );
                } else if (index == 3) {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const AnonPage()),
                  );
                } else if (index == 4) {
                  // Одоо байгаа Профайл хуудас
                }
              },
              borderRadius: BorderRadius.circular(999),
              child: NavPop(selected: selected, child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: selected ? _kLimeCard : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icons[index],
                  size: 20,
                  color: selected
                      ? _kNavyDarkText
                      : Colors.white.withValues(alpha: 0.72),
                ),
              )),
            );
          }),
        ),
      ),
    );
  }
}
