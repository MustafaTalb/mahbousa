// لعنة العتمة: دخان أسود فوق الخانات الغرقانة، بيتحرك ببطء وفيه جمرات صغيرة.
// الحجار تحته ما بتنرسم (board_painter)، وأطرافه ممسوحة وذايبة متل الدخان. اللفة بلا قفزة.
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

    // 1) حبر أسود ناعم: الحجار تحته أصلًا ما بتنرسم، فما في داعي لقلب قاسي.
    //    طبقتين ممسوحات: الأطراف بتذوب بالخشب متل الدخان، بلا حواف مقطوعة.
    final cols = <Rect>[];
    final soft = <Rect>[];
    for (final p in hidden) {
      final col = _column(g, size, p);
      final grown = Rect.fromLTRB(
          col.left - w * 0.35, col.top - w * 0.15, col.right + w * 0.35, col.bottom + w * 0.15);
      cols.add(col);
      soft.add(grown);
      canvas.drawRect(
          grown,
          Paint()
            ..color = _ink.withValues(alpha: 0.9)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.45));
      canvas.drawRect(
          col.deflate(w * 0.05),
          Paint()
            ..color = _ink.withValues(alpha: 0.85)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.2));
    }

    // 2) دخان: غيوم بتنزلق ببطء جوّا العتمة. كل حركة بعدد صحيح من الدورات بالـ 14 ثانية،
    //    فاللفة بترجع لأولها بلا قفزة (وكل غيمة بتنرسم مرتين لحتى تلف على العرض بنعومة).
    //    كلها بطبقة لحالها، وبالآخر بتنقصّ بقناع العتمة الممسوح.
    canvas.saveLayer(Offset.zero & size, Paint());
    final rng = Random(7);
    final span = size.width * 1.4;
    for (var i = 0; i < 18; i++) {
      final cycles = 1 + rng.nextInt(2);
      final phase = rng.nextDouble();
      final u = (rng.nextDouble() + t * cycles) % 1.0;
      final baseY = size.height * (0.05 + rng.nextDouble() * 0.9);
      final y = baseY + sin((t + phase) * 2 * pi) * w * 0.35;
      final r = w * (1.0 + rng.nextDouble() * 1.6);
      final a = 0.14 + 0.12 * (0.5 + 0.5 * sin((t * 2 + phase) * 2 * pi));
      for (final x in <double>[u * span - size.width * 0.2, u * span - size.width * 0.2 - span]) {
        canvas.drawCircle(
            Offset(x, y),
            r,
            Paint()
              ..shader = RadialGradient(colors: [
                const Color(0xFF7A6A88).withValues(alpha: a),
                const Color(0x007A6A88),
              ]).createShader(Rect.fromCircle(center: Offset(x, y), radius: r)));
      }
    }

    // 3) جمرات صغيرة طالعة من قاعدة الخانات الغرقانة (بتطلع وبتنطفي، فاللفة ناعمة)
    for (var i = 0; i < 16 && cols.isNotEmpty; i++) {
      final col = cols[i % cols.length];
      final phase = rng.nextDouble();
      final p = (t * (1 + rng.nextInt(2)) + phase) % 1.0;
      final x = col.left + rng.nextDouble() * col.width + sin((p + phase) * 6) * w * 0.15;
      final fromBottom = col.top > size.height / 3;
      final y = fromBottom ? col.bottom - p * col.height : col.top + p * col.height;
      final a = sin(p * pi) * 0.8;
      canvas.drawCircle(
          Offset(x, y), w * 0.035, Paint()..color = const Color(0xFFFF5A2A).withValues(alpha: a));
    }
    // الدخان والجمرات بيذوبوا مع أطراف العتمة نفسها (نفس القناع الممسوح، بلا حواف).
    final mask = Paint()
      ..blendMode = BlendMode.dstIn
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.45);
    for (final r in soft) {
      canvas.drawRect(r, mask);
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
