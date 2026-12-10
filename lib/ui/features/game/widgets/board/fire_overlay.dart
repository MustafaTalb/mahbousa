// الحريق (شيخ الشموع): شمعة مولعة بتوقع من فوق على خانة، بتضرب الخشب وبتولع نار على المثلث.
// كل خانة إلها "حرارة" بتلحق هدفها بنعومة: راس النار 1، الجمر وراها 0.45، والباقي 0. هيك الولعة
// والمشي خطوة والانطفاء (مع دخان) كلهم بيطلعوا من نفس الحساب بدون قطع. النار على وقت متواصل.

import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/domain/story/fire.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_geometry.dart';

/// وقعة الشمعة (ثواني) لحد ما تضرب الطاولة.
const double fireDropSecs = 0.6;

class FireOverlay extends StatefulWidget {
  const FireOverlay({super.key, required this.fire, required this.child, this.onLand});

  final Fire? fire;

  /// طبقة الحجار: النار تحتها، والشمعة الواقعة والفلاش فوقها.
  final Widget child;

  /// لحظة ما الشمعة بتضرب الطاولة (للصوت والرجّة).
  final VoidCallback? onLand;

  @override
  State<FireOverlay> createState() => _FireOverlayState();
}

class _FireOverlayState extends State<FireOverlay> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);
  Duration _last = Duration.zero;
  double _time = 0;

  /// حرارة كل خانة (0..1)، وكم دخان عم يطلع منها (بيزيد لما تبرد).
  final Map<int, double> _heat = <int, double>{};
  final Map<int, double> _smoke = <int, double>{};

  /// الشمعة الواقعة: عالخانة [_dropAt] من الوقت [_dropStart].
  int? _dropAt;
  double _dropStart = 0;
  bool _landed = true;

  @override
  void initState() {
    super.initState();
    final f = widget.fire;
    if (f != null) {
      for (final p in f.points) {
        _heat[p] = p == f.head ? 1 : 0.45;
      }
      _ensure();
    }
  }

  @override
  void didUpdateWidget(FireOverlay old) {
    super.didUpdateWidget(old);
    final f = widget.fire;
    if (f != null && old.fire == null) {
      _dropAt = f.head;
      _dropStart = _time;
      _landed = false;
    }
    if (f != old.fire) _ensure();
  }

  void _ensure() {
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration e) {
    final dt = _last == Duration.zero ? 0.016 : (e - _last).inMicroseconds / 1e6;
    _last = e;
    _time += dt.clamp(0.0, 0.1);
    if (!_landed && _time - _dropStart >= fireDropSecs) {
      _landed = true;
      widget.onLand?.call();
    }
    final f = widget.fire;
    final targets = <int, double>{
      if (f != null && _landed) f.head: 1.0,
      if (f != null && _landed && f.tail != null) f.tail!: 0.45,
    };
    for (final p in <int>{..._heat.keys, ...targets.keys}) {
      final h = _heat[p] ?? 0;
      final to = targets[p] ?? 0;
      final tau = to > h ? 0.45 : 0.8;
      final next = h + (to - h) * (1 - exp(-dt / tau));
      if (next < h) _smoke[p] = min(1.0, (_smoke[p] ?? 0) + (h - next) * 2.5);
      if (next < 0.01 && to == 0) {
        _heat.remove(p);
      } else {
        _heat[p] = next;
      }
    }
    for (final p in _smoke.keys.toList()) {
      final s = _smoke[p]! - dt * 0.35;
      if (s <= 0) {
        _smoke.remove(p);
      } else {
        _smoke[p] = s;
      }
    }
    final dropping = _dropAt != null && _time - _dropStart < fireDropSecs + 0.5;
    if (!dropping) _dropAt = null;
    _frame.value++;
    if (f == null && _heat.isEmpty && _smoke.isEmpty && _dropAt == null) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget layer(bool air) => IgnorePointer(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _frame,
              builder: (context, _) {
                if (_heat.isEmpty && _smoke.isEmpty && _dropAt == null) {
                  return const SizedBox.expand();
                }
                return CustomPaint(
                  size: Size.infinite,
                  painter: FirePainter(
                    heat: Map<int, double>.of(_heat),
                    smoke: Map<int, double>.of(_smoke),
                    time: _time,
                    air: air,
                    dropAt: _dropAt,
                    dropT: _dropAt == null ? 0 : (_time - _dropStart) / fireDropSecs,
                  ),
                );
              },
            ),
          ),
        );
    return Stack(fit: StackFit.expand, children: [layer(false), widget.child, layer(true)]);
  }
}

/// رسم النار. [heat] حرارة كل خانة، [time] ثواني متواصلة، [dropT] تقدّم وقعة الشمعة (1 = ضربت).
class FirePainter extends CustomPainter {
  FirePainter({
    required this.heat,
    required this.smoke,
    required this.time,
    required this.air,
    this.dropAt,
    this.dropT = 0,
  });

  final Map<int, double> heat;
  final Map<int, double> smoke;
  final double time;
  final bool air;
  final int? dropAt;
  final double dropT;

  static const Color _clear = Color(0x00000000);

  @override
  void paint(Canvas canvas, Size size) {
    final g = BoardGeometry(size);
    if (air) {
      final p = dropAt;
      if (p != null) _drop(canvas, g, p);
      return;
    }
    for (final e in heat.entries) {
      _scorch(canvas, g, e.key, e.value);
    }
    for (final e in smoke.entries) {
      _smokeAt(canvas, g, e.key, e.value);
    }
    for (final e in heat.entries) {
      _flames(canvas, g, e.key, e.value);
    }
  }

  double _flick(double k) =>
      0.72 +
      0.16 * sin(time * 6.1 + k) +
      0.08 * sin(time * 13.7 + k * 2.3) +
      0.04 * sin(time * 23.0 + k);

  /// الخشب المحروق تحت النار: سواد على المثلث، وجمر أحمر بيتنفّس.
  void _scorch(Canvas c, BoardGeometry g, int p, double h) {
    final tri = g.triangle(p);
    final b = g.triangleBounds(p);
    final top = g.isTop(p);
    final base = Offset(b.center.dx, top ? b.top : b.bottom);
    final r = b.height * 1.05;
    c.save();
    c.clipPath(tri);
    c.drawCircle(
        base,
        r,
        Paint()
          ..shader = RadialGradient(colors: [
            const Color(0xFF0A0503).withValues(alpha: 0.85 * min(1.0, h * 1.6)),
            const Color(0xFF1A0C06).withValues(alpha: 0.55 * min(1.0, h * 1.6)),
            _clear,
          ], stops: const [
            0,
            0.6,
            1
          ]).createShader(Rect.fromCircle(center: base, radius: r)));
    // جمر: نقط حمرا بتنبض
    final rng = Random(p * 613 + 7);
    for (var i = 0; i < 16; i++) {
      final f = rng.nextDouble() * 0.85;
      final x = b.center.dx + (rng.nextDouble() - 0.5) * b.width * (1 - f) * 0.8;
      final y = top ? b.top + b.height * f : b.bottom - b.height * f;
      final pulse = 0.5 + 0.5 * sin(time * (1.5 + rng.nextDouble() * 2) + i * 1.7);
      final rad = g.colW * (0.03 + 0.05 * rng.nextDouble());
      c.drawCircle(
          Offset(x, y),
          rad * 2.2,
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = RadialGradient(colors: [
              const Color(0xFFFF6A1A).withValues(alpha: (0.25 + 0.55 * pulse) * h),
              const Color(0xFF8A1A05).withValues(alpha: 0.3 * pulse * h),
              _clear,
            ], stops: const [
              0,
              0.4,
              1
            ]).createShader(Rect.fromCircle(center: Offset(x, y), radius: rad * 2.2)));
    }
    c.restore();
  }

  /// ألسنة النار على طول المثلث: لهب كبير بيترجف وألسنة صغيرة طالعة لفوق، وشرار.
  void _flames(Canvas c, BoardGeometry g, int p, double h) {
    if (h < 0.02) return;
    final w = g.colW;
    final b = g.triangleBounds(p);
    final top = g.isTop(p);
    final seed = p * 31.0;
    double yAt(double f) => top ? b.top + b.height * f : b.bottom - b.height * f;
    // وهج عالخشب حوالين النار
    final glow = Rect.fromCenter(
        center: Offset(b.center.dx, yAt(0.35)), width: b.width * 2.6, height: b.height * 1.3);
    c.drawOval(
        glow,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = RadialGradient(colors: [
            const Color(0xFFFF8A2A).withValues(alpha: 0.42 * h * _flick(seed)),
            const Color(0xFF7A1C06).withValues(alpha: 0.25 * h),
            _clear,
          ], stops: const [
            0,
            0.45,
            1
          ]).createShader(glow));
    // المثلث نفسه حامي: وهج برتقاني جوّاه من القاعدة للراس
    c.save();
    c.clipPath(g.triangle(p));
    c.drawRect(
        b,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = LinearGradient(
            begin: top ? Alignment.topCenter : Alignment.bottomCenter,
            end: top ? Alignment.bottomCenter : Alignment.topCenter,
            colors: [
              const Color(0xFFFF7A22).withValues(alpha: 0.32 * h * _flick(seed + 4)),
              const Color(0xFFB02A08).withValues(alpha: 0.22 * h),
              const Color(0xFF5A1204).withValues(alpha: 0.15 * h),
            ],
          ).createShader(b));
    c.restore();
    // ألسنة النار: صفوف على طول المثلث، وبكل صف كم لسان على عرضه هونيك. كل لسان بيترجف
    // وبيتمايل لحاله.
    for (var row = 4; row >= 0; row--) {
      final f = 0.04 + 0.18 * row;
      final room = 1 - f;
      final n = max(1, (2.8 * room).round());
      for (var j = 0; j < n; j++) {
        final k = seed + row * 2.9 + j * 5.3;
        final x = b.center.dx +
            (n == 1 ? 0 : (j / (n - 1) - 0.5)) * b.width * room * 0.55 +
            sin(k * 1.9) * b.width * 0.04 * room;
        final vary = 0.8 + 0.4 * ((k * 0.37) % 1.0);
        final ht = w * (1.0 + 1.3 * room) * vary * _flick(k) * h;
        final tw = w * (0.18 + 0.14 * room) * (0.6 + 0.4 * h);
        final sway = (sin(time * 2.1 + k) * 0.6 + sin(time * 5.3 + k * 1.7) * 0.4) * tw * 0.6;
        _tongue(c, Offset(x, yAt(f) + w * 0.05), tw, ht, sway, h);
      }
    }
    // شرار
    for (var i = 0; i < 12; i++) {
      final life = time * (0.55 + 0.04 * i) + i * 0.211;
      final ph = life % 1.0;
      final rng = Random(p * 499 + i * 61 + life.floor() * 13);
      final f = rng.nextDouble() * 0.7;
      final from = Offset(b.center.dx + (rng.nextDouble() - 0.5) * b.width * 0.6 * (1 - f), yAt(f));
      final drift = (rng.nextDouble() - 0.5) * w * 0.6;
      final at = from.translate(drift * ph + sin(time * 4 + i) * w * 0.04, -w * 1.7 * ph * h);
      c.drawCircle(
          at,
          w * (0.012 + 0.02 * (1 - ph)),
          Paint()
            ..blendMode = BlendMode.plus
            ..color = Color.lerp(const Color(0xFFFFE6A0), const Color(0xFFFF5A10), ph)!
                .withValues(alpha: 0.95 * sin(ph * pi) * h));
    }
  }

  /// لسان نار: دمعة بقاعدة مدوّرة وراس مدبّب بيتمايل، أبيض-أصفر تحت لبرتقاني لأحمر بيختفي.
  void _tongue(Canvas c, Offset base, double w, double h, double sway, double a) {
    if (h < 1 || w < 1) return;
    final tip = base.translate(sway, -h);
    final midL = base.translate(-w * 0.5 + sway * 0.25, -h * 0.35);
    final midR = base.translate(w * 0.5 + sway * 0.25, -h * 0.35);
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..cubicTo(tip.dx - w * 0.05, tip.dy + h * 0.3, midR.dx, midR.dy - h * 0.1, midR.dx, midR.dy)
      ..cubicTo(midR.dx, midR.dy + h * 0.25, base.dx + w * 0.3, base.dy + w * 0.12, base.dx,
          base.dy + w * 0.12)
      ..cubicTo(
          base.dx - w * 0.3, base.dy + w * 0.12, midL.dx, midL.dy + h * 0.25, midL.dx, midL.dy)
      ..cubicTo(midL.dx, midL.dy - h * 0.1, tip.dx + w * 0.05, tip.dy + h * 0.3, tip.dx, tip.dy)
      ..close();
    final box = Rect.fromLTRB(base.dx - w, tip.dy, base.dx + w, base.dy + w * 0.12);
    c.drawPath(
        path,
        Paint()
          ..blendMode = BlendMode.plus
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.1)
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              const Color(0xFFE8701E).withValues(alpha: 0.35 * a),
              const Color(0xFFFFE8A8).withValues(alpha: 0.6 * a),
              const Color(0xFFFF9A2C).withValues(alpha: 0.5 * a),
              const Color(0xFFD0380C).withValues(alpha: 0.3 * a),
              _clear,
            ],
            stops: const [0, 0.25, 0.5, 0.75, 1],
          ).createShader(box));
  }

  /// دخان طالع (أكتر لما النار عم تبرد أو تنطفي).
  void _smokeAt(Canvas c, BoardGeometry g, int p, double s) {
    final w = g.colW;
    final b = g.triangleBounds(p);
    final top = g.isTop(p);
    for (var i = 0; i < 7; i++) {
      final life = time * (0.3 + 0.05 * i) + i * 0.37;
      final ph = life % 1.0;
      final rng = Random(p * 977 + i * 131 + life.floor() * 7);
      final f = rng.nextDouble() * 0.6;
      final from = Offset(b.center.dx + (rng.nextDouble() - 0.5) * b.width * 0.5,
          top ? b.top + b.height * f : b.bottom - b.height * f);
      final at = from.translate(sin(time + i) * w * 0.15, -w * 1.6 * ph);
      final rad = w * (0.22 + 0.4 * ph);
      c.drawCircle(
          at,
          rad,
          Paint()
            ..color = const Color(0xFF2A221E).withValues(alpha: 0.5 * sin(ph * pi) * s)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, rad * 0.7));
    }
  }

  /// الشمعة الواقعة من فوق، بتلف وهي نازلة، وفلاش لما تضرب.
  void _drop(Canvas c, BoardGeometry g, int p) {
    final b = g.triangleBounds(p);
    final top = g.isTop(p);
    final land = Offset(b.center.dx, top ? b.top + b.height * 0.3 : b.bottom - b.height * 0.3);
    final w = g.colW * 0.3;
    final h = g.colW * 0.95;
    if (dropT < 1) {
      final k = Curves.easeIn.transform(dropT.clamp(0.0, 1.0));
      final from = Offset(land.dx + g.colW * 0.8, -h * 1.5);
      final at = Offset.lerp(from, land, k)!;
      final scale = 1.5 - 0.5 * k; // بتقرب من الكاميرا وهي نازلة: أكبر بالأول
      c.save();
      c.translate(at.dx, at.dy);
      c.rotate(-0.4 - k * 2.2);
      c.scale(scale);
      // ظل خفيف للشمعة على الطاولة بيقرب
      paintCandle(c, Offset(0, h / 2), w, h, time: time, flame: 1.0 - 0.3 * k);
      c.restore();
      // ظل عالطاولة
      c.drawOval(
          Rect.fromCenter(center: land, width: w * 3 * k, height: w * 1.2 * k),
          Paint()
            ..color = Colors.black.withValues(alpha: 0.35 * k)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.6));
      return;
    }
    // الضربة: فلاش برتقاني بيكبر وبيختفي، وشرار طاير
    final a = ((dropT - 1) * fireDropSecs / 0.5).clamp(0.0, 1.0);
    final r = g.colW * (0.6 + 2.4 * Curves.easeOut.transform(a));
    c.drawCircle(
        land,
        r,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = RadialGradient(colors: [
            const Color(0xFFFFF0C0).withValues(alpha: 0.9 * (1 - a)),
            const Color(0xFFFF7A1A).withValues(alpha: 0.5 * (1 - a)),
            _clear,
          ], stops: const [
            0,
            0.35,
            1
          ]).createShader(Rect.fromCircle(center: land, radius: r)));
    final rng = Random(p * 37);
    for (var i = 0; i < 22; i++) {
      final ang = rng.nextDouble() * 2 * pi;
      final sp = g.colW * (0.8 + 1.8 * rng.nextDouble());
      final at = land +
          Offset(cos(ang), sin(ang)) * sp * Curves.easeOut.transform(a) +
          Offset(0, g.colW * 0.8 * a * a);
      c.drawCircle(
          at,
          g.colW * 0.025 * (1 - a) + 0.5,
          Paint()
            ..blendMode = BlendMode.plus
            ..color = const Color(0xFFFFD27A).withValues(alpha: 1 - a));
    }
  }

  @override
  bool shouldRepaint(FirePainter old) => true;
}

/// شمعة شمع: جسم عاجي مع سيلان، فتيلة، ولهب بيترجف. [base] نص قاعدتها، [flame] قدّيش مولعة (0..1).
void paintCandle(Canvas c, Offset base, double w, double h,
    {required double time, double flame = 1, double seed = 0, double smoke = 0}) {
  final body = Rect.fromLTWH(base.dx - w / 2, base.dy - h, w, h);
  final rr = RRect.fromRectAndCorners(body,
      topLeft: Radius.circular(w * 0.2),
      topRight: Radius.circular(w * 0.2),
      bottomLeft: Radius.circular(w * 0.08),
      bottomRight: Radius.circular(w * 0.08));
  // الجسم: عاجي بضو جانبي
  c.drawRRect(
      rr,
      Paint()
        ..shader = LinearGradient(colors: const [
          Color(0xFF8A7458),
          Color(0xFFF2E6CC),
          Color(0xFFD9C7A2),
          Color(0xFF6E5A42),
        ], stops: const [
          0,
          0.35,
          0.65,
          1
        ]).createShader(body));
  // ضو اللهب عراس الشمعة
  if (flame > 0) {
    c.drawRRect(
        rr,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFFFC870).withValues(alpha: 0.55 * flame),
              const Color(0x00FFC870),
            ],
            stops: const [0, 0.45],
          ).createShader(body));
  }
  // سيلان الشمع
  final rng = Random((seed * 1000).round() + 3);
  for (var i = 0; i < 3; i++) {
    final x = body.left + w * (0.15 + 0.7 * rng.nextDouble());
    final len = h * (0.12 + 0.3 * rng.nextDouble());
    final dw = w * (0.12 + 0.08 * rng.nextDouble());
    final drip = RRect.fromRectAndRadius(
        Rect.fromLTWH(x - dw / 2, body.top + w * 0.05, dw, len), Radius.circular(dw / 2));
    c.drawRRect(drip, Paint()..color = const Color(0xFFF7EEDA).withValues(alpha: 0.85));
  }
  // الصحن (ذوب الشمع عالقاعدة)
  c.drawOval(Rect.fromCenter(center: base, width: w * 1.5, height: w * 0.4),
      Paint()..color = const Color(0xFFCDB894));
  // الفتيلة
  final wickTop = Offset(base.dx, body.top - w * 0.32);
  c.drawLine(
      Offset(base.dx, body.top + w * 0.05),
      wickTop,
      Paint()
        ..color = const Color(0xFF1A1210)
        ..strokeWidth = max(1.0, w * 0.09)
        ..strokeCap = StrokeCap.round);
  if (flame > 0) paintFlame(c, wickTop, w * 0.62 * flame, time: time, seed: seed);
  if (smoke > 0) {
    // خيط دخان رفيع طالع من الفتيلة المطفية
    final path = Path()..moveTo(wickTop.dx, wickTop.dy);
    for (var i = 1; i <= 12; i++) {
      final k = i / 12;
      path.lineTo(
          wickTop.dx + sin(time * 1.6 + k * 5 + seed) * w * 0.35 * k, wickTop.dy - h * 0.9 * k);
    }
    c.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.0, w * 0.12)
          ..color = const Color(0xFFB8B0A8).withValues(alpha: 0.35 * smoke)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.12));
  }
}

/// لهب شمعة: دمعة بترجف، قلب أزرق تحت، وأصفر وبرتقاني فوق، وهالة. [size] عرض اللهب تقريبًا.
void paintFlame(Canvas c, Offset wick, double size, {required double time, double seed = 0}) {
  final f = 0.88 +
      0.08 * sin(time * 9.0 + seed) +
      0.05 * sin(time * 17.3 + seed * 2.1) +
      0.03 * sin(time * 31.0 + seed);
  final sway = sin(time * 3.3 + seed) * size * 0.12 + sin(time * 7.1 + seed) * size * 0.05;
  final hgt = size * 2.6 * f;
  final halo = Rect.fromCircle(center: wick.translate(0, -hgt * 0.4), radius: size * 4.5);
  c.drawCircle(
      halo.center,
      halo.width / 2,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = RadialGradient(colors: [
          const Color(0xFFFFB050).withValues(alpha: 0.35 * f),
          const Color(0xFFFF8A20).withValues(alpha: 0.1),
          const Color(0x00000000),
        ], stops: const [
          0,
          0.35,
          1
        ]).createShader(halo));
  Path drop(double s) {
    final tip = wick.translate(sway * 1.6, -hgt * s);
    final bot = wick.translate(0, size * 0.15 * s);
    final r = size * 0.5 * s;
    return Path()
      ..moveTo(tip.dx, tip.dy)
      ..cubicTo(tip.dx + r * 0.3, tip.dy + hgt * 0.35 * s, bot.dx + r * 1.15, bot.dy - r * 0.9,
          bot.dx, bot.dy)
      ..cubicTo(bot.dx - r * 1.15, bot.dy - r * 0.9, tip.dx - r * 0.3, tip.dy + hgt * 0.35 * s,
          tip.dx, tip.dy)
      ..close();
  }

  final outer = drop(1);
  final ob = outer.getBounds();
  c.drawPath(
      outer,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: const [Color(0xFFFF9A2A), Color(0xFFFFC24A), Color(0x00FF6A10)],
          stops: const [0, 0.55, 1],
        ).createShader(ob)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, size * 0.08));
  final inner = drop(0.62);
  c.drawPath(
      inner,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: const [Color(0xFF6A8CFF), Color(0xFFFFF6D8), Color(0xFFFFE9A0)],
          stops: const [0, 0.3, 1],
        ).createShader(inner.getBounds()));
}
