// كل اللي شاشة اللعب بحاجته لدق من وضع القصة.

import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/domain/story/ability.dart';
import 'package:mahbousa/domain/story/chapter.dart';

class StoryContext {
  const StoryContext({required this.chapter, required this.hero, this.extraUses = 0});

  final Chapter chapter;
  final Character hero;

  /// +1 بعد 3 خسارات قدام نفس الساكن.
  final int extraUses;

  Ability get ability => abilityOf(hero.id);
  int get usesPerGame => baseUses(ability) + extraUses;
}
