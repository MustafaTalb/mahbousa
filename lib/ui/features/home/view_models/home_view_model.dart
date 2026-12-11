// الشاشة الرئيسية: إذا القصة بلّشت وما خلصت، زر "كمّل القصة" بيوصل محل ما وقف.

import 'package:flutter/foundation.dart';

import 'package:mahbousa/data/repositories/achievements_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/domain/achievements/achievement.dart';
import 'package:mahbousa/domain/i18n/lang.dart';
import 'package:mahbousa/domain/models/character.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel(this._story, this._achievements) {
    _story.addListener(notifyListeners);
    _achievements.addListener(notifyListeners);
  }

  final StoryRepository _story;
  final AchievementsRepository _achievements;

  bool get testUnlock => _story.testUnlock;

  /// الزر المخفي (7 كبسات عالاسم): بيفتح أو بيقفل كلشي للتجربة. بيرجّع الحالة الجديدة.
  bool toggleTestUnlock() {
    _story.testUnlock = !_story.testUnlock;
    return _story.testUnlock;
  }

  /// مثلًا: "3 من 15".
  String achievementsLine(Lang l) => l.t('${_achievements.count} من ${Achievement.values.length}',
      '${_achievements.count} of ${Achievement.values.length}');

  /// مثلًا: "الغولة • المطبخ"، أو null إذا القصة ما بلّشت أو خلصت.
  String? continueStoryLine(Lang l) {
    final ch = _story.currentChapter;
    return _story.started && ch != null ? '${ch.villain.name.of(l)} • ${ch.room.of(l)}' : null;
  }

  /// الشموع المطفية بالغرفة (ساكن مغلوب = شمعة)، وكم منهن انطفوا قبل (الباقي بينطفى قدامك).
  int get candlesOut => _story.candlesOut;
  int get candlesSeen => _story.candlesSeen;
  void markCandlesSeen() => _story.markCandlesSeen();

  /// ساكن القصة الحالي (بيحكي لما يتغيّر المستوى)، إلا شيطان العتمة: سر.
  Character? get taunter {
    final ch = _story.currentChapter;
    if (!_story.started || ch == null || ch.villain.id == 'shaitan') return null;
    return ch.villain;
  }

  @override
  void dispose() {
    _story.removeListener(notifyListeners);
    _achievements.removeListener(notifyListeners);
    super.dispose();
  }
}
