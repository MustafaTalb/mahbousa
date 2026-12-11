// اللوحة الجانبية الضيقة: صورتين مدوّرات للشخصيتين (فوق وتحت)، وبالنص زر الإيقاف وشريط القدرة
// بالطول (مع الكف بآخر الدق).

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';
import 'package:mahbousa/ui/core/widgets/avatar.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/ui/features/game/widgets/game_colors.dart';
import 'package:mahbousa/ui/features/game/widgets/slap_hand.dart';

class SidePanel extends StatelessWidget {
  final GameViewModel viewModel;
  final BoardTheme theme;
  final List<Character> players;
  final List<Mood> moods;
  final VoidCallback onPause;

  /// شريط القدرة بالقصة، تحت زر الإيقاف: برّا الطاولة لحتى ما يغطّي حجر.
  final Widget? headerAction;

  /// 0..1 أثناء الكف، 0 باقي الوقت.
  final double slapT;
  final int? slapWinner;

  const SidePanel({
    super.key,
    required this.viewModel,
    required this.theme,
    required this.players,
    required this.moods,
    required this.onPause,
    this.headerAction,
    this.slapT = 0,
    this.slapWinner,
  });

  @override
  Widget build(BuildContext context) {
    final c = viewModel;
    return LayoutBuilder(builder: (context, box) {
      // الصورتين قد عرض اللوحة، بس بيضل محل لزر الإيقاف وشريط القدرة بالنص.
      final d = min(box.maxWidth - Sp.m, (box.maxHeight - Sp.touch - 70) / 2);
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xEB140A08), Color(0xF2080404), Color(0xEB140A08)],
          ),
          borderRadius: BorderRadius.circular(Sp.m),
          border: Border.all(color: const Color(0xFF4A3A30), width: 1.2),
          boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 12)],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Sp.s),
          child: Column(
            children: [
              _playerCard(c, white, d),
              const SizedBox(height: Sp.xs),
              // زر الإيقاف، وتحته شريط القدرة بالطول (بالقصة).
              SizedBox(
                height: Sp.touch,
                child: IconButton(
                  key: const Key('pause_button'),
                  tooltip: context.lang.t('إيقاف', 'Pause'),
                  onPressed: onPause,
                  icon: const Icon(Icons.pause_rounded),
                  color: GameColors.cream,
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFF1E1210),
                    side: const BorderSide(color: Color(0xFF5A4636)),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Sp.xs),
                  child: headerAction ?? const SizedBox.shrink(),
                ),
              ),
              _playerCard(c, black, d),
            ],
          ),
        ),
      );
    });
  }

  Widget _playerCard(GameViewModel c, int p, double d) {
    final ch = players[p];
    final active = c.current == p &&
        c.phase != Phase.opening &&
        c.phase != Phase.ending &&
        c.phase != Phase.gameOver &&
        c.phase != Phase.matchOver;
    final accent = ch.isDemon ? const Color(0xFFFF1744) : GameColors.gold;
    final card = SizedBox(
      width: d,
      height: d,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // الصورة بإطار مدوّر: بيتوهّج بلون الشخصية لما يكون دوره
          AnimatedContainer(
            key: Key('card_$p'),
            duration: const Duration(milliseconds: 250),
            width: d,
            height: d,
            decoration: BoxDecoration(
              color: Colors.black,
              shape: BoxShape.circle,
              border: Border.all(
                  color: active ? accent : const Color(0xFF5A4636), width: active ? 3 : 2),
              boxShadow: active
                  ? [BoxShadow(color: accent.withAlpha(130), blurRadius: 18, spreadRadius: 1)]
                  : const [BoxShadow(color: Color(0xAA000000), blurRadius: 8)],
            ),
            child: ClipOval(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    avatarAsset(ch, moods[p]),
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, -0.35),
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (context, error, stack) => ColoredBox(color: Color(ch.bg)),
                  ),
                  // ومضة حمرا على الخسران وقت الكف
                  if (_slapFlash(p) > 0)
                    ColoredBox(
                        color: const Color(0xFFFF1744).withValues(alpha: _slapFlash(p) * 0.45)),
                ],
              ),
            ),
          ),
          // النتيجة: رقم صغير على طرف الإطار، لجهة الطاولة
          Positioned(
            left: -Sp.xs,
            bottom: 0,
            child: Container(
              constraints: const BoxConstraints(minWidth: 28),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xE6000000),
                borderRadius: BorderRadius.circular(Sp.s),
                border: Border.all(color: accent.withAlpha(160)),
              ),
              child: Text('${c.score[p]}',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: accent)),
            ),
          ),
        ],
      ),
    );
    final w = slapWinner;
    if (slapT <= 0 || w == null) return card;
    // الأبيض فوق والأسود تحت: الرابح بيهجم باتجاه الخسران
    final toward = p == white ? 1.0 : -1.0;
    if (p == w) {
      final lunge = slapT < slapImpact
          ? Curves.easeIn.transform(slapT / slapImpact)
          : 1 - Curves.easeOut.transform(((slapT - slapImpact) / (1 - slapImpact)).clamp(0.0, 1.0));
      return Transform.translate(offset: Offset(0, toward * lunge * d * 0.35), child: card);
    }
    final after = ((slapT - slapImpact) / (1 - slapImpact)).clamp(0.0, 1.0);
    final decay = slapT < slapImpact ? 0.0 : pow(1 - after, 2).toDouble();
    final shake = sin(after * 40) * 10 * decay;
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
  }

  /// قوة الومضة الحمرا على الخسران (0..1).
  double _slapFlash(int p) {
    final w = slapWinner;
    if (slapT <= 0 || w == null || p == w || slapT < slapImpact) return 0;
    return pow(1 - ((slapT - slapImpact) / 0.4).clamp(0.0, 1.0), 2).toDouble();
  }
}
