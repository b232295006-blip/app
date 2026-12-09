import 'package:flutter/material.dart' hide Text;
import 'anim.dart';
import 'i18n.dart';
import 'package:provider/provider.dart';

import 'add_content_page.dart';
import 'anon_page.dart';
import 'app_background.dart';
import 'chat_page.dart';
import 'glass_card.dart';
import 'learn_page.dart';
import 'profile_page.dart';
import 'search_field.dart';
import 'services/auth_service.dart';
import 'services/data_service.dart';

const Color _kLimeCard = Color(0xFFA7D44B);
const Color _kPeachCard = Color(0xFFFDE8E2);
const Color _kCreamCard = Color(0xFFF6EFE2);
const Color _kNavyPrimary = Color(0xFF140094);
const Color _kNavyDarkText = Color(0xFF101828);
const Color _kMutedText = Color(0xFF667085);

class _NewsItem {
  final String id;
  final String category;
  final String timeLabel;
  final String title;
  final String summary;
  final Color cardColor;
  final bool darkText;

  const _NewsItem({
    required this.id,
    required this.category,
    required this.timeLabel,
    required this.title,
    required this.summary,
    required this.cardColor,
    this.darkText = true,
  });

  static const _labels = {
    'general': 'Ерөнхий',
    'urgent': 'Яаралтай',
    'event': 'Үйл явдал',
    'schedule': 'Хуваарь',
  };

  factory _NewsItem.fromRow(Map<String, dynamic> r) {
    final cat = (r['category'] ?? 'general') as String;
    final created = DateTime.tryParse('${r['created_at']}')?.toLocal();
    Color color;
    var dark = true;
    switch (cat) {
      case 'urgent':
        color = _kNavyPrimary;
        dark = false;
        break;
      case 'event':
        color = _kLimeCard;
        break;
      case 'schedule':
        color = _kPeachCard;
        break;
      default:
        color = _kCreamCard;
    }
    return _NewsItem(
      id: '${r['id']}',
      category: _labels[cat] ?? cat,
      timeLabel: created == null ? '' : _timeAgo(created),
      title: '${r['title'] ?? ''}',
      summary: '${r['content'] ?? ''}',
      cardColor: color,
      darkText: dark,
    );
  }
}

String _timeAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'Дөнгөж сая';
  if (d.inMinutes < 60) return '${d.inMinutes} мин өмнө';
  if (d.inHours < 24) return '${d.inHours} цагийн өмнө';
  if (d.inDays < 7) return '${d.inDays} өдрийн өмнө';
  return '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
}

class NewsPage extends StatefulWidget {
  const NewsPage({super.key});

  @override
  State<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage> {
  int _selectedFilter = 0;
  final int _navIndex = 0;

  final List<String> _filters = const [
    'Бүгд',
    'Ерөнхий',
    'Яаралтай',
    'Үйл явдал',
  ];

  List<_NewsItem> _allNews = [];
  bool _loading = true;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await DataService.announcements(100);
      if (!mounted) return;
      setState(() {
        _allNews = rows.map(_NewsItem.fromRow).toList();
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Мэдээлэл ачаалж чадсангүй. Доош татаж дахин оролдоно уу.';
      });
    }
  }

  Future<void> _add() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const AddContentPage()));
    _load();
  }

  Future<void> _delete(_NewsItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Устгах уу?'),
        content: Text(item.title.replaceAll('\n', ' ')),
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
      await DataService.deleteAnnouncement(item.id);
    } catch (_) {
      if (!mounted) return;
      showMascotToast(context, 'Устгаж чадсангүй.');
    }
    _load();
  }

  List<_NewsItem> get _filteredNews {
    final activeFilter = _filters[_selectedFilter];
    final q = _query.trim().toLowerCase();
    return _allNews.where((item) {
      if (activeFilter != 'Бүгд' && item.category != activeFilter) return false;
      if (q.isEmpty) return true;
      return item.title.toLowerCase().contains(q) ||
          item.summary.toLowerCase().contains(q);
    }).toList();
  }

  void _openNewsDetail(_NewsItem item) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _kCreamCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
                      color: _kNavyPrimary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      item.category,
                      style: const TextStyle(
                        color: _kNavyPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    item.timeLabel,
                    style: const TextStyle(
                      color: _kMutedText,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                item.title.replaceAll('\n', ' '),
                style: const TextStyle(
                  color: _kNavyDarkText,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                item.summary.replaceAll('\n', ' '),
                style: const TextStyle(
                  color: _kNavyDarkText,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredNews;
    final isStaff = context.read<AuthService>().profile?.isStaff ?? false;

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
                    child: RefreshIndicator(
                      onRefresh: _load,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildHeader(context),
                            const SizedBox(height: 16),
                            YdpSearchField(
                              hint: 'Мэдээ хайх...',
                              onChanged: (v) => setState(() => _query = v),
                            ),
                            const SizedBox(height: 12),
                            _buildFilterChips(),
                            const SizedBox(height: 16),
                            if (_loading)
                              const SkeletonList()
                            else if (_error != null)
                              _stateText(_error!)
                            else if (items.isEmpty)
                              _stateText('Мэдээлэл алга.')
                            else
                              ...List.generate(items.length, (index) {
                                final item = items[index];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _NewsCard(
                                    item: item,
                                    onTap: () => _openNewsDetail(item),
                                    onLongPress: isStaff
                                        ? () => _delete(item)
                                        : null,
                                  ),
                                );
                              }),
                          ],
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

  Widget _stateText(String t) => EmptyState(t);

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        InkWell(
          onTap: () => Navigator.of(context).pop(),
          borderRadius: BorderRadius.circular(999),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _kCreamCard.withValues(alpha: 0.95),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.65),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF040B1A).withValues(alpha: 0.22),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.arrow_back_rounded,
              color: _kNavyDarkText,
              size: 19,
            ),
          ),
        ),
        const SizedBox(width: 12),
        const Text(
          'Мэдээлэл',
          style: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.3,
          ),
        ),
        const Spacer(),
        if (context.read<AuthService>().profile?.isStaff ?? false)
          InkWell(
            onTap: _add,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _kLimeCard,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.65),
                  width: 1,
                ),
              ),
              child: const Icon(
                Icons.add_rounded,
                color: _kNavyDarkText,
                size: 22,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFilterChips() {
    return Row(
      children: List.generate(_filters.length, (index) {
        final selected = index == _selectedFilter;
        final isLast = index == _filters.length - 1;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: isLast ? 0 : 7),
            child: InkWell(
              onTap: () => setState(() => _selectedFilter = index),
              borderRadius: BorderRadius.circular(999),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                height: 36,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: selected
                      ? _kNavyPrimary
                      : _kCreamCard.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.30)
                        : Colors.white.withValues(alpha: 0.65),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF040B1A).withValues(alpha: 0.18),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _filters[index],
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      color: selected ? Colors.white : _kNavyDarkText,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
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
                  Navigator.of(context).pushReplacement(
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

class _NewsCard extends StatelessWidget {
  final _NewsItem item;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _NewsCard({required this.item, required this.onTap, this.onLongPress});

  @override
  Widget build(BuildContext context) {
    final primaryColor = item.darkText ? _kNavyDarkText : Colors.white;
    final secondaryColor = item.darkText
        ? _kNavyDarkText.withValues(alpha: 0.72)
        : Colors.white.withValues(alpha: 0.78);
    final metaColor = item.darkText
        ? _kNavyDarkText.withValues(alpha: 0.65)
        : Colors.white.withValues(alpha: 0.72);

    return GestureDetector(
      onLongPress: onLongPress,
      child: GlassCard(
        onTap: onTap,
        color: item.cardColor.withValues(alpha: 0.94),
        radius: 26,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        borderColor: Colors.white.withValues(alpha: 0.55),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _CategoryPill(item.category),
                Text(
                  item.timeLabel,
                  style: TextStyle(
                    color: metaColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              item.title,
              style: TextStyle(
                color: primaryColor,
                fontSize: 18.5,
                fontWeight: FontWeight.w900,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.summary,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: secondaryColor,
                fontSize: 12.5,
                height: 1.38,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _CategoryPill extends StatelessWidget {
  const _CategoryPill(this.category);
  final String category;

  (Color, IconData) get _style {
    switch (category) {
      case 'Яаралтай':
        return (const Color(0xFFFF5A3C), Icons.priority_high_rounded);
      case 'Үйл явдал':
        return (const Color(0xFF5E8F00), Icons.celebration_rounded);
      case 'Хуваарь':
        return (const Color(0xFF2308C4), Icons.event_note_rounded);
      case 'Документ':
        return (const Color(0xFF0F766E), Icons.description_rounded);
      case 'Видео':
        return (const Color(0xFFB4236C), Icons.play_circle_rounded);
      case 'Линк':
        return (const Color(0xFF5B3CFF), Icons.link_rounded);
      default:
        return (const Color(0xFF140094), Icons.campaign_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (color, icon) = _style;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            category,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
