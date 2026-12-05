// الزهر: رسم 3D وأنميشن رمي عالبلاطة.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

class DieSpec {
  final int value;
  final Color face;
  final Color pip;
  final bool used;

  const DieSpec(this.value, {required this.face, required this.pip, this.used = false});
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
void drawDie(Canvas c, Offset center, double size, int value, Color face, Color pip,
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

  /// سرقة النقلة الرابعة (النبّاش): تقدّم الأنميشن 0..1 على آخر زهرة، أو null.
  final double? steal;

  BoardDicePainter({
    required this.dice,
    required this.t,
    required this.rest,
    required this.start,
    required this.dieSize,
    required this.seed,
    this.steal,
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
      final jitter = Offset(
          (rnd.nextDouble() - 0.5) * dieSize * 0.25, (rnd.nextDouble() - 0.5) * dieSize * 0.25);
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
      final st = steal;
      if (st != null && i == n - 1) {
        _stealDie(canvas, pos, value, d, angle, st);
        continue;
      }
      drawDie(canvas, pos, dieSize, value, d.face, d.pip,
          angle: angle, height: height, opacity: d.used && k >= 1 ? 0.35 : 1);
    }
  }

  static double _seg(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

  /// بقعة تراب بتنفتح تحت الزهرة، إيد طويلة بتطلع منها، ظل أسود بيلف الزهرة،
  /// والإيد بتسحبها لتحت التراب وبتختفي.
  void _stealDie(Canvas canvas, Offset pos, int value, DieSpec d, double angle, double t) {
    final s = dieSize;
    final open = Curves.easeOut.transform(_seg(t, 0.0, 0.2)) * (1 - _seg(t, 0.85, 1.0));
    final reach = Curves.easeOutBack.transform(_seg(t, 0.15, 0.42)); // الإيد طالعة
    final wrap = _seg(t, 0.4, 0.58); // الظل لافف الزهرة
    final pull = Curves.easeIn.transform(_seg(t, 0.58, 0.85)); // نازلة لتحت
    final patchC = pos + Offset(0, s * 0.55);

    // 1) بقعة التراب: سواد ممسوح وحواليه حبات تراب
    if (open > 0) {
      final w = s * 2.3 * open, h = s * 0.9 * open;
      final r = Rect.fromCenter(center: patchC, width: w, height: h);
      canvas.drawOval(
          r.inflate(s * 0.15),
          Paint()
            ..color = const Color(0xFF1A120A).withValues(alpha: 0.8)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.2));
      canvas.drawOval(r.deflate(s * 0.08), Paint()..color = const Color(0xFF050302));
      final rnd = Random(91);
      for (var i = 0; i < 14; i++) {
        final a = rnd.nextDouble() * 2 * pi;
        final rr = 0.5 + rnd.nextDouble() * 0.35;
        final c = patchC + Offset(cos(a) * w * rr * 0.55, sin(a) * h * rr * 0.55);
        canvas.drawCircle(c, s * (0.03 + rnd.nextDouble() * 0.04),
            Paint()..color = const Color(0xFF3A2A1A).withValues(alpha: open));
      }
    }

    // الزهرة: بتختفي بالظل وبتنزل مع الإيد، مقصوصة بحفة البقعة
    final diePos = pos + Offset(0, s * 1.1 * pull);
    final dieOpacity = (1 - wrap * 0.55) * (1 - pull);
    if (dieOpacity > 0.01) {
      canvas.save();
      if (pull > 0) {
        canvas.clipRect(Rect.fromLTRB(-1e4, -1e4, 1e4, patchC.dy + s * 0.1));
      }
      drawDie(canvas, diePos, s, value, d.face, d.pip, angle: angle, opacity: dieOpacity);
      canvas.restore();
    }
    // 2) ظل أسود بنفسجي لافف الزهرة
    if (wrap > 0 && pull < 1) {
      canvas.drawCircle(
          diePos,
          s * (0.4 + 0.45 * wrap),
          Paint()
            ..color = const Color(0xFF1A0B24).withValues(alpha: 0.75 * wrap * (1 - pull))
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.3));
    }

    // 3) الإيد: كم غامق طالع من التراب، كف باهت وأصابع طويلة معوجة (بحفّة غامقة لتبين فوق الزهرة)
    final up = reach * (1 - pull);
    if (up > 0.01) {
      final base = patchC + Offset(s * 0.55, s * 0.3);
      final wrist = Offset.lerp(base, diePos + Offset(s * 0.3, s * 0.2), up)!;
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(-1e4, -1e4, 1e4, patchC.dy + s * 0.2));
      canvas.drawLine(
          base,
          wrist,
          Paint()
            ..color = const Color(0xFF221810)
            ..strokeWidth = s * 0.5
            ..strokeCap = StrokeCap.round);
      const skin = Color(0xFFB5AA96);
      const edge = Color(0xFF1A120C);
      final grip = 0.3 + 0.7 * wrap; // الأصابع بتسكّر عالزهرة
      final fingers = <Path>[];
      final tips = <Offset>[];
      for (var f = 0; f < 4; f++) {
        final spread = (f - 1.5) * 0.38 * (1.2 - grip * 0.6);
        final dir = (diePos - wrist).direction + spread;
        final len = s * (0.95 - (f - 1.5).abs() * 0.12);
        final mid = wrist + Offset.fromDirection(dir, len * 0.55);
        final tip = mid + Offset.fromDirection(dir - 1.0 * grip, len * 0.5);
        fingers.add(Path()
          ..moveTo(wrist.dx, wrist.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, tip.dx, tip.dy));
        tips.add(tip);
      }
      final palm = Rect.fromCenter(center: wrist, width: s * 0.52, height: s * 0.42);
      for (final f in fingers) {
        canvas.drawPath(
            f,
            Paint()
              ..color = edge
              ..style = PaintingStyle.stroke
              ..strokeWidth = s * 0.16
              ..strokeCap = StrokeCap.round);
      }
      canvas.drawOval(palm.inflate(s * 0.04), Paint()..color = edge);
      for (final f in fingers) {
        canvas.drawPath(
            f,
            Paint()
              ..color = skin
              ..style = PaintingStyle.stroke
              ..strokeWidth = s * 0.1
              ..strokeCap = StrokeCap.round);
      }
      canvas.drawOval(palm, Paint()..color = skin);
      for (final t in tips) {
        canvas.drawCircle(t, s * 0.045, Paint()..color = const Color(0xFF2A1E14));
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant BoardDicePainter oldDelegate) => true;
}
