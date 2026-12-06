// بيراقب الشوط ليعرف شو انكسب من إنجازات (الحبس، الجوع، الوقت، النتيجة).

import 'package:mahbousa/domain/achievements/achievement.dart';
import 'package:mahbousa/domain/game/engine.dart';

class AchievementTracker {
  AchievementTracker({this.villainId, this.vsRobot = false, this.twoPlayers = false});

  /// البطل دايمًا الأبيض (ضد الكمبيوتر).
  static const int hero = white;

  /// ساكن القصة (أو null).
  final String? villainId;
  final bool vsRobot;

  /// لاعبين على نفس التلفون: بس إنجاز "قعدة رفقات".
  final bool twoPlayers;

  bool _heroPinned = false;
  bool _eaten = false;
  bool _timedOut = false;
  int _maxBehind = 0;

  void newMatch() {
    _eaten = false;
    _timedOut = false;
    _maxBehind = 0;
    newGame();
  }

  void newGame() => _heroPinned = false;

  /// بعد كل نقلة.
  Set<Achievement> onBoard(BoardState b) {
    if (twoPlayers) return const <Achievement>{};
    if (b.pin.contains(hero)) _heroPinned = true;
    final held = b.pin.where((c) => c == 1 - hero).length;
    return held >= 3 ? const <Achievement>{Achievement.jailer} : const <Achievement>{};
  }

  void onEaten() => _eaten = true;
  void onTimeout() => _timedOut = true;

  /// آخر الدق: [score] بعد ما انحسبت نقاطه.
  Set<Achievement> onGameEnd(GameResult r, List<int> score, int target) {
    final out = <Achievement>{};
    final matchOver = score[r.winner] >= target;
    if (twoPlayers) {
      if (matchOver) out.add(Achievement.friends);
      return out;
    }
    final behind = score[1 - hero] - score[hero];
    if (behind > _maxBehind) _maxBehind = behind;
    if (r.winner != hero) return out;
    if (r.kind == WinKind.khashab) out.add(Achievement.khashab);
    if (r.kind == WinKind.mars) out.add(Achievement.mars);
    if (!_heroPinned) out.add(Achievement.free);
    if (matchOver) {
      if (_maxBehind >= 2) out.add(Achievement.comeback);
      if (vsRobot) out.add(Achievement.robot);
      if (villainId == 'ghoula' && !_eaten) out.add(Achievement.ghoula);
      if (villainId == 'abulwaqt' && !_timedOut) out.add(Achievement.clock);
    }
    return out;
  }
}
