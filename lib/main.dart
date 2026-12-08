// نقطة البداية: بنبني الخدمات والـ repositories مرة وحدة وبنحقنهم بالتطبيق.

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'package:mahbousa/app.dart';
import 'package:mahbousa/data/repositories/achievements_repository.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/data/repositories/lines_repository.dart';
import 'package:mahbousa/data/repositories/settings_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/data/services/audio_engine.dart';
import 'package:mahbousa/data/services/key_value_store.dart';
import 'package:mahbousa/data/services/video_engine.dart';
import 'package:mahbousa/domain/game/ai_player.dart';
import 'package:mahbousa/ui/features/home/views/home_screen.dart';
import 'package:mahbousa/ui/features/intro/views/intro_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // صور الشخصيات لحالها (13 × 6 مزاجات) بتعبّي الـ 100 MB الافتراضية وبتطحش صور الطاولات،
  // فكانت الطاولة تتأخر أول الشوط. 300 MB بتساع الكل.
  PaintingBinding.instance.imageCache.maximumSizeBytes = 300 << 20;
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  final store = await SharedPreferencesStore.create();
  final settings = SettingsRepository(store);
  // الشوط ما عاد ينحفظ: بنمسح مفتاح الحفظ القديم.
  unawaited(store.remove('savedMatch'));
  final lines = LinesRepository(rootBundle);
  final story = StoryRepository(store);
  final achievements = AchievementsRepository(store);
  await Future.wait(<Future<void>>[
    settings.load(),
    lines.load(),
    story.load(),
    achievements.load(),
  ]);
  final audio = AudioRepository(
      engine: AudioPlayersEngine(),
      settings: settings,
      englishClips: await AudioRepository.englishClipsIn(rootBundle));
  // أول مرة: فيلم المقدمة قبل القائمة، والموسيقى ساكتة لحتى يخلص.
  final firstRun = !settings.introSeen;
  if (firstRun) audio.setFilm(true);
  await audio.init().timeout(const Duration(seconds: 4), onTimeout: () {});

  runApp(MahbousaApp(
    dependencies: AppDependencies(
      settings: settings,
      lines: lines,
      audio: audio,
      ai: const IsolateAiPlayer(),
      story: story,
      achievements: achievements,
      video: const VideoPlayerEngine(),
    ),
    home: firstRun ? const IntroScreen(firstRun: true) : const HomeScreen(),
  ));
}
