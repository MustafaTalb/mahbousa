// قبو الشموع: الشموع المرسومة بزوايا طاولة شيخ الشموع نفسها (صورة الطاولة).
// أول المباراة الطاولة غرقانة بالعتمة والشموع مطفية؛ عود كبريت بينقدح وبيولّعهن وحدة ورا التانية (كل
// وحدة بتفتح بقعة ضو)، وبعدين العتمة بتنزاح. بعدها بيضلّوا مولعين للآخر: لهب (صور جيمني بتتنقّل بين
// أشكالها) وضو دافي بيرجف حواليهن.

import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/ui/features/game/widgets/board/cellar_art.dart';

/// مدة مشهد التوليع.
const int cellarIntroMs = 5400;

/// لحظات المشهد (من 0 لـ 1): قدحة الكبريت، وتوليع كل شمعة (تحت يسار، فوق يسار، فوق يمين)، وبعدين
/// بتنزاح العتمة.
const double cellarStrike = 0.10;
const List<double> cellarLights = <double>[0.30, 0.45, 0.65];
const double cellarLiftFrom = 0.72;
const double cellarLiftTo = 0.96;

/// راس فتيلة كل شمعة بصورة الطاولة (نسبة من عرضها وطولها): تحت يسار، فوق يسار، فوق يمين (ترتيب التوليع).
const List<Offset> _wicksWide = <Offset>[
  Offset(0.0071, 0.923),
  Offset(0.0145, 0.018),
  Offset(0.9792, 0.033),
];
const List<Offset> _wicksTall = <Offset>[
  Offset(0.0086, 0.923),
  Offset(0.0177, 0.018),
  Offset(0.9747, 0.033),
];

/// فتايل الشموع عطاولة بحجم [size]؛ [tall] إذا الطاولة بصورتها الطويلة (التابلت).
List<Offset> cellarWicks(Size size, {required bool tall}) => <Offset>[
      for (final w in tall ? _wicksTall : _wicksWide) Offset(w.dx * size.width, w.dy * size.height),
    ];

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

/// شموع الطاولة ولهبها، والعتمة وعود الكبريت أول المباراة ([intro]: تقدّم المشهد، null = مولعين).
/// ما بياخد لمس، وبيطلع لبرّا حدود الطاولة (اللهب فوق الشمعة).
class CellarCandles extends StatefulWidget {
  final bool tall;
  final Animation<double>? intro;

  const CellarCandles({super.key, required this.tall, this.intro});

  @override
  State<CellarCandles> createState() => _CellarCandlesState();
}

class _CellarCandlesState extends State<CellarCandles> with SingleTickerProviderStateMixin {
  final ArtImages _art = ArtImages();
  final ValueNotifier<double> _time = ValueNotifier<double>(0);
  late final Ticker _ticker = createTicker((e) => _time.value = e.inMicroseconds / 1e6);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _art.load(context, cellarFlameAssets, () {
      if (mounted) setState(() {});
    });
    if (!_ticker.isActive) _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    _art.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final intro = widget.intro;
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: CellarCandlesPainter(
            time: _time,
            intro: intro,
            flames: _art.all(cellarFlameAssets),
            tall: widget.tall,
          ),
        ),
      ),
    );
  }
}

class CellarCandlesPainter extends CustomPainter {
  final ValueListenable<double> time;
  final Animation<double>? intro;
  final List<ui.Image?> flames;
  final bool tall;

  CellarCandlesPainter({required this.time, this.intro, required this.flames, required this.tall})
      : super(repaint: intro == null ? time : Listenable.merge(<Listenable>[time, intro]));

  double get _v => intro?.value ?? 1;

  double _flick(double t, int i) {
    final s = i * 1.37;
    return 0.9 +
        0.05 * sin(t * 7.1 + s) +
        0.04 * sin(t * 13.7 + s * 2) +
        0.02 * sin(t * 29 + s * 3);
  }

  @override
  void paint(Canvas c, Size size) {
    final t = time.value;
    final v = _v;
    final wicks = cellarWicks(size, tall: tall);
    final h = size.width * 0.036;
    if (v < cellarLiftTo) _darkness(c, size, wicks, h, t, v);
    for (var i = 0; i < wicks.length; i++) {
      final k = cellarLit(i, v);
      if (k <= 0) continue;
      final wick = wicks[i];
      final flick = _flick(t, i);
      // ضو دافي عالطاولة حوالين الشمعة
      final r = size.width * 0.14 * (0.97 + 0.03 * flick);
      final pool = Rect.fromCircle(center: wick.translate(0, h * 0.2), radius: r);
      c.drawCircle(
          pool.center,
          r,
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = RadialGradient(colors: [
              const Color(0xFFFF9A40).withValues(alpha: 0.16 * flick * k),
              const Color(0xFFFF7A20).withValues(alpha: 0.05 * flick * k),
              const Color(0x00000000),
            ], stops: const [
              0,
              0.35,
              1
            ]).createShader(pool));
      drawCandleFlame(c, flames, wick, h, time: t, seed: i * 1.37, k: k);
    }
    final m = _match(size, wicks, v);
    if (m != null) _paintMatch(c, size, m.$1, m.$2, t, v);
  }

  /// العتمة: سواد فوق الطاولة كلها، مع بقعة ضو حوالين كل شمعة مولعة وحوالين عود الكبريت.
  void _darkness(Canvas c, Size size, List<Offset> wicks, double h, double t, double v) {
    final a = cellarDark(v);
    if (a <= 0) return;
    // العتمة بتغطي اللهب اللي طالع فوق حد الطاولة كمان
    final full = Rect.fromLTRB(-h, -h * 2, size.width + h, size.height + h);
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

    for (var i = 0; i < wicks.length; i++) {
      final k = cellarLit(i, v);
      hole(wicks[i].translate(h * 0.3, h * 0.5), size.width * (0.05 + 0.13 * k) * _flick(t, i), k);
    }
    final m = _match(size, wicks, v);
    if (m != null) hole(m.$1, size.width * 0.06 * m.$2, m.$2);
    c.restore();
  }

  /// مكان راس عود الكبريت وقدّيش مولع، أو null.
  (Offset, double)? _match(Size size, List<Offset> wicks, double v) {
    if (v < cellarStrike || v > cellarLights.last + 0.07) return null;
    final start = Offset(size.width * 0.3, size.height * 0.62);
    final stops = <(double, Offset)>[
      (cellarStrike + 0.03, start),
      for (var i = 0; i < wicks.length; i++) (cellarLights[i], wicks[i].translate(0, -2)),
    ];
    var at = start;
    var prevT = cellarStrike;
    var prev = start;
    for (final (t, p) in stops) {
      if (v <= t) {
        final k = Curves.easeInOut.transform(((v - prevT) / (t - prevT)).clamp(0.0, 1.0));
        // بيمشي بقوس صغير
        at = Offset.lerp(prev, p, k)!.translate(0, -sin(k * pi) * (p - prev).distance * 0.12);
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

  void _paintMatch(Canvas c, Size size, Offset head, double k, double t, double v) {
    final u = size.width / 13; // قدّ خانة تقريبًا
    final len = u * 1.1;
    const dir = Offset(0.55, 0.83);
    final end = head + dir * len;
    c.drawLine(
        head,
        end,
        Paint()
          ..color = const Color(0xFFB08A5A).withValues(alpha: min(1.0, k * 2))
          ..strokeWidth = u * 0.07
          ..strokeCap = StrokeCap.round);
    c.drawCircle(head, u * 0.06, Paint()..color = const Color(0xFF3A1A10));
    // شرار القدحة
    final s = ((v - cellarStrike) / 0.03).clamp(0.0, 1.0);
    if (s < 1) {
      final rng = Random(11);
      for (var i = 0; i < 14; i++) {
        final ang = rng.nextDouble() * 2 * pi;
        final d = u * (0.3 + rng.nextDouble()) * s;
        c.drawCircle(
            head + Offset(cos(ang), sin(ang)) * d,
            u * 0.02 + 0.5,
            Paint()
              ..blendMode = BlendMode.plus
              ..color = const Color(0xFFFFE0A0).withValues(alpha: 1 - s));
      }
    }
    drawCandleFlame(c, flames, head, u * 0.45, time: t, seed: 5, k: k);
  }

  @override
  bool shouldRepaint(CellarCandlesPainter old) =>
      old.flames != flames || old.tall != tall || old.intro != intro;
}
