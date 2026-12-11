// تقدّم وضع القصة: الشخصية المختارة، والنجوم والخسارات لكل فصل.

import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:mahbousa/data/services/key_value_store.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/story/chapter.dart';

class StoryRepository extends ChangeNotifier {
  StoryRepository(this._store);

  final KeyValueStore _store;
  static const String _key = 'story';

  String? _heroId;
  AiLevel? _level;
  final Map<String, int> _stars = <String, int>{};
  final Map<String, int> _losses = <String, int>{};
  final Set<String> _seen = <String>{};

  /// الفصول اللي انربحت على مستوى شيخ الطاولة (لإنجاز "شيخ الطاولة").
  final Set<String> _hard = <String>{};

  /// الفصول اللي انربحت ولو مرة (بتضل حتى مع قصة جديدة): بتفتح الساكن بالمباراة السريعة.
  final Set<String> _beaten = <String>{};

  /// كم شمعة مطفية شافها اللاعب بالشاشة الرئيسية (لحتى ينطفوا قدامه مرة وحدة بس).
  int _candlesSeen = 0;

  /// وضع التجربة (زر مخفي): كل الغرف وكل السكان مفتوحين، حتى شيطان العتمة.
  bool _testUnlock = false;
  static const String _testKey = 'test_unlock';

  Future<void> load() async {
    _testUnlock = _store.getString(_testKey) == '1';
    try {
      final raw = _store.getString(_key);
      if (raw == null) return;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      _heroId = j['hero'] as String?;
      final lv = j['level'] as String?;
      _level = AiLevel.values.where((l) => l.name == lv).firstOrNull;
      (j['stars'] as Map<String, dynamic>? ?? const <String, dynamic>{})
          .forEach((k, v) => _stars[k] = v as int);
      (j['losses'] as Map<String, dynamic>? ?? const <String, dynamic>{})
          .forEach((k, v) => _losses[k] = v as int);
      _seen.addAll((j['seen'] as List<dynamic>? ?? const <dynamic>[]).cast<String>());
      _hard.addAll((j['hard'] as List<dynamic>? ?? const <dynamic>[]).cast<String>());
      _beaten.addAll((j['beaten'] as List<dynamic>? ?? const <dynamic>[]).cast<String>());
      _beaten.addAll(_stars.keys.where((k) => (_stars[k] ?? 0) > 0));
      _candlesSeen = j['candles'] as int? ?? 0;
    } catch (_) {
      _heroId = null;
      _level = null;
      _stars.clear();
      _losses.clear();
      _seen.clear();
      _hard.clear();
      _beaten.clear();
    }
  }

  void _save() {
    notifyListeners();
    _store.setString(
        _key,
        jsonEncode(<String, dynamic>{
          'hero': _heroId,
          'level': _level?.name,
          'stars': _stars,
          'losses': _losses,
          'seen': _seen.toList(),
          'hard': _hard.toList(),
          'beaten': _beaten.toList(),
          'candles': _candlesSeen,
        }));
  }

  /// شخصية البطل (null = لسا ما اختار).
  String? get heroId => _heroId;

  set heroId(String? id) {
    _heroId = id;
    _save();
  }

  /// مستوى السكان اللي اختاره قبل ما يبلّش القصة (null = لسا ما اختار).
  AiLevel? get level => _level;

  set level(AiLevel? l) {
    _level = l;
    _save();
  }

  /// المستوى للعب (القصص القديمة قبل المستويات: متوسط).
  AiLevel get playLevel => _level ?? AiLevel.medium;

  int stars(String chapterId) => _stars[chapterId] ?? 0;
  int losses(String chapterId) => _losses[chapterId] ?? 0;

  /// أول فصل لسا ما انربح (أو null إذا القصة خلصت).
  int? get currentIndex {
    for (var i = 0; i < chapters.length; i++) {
      if (stars(chapters[i].id) == 0) return i;
    }
    return null;
  }

  /// بلّش القصة (اختار بطل).
  bool get started => _heroId != null;

  /// الفصل اللي لازم يتكمّل (null إذا القصة خلصت).
  Chapter? get currentChapter {
    final i = currentIndex;
    return i == null ? null : chapters[i];
  }

  /// كل الفصول انربحت: شاشة الغرف بتنفتح.
  bool get finished => currentIndex == null;

  bool seen(String sceneId) => _seen.contains(sceneId);

  void markSeen(String sceneId) {
    if (_seen.add(sceneId)) _save();
  }

  int get totalStars => _stars.values.fold(0, (a, b) => a + b);

  /// غلبت ساكن هالفصل ولو مرة (حتى بقصة قديمة).
  bool beaten(String chapterId) => _beaten.contains(chapterId) || stars(chapterId) > 0;

  bool get testUnlock => _testUnlock;

  set testUnlock(bool v) {
    _testUnlock = v;
    _store.setString(_testKey, v ? '1' : '0');
    notifyListeners();
  }

  /// الفصل مفتوح إذا اللي قبله انربح (أو بوضع التجربة).
  bool unlocked(int index) =>
      _testUnlock || index <= 0 || (index < chapters.length && stars(chapters[index - 1].id) > 0);

  /// كل الفصول انربحت على الصعب بهالقصة.
  bool get allHard => chapters.every((c) => _hard.contains(c.id));

  /// شموع الغرفة: كل ساكن من السبعة اللي غلبته بهالقصة بتنطفى شمعته (الحمرا للسري بتضل).
  int get candlesOut => chapters.where((c) => c.villain.id != 'shaitan' && stars(c.id) > 0).length;

  /// كم شمعة مطفية انشافت بالشاشة الرئيسية؛ الباقي بينطفى قدام اللاعب.
  int get candlesSeen => _candlesSeen.clamp(0, candlesOut);

  void markCandlesSeen() {
    if (_candlesSeen == candlesOut) return;
    _candlesSeen = candlesOut;
    _save();
  }

  /// قصة جديدة: بيمسح المستوى والبطل والنجوم والخسارات والمشاهد اللي انشافت.
  void reset() {
    _candlesSeen = 0;
    _heroId = null;
    _level = null;
    _stars.clear();
    _losses.clear();
    _seen.clear();
    _hard.clear();
    _save();
  }

  /// [hard]: الشوط كله انلعب على شيخ الطاولة.
  void record(String chapterId, {required bool won, required int stars, bool hard = false}) {
    if (won) {
      if (hard) _hard.add(chapterId);
      _beaten.add(chapterId);
      if (stars > this.stars(chapterId)) _stars[chapterId] = stars;
      if (this.stars(chapterId) == 0) _stars[chapterId] = 1;
    } else {
      _losses[chapterId] = losses(chapterId) + 1;
    }
    _save();
  }
}
