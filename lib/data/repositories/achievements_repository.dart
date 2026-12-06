// الإنجازات اللي انفتحت (بتضل حتى مع قصة جديدة)، وعدّاد دقّات الخشب.

import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:mahbousa/data/services/key_value_store.dart';
import 'package:mahbousa/domain/achievements/achievement.dart';

class AchievementsRepository extends ChangeNotifier {
  AchievementsRepository(this._store);

  final KeyValueStore _store;
  static const String _key = 'achievements';

  final Set<Achievement> _unlocked = <Achievement>{};
  int _khashabWins = 0;

  /// كم دق انربح بالخشب لـ "نجّار".
  static const int carpenterWins = 5;

  Future<void> load() async {
    try {
      final raw = _store.getString(_key);
      if (raw == null) return;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final names = (j['unlocked'] as List<dynamic>? ?? const <dynamic>[]).cast<String>().toSet();
      _unlocked.addAll(Achievement.values.where((a) => names.contains(a.name)));
      _khashabWins = j['khashab'] as int? ?? 0;
    } catch (_) {
      _unlocked.clear();
      _khashabWins = 0;
    }
  }

  void _save() {
    notifyListeners();
    _store.setString(
        _key,
        jsonEncode(<String, dynamic>{
          'unlocked': <String>[for (final a in _unlocked) a.name],
          'khashab': _khashabWins,
        }));
  }

  bool has(Achievement a) => _unlocked.contains(a);
  int get count => _unlocked.length;
  int get khashabWins => _khashabWins;

  /// بيفتح [earned] وبيرجّع الجديد منهم بس (بترتيب القائمة).
  List<Achievement> unlock(Iterable<Achievement> earned) {
    final fresh = <Achievement>[
      for (final a in Achievement.values)
        if (earned.contains(a) && !_unlocked.contains(a)) a
    ];
    if (fresh.isEmpty) return fresh;
    _unlocked.addAll(fresh);
    _save();
    return fresh;
  }

  /// ربح دق بالخشب: بيرجّع "نجّار" إذا وصل العدد.
  Set<Achievement> addKhashabWin() {
    _khashabWins++;
    _save();
    return _khashabWins >= carpenterWins ? const <Achievement>{Achievement.carpenter} : const {};
  }
}
