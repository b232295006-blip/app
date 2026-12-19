import 'package:flutter/material.dart' hide Text;
import 'package:provider/provider.dart';

import 'add_content_page.dart';
import 'app_background.dart';
import 'glass_card.dart';
import 'i18n.dart';
import 'screens/attendance_screen.dart';
import 'services/auth_service.dart';
import 'services/data_service.dart';
import 'services/extra_service.dart';
import 'widgets.dart';

const Color _kNavyPrimary = Color(0xFF140094);
const Color _kNavyDarkText = Color(0xFF101828);
const Color _kMutedText = Color(0xFF667085);
const Color _kCreamCard = Color(0xFFF6EFE2);
const Color _kCreamTop = Color(0xFFFAF5EC);
const Color _kCoralAccent = Color(0xFFFF5A3C);
const Color _kLime = Color(0xFF7FB52B);

/// Админ / Фаси эрхтэй хэрэглэгчийн удирдлагын самбар.
/// Backend-ийг өөрчлөхгүй: зөвхөн байгаа хүснэгтүүдийг (profiles,
/// announcements, courses, feedback, attendance) ашиглана.
class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  bool _loading = true;
  String? _error;
  Map<String, int> _stats = const {};
  List<Map<String, dynamic>> _announcements = const [];
  List<DbRow> _users = const [];
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Самбарын бүх өгөгдлийг Supabase-аас зэрэг татна.
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        DataService.faciStats(),
        DataService.announcements(5),
        Svc.otherUsers(),
      ]);
      if (!mounted) return;
      setState(() {
        _stats = results[0] as Map<String, int>;
        _announcements = results[1] as List<Map<String, dynamic>>;
        _users = results[2] as List<DbRow>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Өгөгдөл татахад алдаа гарлаа: $e';
        _loading = false;
      });
    }
  }

  // ---------------- Үйлдлүүд ----------------

  void _openAttendance() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Ирц')),
          body: const AttendanceScreen(),
        ),
      ),
    );
  }

  Future<void> _openAddContent() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AddContentPage()));
    _load();
  }

  Future<void> _addAnnouncement() async {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    var pinned = false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setLocal) => AlertDialog(
          title: const Text('Шинэ мэдээ'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Гарчиг'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: bodyCtrl,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(labelText: 'Агуулга'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: pinned,
                onChanged: (v) => setLocal(() => pinned = v ?? false),
                title: const Text('Дээр нь бэхлэх'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Болих'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Нийтлэх'),
            ),
          ],
        ),
      ),
    );

    final title = titleCtrl.text.trim();
    final body = bodyCtrl.text.trim();
    titleCtrl.dispose();
    bodyCtrl.dispose();
    if (ok != true || title.isEmpty || body.isEmpty) return;

    try {
      await DataService.addAnnouncement(title, body, pinned: pinned);
      if (mounted) snack(context, 'Мэдээ нийтлэгдлээ');
      _load();
    } catch (e) {
      if (mounted) snack(context, 'Алдаа: $e');
    }
  }

  Future<void> _deleteAnnouncement(Map<String, dynamic> a) async {
    final yes = await confirmDialog(
      context,
      '"${a['title']}" мэдээг устгах уу?',
    );
    if (!yes) return;
    try {
      await DataService.deleteAnnouncement(a['id'] as String);
      if (mounted) snack(context, 'Устгагдлаа');
      _load();
    } catch (e) {
      if (mounted) snack(context, 'Алдаа: $e');
    }
  }

  // ---------------- UI ----------------

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthService>().profile;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Админ самбар',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Шинэчлэх',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      extendBodyBehindAppBar: true,
      body: AppBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    children: [
                      _buildHeader(
                        profile?.fullName ?? '',
                        profile?.roleText ?? '',
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                      const SizedBox(height: 14),
                      _buildStatsGrid(),
                      const SizedBox(height: 14),
                      _buildSectionTitle('Үйлдлүүд'),
                      _buildActions(),
                      const SizedBox(height: 18),
                      _buildSectionTitle(
                        'Сүүлийн мэдээ',
                        trailing: IconButton(
                          onPressed: _addAnnouncement,
                          icon: const Icon(
                            Icons.add_circle_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      _buildAnnouncements(),
                      const SizedBox(height: 18),
                      _buildSectionTitle('Хэрэглэгчид (${_users.length})'),
                      _buildUsers(),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _card({required Widget child, EdgeInsetsGeometry? padding}) {
    return GlassCard(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          _kCreamTop.withValues(alpha: 0.97),
          _kCreamCard.withValues(alpha: 0.94),
        ],
      ),
      radius: 22,
      padding: padding ?? const EdgeInsets.all(16),
      borderColor: Colors.white.withValues(alpha: 0.72),
      child: child,
    );
  }

  Widget _buildHeader(String name, String role) {
    return _card(
      child: Row(
        children: [
          const CircleAvatar(
            radius: 24,
            backgroundColor: _kNavyPrimary,
            child: Icon(Icons.admin_panel_settings, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? 'Админ' : name,
                  style: const TextStyle(
                    color: _kNavyDarkText,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                pill(role, _kCoralAccent),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    final items = [
      ('Сурагч', _stats['students'] ?? 0, Icons.school_rounded, _kNavyPrimary),
      ('Хичээл', _stats['courses'] ?? 0, Icons.menu_book_rounded, _kLime),
      (
        'Мэдээ',
        _stats['announcements'] ?? 0,
        Icons.campaign_rounded,
        _kCoralAccent,
      ),
      (
        'Санал хүсэлт',
        _stats['feedback'] ?? 0,
        Icons.chat_bubble_rounded,
        Colors.teal,
      ),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.6,
      children: [
        for (final (label, value, icon, color) in items)
          _card(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color),
                Text(
                  '$value',
                  style: const TextStyle(
                    color: _kNavyDarkText,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    color: _kMutedText,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSectionTitle(String title, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _buildActions() {
    Widget tile(IconData icon, String label, VoidCallback onTap) => Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: _card(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, color: _kNavyPrimary, size: 26),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _kNavyDarkText,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Row(
      children: [
        tile(Icons.fact_check_rounded, 'Ирц бүртгэл', _openAttendance),
        const SizedBox(width: 10),
        tile(Icons.post_add_rounded, 'Контент нэмэх', _openAddContent),
        const SizedBox(width: 10),
        tile(Icons.campaign_rounded, 'Мэдээ нэмэх', _addAnnouncement),
      ],
    );
  }

  Widget _buildAnnouncements() {
    if (_announcements.isEmpty) {
      return _card(
        child: const Text(
          'Мэдээ алга байна.',
          style: TextStyle(color: _kMutedText),
        ),
      );
    }
    return _card(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          for (final a in _announcements)
            ListTile(
              dense: true,
              leading: Icon(
                a['pinned'] == true
                    ? Icons.push_pin_rounded
                    : Icons.article_outlined,
                color: _kNavyPrimary,
              ),
              title: Text(
                (a['title'] ?? '').toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _kNavyDarkText,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                (a['content'] ?? '').toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _kMutedText),
              ),
              trailing: IconButton(
                tooltip: 'Устгах',
                icon: const Icon(Icons.delete_outline, color: _kCoralAccent),
                onPressed: () => _deleteAnnouncement(a),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildUsers() {
    final q = _query.toLowerCase();
    final filtered = _users.where((u) {
      if (q.isEmpty) return true;
      final name = (u['full_name'] ?? '').toString().toLowerCase();
      final id = (u['custom_id'] ?? '').toString().toLowerCase();
      return name.contains(q) || id.contains(q);
    }).toList();

    return _card(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      child: Column(
        children: [
          TextField(
            onChanged: (v) => setState(() => _query = v),
            style: const TextStyle(color: _kNavyDarkText),
            decoration: InputDecoration(
              hintText: 'Нэр эсвэл ID-аар хайх',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.6),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 6),
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Олдсонгүй', style: TextStyle(color: _kMutedText)),
            ),
          for (final u in filtered)
            ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: CircleAvatar(
                backgroundColor: _roleColor(u['role']).withValues(alpha: 0.15),
                child: Icon(Icons.person, color: _roleColor(u['role'])),
              ),
              title: Text(
                (u['full_name'] ?? '').toString(),
                style: const TextStyle(
                  color: _kNavyDarkText,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                '@${u['custom_id'] ?? ''}',
                style: const TextStyle(color: _kMutedText),
              ),
              trailing: pill(_roleLabel(u['role']), _roleColor(u['role'])),
            ),
        ],
      ),
    );
  }

  static String _roleLabel(dynamic role) => switch (role) {
    'admin' => 'Админ',
    'faci' => 'Фаси',
    _ => 'Сурагч',
  };

  static Color _roleColor(dynamic role) => switch (role) {
    'admin' => _kCoralAccent,
    'faci' => Colors.orange,
    _ => _kNavyPrimary,
  };
}
