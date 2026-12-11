// ذيل فقاعة الكلام.

import 'package:material_ui/material_ui.dart';

/// مثلث صغير بيدل على الشخصية اللي عم تحكي.
class TailPainter extends CustomPainter {
  final Color border;
  final Color fill;

  TailPainter(this.border, this.fill);

  @override
  void paint(Canvas canvas, Size size) {
    // التعبئة بتغطي حافة الفقاعة عند الذيل، والخط بس عالضلعين الطالعين
    final path = Path()
      ..moveTo(-2, size.height * 0.15)
      ..lineTo(size.width, size.height * 0.5)
      ..lineTo(-2, size.height * 0.85)
      ..close();
    final edge = Path()
      ..moveTo(0, size.height * 0.15)
      ..lineTo(size.width, size.height * 0.5)
      ..lineTo(0, size.height * 0.85);
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
        edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = border);
  }

  @override
  bool shouldRepaint(covariant TailPainter oldDelegate) => false;
}
