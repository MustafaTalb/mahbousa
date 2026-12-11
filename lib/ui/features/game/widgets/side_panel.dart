// اللوحة الجانبية الضيقة: ميداليتين بحلقة نحاس للشخصيتين (فوق وتحت، النتيجة قطعة نقد عطرفها)،
// وبين الصورتين زر الإيقاف (فوق) وزر القدرة (تحت، نفس الحجم)، وجنبهن شريط الشحنة على كل الطول
// (مع الكف بآخر الدق).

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
import 'package:mahbousa/ui/features/game/widgets/story_hud.dart' show abilityButtonSize;

/// نحاس قديم: حلقات الصور والأزرار.
const List<Color> _bronze = [
  Color(0xFF7A5A30),
  Color(0xFFE6C47A),
  Color(0xFF5E4020),
  Color(0xFFD2AE62),
  Color(0xFF7A5A30),
];

class SidePanel extends StatelessWidget {
  final GameViewModel viewModel;
  final BoardTheme theme;
  final List<Character> players;
  final List<Mood> moods;
  final VoidCallback onPause;

  /// زر القدرة بالقصة: بياخد زر الإيقاف وبيحطه فوق، والقدرة تحت، والشريط جنبهن على كل الطول.
  final Widget Function(Widget pause)? headerAction;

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
      final column = Column(
        children: [
          _slap(_medallion(c, white, d), white, d),
          const SizedBox(height: Sp.s),
          if (headerAction case final h?)
            // زر الإيقاف وزر القدرة، وجنبهن شريط الشحنة على كل الطول بين الصورتين
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: Sp.m),
                child: h(_pauseButton(context)),
              ),
            )
          else ...[
            _pauseButton(context),
            const Spacer(),
          ],
          _slap(_medallion(c, black, d), black, d),
        ],
      );
      // بلا صندوق: الأرضية مبيّنة ورا الميداليات
      return Padding(padding: const EdgeInsets.symmetric(vertical: Sp.xs), child: column);
    });
  }

  Widget _pauseButton(BuildContext context) {
    return Semantics(
      button: true,
      label: context.lang.t('إيقاف', 'Pause'),
      child: GestureDetector(
        key: const Key('pause_button'),
        onTap: onPause,
        child: Container(
          width: abilityButtonSize,
          height: abilityButtonSize,
          padding: const EdgeInsets.all(2.5),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: SweepGradient(colors: _bronze),
            boxShadow: [BoxShadow(color: Color(0xAA000000), blurRadius: 6, offset: Offset(0, 2))],
          ),
          child: const DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [Color(0xFF2A1A12), Color(0xFF0E0806)]),
            ),
            child: Icon(Icons.pause_rounded, color: GameColors.cream, size: 22),
          ),
        ),
      ),
    );
  }

  bool _active(GameViewModel c, int p) =>
      c.current == p &&
      c.phase != Phase.opening &&
      c.phase != Phase.ending &&
      c.phase != Phase.gameOver &&
      c.phase != Phase.matchOver;

  Widget _avatar(Character ch, int p) {
    return Stack(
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
          ColoredBox(color: const Color(0xFFFF1744).withValues(alpha: _slapFlash(p) * 0.45)),
      ],
    );
  }

  /// ميدالية: الصورة بحلقة نحاس، والنتيجة قطعة نقد تحتها.
  Widget _medallion(GameViewModel c, int p, double d) {
    final ch = players[p];
    final active = _active(c, p);
    final accent = ch.isDemon ? const Color(0xFFFF1744) : GameColors.gold;
    return SizedBox(
      width: d,
      height: d,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            key: Key('card_$p'),
            duration: const Duration(milliseconds: 250),
            width: d,
            height: d,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const SweepGradient(colors: _bronze),
              boxShadow: active
                  ? [BoxShadow(color: accent.withAlpha(170), blurRadius: 20, spreadRadius: 2)]
                  : const [
                      BoxShadow(color: Color(0xCC000000), blurRadius: 10, offset: Offset(0, 3))
                    ],
            ),
            child: Container(
              padding: const EdgeInsets.all(1.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? accent : const Color(0xFF1A0E08),
              ),
              child: ClipOval(child: _avatar(ch, p)),
            ),
          ),
          // النتيجة: قطعة نقد على طرف الحلقة، لجهة الطاولة
          Positioned(
            left: d * 0.02,
            bottom: d * 0.02,
            child: _coin('${c.score[p]}', accent),
          ),
        ],
      ),
    );
  }

  Widget _coin(String text, Color accent) {
    return Container(
      width: 30,
      height: 30,
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: SweepGradient(colors: _bronze),
        boxShadow: [BoxShadow(color: Color(0xCC000000), blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF120A06)),
        child: Center(
          child: Text(text,
              style:
                  TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: accent, height: 1.1)),
        ),
      ),
    );
  }

  /// الكف: الرابح بيهجم على الخسران، والخسران بيرتجّ.
  Widget _slap(Widget card, int p, double d) {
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
