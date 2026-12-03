// الشوط اللي ما خلص: بينحفظ مع كل تغيير، وبيرجع لما تفتح التطبيق.

import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:mahbousa/data/services/key_value_store.dart';

class SavedMatchRepository {
  SavedMatchRepository(this._store);

  final KeyValueStore _store;
  static const String _key = 'savedMatch';

  Map<String, dynamic>? _data;
  final ValueNotifier<String?> _summary = ValueNotifier<String?>(null);
  String? _lastWritten;
  Future<void> _writes = Future<void>.value();

  /// آخر شوط محفوظ (حالة اللعبة + الطاولة والشخصيات)، أو null.
  Map<String, dynamic>? get data => _data;

  /// بيتغيّر بس لما يتغيّر اللي بتعرضه الشاشة الرئيسية (في حفظ، النتيجة، اللاعبين).
  ValueListenable<String?> get summary => _summary;

  Future<void> load() async {
    try {
      final raw = _store.getString(_key);
      _lastWritten = raw;
      _data = raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      _data = null;
    }
    _summary.value = _summaryOf(_data);
  }

  /// بيحفظ [snapshot]، أو بيمسح الحفظ إذا null. الكتابات بالترتيب.
  void save(Map<String, dynamic>? snapshot) {
    _data = snapshot;
    _summary.value = _summaryOf(snapshot);
    final raw = snapshot == null ? null : jsonEncode(snapshot);
    if (raw == _lastWritten) return;
    _lastWritten = raw;
    _writes = _writes.then((_) async {
      try {
        if (raw == null) {
          await _store.remove(_key);
        } else {
          await _store.setString(_key, raw);
        }
      } catch (_) {}
    });
  }

  void clear() => save(null);

  /// بيستنى لحد ما تخلص كل الكتابات (للاختبارات).
  Future<void> flush() => _writes;

  static String? _summaryOf(Map<String, dynamic>? d) => d == null
      ? null
      : jsonEncode(
          <Object?>[d['mode'], d['level'], d['target'], d['score'], d['players'], d['theme']]);
}
