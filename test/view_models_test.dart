import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/data/repositories/saved_match_repository.dart';
import 'package:mahbousa/data/repositories/settings_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/data/services/key_value_store.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/story/chapter.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/features/home/view_models/home_view_model.dart';
import 'package:mahbousa/ui/features/play/view_models/play_view_model.dart';
import 'package:mahbousa/ui/features/settings/view_models/settings_view_model.dart';
import 'package:mahbousa/ui/features/setup/view_models/character_picker_view_model.dart';
import 'package:mahbousa/ui/features/setup/view_models/theme_picker_view_model.dart';

Map<String, dynamic> _saved() => <String, dynamic>{
      'v': 1,
      'mode': 'vsComputer',
      'level': 'easy',
      'target': 5,
      'score': <int>[3, 1],
      'current': white,
      'lastMoves': <List<int>>[],
      'phase': 'roll',
      'board': BoardState.initial().toJson(),
      'theme': 'عرين العفريت',
      'players': <String>['hajji', 'imp'],
    };

Future<SettingsRepository> _settings() async {
  final s = SettingsRepository(InMemoryKeyValueStore());
  await s.load();
  return s;
}

void main() {
  group('HomeViewModel', () {
    test('describes the unfinished match and follows the repository', () async {
      final repo = SavedMatchRepository(InMemoryKeyValueStore());
      await repo.load();
      final vm = HomeViewModel(repo);
      expect(vm.resume, isNull);

      var notified = 0;
      vm.addListener(() => notified++);
      repo.save(_saved());
      expect(notified, 1);
      final r = vm.resume!;
      expect(r.line, 'ضد شيطان العتمة • 3 : 1');
      expect(r.data['phase'], 'roll');

      repo.clear();
      expect(vm.resume, isNull);
      vm.dispose();
    });
  });

  group('PlayViewModel', () {
    test('match length and unfinished match', () async {
      final repo = SavedMatchRepository(InMemoryKeyValueStore());
      await repo.load();
      final vm = PlayViewModel(repo);
      expect(vm.target, 5);
      expect(vm.hasUnfinishedMatch, isFalse);
      var notified = 0;
      vm.addListener(() => notified++);
      vm.selectTarget(7);
      expect(vm.target, 7);
      expect(notified, 1);
      repo.save(_saved());
      expect(vm.hasUnfinishedMatch, isTrue);
    });
  });

  group('ThemePickerViewModel', () {
    test('starts from and remembers the last board', () async {
      final settings = await _settings();
      settings.lastTheme = 2;
      final vm = ThemePickerViewModel(settings, StoryRepository(InMemoryKeyValueStore()));
      expect(vm.selected, 2);
      vm.select(4);
      expect(vm.selected, 4);
      expect(settings.lastTheme, 2);
      vm.confirm();
      expect(settings.lastTheme, 4);
    });
  });

  group('ThemePickerViewModel villain boards', () {
    test('a villain board shows up only after its chapter is won', () async {
      final settings = await _settings();
      final story = StoryRepository(InMemoryKeyValueStore());
      final ghoulBoard = pickerThemes.indexWhere((t) => t.name == 'مطبخ الغولة');
      expect(ghoulBoard, greaterThanOrEqualTo(boardThemes.length));
      var vm = ThemePickerViewModel(settings, story);
      expect(vm.available, List<int>.generate(boardThemes.length, (i) => i));
      vm.select(ghoulBoard);
      expect(vm.selected, isNot(ghoulBoard));

      story.record('kitchen', won: false, stars: 0);
      expect(ThemePickerViewModel(settings, story).isUnlocked(ghoulBoard), isFalse);
      story.record('kitchen', won: true, stars: 1);
      vm = ThemePickerViewModel(settings, story);
      expect(vm.available, contains(ghoulBoard));
      expect(vm.available.length, boardThemes.length + 1);
      vm.select(ghoulBoard);
      expect(vm.theme.name, 'مطبخ الغولة');
      vm.confirm();
      expect(ThemePickerViewModel(settings, story).selected, ghoulBoard);
    });

    test('a remembered board that is locked (or gone) falls back to the first', () async {
      final settings = await _settings();
      settings.lastTheme = pickerThemes.length - 1;
      expect(ThemePickerViewModel(settings, StoryRepository(InMemoryKeyValueStore())).selected, 0);
      settings.lastTheme = 99;
      expect(ThemePickerViewModel(settings, StoryRepository(InMemoryKeyValueStore())).selected, 0);
    });

    test('every story chapter but the last plays on its own villain board', () {
      for (final c in chapters.where((c) => c.villain.demon == 1)) {
        final theme = themeByName(c.themeName);
        expect(villainThemes, contains(theme), reason: c.id);
        expect(theme.image, c.villain.id, reason: c.id);
      }
    });
  });

  group('CharacterPickerViewModel', () {
    test('starts from and remembers the last characters', () async {
      final settings = await _settings();
      settings.lastPicks = <int>[2, 3];
      final vm = CharacterPickerViewModel(settings);
      expect(vm.picks, <int>[2, 3]);
      vm.choose(0, 1);
      expect(vm.picks, <int>[1, 3]);
      expect(settings.lastPicks, <int>[2, 3]);
      vm.confirm();
      expect(settings.lastPicks, <int>[1, 3]);
    });
  });

  group('SettingsViewModel', () {
    test('changes go to the repository', () async {
      final settings = await _settings();
      final vm = SettingsViewModel(settings);
      vm.setMusicOn(false);
      vm.setSfxVolume(0.3);
      vm.setVoiceOn(false);
      expect(settings.audio.musicOn, isFalse);
      expect(settings.audio.sfxVolume, 0.3);
      expect(settings.audio.voiceOn, isFalse);
      expect(vm.audio.sfxVolume, 0.3);
    });
  });
}
