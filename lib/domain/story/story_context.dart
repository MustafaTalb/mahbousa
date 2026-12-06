// كل اللي شاشة اللعب بحاجته لدق من وضع القصة.

import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/domain/story/ability.dart';
import 'package:mahbousa/domain/story/chapter.dart';

class StoryContext {
  const StoryContext(
      {required this.chapter, required this.hero, this.level = AiLevel.medium, this.quick = false});

  final Chapter chapter;
  final Character hero;

  /// مستوى السكان (بيختاره اللاعب قبل ما يبلّش القصة، وكل السكان عليه).
  final AiLevel level;

  /// مباراة سريعة ضد ساكن غلبته: لعنته وقدرة البطل متل القصة، بس ما بتنحسب بالتقدّم.
  final bool quick;

  Ability get ability => abilityOf(hero.id);
}
