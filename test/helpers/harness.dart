// تشغيل الشاشات بالاختبارات مع نسخ وهمية: تخزين بالذاكرة، بدون صوت، كمبيوتر بدون isolate.

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/app.dart';
import 'package:mahbousa/data/repositories/achievements_repository.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/data/repositories/lines_repository.dart';
import 'package:mahbousa/data/repositories/settings_repository.dart';
import 'package:mahbousa/domain/i18n/lang.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/data/services/audio_engine.dart';
import 'package:mahbousa/data/services/key_value_store.dart';
import 'package:mahbousa/domain/game/ai_player.dart';

class TestApp {
  TestApp._(this.store, this.settings, this.lines, this.audio, this.story, this.achievements);

  final InMemoryKeyValueStore store;
  final SettingsRepository settings;
  final LinesRepository lines;
  final AudioRepository audio;
  final StoryRepository story;
  final AchievementsRepository achievements;

  /// الاختبارات القديمة مكتوبة عالنص العربي، فالأساس هون عربي (التطبيق نفسه بيبلش إنجليزي).
  /// [lines]: جمل الشخصيات (فاضية بالأساس؛ اختبار بيحتاج الفقاعات بيعطي LinesRepository(rootBundle)).
  static Future<TestApp> create({Lang lang = Lang.ar, LinesRepository? lines}) async {
    final store = InMemoryKeyValueStore();
    final settings = SettingsRepository(store);
    await settings.load();
    settings.textLang = lang;
    final story = StoryRepository(store);
    await story.load();
    final audio = AudioRepository(engine: const SilentAudioEngine(), settings: settings);
    await audio.init();
    // بدون جمل محمّلة: الشخصيات بتتفاعل بالوجه بس (الاختبارات ما بتحتاج النصوص).
    final achievements = AchievementsRepository(store);
    await achievements.load();
    return TestApp._(
        store, settings, lines ?? LinesRepository(_EmptyBundle()), audio, story, achievements);
  }

  AppDependencies get dependencies => AppDependencies(
        settings: settings,
        lines: lines,
        audio: audio,
        ai: const InlineAiPlayer(),
        story: story,
        achievements: achievements,
      );

  /// بيفتح [screen] كأول شاشة بالتطبيق، بحجم شاشة جوال بالعرض.
  Future<void> pump(WidgetTester tester, Widget screen,
      {Size size = const Size(2400, 1080), double dpr = 2.5}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = dpr;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MahbousaApp(dependencies: dependencies, home: screen));
    await tester.pump();
  }
}

class _EmptyBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async => throw FlutterError('no assets in tests: $key');
}
