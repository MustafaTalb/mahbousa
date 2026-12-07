// عناصر فوق الطاولة: زر الرمي (زهرين بالصندوق)، زر المساعدة (لمبة بالزاوية)،
// رسالة قصيرة بتختفي، وعرض التسليم من الشيطان.

import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/domain/game/resign.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';
import 'package:mahbousa/ui/core/widgets/avatar.dart';
import 'package:mahbousa/ui/features/game/widgets/game_colors.dart';

/// زهرين بيضوّوا وبينبضوا لما يكون دورك ترمي.
class RollButton extends StatefulWidget {
  const RollButton({super.key, required this.onRoll, required this.size});

  final VoidCallback onRoll;
  final double size;

  @override
  State<RollButton> createState() => _RollButtonState();
}

class _RollButtonState extends State<RollButton> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.lang.t('ارمِ الزهر', 'Roll the dice'),
      child: GestureDetector(
        onTap: widget.onRoll,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, _) {
            final v = Curves.easeInOut.transform(_pulse.value);
            return Transform.scale(
              scale: 1 + 0.06 * v,
              child: Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xE6120707),
                  border:
                      Border.all(color: GameColors.gold.withValues(alpha: 0.6 + 0.4 * v), width: 2),
                  boxShadow: [
                    BoxShadow(
                        color: GameColors.gold.withValues(alpha: 0.25 + 0.35 * v),
                        blurRadius: 10 + 10 * v)
                  ],
                ),
                child: CustomPaint(painter: _DicePairPainter()),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DicePairPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide * 0.34;
    void die(Offset c, double angle, int pips) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(angle);
      final r = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: s, height: s), Radius.circular(s * 0.2));
      canvas.drawRRect(r, Paint()..color = const Color(0xFFF1E6CF));
      canvas.drawRRect(
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.05
            ..color = const Color(0xFF5A4A3A));
      final dot = Paint()..color = const Color(0xFF8E1010);
      final o = s * 0.27;
      final spots = pips == 5
          ? <Offset>[Offset(-o, -o), Offset(o, -o), Offset.zero, Offset(-o, o), Offset(o, o)]
          : <Offset>[Offset(-o, -o), Offset.zero, Offset(o, o)];
      for (final p in spots) {
        canvas.drawCircle(p, s * 0.09, dot);
      }
      canvas.restore();
    }

    final c = size.center(Offset.zero);
    die(c + Offset(-s * 0.42, s * 0.12), -0.25, 5);
    die(c + Offset(s * 0.42, -s * 0.12), 0.3, 3);
  }

  @override
  bool shouldRepaint(covariant _DicePairPainter oldDelegate) => false;
}

/// رسالة قصيرة بتطلع وبتختفي لحالها (كل ما يتغيّر [seq]).
class NoticeLabel extends StatefulWidget {
  const NoticeLabel({super.key, required this.text, required this.seq});

  final String? text;
  final int seq;

  @override
  State<NoticeLabel> createState() => _NoticeLabelState();
}

class _NoticeLabelState extends State<NoticeLabel> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));

  // بتطلع بس لما توصل رسالة جديدة (seq بيتغير)، مش لما الويدجت ينبنى من جديد:
  // كانت آخر رسالة (متل رمية البداية) ترجع تطلع كل ما تغيّر شي حواليها.
  @override
  void didUpdateWidget(NoticeLabel old) {
    super.didUpdateWidget(old);
    if (widget.seq != old.seq && widget.text != null) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        if (!_c.isAnimating || widget.text == null) return const SizedBox.shrink();
        // ظهور سريع، ثبات، واختفاء ناعم
        final a = t < 0.12 ? t / 0.12 : (t > 0.75 ? (1 - t) / 0.25 : 1.0);
        return IgnorePointer(
          child: Opacity(
            opacity: a.clamp(0.0, 1.0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: Sp.m, vertical: Sp.s),
              decoration: BoxDecoration(
                color: const Color(0xCC000000),
                borderRadius: BorderRadius.circular(Sp.m),
                border: Border.all(color: const Color(0x55FFB74D)),
              ),
              child: Text(widget.text!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: GameColors.cream, fontSize: 15)),
            ),
          ),
        );
      },
    );
  }
}

/// الشيطان بيعرض عليك تسلّم الدق.
class ResignOfferCard extends StatelessWidget {
  const ResignOfferCard({
    super.key,
    required this.offer,
    required this.demon,
    required this.onAccept,
    required this.onDecline,
  });

  final ResignAdvice offer;
  final Character demon;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final l = context.lang;
    final points = offer.points == 2
        ? l.t('بنقطتين (مارس)', 'for 2 points (mars)')
        : l.t('بنقطة', 'for 1 point');
    return Container(
      constraints: const BoxConstraints(maxWidth: 360),
      padding: const EdgeInsets.all(Sp.m),
      decoration: BoxDecoration(
        color: const Color(0xF20E0506),
        borderRadius: BorderRadius.circular(Sp.m),
        border: Border.all(color: const Color(0xFFD50000), width: 1.5),
        boxShadow: const [BoxShadow(color: Color(0x66FF1744), blurRadius: 24)],
      ),
      child: Row(
        children: [
          Avatar(character: demon, mood: Mood.laugh, size: 64, circle: false),
          const SizedBox(width: Sp.m),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.t('الدق محسوم... بتسلّم $points؟', 'The game is decided... resign $points?'),
                    style: const TextStyle(
                        color: GameColors.cream, fontSize: 15, fontWeight: FontWeight.bold)),
                const SizedBox(height: Sp.s),
                Row(
                  children: [
                    _choice(context, l.t('سلّم', 'Resign'), const Color(0xFFD50000), onAccept),
                    const SizedBox(width: Sp.s),
                    _choice(context, l.t('كمّل', 'Play on'), const Color(0xFF3A2A22), onDecline),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _choice(BuildContext context, String label, Color color, VoidCallback onTap) => Expanded(
        child: SizedBox(
          height: Sp.touch,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white),
            onPressed: () {
              context.read<AudioRepository>().play(Sound.click);
              onTap();
            },
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
      );
}

/// قطر زر الرمي حسب عرض صندوق الشيل.
double rollButtonSize(double trayWidth) => max(Sp.touch, trayWidth * 0.95);
