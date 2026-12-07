// شاشات "العب": طول الشوط، وين صار بالقصة، وخصوم المباراة السريعة (روبو + سكان البيت اللي غلبهم).

import 'package:flutter/foundation.dart';

import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/i18n/lang.dart';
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
  String? continueLine(Lang l) {
    final ch = _story.currentChapter;
    return storyStarted && ch != null ? '${ch.villain.name.of(l)} • ${ch.room.of(l)}' : null;
  }

  /// روبو أول شي (عالأصعب)، وبعدين سكان البيت بالترتيب. الساكن بينفتح بس بعد ما تغلبه بالقصة
  /// (ولو مرة، وبيضل مفتوح مع قصة جديدة). شيطان العتمة سري: ما إلو كرت أبدًا لحد ما تغلبه.
  /// وضع التجربة (زر مخفي بالرئيسية) بيفتح الكل.
  List<QuickOpponent> get quickOpponents => <QuickOpponent>[
        const QuickOpponent(robot, AiLevel.hard),
        for (final ch in chapters)
          if (ch.villain.id != shaitan.id || _open(ch))
            QuickOpponent(ch.villain, _story.playLevel, chapter: ch, unlocked: _open(ch)),
      ];

  bool _open(Chapter ch) => _story.testUnlock || _story.beaten(ch.id);

  void resetStory() => _story.reset();

  @override
  void dispose() {
    _story.removeListener(notifyListeners);
    super.dispose();
  }
}
