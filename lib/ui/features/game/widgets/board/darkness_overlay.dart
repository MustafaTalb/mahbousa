// لعنة العتمة: دخان أسود فوق الخانات الغرقانة، بيتحرك ببطء وفيه جمرات صغيرة.
// لما تتغيّر الخانات الدخان بيزحف عليها بهدوء: بيطلع من قاعدة الخانة خفيف وبيسود شوي شوي،
// وبينسحب عن اللي ضوّت. الحجار تحته بتختفي بس لما يصير كثيف ([covered] بيخبّر board_painter).
// أطرافه ممسوحة وذايبة متل الدخان، واللفة بلا قفزة.
// دليل النقلات على الخانات الغرقانة بينرسم فوق الدخان (لحتى تعرف وين فيك تنزل).

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/ui/features/game/widgets/board/board_geometry.dart';

class DarknessOverlay extends StatefulWidget {
  const DarknessOverlay(
      {super.key, required this.hidden, required this.destinations, this.covered});

  /// الخانات الغرقانة.
  final Set<int> hidden;

  /// الخانات اللي الدخان فيها كثيف كفاية لنخبّي الحجار (بيتحدّث مع الأنميشن).
  final ValueNotifier<Set<int>>? covered;

  /// وين فيك تنزل (منرسم بس اللي بالعتمة).
  final Set<int> destinations;

  @override
  State<DarknessOverlay> createState() => _DarknessOverlayState();
}

class _DarknessOverlayState extends State<DarknessOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _t =
      AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();

  /// كثافة الدخان لكل خانة (0..1)، بتمشي نحو 1 للغرقانة ونحو 0 للباقي.
  final Map<int, double> _alpha = <int, double>{};
  int _lastMs = 0;

  /// وقت الزحف (بيسود) والانسحاب.
  static const double _inSec = 1.8, _outSec = 1.0;

  /// فوق هالكثافة الحجار ما بتبين.
  static const double coverAt = 0.65;

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  void _step() {
    final now = _t.lastElapsedDuration?.inMilliseconds ?? 0;
    final dt = ((now - _lastMs) / 1000).clamp(0.0, 0.1);
    _lastMs = now;
    for (final p in widget.hidden) {
      _alpha[p] = min(1.0, (_alpha[p] ?? 0) + dt / _inSec);
    }
    for (final p in _alpha.keys.toList()) {
      if (widget.hidden.contains(p)) continue;
      final a = (_alpha[p] ?? 0) - dt / _outSec;
      if (a <= 0) {
        _alpha.remove(p);
      } else {
        _alpha[p] = a;
      }
    }
    final cov = widget.covered;
    if (cov != null) {
      final now = <int>{
        for (final e in _alpha.entries)
          if (e.value >= coverAt) e.key
      };
      if (now.length != cov.value.length || !now.containsAll(cov.value)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) cov.value = now;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _t,
          builder: (context, _) {
            _step();
            if (_alpha.isEmpty) return const SizedBox.expand();
            return CustomPaint(
              size: Size.infinite,
              painter: _DarknessPainter(Map<int, double>.of(_alpha), widget.destinations, _t.value),
            );
          },
        ),
      ),
    );
  }
}

class _DarknessPainter extends CustomPainter {
  _DarknessPainter(this.alpha, this.destinations, this.t);

  /// كثافة كل خانة غرقانة (0..1).
  final Map<int, double> alpha;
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
    //    كل خانة بكثافتها: الدخان بيطلع من قاعدة الخانة لراسها وهو عم يسود (بالأول خفيف).
    final cols = <Rect>[];
    final soft = <(Rect, double)>[];
    for (final e in alpha.entries) {
      final a = e.value;
      final rise = Curves.easeOut.transform(a); // قديش طالع من القاعدة
      final dark = Curves.easeIn.transform(a); // قديش أسود (خفيف بالأول)
      final full = _column(g, size, e.key);
      final h = full.height * (0.35 + 0.65 * rise);
      final col = g.isTop(e.key)
          ? Rect.fromLTRB(full.left, full.top, full.right, full.top + h)
          : Rect.fromLTRB(full.left, full.bottom - h, full.right, full.bottom);
      final grown = Rect.fromLTRB(
          col.left - w * 0.35, col.top - w * 0.15, col.right + w * 0.35, col.bottom + w * 0.15);
      if (a > 0.5) cols.add(col);
      soft.add((grown, 0.25 + 0.75 * dark));
      canvas.drawRect(
          grown,
          Paint()
            ..color = _ink.withValues(alpha: 0.9 * dark)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * (0.6 - 0.15 * dark)));
      canvas.drawRect(
          col.deflate(w * 0.05),
          Paint()
            ..color = _ink.withValues(alpha: 0.85 * dark)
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
    //    (القناع بطبقة لحالها بتنركّب بـ dstIn: برّا القناع الدخان بينمسح كله.)
    canvas.saveLayer(Offset.zero & size, Paint()..blendMode = BlendMode.dstIn);
    for (final (rect, a) in soft) {
      canvas.drawRect(
          rect,
          Paint()
            ..color = Color.fromRGBO(0, 0, 0, a)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.45));
    }
    canvas.restore();
    canvas.restore();

    // 5) دليل النقلات بالعتمة: خيال حجر دهبي بقاعدة الخانة
    const guide = Color(0xFFFFC46B);
    final r = g.radius;
    for (final p in destinations) {
      if ((alpha[p] ?? 0) < 0.3) continue;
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
