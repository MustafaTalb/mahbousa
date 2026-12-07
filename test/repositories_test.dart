import 'dart:math';

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/i18n/lang.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/data/repositories/lines_repository.dart';
import 'package:mahbousa/data/repositories/settings_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/data/services/audio_engine.dart';
import 'package:mahbousa/data/services/key_value_store.dart';

/// Records what the repository asked the engine to do.
class RecordingAudioEngine implements AudioEngine {
  final List<String> calls = <String>[];
  bool musicPlaying = false;
  double musicVolume = -1;
  String? musicAsset;

  @override
  Future<void> init(List<String> effectAssets) async => calls.add('init ${effectAssets.length}');

  @override
  void playEffect(String asset, double volume) => calls.add('effect $asset $volume');

  @override
  Future<void> playVoice(String asset, double volume) async {
    calls.add('voice $asset $volume');
    final c = Completer<void>();
    pendingVoices.add(c);
    return c.future;
  }

  /// كل جملة بتضل "عم تنحكى" لحد ما الاختبار يخلّصها.
  final List<Completer<void>> pendingVoices = <Completer<void>>[];

  @override
  Future<void> setMusic(String asset, {required bool playing, required double volume}) async {
    musicPlaying = playing;
    musicVolume = volume;
    musicAsset = asset;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SettingsRepository', () {
    test('defaults, then persists audio settings and last picks', () async {
      final store = InMemoryKeyValueStore();
      final repo = SettingsRepository(store);
      await repo.load();
      expect(repo.audio.musicOn, isTrue);
      expect(repo.audio.sfxVolume, 0.9);
      expect(repo.lastTheme, 0);
      expect(repo.lastPicks, <int>[0, 1]);

      var notified = 0;
      repo.addListener(() => notified++);
      repo.updateAudio(repo.audio.copyWith(musicOn: false, voiceVolume: 0.4));
      repo.lastTheme = 3;
      repo.lastPicks = <int>[2, 1];
      expect(notified, 1);

      final again = SettingsRepository(store);
      await again.load();
      expect(again.audio.musicOn, isFalse);
      expect(again.audio.voiceVolume, 0.4);
      expect(again.lastTheme, 3);
      expect(again.lastPicks, <int>[2, 1]);
    });
  });

  group('voice language', () {
    test('follows the text language until it is set, then persists', () async {
      final store = InMemoryKeyValueStore();
      final repo = SettingsRepository(store);
      await repo.load();
      expect(repo.voiceLang, Lang.en);
      await store.setString('text_lang', 'ar');
      final ar = SettingsRepository(store);
      await ar.load();
      expect(ar.voiceLang, Lang.ar);
      ar.voiceLang = Lang.en;
      final again = SettingsRepository(store);
      await again.load();
      expect(again.textLang, Lang.ar);
      expect(again.voiceLang, Lang.en);
    });
  });

  group('LinesRepository', () {
    test('loads lines.json and picks a line for a character event', () async {
      final repo = LinesRepository(rootBundle);
      await repo.load();
      final line = repo.pick('hajji', 'pinned');
      expect(line, isNotNull);
      expect(line!.id, startsWith('hajji_pinned'));
      expect(repo.pick('nobody', 'pinned'), isNull);
    });

    test('lines with two forms: feminine to a girl, masculine otherwise', () async {
      final repo = LinesRepository(rootBundle, random: Random(1));
      await repo.load();
      for (var i = 0; i < 30; i++) {
        expect(repo.pick('shumu', 'win', toFemale: true)!.id, 'shumu_win_1_f');
        expect(repo.pick('shumu', 'win')!.id, 'shumu_win_1');
        final g = repo.pick('fahad', 'gloat', toFemale: true)!;
        expect(g.to, isNot('m'));
        expect(repo.pick('fahad', 'gloat')!.to, isNot('f'));
      }
    });
  });

  group('AudioRepository', () {
    late SettingsRepository settings;
    late RecordingAudioEngine engine;
    late AudioRepository audio;

    setUp(() async {
      settings = SettingsRepository(InMemoryKeyValueStore());
      await settings.load();
      engine = RecordingAudioEngine();
      audio = AudioRepository(engine: engine, settings: settings);
      await audio.init();
      settings.voiceLang = Lang.ar;
    });

    test('English voices come from voices_en; laughs have no language', () {
      settings.voiceLang = Lang.en;
      audio.voice('laugh_shaitan');
      expect(engine.calls, contains('voice voices/laugh_shaitan.ogg 1.0'));
    });

    test('a line with no English clip is spoken in Arabic', () {
      final only =
          AudioRepository(engine: engine, settings: settings, englishClips: {'hajji_win_1'});
      settings.voiceLang = Lang.en;
      only.voice('hajji_win_2');
      expect(engine.calls, contains('voice voices/hajji_win_2.ogg 1.0'));
    });

    test('English voice path', () async {
      settings.voiceLang = Lang.en;
      audio.voice('hajji_win_1');
      expect(engine.calls, contains('voice voices_en/hajji_win_1.ogg 1.0'));
    });

    test('effects and voices follow the settings', () {
      audio.play(Sound.click);
      audio.voice('hajji_win_1');
      expect(engine.calls, contains('effect sounds/click.wav 0.9'));
      expect(engine.calls, contains('voice voices/hajji_win_1.ogg 1.0'));

      engine.calls.clear();
      settings.updateAudio(settings.audio.copyWith(sfxOn: false, voiceOn: false));
      audio.play(Sound.click);
      audio.voice('hajji_win_1');
      expect(engine.calls, isEmpty);
    });

    test(
        'voices take turns: the second waits for the first, the bubble callback fires at its start',
        () async {
      final started = <String>[];
      audio.voice('a', onStart: () => started.add('a'));
      audio.voice('b', onStart: () => started.add('b'));
      expect(started, <String>['a']);
      expect(engine.calls.where((c) => c.startsWith('voice')), <String>['voice voices/a.ogg 1.0']);
      engine.pendingVoices.first.complete();
      await Future<void>.delayed(AudioRepository.voiceGap + const Duration(milliseconds: 50));
      expect(started, <String>['a', 'b']);
      expect(engine.calls.where((c) => c.startsWith('voice')).last, 'voice voices/b.ogg 1.0');
      engine.pendingVoices.last.complete();
    });

    test('menu music: plays on menus, pauses in game and when the app is paused, follows volume',
        () async {
      expect(engine.musicPlaying, isTrue);
      audio.setInGame(true);
      expect(engine.musicPlaying, isFalse);
      audio.setInGame(false);
      expect(engine.musicPlaying, isTrue);
      audio.appPaused();
      expect(engine.musicPlaying, isFalse);
      audio.appResumed();
      expect(engine.musicPlaying, isTrue);
      settings.updateAudio(settings.audio.copyWith(musicVolume: 0.2));
      expect(engine.musicVolume, 0.2);
      settings.updateAudio(settings.audio.copyWith(musicOn: false));
      expect(engine.musicPlaying, isFalse);
    });

    test('story duel: the room music plays quieter, the menu music comes back after', () async {
      settings.updateAudio(settings.audio.copyWith(musicVolume: 0.5));
      audio.setInGame(true, music: AudioRepository.storyMusic('abyss'));
      expect(engine.musicAsset, 'music/story_abyss.ogg');
      expect(engine.musicPlaying, isTrue);
      expect(engine.musicVolume, closeTo(0.5 * AudioRepository.gameMusicFactor, 1e-9));
      audio.appPaused();
      expect(engine.musicPlaying, isFalse);
      audio.appResumed();
      expect(engine.musicPlaying, isTrue);
      audio.setInGame(false);
      expect(engine.musicAsset, 'music/bg.ogg');
      expect(engine.musicPlaying, isTrue);
      expect(engine.musicVolume, 0.5);
    });
  });

  test('StoryRepository keeps the story level; a new story asks again', () async {
    final store = InMemoryKeyValueStore();
    final repo = StoryRepository(store);
    expect(repo.level, isNull);
    expect(repo.playLevel, AiLevel.medium);
    repo.level = AiLevel.hard;
    repo.heroId = 'hajji';
    final again = StoryRepository(store);
    await again.load();
    expect(again.level, AiLevel.hard);
    again.reset();
    expect(again.level, isNull);
  });
}
