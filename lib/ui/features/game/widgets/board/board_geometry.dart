// أبعاد الطاولة ومواقع الخانات، وتحديد وين انضغط.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/domain/game/engine.dart';

/// عرض اللوحة الضيقة جنب الطاولة: 128 عالجوال؛ عالتابلت (شاشة أعرض من 1000) 15% من العرض،
/// لحد 220، لتكبر الصور.
double sidePanelWidth(Size screen) =>
    screen.width >= 1000 ? (screen.width * 0.15).clamp(128.0, 220.0) : 128.0;

/// أطول ما بتصير الطاولة (عرض/ارتفاع): تحتها بتنحط بالنص وبيضل فراغ فوق وتحت.
const double kMinBoardAspect = 1.3;

/// أعرض ما بتصير الطاولة: صورها مرسومة على ~1.62، فما بتنمطّ أكتر؛ الباقي بيبين فيه اللي تحتها.
const double kMaxBoardAspect = 1.66;

class BoardGeometry {
  static const int trayHit = 100;

  final Size size;
  final double margin;
  final double trayW;
  final double barW;
  final double colW;
  final double triH;
  final double radius;

  BoardGeometry._(this.size, this.margin, this.trayW, this.barW, this.colW, this.triH, this.radius);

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

  Rect get trayRect =>
      Rect.fromLTWH(size.width - margin - trayW, margin, trayW, size.height - 2 * margin);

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
    final y = p == white ? half.bottom - 4 - (i + 1) * slabH : half.top + 4 + i * slabH;
    return Rect.fromLTWH(half.left + half.width * 0.12, y, half.width * 0.76, slabH * 0.85);
  }

  double colX(int c) => c < 6 ? margin + c * colW : margin + 6 * colW + barW + (c - 6) * colW;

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
    final y = isTop(point) ? margin + triH * 0.55 : size.height - margin - triH * 0.55;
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
