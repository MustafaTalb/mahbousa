// قبو الشموع: الشموع المرسومة بزوايا طاولة شيخ الشموع نفسها (صورة الطاولة) مولعة طول المباراة،
// كل وحدة بلهبتها (صور جيمني، بتتنقّل بين أشكالها) وضو دافي بيرجف حواليها.

import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/ui/features/game/widgets/board/cellar_art.dart';

/// راس فتيلة كل شمعة بصورة الطاولة (نسبة من عرضها وطولها): فوق يسار، فوق يمين، تحت يسار.
const List<Offset> _wicksWide = <Offset>[
  Offset(0.0145, 0.018),
  Offset(0.9792, 0.033),
  Offset(0.0071, 0.923),
];
const List<Offset> _wicksTall = <Offset>[
  Offset(0.0177, 0.018),
  Offset(0.9747, 0.033),
  Offset(0.0086, 0.923),
];

/// فتايل الشموع عطاولة بحجم [size]؛ [tall] إذا الطاولة بصورتها الطويلة (التابلت).
List<Offset> cellarWicks(Size size, {required bool tall}) => <Offset>[
      for (final w in tall ? _wicksTall : _wicksWide) Offset(w.dx * size.width, w.dy * size.height),
    ];

/// لهب شموع الطاولة. ما بياخد لمس، وبيطلع لبرّا حدود الطاولة (اللهب فوق الشمعة).
class CellarCandles extends StatefulWidget {
  final bool tall;

  const CellarCandles({super.key, required this.tall});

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
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: CellarCandlesPainter(
              time: _time, flames: _art.all(cellarFlameAssets), tall: widget.tall),
        ),
      ),
    );
  }
}

class CellarCandlesPainter extends CustomPainter {
  final ValueListenable<double> time;
  final List<ui.Image?> flames;
  final bool tall;

  CellarCandlesPainter({required this.time, required this.flames, required this.tall})
      : super(repaint: time);

  @override
  void paint(Canvas c, Size size) {
    final t = time.value;
    final wicks = cellarWicks(size, tall: tall);
    final h = size.width * 0.036;
    for (var i = 0; i < wicks.length; i++) {
      final wick = wicks[i];
      final s = i * 1.37;
      final flick =
          0.9 + 0.05 * sin(t * 7.1 + s) + 0.04 * sin(t * 13.7 + s * 2) + 0.02 * sin(t * 29 + s * 3);
      // ضو دافي عالطاولة حوالين الشمعة
      final r = size.width * 0.14 * (0.97 + 0.03 * flick);
      final pool = Rect.fromCircle(center: wick.translate(0, h * 0.2), radius: r);
      c.drawCircle(
          pool.center,
          r,
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = RadialGradient(colors: [
              const Color(0xFFFF9A40).withValues(alpha: 0.16 * flick),
              const Color(0xFFFF7A20).withValues(alpha: 0.05 * flick),
              const Color(0x00000000),
            ], stops: const [
              0,
              0.35,
              1
            ]).createShader(pool));
      drawCandleFlame(c, flames, wick, h, time: t, seed: s);
    }
  }

  @override
  bool shouldRepaint(CellarCandlesPainter old) => old.flames != flames || old.tall != tall;
}
