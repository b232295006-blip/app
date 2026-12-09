import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'package:provider/provider.dart';

import 'app_background.dart';
import 'chat_page.dart';
import 'glass_card.dart';
import 'learn_page.dart';
import 'profile_page.dart';
import 'services/auth_service.dart';
import 'services/extra_service.dart';
import 'widgets.dart' show openUrl;

const Color _kPeachCard = Color(0xFFFDE8E2);
const Color _kCreamCard = Color(0xFFF6EFE2);
const Color _kFieldFill = Color(0xFFECE5D8);
const Color _kCoralAccent = Color(0xFFFF5A3C);
const Color _kCoralGlow = Color(0xFFFF755C);
const Color _kNavyPrimary = Color(0xFF140094);
const Color _kNavyGlow = Color(0xFF2308C4);
const Color _kNavyDarkText = Color(0xFF101828);
const Color _kMutedText = Color(0xFF667085);
const Color _kLimeCard = Color(0xFFA7D44B);

class _AnonPostItem {
  final String category;
  final String timeLabel;
  final String content;
  final String hashtag;
  final Color cardColor;
  final Color badgeColor;
  final Color borderColor;

  const _AnonPostItem({
    required this.category,
    required this.timeLabel,
    required this.content,
    required this.hashtag,
    required this.cardColor,
    required this.badgeColor,
    required this.borderColor,
  });
}

String _timeAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'Дөнгөж сая';
  if (d.inMinutes < 60) return '${d.inMinutes} мин өмнө';
  if (d.inHours < 24) return '${d.inHours} цагийн өмнө';
  if (d.inDays < 7) return '${d.inDays} өдрийн өмнө';
  return '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
}

class AnonPage extends StatefulWidget {
  final int initialTab;

  const AnonPage({super.key, this.initialTab = 0});

  @override
  State<AnonPage> createState() => _AnonPageState();
}

class _AnonPageState extends State<AnonPage> {
  final TextEditingController _messageController = TextEditingController();
  late int _selectedTab;
  final int _navIndex = 3;

  final List<String> _tabs = const ['Crush Box', 'Wish Box', 'Feedback'];

  List<_AnonPostItem> _posts = [];
  bool _loading = true;
  bool _sending = false;
  String? _error;
  String? _feedbackLink;
  final TextEditingController _linkController = TextEditingController();

  bool get _isFeedbackTab => _selectedTab == 2;
  String get _type => _selectedTab == 0 ? 'crush' : 'wish';

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab.clamp(0, _tabs.length - 1);
    _load();
  }

  Future<void> _load() async {
    try {
      if (_isFeedbackTab) {
        _feedbackLink = await Svc.getSetting('feedback_link');
        _linkController.text = _feedbackLink ?? '';
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = null;
        });
        return;
      }
      final isCrush = _selectedTab == 0;
      final rows = await Svc.feedback(_type);
      final posts = rows.map((r) {
        final t = DateTime.tryParse('${r['created_at']}')?.toLocal();
        return _AnonPostItem(
          category: isCrush ? 'Crush Box' : 'Wish Box',
          timeLabel: t == null ? '' : _timeAgo(t),
          content: '${r['content'] ?? ''}',
          hashtag: isCrush ? '#YDP2026' : '#Санал',
          cardColor: isCrush ? _kPeachCard : _kCreamCard,
          badgeColor: isCrush ? const Color(0xFFF6DCD4) : _kPeachCard,
          borderColor: isCrush ? _kCoralAccent : Colors.transparent,
        );
      }).toList();
      if (!mounted) return;
      setState(() {
        _posts = posts;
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

  void _selectTab(int index) {
    setState(() {
      _selectedTab = index;
      _loading = true;
      _posts = [];
    });
    _load();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _linkController.dispose();
    super.dispose();
  }

  void _showNotice(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _submitAnonPost() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) {
      _showNotice('Сэтгэлийн үгээ эхлээд бичээрэй.');
      return;
    }
    if (_sending) return;
    setState(() => _sending = true);
    try {
      await Svc.sendFeedback(_type, text);
      _messageController.clear();
      _showNotice('${_tabs[_selectedTab]} хэсэгт нууцаар илгээгдлээ.');
      await _load();
    } catch (_) {
      _showNotice('Илгээж чадсангүй. Дахин оролдоно уу.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _saveLink() async {
    final v = _linkController.text.trim();
    if (v.isEmpty) return;
    try {
      await Svc.setSetting('feedback_link', v);
      setState(() => _feedbackLink = v);
      _showNotice('Feedback линк хадгалагдлаа.');
    } catch (_) {
      _showNotice('Хадгалж чадсангүй.');
    }
  }

  Future<void> _openLink() async {
    final v = _feedbackLink;
    final uri = v == null ? null : Uri.tryParse(v);
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      _showNotice('Feedback линк буруу байна.');
      return;
    }
    try {
      await openUrl(v!);
    } catch (_) {
      _showNotice('Нээж чадсангүй.');
    }
  }

  Widget _stateText(String t) => Padding(
    padding: const EdgeInsets.only(top: 30),
    child: Text(
      t,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.85),
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _buildFeedbackCard() {
    final staff = context.read<AuthService>().profile?.isStaff ?? false;
    return GlassCard(
      color: _kCreamCard.withValues(alpha: 0.95),
      radius: 26,
      padding: const EdgeInsets.all(18),
      borderColor: Colors.white.withValues(alpha: 0.72),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _feedbackLink == null ? 'Feedback линк тохируулаагүй байна.' : 'Хөтөлбөрийн талаарх санал, сэтгэгдлээ манай форм дээр үлдээгээрэй.',
            style: const TextStyle(
              color: _kNavyDarkText,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
          if (_feedbackLink != null) ...[
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _kNavyPrimary),
              onPressed: _openLink,
              child: const Text('Feedback өгөх'),
            ),
          ],
          if (staff) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: _kFieldFill,
                borderRadius: BorderRadius.circular(16),
              ),
              child: TextField(
                controller: _linkController,
                keyboardType: TextInputType.url,
                style: const TextStyle(color: _kNavyDarkText, fontSize: 13),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  hintText: 'https://docs.google.com/forms/...',
                  hintStyle: TextStyle(color: _kMutedText, fontSize: 12.5),
                ),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: _saveLink,
              child: const Text('Линк хадгалах'),
            ),
          ],
        ],
      ),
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
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildTopHeader(),
                              const SizedBox(height: 16),
                              _buildCategoryTabs(),
                              const SizedBox(height: 16),
                              if (_isFeedbackTab)
                                _loading
                                    ? _stateText('Ачаалж байна...')
                                    : _buildFeedbackCard()
                              else ...[
                                _buildComposerCard(),
                                const SizedBox(height: 14),
                                if (_loading)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 30),
                                    child: Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  )
                                else if (_error != null)
                                  _stateText(_error!)
                                else if (_posts.isEmpty)
                                  _stateText('Одоогоор бичлэг алга.'),
                                ...List.generate(_posts.length, (index) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _AnonPostCard(item: _posts[index]),
                                  );
                                }),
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

  Widget _buildTopHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Text(
          'Нууцаар',
          style: TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.4,
            height: 1.05,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
          decoration: BoxDecoration(
            color: _kCreamCard.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(999),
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
          child: const Text(
            '100% Нууц',
            style: TextStyle(
              color: _kNavyDarkText,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryTabs() {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _kCreamCard.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.72),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF040B1A).withValues(alpha: 0.22),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final int count = _tabs.length;
          final double tabWidth = constraints.maxWidth / count;
          final double targetLeft = _selectedTab * tabWidth;

          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                left: targetLeft,
                top: 0,
                bottom: 0,
                width: tabWidth,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_kCoralGlow, _kCoralAccent],
                    ),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.30),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _kCoralAccent.withValues(alpha: 0.44),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: List.generate(count, (index) {
                  final selected = index == _selectedTab;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _selectTab(index),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          style: TextStyle(
                            color: selected ? Colors.white : _kMutedText,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                          child: Text(
                            _tabs[index],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildComposerCard() {
    return GlassCard(
      color: _kCreamCard.withValues(alpha: 0.95),
      radius: 26,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      borderColor: Colors.white.withValues(alpha: 0.72),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 100,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            decoration: BoxDecoration(
              color: _kFieldFill,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: _kNavyDarkText.withValues(alpha: 0.12),
                width: 1,
              ),
            ),
            child: TextField(
              controller: _messageController,
              maxLines: 4,
              style: const TextStyle(
                color: _kNavyDarkText,
                fontSize: 13,
                height: 1.38,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: tr('Сэтгэлийн үгээ нэрээ нууцлан бичээрэй...'),
                hintStyle: TextStyle(
                  color: _kMutedText,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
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
              onPressed: _submitAnonPost,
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
                'Нууцаар илгээх',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.1,
                ),
              ),
            ),
          ),
        ],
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
                  // Одоо байгаа Нууцаар хуудас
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

class _AnonPostCard extends StatelessWidget {
  final _AnonPostItem item;

  const _AnonPostCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final Color effectiveBorder = item.borderColor == Colors.transparent
        ? Colors.white.withValues(alpha: 0.68)
        : item.borderColor.withValues(alpha: 0.75);

    return GlassCard(
      color: item.cardColor.withValues(alpha: 0.94),
      radius: 26,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      borderColor: effectiveBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: item.badgeColor,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _kNavyDarkText.withValues(alpha: 0.08),
                    width: 1,
                  ),
                ),
                child: Text(
                  item.category,
                  style: const TextStyle(
                    color: _kNavyDarkText,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                item.timeLabel,
                style: const TextStyle(
                  color: _kMutedText,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            item.content,
            style: const TextStyle(
              color: _kNavyDarkText,
              fontSize: 14,
              height: 1.44,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              item.hashtag,
              style: const TextStyle(
                color: _kMutedText,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
