import 'package:flutter/material.dart';

class DieFace extends StatelessWidget {
  final int value;
  final bool dark;
  final bool used;
  final double size;

  const DieFace({
    super.key,
    required this.value,
    this.dark = false,
    this.used = false,
    this.size = 34,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: used ? 0.3 : 1,
      child: CustomPaint(
        size: Size(size, size),
        painter: _DiePainter(value, dark),
      ),
    );
  }
}

class _DiePainter extends CustomPainter {
  final int value;
  final bool dark;

  _DiePainter(this.value, this.dark);

  static const Map<int, List<List<double>>> _pips = {
    1: [
      [0.5, 0.5]
    ],
    2: [
      [0.27, 0.27],
      [0.73, 0.73]
    ],
    3: [
      [0.27, 0.27],
      [0.5, 0.5],
      [0.73, 0.73]
    ],
    4: [
      [0.27, 0.27],
      [0.73, 0.27],
      [0.27, 0.73],
      [0.73, 0.73]
    ],
    5: [
      [0.27, 0.27],
      [0.73, 0.27],
      [0.5, 0.5],
      [0.27, 0.73],
      [0.73, 0.73]
    ],
    6: [
      [0.27, 0.25],
      [0.73, 0.25],
      [0.27, 0.5],
      [0.73, 0.5],
      [0.27, 0.75],
      [0.73, 0.75]
    ],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(size.width * 0.18));
    canvas.drawRRect(
        rr,
        Paint()
          ..color = dark ? const Color(0xFF2B2B2B) : const Color(0xFFFAF7F0));
    canvas.drawRRect(
        rr,
        Paint()
          ..color = const Color(0xFF8D6E63)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
    final pipPaint = Paint()
      ..color = dark ? const Color(0xFFFAF7F0) : const Color(0xFF8D2B1F);
    for (final p in _pips[value] ?? const <List<double>>[]) {
      canvas.drawCircle(Offset(p[0] * size.width, p[1] * size.height),
          size.width * 0.09, pipPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DiePainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.dark != dark;
}
