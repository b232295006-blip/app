import 'package:flutter/material.dart';
import 'i18n.dart';

/// Дизайнтай нийцсэн хайлтын талбар (Шууд чатын хайлттай ижил харагдана).
class YdpSearchField extends StatefulWidget {
  const YdpSearchField({
    super.key,
    required this.hint,
    required this.onChanged,
  });

  final String hint;
  final ValueChanged<String> onChanged;

  @override
  State<YdpSearchField> createState() => _YdpSearchFieldState();
}

class _YdpSearchFieldState extends State<YdpSearchField> {
  final TextEditingController _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF6EFE2),
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          const Icon(Icons.search_rounded, color: Color(0xFF667085), size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _c,
              onChanged: (v) {
                setState(() {});
                widget.onChanged(v);
              },
              style: const TextStyle(
                color: Color(0xFF101828),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: tr(widget.hint),
                hintStyle: const TextStyle(
                  color: Color(0xFF667085),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          if (_c.text.isNotEmpty)
            InkWell(
              onTap: () {
                _c.clear();
                setState(() {});
                widget.onChanged('');
              },
              child: const Icon(
                Icons.close_rounded,
                color: Color(0xFF667085),
                size: 17,
              ),
            ),
        ],
      ),
    );
  }
}
