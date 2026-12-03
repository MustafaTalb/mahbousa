// إيد الكف بآخر الدق.

import 'package:material_ui/material_ui.dart';

/// لحظة الضربة ضمن أنميشن الكف (0..1).
const double slapImpact = 0.42;

/// إيد مفتوحة بتنزل عوجه الخسران.
class SlapHandPainter extends CustomPainter {
  SlapHandPainter(
      {required this.t, required this.fromTop, required this.skin, required this.claws});

  final double t;
  final bool fromTop;
  final Color skin;
  final bool claws;

  @override
  void paint(Canvas canvas, Size size) {
    // دخول لحد الضربة، وبعدين بتفضل شوي وبتختفي
    final enter = (t / slapImpact).clamp(0.0, 1.0);
    final fade = t < 0.5 ? 1.0 : (1 - (t - 0.5) / 0.2).clamp(0.0, 1.0);
    if (fade <= 0) return;
    final e = Curves.easeIn.transform(enter);
    final s = size.shortestSide * 0.55;
    final startY = fromTop ? -s : size.height + s;
    final c = Offset(
      size.width * (0.95 - 0.45 * e),
      startY + (size.height * 0.45 - startY) * e,
    );
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate((fromTop ? 0.9 : -0.9) * (1 - e) + (fromTop ? 0.25 : -0.25));
    if (!fromTop) canvas.scale(1, -1);
    final bounds = Rect.fromCenter(center: Offset.zero, width: s, height: s * 1.2);
    final paint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.2),
        radius: 0.9,
        colors: [
          Color.lerp(skin, Colors.white, 0.18)!.withValues(alpha: fade),
          skin.withValues(alpha: fade),
          Color.lerp(skin, Colors.black, 0.35)!.withValues(alpha: fade),
        ],
        stops: const [0, 0.55, 1],
      ).createShader(bounds);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.025
      ..color = Colors.black.withValues(alpha: 0.55 * fade);
    final crease = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.018
      ..strokeCap = StrokeCap.round
      ..color = Colors.black.withValues(alpha: 0.28 * fade);
    // كف مدوّر
    final palm = Path()
      ..addRRect(RRect.fromRectAndCorners(
          Rect.fromCenter(center: Offset(0, s * 0.14), width: s * 0.6, height: s * 0.56),
          topLeft: Radius.circular(s * 0.12),
          topRight: Radius.circular(s * 0.12),
          bottomLeft: Radius.circular(s * 0.26),
          bottomRight: Radius.circular(s * 0.26)));
    // أصابع مفرودة شوي لبرا
    const spread = <double>[-0.16, -0.05, 0.05, 0.15];
    final tips = <Offset>[];
    final fingers = <Path>[];
    for (var i = 0; i < 4; i++) {
      final base = Offset(-s * 0.22 + i * s * 0.147, -s * 0.08);
      final len = s *
          (i == 0
              ? 0.36
              : i == 3
                  ? 0.32
                  : 0.44);
      final m = Matrix4.identity()
        ..translateByDouble(base.dx, base.dy, 0, 1)
        ..rotateZ(spread[i]);
      final f = Path()
        ..addRRect(RRect.fromRectAndRadius(
            Rect.fromLTWH(-s * 0.062, -len, s * 0.124, len + s * 0.08),
            Radius.circular(s * 0.062)));
      fingers.add(f.transform(m.storage));
      tips.add(MatrixUtils.transformPoint(m, Offset(0, -len)));
    }
    final thumb = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(-s * 0.06, -s * 0.3, s * 0.13, s * 0.34), Radius.circular(s * 0.065)));
    final thumbM = Matrix4.identity()
      ..translateByDouble(s * 0.3, s * 0.2, 0, 1)
      ..rotateZ(1.0);
    // شكل واحد (اتحاد) لحتى يطلع الإطار بس عالحواف
    var hand = palm;
    for (final f in [...fingers, thumb.transform(thumbM.storage)]) {
      hand = Path.combine(PathOperation.union, hand, f);
    }
    canvas.drawPath(hand, paint);
    canvas.drawPath(hand, edge);
    // خطوط الكف
    canvas.drawArc(Rect.fromCenter(center: Offset(0, s * 0.18), width: s * 0.36, height: s * 0.3),
        0.3, 2.2, false, crease);
    canvas.drawLine(Offset(-s * 0.2, s * 0.02), Offset(s * 0.14, s * 0.06), crease);
    if (claws) {
      final claw = Paint()..color = const Color(0xFF0A0505).withValues(alpha: fade);
      for (var i = 0; i < 4; i++) {
        final t = tips[i];
        canvas.save();
        canvas.translate(t.dx, t.dy);
        canvas.rotate(spread[i]);
        canvas.drawPath(
            Path()
              ..moveTo(-s * 0.05, s * 0.05)
              ..quadraticBezierTo(0, -s * 0.06, s * 0.012, -s * 0.12)
              ..lineTo(s * 0.05, s * 0.05)
              ..close(),
            claw);
        canvas.restore();
      }
    }
    // خطوط سرعة
    if (enter < 1) {
      final speed = Paint()
        ..color = Colors.white.withValues(alpha: 0.35 * (1 - enter))
        ..strokeWidth = s * 0.025
        ..strokeCap = StrokeCap.round;
      for (var k = -1; k <= 1; k++) {
        canvas.drawLine(Offset(k * s * 0.2, s * 0.5), Offset(k * s * 0.2, s * 0.95), speed);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant SlapHandPainter old) => old.t != t;
}
