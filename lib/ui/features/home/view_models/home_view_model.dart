// الشاشة الرئيسية: إذا القصة بلّشت وما خلصت، زر "كمّل القصة" بيوصل محل ما وقف.

import 'package:flutter/foundation.dart';

import 'package:mahbousa/data/repositories/story_repository.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel(this._story) {
    _story.addListener(notifyListeners);
  }

  final StoryRepository _story;

  /// مثلًا: "الغولة • المطبخ"، أو null إذا القصة ما بلّشت أو خلصت.
  String? get continueStoryLine {
    final ch = _story.currentChapter;
    return _story.started && ch != null ? '${ch.villain.name} • ${ch.room}' : null;
  }

  @override
  void dispose() {
    _story.removeListener(notifyListeners);
    super.dispose();
  }
}
