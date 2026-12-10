// قبو الشموع: 3 شموع على البار (بالمحبوسة ما في ضرب، فالبار فاضي دايمًا).
// أول المباراة الطاولة غرقانة بالعتمة؛ عود كبريت بينقدح وبيولّع الشموع وحدة ورا التانية، كل وحدة
// بتفتح بقعة ضو، وبالآخر العتمة بتنزاح عن الطاولة كلها. بعدها الشموع بتضل مولعة للآخر.

import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/ui/features/game/widgets/board/board_geometry.dart';
import 'package:mahbousa/ui/features/game/widgets/board/cellar_art.dart';

/// مدة مشهد التوليع.
const int cellarIntroMs = 5400;

/// لحظات المشهد (من 0 لـ 1): قدحة الكبريت، وتوليع كل شمعة (فوق، تحت، النص)، وبعدين بتنزاح العتمة.
const double cellarStrike = 0.10;
const List<double> cellarLights = <double>[0.32, 0.50, 0.65];
const double cellarLiftFrom = 0.70;
const double cellarLiftTo = 0.96;

/// شمعة عالبار: [art] أي صورة (0 طويلة، 1 نص، 2 قصيرة)، [base] نص قاعدتها، [w] عرضها، [h] طولها.
typedef CellarCandle = ({int art, Offset base, double w, double h});

/// الشموع عالبار: النص فوق، القصيرة تحت، والطويلة بالنص.
List<CellarCandle> cellarCandles(BoardGeometry g, List<ui.Image?> art) {
  final x = g.barRect.center.dx;
  final w = g.barW * 1.05;
  double h(int i) => candleHeight(art, i, w);
  return <CellarCandle>[
    (art: 1, base: Offset(x, g.margin + g.fieldH * 0.25), w: w, h: h(1)),
    (art: 2, base: Offset(x, g.size.height - g.margin - g.fieldH * 0.02), w: w, h: h(2)),
    (art: 0, base: Offset(x, g.size.height / 2 + h(0) * 0.5), w: w, h: h(0)),
  ];
}

/// راس فتيلة الشمعة.
Offset _wick(CellarCandle c) => Offset(c.base.dx + (cellarWickAt[c.art].dx - 0.5) * c.w,
    c.base.dy - c.h * (1 - cellarWickAt[c.art].dy));

/// قدّيش الشمعة [i] مولعة عند [v] من المشهد.
double cellarLit(int i, double v) =>
    Curves.easeOut.transform(((v - cellarLights[i]) / 0.06).clamp(0.0, 1.0));

/// كثافة العتمة عند [v].
double cellarDark(double v) => v <= cellarLiftFrom
    ? 0.96
    : 0.96 *
        (1 -
            Curves.easeInOut.transform(
                ((v - cellarLiftFrom) / (cellarLiftTo - cellarLiftFrom)).clamp(0.0, 1.0)));

class CellarCandles extends StatefulWidget {
  const CellarCandles({super.key, required this.intro, required this.dark});

  /// تقدّم مشهد التوليع (1 = خلص).
  final Animation<double> intro;

  /// false: الشموع وضوها (تحت الحجار). true: العتمة وعود الكبريت (فوق كل شي).
  final bool dark;

  @override
  State<CellarCandles> createState() => _CellarCandlesState();
}

class _CellarCandlesState extends State<CellarCandles> with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _time = ValueNotifier<double>(0);
  final ArtImages _art = ArtImages();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _art.load(context, <String>[...cellarCandleAssets, ...cellarFlameAssets], () {
      if (mounted) setState(() {});
    });
  }

  late final Ticker _ticker = createTicker((e) => _time.value = e.inMicroseconds / 1e6);

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void dispose() {
    _art.dispose();
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[_time, widget.intro]),
          builder: (context, _) {
            final v = widget.intro.value;
            if (widget.dark && v >= cellarLiftTo) return const SizedBox.expand();
            return CustomPaint(
              size: Size.infinite,
              painter: CellarPainter(
                v: v,
                time: _time.value,
                dark: widget.dark,
                candles: _art.all(cellarCandleAssets),
                flames: _art.all(cellarFlameAssets),
              ),
            );
          },
        ),
      ),
    );
  }
}

class CellarPainter extends CustomPainter {
  CellarPainter({
    required this.v,
    required this.time,
    required this.dark,
    this.candles = const <ui.Image?>[null, null, null],
    this.flames = const <ui.Image?>[null, null, null, null],
  });

  final double v;
  final double time;
  final bool dark;
  final List<ui.Image?> candles;
  final List<ui.Image?> flames;

  double _flick(int i) => 0.9 + 0.07 * sin(time * 7 + i * 2.1) + 0.03 * sin(time * 19 + i);

  @override
  void paint(Canvas canvas, Size size) {
    final g = BoardGeometry(size);
    final spots = cellarCandles(g, candles);
    if (dark) {
      _darkness(canvas, size, g, spots);
      return;
    }
    // ضو الشموع عالخشب، وبعدين الشموع نفسها
    for (var i = 0; i < spots.length; i++) {
      final k = cellarLit(i, v);
      if (k <= 0) continue;
      final at = _wick(spots[i]);
      final r = g.colW * (2.4 + (i == 2 ? 0.8 : 0)) * _flick(i);
      canvas.drawCircle(
          at,
          r,
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = RadialGradient(colors: [
              const Color(0xFFFFB45A).withValues(alpha: 0.22 * k),
              const Color(0xFFFF8A30).withValues(alpha: 0.07 * k),
              const Color(0x00000000),
            ], stops: const [
              0,
              0.4,
              1
            ]).createShader(Rect.fromCircle(center: at, radius: r)));
    }
    for (var i = 0; i < spots.length; i++) {
      final c = spots[i];
      // ظل الشمعة عالبار
      canvas.drawOval(
          Rect.fromCenter(
              center: c.base.translate(0, c.w * 0.1), width: c.w * 2, height: c.w * 0.6),
          Paint()
            ..color = Colors.black.withValues(alpha: 0.45)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, c.w * 0.25));
      final wick = drawCandle(canvas, candles, c.art, c.base, c.w);
      if (wick != null) {
        drawCandleFlame(canvas, flames, wick, c.w * 1.05,
            time: time, seed: i * 1.7, k: cellarLit(i, v));
      }
    }
  }

  /// العتمة: سواد فوق الطاولة كلها، مع بقعة ضو حوالين كل شمعة مولعة وحوالين عود الكبريت.
  void _darkness(Canvas c, Size size, BoardGeometry g, List<CellarCandle> candles) {
    final a = cellarDark(v);
    final full = Offset.zero & size;
    if (a > 0) {
      c.saveLayer(full, Paint());
      c.drawRect(full, Paint()..color = Colors.black.withValues(alpha: a));
      void hole(Offset at, double r, double strength) {
        if (r <= 0 || strength <= 0) return;
        c.drawCircle(
            at,
            r,
            Paint()
              ..blendMode = BlendMode.dstOut
              ..shader = RadialGradient(colors: [
                Colors.black.withValues(alpha: 0.95 * strength),
                Colors.black.withValues(alpha: 0.55 * strength),
                const Color(0x00000000),
              ], stops: const [
                0,
                0.45,
                1
              ]).createShader(Rect.fromCircle(center: at, radius: r)));
      }

      for (var i = 0; i < candles.length; i++) {
        final k = cellarLit(i, v);
        hole(_wick(candles[i]).translate(0, candles[i].h * 0.3),
            g.colW * (1.4 + 2.2 * k + (i == 2 ? 1.0 * k : 0)) * _flick(i), k);
      }
      final m = _match(candles);
      if (m != null) hole(m.$1, g.colW * 1.3 * m.$2, m.$2);
      c.restore();
    }
    // عود الكبريت فوق العتمة
    final m = _match(candles);
    if (m != null) _paintMatch(c, g, m.$1, m.$2);
  }

  /// مكان راس عود الكبريت وقدّيش مولع، أو null.
  (Offset, double)? _match(List<CellarCandle> candles) {
    if (v < cellarStrike || v > cellarLights.last + 0.07) return null;
    final start =
        Offset(candles[2].base.dx + candles[2].w * 2.2, candles[2].base.dy - candles[2].h * 0.4);
    final stops = <(double, Offset)>[
      (cellarStrike + 0.03, start),
      for (var i = 0; i < candles.length; i++)
        (cellarLights[i], _wick(candles[i]).translate(0, -2)),
    ];
    var at = start;
    var prevT = cellarStrike;
    var prev = start;
    for (final (t, p) in stops) {
      if (v <= t) {
        final k = Curves.easeInOut.transform(((v - prevT) / (t - prevT)).clamp(0.0, 1.0));
        // بيمشي بقوس صغير
        at = Offset.lerp(prev, p, k)!.translate(0, -sin(k * pi) * (p - prev).distance * 0.15);
        break;
      }
      at = p;
      prevT = t;
      prev = p;
    }
    final grow = ((v - cellarStrike) / 0.025).clamp(0.0, 1.0);
    final fade = 1 - ((v - cellarLights.last - 0.02) / 0.05).clamp(0.0, 1.0);
    return (at, grow * fade);
  }

  void _paintMatch(Canvas c, BoardGeometry g, Offset head, double k) {
    final len = g.colW * 1.1;
    final dir = const Offset(0.55, 0.83);
    final end = head + dir * len;
    c.drawLine(
        head,
        end,
        Paint()
          ..color = const Color(0xFFB08A5A).withValues(alpha: min(1.0, k * 2))
          ..strokeWidth = g.colW * 0.07
          ..strokeCap = StrokeCap.round);
    c.drawCircle(head, g.colW * 0.06, Paint()..color = const Color(0xFF3A1A10));
    // شرار القدحة
    final s = ((v - cellarStrike) / 0.03).clamp(0.0, 1.0);
    if (s < 1) {
      final rng = Random(11);
      for (var i = 0; i < 14; i++) {
        final ang = rng.nextDouble() * 2 * pi;
        final d = g.colW * (0.3 + rng.nextDouble()) * s;
        c.drawCircle(
            head + Offset(cos(ang), sin(ang)) * d,
            g.colW * 0.02 + 0.5,
            Paint()
              ..blendMode = BlendMode.plus
              ..color = const Color(0xFFFFE0A0).withValues(alpha: 1 - s));
      }
    }
    drawCandleFlame(c, flames, head, g.colW * 0.45, time: time, seed: 5, k: k);
  }

  @override
  bool shouldRepaint(CellarPainter old) => true;
}
