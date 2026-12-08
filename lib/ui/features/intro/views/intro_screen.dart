// فيلم المقدمة "التلفون": أول مرة بتنفتح اللعبة (ومن الإعدادات بأي وقت). عربي، أو إنجليزي إذا
// لغة الكتابة إنجليزي. بينكبس "تخطّي" أو زر الرجوع، ولما يخلص بيروح عالقائمة.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/data/repositories/settings_repository.dart';
import 'package:mahbousa/data/services/video_engine.dart';
import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';
import 'package:mahbousa/ui/features/home/views/home_screen.dart';

/// ملف الفيلم حسب اللغة (tool/intro/).
String introAsset(Lang lang) => 'assets/intro/intro_${lang.isAr ? 'ar' : 'en'}.mp4';

class IntroScreen extends StatefulWidget {
  /// [firstRun]: أول فتحة للعبة، بعده القائمة بتحل محلّه. غير هيك (من الإعدادات) بيرجع لورا.
  const IntroScreen({super.key, this.firstRun = false});

  final bool firstRun;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> with WidgetsBindingObserver {
  late final AudioRepository _audio = context.read<AudioRepository>();
  late final VideoClip _clip;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _audio.setFilm(true);
    _clip = context.read<VideoEngine>().open(introAsset(context.langNow))..addListener(_changed);
    _clip.start();
  }

  void _changed() {
    if (_clip.ended) {
      _finish();
    } else if (mounted) {
      setState(() {});
    }
  }

  void _finish() {
    if (_done || !mounted) return;
    _done = true;
    context.read<SettingsRepository>().introSeen = true;
    _audio.setFilm(false);
    final nav = Navigator.of(context);
    if (widget.firstRun) {
      nav.pushReplacement(PageRouteBuilder<void>(
        pageBuilder: (_, __, ___) => const HomeScreen(),
        transitionDuration: const Duration(milliseconds: 600),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
      ));
    } else {
      nav.pop(); // مش maybePop: الـ PopScope تبعنا بيرفضها
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _clip.setPaused(true);
    if (state == AppLifecycleState.resumed) _clip.setPaused(false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clip.removeListener(_changed);
    _clip.dispose();
    if (!_done) _audio.setFilm(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.lang;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish();
      },
      child: Scaffold(
        backgroundColor: MenuColors.bg,
        body: Stack(
          children: <Widget>[
            Center(
              child: _clip.ready
                  ? AspectRatio(aspectRatio: _clip.aspectRatio, child: _clip.view())
                  : const SizedBox.shrink(),
            ),
            PositionedDirectional(
              top: Sp.m,
              end: Sp.m,
              child: SafeArea(
                child: TextButton(
                  key: const Key('intro_skip'),
                  onPressed: _finish,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(Sp.touch * 2, Sp.touch),
                    backgroundColor: MenuColors.bg.withValues(alpha: 0.45),
                  ),
                  child: Text(l.t('تخطّي', 'Skip'), style: MenuText.small(color: MenuColors.ash)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
