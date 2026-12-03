// ذيل فقاعة الكلام.

import 'package:material_ui/material_ui.dart';

/// مثلث صغير بيدل على الشخصية اللي عم تحكي.
class TailPainter extends CustomPainter {
  final Color border;
  final Color fill;

  TailPainter(this.border, this.fill);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height * 0.2)
      ..lineTo(size.width, size.height * 0.5)
      ..lineTo(0, size.height * 0.8)
      ..close();
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = border);
  }

  @override
  bool shouldRepaint(covariant TailPainter oldDelegate) => false;
}
