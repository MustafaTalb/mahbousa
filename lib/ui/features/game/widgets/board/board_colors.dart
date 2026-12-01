// أداة ألوان للرسم.

import 'package:flutter/material.dart';

/// نفس اللون أفتح ([amount] موجب) أو أغمق (سالب).
Color shadeColor(Color c, double amount) {
  final hsl = HSLColor.fromColor(c);
  return hsl
      .withLightness((hsl.lightness + amount).clamp(0.0, 1.0).toDouble())
      .toColor();
}
