// رسم البلاطة الثابت (الإطار، الأرضية، المثلثات، الصندوق) حسب الشكل.

import 'dart:math';

import 'package:flutter/material.dart';

import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_colors.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_geometry.dart';

// ======================================================================
// الخلفية: الإطار، الأرضية، المثلثات، الصندوق. ما بتتغير إلا مع الشكل.
// ======================================================================

class BoardBackgroundPainter extends CustomPainter {
  final BoardTheme theme;

  BoardBackgroundPainter(this.theme);

  @override
  void paint(Canvas canvas, Size size) {
    final g = BoardGeometry(size);
    final t = theme;
    final full = Offset.zero & size;
    final outer =
        RRect.fromRectAndRadius(full, Radius.circular(size.height * 0.04));

    canvas.save();
    canvas.clipRRect(outer);

    // الإطار
    canvas.drawRect(
        full,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: t.frame,
          ).createShader(full));
    switch (t.frameStyle) {
      case FrameStyle.marble:
        _marble(canvas, full, t.frameAccent, 42);
        break;
      case FrameStyle.leather:
        _grain(canvas, full, 7, const Color(0x14000000));
        break;
      case FrameStyle.lacquer:
        _gloss(canvas, full);
        break;
      case FrameStyle.mosaic:
        break;
      case FrameStyle.infernal:
        _cracks(canvas, full, t.frameAccent, 9, 14, 3.0);
        _scratches(canvas, full, 31, full.height * 0.06);
        break;
    }

    // البار
    final bar = g.barRect;
    canvas.drawRect(
        bar,
        Paint()
          ..shader = LinearGradient(
            colors: [shadeColor(t.bar, -0.15), t.bar, shadeColor(t.bar, -0.15)],
          ).createShader(bar));

    // الأرضية
    for (final r in <Rect>[g.leftField, g.rightField]) {
      _field(canvas, r);
    }

    // المثلثات
    for (var p = 0; p < 24; p++) {
      final path = g.triangle(p);
      canvas.drawPath(
          path.shift(const Offset(1.4, 2.0)),
          Paint()
            ..color = const Color(0x45000000)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6));
      final colors = p.isEven ? t.pointA : t.pointB;
      final top = g.isTop(p);
      canvas.drawPath(
          path,
          Paint()
            ..shader = LinearGradient(
              begin: top ? Alignment.topCenter : Alignment.bottomCenter,
              end: top ? Alignment.bottomCenter : Alignment.topCenter,
              colors: colors,
            ).createShader(g.triangleBounds(p)));
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..color = t.pointEdge);
    }

    // الأرضية غاطسة: ظل من فوق ومن اليسار، ولمعة تحت ويمين
    for (final r in <Rect>[g.leftField, g.rightField]) {
      _recess(canvas, r, g.margin * 0.7);
    }
    // البار مرفوع
    _raised(canvas, bar);

    // زخرفة الإطار
    switch (t.frameStyle) {
      case FrameStyle.mosaic:
        _mosaic(canvas, g);
        break;
      case FrameStyle.leather:
        _stitch(
            canvas,
            Path()
              ..addRRect(RRect.fromRectAndRadius(full.deflate(g.margin * 0.45),
                  Radius.circular(size.height * 0.03))),
            t.frameAccent);
        _stitch(canvas, Path()..addRect(bar.deflate(g.barW * 0.25)),
            t.frameAccent);
        break;
      case FrameStyle.lacquer:
        _goldTrim(canvas, g, full);
        break;
      case FrameStyle.infernal:
        _runes(canvas, g);
        _bloodDrips(canvas, g);
        _skull(canvas, Offset(g.barRect.center.dx, g.margin + g.barW * 0.75), g.barW * 0.82);
        _skull(canvas, Offset(g.barRect.center.dx, g.size.height - g.margin - g.barW * 0.75), g.barW * 0.82);
        for (final r in <Rect>[g.leftField, g.rightField]) {
          canvas.drawRect(
              r.inflate(2),
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 3
                ..color = t.frameAccent.withAlpha(110)
                ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
        }
        break;
      case FrameStyle.marble:
        for (final r in <Rect>[g.leftField, g.rightField]) {
          canvas.drawRect(
              r.inflate(1.5),
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.2
                ..color = t.frameAccent.withAlpha(160));
        }
        break;
    }

    // صندوق الشيل
    final tray = RRect.fromRectAndRadius(g.trayRect, const Radius.circular(6));
    canvas.drawRRect(tray, Paint()..color = t.tray);
    canvas.drawRRect(
        tray,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = const Color(0x66000000));
    canvas.drawLine(
        Offset(g.trayRect.left + 4, g.trayRect.center.dy),
        Offset(g.trayRect.right - 4, g.trayRect.center.dy),
        Paint()
          ..color = t.frameAccent.withAlpha(120)
          ..strokeWidth = 1.5);

    _recess(canvas, g.trayRect, g.margin * 0.5);
    if (t.frameStyle == FrameStyle.infernal) {
      _skull(canvas, g.trayRect.center, g.trayRect.width * 0.62);
    }

    // إضاءة من فوق اليسار
    canvas.drawRect(
        full,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.6, -0.8),
            radius: 1.4,
            colors: [Color(0x22FFFFFF), Color(0x00FFFFFF), Color(0x55000000)],
            stops: [0, 0.55, 1],
          ).createShader(full));

    // حافة الإطار مشطوفة
    canvas.drawRRect(
        outer.deflate(g.margin * 0.12),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = g.margin * 0.24
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0x55FFFFFF), Color(0x00FFFFFF), Color(0x66000000)],
          ).createShader(full));

    canvas.restore();

    // حافة خارجية
    canvas.drawRRect(
        outer.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0x88000000));
  }

  void _recess(Canvas c, Rect r, double w) {
    final top = Rect.fromLTWH(r.left, r.top, r.width, w);
    c.drawRect(
        top,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x77000000), Color(0x00000000)],
          ).createShader(top));
    final left = Rect.fromLTWH(r.left, r.top, w * 0.8, r.height);
    c.drawRect(
        left,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0x55000000), Color(0x00000000)],
          ).createShader(left));
    final light = Paint()
      ..color = const Color(0x40FFFFFF)
      ..strokeWidth = 1.2;
    c.drawLine(Offset(r.left, r.bottom - 0.6), Offset(r.right, r.bottom - 0.6), light);
    c.drawLine(Offset(r.right - 0.6, r.top), Offset(r.right - 0.6, r.bottom), light);
  }

  void _raised(Canvas c, Rect r) {
    c.drawRect(
        r,
        Paint()
          ..shader = const LinearGradient(
            colors: [
              Color(0x66000000),
              Color(0x00000000),
              Color(0x22FFFFFF),
              Color(0x00000000),
              Color(0x66000000),
            ],
            stops: [0, 0.2, 0.5, 0.8, 1],
          ).createShader(r));
  }

  void _field(Canvas c, Rect r) {
    final t = theme;
    c.drawRect(
        r,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: t.field,
          ).createShader(r));
    switch (t.fieldStyle) {
      case FieldStyle.wood:
        final rnd = Random(r.left.round());
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..color = t.fieldAccent;
        const lines = 46;
        for (var i = 0; i < lines; i++) {
          final y0 = r.top + (i + rnd.nextDouble()) * r.height / lines;
          final amp = 0.8 + rnd.nextDouble() * 2.2;
          final freq = 0.015 + rnd.nextDouble() * 0.02;
          final ph = rnd.nextDouble() * 6.28;
          final path = Path()..moveTo(r.left, y0);
          for (var x = r.left; x <= r.right; x += 6) {
            path.lineTo(x, y0 + sin(x * freq + ph) * amp);
          }
          paint.strokeWidth = 0.5 + rnd.nextDouble() * 0.9;
          c.drawPath(path, paint);
        }
        break;
      case FieldStyle.leather:
        _grain(c, r, r.left.round(), const Color(0x10000000));
        _stitch(c, Path()..addRect(r.deflate(4)), t.fieldAccent.withAlpha(170));
        break;
      case FieldStyle.obsidian:
        _grain(c, r, r.left.round() + 3, const Color(0x0CFFFFFF));
        _cracks(c, r, t.fieldAccent, r.left.round() + 11, 6, 1.6);
        _stains(c, r, r.left.round() + 5);
        _scratches(c, r, r.left.round() + 17, r.height * 0.18);
        c.drawRect(
            r,
            Paint()
              ..shader = RadialGradient(
                colors: [t.fieldAccent.withAlpha(30), const Color(0x00000000)],
                radius: 0.8,
              ).createShader(r));
        break;
      case FieldStyle.velvet:
        c.drawRect(
            r,
            Paint()
              ..shader = RadialGradient(
                colors: const [Color(0x2EFFFFFF), Color(0x00FFFFFF)],
                radius: 0.75,
              ).createShader(r));
        c.drawRect(
            r.deflate(3),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1
              ..color = t.fieldAccent.withAlpha(150));
        break;
    }
  }

  /// جمجمة محفورة (طاولات الشيطان).
  void _skull(Canvas c, Offset o, double s) {
    final bone = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFBFB08E), Color(0xFF5E513E)],
      ).createShader(Rect.fromCenter(center: o, width: s, height: s));
    final black = Paint()..color = const Color(0xFF050202);
    c.drawOval(Rect.fromCenter(center: o.translate(0, s * 0.08), width: s * 1.05, height: s * 1.05),
        Paint()
          ..color = const Color(0x99000000)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.12));
    // الجمجمة والفك
    c.drawOval(Rect.fromCenter(center: o.translate(0, -s * 0.08), width: s * 0.9, height: s * 0.8), bone);
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: o.translate(0, s * 0.3), width: s * 0.52, height: s * 0.3),
            Radius.circular(s * 0.08)),
        bone);
    // العيون، مع ضو أحمر خافت جواتها
    for (final dx in <double>[-0.2, 0.2]) {
      final e = o.translate(s * dx, -s * 0.04);
      c.drawOval(Rect.fromCenter(center: e, width: s * 0.26, height: s * 0.3), black);
      c.drawCircle(
          e,
          s * 0.06,
          Paint()
            ..color = theme.frameAccent.withAlpha(170)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.04));
    }
    // الأنف والأسنان
    c.drawPath(
        Path()
          ..moveTo(o.dx, o.dy + s * 0.08)
          ..lineTo(o.dx - s * 0.06, o.dy + s * 0.19)
          ..lineTo(o.dx + s * 0.06, o.dy + s * 0.19)
          ..close(),
        black);
    final tooth = Paint()
      ..color = const Color(0xCC050202)
      ..strokeWidth = max(1.0, s * 0.03);
    for (var i = -2; i <= 2; i++) {
      final x = o.dx + i * s * 0.09;
      c.drawLine(Offset(x, o.dy + s * 0.2), Offset(x, o.dy + s * 0.42), tooth);
    }
    // شقّ بالجمجمة
    c.drawPath(
        Path()
          ..moveTo(o.dx + s * 0.05, o.dy - s * 0.47)
          ..lineTo(o.dx - s * 0.02, o.dy - s * 0.32)
          ..lineTo(o.dx + s * 0.06, o.dy - s * 0.24),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.0, s * 0.025)
          ..color = const Color(0xCC1A0E08));
  }

  /// دم نازل من حافة الإطار الفوقانية.
  void _bloodDrips(Canvas c, BoardGeometry g) {
    final rnd = Random(404);
    final m = g.margin;
    final paint = Paint()..color = const Color(0xE04A0505);
    final shine = Paint()..color = const Color(0x40FF6A50);
    for (final r in <Rect>[g.leftField, g.rightField]) {
      for (var i = 0; i < 4; i++) {
        final x = r.left + r.width * (0.1 + 0.8 * rnd.nextDouble());
        final len = m * (0.6 + rnd.nextDouble() * 2.2);
        final w = m * (0.14 + rnd.nextDouble() * 0.1);
        final top = m * 0.55;
        final path = Path()
          ..moveTo(x - w * 1.6, top)
          ..quadraticBezierTo(x - w * 0.6, top + len * 0.3, x - w * 0.5, top + len)
          ..arcToPoint(Offset(x + w * 0.5, top + len), radius: Radius.circular(w * 0.8))
          ..quadraticBezierTo(x + w * 0.6, top + len * 0.3, x + w * 1.6, top)
          ..close();
        c.drawPath(path, paint);
        c.drawCircle(Offset(x - w * 0.2, top + len - w * 0.2), w * 0.25, shine);
      }
    }
  }

  /// بقع دم ناشفة على الأرضية.
  void _stains(Canvas c, Rect r, int seed) {
    final rnd = Random(seed);
    for (var i = 0; i < 4; i++) {
      final o = Offset(r.left + r.width * rnd.nextDouble(), r.top + r.height * (0.25 + 0.5 * rnd.nextDouble()));
      final base = r.height * (0.05 + rnd.nextDouble() * 0.07);
      final p = Paint()
        ..color = const Color(0x553A0404)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, base * 0.35);
      for (var k = 0; k < 5; k++) {
        c.drawCircle(
            o.translate((rnd.nextDouble() - 0.5) * base * 1.6, (rnd.nextDouble() - 0.5) * base),
            base * (0.4 + rnd.nextDouble() * 0.6),
            p);
      }
    }
  }

  /// خرمشة مخالب (تلات خطوط متوازية).
  void _scratches(Canvas c, Rect r, int seed, double len) {
    final rnd = Random(seed);
    final dark = Paint()
      ..color = const Color(0x99000000)
      ..strokeWidth = max(1.0, len * 0.05)
      ..strokeCap = StrokeCap.round;
    final lite = Paint()
      ..color = const Color(0x22FFE0C0)
      ..strokeWidth = max(0.6, len * 0.02)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final o = Offset(r.left + r.width * (0.15 + 0.7 * rnd.nextDouble()),
          r.top + r.height * (0.2 + 0.6 * rnd.nextDouble()));
      final ang = -0.9 + rnd.nextDouble() * 0.5;
      final d = Offset(cos(ang), sin(ang)) * len;
      final n = Offset(-d.dy, d.dx) / d.distance * len * 0.16;
      for (var k = -1; k <= 1; k++) {
        final a = o + n * k.toDouble();
        c.drawLine(a, a + d, dark);
        c.drawLine(a + n * 0.15, a + d + n * 0.15, lite);
      }
    }
  }

  /// شقوق حمم مولّعة.
  void _cracks(Canvas c, Rect r, Color accent, int seed, int count, double width) {
    final rnd = Random(seed);
    for (var i = 0; i < count; i++) {
      final path = Path();
      var x = r.left + rnd.nextDouble() * r.width;
      var y = r.top + rnd.nextDouble() * r.height;
      path.moveTo(x, y);
      final steps = 4 + rnd.nextInt(6);
      var ang = rnd.nextDouble() * pi * 2;
      for (var k = 0; k < steps; k++) {
        ang += (rnd.nextDouble() - 0.5) * 1.4;
        final len = r.shortestSide * (0.04 + rnd.nextDouble() * 0.09);
        x += cos(ang) * len;
        y += sin(ang) * len;
        path.lineTo(x, y);
        if (rnd.nextDouble() < 0.3) {
          final bx = x + cos(ang + 1.2) * len * 0.6;
          final by = y + sin(ang + 1.2) * len * 0.6;
          path.moveTo(bx, by);
          path.lineTo(x, y);
        }
      }
      c.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width * 3
            ..color = accent.withAlpha(90)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * 2));
      c.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..strokeJoin = StrokeJoin.round
            ..color = Color.lerp(accent, const Color(0xFFFFF59D), 0.45)!);
    }
  }

  /// رموز بتلمع عالإطار.
  void _runes(Canvas c, BoardGeometry g) {
    final accent = theme.frameAccent;
    final rnd = Random(66);
    final m = g.margin;
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..color = accent.withAlpha(120)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
    final core = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..color = Color.lerp(accent, const Color(0xFFFFF59D), 0.4)!;
    for (final y in <double>[m / 2, g.size.height - m / 2]) {
      final n = (g.size.width / (m * 1.6)).floor();
      for (var i = 0; i < n; i++) {
        final cx = (i + 0.5) * g.size.width / n;
        final h = m * 0.32;
        final path = Path();
        final kind = rnd.nextInt(4);
        path.moveTo(cx, y - h);
        path.lineTo(cx, y + h);
        if (kind == 0) {
          path.moveTo(cx - h * 0.7, y - h * 0.3);
          path.lineTo(cx + h * 0.7, y + h * 0.3);
        } else if (kind == 1) {
          path.moveTo(cx, y - h * 0.2);
          path.lineTo(cx + h * 0.7, y - h * 0.8);
        } else if (kind == 2) {
          path.moveTo(cx - h * 0.7, y + h * 0.6);
          path.lineTo(cx, y);
          path.lineTo(cx + h * 0.7, y + h * 0.6);
        } else {
          path.addOval(Rect.fromCircle(center: Offset(cx, y), radius: h * 0.45));
        }
        c.drawPath(path, glow);
        c.drawPath(path, core);
      }
    }
  }

  void _marble(Canvas c, Rect r, Color accent, int seed) {
    final rnd = Random(seed);
    for (var i = 0; i < 7; i++) {
      final center = Offset(r.left + rnd.nextDouble() * r.width,
          r.top + rnd.nextDouble() * r.height);
      final rad = r.height * (0.2 + rnd.nextDouble() * 0.4);
      c.drawCircle(
          center,
          rad,
          Paint()
            ..shader = RadialGradient(colors: [
              accent.withAlpha(28),
              accent.withAlpha(0),
            ]).createShader(Rect.fromCircle(center: center, radius: rad)));
    }
    for (var i = 0; i < 20; i++) {
      final path = Path();
      var x = r.left - 20.0;
      var y = r.top + rnd.nextDouble() * r.height;
      path.moveTo(x, y);
      while (x < r.right + 20) {
        final nx = x + 30 + rnd.nextDouble() * 80;
        final ny = y + (rnd.nextDouble() - 0.5) * 70;
        path.quadraticBezierTo(
            (x + nx) / 2 + (rnd.nextDouble() - 0.5) * 30,
            (y + ny) / 2 + (rnd.nextDouble() - 0.5) * 30,
            nx,
            ny);
        x = nx;
        y = ny;
      }
      c.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.4 + rnd.nextDouble() * (i < 5 ? 2.4 : 1.0)
            ..color = accent.withAlpha(50 + rnd.nextInt(130)));
    }
  }

  void _grain(Canvas c, Rect r, int seed, Color color) {
    final rnd = Random(seed);
    final paint = Paint()..color = color;
    final n = min(1500, max(50, (r.width * r.height / 180).round()));
    for (var i = 0; i < n; i++) {
      c.drawCircle(
          Offset(r.left + rnd.nextDouble() * r.width,
              r.top + rnd.nextDouble() * r.height),
          0.5 + rnd.nextDouble() * 1.2,
          paint);
    }
  }

  void _gloss(Canvas c, Rect r) {
    c.drawRect(
        Rect.fromLTWH(r.left, r.top, r.width, r.height * 0.5),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x38FFFFFF), Color(0x00FFFFFF)],
          ).createShader(r));
  }

  void _stitch(Canvas c, Path path, Color color) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round
      ..color = color;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        c.drawPath(metric.extractPath(d, min(d + 4.5, metric.length)), paint);
        d += 8;
      }
    }
  }

  void _goldTrim(Canvas c, BoardGeometry g, Rect full) {
    final gold = theme.frameAccent;
    final p1 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = gold;
    final p2 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = gold.withAlpha(170);
    final rad = Radius.circular(full.height * 0.035);
    c.drawRRect(RRect.fromRectAndRadius(full.deflate(g.margin * 0.22), rad), p1);
    c.drawRRect(RRect.fromRectAndRadius(full.deflate(g.margin * 0.42), rad), p2);
    for (final r in <Rect>[g.leftField, g.rightField]) {
      c.drawRect(r.inflate(2), p1);
    }
    final bar = g.barRect;
    final cx = bar.center.dx;
    c.drawLine(Offset(cx, bar.top + 6), Offset(cx, bar.bottom - 6), p2);
    _star(c, bar.center, g.barW * 0.32, gold);
  }

  void _mosaic(Canvas c, BoardGeometry g) {
    final size = g.size;
    final m = g.margin;
    final pearl = theme.frameAccent;
    _inlayStrip(c, Rect.fromLTWH(0, 0, size.width, m), true, pearl);
    _inlayStrip(c, Rect.fromLTWH(0, size.height - m, size.width, m), true, pearl);
    _inlayStrip(c, Rect.fromLTWH(0, m, m, size.height - 2 * m), false, pearl);
    final gapLeft = g.margin + 12 * g.colW + g.barW;
    _inlayStrip(c, Rect.fromLTWH(gapLeft, m, m, size.height - 2 * m), false,
        pearl);
    _inlayStrip(c, g.barRect, false, pearl);
    _star(c, g.barRect.center, g.barW * 0.42, pearl);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = pearl.withAlpha(220);
    for (final r in <Rect>[g.leftField, g.rightField, g.trayRect]) {
      c.drawRect(r.inflate(2), line);
    }
  }

  void _inlayStrip(Canvas c, Rect strip, bool horizontal, Color pearl) {
    final short = horizontal ? strip.height : strip.width;
    final long = horizontal ? strip.width : strip.height;
    final unit = short * 0.95;
    final n = (long / unit).floor();
    if (n <= 0) return;
    final offset = (long - n * unit) / 2;
    final fill = Paint()
      ..shader = LinearGradient(colors: [
        pearl,
        Color.lerp(pearl, const Color(0xFFBFE3E8), 0.5)!,
        Color.lerp(pearl, const Color(0xFFF2C9DD), 0.4)!,
      ]).createShader(strip);
    for (var i = 0; i < n; i++) {
      final along = offset + (i + 0.5) * unit;
      final center = horizontal
          ? Offset(strip.left + along, strip.center.dy)
          : Offset(strip.center.dx, strip.top + along);
      if (i.isEven) {
        final a = unit * 0.36;
        final b = short * 0.3;
        final path = Path();
        if (horizontal) {
          path
            ..moveTo(center.dx - a, center.dy)
            ..lineTo(center.dx, center.dy - b)
            ..lineTo(center.dx + a, center.dy)
            ..lineTo(center.dx, center.dy + b)
            ..close();
        } else {
          path
            ..moveTo(center.dx, center.dy - a)
            ..lineTo(center.dx + b, center.dy)
            ..lineTo(center.dx, center.dy + a)
            ..lineTo(center.dx - b, center.dy)
            ..close();
        }
        c.drawPath(path, fill);
      } else {
        c.drawCircle(center, short * 0.12, fill);
      }
    }
  }

  void _star(Canvas c, Offset center, double r, Color color) {
    final paint = Paint()..color = color;
    for (final rot in <double>[0, pi / 4]) {
      final path = Path();
      for (var k = 0; k < 4; k++) {
        final ang = rot + k * pi / 2;
        final pt = center + Offset(cos(ang), sin(ang)) * r;
        if (k == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      c.drawPath(path, paint);
    }
    c.drawCircle(center, r * 0.35, Paint()..color = shadeColor(theme.bar, -0.2));
  }

  @override
  bool shouldRepaint(covariant BoardBackgroundPainter oldDelegate) =>
      oldDelegate.theme != theme;
}
