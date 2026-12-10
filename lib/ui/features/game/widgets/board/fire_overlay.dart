// الحريق (شيخ الشموع): شمعة مولعة بتوقع من فوق على خانة، بتضرب الخشب وبتولع نار على المثلث.
// كل خانة إلها "حرارة" بتلحق هدفها بنعومة: راس النار 1، الجمر وراها 0.45، والباقي 0. هيك الولعة
// والمشي خطوة والانطفاء (مع دخان) كلهم بيطلعوا من نفس الحساب بدون قطع. النار على وقت متواصل.

import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/domain/story/fire.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_geometry.dart';
import 'package:mahbousa/ui/features/game/widgets/board/cellar_art.dart';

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

  final ArtImages _art = ArtImages();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _art.load(context, <String>[...cellarFireAssets, ...cellarFlameAssets, cellarCandleAssets[1]],
        () {
      if (mounted) setState(() {});
    });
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
    _art.dispose();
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
                    fires: _art.all(cellarFireAssets),
                    flames: _art.all(cellarFlameAssets),
                    candles: _art.all(cellarCandleAssets),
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
    this.fires = const <ui.Image?>[null, null, null],
    this.flames = const <ui.Image?>[null, null, null, null],
    this.candles = const <ui.Image?>[null, null, null],
  });

  /// صور النار واللهب والشموع (cellar_art.dart)؛ null = لسا ما انحملت.
  final List<ui.Image?> fires;
  final List<ui.Image?> flames;
  final List<ui.Image?> candles;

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
      drawPointFire(canvas, fires, g, e.key, e.value, time: time);
    }
  }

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
      final cw = h * 0.6;
      final wick = drawCandle(c, candles, 1, Offset(0, h * 0.55), cw);
      if (wick != null) drawCandleFlame(c, flames, wick, cw * 1.1, time: time, seed: 4);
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
