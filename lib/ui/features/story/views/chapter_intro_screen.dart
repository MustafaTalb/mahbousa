// قبل الدق: الساكن، الغرفة، الحكاية، اللعنة وقدرتك.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/domain/story/ability.dart';
import 'package:mahbousa/domain/story/chapter.dart';
import 'package:mahbousa/domain/story/story_context.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';
import 'package:mahbousa/ui/core/widgets/avatar.dart';
import 'package:mahbousa/ui/core/widgets/menu_header.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/ui/features/game/views/game_screen.dart';
import 'package:mahbousa/ui/features/game/widgets/story_hud.dart';
import 'package:mahbousa/ui/features/story/story_flow.dart';

class ChapterIntroScreen extends StatelessWidget {
  const ChapterIntroScreen({super.key, required this.story, this.replay = false});

  final StoryContext story;

  /// من شاشة الغرف (بعد القصة): بعد الربح بيرجع عالغرف بدل ما يكمّل القصة.
  final bool replay;

  BoardTheme get _theme => <BoardTheme>[...boardThemes, ...infernalThemes]
      .firstWhere((t) => t.name == story.chapter.themeName, orElse: () => infernalThemes.first);

  void _start(BuildContext context) {
    context.read<AudioRepository>().play(Sound.click);
    final ch = story.chapter;
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => GameScreen(
        mode: GameMode.vsComputer,
        level: ch.level,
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
    final a = story.ability;
    final length = ch.target == 1 ? 'دق واحد' : 'الشوط لـ ${ch.target}';
    return Scaffold(
      backgroundColor: MenuColors.bg,
      body: DecoratedBox(
        decoration: menuBackdrop,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Sp.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MenuHeader(title: ch.room),
                const SizedBox(height: Sp.m),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LayoutBuilder(
                        builder: (context, box) => Avatar(
                          character: ch.villain,
                          mood: Mood.laugh,
                          size: (box.maxHeight * 0.8).clamp(80.0, 260.0),
                          circle: false,
                        ),
                      ),
                      const SizedBox(width: Sp.l),
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(ch.villain.name, style: MenuText.titleStyle(40)),
                              Text(ch.intro, style: MenuText.small(color: MenuColors.bone, size: 17).copyWith(height: 1.5)),
                              const SizedBox(height: Sp.m),
                              for (final c in ch.curses) ...[
                                Text('اللعنة: ${curseName(c)}', style: MenuText.item(20, color: MenuColors.ember)),
                                Text(curseDesc(c), style: MenuText.small(color: MenuColors.ash, size: 16)),
                                const SizedBox(height: Sp.s),
                              ],
                              Row(
                                children: [
                                  Icon(abilityIcon(a), color: const Color(0xFF80DEEA), size: 20),
                                  const SizedBox(width: Sp.xs),
                                  Text('قدرتك: ${abilityName(a)} ×${story.usesPerGame} بكل دق',
                                      style: MenuText.item(18, color: const Color(0xFF80DEEA))),
                                ],
                              ),
                              Text(abilityDesc(a), style: MenuText.small(color: MenuColors.ash, size: 16)),
                              if (story.extraUses > 0)
                                Text('البيت شفق عليك: مرة زيادة.', style: MenuText.small(color: MenuColors.gold, size: 15)),
                              const SizedBox(height: Sp.s),
                              Text(length, style: MenuText.small(color: MenuColors.dim, size: 16)),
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
                          backgroundColor: const Color(0xFF8E1010), foregroundColor: Colors.white),
                      onPressed: () => _start(context),
                      child: Text('ادخل', style: MenuText.item(22)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
