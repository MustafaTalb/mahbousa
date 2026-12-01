// الشوط اللي ما خلص: بينحفظ مع كل نقلة، وبيرجع لما تفتح التطبيق.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SavedMatch {
  SavedMatch._();

  static const String _key = 'savedMatch';

  /// آخر شوط محفوظ (حالة الـ MatchController + الطاولة والشخصيات)، أو null.
  static Map<String, dynamic>? data;

  /// بيتغير بس لما يتغير اللي بتعرضه الشاشة الرئيسية (في حفظ، النتيجة، اللاعبين).
  static final ValueNotifier<String?> summary = ValueNotifier<String?>(null);

  static String? _summaryOf(Map<String, dynamic>? d) => d == null
      ? null
      : jsonEncode(<Object?>[d['mode'], d['level'], d['target'], d['score'], d['players'], d['theme']]);

  static Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_key);
      data = raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      data = null;
    }
    summary.value = _summaryOf(data);
  }

  static String? _lastWritten;
  static Future<void> _chain = Future<void>.value();

  /// بيحفظ [snapshot]، أو بيمسح الحفظ إذا null.
  static void save(Map<String, dynamic>? snapshot) {
    data = snapshot;
    summary.value = _summaryOf(snapshot);
    final raw = snapshot == null ? null : jsonEncode(snapshot);
    if (raw == _lastWritten) return;
    _lastWritten = raw;
    // الكتابات بالترتيب، لحتى ما تسبق كتابة قديمة وحدة أجدد.
    _chain = _chain.then((_) async {
      try {
        final p = await SharedPreferences.getInstance();
        if (raw == null) {
          await p.remove(_key);
        } else {
          await p.setString(_key, raw);
        }
      } catch (_) {}
    });
  }

  static void clear() => save(null);
}
