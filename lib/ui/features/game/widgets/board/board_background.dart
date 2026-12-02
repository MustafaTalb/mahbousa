// خلفية الطاولة: صورة جاهزة إذا الشكل إله صورة، وإلا الرسم بالكود.

import 'package:flutter/material.dart';

import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_background_painter.dart';

class BoardBackground extends StatelessWidget {
  final BoardTheme theme;
  final Size size;

  const BoardBackground({super.key, required this.theme, required this.size});

  @override
  Widget build(BuildContext context) {
    final painted = CustomPaint(size: size, painter: BoardBackgroundPainter(theme));
    final asset = theme.imageFor(size);
    if (asset == null) return RepaintBoundary(child: painted);
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size.height * 0.04),
        child: Image.asset(
          asset,
          width: size.width,
          height: size.height,
          // الصورة مبنية على نفس هندسة الطاولة: تمدّد بسيط بيخلي الخانات بمكانها.
          fit: BoxFit.fill,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
          errorBuilder: (context, error, stack) => painted,
        ),
      ),
    );
  }
}
