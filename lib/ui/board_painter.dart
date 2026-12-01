// رسم البلاطة والحجار، وتحديد وين انضغط.

import 'dart:math';

import 'package:flutter/material.dart';

import '../game/engine.dart';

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
    final margin = size.height * 0.035;
    final trayW = size.width * 0.085;
    final barW = size.width * 0.04;
    final colW = (size.width - margin * 3 - barW - trayW) / 12;
    final triH = size.height * 0.40;
    final radius = min(colW * 0.46, triH / 10.2);
    return BoardGeometry._(size, margin, trayW, barW, colW, triH, radius);
  }

  double get halfH => (size.height - 2 * margin) / 2;

  Rect get trayRect => Rect.fromLTWH(
      size.width - margin - trayW, margin, trayW, size.height - 2 * margin);

  /// صندوق الشيل: الأسود فوق، الأبيض تحت.
  Rect trayHalf(int p) {
    final t = trayRect;
    return p == black
        ? Rect.fromLTWH(t.left, t.top, t.width, t.height / 2)
        : Rect.fromLTWH(t.left, t.top + t.height / 2, t.width, t.height / 2);
  }

  double colX(int c) =>
      c < 6 ? margin + c * colW : margin + 6 * colW + barW + (c - 6) * colW;

  /// الصف التحتاني: 0..11 من اليمين لليسار. الفوقاني: 12..23 من اليسار لليمين.
  int colOf(int point) => point < 12 ? 11 - point : point - 12;

  bool isTop(int point) => point >= 12;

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

class BoardPainter extends CustomPainter {
  final BoardState board;
  final int current;
  final int? selected;
  final Set<int> selectable;
  final Set<int> destinations;
  final List<Move> hint;
  final List<Move> trail;
  final int trailPlayer;

  BoardPainter({
    required this.board,
    required this.current,
    required this.selected,
    required this.selectable,
    required this.destinations,
    required this.hint,
    required this.trail,
    required this.trailPlayer,
  });

  static const _frame = Color(0xFF4E342E);
  static const _felt = Color(0xFFD7B98E);
  static const _triDark = Color(0xFF8D2B1F);
  static const _triLight = Color(0xFFF3E5C8);
  static const _green = Color(0xFF2E7D32);
  static const _gold = Color(0xFFFFCA28);
  static const _orange = Color(0xFFFF7043);
  static const _blue = Color(0xFF42A5F5);

  @override
  void paint(Canvas canvas, Size size) {
    final g = BoardGeometry(size);
    final r = g.radius;

    // الإطار
    canvas.drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
        Paint()..color = _frame);
    final fullH = size.height - 2 * g.margin;
    final feltPaint = Paint()..color = _felt;
    canvas.drawRect(
        Rect.fromLTWH(g.colX(0), g.margin, g.colW * 6, fullH), feltPaint);
    canvas.drawRect(
        Rect.fromLTWH(g.colX(6), g.margin, g.colW * 6, fullH), feltPaint);

    // صندوق الشيل
    canvas.drawRRect(
        RRect.fromRectAndRadius(g.trayRect, const Radius.circular(6)),
        Paint()..color = const Color(0xFF3E2723));
    canvas.drawLine(
        Offset(g.trayRect.left + 4, g.trayRect.center.dy),
        Offset(g.trayRect.right - 4, g.trayRect.center.dy),
        Paint()
          ..color = _frame
          ..strokeWidth = 2);
    if (destinations.contains(bearOff)) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              g.trayHalf(current).deflate(2), const Radius.circular(6)),
          Paint()..color = _green.withAlpha(150));
    }

    // المثلثات
    for (var p = 0; p < 24; p++) {
      final x = g.colX(g.colOf(p));
      final path = Path();
      if (g.isTop(p)) {
        path
          ..moveTo(x, g.margin)
          ..lineTo(x + g.colW, g.margin)
          ..lineTo(x + g.colW / 2, g.margin + g.triH)
          ..close();
      } else {
        final b = size.height - g.margin;
        path
          ..moveTo(x, b)
          ..lineTo(x + g.colW, b)
          ..lineTo(x + g.colW / 2, b - g.triH)
          ..close();
      }
      canvas.drawPath(
          path, Paint()..color = p.isEven ? _triDark : _triLight);
      if (destinations.contains(p)) {
        canvas.drawPath(path, Paint()..color = _green.withAlpha(120));
      }
    }

    // الحجار
    for (var p = 0; p < 24; p++) {
      final c = board.tc[p];
      if (c == none) continue;
      final hasPin = board.pin[p] != none;
      final pos = g.stackPositions(p, board.cnt[p], hasPin);
      var idx = 0;
      if (hasPin) {
        _checker(canvas, pos[0], r, board.pin[p], pinned: true);
        idx = 1;
      }
      for (var i = idx; i < pos.length; i++) {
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
      final half = g.trayHalf(p);
      final slabH = min((half.height - 8) / 15, r * 0.55);
      for (var i = 0; i < board.off[p]; i++) {
        final y = p == white
            ? half.bottom - 4 - (i + 1) * slabH
            : half.top + 4 + i * slabH;
        final rect = Rect.fromLTWH(
            half.left + half.width * 0.12, y, half.width * 0.76, slabH * 0.85);
        canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(2)),
            Paint()
              ..color = p == white
                  ? const Color(0xFFF5F0E6)
                  : const Color(0xFF2B2B2B));
      }
    }

    // أسهم آخر نقلات الخصم
    for (final m in trail) {
      _arrow(canvas, g.anchor(m.from, trailPlayer), g.anchor(m.to, trailPlayer),
          _blue.withAlpha(170), r * 0.16);
    }

    // أسهم الاقتراح
    for (var i = 0; i < hint.length; i++) {
      final m = hint[i];
      final a = g.anchor(m.from, current);
      final b = g.anchor(m.to, current);
      _arrow(canvas, a, b, _orange, r * 0.22);
      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
      canvas.drawCircle(mid, r * 0.55, Paint()..color = _orange);
      _label(canvas, mid, '${i + 1}', r * 0.8, Colors.white);
    }
  }

  void _checker(Canvas c, Offset center, double r, int color,
      {bool pinned = false, Color? ring}) {
    final fill =
        color == white ? const Color(0xFFF5F0E6) : const Color(0xFF2B2B2B);
    final edge =
        color == white ? const Color(0xFFB0A68F) : const Color(0xFF000000);
    c.drawCircle(center.translate(0, r * 0.1), r,
        Paint()..color = const Color(0x55000000));
    c.drawCircle(center, r, Paint()..color = fill);
    c.drawCircle(
        center,
        r * 0.62,
        Paint()
          ..color = edge
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.1);
    c.drawCircle(
        center,
        r,
        Paint()
          ..color = edge
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.08);
    if (pinned) {
      // الحجر المحبوس: حلقة حمرا
      c.drawCircle(
          center,
          r * 0.86,
          Paint()
            ..color = const Color(0xFFE53935)
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.2);
    }
    if (ring != null) {
      c.drawCircle(
          center,
          r * 1.1,
          Paint()
            ..color = ring
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.2);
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

  void _arrow(Canvas c, Offset a, Offset b, Color color, double w) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    c.drawLine(a, b, paint);
    final ang = atan2(b.dy - a.dy, b.dx - a.dx);
    final hl = w * 3.5;
    final p1 = b - Offset(cos(ang - 0.5), sin(ang - 0.5)) * hl;
    final p2 = b - Offset(cos(ang + 0.5), sin(ang + 0.5)) * hl;
    final head = Path()
      ..moveTo(b.dx, b.dy)
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..close();
    c.drawPath(head, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant BoardPainter oldDelegate) => true;
}
