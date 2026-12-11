// خلفية الطاولة: صورة جاهزة إذا الشكل إله صورة، وإلا الرسم بالكود.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_background_painter.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_geometry.dart';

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
          // إذا صورة الساكن ما تحمّلت: الطاولة الشامية، مش الرسم القديم.
          errorBuilder: (context, error, stack) {
            final fallback = boardThemes.first.imageFor(size);
            if (fallback == null || fallback == asset) return painted;
            return Image.asset(
              fallback,
              width: size.width,
              height: size.height,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
              errorBuilder: (context, error, stack) => painted,
            );
          },
        ),
      ),
    );
  }
}

/// تقدير حجم الطاولة من حجم الشاشة (ناقص لوحة الشخصيات والهوامش)، لنحمّل الصورة الصح مسبقاً.
Size estimatedBoardSize(Size screen) {
  final w = screen.width - sidePanelWidth(screen) - 24;
  final h = min(screen.height, w / kMinBoardAspect);
  return Size(min(w, h * kMaxBoardAspect), h);
}

/// صور الطاولات والحجار بتنحمّل من الشاشة الرئيسية: أول ما ينفتح الشوط بتكون جاهزة (بلا رمشة).
Future<void> precacheBoardImages(BuildContext context, Size screen) async {
  final board = estimatedBoardSize(screen);
  for (final t in allThemes) {
    for (final asset in <String?>[
      t.imageFor(board),
      t.checkerAsset(light: true),
      t.checkerAsset(light: false)
    ]) {
      if (asset == null || !context.mounted) continue;
      try {
        await precacheImage(AssetImage(asset), context, onError: (e, s) {});
      } catch (_) {}
    }
  }
}

/// صورة طاولة الشوط وحجارها: بتنحمّل من الشاشة اللي قبل الشوط، فبتطلع دغري لما يبلش.
void precacheTheme(BuildContext context, BoardTheme theme) {
  final board = estimatedBoardSize(MediaQuery.sizeOf(context));
  for (final asset in <String?>[
    theme.imageFor(board),
    theme.checkerAsset(light: true),
    theme.checkerAsset(light: false),
    theme.backdrop,
  ]) {
    if (asset != null) precacheImage(AssetImage(asset), context, onError: (e, s) {});
  }
}
