// لعنة العتمة: دخان أسود كثيف فوق الخانات الغرقانة، بيتحرك ببطء وفيه جمرات صغيرة.
// تحته ما بيبين ولا شي (حجار ولا رؤوس خانات)، وأطرافه ممسوحة متل الدخان.
// دليل النقلات على الخانات الغرقانة بينرسم فوق الدخان (لحتى تعرف وين فيك تنزل).

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/ui/features/game/widgets/board/board_geometry.dart';

class DarknessOverlay extends StatefulWidget {
  const DarknessOverlay({super.key, required this.hidden, required this.destinations});

  /// الخانات الغرقانة.
  final Set<int> hidden;

  /// وين فيك تنزل (منرسم بس اللي بالعتمة).
  final Set<int> destinations;

  @override
  State<DarknessOverlay> createState() => _DarknessOverlayState();
}

class _DarknessOverlayState extends State<DarknessOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _t =
      AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.hidden.isEmpty) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _t,
          builder: (context, _) => CustomPaint(
            size: Size.infinite,
            painter: _DarknessPainter(widget.hidden, widget.destinations, _t.value),
          ),
        ),
      ),
    );
  }
}

class _DarknessPainter extends CustomPainter {
  _DarknessPainter(this.hidden, this.destinations, this.t);

  final Set<int> hidden;
  final Set<int> destinations;
  final double t;

  static const Color _ink = Color(0xFF050306);

  Rect _column(BoardGeometry g, Size size, int p) {
    final x = g.colX(g.colOf(p));
    final top = g.isTop(p) ? g.margin : size.height / 2;
    final bottom = g.isTop(p) ? size.height / 2 : size.height - g.margin;
    return Rect.fromLTRB(x, top, x + g.colW, bottom);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final g = BoardGeometry(size);
    final w = g.colW;

    // 1) حبر أسود: كل خانة غرقانة مغطاية كلها، وأطرافه ممسوحة لبرّا متل الدخان
    //    (القلب مسكّر تمامًا، فما بيبين ولا شي من تحت).
    final ink = Paint()
      ..color = _ink
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.16);
    final area = Path();
    for (final p in hidden) {
      final col = _column(g, size, p);
      // لتحت لعند الإطار، ولفوق شوي فوق نص الطاولة
      final grown = Rect.fromLTRB(col.left - w * 0.28, col.top - w * 0.3, col.right + w * 0.28,
          col.bottom + g.margin * 0.6);
      canvas.drawRect(grown, ink);
      area.addRect(grown);
    }
    for (final p in hidden) {
      canvas.drawRect(_column(g, size, p), Paint()..color = _ink);
    }

    // 2) دخان: غيوم رمادية بنفسجية كبيرة بتنزلق ببطء جوّا العتمة وعلى أطرافها
    canvas.save();
    canvas.clipPath(area);
    final rng = Random(7);
    for (var i = 0; i < 18; i++) {
      final speed = 0.4 + rng.nextDouble() * 0.6;
      final phase = rng.nextDouble();
      final x = ((rng.nextDouble() + t * speed * 0.35 + phase) % 1.2 - 0.1) * size.width;
      final baseY = size.height * (0.5 + rng.nextDouble() * 0.45);
      final y = baseY + sin((t + phase) * 2 * pi) * w * 0.35;
      final r = w * (1.0 + rng.nextDouble() * 1.6);
      final a = 0.16 + 0.14 * (0.5 + 0.5 * sin((t * 2 + phase) * 2 * pi));
      canvas.drawCircle(
          Offset(x, y),
          r,
          Paint()
            ..shader = RadialGradient(colors: [
              const Color(0xFF7A6A88).withValues(alpha: a),
              const Color(0x007A6A88),
            ]).createShader(Rect.fromCircle(center: Offset(x, y), radius: r)));
    }

    // 3) جمرات صغيرة طالعة لفوق
    for (var i = 0; i < 16; i++) {
      final phase = rng.nextDouble();
      final p = (t * (0.6 + rng.nextDouble() * 0.8) + phase) % 1.0;
      final x = rng.nextDouble() * size.width + sin((p + phase) * 6) * w * 0.15;
      final y = size.height - g.margin - p * (size.height / 2 - g.margin + w * 0.3);
      final a = sin(p * pi) * 0.8;
      canvas.drawCircle(
          Offset(x, y), w * 0.035, Paint()..color = const Color(0xFFFF5A2A).withValues(alpha: a));
    }
    canvas.restore();

    // 5) دليل النقلات بالعتمة: خيال حجر دهبي بقاعدة الخانة
    const guide = Color(0xFFFFC46B);
    final r = g.radius;
    for (final p in destinations) {
      if (!hidden.contains(p)) continue;
      final c = g.stackPositions(p, 1, false).first;
      canvas.drawCircle(c, r * 0.92, Paint()..color = guide.withAlpha(45));
      canvas.drawCircle(
          c,
          r * 0.92,
          Paint()
            ..color = guide.withAlpha(150)
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.3
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.25));
      canvas.drawCircle(
          c,
          r * 0.92,
          Paint()
            ..color = guide.withAlpha(230)
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.07);
    }
  }

  @override
  bool shouldRepaint(covariant _DarknessPainter old) => true;
}
