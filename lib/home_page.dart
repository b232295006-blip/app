import 'package:flutter/material.dart' hide Text;
import 'anim.dart';
import 'services/streak_service.dart';
import 'streak_card.dart';
import 'i18n.dart';
import 'package:provider/provider.dart';

import 'anon_page.dart';
import 'app_background.dart';
import 'chat_page.dart';
import 'direct_chat_page.dart';
import 'glass_card.dart';
import 'learn_page.dart';
import 'news_page.dart';
import 'profile_page.dart';
import 'screens/attendance_screen.dart';
import 'services/auth_service.dart';
import 'services/course_service.dart';
import 'services/data_service.dart';
import 'services/extra_service.dart';
import 'services/notification_watcher.dart';

const String _kAvatarAsset = 'assets/image/avatar.png';
const String _kStageGifAsset = 'assets/image/avatar_blink.gif';

const Color _kLimeCard = Color(0xFFA7D44B);
const Color _kLimeTop = Color(0xFFBBE364);
const Color _kPeachCard = Color(0xFFFDE8E2);
const Color _kPeachTop = Color(0xFFFFF1EC);
const Color _kCreamCard = Color(0xFFF6EFE2);
const Color _kCreamTop = Color(0xFFFAF5EC);
const Color _kCoralAccent = Color(0xFFFF5A3C);
const Color _kNavyPrimary = Color(0xFF140094);
const Color _kNavyGlow = Color(0xFF2308C4);
const Color _kNavyDarkText = Color(0xFF101828);
const Color _kMutedText = Color(0xFF667085);

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final int _navIndex = 0;

  // Supabase-ээс ирэх утгууд
  String _userName = '';
  int _progressPercent = 0;
  int _deadlineCount = 0;
  int _doneLessons = 0;
  int _totalLessons = 0;
  int _newNewsCount = 0;
  int _completedTopics = 0;
  int _totalTopics = 0;
  int _unread = 0;
  List<Deadline> _deadlines = [];
  String? _error;
  StreakInfo _streak = const StreakInfo(1, 1);

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Өглөөний мэнд';
    if (h < 18) return 'Өдрийн мэнд';
    return 'Оройн мэнд';
  }

  static const _hiMessages = [
    'Сайн уу! Өнөөдөр нэг хичээл хийцгээе 💪',
    'Чи сайн явж байна, үргэлжлүүл! 🔥',
    'Дедлайнаа бүү март ⏰',
    'Нэг алхам бүр чухал ✨',
  ];
  int _hiIndex = 0;

  void _sayHi() {
    showMascotToast(context, _hiMessages[_hiIndex++ % _hiMessages.length]);
  }

  int get _onlineUsersCount => presence.online.length;
  int get _currentXp => _doneLessons;
  int get _targetXp => _totalLessons;
  String get _nextStageHint => _totalLessons == 0
      ? 'Хичээл удахгүй нэмэгдэнэ'
      : '${_totalLessons - _doneLessons} хичээл үлдсэн';

  @override
  void initState() {
    super.initState();
    presence.addListener(_onPresence);
    NotificationWatcher.instance.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    presence.removeListener(_onPresence);
    NotificationWatcher.instance.removeListener(_load);
    super.dispose();
  }

  void _onPresence() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    final p = context.read<AuthService>().profile;
    if (p == null) return;
    try {
      final courses = await CourseService.coursesWithProgress(p.id);
      final deadlines = await DataService.upcomingDeadlines(p.id);
      final stats = await DataService.studentStats();
      final unread = await DataService.unreadCount(p.id);

      var total = 0, done = 0, completed = 0, sumProgress = 0;
      for (final c in courses) {
        final n = (c['lesson_count'] as int?) ?? 0;
        final pr = (c['progress'] as int?) ?? 0;
        total += n;
        done += (n * pr / 100).round();
        sumProgress += pr;
        if (n > 0 && pr >= 100) completed++;
      }
      if (!mounted) return;
      setState(() {
        _userName = p.fullName.split(' ').first;
        _totalTopics = courses.length;
        _completedTopics = completed;
        _totalLessons = total;
        _doneLessons = done;
        _progressPercent = courses.isEmpty
            ? 0
            : (sumProgress / courses.length).round();
        _deadlines = deadlines;
        _deadlineCount = deadlines.length;
        _newNewsCount = stats['announcements'] ?? 0;
        _unread = unread;
        _error = null;
      });
      StreakService.touch(p.id).then((s) {
        if (mounted) setState(() => _streak = s);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _userName = p.fullName.split(' ').first;
        _error = 'Мэдээлэл ачаалж чадсангүй. Доош татаж дахин оролдоно уу.';
      });
    }
  }

  Future<void> _showNotifications() async {
    final p = context.read<AuthService>().profile!;
    List<AppNotification> items = [];
    try {
      items = await DataService.notifications(p.id);
    } catch (_) {}
    if (!mounted) return;
    if (items.isEmpty) {
      _showNotice('Шинэ мэдэгдэл байхгүй байна.');
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _kCreamCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          children: [
            for (final n in items)
              ListTile(
                title: Text(
                  n.title,
                  style: TextStyle(
                    color: _kNavyDarkText,
                    fontWeight: n.read ? FontWeight.w500 : FontWeight.w800,
                  ),
                ),
                subtitle: n.body == null
                    ? null
                    : Text(n.body!, style: const TextStyle(color: _kMutedText)),
                onTap: () => DataService.markRead(n.id),
              ),
          ],
        ),
      ),
    );
    await DataService.markAllRead(p.id);
    _load();
  }

  void _showNotice(String message) {
    showMascotToast(context, message);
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
                        onRefresh: _load,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildTopGreeting(context),
                              const SizedBox(height: 18),
                              _buildStageHeroCard(context),
                              const SizedBox(height: 14),
                              StreakCard(
                                streak: _streak.count,
                                best: _streak.best,
                                badges: badgesFor(
                                  streak: _streak.count,
                                  doneLessons: _doneLessons,
                                  progress: _progressPercent,
                                ),
                              ),
                              const SizedBox(height: 14),
                              _buildTwoStatCards(context),
                              const SizedBox(height: 14),
                              _buildActivityOverviewCard(),
                              const SizedBox(height: 14),
                              _buildQuickActionRow(context),
                              if (_error != null) _buildErrorLine(),
                              if (context
                                      .read<AuthService>()
                                      .profile
                                      ?.isStaff ??
                                  false) ...[
                                const SizedBox(height: 12),
                                _buildStaffRow(context),
                              ],
                              if (_deadlines.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                _buildDeadlines(),
                              ],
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

  Widget _buildTopGreeting(BuildContext context) {
    return Row(
      children: [
        InkWell(
          onTap: () {
            Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const ProfilePage()));
          },
          borderRadius: BorderRadius.circular(999),
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFB8E2C8),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.75),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Builder(
              builder: (context) {
                final url = context.watch<AuthService>().profile?.avatarUrl;
                if (url != null && url.isNotEmpty) {
                  return Image.network(
                    url,
                    key: ValueKey(url),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.person, color: _kNavyDarkText),
                  );
                }
                return Image.asset(
                  _kAvatarAsset,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.person, color: _kNavyDarkText),
                );
              },
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_greeting}, ${context.watch<AuthService>().profile?.fullName.split(' ').first ?? _userName}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Явц: ${_progressPercent}%',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.84),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        InkWell(
          onTap: _showNotifications,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _kCreamCard.withValues(alpha: 0.95),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.72),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  color: _kNavyDarkText,
                  size: 21,
                ),
                if (_unread > 0)
                  Positioned(
                    top: 10,
                    right: 11,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: _kCoralAccent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStageHeroCard(BuildContext context) {
    final double xpRatio = _targetXp <= 0
        ? 0.0
        : (_currentXp / _targetXp).clamp(0.0, 1.0);

    return GlassCard(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          _kLimeTop.withValues(alpha: 0.98),
          _kLimeCard.withValues(alpha: 0.95),
        ],
      ),
      glowColor: _kLimeCard,
      glowOpacity: 0.30,
      glowBlur: 24,
      radius: 28,
      padding: const EdgeInsets.fromLTRB(20, 20, 14, 20),
      borderColor: Colors.white.withValues(alpha: 0.78),
      onTap: () {
        Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const LearnPage()));
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Ахиц',
                      style: const TextStyle(
                        color: _kNavyDarkText,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _kCreamCard.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.65),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        '${_deadlineCount} дедлайн',
                        style: const TextStyle(
                          color: _kNavyDarkText,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${_currentXp} / ${_targetXp} хичээл · ${_nextStageHint}',
                  style: TextStyle(
                    color: _kNavyDarkText.withValues(alpha: 0.85),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (_deadlines.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 14,
                        color: _kNavyDarkText.withValues(alpha: 0.75),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          '${_deadlines.first.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _kNavyDarkText.withValues(alpha: 0.75),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 7,
                    child: AnimatedProgress(
                      value: xpRatio,
                      backgroundColor: _kNavyDarkText.withValues(alpha: 0.14),
                      color: _kNavyPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_kNavyGlow, _kNavyPrimary],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.42),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _kNavyPrimary.withValues(alpha: 0.48),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 112,
            height: 112,
            child: OverflowBox(
              maxWidth: 156,
              maxHeight: 156,
              child: Transform.translate(
                offset: const Offset(4, 0),
                child: GestureDetector(
                onTap: _sayHi,
                child: FloatY(child: SizedBox(
                  width: 150,
                  height: 150,
                  child: Image.asset(
                    _kStageGifAsset,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => Image.asset(
                      _kAvatarAsset,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.smart_toy_rounded,
                        color: _kNavyPrimary,
                        size: 76,
                      ),
                    ),
                  ),
                ))),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTwoStatCards(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: GlassCard(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _kPeachTop.withValues(alpha: 0.97),
                _kPeachCard.withValues(alpha: 0.94),
              ],
            ),
            radius: 26,
            padding: const EdgeInsets.all(16),
            borderColor: Colors.white.withValues(alpha: 0.72),
            onTap: () {
              Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const NewsPage()));
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: _kCoralAccent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.40),
                          width: 1,
                        ),
                      ),
                      child: const Icon(
                        Icons.article_outlined,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Мэдээлэл',
                      style: TextStyle(
                        color: _kNavyDarkText,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  '${_newNewsCount} шинэ',
                  style: const TextStyle(
                    color: _kNavyDarkText,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GlassCard(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _kCreamTop.withValues(alpha: 0.97),
                _kCreamCard.withValues(alpha: 0.94),
              ],
            ),
            radius: 26,
            padding: const EdgeInsets.all(16),
            borderColor: Colors.white.withValues(alpha: 0.72),
            onTap: () {
              Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const LearnPage()));
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: _kLimeCard,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.50),
                          width: 1,
                        ),
                      ),
                      child: const Icon(
                        Icons.track_changes_rounded,
                        color: _kNavyDarkText,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Топаки',
                      style: TextStyle(
                        color: _kNavyDarkText,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  '${_completedTopics} / ${_totalTopics}',
                  style: const TextStyle(
                    color: _kNavyDarkText,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActivityOverviewCard() {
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
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      borderColor: Colors.white.withValues(alpha: 0.72),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text(
                'Идэвхийн үзүүлэлт',
                style: TextStyle(
                  color: _kNavyDarkText,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Icon(Icons.more_horiz_rounded, color: _kMutedText),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _buildMetricPill(
                pillColor: _kCoralAccent,
                title: 'Чат',
                subtitle: '${_onlineUsersCount} онлайн',
              ),
              const SizedBox(width: 10),
              _buildMetricPill(
                pillColor: _kLimeCard,
                title: 'Топаки',
                subtitle: '${_totalLessons} хичээл',
              ),
              const SizedBox(width: 10),
              _buildMetricPill(
                pillColor: _kNavyPrimary,
                title: 'Ахиц',
                subtitle: '${_currentXp} / ${_targetXp}',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricPill({
    required Color pillColor,
    required String title,
    required String subtitle,
  }) {
    return Expanded(
      child: Column(
        children: [
          Container(
            height: 36,
            decoration: BoxDecoration(
              color: pillColor,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.45),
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
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              color: _kNavyDarkText,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              color: _kMutedText,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorLine() => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Text(
      _error!,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.85),
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _buildStaffRow(BuildContext context) {
    return GlassCard(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          _kCreamTop.withValues(alpha: 0.97),
          _kCreamCard.withValues(alpha: 0.94),
        ],
      ),
      radius: 24,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      borderColor: Colors.white.withValues(alpha: 0.72),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => Scaffold(
              appBar: AppBar(title: const Text('Ирц')),
              body: const AttendanceScreen(),
            ),
          ),
        );
      },
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Ирц бүртгэл',
            style: TextStyle(
              color: _kNavyDarkText,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          Icon(Icons.arrow_forward_rounded, color: _kNavyDarkText, size: 18),
        ],
      ),
    );
  }

  Widget _buildDeadlines() {
    return GlassCard(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          _kPeachTop.withValues(alpha: 0.97),
          _kPeachCard.withValues(alpha: 0.94),
        ],
      ),
      radius: 24,
      padding: const EdgeInsets.all(16),
      borderColor: Colors.white.withValues(alpha: 0.72),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ойрын дедлайн',
            style: TextStyle(
              color: _kNavyDarkText,
              fontSize: 14.5,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          for (final d in _deadlines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      d.courseTitle.isEmpty
                          ? d.title
                          : '${d.title} · ${d.courseTitle}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _kNavyDarkText,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${d.dueDate.month.toString().padLeft(2, '0')}-${d.dueDate.day.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      color: d.isOverdue ? _kCoralAccent : _kMutedText,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickActionRow(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: GlassCard(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _kPeachTop.withValues(alpha: 0.97),
                _kPeachCard.withValues(alpha: 0.94),
              ],
            ),
            radius: 24,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            borderColor: Colors.white.withValues(alpha: 0.72),
            onTap: () {
              Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const AnonPage()));
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text(
                  'Crush Box',
                  style: TextStyle(
                    color: _kNavyDarkText,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: _kNavyDarkText,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GlassCard(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _kCreamTop.withValues(alpha: 0.97),
                _kCreamCard.withValues(alpha: 0.94),
              ],
            ),
            radius: 24,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            borderColor: Colors.white.withValues(alpha: 0.72),
            onTap: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const DirectChatPage()));
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text(
                  'Шууд чат',
                  style: TextStyle(
                    color: _kNavyDarkText,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: _kNavyDarkText,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ],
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
              color: Colors.black.withValues(alpha: 0.35),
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
                  // Одоо байгаа Нүүр хуудас
                } else if (index == 1) {
                  Navigator.of(
                    context,
                  ).push(MaterialPageRoute(builder: (_) => const LearnPage()));
                } else if (index == 2) {
                  Navigator.of(
                    context,
                  ).push(MaterialPageRoute(builder: (_) => const ChatPage()));
                } else if (index == 3) {
                  Navigator.of(
                    context,
                  ).push(MaterialPageRoute(builder: (_) => const AnonPage()));
                } else if (index == 4) {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ProfilePage()),
                  );
                }
              },
              borderRadius: BorderRadius.circular(999),
              child: NavPop(selected: selected, child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: selected ? _kLimeCard : Colors.transparent,
                  shape: BoxShape.circle,
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: _kLimeCard.withValues(alpha: 0.45),
                            blurRadius: 12,
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  icons[index],
                  size: 20,
                  color: selected
                      ? _kNavyDarkText
                      : Colors.white.withValues(alpha: 0.75),
                ),
              )),
            );
          }),
        ),
      ),
    );
  }
}
