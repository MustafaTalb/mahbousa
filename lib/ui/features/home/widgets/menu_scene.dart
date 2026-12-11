// مشهد الشاشة الرئيسية: غرفة مهجورة فيها طاولة وكرسيين وشموع، بلا شخصيات
// (صورة الأونر، tool/menu/room_src.png) + تنفّس بطيء + شموع بترجف + غبرة بضو القمر.

import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// خلفية الشاشة الرئيسية.
const String menuRoomAsset = 'assets/menu/room_scene.webp';

/// أبعاد صورة الغرفة (صورة الأونر، tool/menu/room_src.png)، ومراكز لهب الشموع: 7 بيضا على عدد
/// سكان البيت، والحمرا لحالها (تلميح للبوس السري).
const Size _sceneSize = Size(1672, 941);
const List<Offset> _candles = <Offset>[
  Offset(750, 352),
  Offset(501, 420),
  Offset(829, 500),
  Offset(447, 504),
  Offset(223, 705),
  Offset(338, 772),
  Offset(795, 801),
];
const Offset _redCandle = Offset(1194, 654);

/// صورة كل شمعة وهي مطفية (tool/menu/make_candles_out.py): بتنحط فوق الغرفة بنفس المكان، 96x152
/// من (المركز - 48، المركز - 48) بإحداثيات المشهد.
String candleOutAsset(int i) => 'assets/menu/candle_out_$i.webp';
const Size _patchSize = Size(96, 152);
const Offset _patchOffset = Offset(-48, -48);

/// الصورة بتعبّي الشاشة (cover): الطاولة عاليسار، واليمين معتم للقائمة؛ لتحت شوي لتبين شموع الأرض.
const Alignment _align = Alignment(-1, 0.25);

class MenuScene extends StatefulWidget {
  const MenuScene({super.key, this.candlesOut = 0, this.candlesSeen = 0, this.onCandlesShown});

  /// كم شمعة بيضا مطفية (ساكن مغلوب = شمعة).
  final int candlesOut;

  /// منهن كم كانوا مطفيين من قبل؛ الباقي بينطفى قدام اللاعب (واحدة ورا التانية).
  final int candlesSeen;

  /// بيننادى لما يخلص الانطفاء.
  final VoidCallback? onCandlesShown;

  @override
  State<MenuScene> createState() => _MenuSceneState();
}

class _MenuSceneState extends State<MenuScene> with TickerProviderStateMixin {
  /// انطفاء الشموع الجديدة: ثانية انتظار، وبعدين كل شمعة 1.4 ثانية.
  late final AnimationController _out = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 1000 + 1400 * _newOut),
  );

  int get _newOut => max(0, widget.candlesOut - widget.candlesSeen);

  @override
  void initState() {
    super.initState();
    if (_newOut > 0) {
      _out.forward().whenComplete(() => widget.onCandlesShown?.call());
    } else {
      _out.value = 1;
      if (widget.candlesOut != widget.candlesSeen) widget.onCandlesShown?.call();
    }
  }

  /// أديش الشمعة [i] مطفية (0 والعة، 1 مطفية).
  double _outness(int i) {
    if (i < widget.candlesSeen) return 1;
    if (i >= widget.candlesOut) return 0;
    final ms = _out.value * _out.duration!.inMilliseconds;
    final start = 1000 + 1400 * (i - widget.candlesSeen);
    return ((ms - start) / 900).clamp(0.0, 1.0);
  }

  /// ثواني متواصلة (مش دورة 0..1): الغبرة كانت تنط لما ترجع الدورة من أولها.
  final ValueNotifier<double> _time = ValueNotifier<double>(0);
  late final Ticker _ticker = createTicker((e) => _time.value = e.inMicroseconds / 1e6)..start();

  @override
  void dispose() {
    _out.dispose();
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: AnimatedBuilder(
        animation: _time,
        builder: (context, child) {
          final v = _time.value / 6 * 2 * pi;
          final breath = 1.0 + 0.008 * (0.5 + 0.5 * sin(v));
          return Stack(
            fit: StackFit.expand,
            children: [
              Transform.scale(
                scale: breath,
                alignment: Alignment.centerLeft,
                filterQuality: FilterQuality.low,
                child: child,
              ),
              RepaintBoundary(
                  child: CustomPaint(
                      painter: _ScenePainter(_time.value,
                          <double>[for (var i = 0; i < _candles.length; i++) _outness(i)]))),
            ],
          );
        },
        // الصورة بتترسم مرة وحدة وبتنكبّر كطبقة (بدل ما تنعاد كل فريم)، والشموع المطفية فوقها.
        child: RepaintBoundary(
          child: LayoutBuilder(builder: (context, box) {
            final size = box.biggest;
            final k = _coverScale(size);
            return Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  menuRoomAsset,
                  fit: BoxFit.cover,
                  alignment: _align,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (context, error, stack) =>
                      const ColoredBox(color: Color(0xFF0A0203)),
                ),
                for (var i = 0; i < min(widget.candlesOut, _candles.length); i++)
                  Positioned(
                    left: _mapScene(size, _candles[i] + _patchOffset).dx,
                    top: _mapScene(size, _candles[i] + _patchOffset).dy,
                    width: _patchSize.width * k,
                    height: _patchSize.height * k,
                    child: AnimatedBuilder(
                      animation: _out,
                      builder: (context, child) => Opacity(opacity: _outness(i), child: child),
                      child: Image.asset(candleOutAsset(i),
                          fit: BoxFit.fill,
                          filterQuality: FilterQuality.medium,
                          errorBuilder: (context, e, s) => const SizedBox.shrink()),
                    ),
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

/// مقياس صورة المشهد على الشاشة (BoxFit.cover).
double _coverScale(Size size) =>
    max(size.width / _sceneSize.width, size.height / _sceneSize.height);

/// مكان نقطة من المشهد الأصلي على الشاشة (نفس حساب BoxFit.cover مع _align).
Offset _mapScene(Size size, Offset p) {
  final scale = _coverScale(size);
  final w = _sceneSize.width * scale;
  final h = _sceneSize.height * scale;
  final dx = (size.width - w) / 2 * (1 + _align.x);
  final dy = (size.height - h) / 2 * (1 + _align.y);
  return Offset(dx + p.dx * scale, dy + p.dy * scale);
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.time, this.outness);

  /// ثواني متواصلة.
  final double time;

  /// لكل شمعة بيضا: 0 والعة، 1 مطفية.
  final List<double> outness;

  /// ذرات غبرة ثابتة (نفس البذرة بكل مرة).
  static final List<_Ember> _embers = List<_Ember>.unmodifiable(List<_Ember>.generate(22, (i) {
    final r = Random(i * 7919 + 13);
    return _Ember(
        r.nextDouble(), 0.35 + r.nextDouble() * 0.9, r.nextDouble(), 1.0 + r.nextDouble() * 1.6);
  }));

  @override
  void paint(Canvas canvas, Size size) {
    final k = _coverScale(size);
    final v = time / 6 * 2 * pi;

    // الشموع: رجفة عشوائية الشكل
    for (var i = 0; i < _candles.length; i++) {
      final o = outness[i];
      if (o >= 1) continue;
      // وهي عم تنطفى: بترجف أقوى وبتخفت
      final f = (0.75 + 0.15 * sin(v * 9 + i * 2.1) + (0.1 + 0.4 * o) * sin(v * 23 + i)) * (1 - o);
      final c = _mapScene(size, _candles[i]);
      final r = 70 * k;
      canvas.drawCircle(
          c,
          r,
          Paint()
            ..shader = RadialGradient(colors: [
              const Color(0xFFFFB347).withValues(alpha: 0.26 * f),
              const Color(0x00FF6A1A),
            ]).createShader(Rect.fromCircle(center: c, radius: r)));
    }

    // الشمعة الحمرا: ضو أحمر بيرجف أبطأ وأتقل
    final fr = 0.7 + 0.2 * sin(v * 5) + 0.1 * sin(v * 13 + 1.3);
    final rc = _mapScene(size, _redCandle);
    final rr = 85 * k;
    canvas.drawCircle(
        rc,
        rr,
        Paint()
          ..shader = RadialGradient(colors: [
            const Color(0xFFFF1A1A).withValues(alpha: 0.32 * fr),
            const Color(0x00800000),
          ]).createShader(Rect.fromCircle(center: rc, radius: rr)));

    // غبرة بطيئة بضو القمر: بتنزل وبتطوف
    final paint = Paint();
    for (final e in _embers) {
      final p = (time / 6 * e.speed * 0.35 + e.phase) % 1.0;
      final y = size.height * p;
      final x = size.width * 0.75 * e.x + sin((p * 4 + e.phase * 10)) * 22;
      final a = (sin(p * pi) * 0.35).clamp(0.0, 1.0);
      paint.color = const Color(0xFFCFE0FF).withValues(alpha: a);
      canvas.drawCircle(Offset(x, y), e.size * 0.7, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ScenePainter old) => true;
}

class _Ember {
  final double x, speed, phase, size;
  const _Ember(this.x, this.speed, this.phase, this.size);
}
