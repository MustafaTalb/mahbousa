// شاشة البيت: الشخصية المختارة والغرف (مفتوحة/مقفولة، النجوم).

import 'package:flutter/foundation.dart';

import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/domain/story/chapter.dart';
import 'package:mahbousa/domain/story/story_context.dart';

class RoomInfo {
  const RoomInfo(this.chapter, {required this.unlocked, required this.stars});

  final Chapter chapter;
  final bool unlocked;
  final int stars;
}

class StoryViewModel extends ChangeNotifier {
  StoryViewModel(this._repo) {
    _repo.addListener(notifyListeners);
  }

  final StoryRepository _repo;

  Character? get hero {
    final id = _repo.heroId;
    if (id == null) return null;
    for (final c in characters) {
      if (c.id == id) return c;
    }
    return null;
  }

  void chooseHero(Character c) => _repo.heroId = c.id;

  /// بيرجّع لاختيار الشخصية.
  void changeHero() => _repo.heroId = null;

  int get totalStars => _repo.totalStars;
  int get maxStars => chapters.length * 3;

  List<RoomInfo> get rooms => <RoomInfo>[
        for (var i = 0; i < chapters.length; i++)
          RoomInfo(chapters[i], unlocked: _repo.unlocked(i), stars: _repo.stars(chapters[i].id)),
      ];

  /// كل شي لازم لدق هالفصل.
  StoryContext contextFor(Chapter c) =>
      StoryContext(chapter: c, hero: hero ?? characters.first, level: _repo.playLevel);

  /// المستوى المختار (null = لسا ما اختار، بتطلع شاشة المستويات قبل الأبطال).
  AiLevel? get level => _repo.level;

  /// المستوى بالقصة الحالية (القديمة بدون مستوى: متوسط).
  AiLevel get playLevel => _repo.playLevel;

  void chooseLevel(AiLevel? l) => _repo.level = l;

  @override
  void dispose() {
    _repo.removeListener(notifyListeners);
    super.dispose();
  }
}
