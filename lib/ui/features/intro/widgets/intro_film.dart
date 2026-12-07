// مشهد الترحيب (أول ما تفتح اللعبة): البيت القديم من برّا العتمة، الحجّي بيعزمك عالطاولة وبينبّهك،
// الشمعة بتنطفي والخيال بيطلع من الدخان، وبالآخر عينين حمر بالعتمة (الشيطان بيضل سر) واسم اللعبة.
// كل شي محسوب من [time] (ثواني)، فالمشهد بينرسم نفسه بأي لحظة (والتست بيصوّره فريم فريم).

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/domain/i18n/lang.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';

/// طول المشهد بالثواني.
const double introLength = 24.0;

/// جملة مكتوبة (وبعدين محكية) بوقت محدد. [voice]: اسم ملف الصوت لما ينسجّل.
class IntroLine {
  const IntroLine(this.start, this.end, this.ar, this.en, {this.voice});
  final double start;
  final double end;
  final String ar;
  final String en;
  final String? voice;
}

const List<IntroLine> introLines = <IntroLine>[
  IntroLine(1.4, 5.0, 'الشام القديمة... بيت ما حدا بيقرّب صوبو',
      'Old Damascus... a house no one goes near'),
  IntroLine(
      6.2, 8.8, 'أهلين أهلين! تفضّل يا ابني، اقعد', 'Welcome, welcome! Come in, son, sit down',
      voice: 'intro_hajji_1'),
  IntroLine(9.0, 11.4, 'الطاولة جاهزة، والزهر عم يستنّاك',
      'The board is set, the dice are waiting for you',
      voice: 'intro_hajji_2'),
  IntroLine(11.7, 14.2, 'بس دير بالك... هالبيت مسكون', 'But careful... this house is haunted',
      voice: 'intro_hajji_3'),
  IntroLine(16.2, 20.0, 'تفضّل... ما حدا بيطلع من هون قبل ما يلعب',
      'Come in... no one leaves without a game',
      voice: 'intro_khayal_1'),
];

double _ramp(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

/// ظهور واختفاء ناعم: بيطلع بين [a] و[b]، وبيختفي بين [c] و[d].
double _window(double t, double a, double b, double c, double d) {
  final i = Curves.easeInOut.transform(_ramp(t, a, b));
  final o = 1 - Curves.easeInOut.transform(_ramp(t, c, d));
  return min(i, o);
}

class IntroFilm extends StatelessWidget {
  const IntroFilm({super.key, required this.time, required this.lang});

  final double time;
  final Lang lang;

  static const List<String> assets = <String>[
    'assets/menu/room_scene.webp',
    'assets/avatars/hajji_happy.webp',
    'assets/avatars/hajji_neutral.webp',
    'assets/avatars/hajji_shocked.webp',
    'assets/avatars/khayal_neutral.webp',
    'assets/avatars/khayal_laugh.webp',
  ];

  @override
  Widget build(BuildContext context) {
    final t = time;
    return LayoutBuilder(builder: (context, c) {
      final size = Size(c.maxWidth, c.maxHeight);
      final bar = size.height * 0.08;
      return ColoredBox(
        color: Colors.black,
        child: Stack(fit: StackFit.expand, children: [
          // 1) البيت: الكاميرا بتقرّب عالطاولة ببطء
          _shot(
            asset: 'assets/menu/room_scene.webp',
            opacity: _window(t, 0.3, 1.8, 5.2, 6.2),
            scale: 1.0 + 0.14 * _ramp(t, 0, 6.2),
            focus: const Alignment(-0.45, 0.1),
          ),
          // 2) الحجّي: بيعزمك (مبسوط، عادي)، وبعدين بينصدم
          ..._hajji(t),
          // 3) الخيال: بيطلع من الدخان، وبيضحك
          ..._khayal(t),
          IgnorePointer(child: CustomPaint(painter: _FilmPainter(t))),
          // الأشرطة السودا (سينما) والترجمة
          Positioned(
              left: 0, right: 0, top: 0, height: bar, child: const ColoredBox(color: Colors.black)),
          Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: bar,
              child: const ColoredBox(color: Colors.black)),
          _subtitle(t, size, bar),
          _title(t, size),
        ]),
      );
    });
  }

  Widget _shot({
    required String asset,
    required double opacity,
    required double scale,
    required Alignment focus,
    Offset shift = Offset.zero,
    Color? tint,
  }) {
    if (opacity <= 0) return const SizedBox.shrink();
    Widget img = Image.asset(asset, fit: BoxFit.cover, alignment: focus, gaplessPlayback: true);
    if (tint != null) {
      img = ColorFiltered(colorFilter: ColorFilter.mode(tint, BlendMode.modulate), child: img);
    }
    return Opacity(
      opacity: opacity,
      child: Transform.translate(
        offset: shift,
        child: Transform.scale(scale: scale, alignment: focus, child: img),
      ),
    );
  }

  /// الحكي: الراس بيتحرك شوي مع المقاطع (لحد ما يجي الصوت).
  Offset _talk(double t, IntroLine l) {
    if (t < l.start || t > l.end) return Offset.zero;
    final k = sin(_ramp(t, l.start, l.end) * pi);
    return Offset(
        sin(t * 2.3) * 2.0 * k, (sin(t * 11.0) * 0.6 + sin(t * 7.3) * 0.4).abs() * -3.0 * k);
  }

  List<Widget> _hajji(double t) {
    final all = _window(t, 5.2, 6.2, 14.2, 14.9);
    if (all <= 0) return const <Widget>[];
    final push = 1.0 + 0.09 * _ramp(t, 5.2, 14.9);
    const focus = Alignment(0, -0.45);
    // التعبير بيتبدّل مع كل جملة (بقطع ناعم)
    final happy = _window(t, 5.0, 5.4, 8.7, 9.1);
    final neutral = _window(t, 8.7, 9.1, 11.5, 11.9);
    final shocked = _window(t, 11.5, 11.9, 20, 21);
    Offset talk = Offset.zero;
    for (final l in introLines.skip(1).take(3)) {
      talk += _talk(t, l);
    }
    return <Widget>[
      for (final (asset, a) in <(String, double)>[
        ('assets/avatars/hajji_happy.webp', happy),
        ('assets/avatars/hajji_neutral.webp', neutral),
        ('assets/avatars/hajji_shocked.webp', shocked),
      ])
        _shot(asset: asset, opacity: all * a, scale: push, focus: focus, shift: talk),
    ];
  }

  List<Widget> _khayal(double t) {
    final all = _window(t, 15.0, 16.6, 20.0, 20.8);
    if (all <= 0) return const <Widget>[];
    // بيقرّب عليك من العتمة
    final push = 1.18 - 0.16 * Curves.easeOut.transform(_ramp(t, 15.0, 20.8));
    const focus = Alignment(0, -0.35);
    final laugh = _ramp(t, 17.2, 17.6);
    final talk = _talk(t, introLines[4]);
    const tint = Color(0xFFB8C8FF);
    return <Widget>[
      _shot(
          asset: 'assets/avatars/khayal_neutral.webp',
          opacity: all * (1 - laugh),
          scale: push,
          focus: focus,
          shift: talk,
          tint: tint),
      _shot(
          asset: 'assets/avatars/khayal_laugh.webp',
          opacity: all * laugh,
          scale: push,
          focus: focus,
          shift: talk,
          tint: tint),
    ];
  }

  Widget _subtitle(double t, Size size, double bar) {
    IntroLine? line;
    var a = 0.0;
    for (final l in introLines) {
      final w = _window(t, l.start, l.start + 0.35, l.end - 0.3, l.end);
      if (w > a) {
        a = w;
        line = l;
      }
    }
    if (line == null || a <= 0) return const SizedBox.shrink();
    final narrator = identical(line, introLines.first);
    return Positioned(
      left: size.width * 0.1,
      right: size.width * 0.1,
      bottom: bar * 0.18,
      child: Opacity(
        opacity: a,
        child: Text(
          lang.t(line.ar, line.en),
          textAlign: TextAlign.center,
          textDirection: lang == Lang.ar ? TextDirection.rtl : TextDirection.ltr,
          style: (narrator
                  ? MenuText.small(color: MenuColors.ash, size: size.height * 0.045)
                  : MenuText.item(size.height * 0.05))
              .copyWith(shadows: const [Shadow(color: Colors.black, blurRadius: 8)]),
        ),
      ),
    );
  }

  Widget _title(double t, Size size) {
    final a = Curves.easeOut.transform(_ramp(t, 22.1, 23.1));
    if (a <= 0) return const SizedBox.shrink();
    final tap = _ramp(t, 23.0, 23.5) * (0.55 + 0.45 * sin(t * 3.2).abs());
    return Positioned.fill(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Opacity(
          opacity: a,
          child: Transform.scale(
            scale: 1.08 - 0.08 * a,
            child:
                Text(lang.t('المحبوسة', 'Mahbousa'), style: MenuText.logoStyle(size.height * 0.2)),
          ),
        ),
        SizedBox(height: size.height * 0.04),
        Opacity(
          opacity: tap,
          child: Text(lang.t('اكبس لتبلّش', 'Tap to begin'),
              style: MenuText.small(color: MenuColors.ash, size: size.height * 0.045)),
        ),
      ]),
    );
  }
}

/// فوق الصور: ترجفة ضو الشمع، الدخان اللي بيطلع منه الخيال، انطفاء الشمعة، العينين الحمر، وتعتيم الأطراف.
class _FilmPainter extends CustomPainter {
  _FilmPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // ضو الشمع بيرجف عالبيت والحجّي
    final warm = _window(t, 0.3, 1.8, 14.0, 14.4);
    if (warm > 0) {
      final f = 0.5 + 0.3 * sin(t * 9.0) + 0.2 * sin(t * 23.0 + 1.0);
      canvas.drawRect(rect, Paint()..color = Color.fromRGBO(0, 0, 0, 0.10 * f * warm));
    }
    // الشمعة بتنطفي: ومضة صغيرة، وبعدين عتمة
    final flash = _window(t, 14.1, 14.2, 14.25, 14.6);
    if (flash > 0) {
      canvas.drawRect(rect, Paint()..color = Color.fromRGBO(255, 190, 120, 0.25 * flash));
    }
    // دخان الخيال
    final smoke = _window(t, 14.6, 15.6, 18.0, 20.6);
    if (smoke > 0) {
      final rng = Random(5);
      for (var i = 0; i < 14; i++) {
        final x0 = rng.nextDouble();
        final sp = 0.02 + 0.03 * rng.nextDouble();
        final x = size.width * (x0 + sin(t * 0.6 + i) * 0.05);
        final y = size.height * (1.1 - ((t - 14.6) * sp * 3 + rng.nextDouble() * 0.9));
        final r = size.height * (0.18 + 0.2 * rng.nextDouble());
        canvas.drawCircle(
            Offset(x, y),
            r,
            Paint()
              ..shader = RadialGradient(colors: [
                Color.fromRGBO(150, 170, 210, 0.18 * smoke),
                const Color(0x00000000),
              ]).createShader(Rect.fromCircle(center: Offset(x, y), radius: r)));
      }
    }
    // العينين الحمر بالعتمة (مين؟... سر)
    final eyes = _window(t, 20.6, 21.5, 30, 31);
    if (eyes > 0) {
      // بترمش مرة، وبعدين بتسكّر وبتختفي قبل ما يطلع الاسم
      final blink = (t > 21.15 && t < 21.27) ? 0.1 : 1.0 - _ramp(t, 21.85, 22.0) * 0.95;
      if (t > 22.05) return _vignette(canvas, rect);
      final c = Offset(size.width * 0.5, size.height * 0.42);
      final dx = size.height * 0.09;
      for (final s in <double>[-1, 1]) {
        final e = c + Offset(s * dx, 0);
        final glow = size.height * 0.11;
        canvas.drawCircle(
            e,
            glow,
            Paint()
              ..shader = RadialGradient(colors: [
                Color.fromRGBO(255, 40, 20, 0.45 * eyes),
                const Color(0x00000000),
              ]).createShader(Rect.fromCircle(center: e, radius: glow)));
        canvas.save();
        canvas.translate(e.dx, e.dy);
        canvas.rotate(s * 0.18);
        canvas.drawOval(
            Rect.fromCenter(
                center: Offset.zero,
                width: size.height * 0.075,
                height: size.height * 0.024 * blink),
            Paint()..color = Color.fromRGBO(255, 80, 50, eyes));
        canvas.restore();
      }
    }
    _vignette(canvas, rect);
  }

  /// تعتيم الأطراف.
  void _vignette(Canvas canvas, Rect rect) {
    canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(radius: 0.85, colors: const [
            Color(0x00000000),
            Color(0x00000000),
            Color(0xCC000000),
          ], stops: const [
            0,
            0.55,
            1
          ]).createShader(rect));
  }

  @override
  bool shouldRepaint(_FilmPainter old) => old.t != t;
}
