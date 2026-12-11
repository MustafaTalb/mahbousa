// قبل الدق: الساكن، الغرفة، الحكاية، اللعنة وقدرتك.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/domain/story/chapter.dart';
import 'package:mahbousa/domain/story/story_context.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';
import 'package:mahbousa/ui/core/widgets/avatar.dart';
import 'package:mahbousa/ui/core/widgets/menu_header.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/ui/features/game/views/game_screen.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_background.dart';
import 'package:mahbousa/ui/features/story/story_flow.dart';

class ChapterIntroScreen extends StatelessWidget {
  const ChapterIntroScreen({super.key, required this.story, this.replay = false});

  final StoryContext story;

  /// من شاشة الغرف (بعد القصة): بعد الربح بيرجع عالغرف بدل ما يكمّل القصة.
  final bool replay;

  BoardTheme get _theme => themeByName(story.chapter.themeName);

  void _start(BuildContext context) {
    context.read<AudioRepository>().play(Sound.click);
    final ch = story.chapter;
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => GameScreen(
        mode: GameMode.vsComputer,
        level: story.level,
        target: ch.target,
        theme: _theme,
        players: <Character>[story.hero, ch.villain],
        story: story,
        onStoryContinue: (ctx) {
          final nav = Navigator.of(ctx);
          if (replay) {
            nav.maybePop();
            return;
          }
          nav.pushReplacement(PageRouteBuilder<void>(
            transitionDuration: const Duration(milliseconds: 1200),
            pageBuilder: (c, a1, a2) => storyFlowScreen(ctx.read<StoryRepository>()),
            transitionsBuilder: (c, a, a2, child) => FadeTransition(opacity: a, child: child),
          ));
        },
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final ch = story.chapter;
    precacheTheme(context, _theme); // الطاولة جاهزة قبل ما يبلش الشوط (من الكاش إذا انحمّلت)
    // مشهد الفصل اللي بعدو وصورته: بينحمّلوا وقت الدق، فبيطلعوا فورًا لما يربح
    final next = chapters.indexOf(ch) + 1;
    if (!story.quick && next < chapters.length) precacheChapter(context, chapters[next]);
    final l = context.lang;
    final length = ch.target == 1
        ? l.t('دق واحد', 'One game')
        : l.t('الشوط لـ ${ch.target}', 'Match to ${ch.target}');
    return Scaffold(
      backgroundColor: MenuColors.bg,
      body: DecoratedBox(
        decoration: menuBackdrop,
        child: LayoutBuilder(builder: (context, box) {
          final portraitW = box.maxWidth * 0.46;
          return Stack(
            children: [
              // الساكن كبير عاليمين، بلا إطار، وبيذوب بالخلفية من طرف النص ومن فوق وتحت.
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                width: portraitW,
                child: _Portrait(character: ch.villain),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(Sp.l),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      MenuHeader(title: ch.room.of(l)),
                      Expanded(
                        child: Row(
                          children: [
                            SizedBox(width: portraitW * 0.82),
                            Expanded(
                              child: SingleChildScrollView(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(ch.villain.name.of(l),
                                        style: MenuText.titleStyle(42).copyWith(height: 1.7)),
                                    const SizedBox(height: Sp.s),
                                    Text(ch.intro.of(l),
                                        style: MenuText.small(color: MenuColors.bone, size: 17)
                                            .copyWith(height: 1.6)),
                                    const SizedBox(height: Sp.m),
                                    for (final c in ch.curses) ...[
                                      Text(
                                          l.t('اللعنة: ${curseName(c, l)}',
                                              'Curse: ${curseName(c, l)}'),
                                          style: MenuText.item(20, color: MenuColors.ember)),
                                      Text(curseDesc(c, l),
                                          style: MenuText.small(color: MenuColors.ash, size: 16)
                                              .copyWith(height: 1.5)),
                                      const SizedBox(height: Sp.s),
                                    ],
                                    const SizedBox(height: Sp.s),
                                    Text(length,
                                        style: MenuText.small(color: MenuColors.dim, size: 16)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Sp.s),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: SizedBox(
                          height: Sp.touch,
                          child: ElevatedButton(
                            key: const Key('chapter_start'),
                            style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF8E1010),
                                foregroundColor: Colors.white),
                            onPressed: () => _start(context),
                            child: Text(l.t('ادخل', 'Enter'), style: MenuText.item(22)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

/// صورة الساكن بلا إطار: واضحة بالنص، وبتذوب بالخلفية من الطرف اللي جنب النص ومن فوق وتحت.
class _Portrait extends StatelessWidget {
  const _Portrait({required this.character});

  final Character character;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // الصورة بطرف البداية (يمين بالعربي): التلاشي باتجاه النص.
    final toText = rtl ? Alignment.centerLeft : Alignment.centerRight;
    final fromEdge = rtl ? Alignment.centerRight : Alignment.centerLeft;
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (r) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x00FFFFFF), Colors.white, Colors.white, Color(0x00FFFFFF)],
        stops: [0, 0.14, 0.78, 1],
      ).createShader(r),
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => LinearGradient(
          begin: fromEdge,
          end: toText,
          colors: const [Colors.white, Colors.white, Color(0x00FFFFFF)],
          stops: const [0, 0.62, 1],
        ).createShader(r),
        // صورة كبيرة للشاشة (tool/intro_art.json)، وإذا لسا ما انعملت: صورة الكرت
        child: Image.asset(
          'assets/story/intro_${character.id}.webp',
          fit: BoxFit.cover,
          alignment: const Alignment(0, -0.3),
          filterQuality: FilterQuality.medium,
          errorBuilder: (context, e, s) => Image.asset(
            avatarAsset(character, Mood.laugh),
            fit: BoxFit.cover,
            alignment: const Alignment(0, -0.3),
            filterQuality: FilterQuality.medium,
            errorBuilder: (context, e, s) => ColoredBox(color: Color(character.bg)),
          ),
        ),
      ),
    );
  }
}
