// رسم وجوه الشخصيات بتعابير مختلفة.

import 'dart:math';

import 'package:flutter/material.dart';

import 'characters.dart';

class Avatar extends StatelessWidget {
  final Character character;
  final Mood mood;
  final double size;

  const Avatar({
    super.key,
    required this.character,
    this.mood = Mood.neutral,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: AvatarPainter(character, mood),
    );
  }
}

class AvatarPainter extends CustomPainter {
  final Character c;
  final Mood mood;

  AvatarPainter(this.c, this.mood);

  late double s;

  Offset p(double x, double y) => Offset(x * s, y * s);

  Rect r(double l, double t, double rr, double b) =>
      Rect.fromLTRB(l * s, t * s, rr * s, b * s);

  Paint fill(Color color) => Paint()..color = color;

  Paint stroke(Color color, double w) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = w * s
    ..strokeCap = StrokeCap.round;

  static Color _shade(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness((hsl.lightness + amount).clamp(0.0, 1.0).toDouble())
        .toColor();
  }

  @override
  void paint(Canvas canvas, Size size) {
    s = size.shortestSide;
    canvas.save();
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);
    final circle = Rect.fromLTWH(0, 0, s, s);
    canvas.clipPath(Path()..addOval(circle));

    canvas.drawRect(
        circle,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0, -0.3),
            colors: [_shade(c.bg, 0.15), c.bg],
          ).createShader(circle));

    _body(canvas);
    if (c.headwear == Headwear.keffiyeh) _ears(canvas);
    _face(canvas);
    if (c.beard) _beard(canvas);
    _headwear(canvas);
    _eyes(canvas);
    _brows(canvas);
    _nose(canvas);
    if (c.mustache) _mustache(canvas);
    _mouth(canvas);
    if (c.glasses) _glasses(canvas);
    if (c.sunglasses) _sunglasses(canvas);
    _extras(canvas);

    canvas.restore();
    canvas.drawCircle(
        Offset(size.width / 2, size.height / 2),
        s / 2 - 1,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.5, s * 0.035)
          ..color = const Color(0xCCFFFFFF));
  }

  void _body(Canvas cv) {
    cv.drawOval(r(0.0, 0.78, 1.0, 1.4), fill(c.clothes));
    cv.drawRect(r(0.42, 0.7, 0.58, 0.86), fill(_shade(c.skin, -0.08)));
    if (c.headwear == Headwear.shmagh || c.headwear == Headwear.ghutra) {
      // ياقة الثوب
      cv.drawLine(p(0.5, 0.86), p(0.5, 1.0), stroke(const Color(0x33000000), 0.012));
    }
  }

  void _ears(Canvas cv) {
    final paint = fill(_shade(c.skin, -0.05));
    cv.drawOval(r(0.24, 0.5, 0.31, 0.62), paint);
    cv.drawOval(r(0.69, 0.5, 0.76, 0.62), paint);
  }

  void _face(Canvas cv) {
    final face = r(0.27, 0.26, 0.73, 0.82);
    cv.drawOval(
        face,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.2, -0.3),
            radius: 0.9,
            colors: [_shade(c.skin, 0.06), c.skin, _shade(c.skin, -0.1)],
            stops: const [0, 0.6, 1],
          ).createShader(face));
  }

  void _beard(Canvas cv) {
    final white = c.hair.computeLuminance() > 0.5;
    final path = Path()
      ..moveTo(0.29 * s, 0.6 * s)
      ..quadraticBezierTo(0.3 * s, 0.86 * s, 0.5 * s, 0.88 * s)
      ..quadraticBezierTo(0.7 * s, 0.86 * s, 0.71 * s, 0.6 * s)
      ..quadraticBezierTo(0.62 * s, 0.74 * s, 0.5 * s, 0.73 * s)
      ..quadraticBezierTo(0.38 * s, 0.74 * s, 0.29 * s, 0.6 * s)
      ..close();
    cv.drawPath(path, fill(white ? c.hair : c.hair.withAlpha(150)));
  }

  Path _clothShape() {
    return Path()
      ..moveTo(0.18 * s, 0.98 * s)
      ..lineTo(0.2 * s, 0.45 * s)
      ..quadraticBezierTo(0.22 * s, 0.13 * s, 0.5 * s, 0.12 * s)
      ..quadraticBezierTo(0.78 * s, 0.13 * s, 0.8 * s, 0.45 * s)
      ..lineTo(0.84 * s, 0.98 * s)
      ..close();
  }

  void _headwear(Canvas cv) {
    switch (c.headwear) {
      case Headwear.shmagh:
      case Headwear.ghutra:
        final opening = Path()..addOval(r(0.29, 0.35, 0.71, 0.86));
        final cloth =
            Path.combine(PathOperation.difference, _clothShape(), opening);
        cv.drawPath(cloth, fill(const Color(0xFFFAFAF7)));
        cv.save();
        cv.clipPath(cloth);
        if (c.headwear == Headwear.shmagh) {
          final red = stroke(const Color(0xFFC62828), 0.014);
          for (var k = -1.0; k < 2.0; k += 0.06) {
            cv.drawLine(p(k, 0), p(k + 1, 1), red);
            cv.drawLine(p(k + 1, 0), p(k, 1), red);
          }
        } else {
          final fold = stroke(const Color(0x22000000), 0.012);
          cv.drawLine(p(0.25, 0.5), p(0.2, 0.95), fold);
          cv.drawLine(p(0.75, 0.5), p(0.8, 0.95), fold);
          cv.drawLine(p(0.32, 0.25), p(0.28, 0.45), fold);
        }
        cv.restore();
        cv.drawPath(opening, stroke(const Color(0x33000000), 0.01));
        // العقال
        final agal = stroke(const Color(0xFF151515), 0.04);
        cv.drawArc(r(0.24, 0.17, 0.76, 0.42), pi, pi, false, agal);
        cv.drawArc(r(0.25, 0.23, 0.75, 0.45), pi * 1.05, pi * 0.9, false, agal);
        break;
      case Headwear.hijab:
        final opening = Path()..addOval(r(0.31, 0.34, 0.69, 0.82));
        final cloth =
            Path.combine(PathOperation.difference, _clothShape(), opening);
        final hijab = _shade(c.clothes, 0.12);
        cv.drawPath(cloth, fill(hijab));
        cv.save();
        cv.clipPath(cloth);
        final dot = fill(_shade(hijab, 0.18));
        for (var y = 0.15; y < 1.0; y += 0.09) {
          for (var x = 0.15; x < 0.9; x += 0.09) {
            cv.drawCircle(p(x + (y * 10).floor() % 2 * 0.045, y), 0.012 * s, dot);
          }
        }
        cv.restore();
        cv.drawPath(opening, stroke(const Color(0x44000000), 0.012));
        break;
      case Headwear.keffiyeh:
        // شعر
        final hair = Path()
          ..moveTo(0.27 * s, 0.45 * s)
          ..quadraticBezierTo(0.26 * s, 0.2 * s, 0.5 * s, 0.19 * s)
          ..quadraticBezierTo(0.74 * s, 0.2 * s, 0.73 * s, 0.45 * s)
          ..quadraticBezierTo(0.66 * s, 0.32 * s, 0.5 * s, 0.33 * s)
          ..quadraticBezierTo(0.36 * s, 0.32 * s, 0.27 * s, 0.45 * s)
          ..close();
        cv.drawPath(hair, fill(c.hair));
        // كوفية حوالين الرقبة
        final scarf = Path()
          ..moveTo(0.2 * s, 0.86 * s)
          ..quadraticBezierTo(0.5 * s, 0.76 * s, 0.8 * s, 0.86 * s)
          ..lineTo(0.84 * s, 1.0 * s)
          ..lineTo(0.16 * s, 1.0 * s)
          ..close();
        cv.drawPath(scarf, fill(const Color(0xFFF5F5F0)));
        cv.save();
        cv.clipPath(scarf);
        final black = stroke(const Color(0xFF1B1B1B), 0.012);
        for (var k = -1.0; k < 2.0; k += 0.05) {
          cv.drawLine(p(k, 0.7), p(k + 0.3, 1.0), black);
          cv.drawLine(p(k + 0.3, 0.7), p(k, 1.0), black);
        }
        cv.restore();
        break;
    }
  }

  void _eye(Canvas cv, double x, double y) {
    final dark = fill(const Color(0xFF2B1B12));
    switch (mood) {
      case Mood.neutral:
      case Mood.angry:
      case Mood.sad:
        final h = mood == Mood.angry ? 0.022 : 0.032;
        final dy = mood == Mood.sad ? 0.008 : 0.0;
        cv.drawOval(r(x - 0.022, y - h / 2 + dy, x + 0.022, y + h / 2 + dy), dark);
        cv.drawCircle(p(x - 0.007, y - 0.006 + dy), 0.006 * s, fill(Colors.white));
        break;
      case Mood.happy:
        cv.drawArc(r(x - 0.03, y - 0.02, x + 0.03, y + 0.03), pi, pi, false,
            stroke(const Color(0xFF2B1B12), 0.016));
        break;
      case Mood.laugh:
        final dir = x < 0.5 ? 1.0 : -1.0;
        final path = Path()
          ..moveTo((x - 0.025 * dir) * s, (y - 0.018) * s)
          ..lineTo((x + 0.02 * dir) * s, y * s)
          ..lineTo((x - 0.025 * dir) * s, (y + 0.018) * s);
        cv.drawPath(path, stroke(const Color(0xFF2B1B12), 0.016));
        break;
      case Mood.shocked:
        cv.drawCircle(p(x, y), 0.042 * s, fill(Colors.white));
        cv.drawCircle(p(x, y), 0.042 * s, stroke(const Color(0xFF2B1B12), 0.008));
        cv.drawCircle(p(x, y), 0.013 * s, dark);
        break;
    }
  }

  void _eyes(Canvas cv) {
    if (c.sunglasses && mood != Mood.shocked) return;
    _eye(cv, 0.41, 0.53);
    _eye(cv, 0.59, 0.53);
  }

  void _brows(Canvas cv) {
    final color = c.hair.computeLuminance() > 0.5
        ? const Color(0xFF9E9E9E)
        : const Color(0xFF2B1B12);
    final paint = stroke(color, 0.022);
    var inner = 0.47;
    var outer = 0.47;
    switch (mood) {
      case Mood.angry:
        inner = 0.49;
        outer = 0.45;
        break;
      case Mood.sad:
        inner = 0.45;
        outer = 0.49;
        break;
      case Mood.shocked:
        inner = 0.43;
        outer = 0.43;
        break;
      case Mood.happy:
      case Mood.laugh:
        inner = 0.46;
        outer = 0.455;
        break;
      case Mood.neutral:
        inner = 0.47;
        outer = 0.47;
        break;
    }
    cv.drawLine(p(0.36, outer), p(0.46, inner), paint);
    cv.drawLine(p(0.64, outer), p(0.54, inner), paint);
  }

  void _nose(Canvas cv) {
    final path = Path()
      ..moveTo(0.5 * s, 0.56 * s)
      ..quadraticBezierTo(0.47 * s, 0.62 * s, 0.5 * s, 0.63 * s)
      ..quadraticBezierTo(0.53 * s, 0.635 * s, 0.535 * s, 0.62 * s);
    cv.drawPath(path, stroke(_shade(c.skin, -0.2), 0.012));
  }

  void _mustache(Canvas cv) {
    final paint = fill(c.hair.computeLuminance() > 0.5
        ? const Color(0xFFD6D6D6)
        : c.hair);
    final path = Path()
      ..moveTo(0.5 * s, 0.655 * s)
      ..quadraticBezierTo(0.44 * s, 0.63 * s, 0.38 * s, 0.68 * s)
      ..quadraticBezierTo(0.44 * s, 0.672 * s, 0.5 * s, 0.68 * s)
      ..quadraticBezierTo(0.56 * s, 0.672 * s, 0.62 * s, 0.68 * s)
      ..quadraticBezierTo(0.56 * s, 0.63 * s, 0.5 * s, 0.655 * s)
      ..close();
    cv.drawPath(path, paint);
  }

  void _mouth(Canvas cv) {
    const lip = Color(0xFF7B2D26);
    switch (mood) {
      case Mood.neutral:
        cv.drawArc(r(0.44, 0.67, 0.56, 0.73), 0.15 * pi, 0.7 * pi, false,
            stroke(lip, 0.014));
        break;
      case Mood.happy:
        cv.drawArc(r(0.4, 0.64, 0.6, 0.75), 0.1 * pi, 0.8 * pi, false,
            stroke(lip, 0.018));
        break;
      case Mood.laugh:
        final path = Path()
          ..moveTo(0.4 * s, 0.69 * s)
          ..quadraticBezierTo(0.5 * s, 0.84 * s, 0.6 * s, 0.69 * s)
          ..close();
        cv.drawPath(path, fill(const Color(0xFF5A1414)));
        cv.drawRect(r(0.43, 0.69, 0.57, 0.71), fill(Colors.white));
        cv.drawOval(r(0.46, 0.74, 0.54, 0.78), fill(const Color(0xFFE57373)));
        break;
      case Mood.shocked:
        cv.drawOval(r(0.465, 0.68, 0.535, 0.77), fill(const Color(0xFF5A1414)));
        break;
      case Mood.angry:
        cv.drawRRect(
            RRect.fromRectAndRadius(r(0.42, 0.69, 0.58, 0.735), Radius.circular(0.01 * s)),
            fill(Colors.white));
        final teeth = stroke(const Color(0xFF7B7B7B), 0.006);
        for (final x in <double>[0.46, 0.5, 0.54]) {
          cv.drawLine(p(x, 0.69), p(x, 0.735), teeth);
        }
        cv.drawLine(p(0.42, 0.7125), p(0.58, 0.7125), teeth);
        break;
      case Mood.sad:
        cv.drawArc(r(0.43, 0.71, 0.57, 0.78), 1.15 * pi, 0.7 * pi, false,
            stroke(lip, 0.016));
        break;
    }
  }

  void _glasses(Canvas cv) {
    final paint = stroke(const Color(0xFF6D4C41), 0.012);
    cv.drawCircle(p(0.41, 0.53), 0.06 * s, paint);
    cv.drawCircle(p(0.59, 0.53), 0.06 * s, paint);
    cv.drawLine(p(0.47, 0.53), p(0.53, 0.53), paint);
  }

  void _sunglasses(Canvas cv) {
    final lens = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF424242), Color(0xFF050505)],
      ).createShader(r(0.32, 0.49, 0.68, 0.58));
    final dy = mood == Mood.shocked ? 0.06 : 0.0;
    cv.drawRRect(
        RRect.fromRectAndRadius(r(0.32, 0.49 + dy, 0.48, 0.575 + dy), Radius.circular(0.025 * s)),
        lens);
    cv.drawRRect(
        RRect.fromRectAndRadius(r(0.52, 0.49 + dy, 0.68, 0.575 + dy), Radius.circular(0.025 * s)),
        lens);
    cv.drawLine(p(0.48, 0.51 + dy), p(0.52, 0.51 + dy), stroke(const Color(0xFF111111), 0.014));
    cv.drawLine(p(0.35, 0.505 + dy), p(0.39, 0.505 + dy), stroke(const Color(0x66FFFFFF), 0.01));
  }

  void _extras(Canvas cv) {
    switch (mood) {
      case Mood.happy:
        final blush = fill(const Color(0x55FF5252));
        cv.drawOval(r(0.31, 0.6, 0.38, 0.64), blush);
        cv.drawOval(r(0.62, 0.6, 0.69, 0.64), blush);
        break;
      case Mood.laugh:
        final tear = fill(const Color(0xFF64B5F6));
        cv.drawCircle(p(0.35, 0.57), 0.018 * s, tear);
        cv.drawCircle(p(0.65, 0.57), 0.018 * s, tear);
        break;
      case Mood.shocked:
        final drop = Path()
          ..moveTo(0.78 * s, 0.3 * s)
          ..quadraticBezierTo(0.74 * s, 0.38 * s, 0.78 * s, 0.4 * s)
          ..quadraticBezierTo(0.82 * s, 0.38 * s, 0.78 * s, 0.3 * s)
          ..close();
        cv.drawPath(drop, fill(const Color(0xFF81D4FA)));
        break;
      case Mood.angry:
        final red = stroke(const Color(0xFFE53935), 0.03);
        cv.drawLine(p(0.78, 0.22), p(0.86, 0.3), red);
        cv.drawLine(p(0.86, 0.22), p(0.78, 0.3), red);
        cv.drawOval(r(0.3, 0.58, 0.39, 0.64), fill(const Color(0x66E53935)));
        cv.drawOval(r(0.61, 0.58, 0.7, 0.64), fill(const Color(0x66E53935)));
        break;
      case Mood.sad:
        cv.drawOval(r(0.6, 0.58, 0.625, 0.62), fill(const Color(0xFF64B5F6)));
        break;
      case Mood.neutral:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant AvatarPainter oldDelegate) =>
      oldDelegate.c != c || oldDelegate.mood != mood;
}
