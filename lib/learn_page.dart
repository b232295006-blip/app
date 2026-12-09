import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'package:provider/provider.dart';

import 'add_content_page.dart';
import 'anon_page.dart';
import 'app_background.dart';
import 'chat_page.dart';
import 'glass_card.dart';
import 'profile_page.dart';
import 'screens/course_screen.dart';
import 'search_field.dart';
import 'services/auth_service.dart';
import 'services/course_service.dart';
import 'services/data_service.dart';
import 'services/extra_service.dart';
import 'widgets.dart' show openUrl;

const String _kAvatarAsset = 'assets/image/avatar.png';

const Color _kLimeCard = Color(0xFFA7D44B);
const Color _kPeachCard = Color(0xFFFDE8E2);
const Color _kCreamCard = Color(0xFFF6EFE2);
const Color _kCoralAccent = Color(0xFFFF5A3C);
const Color _kNavyPrimary = Color(0xFF140094);
const Color _kNavyGlow = Color(0xFF2308C4);
const Color _kNavyDeepHeader = Color(0xFF13028E);
const Color _kNavyDarkText = Color(0xFF101828);
const Color _kMutedText = Color(0xFF667085);

class _LearnTopicItem {
  final String id;
  final String statusLabel;
  final String xpLabel;
  final String title;
  final String subtitle;
  final double progress;
  final int extraCount;
  final Color cardColor;
  final bool darkText;

  const _LearnTopicItem({
    required this.id,
    required this.statusLabel,
    required this.xpLabel,
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.extraCount,
    required this.cardColor,
    this.darkText = false,
  });
}

class _LearnMaterialItem {
  final String id;
  final String url;
  final String tag;
  final String durationLabel;
  final String title;
  final String summary;
  final Color cardColor;

  const _LearnMaterialItem({
    required this.id,
    required this.url,
    required this.tag,
    required this.durationLabel,
    required this.title,
    required this.summary,
    required this.cardColor,
  });
}

class LearnPage extends StatefulWidget {
  final int initialTab; // 0: Топаки, 1: Материал

  const LearnPage({super.key, this.initialTab = 0});

  @override
  State<LearnPage> createState() => _LearnPageState();
}

class _LearnPageState extends State<LearnPage> {
  late int _selectedTab = widget.initialTab.clamp(0, 1);
  final int _navIndex = 1;

  List<_LearnTopicItem> _topics = [];
  List<_LearnMaterialItem> _materials = [];
  bool _loading = true;
  String? _error;
  String _query = '';
  int _doneLessons = 0;
  int _totalLessons = 0;

  List<_LearnTopicItem> get _shownTopics {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _topics;
    return _topics
        .where(
          (t) =>
              t.title.toLowerCase().contains(q) ||
              t.subtitle.toLowerCase().contains(q),
        )
        .toList();
  }

  List<_LearnMaterialItem> get _shownMaterials {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _materials;
    return _materials
        .where(
          (m) =>
              m.title.toLowerCase().contains(q) ||
              m.tag.toLowerCase().contains(q),
        )
        .toList();
  }

  bool get _isStaff => context.read<AuthService>().profile?.isStaff ?? false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final me = context.read<AuthService>().profile;
    if (me == null) return;
    try {
      final courses = await CourseService.coursesWithProgress(me.id);
      final res = await Svc.resources('all');
      var students = 0;
      try {
        students = (await DataService.faciStats())['students'] ?? 0;
      } catch (_) {}

      var total = 0, done = 0;
      final topics = <_LearnTopicItem>[];
      for (final c in courses) {
        final n = (c['lesson_count'] as int?) ?? 0;
        final pr = (c['progress'] as int?) ?? 0;
        total += n;
        done += (n * pr / 100).round();
        final finished = n > 0 && pr >= 100;
        topics.add(
          _LearnTopicItem(
            id: '${c['id']}',
            statusLabel: finished
                ? 'Дууссан · 100%'
                : (pr > 0 ? 'Идэвхтэй · $pr%' : 'Шинэ · 0%'),
            xpLabel: '$n хичээл',
            title: '${c['title'] ?? ''}',
            subtitle: '${c['description'] ?? ''}',
            progress: pr / 100,
            extraCount: students,
            cardColor: finished ? _kLimeCard : _kNavyPrimary,
            darkText: finished,
          ),
        );
      }

      const tags = {'document': 'Документ', 'video': 'Видео', 'link': 'Линк'};
      final mats = <_LearnMaterialItem>[];
      for (var i = 0; i < res.length; i++) {
        final r = res[i];
        final created = DateTime.tryParse('${r['created_at']}')?.toLocal();
        mats.add(
          _LearnMaterialItem(
            id: '${r['id']}',
            url: '${r['file_url'] ?? ''}',
            tag: tags[r['category']] ?? '${r['category'] ?? 'Материал'}',
            durationLabel: created == null
                ? ''
                : '${created.year}-${created.month.toString().padLeft(2, '0')}-${created.day.toString().padLeft(2, '0')}',
            title: '${r['title'] ?? ''}',
            summary: '${r['file_url'] ?? ''}',
            cardColor: i.isEven ? _kCreamCard : _kPeachCard,
          ),
        );
      }
      if (!mounted) return;
      setState(() {
        _topics = topics;
        _materials = mats;
        _totalLessons = total;
        _doneLessons = done;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Ачаалж чадсангүй. Доош татаж дахин оролдоно уу.';
      });
    }
  }

  Future<void> _createCourse() async {
    final t = TextEditingController(), d = TextEditingController();
    PlatformFile? cover;
    var busy = false;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Шинэ топак'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: t,
                  decoration: InputDecoration(labelText: tr('Нэр')),
                ),
                TextField(
                  controller: d,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: tr('Тайлбар (заавал биш)'),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.image_outlined),
                  label: Text(cover?.name ?? 'Нүүр зураг сонгох'),
                  onPressed: () async {
                    final r = await FilePicker.platform.pickFiles(
                      type: FileType.image,
                      withData: true,
                    );
                    if (r != null) set(() => cover = r.files.first);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Болих'),
            ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (t.text.trim().isEmpty) return;
                      set(() => busy = true);
                      try {
                        String? url;
                        if (cover != null) {
                          url = await CourseService.upload(
                            'course-files',
                            'covers/${DateTime.now().millisecondsSinceEpoch}.${cover!.extension ?? 'jpg'}',
                            cover!,
                          );
                        }
                        await CourseService.createCourse(
                          t.text.trim(),
                          d.text.trim().isEmpty ? null : d.text.trim(),
                          url,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                      } catch (e) {
                        set(() => busy = false);
                        if (mounted) _showNotice('Алдаа: $e');
                      }
                    },
              child: Text(busy ? '...' : 'Үүсгэх'),
            ),
          ],
        ),
      ),
    );
    _load();
  }

  Future<void> _confirmDelete(
    String what,
    Future<void> Function() action,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Устгах уу?'),
        content: Text(what),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Болих'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Устгах'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await action();
    } catch (_) {
      if (mounted) _showNotice('Устгаж чадсангүй.');
    }
    _load();
  }

  void _openMaterial(_LearnMaterialItem item) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _kCreamCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (c) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.tag,
              style: const TextStyle(
                color: _kNavyPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.title,
              style: const TextStyle(
                color: _kNavyDarkText,
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.url,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _kMutedText, fontSize: 12.5),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: _kNavyPrimary),
                onPressed: () async {
                  final uri = Uri.tryParse(item.url);
                  if (uri == null ||
                      !(uri.scheme == 'http' || uri.scheme == 'https')) {
                    _showNotice('Холбоос буруу байна.');
                    return;
                  }
                  try {
                    await openUrl(item.url);
                  } catch (_) {
                    _showNotice('Нээж чадсангүй.');
                  }
                },
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('Нээх'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showNotice(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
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
                        onRefresh: _load,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildTopBanner(),
                              const SizedBox(height: 16),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                ),
                                child: YdpSearchField(
                                  hint: _selectedTab == 0
                                      ? 'Топак хайх...'
                                      : 'Материал хайх...',
                                  onChanged: (v) => setState(() => _query = v),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                ),
                                child: _selectedTab == 0
                                    ? _buildTopicsList()
                                    : _buildMaterialsList(),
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

  Widget _buildTopBanner() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _kNavyGlow.withValues(alpha: 0.92),
            _kNavyDeepHeader.withValues(alpha: 0.96),
          ],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withValues(alpha: 0.24),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF040B1A).withValues(alpha: 0.30),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Сурах',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '$_doneLessons / $_totalLessons хичээл · ${context.read<AuthService>().profile?.stage ?? 'Stage 1'}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.82),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const _GraduationCapBadge(),
                  Builder(
                    builder: (context) {
                      if (!_isStaff) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: InkWell(
                          onTap: () async {
                            if (_selectedTab == 0) {
                              await _createCourse();
                              return;
                            }
                            final created = await Navigator.of(context)
                                .push<bool>(
                                  MaterialPageRoute(
                                    builder: (_) => const AddContentPage(
                                      initialTypeIndex: 1,
                                    ),
                                  ),
                                );
                            if (created == true && mounted) {
                              _showNotice('Шинэ материал нэмэгдлээ.');
                              _load();
                            }
                          },
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: _kLimeCard,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.55),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _kLimeCard.withValues(alpha: 0.35),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.add_rounded,
                                  size: 15,
                                  color: _kNavyDarkText,
                                ),
                                SizedBox(width: 2),
                                Text(
                                  'Нэмэх',
                                  style: TextStyle(
                                    color: _kNavyDarkText,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          _SlidingSegmentPill(
            selectedIndex: _selectedTab,
            leftLabel: 'Топаки (${_topics.length})',
            rightLabel: 'Материал',
            onChanged: (index) => setState(() => _selectedTab = index),
          ),
        ],
      ),
    );
  }

  Widget _stateText(String t) => Padding(
    padding: const EdgeInsets.only(top: 40),
    child: Text(
      t,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.85),
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _buildTopicsList() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.only(top: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) return _stateText(_error!);
    final topics = _shownTopics;
    if (topics.isEmpty) {
      return _stateText(
        _query.isEmpty ? 'Одоогоор топак алга.' : 'Илэрц олдсонгүй.',
      );
    }
    return Column(
      children: List.generate(topics.length, (index) {
        final topic = topics[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _TopicCard(
            item: topic,
            onTap: () async {
              await Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => CourseScreen(topic.id)));
              _load();
            },
            onLongPress: _isStaff
                ? () => _confirmDelete(
                    topic.title,
                    () => CourseService.deleteCourse(topic.id),
                  )
                : null,
          ),
        );
      }),
    );
  }

  Widget _buildMaterialsList() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.only(top: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) return _stateText(_error!);
    final materials = _shownMaterials;
    if (materials.isEmpty) {
      return _stateText(
        _query.isEmpty ? 'Одоогоор материал алга.' : 'Илэрц олдсонгүй.',
      );
    }
    return Column(
      children: List.generate(materials.length, (index) {
        final item = materials[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: GestureDetector(
            onLongPress: _isStaff
                ? () => _confirmDelete(
                    item.title,
                    () => Svc.deleteResource(item.id),
                  )
                : null,
            child: GlassCard(
              onTap: () => _openMaterial(item),
              color: item.cardColor.withValues(alpha: 0.95),
              radius: 26,
              padding: const EdgeInsets.all(18),
              borderColor: Colors.white.withValues(alpha: 0.68),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _kNavyPrimary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          item.tag,
                          style: const TextStyle(
                            color: _kNavyPrimary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        item.durationLabel,
                        style: const TextStyle(
                          color: _kMutedText,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    item.title,
                    style: const TextStyle(
                      color: _kNavyDarkText,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _kNavyDarkText.withValues(alpha: 0.76),
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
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
                  // Одоо байгаа Сурах хуудас
                } else if (index == 2) {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const ChatPage()),
                  );
                } else if (index == 3) {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const AnonPage()),
                  );
                } else if (index == 4) {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const ProfilePage()),
                  );
                }
              },
              borderRadius: BorderRadius.circular(999),
              child: Container(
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
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _SlidingSegmentPill extends StatelessWidget {
  final int selectedIndex;
  final String leftLabel;
  final String rightLabel;
  final ValueChanged<int> onChanged;

  const _SlidingSegmentPill({
    required this.selectedIndex,
    required this.leftLabel,
    required this.rightLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 42,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.22),
          width: 1,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double halfWidth = constraints.maxWidth / 2;
          return Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                alignment: selectedIndex == 0
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: Container(
                  width: halfWidth,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: _kCreamCard,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF040B1A).withValues(alpha: 0.24),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(0),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 180),
                          style: TextStyle(
                            color: selectedIndex == 0
                                ? _kNavyDarkText
                                : Colors.white.withValues(alpha: 0.86),
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                          child: Text(leftLabel),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(1),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 180),
                          style: TextStyle(
                            color: selectedIndex == 1
                                ? _kNavyDarkText
                                : Colors.white.withValues(alpha: 0.86),
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                          child: Text(rightLabel),
                        ),
                      ),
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

class _TopicCard extends StatelessWidget {
  final _LearnTopicItem item;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _TopicCard({required this.item, required this.onTap, this.onLongPress});

  @override
  Widget build(BuildContext context) {
    final titleColor = item.darkText ? _kNavyDarkText : Colors.white;
    final subtitleColor = item.darkText
        ? _kNavyDarkText.withValues(alpha: 0.78)
        : Colors.white.withValues(alpha: 0.80);
    final badgeBg = item.darkText
        ? Colors.black.withValues(alpha: 0.14)
        : _kLimeCard;
    final xpColor = item.darkText ? _kNavyDarkText : _kCoralAccent;
    final trackBg = item.darkText
        ? _kNavyDarkText.withValues(alpha: 0.14)
        : Colors.white.withValues(alpha: 0.18);
    final fillBg = item.darkText ? _kNavyPrimary : _kLimeCard;
    final arrowCircleColor = item.darkText ? _kCreamCard : _kPeachCard;
    final arrowBorderColor = item.darkText ? _kNavyPrimary : _kCoralAccent;

    return GestureDetector(
      onLongPress: onLongPress,
      child: GlassCard(
        onTap: onTap,
        color: item.cardColor.withValues(alpha: 0.95),
        radius: 26,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        borderColor: Colors.white.withValues(alpha: 0.58),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    item.statusLabel,
                    style: const TextStyle(
                      color: _kNavyDarkText,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: item.darkText
                        ? Colors.white.withValues(alpha: 0.45)
                        : Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    item.xpLabel,
                    style: TextStyle(
                      color: xpColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              item.title,
              style: TextStyle(
                color: titleColor,
                fontSize: 19,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              item.subtitle,
              style: TextStyle(
                color: subtitleColor,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: 6,
                child: LinearProgressIndicator(
                  value: item.progress.clamp(0.0, 1.0),
                  backgroundColor: trackBg,
                  valueColor: AlwaysStoppedAnimation<Color>(fillBg),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 62,
                      height: 24,
                      child: Stack(
                        children: List.generate(3, (i) {
                          return Positioned(
                            left: i * 17.0,
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _kCreamCard,
                                border: Border.all(
                                  color: item.cardColor,
                                  width: 1.5,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Image.asset(
                                _kAvatarAsset,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const Icon(
                                  Icons.person,
                                  size: 14,
                                  color: _kNavyDarkText,
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '+${item.extraCount}',
                      style: TextStyle(
                        color: subtitleColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: arrowCircleColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: arrowBorderColor, width: 1.5),
                  ),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    color: _kNavyDarkText,
                    size: 18,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GraduationCapBadge extends StatelessWidget {
  const _GraduationCapBadge();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            bottom: 4,
            child: Container(
              width: 28,
              height: 14,
              decoration: BoxDecoration(
                color: _kCreamCard,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ),
          Positioned(
            top: 4,
            child: Transform.rotate(
              angle: -0.18,
              child: Container(
                width: 48,
                height: 18,
                decoration: BoxDecoration(
                  color: _kLimeCard,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
