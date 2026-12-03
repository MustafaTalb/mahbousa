import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/data/services/key_value_store.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/domain/story/ability.dart';
import 'package:mahbousa/domain/story/chapter.dart';
import 'package:mahbousa/domain/story/stars.dart';
import 'package:mahbousa/domain/story/story_context.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';

void main() {
  test('eight chapters, each villain in the roster, themes exist', () {
    expect(chapters, hasLength(8));
    final themeNames = <String>{for (final t in allThemes) t.name};
    for (final c in chapters) {
      expect(characterById(c.villain.id), same(c.villain));
      expect(themeNames, contains(c.themeName));
    }
    for (final c in chapters) {
      expect(File('assets/${AudioRepository.storyMusic(c.id)}').existsSync(), isTrue, reason: c.id);
    }
    expect(chapters.first.target, 1);
    expect(chapters.first.tutorial, isTrue);
    final ankabut = chapters[6];
    expect(ankabut.villain.id, 'ankabut');
    expect(ankabut.curses, <Curse>{Curse.web});
    // كل لعنة لساكن واحد بس (العتمة بتنعاد مع الشيطان، بطلب الأونر).
    final seen = <Curse>{};
    for (final c in chapters.take(chapters.length - 1)) {
      for (final k in c.curses) {
        expect(seen.add(k), isTrue, reason: '${c.id} repeats $k');
      }
    }
    // المرحلة الأخيرة: شيطان العتمة، الأصعب.
    final last = chapters.last;
    expect(last.villain, same(shaitan));
    expect(last.level, AiLevel.hard);
    expect(last.target, 3);
    expect(last.curses, <Curse>{Curse.darkness, Curse.possession});
    // الحفظ القديم: المارد القديم صار شيطان العتمة.
    expect(characterById('marid'), same(shaitan));
  });

  test('stars', () {
    expect(starsFor(score: <int>[2, 0], hadBigWin: false), 2);
    expect(starsFor(score: <int>[2, 1], hadBigWin: false), 1);
    expect(starsFor(score: <int>[2, 1], hadBigWin: true), 3);
    expect(starsFor(score: <int>[1, 2], hadBigWin: true), 0);
  });

  test('abilities', () {
    expect(abilityOf('hajji'), Ability.patience);
    expect(abilityOf('fahad'), Ability.calculation);
    expect(abilityOf('nimer'), Ability.daring);
    expect(abilityOf('yasmin'), Ability.luck);
    expect(abilityOf('umabed'), Ability.luck); // الحفظ القديم
    expect(baseUses(Ability.calculation), 2);
    expect(baseUses(Ability.patience), 1);
    expect(calculationOptions(1, 6), <(int, int)>[(2, 6), (1, 5)]);
    expect(calculationOptions(3, 3), <(int, int)>[(4, 3), (2, 3)]);
    final ctx = StoryContext(chapter: chapters[1], hero: characters[1], extraUses: 1);
    expect(ctx.usesPerGame, 3);
  });

  test('repository: unlocking, best stars, losses, persistence', () async {
    final store = InMemoryKeyValueStore();
    final repo = StoryRepository(store);
    await repo.load();
    expect(repo.unlocked(0), isTrue);
    expect(repo.unlocked(1), isFalse);
    repo.record('diwan', won: true, stars: 1);
    expect(repo.unlocked(1), isTrue);
    repo.record('diwan', won: true, stars: 3);
    repo.record('diwan', won: true, stars: 2);
    expect(repo.stars('diwan'), 3);
    for (var i = 0; i < 2; i++) {
      repo.record('kitchen', won: false, stars: 0);
    }
    expect(repo.extraUses('kitchen'), 0);
    repo.record('kitchen', won: false, stars: 0);
    expect(repo.extraUses('kitchen'), 1);
    repo.heroId = 'nimer';

    final again = StoryRepository(store);
    await again.load();
    expect(again.heroId, 'nimer');
    expect(again.stars('diwan'), 3);
    expect(again.losses('kitchen'), 3);
    expect(again.totalStars, 3);
  });
}
