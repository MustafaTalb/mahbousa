// لعنة الشبكة: خيوط حرير عنكبوت فوق الخانات المسكّرة عالبطل.
// الشبكة مش هندسية: خيوط عشوائية شوي، دوّارة (لولب) مرتخية، فيها خيوط مقطوعة ونقاط غبرة.
// لما تنحاك (أول الدق وكل ما تتغيّر): عنكبوت بتنزل على خيط من طرف الخانة، بتمد الأشعة من النص
// لبرّا، بتلف اللولب، وبترجع تطلع. الشبكة القديمة بتذوب وبتنزل.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/ui/features/game/widgets/board/board_geometry.dart';

class WebOverlay extends StatefulWidget {
  const WebOverlay({super.key, required this.webs});

  /// الخانات اللي عليها شبكة.
  final Set<int> webs;

  @override
  State<WebOverlay> createState() => _WebOverlayState();
}

class _WebOverlayState extends State<WebOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _t =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  /// شبكات عم تنحاك هلّق، وشبكات قديمة عم تذوب.
  Set<int> _fresh = const <int>{};
  Set<int> _old = const <int>{};

  @override
  void initState() {
    super.initState();
    _spin(const <int>{});
  }

  @override
  void didUpdateWidget(WebOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = oldWidget.webs;
    if (before.length != widget.webs.length || !before.containsAll(widget.webs)) _spin(before);
  }

  void _spin(Set<int> before) {
    _fresh = widget.webs.difference(before);
    _old = before.difference(widget.webs);
    if (_fresh.isEmpty && _old.isEmpty) return;
    _t.forward(from: 0);
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _t,
          builder: (context, _) {
            final t = _t.isAnimating ? _t.value : 1.0;
            if (widget.webs.isEmpty && (t >= 1 || _old.isEmpty)) {
              return const SizedBox.expand();
            }
            return CustomPaint(
              size: Size.infinite,
              painter: WebPainter(widget.webs, _fresh, t < 1 ? _old : const <int>{}, t),
            );
          },
        ),
      ),
    );
  }
}

/// رسم الشبكات. [t] تقدّم الحياكة (0..1) للشبكات اللي بـ[fresh]، والذوبان للي بـ[old].
class WebPainter extends CustomPainter {
  WebPainter(this.webs, this.fresh, this.old, this.t);

  final Set<int> webs;
  final Set<int> fresh;
  final Set<int> old;
  final double t;

  static const Color _silk = Color(0xFFE4E7EC);

  @override
  void paint(Canvas canvas, Size size) {
    final g = BoardGeometry(size);
    for (final p in old) {
      // الشبكة القديمة بتتمزّع وبتنزل لتحت (لجهة نص الطاولة) وهي عم تختفي.
      final k = (t / 0.35).clamp(0.0, 1.0);
      if (k >= 1) continue;
      final drop = (g.isTop(p) ? 1 : -1) * g.radius * 0.6 * k;
      canvas.save();
      canvas.translate(0, drop);
      _web(canvas, g, p, 1, 1 - k);
      canvas.restore();
    }
    for (final p in webs) {
      _web(canvas, g, p, fresh.contains(p) ? t : 1, 1);
    }
  }

  void _web(Canvas canvas, BoardGeometry g, int p, double s, double alpha) {
    final r = g.radius;
    final c = g.stackPositions(p, 3, false)[1];
    final radius = r * 1.8;
    final web = _Web.make(p, c, radius);
    final edge = Offset(c.dx, g.isTop(p) ? g.margin : g.size.height - g.margin);

    // مراحل الحياكة
    final spokesT = Curves.easeOut.transform(((s - 0.12) / 0.3).clamp(0.0, 1.0));
    final spiralT = ((s - 0.38) / 0.5).clamp(0.0, 1.0);
    final dustT = ((s - 0.85) / 0.15).clamp(0.0, 1.0);

    final w = max(0.5, radius * 0.009);
    final thread = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w
      ..color = _silk.withValues(alpha: 0.40 * alpha);
    final spokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * 1.4
      ..color = _silk.withValues(alpha: 0.55 * alpha);
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 4
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 2.5)
      ..color = _silk.withValues(alpha: 0.07 * alpha);
    final shadow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 1.6
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, w)
      ..color = Colors.black.withValues(alpha: 0.45 * alpha);

    // غشاوة غبرة خفيفة: الحرير القديم بيعتّم الخشب تحته شوي.
    final veil = (s < 1 ? spiralT : 1.0) * alpha;
    if (veil > 0) {
      canvas.drawCircle(
          c,
          radius,
          Paint()
            ..shader = RadialGradient(colors: [
              const Color(0xFFB8BEC8).withValues(alpha: 0.16 * veil),
              const Color(0xFFB8BEC8).withValues(alpha: 0.07 * veil),
              const Color(0x00B8BEC8),
            ], stops: const [
              0,
              0.6,
              1
            ]).createShader(Rect.fromCircle(center: c, radius: radius)));
    }

    final silk = Path();
    // الخيط اللي نزلت عليه العنكبوت: بيضل بعد ما تطلع.
    final dragTo = s < 0.12 ? Offset.lerp(edge, c, Curves.easeIn.transform(s / 0.12))! : c;
    silk
      ..moveTo(edge.dx, edge.dy)
      ..lineTo(dragTo.dx, dragTo.dy);
    // خيوط الإطار: من أطراف الأشعة لبرّا
    for (final a in web.anchors) {
      final from = web.tip(a);
      final to = web.anchorEnd(a);
      silk
        ..moveTo(from.dx, from.dy)
        ..lineTo(Offset.lerp(from, to, spokesT)!.dx, Offset.lerp(from, to, spokesT)!.dy);
    }
    final spokes = Path();
    for (var i = 0; i < web.angles.length; i++) {
      // كل شعاع بيتأخر شوي عن اللي قبله
      final k = ((spokesT * 1.6) - i / web.angles.length * 0.6).clamp(0.0, 1.0);
      if (k <= 0) continue;
      final tip = Offset.lerp(c, web.tip(i), k)!;
      spokes
        ..moveTo(c.dx, c.dy)
        ..lineTo(tip.dx, tip.dy);
    }
    Path spiral = web.spiral;
    Offset? spinner; // وين العنكبوت عم تحيك
    if (spiralT < 1) {
      spiral = Path();
      final metrics = web.spiral.computeMetrics().toList();
      var left = metrics.fold(0.0, (a, m) => a + m.length) * spiralT;
      for (final m in metrics) {
        if (left <= 0) break;
        final len = min(left, m.length);
        spiral.addPath(m.extractPath(0, len), Offset.zero);
        spinner = m.getTangentForOffset(len)?.position;
        left -= len;
      }
    }

    final shift = Offset(w * 1.8, w * 2.4);
    for (final path in [silk, spokes, spiral]) {
      canvas.drawPath(path.shift(shift), shadow);
    }
    canvas.drawPath(spokes, glow);
    canvas.drawPath(spiral, glow);
    canvas.drawPath(silk, thread);
    canvas.drawPath(spokes, spokePaint);
    canvas.drawPath(spiral, thread);
    // عقدة المركز
    if (spokesT > 0) {
      canvas.drawCircle(
          c, radius * 0.05 * spokesT, Paint()..color = _silk.withValues(alpha: 0.35 * alpha));
    }
    // غبرة وقطرات ندى على الخيوط
    if (dustT > 0) {
      final dot = Paint()..color = const Color(0xFFD8D4CC).withValues(alpha: 0.6 * dustT * alpha);
      for (final d in web.dust) {
        canvas.drawCircle(d, w * 0.9, dot);
      }
    }

    // العنكبوت
    if (s < 1) {
      Offset pos;
      double heading;
      if (s < 0.12) {
        pos = dragTo;
        heading = (c - edge).direction;
      } else if (s < 0.38) {
        pos = c;
        heading = (c - edge).direction + sin(s * 40) * 0.6;
      } else if (s < 0.88) {
        pos = spinner ?? c;
        heading = (pos - c).direction + pi / 2;
      } else {
        final k = Curves.easeIn.transform((s - 0.88) / 0.12);
        final from = spinner ?? c;
        pos = Offset.lerp(from, edge, k)!;
        heading = (edge - from).direction;
      }
      _spider(canvas, pos, heading, radius * 0.17, s, alpha);
    }
  }

  /// عنكبوت سودا صغيرة، عضهرها علامة حمرا، رجليها بتتحرك.
  void _spider(Canvas canvas, Offset pos, double heading, double s, double time, double alpha) {
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(heading + pi / 2);
    canvas.drawOval(
        Rect.fromCenter(center: Offset(s * 0.2, s * 1.0), width: s * 2.4, height: s * 1.6),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.4 * alpha)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.4));
    final leg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s * 0.16
      ..color = const Color(0xFF120D0D).withValues(alpha: alpha);
    for (var side = -1; side <= 1; side += 2) {
      for (var i = 0; i < 4; i++) {
        final wiggle = sin(time * 90 + i * 1.7 + side) * 0.18;
        final a = (-0.9 + i * 0.6 + wiggle) * side;
        final base = Offset(0, -s * 0.15 + i * s * 0.12);
        final knee = base + Offset(side * s * 0.9, (i - 1.5) * s * 0.55 - s * 0.35);
        final foot = knee + Offset(cos(a) * side * s * 0.7, (i - 1.5) * s * 0.55);
        canvas.drawPath(
            Path()
              ..moveTo(base.dx, base.dy)
              ..lineTo(knee.dx, knee.dy)
              ..lineTo(foot.dx, foot.dy),
            leg);
      }
    }
    final body = Paint()..color = const Color(0xFF1A1212).withValues(alpha: alpha);
    canvas.drawOval(
        Rect.fromCenter(center: Offset(0, s * 0.75), width: s * 1.25, height: s * 1.5), body);
    canvas.drawOval(
        Rect.fromCenter(center: Offset(0, -s * 0.25), width: s * 0.8, height: s * 0.85), body);
    // لمعة وعلامة حمرا
    canvas.drawOval(
        Rect.fromCenter(center: Offset(-s * 0.2, s * 0.45), width: s * 0.35, height: s * 0.25),
        Paint()..color = Colors.white.withValues(alpha: 0.22 * alpha));
    final mark = Path()
      ..moveTo(0, s * 0.55)
      ..lineTo(s * 0.16, s * 0.78)
      ..lineTo(0, s * 1.0)
      ..lineTo(-s * 0.16, s * 0.78)
      ..close();
    canvas.drawPath(mark, Paint()..color = const Color(0xFFB0141A).withValues(alpha: alpha));
    // عيون
    final eye = Paint()..color = const Color(0xFFE02020).withValues(alpha: 0.9 * alpha);
    canvas.drawCircle(Offset(-s * 0.14, -s * 0.52), s * 0.07, eye);
    canvas.drawCircle(Offset(s * 0.14, -s * 0.52), s * 0.07, eye);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant WebPainter old) =>
      old.t != t || old.webs != webs || old.fresh != fresh || old.old != this.old;
}

/// شكل شبكة وحدة: ثابت لكل خانة (نفس البذرة).
class _Web {
  _Web(this.c, this.angles, this.lengths, this.spiral, this.dust, this.anchors, this.anchorLens);

  final Offset c;
  final List<double> angles;
  final List<double> lengths;
  final Path spiral;
  final List<Offset> dust;
  final List<int> anchors;
  final List<double> anchorLens;

  Offset tip(int i) => c + Offset(cos(angles[i]), sin(angles[i])) * lengths[i];

  Offset anchorEnd(int i) =>
      c + Offset(cos(angles[i]), sin(angles[i])) * (lengths[i] + anchorLens[anchors.indexOf(i)]);

  static _Web make(int point, Offset c, double radius) {
    final rng = Random(point * 7919 + 31);
    double j(double a) => (rng.nextDouble() * 2 - 1) * a;

    final n = 11 + rng.nextInt(3);
    final rot = rng.nextDouble() * 2 * pi;
    final angles = <double>[for (var i = 0; i < n; i++) i * 2 * pi / n + j(0.16) + rot];
    final lengths = [for (var i = 0; i < n; i++) radius * (0.82 + rng.nextDouble() * 0.26)];

    // اللولب: من قريب المركز لقريب الأطراف، بيرتخي لجوّا بين كل شعاعين، وفيه خيوط مقطوعة.
    final spiral = Path();
    const turns = 6;
    final total = turns * n;
    Offset? last;
    var broken = false;
    final dust = <Offset>[];
    for (var k = 0; k <= total; k++) {
      final i = k % n;
      final f = k / total;
      final rr = min(lengths[i] * 0.96, radius * (0.14 + 0.8 * f) * (1 + j(0.11)));
      final pt = c + Offset(cos(angles[i]), sin(angles[i])) * rr;
      if (last == null || broken) {
        spiral.moveTo(pt.dx, pt.dy);
        broken = false;
      } else {
        final mid = (last + pt) / 2;
        final ctrl = c + (mid - c) * (0.84 + j(0.06)) + Offset(0, radius * 0.025);
        if (rng.nextDouble() < 0.07 && f > 0.15) {
          // خيط مقطوع: نص الطريق وبيتدلّى
          final hang = Offset.lerp(last, ctrl, 0.7)! + Offset(j(radius * 0.03), radius * 0.04);
          spiral.quadraticBezierTo(ctrl.dx, ctrl.dy, hang.dx, hang.dy);
          broken = true;
        } else {
          spiral.quadraticBezierTo(ctrl.dx, ctrl.dy, pt.dx, pt.dy);
        }
        if (rng.nextDouble() < 0.18) dust.add(Offset.lerp(last, pt, rng.nextDouble())!);
      }
      last = pt;
    }
    // خيوط سايبة: حرير قديم متدلّي بين الأشعة، لحتى ما تبين الشبكة هندسية
    for (var k = 0; k < 5; k++) {
      final a = rng.nextInt(n), b = (a + 2 + rng.nextInt(n - 3)) % n;
      final pa =
          c + Offset(cos(angles[a]), sin(angles[a])) * lengths[a] * (0.3 + rng.nextDouble() * 0.6);
      final pb =
          c + Offset(cos(angles[b]), sin(angles[b])) * lengths[b] * (0.3 + rng.nextDouble() * 0.6);
      final ctrl =
          (pa + pb) / 2 + Offset(j(radius * 0.15), radius * (0.1 + rng.nextDouble() * 0.2));
      spiral
        ..moveTo(pa.dx, pa.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, pb.dx, pb.dy);
    }
    final anchors = <int>[for (var i = 0; i < n; i += 3 + rng.nextInt(2)) i];
    final anchorLens = [for (final _ in anchors) radius * (0.15 + rng.nextDouble() * 0.3)];
    return _Web(c, angles, lengths, spiral, dust, anchors, anchorLens);
  }
}
