// كرت نتيجة الدق/الشوط.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/ui/core/theme/bronze.dart';
import 'package:mahbousa/ui/core/widgets/controls.dart';
import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';
import 'package:mahbousa/ui/core/widgets/avatar.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/ui/features/game/widgets/action_button.dart';
import 'package:mahbousa/ui/features/game/widgets/game_colors.dart';

class ResultOverlay extends StatelessWidget {
  const ResultOverlay(
      {super.key,
      required this.viewModel,
      required this.players,
      required this.progress,
      this.onContinue});

  /// القصة: "كمّل" للمرحلة الجاية بعد الربح.
  final VoidCallback? onContinue;

  final GameViewModel viewModel;
  final List<Character> players;

  /// 0..1: ظهور الكرت.
  final double progress;

  @override
  Widget build(BuildContext context) {
    final l = context.lang;
    final r = viewModel.lastResult;
    final over = viewModel.phase == Phase.gameOver || viewModel.phase == Phase.matchOver;
    if (r == null || !over) return const SizedBox.shrink();
    final matchOver = viewModel.phase == Phase.matchOver;
    final v = progress;
    final fade = Curves.easeOut.transform(min(1.0, v * 2));
    final scale = 0.3 + 0.7 * Curves.elasticOut.transform(v);
    final khashab = r.kind == WinKind.khashab;
    return Positioned.fill(
      child: Container(
        color: Color.fromARGB((170 * fade).round(), 0, 0, 0),
        alignment: Alignment.center,
        child: SingleChildScrollView(
          child: Opacity(
            opacity: fade,
            child: Transform.scale(
              scale: scale,
              child: Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(18),
                constraints: const BoxConstraints(maxWidth: 420),
                decoration: BoxDecoration(
                  color: dialogFill,
                  borderRadius: BorderRadius.circular(Sp.m),
                  border: Border.all(
                      color: khashab ? bronzeLight : bronzeLine, width: khashab ? 2.5 : 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: (khashab ? GameColors.gold : Colors.black).withAlpha(120),
                      blurRadius: khashab ? 30 : 12,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Avatar(character: players[r.winner], mood: Mood.laugh, size: 64),
                    const SizedBox(height: 6),
                    Text(viewModel.resultTitle(r),
                        style: TextStyle(
                            fontSize: khashab ? 36 : 28,
                            fontWeight: FontWeight.bold,
                            color: GameColors.gold)),
                    const SizedBox(height: 6),
                    Text(viewModel.resultSubtitle(r),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 15, color: GameColors.cream)),
                    const SizedBox(height: 10),
                    _scoreLine(),
                    if (matchOver && (viewModel.starsEarned ?? 0) > 0) ...[
                      const SizedBox(height: Sp.s),
                      Row(
                        key: const Key('story_stars'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < 3; i++)
                            Icon(i < viewModel.starsEarned! ? Icons.star : Icons.star_border,
                                color: GameColors.gold, size: 34),
                        ],
                      ),
                    ],
                    if (matchOver) ...[
                      const SizedBox(height: 10),
                      Text(viewModel.matchWinnerText(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                    ],
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: matchOver && onContinue != null && (viewModel.starsEarned ?? 0) > 0
                          ? [
                              ActionButton(l.t('كمّل', 'Continue'), onContinue!,
                                  key: const Key('story_continue'))
                            ]
                          : matchOver
                              ? [
                                  ActionButton(
                                      viewModel.isStoryRun
                                          ? l.t('عيد', 'Retry')
                                          : l.t('شوط جديد', 'New match'),
                                      viewModel.newMatch),
                                  ActionButton(
                                      viewModel.isStoryRun
                                          ? l.t('رجوع للبيت', 'Back to the house')
                                          : l.t('القائمة', 'Menu'),
                                      () => Navigator.of(context).maybePop(),
                                      kind: ButtonKind.normal),
                                ]
                              : [
                                  ActionButton(
                                      l.t('الدق اللي بعده', 'Next game'), viewModel.nextGame)
                                ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _scoreLine() {
    const big = TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white);
    const name = TextStyle(fontSize: 15, color: GameColors.muted);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(viewModel.playerName(white), style: name),
        const SizedBox(width: Sp.s),
        Text('${viewModel.score[white]}', style: big),
        const Text('  :  ', style: big),
        Text('${viewModel.score[black]}', style: big),
        const SizedBox(width: Sp.s),
        Text(viewModel.playerName(black), style: name),
      ],
    );
  }
}
