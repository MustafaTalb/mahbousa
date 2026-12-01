// الزهر: رسم 3D وأنميشن رمي عالبلاطة.

import 'dart:math';

import 'package:flutter/material.dart';

class DieSpec {
  final int value;
  final Color face;
  final Color pip;
  final bool used;

  const DieSpec(this.value,
      {required this.face, required this.pip, this.used = false});
}

const Map<int, List<List<double>>> _pips = {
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

/// بيرسم زهرة بشكل مجسّم. [height] من 0 (عالأرض) لفوق (لما تكون طايرة).
void drawDie(Canvas c, Offset center, double size, int value, Color face,
    Color pip,
    {double angle = 0, double height = 0, double opacity = 1}) {
  final s = size * (1 + 0.45 * height);
  final alpha = (255 * opacity).round();

  // ظل عالبلاطة
  c.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: center + Offset(size * (0.1 + 0.5 * height), size * (0.14 + 0.8 * height)),
              width: s * 0.98,
              height: s * 0.98),
          Radius.circular(s * 0.22)),
      Paint()
        ..color = Color.fromARGB((110 * opacity * (1 - 0.4 * height)).round(), 0, 0, 0)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, size * (0.08 + 0.25 * height)));

  c.save();
  c.translate(center.dx, center.dy);
  c.rotate(angle);
  final rect = Rect.fromCenter(center: Offset.zero, width: s, height: s);
  final rr = RRect.fromRectAndRadius(rect, Radius.circular(s * 0.2));

  // الجنب (سماكة)
  final dark = Color.lerp(face, Colors.black, 0.35)!;
  c.drawRRect(rr.shift(Offset(s * 0.05, s * 0.07)), Paint()..color = dark.withAlpha(alpha));

  // الوجه
  c.drawRRect(
      rr,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.45, -0.5),
          radius: 1.25,
          colors: [
            Color.lerp(face, Colors.white, 0.45)!.withAlpha(alpha),
            face.withAlpha(alpha),
            Color.lerp(face, Colors.black, 0.15)!.withAlpha(alpha),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(rect));
  c.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.025
        ..color = Colors.black.withAlpha((70 * opacity).round()));

  // النقاط
  for (final p in _pips[value] ?? const <List<double>>[]) {
    final o = Offset((p[0] - 0.5) * s, (p[1] - 0.5) * s);
    c.drawCircle(o + Offset(s * 0.012, s * 0.016), s * 0.085,
        Paint()..color = Colors.white.withAlpha((90 * opacity).round()));
    c.drawCircle(o, s * 0.085, Paint()..color = pip.withAlpha(alpha));
    c.drawCircle(o - Offset(s * 0.02, s * 0.02), s * 0.03,
        Paint()..color = Colors.black.withAlpha((60 * opacity).round()));
  }
  c.restore();
}

/// الزهر المرمي عالبلاطة. [t] من 0 لـ 1 (1 = وقف).
class BoardDicePainter extends CustomPainter {
  final List<DieSpec> dice;
  final double t;
  final Offset rest;
  final Offset start;
  final double dieSize;
  final int seed;

  BoardDicePainter({
    required this.dice,
    required this.t,
    required this.rest,
    required this.start,
    required this.dieSize,
    required this.seed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (dice.isEmpty) return;
    final rnd = Random(seed);
    final n = dice.length;
    final gap = dieSize * 1.35;
    for (var i = 0; i < n; i++) {
      final d = dice[i];
      Offset off;
      if (n <= 2) {
        off = Offset((i - (n - 1) / 2) * gap, 0);
      } else {
        off = Offset(((i % 2) - 0.5) * gap * 0.95, ((i ~/ 2) - 0.5) * gap * 0.95);
      }
      final jitter = Offset((rnd.nextDouble() - 0.5) * dieSize * 0.25,
          (rnd.nextDouble() - 0.5) * dieSize * 0.25);
      final restAngle = (rnd.nextDouble() - 0.5) * 0.5;
      final target = rest + off + jitter;
      final delay = i * 0.06;
      final k = ((t - delay) / (1 - delay)).clamp(0.0, 1.0).toDouble();
      final from = start + Offset(0, (i - (n - 1) / 2) * dieSize * 0.8);
      final e = Curves.easeOutCubic.transform(k);
      final pos = Offset.lerp(from, target, e)!;
      final height = k >= 1 ? 0.0 : (sin(k * pi * 3).abs() * pow(1 - k, 1.6)).toDouble();
      final dir = i.isEven ? 1.0 : -1.0;
      final angle = restAngle + dir * 10 * pow(1 - k, 2).toDouble();
      final value = k < 0.85 ? ((seed + i * 7 + (k * 14).floor() * 5) % 6) + 1 : d.value;
      drawDie(canvas, pos, dieSize, value, d.face, d.pip,
          angle: angle, height: height, opacity: d.used && k >= 1 ? 0.35 : 1);
    }
  }

  @override
  bool shouldRepaint(covariant BoardDicePainter oldDelegate) => true;
}
