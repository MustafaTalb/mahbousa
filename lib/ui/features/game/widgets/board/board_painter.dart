// رسم البلاطة (الخلفية الثابتة) والحجار (الطبقة المتحركة)، وتحديد وين انضغط.

import 'dart:math';

import 'package:flutter/material.dart';

import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';

class BoardGeometry {
  static const int trayHit = 100;

  final Size size;
  final double margin;
  final double trayW;
  final double barW;
  final double colW;
  final double triH;
  final double radius;

  BoardGeometry._(this.size, this.margin, this.trayW, this.barW, this.colW,
      this.triH, this.radius);

  factory BoardGeometry(Size size) {
    final margin = size.height * 0.045;
    final trayW = size.width * 0.085;
    final barW = size.width * 0.045;
    final colW = (size.width - margin * 3 - barW - trayW) / 12;
    final triH = size.height * 0.40;
    final radius = min(colW * 0.46, triH / 10.2);
    return BoardGeometry._(size, margin, trayW, barW, colW, triH, radius);
  }

  double get halfH => (size.height - 2 * margin) / 2;

  double get fieldH => size.height - 2 * margin;

  Rect get trayRect => Rect.fromLTWH(
      size.width - margin - trayW, margin, trayW, size.height - 2 * margin);

  Rect get barRect => Rect.fromLTWH(margin + 6 * colW, margin, barW, fieldH);

  Rect get leftField => Rect.fromLTWH(colX(0), margin, colW * 6, fieldH);

  Rect get rightField => Rect.fromLTWH(colX(6), margin, colW * 6, fieldH);

  /// صندوق الشيل: الأسود فوق، الأبيض تحت.
  Rect trayHalf(int p) {
    final t = trayRect;
    return p == black
        ? Rect.fromLTWH(t.left, t.top, t.width, t.height / 2)
        : Rect.fromLTWH(t.left, t.top + t.height / 2, t.width, t.height / 2);
  }

  /// مكان الحجر المشال رقم [i] للاعب [p].
  Rect slab(int p, int i) {
    final half = trayHalf(p);
    final slabH = min((half.height - 8) / 15, radius * 0.55);
    final y = p == white
        ? half.bottom - 4 - (i + 1) * slabH
        : half.top + 4 + i * slabH;
    return Rect.fromLTWH(
        half.left + half.width * 0.12, y, half.width * 0.76, slabH * 0.85);
  }

  double colX(int c) =>
      c < 6 ? margin + c * colW : margin + 6 * colW + barW + (c - 6) * colW;

  /// الصف التحتاني: 0..11 من اليمين لليسار. الفوقاني: 12..23 من اليسار لليمين.
  int colOf(int point) => point < 12 ? 11 - point : point - 12;

  bool isTop(int point) => point >= 12;

  Path triangle(int p) {
    final x = colX(colOf(p));
    final path = Path();
    if (isTop(p)) {
      path
        ..moveTo(x, margin)
        ..lineTo(x + colW, margin)
        ..lineTo(x + colW / 2, margin + triH)
        ..close();
    } else {
      final b = size.height - margin;
      path
        ..moveTo(x, b)
        ..lineTo(x + colW, b)
        ..lineTo(x + colW / 2, b - triH)
        ..close();
    }
    return path;
  }

  Rect triangleBounds(int p) {
    final x = colX(colOf(p));
    return isTop(p)
        ? Rect.fromLTWH(x, margin, colW, triH)
        : Rect.fromLTWH(x, size.height - margin - triH, colW, triH);
  }

  /// مكان كل حجر بالخانة. إذا في حجر محبوس، هو الأول (عند الطرف).
  List<Offset> stackPositions(int point, int count, bool hasPinned) {
    final slots = <double>[];
    if (hasPinned) slots.add(0);
    for (var i = 0; i < count; i++) {
      slots.add(hasPinned ? 0.65 + i : i.toDouble());
    }
    if (slots.isEmpty) return <Offset>[];
    final maxSlot = slots.last;
    final avail = halfH - 2 * radius - radius * 0.3;
    var spacing = 2 * radius;
    if (maxSlot > 0 && maxSlot * spacing > avail) spacing = avail / maxSlot;
    final cx = colX(colOf(point)) + colW / 2;
    return slots.map((k) {
      final y = isTop(point)
          ? margin + radius + k * spacing
          : size.height - margin - radius - k * spacing;
      return Offset(cx, y);
    }).toList();
  }

  /// نقطة لرسم الأسهم.
  Offset anchor(int point, int mover) {
    if (point == bearOff) return trayHalf(mover).center;
    final cx = colX(colOf(point)) + colW / 2;
    final y = isTop(point)
        ? margin + triH * 0.55
        : size.height - margin - triH * 0.55;
    return Offset(cx, y);
  }

  /// رقم الخانة، أو [trayHit] لصندوق الشيل، أو null.
  int? hitTest(Offset pos) {
    if (trayRect.inflate(margin).contains(pos)) return trayHit;
    for (var c = 0; c < 12; c++) {
      final x = colX(c);
      if (pos.dx >= x && pos.dx < x + colW) {
        final top = pos.dy < size.height / 2;
        return top ? c + 12 : 11 - c;
      }
    }
    return null;
  }
}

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
            colors: [_shade(t.bar, -0.15), t.bar, _shade(t.bar, -0.15)],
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
    c.drawCircle(center, r * 0.35, Paint()..color = _shade(theme.bar, -0.2));
  }

  @override
  bool shouldRepaint(covariant BoardBackgroundPainter oldDelegate) =>
      oldDelegate.theme != theme;
}

Color _shade(Color c, double amount) {
  final hsl = HSLColor.fromColor(c);
  return hsl
      .withLightness((hsl.lightness + amount).clamp(0.0, 1.0).toDouble())
      .toColor();
}

// ======================================================================
// الحجار، التضوية، الأسهم، والأنميشن.
// ======================================================================

/// حجر عم يطير من خانة لخانة.
class FlightInfo {
  final int player;
  final int from;
  final int to;
  final BoardState before;

  const FlightInfo(this.player, this.from, this.to, this.before);
}

class BoardPainter extends CustomPainter {
  final BoardState board;
  final BoardTheme theme;
  final int current;
  final int? selected;
  final Set<int> selectable;
  final Set<int> destinations;
  final List<Move> hint;
  final List<Move> trail;
  final int trailPlayer;
  final FlightInfo? flight;
  final double flightT;
  final int? impactPoint;
  final double impactT;
  final bool impactBig;
  final int impactSeed;

  BoardPainter({
    required this.board,
    required this.theme,
    required this.current,
    required this.selected,
    required this.selectable,
    required this.destinations,
    required this.hint,
    required this.trail,
    required this.trailPlayer,
    this.flight,
    this.flightT = 1,
    this.impactPoint,
    this.impactT = 0,
    this.impactBig = false,
    this.impactSeed = 0,
  });

  static const _green = Color(0xFF43A047);
  static const _gold = Color(0xFFFFCA28);
  static const _orange = Color(0xFFFF7043);

  @override
  void paint(Canvas canvas, Size size) {
    final g = BoardGeometry(size);
    final r = g.radius;

    // الحجر الطاير
    int? skipPoint;
    int? skipTray;
    Offset? flyStart;
    Offset? flyEnd;
    final f = flight;
    if (f != null && flightT < 1) {
      final landed = f.to == bearOff
          ? board.off[f.player] > 0
          : board.tc[f.to] == f.player;
      if (landed && f.before.tc[f.from] == f.player) {
        final b = f.before;
        flyStart =
            g.stackPositions(f.from, b.cnt[f.from], b.pin[f.from] != none).last;
        if (f.to == bearOff) {
          flyEnd = g.slab(f.player, board.off[f.player] - 1).center;
          skipTray = f.player;
        } else {
          flyEnd = g
              .stackPositions(f.to, board.cnt[f.to], board.pin[f.to] != none)
              .last;
          skipPoint = f.to;
        }
      }
    }

    // تضوية الخانات اللي فيك تنزل عليها
    for (final p in destinations) {
      if (p == bearOff) continue;
      canvas.drawPath(g.triangle(p), Paint()..color = _green.withAlpha(110));
    }
    if (destinations.contains(bearOff)) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              g.trayHalf(current).deflate(2), const Radius.circular(6)),
          Paint()..color = _green.withAlpha(150));
    }

    // الحجار
    for (var p = 0; p < 24; p++) {
      final c = board.tc[p];
      if (c == none) continue;
      final hasPin = board.pin[p] != none;
      final pos = g.stackPositions(p, board.cnt[p], hasPin);
      var idx = 0;
      if (hasPin) {
        final animating = impactPoint == p && impactT > 0 && impactT < 1;
        _checker(canvas, pos[0], r, board.pin[p],
            pinned: true,
            chain: animating ? min(1.0, impactT * 1.8) : 1.0);
        idx = 1;
      }
      final end = skipPoint == p ? pos.length - 1 : pos.length;
      for (var i = idx; i < end; i++) {
        final isTopChecker = i == pos.length - 1;
        Color? ring;
        if (isTopChecker && selected == p) {
          ring = _gold;
        } else if (isTopChecker && selectable.contains(p)) {
          ring = Colors.white.withAlpha(150);
        }
        _checker(canvas, pos[i], r, c, ring: ring);
      }
      if (board.cnt[p] > 5) {
        _label(canvas, pos.last, '${board.cnt[p]}', r,
            c == white ? Colors.black : Colors.white);
      }
    }

    // وين رح ينزل الحجر
    for (final p in destinations) {
      if (p == bearOff) continue;
      final own = board.tc[p] == current;
      final opp = board.tc[p] != none && !own;
      final n = own ? board.cnt[p] + 1 : 1;
      final pinnedFlag = own ? board.pin[p] != none : opp;
      final pos = g.stackPositions(p, n, pinnedFlag);
      canvas.drawCircle(
          pos.last,
          r * 0.9,
          Paint()
            ..color = _green
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.22);
    }

    // الحجار المشالة
    for (final p in <int>[white, black]) {
      final cols = p == white ? theme.light : theme.dark;
      final count = board.off[p] - (skipTray == p ? 1 : 0);
      for (var i = 0; i < count; i++) {
        final rect = g.slab(p, i);
        canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(2)),
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [cols[0], cols[1], cols[2]],
              ).createShader(rect));
      }
    }

    // موجة الحبس وانفجار شرارات
    final ip = impactPoint;
    if (ip != null && impactT > 0 && impactT < 1) {
      final center = board.tc[ip] != none
          ? g.stackPositions(ip, board.cnt[ip], board.pin[ip] != none).first
          : g.anchor(ip, current);
      final col = impactBig ? const Color(0xFFFFD54F) : const Color(0xFFFF5252);
      final maxR = r * (impactBig ? 7.5 : 3.8);
      final rings = impactBig ? 3 : 2;
      for (var i = 0; i < rings; i++) {
        final kk = (impactT - i * 0.15).clamp(0.0, 1.0).toDouble();
        if (kk <= 0) continue;
        canvas.drawCircle(
            center,
            r + (maxR - r) * Curves.easeOut.transform(kk),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = r * 0.35 * (1 - kk) + 0.5
              ..color = col.withAlpha((230 * (1 - kk)).round()));
      }
      canvas.drawCircle(
          center,
          r * 1.9,
          Paint()
            ..color = const Color(0xFFFFF59D)
                .withAlpha((200 * max(0.0, 1 - impactT * 2.5)).round())
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.9));
      _sparks(canvas, center, r);
    }

    // آثار آخر نقلات الخصم: خيال الحجر مكان ما طلع، ودرب جمر لوين وصل
    final trailColor = theme.frameStyle == FrameStyle.infernal
        ? const Color(0xFFFF7A2A)
        : const Color(0xFFFFE6A8);
    for (final m in trail) {
      _trailPath(canvas, g, g.anchor(m.from, trailPlayer), g.anchor(m.to, trailPlayer),
          trailColor, r);
    }

    // الاقتراح: نفس الدرب بالبرتقالي، مع رقم الترتيب
    for (var i = 0; i < hint.length; i++) {
      final m = hint[i];
      final a = g.anchor(m.from, current);
      final b = g.anchor(m.to, current);
      _trailPath(canvas, g, a, b, _orange, r, ghost: false);
      canvas.drawCircle(b, r * 0.5, Paint()..color = _orange);
      _label(canvas, b, '${i + 1}', r * 0.75, Colors.white);
    }

    // الحجر الطاير فوق كل شي
    final fs = flyStart;
    final fe = flyEnd;
    if (f != null && fs != null && fe != null) {
      final e = Curves.easeInOutCubic.transform(flightT.clamp(0.0, 1.0).toDouble());
      final lift = sin(pi * flightT);
      final pos = Offset.lerp(fs, fe, e)! - Offset(0, lift * r * 1.4);
      _checker(canvas, pos, r, f.player, lift: lift);
    }
  }

  void _sparks(Canvas c, Offset center, double r) {
    final rnd = Random(impactSeed * 7919 + (impactPoint ?? 0));
    final n = impactBig ? 34 : 22;
    final k = Curves.easeOutCubic.transform(impactT);
    const colors = <Color>[
      Color(0xFFFFEB3B),
      Color(0xFFFF9800),
      Color(0xFFFF5722),
      Color(0xFFFFFFFF),
    ];
    for (var i = 0; i < n; i++) {
      final ang = i * 2 * pi / n + rnd.nextDouble() * 0.4;
      final speed = 0.6 + rnd.nextDouble() * 0.8;
      final dist = r * (0.9 + (impactBig ? 6.0 : 3.6) * speed * k);
      final dir = Offset(cos(ang), sin(ang));
      final pos = center + dir * dist + Offset(0, r * 1.2 * k * k);
      final fade = (1 - impactT).clamp(0.0, 1.0).toDouble();
      final color = colors[rnd.nextInt(colors.length)];
      final tail = r * (0.5 + speed * 0.6) * fade;
      c.drawLine(
          pos - dir * tail,
          pos,
          Paint()
            ..strokeWidth = r * 0.12 * fade + 0.4
            ..strokeCap = StrokeCap.round
            ..color = color.withAlpha((255 * fade).round()));
      c.drawCircle(pos, r * 0.1 * fade + 0.3,
          Paint()..color = Colors.white.withAlpha((230 * fade).round()));
    }
  }

  /// سلسلة حديد وقفل على الحجر المحبوس. [progress] من 0 لـ 1.
  void _chains(Canvas c, Offset center, double rr, double progress) {
    final metal = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = rr * 0.1
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFCFD8DC);
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = rr * 0.16
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xCC263238);
    const n = 6;
    for (final diag in <List<Offset>>[
      <Offset>[const Offset(-0.8, -0.8), const Offset(0.8, 0.8)],
      <Offset>[const Offset(0.8, -0.8), const Offset(-0.8, 0.8)],
    ]) {
      final a = center + diag[0] * rr;
      final b = center + diag[1] * rr;
      final ang = atan2(b.dy - a.dy, b.dx - a.dx);
      final len = (b - a).distance / n;
      for (var i = 0; i < n; i++) {
        final t = (i + 0.5) / n;
        if (t > progress) break;
        final m = Offset.lerp(a, b, t)!;
        c.save();
        c.translate(m.dx, m.dy);
        c.rotate(ang);
        if (i.isEven) {
          final rect = Rect.fromCenter(
              center: Offset.zero, width: len * 1.25, height: len * 0.62);
          c.drawOval(rect, outline);
          c.drawOval(rect, metal);
        } else {
          c.drawLine(Offset(-len * 0.45, 0), Offset(len * 0.45, 0), outline);
          c.drawLine(Offset(-len * 0.45, 0), Offset(len * 0.45, 0), metal);
        }
        c.restore();
      }
    }
    if (progress >= 0.8) {
      final k = ((progress - 0.8) / 0.2).clamp(0.0, 1.0).toDouble();
      final lc = center + Offset(rr * 0.55, rr * 0.5);
      final w = rr * 0.5 * k;
      final h = rr * 0.4 * k;
      if (w > 0.5) {
        c.drawArc(
            Rect.fromCenter(
                center: lc - Offset(0, h * 0.45), width: w * 0.7, height: h * 1.3),
            pi,
            pi,
            false,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = rr * 0.09 * k
              ..color = const Color(0xFF90A4AE));
        final body = Rect.fromCenter(center: lc, width: w, height: h);
        c.drawRRect(
            RRect.fromRectAndRadius(body, Radius.circular(rr * 0.06)),
            Paint()
              ..shader = const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFE082), Color(0xFFC79100)],
              ).createShader(body));
        c.drawCircle(lc, rr * 0.06 * k, Paint()..color = const Color(0xFF3E2723));
      }
    }
  }

  void _checker(Canvas c, Offset center, double r, int color,
      {bool pinned = false, Color? ring, double lift = 0, double chain = 1}) {
    final cols = color == white ? theme.light : theme.dark;
    final rr = r * (1 + 0.18 * lift);

    // ظل
    c.drawCircle(
        center.translate(rr * 0.1 + lift * r * 0.3, rr * 0.16 + lift * r * 0.6),
        rr,
        Paint()
          ..color = Color.fromARGB((95 - lift * 35).round(), 0, 0, 0)
          ..maskFilter =
              MaskFilter.blur(BlurStyle.normal, r * (0.12 + 0.35 * lift)));

    // سماكة الحجر (الجنب)
    final side = rr * 0.16;
    c.drawCircle(
        center.translate(0, side),
        rr,
        Paint()..color = Color.lerp(cols[2], Colors.black, 0.35)!);
    c.drawCircle(
        center.translate(0, side * 0.5),
        rr,
        Paint()..color = cols[2]);

    final rect = Rect.fromCircle(center: center, radius: rr);
    c.drawCircle(
        center,
        rr,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.45),
            radius: 1.05,
            colors: cols,
            stops: const [0.0, 0.55, 1.0],
          ).createShader(rect));
    // حزوز دائرية
    for (final k in <double>[0.8, 0.72]) {
      c.drawCircle(
          center.translate(rr * 0.012, rr * 0.016),
          rr * k,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = rr * 0.025
            ..color = const Color(0x30FFFFFF));
      c.drawCircle(
          center,
          rr * k,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = rr * 0.025
            ..color = const Color(0x33000000));
    }

    switch (theme.checkerStyle) {
      case CheckerStyle.classic:
        c.drawCircle(
            center,
            rr * 0.64,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = rr * 0.07
              ..color = cols[2].withAlpha(170));
        c.drawCircle(
            center,
            rr * 0.42,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = rr * 0.04
              ..color = cols[2].withAlpha(90));
        break;
      case CheckerStyle.pearl:
        c.drawCircle(
            center,
            rr * 0.9,
            Paint()
              ..shader = const SweepGradient(colors: [
                Color(0x30FF9EC4),
                Color(0x3080E0FF),
                Color(0x30FFF59E),
                Color(0x30B0FFB0),
                Color(0x30FF9EC4),
              ]).createShader(rect));
        c.drawCircle(
            center,
            rr * 0.62,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = rr * 0.06
              ..color = cols[2].withAlpha(140));
        break;
      case CheckerStyle.goldRim:
        c.drawCircle(
            center,
            rr * 0.86,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = rr * 0.1
              ..color = theme.rim);
        c.drawCircle(
            center,
            rr * 0.52,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = rr * 0.05
              ..color = theme.rim.withAlpha(200));
        break;
      case CheckerStyle.insert:
        final inner = Rect.fromCircle(center: center, radius: rr * 0.6);
        c.drawCircle(
            center,
            rr * 0.6,
            Paint()
              ..shader = RadialGradient(
                center: const Alignment(-0.3, -0.4),
                colors: [_shade(theme.rim, 0.12), _shade(theme.rim, -0.12)],
              ).createShader(inner));
        c.drawCircle(
            center,
            rr * 0.6,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = rr * 0.05
              ..color = cols[2]);
        break;
    }

    // الحافة واللمعة
    c.drawCircle(
        center,
        rr * 0.97,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = rr * 0.06
          ..color = cols[2]);
    c.drawOval(
        Rect.fromCenter(
            center: center.translate(-rr * 0.3, -rr * 0.38),
            width: rr * 0.75,
            height: rr * 0.38),
        Paint()..color = const Color(0x40FFFFFF));

    if (pinned) {
      // الحجر المحبوس: معتّم ومربوط بسلسلة وقفل
      c.drawCircle(center, rr, Paint()..color = const Color(0x44000000));
      c.drawCircle(
          center,
          rr * 0.97,
          Paint()
            ..color = const Color(0xAAE53935)
            ..style = PaintingStyle.stroke
            ..strokeWidth = rr * 0.08);
      _chains(c, center, rr, chain);
    }
    if (ring != null) {
      c.drawCircle(
          center,
          rr * 1.12,
          Paint()
            ..color = ring
            ..style = PaintingStyle.stroke
            ..strokeWidth = rr * 0.18);
    }
  }

  void _label(Canvas c, Offset center, String text, double r, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
            color: color, fontSize: r * 0.9, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
  }

  /// درب من نقاط ضو صغيرة على قوس، بتكبر وبتضوي باتجاه الوصول.
  void _trailPath(Canvas c, BoardGeometry g, Offset a, Offset b, Color color, double r,
      {bool ghost = true}) {
    final mid = (a + b) / 2;
    // القوس بيميل لنص الطاولة (متل حجر طاير)
    final bend = (g.size.height / 2 - mid.dy) * 0.45;
    final ctrlPt = mid + Offset(0, bend == 0 ? -r : bend);
    Offset at(double t) =>
        a * ((1 - t) * (1 - t)) + ctrlPt * (2 * (1 - t) * t) + b * (t * t);
    final dist = (b - a).distance;
    final n = max(5, (dist / (r * 0.85)).round());
    final glow = Paint()..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.25);
    final core = Paint();
    for (var i = 1; i < n; i++) {
      final t = i / n;
      final p = at(t);
      final rad = r * (0.08 + 0.12 * t);
      glow.color = color.withValues(alpha: 0.18 + 0.4 * t);
      core.color = color.withValues(alpha: 0.35 + 0.55 * t);
      c.drawCircle(p, rad * 2.2, glow);
      c.drawCircle(p, rad, core);
    }
    // حلقة ضو حوالين خانة الوصول
    c.drawCircle(
        b,
        r * 1.05,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.22
          ..color = color.withValues(alpha: 0.35)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.25));
    c.drawCircle(
        b,
        r * 1.05,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.07
          ..color = color.withValues(alpha: 0.85));
    if (!ghost) return;
    // خيال الحجر مكان ما طلع: دايرة متقطعة شفافة
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.08
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: 0.45);
    final rect = Rect.fromCircle(center: a, radius: r * 0.9);
    for (var k = 0; k < 12; k++) {
      c.drawArc(rect, k * pi / 6, pi / 10, false, dash);
    }
  }

  @override
  bool shouldRepaint(covariant BoardPainter oldDelegate) => true;
}
