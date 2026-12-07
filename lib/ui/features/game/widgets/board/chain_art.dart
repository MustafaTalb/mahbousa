// سلاسل الحديد: بتطلع من شقّين بالخشب جنب أول حجر، بتقطع بالوراب فوق كل حجر (X)، وبتلتقي
// بحلقة تقيلة. حامية وهي طالعة، بتبرد لحديد أسود، وبتتكسر شظايا وشرار. للحبسة وللعنة الشيطان.

import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/ui/features/game/widgets/board/board_geometry.dart';

/// صورة حلقة وحدة من السلسلة (بتتكرر عالطول).
const String chainTileAsset = 'assets/boards/abyss_chain.webp';

class ChainArt {
  ChainArt({this.tile, this.pulse = 0});

  /// صورة الحلقة؛ إذا لسا ما جهزت بتنرسم الحلقات بالكود.
  final ui.Image? tile;

  /// نبض الجمر (0..1، بيدور).
  final double pulse;

  static const _iron = Color(0xFF3A3533);
  static const _ironLit = Color(0xFF8A817B);
  static const _hot = Color(0xFFFF5A1F);
  static const _white = Color(0xFFFFE9C4);

  /// وين بتطلع السلسلة من الأرض: جنب أول حجر من جهة [side] (±1)، عند طرف الخانة.
  Offset _anchor(BoardGeometry g, int p, List<Offset> pos, double r, double side) => Offset(
      pos.first.dx + side * r * 1.15,
      g.isTop(p) ? pos.first.dy - r * 0.55 : pos.first.dy + r * 0.55);

  /// السلسلة: من الأرض بتقطع فوق كل حجر بالوراب (من جهة لجهة)، والسلسلتين بيعملوا X عكل حجر،
  /// وبيلتقوا بحلقة فوق آخر حجر.
  List<_Link> _chain(BoardGeometry g, int p, List<Offset> pos, double r, double side) {
    final dir = g.isTop(p) ? 1.0 : -1.0;
    final cx = pos.first.dx;
    final way = <Offset>[_anchor(g, p, pos, r, side)];
    for (var i = 0; i < pos.length; i++) {
      final x = cx + side * (i.isEven ? -1 : 1) * r * 1.02;
      way.add(Offset(x, pos[i].dy + dir * r * 0.55));
    }
    way.add(_cap(g, p, pos, r));
    final links = <_Link>[];
    final step = _step(r);
    var total = 0.0;
    final lengths = <double>[0];
    for (var i = 1; i < way.length; i++) {
      total += (way[i] - way[i - 1]).distance;
      lengths.add(total);
    }
    var acc = step * 0.5;
    var k = 0;
    for (var i = 1; i < way.length; i++) {
      final d = way[i] - way[i - 1];
      while (acc <= lengths[i]) {
        final f = (acc - lengths[i - 1]) / max(1e-6, lengths[i] - lengths[i - 1]);
        links.add(_Link(
            Offset.lerp(way[i - 1], way[i], f)!, atan2(d.dy, d.dx), 1, acc / total, k.isEven));
        acc += step;
        k++;
      }
    }
    return links;
  }

  /// طول الحلقة عالمسار: من الصورة إذا موجودة.
  double _step(double r) {
    final img = tile;
    return img == null ? r * 0.4 : r * 0.62 * img.width / img.height;
  }

  Offset _cap(BoardGeometry g, int p, List<Offset> pos, double r) =>
      Offset(pos.first.dx, pos.last.dy + (g.isTop(p) ? 1 : -1) * r * 1.05);

  void _crack(Canvas c, Offset at, double r, double open, double glow) {
    if (open <= 0) return;
    final rng = Random(at.dx.round() * 31 + at.dy.round());
    // وهج من تحت
    c.drawCircle(
        at,
        r * 1.5 * open,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = RadialGradient(colors: [
            _hot.withAlpha((95 * glow).round()),
            const Color(0x00FF3D00),
          ]).createShader(Rect.fromCircle(center: at, radius: r * 1.5 * open)));
    final dark = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * 0.09
      ..color = const Color(0xDD0E0504);
    final lit = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * 0.04
      ..color = _hot.withAlpha((220 * glow).round());
    for (var i = 0; i < 6; i++) {
      final a = i / 6 * 2 * pi + rng.nextDouble() * 0.6;
      final path = Path()..moveTo(at.dx, at.dy);
      var p = at;
      final n = 3;
      for (var j = 1; j <= n; j++) {
        final rr = r * (0.35 + 0.9 * rng.nextDouble()) * open / n;
        final aa = a + (rng.nextDouble() - 0.5) * 0.9;
        p = p + Offset(cos(aa), sin(aa)) * (rr * j * 0.7);
        path.lineTo(p.dx, p.dy);
      }
      c.drawPath(path, dark);
      c.drawPath(path, lit);
    }
  }

  void _drawLink(Canvas c, _Link l, double r, double heat, double alpha, {double scale = 1}) {
    if (alpha <= 0) return;
    final img = tile;
    if (img != null) {
      final h = r * 0.62 * scale;
      final w = h * img.width / img.height;
      c.save();
      c.translate(l.at.dx, l.at.dy);
      c.rotate(l.angle);
      final hot = heat > 0.75 ? Color.lerp(_hot, _white, (heat - 0.75) * 4)! : _hot;
      c.drawImageRect(
          img,
          Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
          // شوي أعرض من الخطوة لتتداخل الحلقات بالزوايا
          Rect.fromCenter(center: Offset.zero, width: w * 1.04, height: h),
          Paint()
            ..filterQuality = FilterQuality.medium
            ..color = Colors.white.withAlpha((255 * alpha.clamp(0.0, 1.0)).round())
            ..colorFilter = ColorFilter.mode(
                hot.withAlpha((200 * heat.clamp(0.0, 1.0)).round()), BlendMode.srcATop));
      c.restore();
      return;
    }
    final len = r * 0.42 * scale;
    final color = Color.lerp(_iron, heat > 0.75 ? _white : _hot, heat)!;
    final shine = Color.lerp(_ironLit, _white, heat)!;
    final back = l.depth < 0;
    final a = (alpha * (back ? 0.55 : 1)).clamp(0.0, 1.0);
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.16 * scale
      ..color = Colors.black.withAlpha((200 * a).round());
    final metal = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.09 * scale
      ..color = color.withAlpha((255 * a).round());
    final hi = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.025 * scale
      ..color = shine.withAlpha((210 * a).round());
    c.save();
    c.translate(l.at.dx, l.at.dy);
    c.rotate(l.angle);
    if (l.flat) {
      final rect = Rect.fromCenter(center: Offset.zero, width: len * 1.45, height: len * 0.78);
      c.drawOval(rect, outline);
      c.drawOval(rect, metal);
      c.drawArc(rect.deflate(r * 0.02), pi * 1.1, pi * 0.6, false, hi);
    } else {
      c.drawLine(Offset(-len * 0.62, 0), Offset(len * 0.62, 0), outline);
      c.drawLine(Offset(-len * 0.62, 0), Offset(len * 0.62, 0), metal);
      c.drawLine(Offset(-len * 0.5, -r * 0.02), Offset(len * 0.3, -r * 0.02), hi);
    }
    if (heat > 0.05) {
      c.drawCircle(
          Offset.zero,
          len * 0.9,
          Paint()
            ..blendMode = BlendMode.plus
            ..color = _hot.withAlpha((38 * heat * a).round()));
    }
    c.restore();
  }

  /// السلاسل وهي طالعة ([grow] < 1) أو مربوطة.
  void grip(Canvas c, BoardGeometry g, int p, List<Offset> pos, double r, double grow) {
    final crackOpen = Curves.easeOut.transform((grow / 0.22).clamp(0.0, 1.0));
    final glowNow = grow < 1 ? 1.0 - 0.6 * ((grow - 0.5) / 0.5).clamp(0.0, 1.0) : 0.35;
    for (final side in <double>[-1, 1]) {
      _crack(
          c, _anchor(g, p, pos, r, side), r * 0.7, crackOpen, glowNow + 0.15 * sin(pulse * 2 * pi));
    }
    // الطلوع: من 0.15 لـ 0.7؛ الراس حامي وبيبرد ورا
    final rise = Curves.easeOutCubic.transform(((grow - 0.15) / 0.55).clamp(0.0, 1.0));
    final cool = ((grow - 0.55) / 0.45).clamp(0.0, 1.0);
    // شدّة: بآخر الطلوع الحلقات بتنضغط شوي لجوّا
    final squeeze = grow < 1 ? 1 - 0.07 * sin(((grow - 0.68) / 0.2).clamp(0.0, 1.0) * pi) : 1.0;
    final cx = pos.first.dx;
    for (final side in <double>[-1, 1]) {
      for (final l in _chain(g, p, pos, r, side)) {
        if (l.s > rise) continue;
        final at = Offset(cx + (l.at.dx - cx) * squeeze, l.at.dy);
        final head = ((rise - l.s) * 5).clamp(0.0, 1.0);
        final heat = (1 - head) * (1 - cool) + (1 - cool) * 0.35;
        final ember = 0.04 + 0.05 * sin(pulse * 2 * pi + l.s * 7);
        _drawLink(c, _Link(at, l.angle, 1, l.s, l.flat), r, max(heat, ember), 1);
      }
    }
    // حلقة حديد تقيلة وين بيلتقوا، بتسكّر بضربة
    final lock = ((grow - 0.66) / 0.14).clamp(0.0, 1.0);
    if (lock > 0) {
      final tip = _cap(g, p, pos, r);
      final k = Curves.elasticOut.transform(lock);
      final rad = r * 0.34 * k;
      c.drawCircle(
          tip,
          rad,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.22
            ..color = const Color(0xE6000000));
      c.drawCircle(
          tip,
          rad,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.13
            ..color = Color.lerp(_hot, _iron, cool)!);
      c.drawArc(
          Rect.fromCircle(center: tip, radius: rad),
          pi * 1.1,
          pi * 0.6,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.04
            ..color = _ironLit);
      if (lock < 1) {
        final f = 1 - lock;
        c.drawCircle(
            tip,
            r * 1.8,
            Paint()
              ..blendMode = BlendMode.plus
              ..shader = RadialGradient(colors: [
                _white.withAlpha((150 * f).round()),
                const Color(0x00FF5A1F),
              ]).createShader(Rect.fromCircle(center: tip, radius: r * 1.8)));
      }
    }
  }

  /// التكسير: الحلقات بتحمى لأبيض، وبتطير شظايا مع شرار.
  void shatter(Canvas c, BoardGeometry g, int p, List<Offset> pos, double r, double t) {
    final heat = (t / 0.3).clamp(0.0, 1.0);
    final burst = ((t - 0.3) / 0.7).clamp(0.0, 1.0);
    final e = Curves.easeOut.transform(burst);
    final cx = pos.first.dx;
    for (final side in <double>[-1, 1]) {
      final links = _chain(g, p, pos, r, side);
      for (var i = 0; i < links.length; i++) {
        final l = links[i];
        final rng = Random(i * 7 + side.round() + p * 131);
        final out = Offset(l.at.dx - cx, (rng.nextDouble() - 0.5) * r).direction;
        final fly = Offset(cos(out), sin(out)) * r * (1.2 + 2.2 * rng.nextDouble()) * e;
        final fall = Offset(0, r * 1.6 * burst * burst);
        final at = l.at + fly + fall;
        final spin = l.angle + (rng.nextDouble() - 0.5) * 6 * e;
        _drawLink(
            c, _Link(at, spin, 1, l.s, l.flat), r, burst > 0 ? 1 - burst * 0.8 : heat, 1 - burst,
            scale: 1 - 0.4 * burst);
      }
    }
    // شرار
    if (burst > 0) {
      final rng = Random(p * 977);
      for (var i = 0; i < 26; i++) {
        final from = pos[rng.nextInt(pos.length)];
        final a = rng.nextDouble() * 2 * pi;
        final d = r * (1.5 + 3.5 * rng.nextDouble()) * e;
        final at = from + Offset(cos(a), sin(a)) * d + Offset(0, r * 2 * burst * burst);
        c.drawCircle(
            at,
            r * 0.07 * (1 - burst) + 0.4,
            Paint()
              ..blendMode = BlendMode.plus
              ..color = Color.lerp(_white, _hot, burst)!.withAlpha((255 * (1 - burst)).round()));
      }
    }
  }
}

class _Link {
  const _Link(this.at, this.angle, this.depth, this.s, this.flat);
  final Offset at;
  final double angle;

  /// cos من اللولب: موجب = قدّام الكومة.
  final double depth;

  /// وين عالمسار (0 الشق، 1 الراس).
  final double s;
  final bool flat;
}
