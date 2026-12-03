// نقطة البداية: بنبني الخدمات والـ repositories مرة وحدة وبنحقنهم بالتطبيق.

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'package:mahbousa/app.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/data/repositories/lines_repository.dart';
import 'package:mahbousa/data/repositories/saved_match_repository.dart';
import 'package:mahbousa/data/repositories/settings_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/data/services/audio_engine.dart';
import 'package:mahbousa/data/services/key_value_store.dart';
import 'package:mahbousa/domain/game/ai_player.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  final store = await SharedPreferencesStore.create();
  final settings = SettingsRepository(store);
  final savedMatch = SavedMatchRepository(store);
  final lines = LinesRepository(rootBundle);
  final story = StoryRepository(store);
  await Future.wait(<Future<void>>[settings.load(), savedMatch.load(), lines.load(), story.load()]);
  final audio = AudioRepository(engine: AudioPlayersEngine(), settings: settings);
  await audio.init().timeout(const Duration(seconds: 4), onTimeout: () {});

  runApp(MahbousaApp(
    dependencies: AppDependencies(
      settings: settings,
      savedMatch: savedMatch,
      lines: lines,
      audio: audio,
      ai: const IsolateAiPlayer(),
      story: story,
    ),
  ));
}
