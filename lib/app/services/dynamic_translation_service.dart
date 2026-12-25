import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'language_service.dart';

/// Dynamic runtime translation service for product titles, descriptions,
/// categories, store names, and addresses across en, ar, ku (Sorani), and tr.
/// Backed by POST /api/seller-marketplace/translate with memory + disk caching.
class DynamicTranslationService {
  static const String _prefsKey = 'iraqbid_dyn_translations_v1';
  static const String _endpoint = 'https://api.iraqbid.net/api/seller-marketplace/translate';

  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 6),
      receiveTimeout: const Duration(seconds: 8),
      headers: {'Content-Type': 'application/json'},
    ),
  );

  static final Map<String, String> _cache = {};
  static bool _loaded = false;
  static Timer? _saveTimer;

  // Batch queue per language so a whole product grid translates in ONE HTTP request
  static final Map<String, Map<String, List<Completer<String>>>> _pending = {};
  static final Map<String, Timer> _flushTimers = {};

  static String get currentLangCode {
    final code = LanguageService.languageNotifier.value.languageCode.toLowerCase();
    if (code == 'ar' || code == 'ku' || code == 'tr') return code;
    return 'en';
  }

  static Future<void> _ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          decoded.forEach((k, v) {
            if (k is String && v is String) _cache[k] = v;
          });
        }
      }
    } catch (_) {}
  }

  static void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 2), () async {
      try {
        final prefs = await SharedPreferences.getInstance();
        // Keep cache bounded to 1500 entries
        if (_cache.length > 1500) {
          final keysToRemove = _cache.keys.take(_cache.length - 1500).toList();
          for (final k in keysToRemove) {
            _cache.remove(k);
          }
        }
        await prefs.setString(_prefsKey, jsonEncode(_cache));
      } catch (_) {}
    });
  }

  /// Synchronous lookup if already cached (returns null on cache miss).
  static String? getCached(String text, {String? targetLang}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return text;
    final tl = (targetLang ?? currentLangCode).toLowerCase();
    final key = '$tl::$trimmed';
    return _cache[key];
  }

  /// Translates [text] to [targetLang] (defaults to active app language).
  /// Returns original text if translation fails.
  static Future<String> translate(String text, {String? targetLang}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || trimmed.length > 480) return text;
    // Skip pure numbers, prices, phones, and punctuation
    if (RegExp(r'^[\d\s\$\.,+\-:/%#()]+$').hasMatch(trimmed)) return text;

    final tl = (targetLang ?? currentLangCode).toLowerCase();
    await _ensureLoaded();

    final cacheKey = '$tl::$trimmed';
    final cached = _cache[cacheKey];
    if (cached != null) return cached;

    final completer = Completer<String>();
    final bucket = _pending.putIfAbsent(tl, () => {});
    bucket.putIfAbsent(trimmed, () => []).add(completer);

    _flushTimers[tl]?.cancel();
    _flushTimers[tl] = Timer(const Duration(milliseconds: 60), () => _flush(tl));

    return completer.future;
  }

  static Future<void> _flush(String tl) async {
    final bucket = _pending.remove(tl);
    _flushTimers.remove(tl);
    if (bucket == null || bucket.isEmpty) return;

    final texts = bucket.keys.toList();
    // Chunk to max 40 strings per request
    for (int i = 0; i < texts.length; i += 40) {
      final chunk = texts.sublist(i, (i + 40).clamp(0, texts.length));
      try {
        final resp = await _dio.post(
          _endpoint,
          data: {'texts': chunk, 'target': tl},
        );
        final list = resp.data?['translations'];
        for (int j = 0; j < chunk.length; j++) {
          final orig = chunk[j];
          final tr = (list is List && j < list.length && list[j] is String && (list[j] as String).trim().isNotEmpty)
              ? (list[j] as String).trim()
              : orig;
          if (tr != orig || resp.statusCode == 200) {
            _cache['$tl::$orig'] = tr;
          }
          for (final c in bucket[orig] ?? const <Completer<String>>[]) {
            if (!c.isCompleted) c.complete(tr);
          }
        }
        _scheduleSave();
      } catch (_) {
        for (final orig in chunk) {
          for (final c in bucket[orig] ?? const <Completer<String>>[]) {
            if (!c.isCompleted) c.complete(orig);
          }
        }
      }
    }
  }
}
