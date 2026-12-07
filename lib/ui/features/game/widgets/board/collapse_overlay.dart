// البيت بينهار (شيطان العتمة): دخان أسود بيتجمّع فوق الخانة، قبضته العضمية بتطلع منه وبتنزل
// ضربة وحدة. المثلث نفسه بيتشقق من مكان الضربة، شقفه بتوقع لتحت بالعتمة، وبتضل حفرة لآخر الدق:
// حيطان خشب مكسورة، عتمة، ووهج نار بعيد تحت مع جمر طالع.

import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/ui/features/game/widgets/board/board_geometry.dart';

/// صورة القبضة (خلفيتها شفافة، الرسغ لفوق).
const String demonFistAsset = 'assets/boards/demon_fist.webp';

/// لحظة الضربة ضمن الأنميشن (0..1).
const double collapseImpact = 0.36;

class CollapseOverlay extends StatefulWidget {
  const CollapseOverlay({
    super.key,
    required this.pits,
    required this.child,
    this.surface,
    this.onImpact,
  });

  /// الخانات المنهارة.
  final Set<int> pits;

  /// طبقة الحجار: الحفر بتنرسم تحتها، والقبضة والغبرة فوقها.
  final Widget child;

  /// صورة الطاولة (نفس اللي بالخلفية، ممدودة عكل الطاولة): منها بتنقص شقف المثلث.
  final String? surface;

  /// لحظة ما القبضة بتضرب (لرجّة الطاولة والصوت).
  final VoidCallback? onImpact;

  @override
  State<CollapseOverlay> createState() => _CollapseOverlayState();
}

class _CollapseOverlayState extends State<CollapseOverlay> with TickerProviderStateMixin {
  late final AnimationController _t =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 3000))
        ..addListener(_watchImpact);

  /// الجمر والوهج جوّا الحفر.
  late final AnimationController _idle =
      AnimationController(vsync: this, duration: const Duration(seconds: 4));

  Set<int> _fresh = const <int>{};
  bool _hit = false;
  final Map<String, ui.Image> _images = <String, ui.Image>{};
  final Map<String, (ImageStream, ImageStreamListener)> _streams =
      <String, (ImageStream, ImageStreamListener)>{};

  @override
  void initState() {
    super.initState();
    _change(const <int>{});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load(demonFistAsset);
    final s = widget.surface;
    if (s != null) _load(s);
  }

  void _load(String asset) {
    if (_streams.containsKey(asset)) return;
    final stream = AssetImage(asset).resolve(createLocalImageConfiguration(context));
    final listener = ImageStreamListener((info, _) {
      if (mounted) setState(() => _images[asset] = info.image);
    }, onError: (e, s) {});
    stream.addListener(listener);
    _streams[asset] = (stream, listener);
  }

  @override
  void didUpdateWidget(CollapseOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    final s = widget.surface;
    if (s != null) _load(s);
    final before = oldWidget.pits;
    if (before.length != widget.pits.length || !before.containsAll(widget.pits)) _change(before);
  }

  void _change(Set<int> before) {
    _fresh = widget.pits.difference(before);
    if (widget.pits.isEmpty) {
      _idle.stop();
    } else if (!_idle.isAnimating) {
      unawaited(_idle.repeat());
    }
    if (_fresh.isEmpty) return;
    _hit = false;
    _t.forward(from: 0);
  }

  void _watchImpact() {
    if (!_hit && _t.value >= collapseImpact) {
      _hit = true;
      widget.onImpact?.call();
    }
  }

  @override
  void dispose() {
    for (final (s, l) in _streams.values) {
      s.removeListener(l);
    }
    _t.dispose();
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget layer(bool air) => IgnorePointer(
          child: AnimatedBuilder(
            animation: Listenable.merge([_t, _idle]),
            builder: (context, _) {
              if (widget.pits.isEmpty) return const SizedBox.expand();
              return CustomPaint(
                size: Size.infinite,
                painter: CollapsePainter(
                  pits: widget.pits,
                  fresh: _t.isAnimating ? _fresh : const <int>{},
                  t: _t.isAnimating ? _t.value : 1.0,
                  idle: _idle.value,
                  air: air,
                  fist: _images[demonFistAsset],
                  surface: widget.surface == null ? null : _images[widget.surface],
                ),
              );
            },
          ),
        );
    return Stack(
      fit: StackFit.expand,
      children: [layer(false), widget.child, layer(true)],
    );
  }
}

/// رسم الحفر. للخانات بـ[fresh]: [t] تقدّم الضربة والانهيار؛ [idle] دورة الجمر.
class CollapsePainter extends CustomPainter {
  CollapsePainter({
    required this.pits,
    required this.fresh,
    required this.t,
    required this.idle,
    required this.air,
    this.fist,
    this.surface,
  });

  final Set<int> pits;
  final Set<int> fresh;
  final double t;
  final double idle;

  /// false: الحفرة والشقف (تحت الحجار)؛ true: الدخان والقبضة والغبرة والومضة (فوقها).
  final bool air;
  final ui.Image? fist;
  final ui.Image? surface;

  static const _ember = Color(0xFFFF6A2A);
  static const _deep = Color(0xFF8A1C06);

  @override
  void paint(Canvas canvas, Size size) {
    final g = BoardGeometry(size);
    for (final p in pits) {
      final shape = _PitShape(g, p);
      final isFresh = fresh.contains(p);
      // بعد الضربة: 0..1
      final after = isFresh ? ((t - collapseImpact) / (1 - collapseImpact)) : 1.0;
      if (!air) {
        final fallen = isFresh ? after.clamp(0.0, 1.0) : 1.0;
        _pit(canvas, g, shape, Curves.easeIn.transform(((fallen - 0.08) / 0.5).clamp(0.0, 1.0)));
        if (isFresh) _shards(canvas, size, g, shape, after);
        continue;
      }
      if (!isFresh) continue;
      _portal(canvas, g, shape, t);
      if (t >= collapseImpact) {
        _dust(canvas, g, shape, after);
        _flash(canvas, g, shape, after);
      }
      _fist(canvas, g, shape, t);
    }
  }

  // ---------------------------------------------------------------- الحفرة

  void _pit(Canvas c, BoardGeometry g, _PitShape s, double open) {
    if (open <= 0) return;
    final pulse = 0.75 + 0.25 * sin(idle * 2 * pi * 2 + s.point);
    final hole = s.outline;
    final b = hole.getBounds();
    // العتمة
    c.drawPath(hole, Paint()..color = Color.fromARGB((255 * open).round(), 4, 2, 2));
    c.save();
    c.clipPath(hole);
    // حيطان الخشب (سماكة الطاولة) نازلة لجوّا: أفتح عند الحفاف وبتغرق
    for (var i = 0; i < 4; i++) {
      c.drawPath(
          hole,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = g.colW * (0.16 - i * 0.03)
            ..color = Color.lerp(const Color(0xFF3A2418), const Color(0xFF0A0504), i / 3)!
                .withAlpha((230 * open).round())
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, g.colW * 0.02));
    }
    // وهج نار بعيد تحت
    final gr = max(b.width, b.height) * 0.55;
    c.drawCircle(
        s.depth,
        gr,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = RadialGradient(colors: [
            _ember.withAlpha((150 * open * pulse).round()),
            _deep.withAlpha((80 * open * pulse).round()),
            const Color(0x00000000),
          ], stops: const [
            0,
            0.35,
            1
          ]).createShader(Rect.fromCircle(center: s.depth, radius: gr)));
    // دخان خفيف طالع
    final rng = Random(s.point * 23);
    for (var i = 0; i < 5; i++) {
      final ph = (idle * (0.6 + 0.4 * rng.nextDouble()) + rng.nextDouble()) % 1.0;
      final at = Offset.lerp(s.depth, s.sample(rng, 0.7), ph)!;
      final rad = g.colW * (0.15 + 0.25 * ph);
      c.drawCircle(
          at,
          rad,
          Paint()
            ..color = const Color(0xFF2A1A16).withAlpha((70 * sin(ph * pi) * open).round())
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, rad * 0.8));
    }
    // جمر طالع من تحت
    for (var i = 0; i < 12; i++) {
      final ph = (idle * (1.2 + rng.nextDouble()) + rng.nextDouble()) % 1.0;
      final at = Offset.lerp(s.depth, s.sample(rng, 0.85), ph)!;
      c.drawCircle(
          at,
          g.colW * (0.01 + 0.025 * ph),
          Paint()
            ..blendMode = BlendMode.plus
            ..color = Color.lerp(const Color(0xFFFFD58A), _ember, ph)!
                .withAlpha((230 * sin(ph * pi) * open).round()));
    }
    c.restore();
    // حفاف الخشب المكسور: خط فاتح رفيع
    c.drawPath(
        hole,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = g.colW * 0.018
          ..color = const Color(0xFF8C6A50).withAlpha((170 * open).round()));
  }

  /// شقف المثلث: قبل ما توقع هي الخشب نفسه (من صورة الطاولة) مع شقوق، وبعدين بتوقع لتحت.
  void _shards(Canvas c, Size size, BoardGeometry g, _PitShape s, double after) {
    if (after >= 1) return;
    final img = surface;
    final full = Offset.zero & size;
    // قبل الضربة: الشقف بمكانها (بتغطّي الحفرة، فالمثلث سليم)
    final crack = after <= 0 ? 0.0 : Curves.easeOut.transform((after / 0.12).clamp(0.0, 1.0));
    for (final sh in s.shards) {
      final local = after <= 0 ? 0.0 : ((after - 0.14 - sh.delay) / 0.45).clamp(0.0, 1.0);
      final fall = Curves.easeInCubic.transform(local);
      if (fall >= 1) continue;
      // رجفة صغيرة لحظة الضربة
      final shake = after > 0 && after < 0.12
          ? Offset(sin(after * 90 + sh.seed) * 1.5, cos(after * 70 + sh.seed) * 1.5)
          : Offset.zero;
      final to = Offset.lerp(sh.centroid, s.depth, 0.55)!;
      final at = Offset.lerp(sh.centroid, to, fall)! + shake;
      final scale = 1 - 0.75 * fall;
      c.save();
      c.translate(at.dx, at.dy);
      c.rotate(sh.spin * fall);
      c.scale(scale);
      c.translate(-sh.centroid.dx, -sh.centroid.dy);
      c.clipPath(sh.path);
      if (img != null) {
        c.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), full,
            Paint()..filterQuality = FilterQuality.medium);
      } else {
        c.drawRect(sh.path.getBounds(), Paint()..color = const Color(0xFF3A2418));
      }
      // بتغرق بالعتمة وهي نازلة
      if (fall > 0) {
        c.drawRect(sh.path.getBounds(),
            Paint()..color = Colors.black.withAlpha((240 * fall * fall).round()));
      }
      // حفاف الشقفة: الخشب المكسور
      if (crack > 0) {
        c.drawPath(
            sh.path,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = g.colW * 0.03 / scale
              ..color = const Color(0xFF0C0605).withAlpha((240 * crack).round()));
        // حفاف خشب مكسور فاتح
        c.drawPath(
            sh.path,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = g.colW * 0.01 / scale
              ..color = const Color(0xFFB08560).withAlpha((150 * crack * (1 - fall)).round()));
        c.drawPath(
            sh.path,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = g.colW * 0.006 / scale
              ..blendMode = BlendMode.plus
              ..color = _ember.withAlpha((90 * crack * (1 - fall)).round()));
      }
      c.restore();
    }
  }

  // ---------------------------------------------------------------- الضربة

  /// دخان أسود بيتجمّع فوق الخانة: منه بتطلع القبضة.
  void _portal(Canvas c, BoardGeometry g, _PitShape s, double k) {
    final grow = Curves.easeOut.transform((k / 0.18).clamp(0.0, 1.0));
    // بيتبدّد لحظة الضربة
    final fade = k < collapseImpact ? 1.0 : (1 - (k - collapseImpact) / 0.1).clamp(0.0, 1.0);
    final a = grow * fade;
    if (a <= 0) return;
    final rng = Random(s.point * 61);
    final center = s.center;
    for (var i = 0; i < 16; i++) {
      final ang = rng.nextDouble() * 2 * pi + k * (rng.nextBool() ? 2 : -2);
      final d = g.colW * (0.2 + 0.6 * rng.nextDouble()) * grow;
      final at = center + Offset(cos(ang) * d, sin(ang) * d * 0.75);
      final rad = g.colW * (0.3 + 0.35 * rng.nextDouble()) * (0.5 + 0.5 * grow);
      c.drawCircle(
          at,
          rad,
          Paint()
            ..color = const Color(0xFF020101).withAlpha((200 * a).round())
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, rad * 0.6));
    }
    // لمعة جمر بقلب الدخان
    c.drawCircle(
        center,
        g.colW * 1.1 * grow,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = RadialGradient(colors: [
            _deep.withAlpha((90 * a).round()),
            const Color(0x00000000),
          ]).createShader(Rect.fromCircle(center: center, radius: g.colW * 1.1 * grow)));
  }

  /// القبضة: بتطلع من الدخان لقدّام (بتكبر)، بتوقف لحظة، وبتنزل ضربة عالخانة.
  void _fist(Canvas c, BoardGeometry g, _PitShape s, double k) {
    final img = fist;
    if (img == null) return;
    double scale;
    double alpha;
    var lift = 0.0;
    if (k < 0.2) {
      final e = Curves.easeOutCubic.transform(((k - 0.06) / 0.14).clamp(0.0, 1.0));
      scale = 0.55 + 0.85 * e;
      alpha = e;
      lift = e;
    } else if (k < 0.28) {
      // بتوقف فوق، بتهتز شوي
      scale = 1.4 + 0.03 * sin((k - 0.2) * 80);
      alpha = 1;
      lift = 1;
    } else if (k < collapseImpact) {
      final e = Curves.easeInQuart.transform((k - 0.28) / (collapseImpact - 0.28));
      scale = 1.4 - 0.4 * e;
      alpha = 1;
      lift = 1 - e;
    } else if (k < 0.46) {
      final q = (k - collapseImpact) / (0.46 - collapseImpact);
      scale = 1 - 0.05 * sin(q * pi);
      alpha = 1;
    } else {
      final q = ((k - 0.46) / 0.16).clamp(0.0, 1.0);
      scale = 1 - 0.25 * q;
      alpha = 1 - q;
    }
    if (alpha <= 0) return;
    final w = g.colW * 1.9 * scale;
    final h = w * img.height / img.width;
    // مرفوعة شوي لفوق الشاشة وهي بالهوا
    final at = s.center + Offset(0, -g.colW * 0.6 * lift);
    // ظل القبضة عالخشب، أوضح كل ما قربت
    final near = 1 - lift;
    c.drawOval(
        Rect.fromCenter(center: s.center + Offset(w * 0.2, 0), width: w * 0.9, height: w * 0.6),
        Paint()
          ..color = Colors.black.withAlpha((120 * alpha * (0.4 + 0.6 * near)).round())
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, g.colW * (0.15 + 0.3 * lift)));
    // المفاصل (يسار الصورة) هي اللي بتنزل عالخانة، والرسغ لليمين بيدوب بالدخان.
    final dst = Rect.fromLTWH(at.dx - w * 0.3, at.dy - h * 0.52, w, h);
    _fistSmoke(c, dst, s, k, alpha, front: false);
    c.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        dst,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Colors.white.withAlpha((255 * alpha).round()));
    _fistSmoke(c, dst, s, k, alpha, front: true);
  }

  /// دخان أسود خفيف بيلفّ القبضة (أكتف عند الرسغ) وشرار طاير منها: بيخبّي التفاصيل شوي.
  /// [front] الطبقة اللي فوق الصورة: أخف، لحتى العضم يضل باين.
  void _fistSmoke(Canvas c, Rect box, _PitShape s, double k, double alpha, {required bool front}) {
    final rng = Random(s.point * 131 + (front ? 7 : 0));
    final w = box.width;
    final center = box.center;
    // لفّة الدخان: نتف عالحواف (بيضاوي حوالين القبضة) + كتلة عالرسغ (يمين) لتخبّي قصّة العضم.
    final n = front ? 14 : 20;
    for (var i = 0; i < n; i++) {
      final wrist = i < (front ? 4 : 7);
      final phase = rng.nextDouble() * 2 * pi;
      Offset at;
      if (wrist) {
        at = Offset(box.left + w * (0.9 + 0.18 * rng.nextDouble()),
            box.top + box.height * (0.3 + 0.55 * rng.nextDouble()));
      } else {
        final ang = rng.nextDouble() * 2 * pi;
        final edge = front ? 0.92 + 0.12 * rng.nextDouble() : 0.95 + 0.25 * rng.nextDouble();
        at = center + Offset(cos(ang) * w * 0.5 * edge, sin(ang) * box.height * 0.5 * edge);
      }
      // بيطلع لفوق وبيتمايل
      at += Offset(sin(k * 9 + phase) * w * 0.03, -k * w * (0.06 + 0.1 * rng.nextDouble()));
      final rad = w * (wrist ? 0.13 + 0.08 * rng.nextDouble() : 0.07 + 0.07 * rng.nextDouble());
      final dens = front ? (wrist ? 0.7 : 0.42) : (wrist ? 0.9 : 0.55);
      // دخان رمادي غامق، بعضه مضوّي بجمر الشقوق من تحت لحتى يبين عالخشب الأسود
      final lit = rng.nextDouble() < 0.35;
      final col = lit ? const Color(0xFF3A1C12) : const Color(0xFF1C1715);
      c.drawCircle(
          at,
          rad,
          Paint()
            ..color = col.withAlpha((255 * dens * alpha).round())
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, rad * 0.75));
    }
    if (!front) return;
    // شرار: بيطلع من الشقوق وبيطير لبرّا ولفوق وبينطفي
    final glow = Paint()..blendMode = BlendMode.plus;
    for (var i = 0; i < 30; i++) {
      final life = 0.35 + 0.4 * rng.nextDouble();
      final q = ((k * 2.2 + rng.nextDouble()) % 1.0);
      if (q > life) continue;
      final e = q / life;
      final from = Offset(box.left + box.width * (0.25 + 0.7 * rng.nextDouble()),
          box.top + box.height * (0.2 + 0.7 * rng.nextDouble()));
      final ang = -pi / 2 + (rng.nextDouble() - 0.5) * 2.2;
      final dist = w * (0.15 + 0.35 * rng.nextDouble()) * e;
      final at = from + Offset(cos(ang) * dist, sin(ang) * dist);
      final a = alpha * (1 - e) * (0.6 + 0.4 * sin(e * 30 + i));
      final rr = w * 0.011 * (1.2 - e * 0.6);
      glow
        ..color = const Color(0xFFFF7A1A).withAlpha((200 * a).clamp(0, 255).round())
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, rr * 2.5);
      c.drawCircle(at, rr * 2.2, glow);
      glow
        ..color = const Color(0xFFFFE0A0).withAlpha((255 * a).clamp(0, 255).round())
        ..maskFilter = null;
      c.drawCircle(at, rr, glow);
    }
  }

  void _flash(Canvas c, BoardGeometry g, _PitShape s, double after) {
    final f = 1 - (after / 0.1).clamp(0.0, 1.0);
    if (f <= 0) return;
    final rad = g.colW * 1.4;
    c.drawCircle(
        s.center,
        rad,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = RadialGradient(colors: [
            const Color(0xFFFFE0B0).withAlpha((170 * f).round()),
            const Color(0x00FF5A1F),
          ]).createShader(Rect.fromCircle(center: s.center, radius: rad)));
  }

  /// غبرة بتطلع من الضربة.
  void _dust(Canvas c, BoardGeometry g, _PitShape s, double after) {
    final q = (after / 0.55).clamp(0.0, 1.0);
    if (q >= 1) return;
    final rng = Random(s.point * 53);
    final e = Curves.easeOut.transform(q);
    for (var i = 0; i < 16; i++) {
      final a = rng.nextDouble() * 2 * pi;
      final d = g.colW * (0.9 + 1.4 * rng.nextDouble()) * (0.3 + 0.7 * e);
      final at = s.center + Offset(cos(a), sin(a) * 0.8) * d;
      final rad = g.colW * (0.18 + 0.22 * rng.nextDouble()) * (0.6 + e);
      c.drawCircle(
          at,
          rad,
          Paint()
            ..color = const Color(0xFF4A3A30).withAlpha((60 * (1 - q)).round())
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, rad * 0.6));
    }
  }

  @override
  bool shouldRepaint(CollapsePainter old) => true;
}

class _Shard {
  _Shard(this.path, this.centroid, this.delay, this.spin, this.seed);
  final Path path;
  final Offset centroid;
  final double delay;
  final double spin;
  final double seed;
}

/// مثلث الخانة مقسوم شقف من نقطة الضربة، وشكل الحفرة. ثابت لكل خانة.
class _PitShape {
  _PitShape(BoardGeometry g, this.point) {
    final b = g.triangleBounds(point);
    final top = g.isTop(point);
    final dir = top ? 1.0 : -1.0;
    final baseY = top ? b.top : b.bottom;
    final apexY = baseY + dir * b.height * 0.985;
    final l = Offset(b.left + b.width * 0.02, baseY);
    final r = Offset(b.right - b.width * 0.02, baseY);
    final a = Offset(b.center.dx, apexY);
    center = Offset(b.center.dx, baseY + dir * b.height * 0.3);
    depth = Offset(b.center.dx, baseY + dir * b.height * 0.28);
    final rng = Random(point * 7919 + 13);
    // نقاط عالمحيط: الزوايا ونقاط بالنص، بشوية عشوائية
    final rim = <Offset>[l];
    void along(Offset from, Offset to, int n) {
      for (var i = 1; i < n; i++) {
        final f = (i + (rng.nextDouble() - 0.5) * 0.5) / n;
        rim.add(Offset.lerp(from, to, f)!);
      }
    }

    along(l, a, 5);
    rim.add(a);
    along(a, r, 5);
    rim.add(r);
    along(r, l, 2);
    final o = Path()..moveTo(rim.first.dx, rim.first.dy);
    for (final p in rim.skip(1)) {
      o.lineTo(p.dx, p.dy);
    }
    outline = o..close();
    _rim = rim;
    // شقف: الخشب بينكسر عرضيًا متل ألواح، وكل لوح بينقسم لشقفتين أو تلاتة بخط معوّج
    Offset edgeAt(Offset base, double h) => Offset.lerp(base, a, h)!;
    final hs = <double>[0, 0.15, 0.3, 0.46, 0.64, 0.82];
    final cuts = <List<Offset>>[];
    for (final h in hs) {
      final hh = h == 0 ? 0.0 : h + (rng.nextDouble() - 0.5) * 0.05;
      final pl = edgeAt(l, hh);
      final pr = edgeAt(r, hh);
      final y = pl.dy;
      // خط معوّج بنص اللوح (مش مستقيم)
      final m1 = Offset(pl.dx + (pr.dx - pl.dx) * (0.3 + 0.1 * rng.nextDouble()),
          y + (h == 0 ? 0 : dir * (rng.nextDouble() - 0.5) * b.width * 0.35));
      final m2 = Offset(pl.dx + (pr.dx - pl.dx) * (0.62 + 0.1 * rng.nextDouble()),
          y + (h == 0 ? 0 : dir * (rng.nextDouble() - 0.5) * b.width * 0.35));
      cuts.add(<Offset>[pl, m1, m2, pr]);
    }
    Path poly(List<Offset> pts) {
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (final q in pts.skip(1)) {
        path.lineTo(q.dx, q.dy);
      }
      return path..close();
    }

    void addShard(List<Offset> pts) {
      var c = Offset.zero;
      for (final q in pts) {
        c += q;
      }
      c = c / pts.length.toDouble();
      final dist = (c - center).distance / b.height;
      shards.add(_Shard(poly(pts), c, (dist * 0.5 + rng.nextDouble() * 0.08).clamp(0.0, 0.4),
          (rng.nextDouble() - 0.5) * 2.2, rng.nextDouble() * 10));
    }

    for (var i = 0; i + 1 < cuts.length; i++) {
      final lo = cuts[i];
      final hi = cuts[i + 1];
      // لوح عرضي مقسوم عند النقاط المعوّجة: 3 شقف قرب الضربة، 2 أبعد
      final three = (hs[i] - 0.3).abs() < 0.2;
      if (three) {
        addShard(<Offset>[lo[0], lo[1], hi[1], hi[0]]);
        addShard(<Offset>[lo[1], lo[2], hi[2], hi[1]]);
        addShard(<Offset>[lo[2], lo[3], hi[3], hi[2]]);
      } else {
        final k = rng.nextBool() ? 1 : 2;
        addShard(<Offset>[lo[0], lo[1], if (k == 2) lo[2], hi[k], if (k == 2) hi[1], hi[0]]);
        addShard(<Offset>[lo[k], if (k == 1) lo[2], lo[3], hi[3], if (k == 1) hi[2], hi[k]]);
      }
    }
    final last = cuts.last;
    addShard(<Offset>[last[0], last[1], last[2], last[3], a]);
  }

  final int point;
  late final Offset center;

  /// وين الوهج تحت.
  late final Offset depth;
  late final Path outline;
  late final List<Offset> _rim;
  final List<_Shard> shards = <_Shard>[];

  /// نقطة جوّا الحفرة: [k] قدّيش لبرّا (0 النص، 1 الحفاف).
  Offset sample(Random rng, double k) {
    final p = _rim[rng.nextInt(_rim.length)];
    return Offset.lerp(depth, p, k * (0.4 + 0.6 * rng.nextDouble()))!;
  }
}
