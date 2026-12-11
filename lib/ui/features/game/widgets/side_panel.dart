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

/// شكل اللوحة (مؤقت لحتى يختار صاحب اللعبة واحد).
enum PanelLook { medallion, arch, cards }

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
  final PanelLook look;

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
    this.look = PanelLook.medallion,
    this.headerAction,
    this.slapT = 0,
    this.slapWinner,
  });

  @override
  Widget build(BuildContext context) {
    final c = viewModel;
    return LayoutBuilder(builder: (context, box) {
      final cardH = look == PanelLook.cards ? 1.12 : 1.0;
      // الصورتين قد عرض اللوحة، بس بيضل محل لزر الإيقاف وشريط القدرة بالنص.
      final d = min(
          box.maxWidth - Sp.m, (box.maxHeight - Sp.touch - (cardH > 1 ? 110 : 70)) / (2 * cardH));
      final column = Column(
        children: [
          _slap(_card(c, white, d), white, d),
          const SizedBox(height: Sp.s),
          _pauseButton(context),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Sp.xs),
              child: headerAction ?? const SizedBox.shrink(),
            ),
          ),
          _slap(_card(c, black, d), black, d),
        ],
      );
      if (look != PanelLook.arch) {
        return Padding(padding: const EdgeInsets.symmetric(vertical: Sp.xs), child: column);
      }
      // لوح خشب غامق بحافة نحاس مزدوجة
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xF2301E14), Color(0xF5160D09), Color(0xF22A1A11)],
          ),
          borderRadius: BorderRadius.circular(Sp.s),
          border: Border.all(color: const Color(0xFF9A7740), width: 2),
          boxShadow: const [
            BoxShadow(color: Color(0xB3000000), blurRadius: 16, offset: Offset(0, 4))
          ],
        ),
        child: Container(
          margin: const EdgeInsets.all(3),
          padding: const EdgeInsets.symmetric(vertical: Sp.s),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Sp.xs),
            border: Border.all(color: const Color(0x66E6C47A)),
          ),
          child: column,
        ),
      );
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
          width: 40,
          height: 40,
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

  Widget _card(GameViewModel c, int p, double d) => switch (look) {
        PanelLook.medallion => _medallion(c, p, d),
        PanelLook.arch => _arch(c, p, d),
        PanelLook.cards => _portraitCard(c, p, d),
      };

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

  /// قنطرة شامية: الصورة بشبّاك راسه مدوّر، وتحته لوحة النتيجة.
  Widget _arch(GameViewModel c, int p, double d) {
    final ch = players[p];
    final active = _active(c, p);
    final accent = ch.isDemon ? const Color(0xFFFF1744) : GameColors.gold;
    final shape =
        BorderRadius.vertical(top: Radius.circular(d / 2), bottom: const Radius.circular(6));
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
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: shape,
              gradient: const LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight, colors: _bronze),
              boxShadow: active
                  ? [BoxShadow(color: accent.withAlpha(150), blurRadius: 16, spreadRadius: 1)]
                  : const [
                      BoxShadow(color: Color(0xCC000000), blurRadius: 8, offset: Offset(0, 3))
                    ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(
                  top: Radius.circular(d / 2 - 3), bottom: const Radius.circular(4)),
              child: _avatar(ch, p),
            ),
          ),
          Positioned(
            left: d * 0.22,
            right: d * 0.22,
            bottom: -6,
            child: Container(
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xF0120A06),
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: active ? accent : const Color(0xFF9A7740), width: 1.2),
              ),
              child: Text('${c.score[p]}',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: accent)),
            ),
          ),
        ],
      ),
    );
  }

  /// بطاقة: الصورة طولية بحافة نحاس، اسمه تحت، والنتيجة نقاط قد نقاط المباراة.
  Widget _portraitCard(GameViewModel c, int p, double d) {
    final ch = players[p];
    final active = _active(c, p);
    final accent = ch.isDemon ? const Color(0xFFFF1744) : GameColors.gold;
    final h = d * 1.12;
    final target = c.target;
    return AnimatedContainer(
      key: Key('card_$p'),
      duration: const Duration(milliseconds: 250),
      width: d,
      height: h,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: active
            ? LinearGradient(colors: [accent, accent.withAlpha(200)])
            : const LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight, colors: _bronze),
        boxShadow: active
            ? [BoxShadow(color: accent.withAlpha(150), blurRadius: 16, spreadRadius: 1)]
            : const [BoxShadow(color: Color(0xCC000000), blurRadius: 8, offset: Offset(0, 3))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _avatar(ch, p),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.55, 1],
                  colors: [Color(0x00000000), Color(0xF0000000)],
                ),
              ),
            ),
            Positioned(
              left: 4,
              right: 4,
              bottom: 4,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Builder(
                    builder: (context) => Text(
                      ch.name.of(context.lang),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontFamily: 'ArefRuqaa',
                          fontSize: 13,
                          height: 1.2,
                          color: GameColors.cream,
                          shadows: [Shadow(blurRadius: 4)]),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < target; i++)
                        Container(
                          width: 7,
                          height: 7,
                          margin: const EdgeInsets.symmetric(horizontal: 1.5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < c.score[p] ? accent : const Color(0x33FFFFFF),
                            border: Border.all(color: accent.withAlpha(180), width: 0.8),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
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
