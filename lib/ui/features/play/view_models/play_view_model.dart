// شاشات "العب": طول الشوط، وين صار بالقصة، وخصوم المباراة السريعة (روبو + سكان البيت اللي غلبهم).

import 'package:flutter/foundation.dart';

import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/domain/story/chapter.dart';

/// خصم بالمباراة السريعة: قوانين كلاسيك بلا لعنات.
@immutable
class QuickOpponent {
  const QuickOpponent(this.character, this.level, {this.chapter, this.unlocked = true});

  final Character character;
  final AiLevel level;

  /// فصل الساكن (لطاولته)، أو null لروبو.
  final Chapter? chapter;

  /// الساكن بينفتح بس بعد ما تغلبه بالقصة.
  final bool unlocked;
}

class PlayViewModel extends ChangeNotifier {
  PlayViewModel(this._story) {
    _story.addListener(notifyListeners);
  }

  final StoryRepository _story;

  static const List<int> lengths = <int>[3, 5, 7];

  int _target = 5;
  int get target => _target;

  void selectTarget(int value) {
    if (value == _target || !lengths.contains(value)) return;
    _target = value;
    notifyListeners();
  }

  /// بلّش القصة (اختار بطل).
  bool get storyStarted => _story.started;

  /// في فصل لسا ما انربح، فزر "كمّل" بيوصل عليه.
  bool get canContinueStory => storyStarted && !_story.finished;

  /// مثلًا: "الغولة • المطبخ"، أو null إذا ما في شي يتكمّل.
  String? get continueLine {
    final ch = _story.currentChapter;
    return storyStarted && ch != null ? '${ch.villain.name} • ${ch.room}' : null;
  }

  /// مؤقت للتجربة (طلب صاحب اللعبة): كل السكان مفتوحين بالمباراة السريعة. رجّعها false بعدين.
  static bool get unlockAllForTesting => true;

  /// روبو أول شي (عالأصعب)، وبعدين سكان البيت بالترتيب. شيطان العتمة سري: ما بيطلع هون أبدًا.
  List<QuickOpponent> get quickOpponents => <QuickOpponent>[
        const QuickOpponent(robot, AiLevel.hard),
        for (final ch in chapters)
          if (ch.villain.id != shaitan.id)
            QuickOpponent(ch.villain, _story.playLevel,
                chapter: ch, unlocked: unlockAllForTesting || _story.stars(ch.id) > 0),
      ];

  void resetStory() => _story.reset();

  @override
  void dispose() {
    _story.removeListener(notifyListeners);
    super.dispose();
  }
}
