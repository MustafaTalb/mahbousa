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

/// الصورة بتعبّي الشاشة (cover): الطاولة عاليسار، واليمين معتم للقائمة؛ لتحت شوي لتبين شموع الأرض.
const Alignment _align = Alignment(-1, 0.25);

class MenuScene extends StatefulWidget {
  const MenuScene({super.key});

  @override
  State<MenuScene> createState() => _MenuSceneState();
}

class _MenuSceneState extends State<MenuScene> with SingleTickerProviderStateMixin {
  /// ثواني متواصلة (مش دورة 0..1): الغبرة كانت تنط لما ترجع الدورة من أولها.
  final ValueNotifier<double> _time = ValueNotifier<double>(0);
  late final Ticker _ticker = createTicker((e) => _time.value = e.inMicroseconds / 1e6)..start();

  @override
  void dispose() {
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
              RepaintBoundary(child: CustomPaint(painter: _ScenePainter(_time.value))),
            ],
          );
        },
        // الصورة بتترسم مرة وحدة وبتنكبّر كطبقة (بدل ما تنعاد كل فريم).
        child: RepaintBoundary(
            child: Image.asset(
          menuRoomAsset,
          fit: BoxFit.cover,
          alignment: _align,
          filterQuality: FilterQuality.medium,
          errorBuilder: (context, error, stack) => const ColoredBox(color: Color(0xFF0A0203)),
        )),
      ),
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.time);

  /// ثواني متواصلة.
  final double time;

  /// ذرات غبرة ثابتة (نفس البذرة بكل مرة).
  static final List<_Ember> _embers = List<_Ember>.unmodifiable(List<_Ember>.generate(22, (i) {
    final r = Random(i * 7919 + 13);
    return _Ember(
        r.nextDouble(), 0.35 + r.nextDouble() * 0.9, r.nextDouble(), 1.0 + r.nextDouble() * 1.6);
  }));

  /// مكان نقطة من المشهد الأصلي على الشاشة (نفس حساب BoxFit.cover).
  Offset _map(Size size, Offset p) {
    final scale = max(size.width / _sceneSize.width, size.height / _sceneSize.height);
    final w = _sceneSize.width * scale;
    final h = _sceneSize.height * scale;
    final dx = (size.width - w) / 2 * (1 + _align.x);
    final dy = (size.height - h) / 2 * (1 + _align.y);
    return Offset(dx + p.dx * scale, dy + p.dy * scale);
  }

  double _scale(Size size) => max(size.width / _sceneSize.width, size.height / _sceneSize.height);

  @override
  void paint(Canvas canvas, Size size) {
    final k = _scale(size);
    final v = time / 6 * 2 * pi;

    // الشموع: رجفة عشوائية الشكل
    for (var i = 0; i < _candles.length; i++) {
      final f = 0.75 + 0.15 * sin(v * 9 + i * 2.1) + 0.1 * sin(v * 23 + i);
      final c = _map(size, _candles[i]);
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
    final rc = _map(size, _redCandle);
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
  bool shouldRepaint(covariant _ScenePainter old) => old.time != time;
}

class _Ember {
  final double x, speed, phase, size;
  const _Ember(this.x, this.speed, this.phase, this.size);
}
