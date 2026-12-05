// الطبقة المتحركة: الحجار، التضوية، آثار النقلات، والأنميشن.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_colors.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_geometry.dart';
import 'package:mahbousa/ui/features/game/widgets/board/checker_sprites.dart';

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
  final List<Move> trail;
  final int trailPlayer;
  final FlightInfo? flight;
  final double flightT;
  final int? impactPoint;
  final double impactT;
  final bool impactBig;
  final int impactSeed;

  /// صور الحجار (إذا الشكل إله صور وجهزت)؛ وإلا بينرسم الحجر بالكود.
  final CheckerSprites? sprites;

  /// وضع القصة: خانات بالعتمة (حجارها ما بتنرسم)،
  /// وعدّاد الجوع (خانة الحجر المحبوس -> كم دور باقي).
  final Set<int> hidden;
  final Map<int, int> hungerMarks;

  /// الشبكة: خانات مسكّرة عالبطل بخيوط عنكبوت.
  final Set<int> webs;

  /// القمقم: الكومة المسجونة (خانة) وكم دور باقي، أو null.
  final (int, int)? jar;

  BoardPainter({
    required this.board,
    required this.theme,
    required this.current,
    required this.selected,
    required this.selectable,
    required this.destinations,
    required this.trail,
    required this.trailPlayer,
    this.flight,
    this.flightT = 1,
    this.impactPoint,
    this.impactT = 0,
    this.impactBig = false,
    this.impactSeed = 0,
    this.sprites,
    this.hidden = const <int>{},
    this.hungerMarks = const <int, int>{},
    this.webs = const <int>{},
    this.jar,
  });

  /// لون دليل النقلات: ضو شمعة دهبي دافي (بدل الأخضر).
  static const _guide = Color(0xFFFFC46B);
  static const _gold = Color(0xFFFFCA28);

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
    if (f != null && flightT < 1 && !hidden.contains(f.to)) {
      final landed = f.to == bearOff ? board.off[f.player] > 0 : board.tc[f.to] == f.player;
      if (landed && f.before.tc[f.from] == f.player) {
        final b = f.before;
        flyStart = g.stackPositions(f.from, b.cnt[f.from], b.pin[f.from] != none).last;
        if (f.to == bearOff) {
          flyEnd = g.slab(f.player, board.off[f.player] - 1).center;
          skipTray = f.player;
        } else {
          flyEnd = g.stackPositions(f.to, board.cnt[f.to], board.pin[f.to] != none).last;
          skipPoint = f.to;
        }
      }
    }

    // العتمة نفسها بتنرسم فوق بـ DarknessOverlay (دخان متحرك).

    // ضو دافي طالع من قاعدة الخانة وبيخفت لعند راسها.
    for (final p in destinations) {
      if (p == bearOff) continue;
      final tri = g.triangle(p);
      final b = tri.getBounds();
      final top = g.isTop(p);
      canvas.drawPath(
          tri,
          Paint()
            ..shader = LinearGradient(
              begin: top ? Alignment.topCenter : Alignment.bottomCenter,
              end: top ? Alignment.bottomCenter : Alignment.topCenter,
              colors: [_guide.withAlpha(120), _guide.withAlpha(0)],
            ).createShader(b));
    }
    if (destinations.contains(bearOff)) {
      final tray =
          RRect.fromRectAndRadius(g.trayHalf(current).deflate(2), const Radius.circular(6));
      canvas.drawRRect(tray, Paint()..color = _guide.withAlpha(60));
      canvas.drawRRect(
          tray,
          Paint()
            ..color = _guide.withAlpha(200)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    }

    // الحجار
    for (var p = 0; p < 24; p++) {
      final c = board.tc[p];
      if (c == none) continue;
      final hasPin = board.pin[p] != none;
      final pos = g.stackPositions(p, board.cnt[p], hasPin);
      if (hidden.contains(p)) continue; // بالعتمة: ولا شي بيبين
      var idx = 0;
      if (hasPin) {
        final animating = impactPoint == p && impactT > 0 && impactT < 1;
        _checker(canvas, pos[0], r, board.pin[p],
            pinned: true, chain: animating ? min(1.0, impactT * 1.8) : 1.0);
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
        _label(canvas, pos.last, '${board.cnt[p]}', r, c == white ? Colors.black : Colors.white);
      }
    }

    // الشبكة: خيوط عنكبوت فضية فوق الخانة
    for (final p in webs) {
      final pos = g.stackPositions(p, 3, false);
      final c = pos[1];
      _web(canvas, c, r * 2.1);
    }

    // القمقم: دخان أزرق ساحر لافف الكومة المسجونة، وبالزاوية كم دور باقي.
    final jr = jar;
    if (jr != null && board.cnt[jr.$1] > 0) {
      final (p, left) = jr;
      final pos = g.stackPositions(p, board.cnt[p], board.pin[p] != none);
      final bounds = pos.fold<Rect>(Rect.fromCircle(center: pos.first, radius: r),
          (b, c) => b.expandToInclude(Rect.fromCircle(center: c, radius: r)));
      final glow = RRect.fromRectAndRadius(bounds.inflate(r * 0.25), Radius.circular(r));
      canvas.drawRRect(
          glow,
          Paint()
            ..color = const Color(0xFF3FA9FF).withValues(alpha: 0.35)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.6));
      canvas.drawRRect(
          glow,
          Paint()
            ..color = const Color(0xFF9AD8FF).withValues(alpha: 0.9)
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.1);
      final top = g.isTop(p);
      final c =
          (top ? bounds.bottomCenter : bounds.topCenter) + Offset(0, top ? r * 0.8 : -r * 0.8);
      canvas.drawCircle(c, r * 0.5, Paint()..color = const Color(0xFF0D47A1));
      canvas.drawCircle(
          c,
          r * 0.5,
          Paint()
            ..color = const Color(0xFF9AD8FF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.08);
      _label(canvas, c, '$left', r * 0.8, Colors.white);
    }

    // الجوع: كم دور باقي قبل ما ينأكل الحجر المحبوس
    for (final e in hungerMarks.entries) {
      final p = e.key;
      if (board.pin[p] == none) continue;
      final at = g.stackPositions(p, board.cnt[p], true).first;
      final c = at + Offset(r * 0.75, -r * 0.75);
      canvas.drawCircle(c, r * 0.48, Paint()..color = const Color(0xFFB71C1C));
      canvas.drawCircle(
          c,
          r * 0.48,
          Paint()
            ..color = const Color(0xFFFFCDD2)
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.08);
      _label(canvas, c, '${e.value}', r * 0.8, Colors.white);
    }

    // وين رح ينزل الحجر
    for (final p in destinations) {
      if (p == bearOff) continue;
      final own = board.tc[p] == current;
      final opp = board.tc[p] != none && !own;
      final n = own ? board.cnt[p] + 1 : 1;
      final pinnedFlag = own ? board.pin[p] != none : opp;
      // بالعتمة الحلقة دايمًا بأول الخانة، لحتى ما تفضح إذا في حجر تحبسه.
      final pos =
          hidden.contains(p) ? g.stackPositions(p, 1, false) : g.stackPositions(p, n, pinnedFlag);
      // خيال حجر ناعم بيضوي مكان النزول.
      final c = pos.last;
      canvas.drawCircle(c, r * 0.92, Paint()..color = _guide.withAlpha(45));
      canvas.drawCircle(
          c,
          r * 0.92,
          Paint()
            ..color = _guide.withAlpha(150)
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.3
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.25));
      canvas.drawCircle(
          c,
          r * 0.92,
          Paint()
            ..color = _guide.withAlpha(230)
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.07);
    }

    // الحجار المشالة
    for (final p in <int>[white, black]) {
      final cols = p == white ? theme.light : theme.dark;
      final count = board.off[p] - (skipTray == p ? 1 : 0);
      final sprite = sprites == null ? null : (p == white ? sprites!.light : sprites!.dark);
      for (var i = 0; i < count; i++) {
        final rect = g.slab(p, i);
        if (sprite != null) {
          // حجر من الجنب: من صورة الحجر نفسه (العظم/الأبنوس والطوق عالطرفين)، وظل رفيع تحته.
          final rr = RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2));
          canvas.drawRRect(
              rr.shift(Offset(0, rect.height * 0.22)), Paint()..color = const Color(0x8C000000));
          canvas.save();
          canvas.clipRRect(rr);
          final w = sprite.width.toDouble();
          final h = sprite.height.toDouble();
          // شريحة النص بلا النجمة: القسم اليسار للنص اليسار واليمين لليمين (الطوق عالطرفين)
          final paint = Paint()..filterQuality = FilterQuality.medium;
          canvas.drawImageRect(sprite, Rect.fromLTWH(0, h * 0.36, w * 0.38, h * 0.28),
              Rect.fromLTRB(rect.left, rect.top, rect.center.dx, rect.bottom), paint);
          canvas.drawImageRect(sprite, Rect.fromLTWH(w * 0.62, h * 0.36, w * 0.38, h * 0.28),
              Rect.fromLTRB(rect.center.dx, rect.top, rect.right, rect.bottom), paint);
          canvas.restore();
          continue;
        }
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
            ..color = const Color(0xFFFFF59D).withAlpha((200 * max(0.0, 1 - impactT * 2.5)).round())
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.9));
      _sparks(canvas, center, r);
    }

    // آثار آخر نقلات الخصم: خيال الحجر مكان ما طلع، ودرب جمر لوين وصل
    final trailColor =
        theme.frameStyle == FrameStyle.infernal ? const Color(0xFFFF7A2A) : const Color(0xFFFFE6A8);
    for (final m in trail) {
      _trailPath(
          canvas, g, g.anchor(m.from, trailPlayer), g.anchor(m.to, trailPlayer), trailColor, r);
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
      c.drawCircle(
          pos, r * 0.1 * fade + 0.3, Paint()..color = Colors.white.withAlpha((230 * fade).round()));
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
          final rect = Rect.fromCenter(center: Offset.zero, width: len * 1.25, height: len * 0.62);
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
            Rect.fromCenter(center: lc - Offset(0, h * 0.45), width: w * 0.7, height: h * 1.3),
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
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * (0.12 + 0.35 * lift)));

    // سماكة الحجر (الجنب)
    final side = rr * 0.16;
    c.drawCircle(
        center.translate(0, side), rr, Paint()..color = Color.lerp(cols[2], Colors.black, 0.35)!);
    c.drawCircle(center.translate(0, side * 0.5), rr, Paint()..color = cols[2]);

    final sprite = sprites == null ? null : (color == white ? sprites!.light : sprites!.dark);
    if (sprite != null) {
      c.drawImageRect(
          sprite,
          Rect.fromLTWH(0, 0, sprite.width.toDouble(), sprite.height.toDouble()),
          Rect.fromCircle(center: center, radius: rr),
          Paint()..filterQuality = FilterQuality.medium);
    } else {
      _paintedFace(c, center, rr, cols, color);
    }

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

  void _paintedFace(Canvas c, Offset center, double rr, List<Color> cols, int color) {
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
      case CheckerStyle.mosaic:
        // تطعيم شامي: حلقة نحاس، طوق نقاط (صدف عالأسود، جوز عالأبيض)، ونجمة بالنص.
        final inlay = color == white ? const Color(0xCC5A3A24) : null;
        const pearl = <Color>[Color(0xFFF6F1E7), Color(0xFFDDEEF0), Color(0xFFF1E3EC)];
        c.drawCircle(
            center,
            rr * 0.86,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = rr * 0.06
              ..color = theme.rim);
        for (var i = 0; i < 16; i++) {
          final a = i * pi / 8;
          c.drawCircle(center + Offset(cos(a), sin(a)) * (rr * 0.71), rr * 0.055,
              Paint()..color = inlay ?? pearl[i % 3]);
        }
        c.drawCircle(
            center,
            rr * 0.56,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = rr * 0.035
              ..color = theme.rim.withAlpha(210));
        final star = Paint()..color = (inlay ?? pearl[0]).withAlpha(color == white ? 150 : 200);
        for (final turn in <double>[0, pi / 4]) {
          c.save();
          c.translate(center.dx, center.dy);
          c.rotate(turn);
          c.drawRect(
              Rect.fromCenter(center: Offset.zero, width: rr * 0.34, height: rr * 0.34), star);
          c.restore();
        }
        break;
      case CheckerStyle.insert:
        final inner = Rect.fromCircle(center: center, radius: rr * 0.6);
        c.drawCircle(
            center,
            rr * 0.6,
            Paint()
              ..shader = RadialGradient(
                center: const Alignment(-0.3, -0.4),
                colors: [shadeColor(theme.rim, 0.12), shadeColor(theme.rim, -0.12)],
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
            center: center.translate(-rr * 0.3, -rr * 0.38), width: rr * 0.75, height: rr * 0.38),
        Paint()..color = const Color(0x40FFFFFF));
  }

  void _label(Canvas c, Offset center, String text, double r, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: r * 0.9, fontWeight: FontWeight.bold),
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
    Offset at(double t) => a * ((1 - t) * (1 - t)) + ctrlPt * (2 * (1 - t) * t) + b * (t * t);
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

  /// شبكة عنكبوت: خيوط من المركز وحلقات متعرّجة.
  void _web(Canvas canvas, Offset c, double radius) {
    final line = Paint()
      ..color = const Color(0xCCE8E8F0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.035;
    canvas.drawCircle(c, radius * 1.05, Paint()..color = const Color(0x55000000));
    const spokes = 8;
    for (var i = 0; i < spokes; i++) {
      final a = i * 2 * pi / spokes + 0.2;
      canvas.drawLine(c, c + Offset(cos(a), sin(a)) * radius, line);
    }
    for (var ring = 1; ring <= 4; ring++) {
      final rr = radius * ring / 4.4;
      final path = Path();
      for (var i = 0; i <= spokes; i++) {
        final a = i * 2 * pi / spokes + 0.2;
        final pt = c + Offset(cos(a), sin(a)) * rr;
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          // الخيط بين خيطين بيرتخي شوي لجوّا
          final mid = (i - 0.5) * 2 * pi / spokes + 0.2;
          final ctrl = c + Offset(cos(mid), sin(mid)) * rr * 0.86;
          path.quadraticBezierTo(ctrl.dx, ctrl.dy, pt.dx, pt.dy);
        }
      }
      canvas.drawPath(path, line);
    }
  }

  @override
  bool shouldRepaint(covariant BoardPainter oldDelegate) => true;
}
