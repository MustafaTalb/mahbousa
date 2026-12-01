// رجفة ضو الشموع فوق طاولة الشيطان.

import 'dart:math';

import 'package:flutter/material.dart';

/// عتمة على أطراف الطاولة بترجف متل ضو الشموع (ضد الكمبيوتر بس).
class CandleFlicker extends StatefulWidget {
  const CandleFlicker({super.key});

  @override
  State<CandleFlicker> createState() => CandleFlickerState();
}

class CandleFlickerState extends State<CandleFlicker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2400))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final v = _c.value * 2 * pi;
        // جيبين بسرعات مختلفة = رجفة مش منتظمة، بين 0.25 و 0.4
        final a = 0.325 + 0.05 * sin(v * 3) + 0.025 * sin(v * 7 + 1.3);
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              radius: 0.95,
              colors: [
                const Color(0x00000000),
                const Color(0x00000000),
                Colors.black.withValues(alpha: a),
              ],
              stops: const [0, 0.55, 1],
            ),
          ),
        );
      },
    );
  }
}
