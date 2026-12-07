// مشهد بين المراحل: صور بتتحرك ببطء (تقريب وانزلاق) وحكاية بتطلع تحتها.
// لمسة بتكمّل الجملة أو بتنقل للصورة اللي بعدها، و"تخطّى" بيخلّص المشهد.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/domain/story/scenes.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';

class CutsceneScreen extends StatefulWidget {
  const CutsceneScreen({super.key, required this.scene, required this.next});

  final StoryScene scene;

  /// الشاشة اللي بعد المشهد (بتحل محله).
  final Widget Function() next;

  /// كم بتضل كل صورة إذا ما لمست شي.
  static const Duration panelTime = Duration(milliseconds: 7500);

  @override
  State<CutsceneScreen> createState() => _CutsceneScreenState();
}

class _CutsceneScreenState extends State<CutsceneScreen> with TickerProviderStateMixin {
  late final AnimationController _panel =
      AnimationController(vsync: this, duration: CutsceneScreen.panelTime)
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) _advance();
        });
  late final AnimationController _text =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  int _index = 0;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final p in widget.scene.panels) {
      precacheImage(AssetImage(p.image), context, onError: (e, s) {});
    }
  }

  void _start() {
    _panel.forward(from: 0);
    _text.forward(from: 0);
  }

  void _advance() {
    if (_done) return;
    if (_index + 1 >= widget.scene.panels.length) {
      _finish();
      return;
    }
    setState(() => _index++);
    _start();
  }

  void _tap() {
    if (_text.value < 1) {
      _text.value = 1;
      return;
    }
    context.read<AudioRepository>().play(Sound.click);
    _advance();
  }

  void _finish() {
    if (_done) return;
    _done = true;
    context.read<StoryRepository>().markSeen(widget.scene.id);
    Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 900),
      pageBuilder: (c, a1, a2) => widget.next(),
      transitionsBuilder: (c, a, a2, child) => FadeTransition(opacity: a, child: child),
    ));
  }

  @override
  void dispose() {
    _panel.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final panel = widget.scene.panels[_index];
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 1100),
              child: _Picture(
                  key: ValueKey<int>(_index), image: panel.image, panel: _panel, index: _index),
            ),
            // عتمة بالأطراف وتحت لتنقرا الحكاية
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  radius: 1.1,
                  colors: [Color(0x00000000), Color(0xAA000000)],
                  stops: [0.55, 1],
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0xE6000000), Color(0x00000000)],
                  stops: [0, 0.45],
                ),
              ),
            ),
            Positioned(
              left: Sp.xxl,
              right: Sp.xxl,
              bottom: Sp.l,
              child: SafeArea(
                top: false,
                child: AnimatedBuilder(
                  animation: _text,
                  builder: (context, _) =>
                      _Caption(text: panel.text.of(context.lang), t: _text.value),
                ),
              ),
            ),
            PositionedDirectional(
              top: Sp.s,
              end: Sp.s,
              child: SafeArea(
                child: TextButton(
                  key: const Key('cutscene_skip'),
                  onPressed: _finish,
                  child: Text(context.lang.t('تخطّى', 'Skip'),
                      style: MenuText.small(color: MenuColors.ash, size: 17)),
                ),
              ),
            ),
            // نقاط الصور
            PositionedDirectional(
              top: Sp.m,
              start: Sp.l,
              child: SafeArea(
                child: Row(
                  children: [
                    for (var i = 0; i < widget.scene.panels.length; i++)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i == _index ? MenuColors.ember : const Color(0x55EFE6D4),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// الصورة بتقرّب وبتنزلق شوي شوي (كل صورة باتجاه).
class _Picture extends StatelessWidget {
  const _Picture({super.key, required this.image, required this.panel, required this.index});

  final String image;
  final Animation<double> panel;
  final int index;

  @override
  Widget build(BuildContext context) {
    final dir = index.isEven ? 1.0 : -1.0;
    return AnimatedBuilder(
      animation: panel,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(panel.value);
        return Transform.scale(
          scale: 1.04 + 0.10 * t,
          alignment: Alignment(dir * (0.6 - 1.2 * t), 0),
          child: child,
        );
      },
      child: Image.asset(
        image,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        // لسا ما في صورة: ضو شمعة بالعتمة.
        errorBuilder: (context, e, s) => const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, 0.2),
              radius: 0.9,
              colors: [Color(0xFF3A1A0C), Color(0xFF0A0405), Colors.black],
              stops: [0, 0.5, 1],
            ),
          ),
        ),
      ),
    );
  }
}

/// الحكاية: بتطلع كلمة كلمة.
class _Caption extends StatelessWidget {
  const _Caption({required this.text, required this.t});

  final String text;
  final double t;

  @override
  Widget build(BuildContext context) {
    final words = text.split(' ');
    final shown = (words.length * t).ceil().clamp(0, words.length);
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: words.take(shown).join(' ')),
        // الباقي شفاف لحتى ما يتحرك السطر وهو عم يطلع
        TextSpan(
          text: shown < words.length ? ' ${words.skip(shown).join(' ')}' : '',
          style: const TextStyle(color: Color(0x00000000)),
        ),
      ]),
      textAlign: TextAlign.center,
      style: MenuText.item(24, color: MenuColors.bone).copyWith(
        height: 1.5,
        shadows: const [Shadow(color: Colors.black, blurRadius: 12)],
      ),
    );
  }
}
