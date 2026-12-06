// وين بيوصل اللاعب لما يفوت عالقصة أو يربح مرحلة:
// اختيار الشخصية -> مشهد -> بداية الفصل -> الدق -> مشهد -> ... -> النهاية -> شاشة الغرف.

import 'package:flutter/widgets.dart';

import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/domain/story/chapter.dart';
import 'package:mahbousa/domain/story/scenes.dart';
import 'package:mahbousa/domain/story/story_context.dart';
import 'package:mahbousa/ui/features/story/views/chapter_intro_screen.dart';
import 'package:mahbousa/ui/features/story/views/cutscene_screen.dart';
import 'package:mahbousa/ui/features/story/views/story_screen.dart';

StoryContext storyContextFor(StoryRepository repo, Chapter c) => StoryContext(
      chapter: c,
      hero: characterById(repo.heroId ?? characters.first.id),
      level: repo.playLevel,
    );

/// الشاشة الجاية بالقصة حسب التقدّم المحفوظ.
Widget storyFlowScreen(StoryRepository repo) {
  if (repo.heroId == null) return const StoryScreen();
  // وضع التجربة: شاشة الغرف دغري، وكل غرفة مفتوحة.
  if (repo.testUnlock) return const StoryScreen();
  final i = repo.currentIndex;
  if (i == null) {
    // خلصت القصة: النهاية مرة وحدة، وبعدها شاشة الغرف.
    if (!repo.seen(epilogue.id)) {
      return CutsceneScreen(scene: epilogue, next: () => const StoryScreen());
    }
    return const StoryScreen();
  }
  final ch = chapters[i];
  Widget intro() => ChapterIntroScreen(story: storyContextFor(repo, ch));
  final scene = scenesBefore[ch.id];
  if (scene != null && !repo.seen(scene.id)) return CutsceneScreen(scene: scene, next: intro);
  return intro();
}
