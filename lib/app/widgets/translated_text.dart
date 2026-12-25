import 'package:flutter/material.dart';
import '../services/dynamic_translation_service.dart';
import '../services/language_service.dart';

/// Displays any dynamic text (product title, description, category, store name,
/// address) translated into the currently selected app language (en/ar/ku/tr)
/// with a smooth crossfade animation whenever the language changes.
class TranslatedText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;
  final bool softWrap;

  const TranslatedText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
    this.textAlign,
    this.softWrap = true,
  });

  @override
  State<TranslatedText> createState() => _TranslatedTextState();
}

class _TranslatedTextState extends State<TranslatedText> {
  String _display = '';
  String _activeLang = '';

  @override
  void initState() {
    super.initState();
    _display = widget.text;
    LanguageService.languageNotifier.addListener(_onLangChanged);
    _resolve();
  }

  @override
  void didUpdateWidget(covariant TranslatedText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _display = widget.text;
      _resolve();
    }
  }

  @override
  void dispose() {
    LanguageService.languageNotifier.removeListener(_onLangChanged);
    super.dispose();
  }

  void _onLangChanged() {
    _resolve();
  }

  void _resolve() {
    final lang = DynamicTranslationService.currentLangCode;
    _activeLang = lang;
    final raw = widget.text;
    if (raw.trim().isEmpty) {
      if (mounted) setState(() => _display = raw);
      return;
    }

    final cached = DynamicTranslationService.getCached(raw, targetLang: lang);
    if (cached != null) {
      if (mounted && _display != cached) {
        setState(() => _display = cached);
      }
      return;
    }

    DynamicTranslationService.translate(raw, targetLang: lang).then((res) {
      if (!mounted) return;
      if (_activeLang == lang && widget.text == raw && _display != res) {
        setState(() => _display = res);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: Text(
        _display,
        key: ValueKey('$_activeLang::$_display'),
        style: widget.style,
        maxLines: widget.maxLines,
        overflow: widget.overflow,
        textAlign: widget.textAlign,
        softWrap: widget.softWrap,
      ),
    );
  }
}
