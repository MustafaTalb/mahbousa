// التطبيق: الحقن (provider)، الثيم، الاتجاه من اليمين لليسار، ودورة حياة الموسيقى.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/data/repositories/achievements_repository.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/data/repositories/lines_repository.dart';
import 'package:mahbousa/data/repositories/settings_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/data/services/video_engine.dart';
import 'package:mahbousa/domain/game/ai_player.dart';
import 'package:mahbousa/ui/features/home/views/home_screen.dart';

/// كل اللي التطبيق بحاجته من طبقة البيانات والمنطق. بالاختبارات منحط نسخ وهمية.
class AppDependencies {
  const AppDependencies({
    required this.settings,
    required this.lines,
    required this.audio,
    required this.ai,
    required this.story,
    required this.achievements,
    required this.video,
  });

  final SettingsRepository settings;
  final LinesRepository lines;
  final AudioRepository audio;
  final AiPlayer ai;
  final StoryRepository story;
  final AchievementsRepository achievements;
  final VideoEngine video;

  /// بيلف [child] بالـ providers.
  Widget provide({required Widget child}) => MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsRepository>.value(value: settings),
          Provider<LinesRepository>.value(value: lines),
          Provider<AudioRepository>.value(value: audio),
          Provider<AiPlayer>.value(value: ai),
          ChangeNotifierProvider<StoryRepository>.value(value: story),
          ChangeNotifierProvider<AchievementsRepository>.value(value: achievements),
          Provider<VideoEngine>.value(value: video),
        ],
        child: child,
      );
}

class MahbousaApp extends StatefulWidget {
  const MahbousaApp({super.key, required this.dependencies, this.home = const HomeScreen()});

  final AppDependencies dependencies;

  /// أول شاشة (الاختبارات بتقدر تبدأ من شاشة تانية).
  final Widget home;

  @override
  State<MahbousaApp> createState() => _MahbousaAppState();
}

class _MahbousaAppState extends State<MahbousaApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final audio = widget.dependencies.audio;
    if (state == AppLifecycleState.resumed) {
      audio.appResumed();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      audio.appPaused();
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.dependencies.provide(
      child: MaterialApp(
        title: 'Mahbousa',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF6D4C41),
            brightness: Brightness.dark,
          ),
        ),
        builder: (context, child) => Directionality(
          textDirection: context.lang.isAr ? TextDirection.rtl : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        ),
        home: widget.home,
      ),
    );
  }
}
