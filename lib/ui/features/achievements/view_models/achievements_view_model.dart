// شاشة الإنجازات: كل إنجاز، انفتح ولا لأ، ووصفه (المخفي لحد ما تغلب الساكن).

import 'package:flutter/foundation.dart';

import 'package:mahbousa/data/repositories/achievements_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/domain/achievements/achievement.dart';
import 'package:mahbousa/domain/i18n/lang.dart';
import 'package:mahbousa/domain/story/chapter.dart';

typedef AchievementEntry = ({Achievement achievement, bool unlocked, Txt desc, String? progress});

class AchievementsViewModel extends ChangeNotifier {
  AchievementsViewModel(this._repo, this._story) {
    _repo.addListener(notifyListeners);
  }

  final AchievementsRepository _repo;
  final StoryRepository _story;

  static const Txt secret = Txt('سر من أسرار البيت.', 'A secret of the house.');

  int get count => _repo.count;
  int get total => Achievement.values.length;

  List<AchievementEntry> get entries => <AchievementEntry>[
        for (final a in Achievement.values) _entry(a),
      ];

  AchievementEntry _entry(Achievement a) {
    final unlocked = _repo.has(a);
    final v = a.villain;
    final hidden =
        !unlocked && v != null && !chapters.any((c) => c.villain.id == v && _story.stars(c.id) > 0);
    final progress = a == Achievement.carpenter && !unlocked
        ? '${_repo.khashabWins}/${AchievementsRepository.carpenterWins}'
        : null;
    return (achievement: a, unlocked: unlocked, desc: hidden ? secret : a.desc, progress: progress);
  }

  @override
  void dispose() {
    _repo.removeListener(notifyListeners);
    super.dispose();
  }
}
