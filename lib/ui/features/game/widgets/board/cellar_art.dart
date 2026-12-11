// رسومات القبو (صور صاحب اللعبة من جيمني، مقصوصة بـ tool/cellar/make_cellar_art.py):
// 3 شموع مطفية بخلفية شفافة، 4 أشكال لهب على أسود و3 مثلثات نار على أسود (بتنرسم بالجمع، فالأسود
// ما بيبين). اللهب والنار بيتنقلوا بين أشكالهن بنعومة، مع رجفة صغيرة، فبيبينوا عم يتحركوا.

import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/ui/features/game/widgets/board/board_geometry.dart';

const List<String> cellarCandleAssets = <String>[
  'assets/boards/cellar_candle_0.webp',
  'assets/boards/cellar_candle_1.webp',
  'assets/boards/cellar_candle_2.webp',
];
const List<String> cellarFlameAssets = <String>[
  'assets/boards/cellar_flame_0.webp',
  'assets/boards/cellar_flame_1.webp',
  'assets/boards/cellar_flame_2.webp',
  'assets/boards/cellar_flame_3.webp',
];
const List<String> cellarFireAssets = <String>[
  'assets/boards/cellar_fire_0.webp',
  'assets/boards/cellar_fire_1.webp',
  'assets/boards/cellar_fire_2.webp',
];

/// راس الفتيلة بكل شمعة (من عرضها وطولها)، وقاعدة كل لهبة.
const List<Offset> cellarWickAt = <Offset>[
  Offset(0.561, 0.017),
  Offset(0.557, 0.026),
  Offset(0.541, 0.027)
];
const List<Offset> _flameBase = <Offset>[
  Offset(0.484, 0.947),
  Offset(0.754, 0.950),
  Offset(0.198, 0.950),
  Offset(0.528, 0.960),
];

/// صور بتنحمّل من الأصول (بالتستات ما في أصول: بيضلوا null وما بينرسم شي).
class ArtImages {
  final Map<String, ui.Image> _images = <String, ui.Image>{};
  final List<(ImageStream, ImageStreamListener)> _subs = <(ImageStream, ImageStreamListener)>[];
  final Set<String> _asked = <String>{};

  void load(BuildContext context, List<String> assets, VoidCallback onLoad) {
    for (final a in assets) {
      if (!_asked.add(a)) continue;
      final stream = AssetImage(a).resolve(createLocalImageConfiguration(context));
      final l = ImageStreamListener((info, _) {
        _images[a] = info.image;
        onLoad();
      }, onError: (e, s) {});
      stream.addListener(l);
      _subs.add((stream, l));
    }
  }

  ui.Image? operator [](String a) => _images[a];

  List<ui.Image?> all(List<String> assets) => <ui.Image?>[for (final a in assets) _images[a]];

  void dispose() {
    for (final (s, l) in _subs) {
      s.removeListener(l);
    }
    _subs.clear();
  }
}

/// أوزان التنقّل بين [n] أشكال على وقت متواصل: كل شكل [dwell] ثانية، والانتقال [fade] ثانية.
/// [order] ترتيب الأشكال (بيرجع للأول بعد الآخر).
List<double> _cycle(double time, List<int> order, int n, double dwell, double fade) {
  final w = List<double>.filled(n, 0);
  final t = time / dwell;
  final i = t.floor();
  final f = t - i;
  final a = order[i % order.length];
  final b = order[(i + 1) % order.length];
  final k = ((f - (1 - fade / dwell)) / (fade / dwell)).clamp(0.0, 1.0);
  final s = k * k * (3 - 2 * k);
  w[a] += 1 - s;
  w[b] += s;
  return w;
}

/// صورة بالجمع (الأسود ما بيضيف شي)، [alpha] قوتها.
void _add(Canvas c, ui.Image img, Rect dst, double alpha) {
  if (alpha <= 0.003) return;
  c.drawImageRect(
      img,
      Offset.zero & Size(img.width.toDouble(), img.height.toDouble()),
      dst,
      Paint()
        ..blendMode = BlendMode.plus
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(255, 255, 255, alpha.clamp(0.0, 1.0)));
}

/// شمعة [i] قاعدتها بنص [base] وعرضها [w]. بترجّع راس الفتيلة، أو null إذا الصورة مش جاهزة.
Offset? drawCandle(Canvas c, List<ui.Image?> candles, int i, Offset base, double w) {
  final img = candles[i];
  if (img == null) return null;
  final h = w * img.height / img.width;
  final dst = Rect.fromLTWH(base.dx - w / 2, base.dy - h, w, h);
  c.drawImageRect(img, Offset.zero & Size(img.width.toDouble(), img.height.toDouble()), dst,
      Paint()..filterQuality = FilterQuality.medium);
  return Offset(dst.left + cellarWickAt[i].dx * w, dst.top + cellarWickAt[i].dy * h);
}

/// طول الشمعة [i] إذا عرضها [w].
double candleHeight(List<ui.Image?> candles, int i, double w) {
  final img = candles[i];
  return img == null ? w * 2 : w * img.height / img.width;
}

/// لهبة شمعة قاعدتها عـ[wick] وطولها [h]، مع هالة دافية. [k] قدّيش مولعة (0..1).
void drawCandleFlame(Canvas c, List<ui.Image?> flames, Offset wick, double h,
    {required double time, double seed = 0, double k = 1}) {
  if (k <= 0) return;
  final t = time + seed * 3.7;
  final flick = 0.94 + 0.04 * sin(t * 11) + 0.03 * sin(t * 23.3 + 1) + 0.02 * sin(t * 37 + 2);
  final hh = h * k * flick;
  // هالة
  final halo = Rect.fromCircle(center: wick.translate(0, -hh * 0.45), radius: hh * 1.4);
  c.drawCircle(
      halo.center,
      halo.width / 2,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = RadialGradient(colors: [
          const Color(0xFFFFB050).withValues(alpha: 0.32 * k * flick),
          const Color(0xFFFF8A20).withValues(alpha: 0.08 * k),
          const Color(0x00000000),
        ], stops: const [
          0,
          0.4,
          1
        ]).createShader(halo));
  // اللهبة المستقيمة على شبكة بتنثني وبتتمايل بشكل متواصل (بلا تبديل صور، فما في قطشات)، ولمسة
  // خفيفة من اللهبة المتقلّبة بتطلع وبتغيب لتعطي لسعات.
  _warpedFlame(c, flames[0], _flameBase[0], wick, hh, t, k);
  final wild = 0.5 + 0.5 * sin(t * 0.9 + seed);
  _warpedFlame(c, flames[3], _flameBase[3], wick, hh * 1.05, t + 1.3, k * 0.35 * wild * wild);
}

/// لهبة [img] قاعدتها بنقطة [base] منها (نسبة)، على فتيلة [wick] بطول [hh]: شبكة رؤوسها بتنزاح بموجة
/// طالعة لفوق وميلة بطيئة، والراس بيتحرك أكتر من القاعدة.
void _warpedFlame(
    Canvas c, ui.Image? img, Offset base, Offset wick, double hh, double t, double alpha) {
  if (img == null || alpha <= 0.003) return;
  const cols = 4, rows = 14;
  final iw = img.width.toDouble(), ih = img.height.toDouble();
  final bx = base.dx * iw, by = base.dy * ih;
  final scale = hh / by;
  final widen = scale * (1 + 0.05 * sin(t * 5.3) + 0.03 * sin(t * 8.1 + 2));
  final lean = 0.10 * sin(t * 1.3) + 0.06 * sin(t * 2.9 + 1) + 0.03 * sin(t * 5.1 + 2);
  final stretch = 1 + 0.06 * sin(t * 6.7) + 0.04 * sin(t * 11.3 + 1);
  final pos = <Offset>[];
  final tex = <Offset>[];
  for (var r = 0; r <= rows; r++) {
    final v = ih * r / rows;
    final s = ((by - v) / by).clamp(0.0, 1.0); // 0 عالقاعدة، 1 عالراس
    final wave = 0.045 * sin(t * 9.0 - s * 5.5) + 0.025 * sin(t * 14.0 - s * 8.0 + 1);
    final dx = hh * (lean * s * s + wave * s);
    final y = wick.dy - (by - v) * scale * (v < by ? stretch : 1);
    for (var col = 0; col <= cols; col++) {
      final u = iw * col / cols;
      // الراس بيضعف شوي لما يطول
      pos.add(Offset(wick.dx + (u - bx) * widen * (1 - 0.15 * s * (stretch - 1) * 5) + dx, y));
      tex.add(Offset(u, v));
    }
  }
  final idx = <int>[];
  for (var r = 0; r < rows; r++) {
    for (var col = 0; col < cols; col++) {
      final i = r * (cols + 1) + col;
      idx.addAll(<int>[i, i + 1, i + cols + 1, i + 1, i + cols + 2, i + cols + 1]);
    }
  }
  c.drawVertices(
      ui.Vertices(ui.VertexMode.triangles, pos, textureCoordinates: tex, indices: idx),
      BlendMode.modulate,
      Paint()
        ..blendMode = BlendMode.plus
        ..filterQuality = FilterQuality.medium
        ..shader = ui.ImageShader(img, TileMode.clamp, TileMode.clamp, Matrix4.identity().storage)
        ..color = Color.fromRGBO(255, 255, 255, alpha.clamp(0.0, 1.0)));
}

/// نار على مثلث الخانة [p] بحرارة [heat] (1 = راس النار، أقل = جمر). الصورة بتنقلب للصف الفوقاني
/// لتطابق المثلث.
void drawPointFire(Canvas c, List<ui.Image?> fires, BoardGeometry g, int p, double heat,
    {required double time}) {
  if (heat <= 0.01) return;
  final b = g.triangleBounds(p);
  final top = g.isTop(p);
  final t = time + p * 1.37;
  final w = _cycle(t, const <int>[0, 1, 2, 1, 0, 2], 3, 0.42, 0.32);
  final flick = 0.96 + 0.03 * sin(t * 7.3) + 0.02 * sin(t * 13.1 + 1);
  // الجمر أقصر وأخف
  final hScale = (0.3 + 0.7 * heat) * flick;
  final width = b.width * 1.3;
  final height = b.height * 1.12 * hScale;
  final sway = sin(t * 2.1) * 0.03 + sin(t * 4.7) * 0.015;
  for (var i = 0; i < 3; i++) {
    final img = fires[i];
    if (img == null || w[i] <= 0) continue;
    c.save();
    final baseY = top ? b.top : b.bottom;
    c.translate(b.center.dx, baseY);
    if (top) c.scale(1, -1);
    c.transform(Float64List.fromList(
        <double>[1, 0, 0, 0, sway, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])); // ميلان خفيف من الراس
    final dst = Rect.fromLTWH(-width / 2, -height * 0.974, width, height);
    _add(c, img, dst, w[i] * (0.2 + 0.8 * heat));
    c.restore();
  }
}
