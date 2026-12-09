import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'package:provider/provider.dart';

import 'app_background.dart';
import 'glass_card.dart';
import 'services/auth_service.dart';
import 'services/course_service.dart';
import 'services/data_service.dart';
import 'services/extra_service.dart';

const Color _kCreamCard = Color(0xFFF6EFE2);
const Color _kCreamTop = Color(0xFFFAF5EC);
const Color _kFieldFill = Color(0xFFECE5D8);
const Color _kCoralAccent = Color(0xFFFF5A3C);
const Color _kNavyPrimary = Color(0xFF140094);
const Color _kNavyGlow = Color(0xFF2308C4);
const Color _kNavyDarkText = Color(0xFF101828);
const Color _kMutedText = Color(0xFF667085);

class AddContentPage extends StatefulWidget {
  final int initialTypeIndex; // 0: Мэдээлэл, 1: Хичээлийн материал

  const AddContentPage({super.key, this.initialTypeIndex = 0});

  @override
  State<AddContentPage> createState() => _AddContentPageState();
}

class _AddContentPageState extends State<AddContentPage> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _bodyController = TextEditingController();
  late int _selectedType;
  PlatformFile? _file;
  String? get _selectedFileName => _file?.name;
  int _newsCategory = 0; // general, urgent, event, schedule
  int _resCategory = 0; // document, video, link
  static const _newsKeys = ['general', 'urgent', 'event', 'schedule'];
  static const _newsLabels = ['Ерөнхий', 'Яаралтай', 'Үйл явдал', 'Хуваарь'];
  static const _resKeys = ['document', 'video', 'link'];
  static const _resLabels = ['Документ', 'Видео', 'Линк'];
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialTypeIndex.clamp(0, 1);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final p = context.read<AuthService>().profile;
      if (p == null || !p.isStaff) {
        Navigator.of(context).pop(false);
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _showNotice(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _pickFile() async {
    try {
      final res = await FilePicker.platform.pickFiles(withData: true);
      if (res == null || res.files.isEmpty) return;
      final f = res.files.first;
      if (f.bytes == null) {
        _showNotice('Файлыг уншиж чадсангүй.');
        return;
      }
      if (!mounted) return;
      setState(() => _file = f);
    } catch (_) {
      if (mounted) _showNotice('Файл сонгоход алдаа гарлаа.');
    }
  }

  Future<void> _submitContent() async {
    if (_isSubmitting) return;

    final me = context.read<AuthService>().profile;
    if (me == null || !me.isStaff) {
      _showNotice('Зөвхөн админ болон фаси мэдээлэл нэмэх эрхтэй.');
      return;
    }

    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();

    if (title.isEmpty || body.isEmpty) {
      _showNotice('Гарчиг болон тайлбарыг бүрэн оруулна уу.');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      if (_selectedType == 0) {
        await DataService.addAnnouncement(
          title,
          body,
          category: _newsKeys[_newsCategory],
        );
      } else {
        String url;
        if (_file != null) {
          final safeName = _file!.name.replaceAll(
            RegExp(r'[^A-Za-z0-9._-]'),
            '_',
          );
          url = await CourseService.upload(
            'course-files',
            'resources/${DateTime.now().millisecondsSinceEpoch}_$safeName',
            _file!,
          );
        } else if (body.startsWith('http://') || body.startsWith('https://')) {
          url = body;
        } else {
          _showNotice('Файл хавсарга, эсвэл тайлбарт http(s) линк бич.');
          setState(() => _isSubmitting = false);
          return;
        }
        await Svc.addResource(title, url, _resKeys[_resCategory]);
      }

      if (!mounted) return;
      _showNotice('Амжилттай нэмэгдлээ.');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        _showNotice('Хадгалахад алдаа гарлаа: ${_shortErr(e)}');
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  String _shortErr(Object e) {
    final t = e.toString();
    return t.length > 120 ? '${t.substring(0, 120)}…' : t;
  }

  @override
  Widget build(BuildContext context) {
    final isNews = _selectedType == 0;

    return Scaffold(
      body: AppBackground(
        darkOverlayOpacity: 0.16,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: () => Navigator.of(context).pop(false),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _kCreamCard.withValues(alpha: 0.95),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_back_rounded,
                              color: _kNavyDarkText,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Шинэ оруулах',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ScrollConfiguration(
                      behavior: ScrollBehavior().copyWith(scrollbars: false),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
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
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Төрөл сонгох',
                                style: TextStyle(
                                  color: _kNavyDarkText,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: _TypeChip(
                                      label: 'Мэдээлэл',
                                      selected: isNews,
                                      onTap: () =>
                                          setState(() => _selectedType = 0),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _TypeChip(
                                      label: 'Материал',
                                      selected: !isNews,
                                      onTap: () =>
                                          setState(() => _selectedType = 1),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  for (
                                    var i = 0;
                                    i <
                                        (isNews
                                            ? _newsLabels.length
                                            : _resLabels.length);
                                    i++
                                  ) ...[
                                    if (i > 0) const SizedBox(width: 6),
                                    Expanded(
                                      child: _TypeChip(
                                        label: isNews
                                            ? _newsLabels[i]
                                            : _resLabels[i],
                                        selected: isNews
                                            ? _newsCategory == i
                                            : _resCategory == i,
                                        onTap: () => setState(() {
                                          if (isNews) {
                                            _newsCategory = i;
                                          } else {
                                            _resCategory = i;
                                          }
                                        }),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Гарчиг',
                                style: TextStyle(
                                  color: _kNavyDarkText,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 7),
                              _InputBox(
                                controller: _titleController,
                                hintText: isNews
                                    ? 'Мэдээллийн гарчиг...'
                                    : 'Хичээлийн сэдэв / гарчиг...',
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Тайлбар / Агуулга',
                                style: TextStyle(
                                  color: _kNavyDarkText,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 7),
                              _InputBox(
                                controller: _bodyController,
                                maxLines: 4,
                                hintText: tr('Дэлгэрэнгүй мэдээлэл бичнэ үү...'),
                              ),
                              const SizedBox(height: 14),
                              if (!isNews)
                                OutlinedButton.icon(
                                  onPressed: _pickFile,
                                  icon: const Icon(
                                    Icons.attach_file_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    _selectedFileName == null
                                        ? 'Файл хавсаргах (заавал биш)'
                                        : _selectedFileName!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: _kNavyPrimary,
                                    side: BorderSide(
                                      color: _kNavyPrimary.withValues(
                                        alpha: 0.35,
                                      ),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                ),
                              if (!isNews && _selectedFileName != null) ...[
                                const SizedBox(height: 6),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () =>
                                        setState(() => _file = null),
                                    child: const Text(
                                      'Файл хасах',
                                      style: TextStyle(
                                        color: _kCoralAccent,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 16),
                              Container(
                                height: 48,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [_kNavyGlow, _kNavyPrimary],
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: ElevatedButton(
                                  onPressed: _isSubmitting
                                      ? null
                                      : _submitContent,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                  child: _isSubmitting
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Text(
                                          'Нийтлэх',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TypeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? _kCoralAccent : _kFieldFill,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : _kMutedText,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _InputBox extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final int maxLines;

  const _InputBox({
    required this.controller,
    required this.hintText,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _kFieldFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _kNavyDarkText.withValues(alpha: 0.12),
          width: 1,
        ),
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        style: const TextStyle(
          color: _kNavyDarkText,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          isDense: true,
          border: InputBorder.none,
          hintText: tr(hintText),
          hintStyle: const TextStyle(color: _kMutedText, fontSize: 12.5),
        ),
      ),
    );
  }
}
