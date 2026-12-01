// مشهد الشيطان بالشاشة الرئيسية: الصورة + تنفّس + عيون بتولّع + شموع بترجف + شرار.

import 'dart:math';

import 'package:flutter/material.dart';

const String menuSceneAsset = 'assets/menu/demon_scene.webp';

/// أبعاد المشهد الأصلي (tool/make_menu_scene.py).
const Size _sceneSize = Size(1000, 760);
const List<Offset> _eyes = <Offset>[Offset(456, 301), Offset(544, 301)];
const List<Offset> _candles = <Offset>[Offset(408, 548), Offset(592, 548)];

/// المشهد بيعبّي المكان (cover) ومحاذاته لفوق شوي لحتى يبين الوجه.
const Alignment _align = Alignment(0, -0.4);

class MenuScene extends StatefulWidget {
  const MenuScene({super.key});

  @override
  State<MenuScene> createState() => _MenuSceneState();
}

class _MenuSceneState extends State<MenuScene> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
      vsync: this, duration: const Duration(seconds: 6))
    ..repeat();

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: AnimatedBuilder(
        animation: _t,
        builder: (context, child) {
          final v = _t.value * 2 * pi;
          final breath = 1.0 + 0.012 * (0.5 + 0.5 * sin(v));
          return Stack(
            fit: StackFit.expand,
            children: [
              Transform.scale(
                scale: breath,
                alignment: Alignment.bottomCenter,
                child: child,
              ),
              CustomPaint(painter: _ScenePainter(_t.value)),
            ],
          );
        },
        child: Image.asset(
          menuSceneAsset,
          fit: BoxFit.cover,
          alignment: _align,
          filterQuality: FilterQuality.medium,
          errorBuilder: (context, error, stack) =>
              const ColoredBox(color: Color(0xFF0A0203)),
        ),
      ),
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.t);

  /// 0..1 على دورة 6 ثواني.
  final double t;

  /// شرارات ثابتة (نفس البذرة بكل مرة).
  static final List<_Ember> _embers = List<_Ember>.unmodifiable(List<_Ember>.generate(22, (i) {
    final r = Random(i * 7919 + 13);
    return _Ember(r.nextDouble(), 0.35 + r.nextDouble() * 0.9, r.nextDouble(),
        1.0 + r.nextDouble() * 1.6);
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

  double _scale(Size size) =>
      max(size.width / _sceneSize.width, size.height / _sceneSize.height);

  @override
  void paint(Canvas canvas, Size size) {
    final k = _scale(size);
    final v = t * 2 * pi;

    // العيون: نبض بطيء
    final eye = 0.55 + 0.45 * (0.5 + 0.5 * sin(v * 2));
    for (final e in _eyes) {
      final c = _map(size, e);
      final r = 26 * k;
      canvas.drawCircle(
          c,
          r,
          Paint()
            ..shader = RadialGradient(colors: [
              const Color(0xFFFF6A00).withValues(alpha: 0.55 * eye),
              const Color(0x00FF2A00),
            ]).createShader(Rect.fromCircle(center: c, radius: r)));
    }

    // الشموع: رجفة عشوائية الشكل
    for (var i = 0; i < _candles.length; i++) {
      final f = 0.75 + 0.15 * sin(v * 9 + i * 2.1) + 0.1 * sin(v * 23 + i);
      final c = _map(size, _candles[i]);
      final r = 120 * k;
      canvas.drawCircle(
          c,
          r,
          Paint()
            ..shader = RadialGradient(colors: [
              const Color(0xFFFFB347).withValues(alpha: 0.22 * f),
              const Color(0x00FF6A1A),
            ]).createShader(Rect.fromCircle(center: c, radius: r)));
    }

    // شرار طالع لفوق
    final paint = Paint();
    for (final e in _embers) {
      final p = (t * e.speed + e.phase) % 1.0;
      final y = size.height * (1.0 - p);
      final x = size.width * e.x + sin((p * 6 + e.phase * 10)) * 14;
      final a = (sin(p * pi) * 0.85).clamp(0.0, 1.0);
      paint.color = const Color(0xFFFF8A3A).withValues(alpha: a);
      canvas.drawCircle(Offset(x, y), e.size, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ScenePainter old) => old.t != t;
}

class _Ember {
  final double x, speed, phase, size;
  const _Ember(this.x, this.speed, this.phase, this.size);
}
