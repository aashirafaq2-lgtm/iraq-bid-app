import 'package:flutter/material.dart';
import '../services/language_service.dart';

/// Compact, modern 4-language dropdown pill for every screen header.
/// Supports English, Arabic, Kurdish (Sorani), and Turkish.
/// Zero emojis used.
class LanguageDropdownButton extends StatelessWidget {
  final VoidCallback? onChanged;
  final bool compact;

  const LanguageDropdownButton({
    super.key,
    this.onChanged,
    this.compact = false,
  });

  static const List<Map<String, String>> _languages = [
    {'value': 'English', 'short': 'EN', 'label': 'English'},
    {'value': 'Arabic', 'short': 'AR', 'label': 'العربية'},
    {'value': 'Kurdish', 'short': 'KU', 'label': 'کوردی'},
    {'value': 'Turkish', 'short': 'TR', 'label': 'Türkçe'},
  ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, locale, _) {
        final code = locale.languageCode.toLowerCase();
        final current = _languages.firstWhere(
          (l) => l['short']!.toLowerCase() == code,
          orElse: () => _languages.first,
        );

        return PopupMenuButton<String>(
          tooltip: LanguageService.tr('Language', 'اللغة', 'زمان', 'Dil'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 6,
          offset: const Offset(0, 42),
          color: Colors.white,
          onSelected: (lang) {
            LanguageService.setLanguage(lang);
            onChanged?.call();
          },
          itemBuilder: (ctx) => _languages.map((l) {
            final isSelected = l['value'] == current['value'];
            return PopupMenuItem<String>(
              value: l['value'],
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFFF97316) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      l['short']!,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: isSelected ? Colors.white : const Color(0xFF334155),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l['label']!,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                        color: isSelected ? const Color(0xFF0F172A) : const Color(0xFF475569),
                      ),
                    ),
                  ),
                  if (isSelected)
                    const Icon(Icons.check_rounded, size: 17, color: Color(0xFFF97316)),
                ],
              ),
            );
          }).toList(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            height: compact ? 34 : 38,
            padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.language_rounded,
                  size: compact ? 15 : 16,
                  color: const Color(0xFFF97316),
                ),
                const SizedBox(width: 4),
                Text(
                  current['short']!,
                  style: TextStyle(
                    fontSize: compact ? 11 : 11.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(width: 1),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: compact ? 15 : 16,
                  color: const Color(0xFF64748B),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
