import 'dart:math';

import 'package:flutter/material.dart';

class DieSpec {
  final int value;
  final Color face;
  final Color pip;
  final bool used;
  final double size;

  const DieSpec(this.value,
      {required this.face, required this.pip, this.used = false, this.size = 34});
}

class DieFace extends StatelessWidget {
  final DieSpec spec;
  final int? shownValue;

  const DieFace({super.key, required this.spec, this.shownValue});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: spec.used ? 0.3 : 1,
      child: CustomPaint(
        size: Size(spec.size, spec.size),
        painter: _DiePainter(shownValue ?? spec.value, spec.face, spec.pip),
      ),
    );
  }
}

/// الزهر مع أنميشن تدحرج كل ما تزيد [rollSeq].
class DiceRoller extends StatefulWidget {
  final int rollSeq;
  final List<DieSpec> dice;

  const DiceRoller({super.key, required this.rollSeq, required this.dice});

  @override
  State<DiceRoller> createState() => _DiceRollerState();
}

class _DiceRollerState extends State<DiceRoller>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late int _seq;

  @override
  void initState() {
    super.initState();
    _seq = widget.rollSeq;
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 650));
  }

  @override
  void didUpdateWidget(covariant DiceRoller oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.rollSeq != _seq) {
      _seq = widget.rollSeq;
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.dice.isEmpty) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final rolling = _c.isAnimating;
        final v = _c.value;
        final step = (v * 10).floor();
        final children = <Widget>[];
        for (var i = 0; i < widget.dice.length; i++) {
          final d = widget.dice[i];
          final dir = i.isEven ? 1.0 : -1.0;
          final face = rolling ? ((step * 5 + i * 3 + _seq) % 6) + 1 : null;
          children.add(Transform.translate(
            offset: rolling ? Offset(0, -sin(v * pi) * 10) : Offset.zero,
            child: Transform.rotate(
              angle: rolling ? (1 - Curves.easeOut.transform(v)) * 7 * dir : 0,
              child: Transform.scale(
                scale: rolling ? 1 + 0.18 * sin(v * pi) : 1,
                child: DieFace(spec: d, shownValue: face),
              ),
            ),
          ));
        }
        return Wrap(spacing: 6, children: children);
      },
    );
  }
}

class _DiePainter extends CustomPainter {
  final int value;
  final Color face;
  final Color pip;

  _DiePainter(this.value, this.face, this.pip);

  static const Map<int, List<List<double>>> _pips = {
    1: [
      [0.5, 0.5]
    ],
    2: [
      [0.27, 0.27],
      [0.73, 0.73]
    ],
    3: [
      [0.27, 0.27],
      [0.5, 0.5],
      [0.73, 0.73]
    ],
    4: [
      [0.27, 0.27],
      [0.73, 0.27],
      [0.27, 0.73],
      [0.73, 0.73]
    ],
    5: [
      [0.27, 0.27],
      [0.73, 0.27],
      [0.5, 0.5],
      [0.27, 0.73],
      [0.73, 0.73]
    ],
    6: [
      [0.27, 0.25],
      [0.73, 0.25],
      [0.27, 0.5],
      [0.73, 0.5],
      [0.27, 0.75],
      [0.73, 0.75]
    ],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(size.width * 0.2));
    canvas.drawRRect(
        rr.shift(Offset(size.width * 0.04, size.width * 0.07)),
        Paint()..color = const Color(0x66000000));
    canvas.drawRRect(
        rr,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.4, -0.5),
            radius: 1.2,
            colors: [Color.lerp(face, Colors.white, 0.35)!, face],
          ).createShader(rect));
    canvas.drawRRect(
        rr,
        Paint()
          ..color = const Color(0x55000000)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2);
    final pipPaint = Paint()..color = pip;
    for (final p in _pips[value] ?? const <List<double>>[]) {
      canvas.drawCircle(Offset(p[0] * size.width, p[1] * size.height),
          size.width * 0.09, pipPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DiePainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.face != face ||
      oldDelegate.pip != pip;
}
