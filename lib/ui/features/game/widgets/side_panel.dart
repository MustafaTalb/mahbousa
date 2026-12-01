// اللوحة الجانبية: الشخصيتين (مع الكف بآخر الدق)، الرسالة، والأزرار.

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';
import 'package:mahbousa/ui/core/widgets/avatar.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/ui/features/game/widgets/action_button.dart';
import 'package:mahbousa/ui/features/game/widgets/game_colors.dart';
import 'package:mahbousa/ui/features/game/widgets/slap_hand.dart';

class SidePanel extends StatelessWidget {
  final GameViewModel viewModel;
  final BoardTheme theme;
  final List<Character> players;
  final List<Mood> moods;
  final VoidCallback onSettings;

  /// 0..1 أثناء الكف، 0 باقي الوقت.
  final double slapT;
  final int? slapWinner;

  const SidePanel({
    super.key,
    required this.viewModel,
    required this.theme,
    required this.players,
    required this.moods,
    required this.onSettings,
    this.slapT = 0,
    this.slapWinner,
  });

  @override
  Widget build(BuildContext context) {
    final c = viewModel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () {
                context.read<AudioRepository>().play(Sound.click);
                Navigator.of(context).maybePop();
              },
              icon: const Icon(Icons.arrow_back),
              color: GameColors.cream,
              visualDensity: VisualDensity.compact,
            ),
            Expanded(
              child: Text('الشوط لـ ${c.target}',
                  style: const TextStyle(color: GameColors.muted, fontSize: 13)),
            ),
            IconButton(
              onPressed: onSettings,
              icon: const Icon(Icons.settings),
              color: GameColors.cream,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        Expanded(child: _playerCard(c, white)),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(c.message,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: GameColors.cream)),
              const SizedBox(height: 6),
              ..._buttons(c),
            ],
          ),
        ),
        Expanded(child: _playerCard(c, black)),
      ],
    );
  }

  Widget _playerCard(GameViewModel c, int p) {
    final ch = players[p];
    final active = c.current == p &&
        c.phase != Phase.opening &&
        c.phase != Phase.ending &&
        c.phase != Phase.gameOver &&
        c.phase != Phase.matchOver;
    final accent = ch.isDemon ? const Color(0xFFFF1744) : GameColors.gold;
    final radius = BorderRadius.circular(Sp.m);
    final card = AnimatedContainer(
      key: Key('card_$p'),
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: radius,
        border: Border.all(
            color: active ? accent : const Color(0xFF3A2A22), width: active ? 2.5 : 1),
        boxShadow: active
            ? [BoxShadow(color: accent.withAlpha(110), blurRadius: 16)]
            : const <BoxShadow>[],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              avatarAsset(ch, moods[p]),
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.25),
              gaplessPlayback: true,
              filterQuality: FilterQuality.medium,
              errorBuilder: (context, error, stack) => ColoredBox(color: Color(ch.bg)),
            ),
            // النتيجة: رقم صغير بزاوية الصورة
            PositionedDirectional(
              start: Sp.s,
              bottom: Sp.s,
              child: Container(
                constraints: const BoxConstraints(minWidth: 30),
                padding: const EdgeInsets.symmetric(horizontal: Sp.s, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xB3000000),
                  borderRadius: BorderRadius.circular(Sp.s),
                ),
                child: Text('${c.score[p]}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold, color: accent)),
              ),
            ),
            // ومضة حمرا على الخسران وقت الكف
            if (_slapFlash(p) > 0)
              ColoredBox(color: const Color(0xFFFF1744).withValues(alpha: _slapFlash(p) * 0.45)),
          ],
        ),
      ),
    );
    final w = slapWinner;
    if (slapT <= 0 || w == null) return card;
    return LayoutBuilder(builder: (context, box) {
      // الأبيض فوق والأسود تحت: الرابح بيهجم باتجاه الخسران
      final toward = p == white ? 1.0 : -1.0;
      if (p == w) {
        final lunge = slapT < slapImpact
            ? Curves.easeIn.transform(slapT / slapImpact)
            : 1 - Curves.easeOut.transform(((slapT - slapImpact) / (1 - slapImpact)).clamp(0.0, 1.0));
        return Transform.translate(
          offset: Offset(0, toward * lunge * box.maxHeight * 0.18),
          child: card,
        );
      }
      final after = ((slapT - slapImpact) / (1 - slapImpact)).clamp(0.0, 1.0);
      final decay = slapT < slapImpact ? 0.0 : pow(1 - after, 2).toDouble();
      final shake = sin(after * 40) * 14 * decay;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Transform.translate(
            offset: Offset(shake, 0),
            child: Transform.rotate(angle: -0.08 * decay * toward, child: card),
          ),
          if (slapT < 0.7)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  key: const Key('slap_hand'),
                  painter: SlapHandPainter(
                    t: slapT,
                    fromTop: p == black, // الرابح فوق = الإيد نازلة من فوق
                    skin: Color(players[w].skin),
                    claws: players[w].isDemon,
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }

  /// قوة الومضة الحمرا على الخسران (0..1).
  double _slapFlash(int p) {
    final w = slapWinner;
    if (slapT <= 0 || w == null || p == w || slapT < slapImpact) return 0;
    return pow(1 - ((slapT - slapImpact) / 0.4).clamp(0.0, 1.0), 2).toDouble();
  }

  List<Widget> _buttons(GameViewModel c) {
    final out = <Widget>[];
    void add(String label, VoidCallback onTap, {Color color = GameColors.gold}) {
      out.add(Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: ActionButton(label, onTap, color: color),
      ));
    }

    switch (c.phase) {
      case Phase.opening:
        if (c.openingDice == null) add('ارمِ الزهر', c.rollOpening);
        break;
      case Phase.waitingRoll:
        if (c.isHumanTurn) add('ارمِ الزهر', c.rollDice);
        break;
      case Phase.moving:
        if (c.isHumanTurn && c.hasMoves && c.hintAvailable) {
          add('اقتراح', c.requestHint, color: const Color(0xFFFFB74D));
        }
        break;
      default:
        break;
    }
    return out;
  }
}
