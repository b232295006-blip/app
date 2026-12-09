import 'package:flutter/material.dart' hide Text;
import 'anim.dart';
import 'i18n.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'anon_page.dart';
import 'direct_chat_page.dart';
import 'learn_page.dart';
import 'profile_page.dart';
import 'services/auth_service.dart';
import 'services/extra_service.dart';

const String _kAvatarAsset = 'assets/image/avatar.png';

const Color _kBgTop = Color(0xFF284374);
const Color _kBgMid = Color(0xFF112447);
const Color _kBgBottom = Color(0xFF071124);

const Color _kLimeCard = Color(0xFFA7D44B);
const Color _kCreamCard = Color(0xFFF6EFE2);
const Color _kNavyPrimary = Color(0xFF140094);
const Color _kDarkBlueBox = Color(0xFF0A1936);
const Color _kDarkBlueBorder = Color(0xFF24427A);
const Color _kChatZoneBg = Color(0xFF0B1C3D);
const Color _kChatZoneBorder = Color(0xFF2B4C85);
const Color _kNavyDarkText = Color(0xFF101828);
const Color _kMutedText = Color(0xFF667085);

class _OnlineMember {
  final String name;
  final String role;

  const _OnlineMember({required this.name, required this.role});
}

class _ChatMessage {
  final String senderName;
  final String? roleTag;
  final String text;
  final String timeLabel;
  final bool isMe;

  const _ChatMessage({
    required this.senderName,
    this.roleTag,
    required this.text,
    required this.timeLabel,
    required this.isMe,
  });
}

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final int _navIndex = 2;
  int? _selectedMemberIndex;

  List<_OnlineMember> _members = [];
  List<_ChatMessage> _messages = [];
  Map<String, Map<String, dynamic>> _users = {};
  bool _loading = true;
  bool _sending = false;
  String? _error;
  RealtimeChannel? _channel;

  String get _myId => context.read<AuthService>().profile!.id;

  static String _roleLabel(String? r) =>
      r == 'admin' ? 'Админ' : (r == 'faci' ? 'Фаси' : 'Сурагч');

  @override
  void initState() {
    super.initState();
    presence.addListener(_rebuildMembers);
    _channel = Svc.listen('messages', _loadMessages);
    _init();
  }

  Future<void> _init() async {
    try {
      final others = await Svc.otherUsers();
      _users = {for (final u in others) u['id'] as String: u};
    } catch (_) {}
    _rebuildMembers();
    await _loadMessages();
  }

  void _rebuildMembers() {
    if (!mounted) return;
    final me = context.read<AuthService>().profile!;
    final list = <_OnlineMember>[
      _OnlineMember(
        name: me.fullName.split(' ').first,
        role: _roleLabel(me.role),
      ),
    ];
    for (final id in presence.online) {
      final u = _users[id];
      if (u == null) continue;
      list.add(
        _OnlineMember(
          name: '${u['full_name'] ?? ''}'.split(' ').first,
          role: _roleLabel(u['role'] as String?),
        ),
      );
    }
    setState(() => _members = list.take(4).toList());
  }

  String _hhmm(String? iso) {
    final t = DateTime.tryParse(iso ?? '')?.toLocal();
    if (t == null) return '';
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _loadMessages() async {
    try {
      final rows = await Svc.messages(null); // шинэ нь эхэнд
      final me = _myId;
      final list = rows.reversed.map((r) {
        final prof = r['profiles'] as Map<String, dynamic>?;
        final uid = r['user_id'] as String?;
        final role = prof?['role'] as String?;
        return _ChatMessage(
          senderName: '${prof?['full_name'] ?? 'Хэрэглэгч'}',
          roleTag: (role == 'faci' || role == 'admin')
              ? _roleLabel(role)
              : null,
          text: '${r['content'] ?? ''}',
          timeLabel: _hhmm(r['created_at'] as String?),
          isMe: uid == me,
        );
      }).toList();
      if (!mounted) return;
      setState(() {
        _messages = list;
        _loading = false;
        _error = null;
      });
      Svc.markChatRead('general').catchError((_) {});
      _scrollToEnd();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Зурвас ачаалж чадсангүй.';
      });
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 90,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    presence.removeListener(_rebuildMembers);
    Svc.unlisten(_channel);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _showNotice(String message) {
    showMascotToast(context, message);
  }

  Future<void> _sendMessage() async {
    final raw = _messageController.text.trim();
    if (raw.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await Svc.sendMessage(raw, null, null);
      _messageController.clear();
      await _loadMessages();
    } catch (_) {
      if (mounted) _showNotice('Илгээж чадсангүй. Дахин оролдоно уу.');
    } finally {
      if (mounted) setState(() => _sending = false);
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
        child: Stack(
          fit: StackFit.expand,
          children: [
            const GlowBlobs(),
            SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                    child: _buildTopBar(context),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              const Color(0xFF16316A).withValues(alpha: 0.78),
                              _kChatZoneBg.withValues(alpha: 0.80),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: _kChatZoneBorder,
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.25),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                              child: _buildOnlineMembersRow(),
                            ),
                            Expanded(
                              child: SingleChildScrollView(
                                controller: _scrollController,
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  4,
                                  12,
                                  10,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Center(child: _buildDatePill('Өнөөдөр')),
                                    const SizedBox(height: 12),
                                    if (_loading)
                                      const Padding(
                                        padding: EdgeInsets.only(top: 30),
                                        child: Center(
                                          child: CircularProgressIndicator(),
                                        ),
                                      )
                                    else if (_error != null)
                                      _statusText(_error!)
                                    else if (_messages.isEmpty)
                                      _statusText(
                                        'Зурвас алга. Эхний зурвасаа бичээрэй!',
                                      ),
                                    ...List.generate(_messages.length, (index) {
                                      final msg = _messages[index];
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 12,
                                        ),
                                        child: _MessageBubble(message: msg),
                                      );
                                    }),
                                  ],
                                ),
                              ),
                            ),
                            _buildComposerBar(),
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
          ],
        ),
      ),
    );
  }

  Widget _statusText(String t) => Padding(
    padding: const EdgeInsets.only(top: 24),
    child: Text(
      t,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.75),
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _buildTopBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
      decoration: BoxDecoration(
        color: _kDarkBlueBox,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _kLimeCard.withValues(alpha: 0.75),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.24),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.of(context).pop(),
            borderRadius: BorderRadius.circular(999),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _kCreamCard,
              border: Border.all(color: _kLimeCard, width: 1.5),
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.asset(
              _kAvatarAsset,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Icon(
                Icons.groups_rounded,
                color: _kNavyDarkText,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Group Chat',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: _kLimeCard,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Чатны хэсэг · ${_members.length} онлайн',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _kLimeCard.withValues(alpha: 0.95),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const DirectChatPage()));
            },
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 11),
              decoration: BoxDecoration(
                color: _kNavyPrimary,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.18),
                  width: 1,
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Шууд чат',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(width: 4),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 14,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOnlineMembersRow() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: _kDarkBlueBox,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kDarkBlueBorder, width: 1.2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(_members.length, (index) {
          final member = _members[index];
          final isSelected = _selectedMemberIndex == index;
          return Expanded(
            child: InkWell(
              onTap: () {
                setState(() {
                  _selectedMemberIndex = isSelected ? null : index;
                });
                _showNotice('${member.name} (${member.role}) · Онлайн');
              },
              borderRadius: BorderRadius.circular(14),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      width: 50,
                      height: 50,
                      child: Stack(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _kCreamCard,
                              border: Border.all(
                                color: isSelected
                                    ? _kLimeCard
                                    : _kDarkBlueBorder,
                                width: isSelected ? 2.5 : 1.5,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Image.asset(
                              _kAvatarAsset,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.person,
                                color: _kNavyDarkText,
                                size: 24,
                              ),
                            ),
                          ),
                          Positioned(
                            right: 1,
                            bottom: 1,
                            child: Container(
                              width: 13,
                              height: 13,
                              decoration: BoxDecoration(
                                color: _kLimeCard,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _kDarkBlueBox,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      member.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isSelected ? _kLimeCard : Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildDatePill(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: _kCreamCard,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: _kNavyDarkText,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildComposerBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: _kCreamCard,
                borderRadius: BorderRadius.circular(999),
              ),
              alignment: Alignment.centerLeft,
              child: TextField(
                controller: _messageController,
                onSubmitted: (_) => _sendMessage(),
                style: const TextStyle(
                  color: _kNavyDarkText,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: tr('Зурвас бичих...'),
                  hintStyle: TextStyle(
                    color: _kMutedText,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: _sendMessage,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: _kNavyPrimary,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.send_rounded,
                color: Colors.white,
                size: 18,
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
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
      child: Container(
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: _kNavyPrimary,
          borderRadius: BorderRadius.circular(999),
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
                  // Одоо байгаа Чат хуудас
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

class _MessageBubble extends StatelessWidget {
  final _ChatMessage message;

  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) =>
      Entrance(child: _inner(context));

  Widget _inner(BuildContext context) {
    if (message.isMe) {
      return SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              constraints: const BoxConstraints(maxWidth: 260),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFBBE364), _kLimeCard],
                ),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(18),
                  topRight: Radius.circular(18),
                  bottomLeft: Radius.circular(18),
                  bottomRight: Radius.circular(6),
                ),
              ),
              child: Text(
                message.text,
                style: const TextStyle(
                  color: _kNavyDarkText,
                  fontSize: 13,
                  height: 1.38,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              message.timeLabel,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.65),
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    final headerLabel = message.roleTag != null
        ? '${message.senderName} · ${message.roleTag}'
        : message.senderName;

    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 34, bottom: 5),
            child: Text(
              headerLabel,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: _kCreamCard,
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  _kAvatarAsset,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.person, size: 15, color: _kNavyDarkText),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      constraints: const BoxConstraints(maxWidth: 255),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFFAF5EC), _kCreamCard],
                        ),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(18),
                          topRight: Radius.circular(18),
                          bottomRight: Radius.circular(18),
                          bottomLeft: Radius.circular(6),
                        ),
                      ),
                      child: Text(
                        message.text,
                        style: const TextStyle(
                          color: _kNavyDarkText,
                          fontSize: 13,
                          height: 1.38,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      message.timeLabel,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
