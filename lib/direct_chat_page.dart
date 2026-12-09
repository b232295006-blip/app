import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'package:provider/provider.dart';

import 'anon_page.dart';
import 'chat_page.dart';
import 'learn_page.dart';
import 'profile_page.dart';
import 'services/auth_service.dart';
import 'services/extra_service.dart';

const String _kAvatarAsset = 'assets/image/avatar.png';

const Color _kBgTop = Color(0xFF284374);
const Color _kBgMid = Color(0xFF112447);
const Color _kBgBottom = Color(0xFF071124);

const Color _kLimeCard = Color(0xFFA7D44B);
const Color _kLimeTintCard = Color(0xFFE7F0D2);
const Color _kPeachCard = Color(0xFFFDE8E2);
const Color _kCreamCard = Color(0xFFF6EFE2);
const Color _kCoralAccent = Color(0xFFFF5A3C);
const Color _kNavyPrimary = Color(0xFF140094);
const Color _kNavyDarkText = Color(0xFF101828);
const Color _kMutedText = Color(0xFF667085);

class _DirectContact {
  final String userId;
  final String name;
  final String roleBadge;
  final Color badgeColor;
  final bool badgeDarkText;
  final String subtitle;
  final Color cardColor;
  final Color avatarBorderColor;
  final bool showChatIcon;

  const _DirectContact({
    required this.userId,
    required this.name,
    required this.roleBadge,
    required this.badgeColor,
    this.badgeDarkText = false,
    required this.subtitle,
    required this.cardColor,
    required this.avatarBorderColor,
    this.showChatIcon = false,
  });
}

class _DirectMessage {
  final String text;
  final String timeLabel;
  final bool isMe;

  const _DirectMessage({
    required this.text,
    required this.timeLabel,
    required this.isMe,
  });
}

class DirectChatPage extends StatefulWidget {
  const DirectChatPage({super.key});

  @override
  State<DirectChatPage> createState() => _DirectChatPageState();
}

class _DirectChatPageState extends State<DirectChatPage> {
  final TextEditingController _searchController = TextEditingController();
  final int _navIndex = 2;
  String _query = '';

  List<_DirectContact> _contacts = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    presence.addListener(_onPresence);
    _loadContacts();
  }

  void _onPresence() {
    if (mounted) _buildContacts();
  }

  List<Map<String, dynamic>> _users = [];

  Future<void> _loadContacts() async {
    try {
      _users = await Svc.otherUsers();
      if (!mounted) return;
      _error = null;
      _buildContacts();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error =
            'Хэрэглэгчдийг ачаалж чадсангүй. Доош татаж дахин оролдоно уу.';
      });
    }
  }

  void _buildContacts() {
    const cardColors = [_kLimeTintCard, _kCreamCard, _kPeachCard];
    const borders = [_kLimeCard, _kNavyDarkText, _kCoralAccent];
    final list = <_DirectContact>[];
    for (var i = 0; i < _users.length; i++) {
      final u = _users[i];
      final role = u['role'] as String?;
      final online = presence.isOnline(u['id'] as String);
      list.add(
        _DirectContact(
          userId: u['id'] as String,
          name: '${u['full_name'] ?? ''}',
          roleBadge: role == 'admin'
              ? 'Админ'
              : (role == 'faci' ? 'Фаси' : 'Сурагч'),
          badgeColor: role == 'admin'
              ? _kNavyPrimary
              : (role == 'faci' ? _kCoralAccent : _kLimeCard),
          badgeDarkText: role == 'student',
          subtitle: '${u['custom_id'] ?? ''} · ${online ? 'Онлайн' : 'Офлайн'}',
          cardColor: cardColors[i % 3],
          avatarBorderColor: online ? _kLimeCard : borders[i % 3],
          showChatIcon: online,
        ),
      );
    }
    // онлайн хүмүүс дээр
    list.sort((a, b) {
      final ao = a.showChatIcon ? 0 : 1, bo = b.showChatIcon ? 0 : 1;
      return ao != bo ? ao.compareTo(bo) : a.name.compareTo(b.name);
    });
    setState(() {
      _contacts = list;
      _loading = false;
    });
  }

  @override
  void dispose() {
    presence.removeListener(_onPresence);
    _searchController.dispose();
    super.dispose();
  }

  void _showNotice(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  List<_DirectContact> get _filteredContacts {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _contacts;
    return _contacts.where((c) {
      return c.name.toLowerCase().contains(q) ||
          c.roleBadge.toLowerCase().contains(q) ||
          c.subtitle.toLowerCase().contains(q);
    }).toList();
  }

  void _openDirectThread(_DirectContact contact) {
    final controller = TextEditingController();
    var messages = <_DirectMessage>[];
    var loading = true;
    var sending = false;
    void Function(VoidCallback)? setSheet;
    final myId = context.read<AuthService>().profile!.id;

    Future<void> reload() async {
      try {
        final rows = await Svc.dms(contact.userId); // шинэ нь эхэнд
        final list = rows.reversed.map((r) {
          final t = DateTime.tryParse('${r['created_at']}')?.toLocal();
          return _DirectMessage(
            text: '${r['content'] ?? ''}',
            timeLabel: t == null
                ? ''
                : '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
            isMe: r['sender_id'] == myId,
          );
        }).toList();
        messages = list;
        loading = false;
        setSheet?.call(() {});
        Svc.markDmRead(contact.userId).catchError((_) {});
      } catch (_) {
        loading = false;
        setSheet?.call(() {});
      }
    }

    final channel = Svc.listen('direct_messages', reload);
    reload();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _kBgMid,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            setSheet = setModalState;
            Future<void> sendReply() async {
              final text = controller.text.trim();
              if (text.isEmpty || sending) return;
              sending = true;
              try {
                await Svc.sendDm(contact.userId, text, null);
                controller.clear();
                await reload();
              } catch (_) {
                if (mounted) _showNotice('Илгээж чадсангүй.');
              } finally {
                sending = false;
              }
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                16,
                18,
                MediaQuery.of(context).viewInsets.bottom + 18,
              ),
              child: SizedBox(
                height: 390,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _kCreamCard,
                            border: Border.all(
                              color: contact.avatarBorderColor,
                              width: 1.5,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.asset(
                            _kAvatarAsset,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.person, color: _kNavyDarkText),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    contact.name,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: contact.badgeColor,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      contact.roleBadge,
                                      style: TextStyle(
                                        color: contact.badgeDarkText
                                            ? _kNavyDarkText
                                            : Colors.white,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                contact.subtitle,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.72),
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Expanded(
                      child: loading
                          ? const Center(child: CircularProgressIndicator())
                          : messages.isEmpty
                          ? Center(
                              child: Text(
                                'Зурвас алга. Эхлээд бичээрэй!',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.7),
                                ),
                              ),
                            )
                          : ListView.builder(
                              reverse: true,
                              itemCount: messages.length,
                              itemBuilder: (_, idx) {
                                final m = messages[messages.length - 1 - idx];
                                return Align(
                                  alignment: m.isMe
                                      ? Alignment.centerRight
                                      : Alignment.centerLeft,
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    constraints: const BoxConstraints(
                                      maxWidth: 260,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: m.isMe ? _kLimeCard : _kCreamCard,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: m.isMe
                                          ? CrossAxisAlignment.end
                                          : CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          m.text,
                                          style: const TextStyle(
                                            color: _kNavyDarkText,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          m.timeLabel,
                                          style: const TextStyle(
                                            color: _kMutedText,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                    const SizedBox(height: 8),
                    Row(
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
                              controller: controller,
                              onSubmitted: (_) => sendReply(),
                              style: const TextStyle(
                                color: _kNavyDarkText,
                                fontSize: 13,
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                border: InputBorder.none,
                                hintText: tr('Зурвас бичих...'),
                                hintStyle: TextStyle(
                                  color: _kMutedText,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: sendReply,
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
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      Svc.unlisten(channel);
      controller.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final contacts = _filteredContacts;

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
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _loadContacts,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildHeader(context),
                            const SizedBox(height: 16),
                            _buildSearchField(),
                            const SizedBox(height: 16),
                            if (_loading)
                              const Padding(
                                padding: EdgeInsets.only(top: 40),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            else if (_error != null || contacts.isEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 40),
                                child: Text(
                                  _error ?? 'Хэрэглэгч олдсонгүй.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ...List.generate(contacts.length, (index) {
                              final item = contacts[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _DirectContactCard(
                                  contact: item,
                                  onTap: () => _openDirectThread(item),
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

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        InkWell(
          onTap: () => Navigator.of(context).pop(),
          borderRadius: BorderRadius.circular(999),
          child: Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: _kCreamCard,
              shape: BoxShape.circle,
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
          'Шууд чат',
          style: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.3,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: _kCreamCard,
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          const Icon(Icons.search_rounded, color: _kMutedText, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              style: const TextStyle(
                color: _kNavyDarkText,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: tr('Нэр эсвэл үүргээр хайх...'),
                hintStyle: TextStyle(
                  color: _kMutedText,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          if (_query.isNotEmpty)
            InkWell(
              onTap: () {
                _searchController.clear();
                setState(() => _query = '');
              },
              child: const Icon(
                Icons.close_rounded,
                color: _kMutedText,
                size: 17,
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

class _DirectContactCard extends StatelessWidget {
  final _DirectContact contact;
  final VoidCallback onTap;

  const _DirectContactCard({required this.contact, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: contact.cardColor,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _kCreamCard,
                border: Border.all(
                  color: contact.avatarBorderColor,
                  width: 1.8,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(
                _kAvatarAsset,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.person, color: _kNavyDarkText, size: 24),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          contact.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _kNavyDarkText,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: contact.badgeColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          contact.roleBadge,
                          style: TextStyle(
                            color: contact.badgeDarkText
                                ? _kNavyDarkText
                                : Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    contact.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _kMutedText,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              contact.showChatIcon
                  ? Icons.chat_bubble_outline_rounded
                  : Icons.arrow_forward_rounded,
              color: _kNavyDarkText,
              size: 19,
            ),
          ],
        ),
      ),
    );
  }
}
