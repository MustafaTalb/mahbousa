// ستايل شاشات القوائم (رعب): ألوان، خطوط، وخلفية.

import 'package:material_ui/material_ui.dart';

class MenuColors {
  MenuColors._();

  static const Color bg = Color(0xFF000000);
  static const Color blood = Color(0xFFD7261E);
  static const Color ember = Color(0xFFFF3B2F);
  static const Color bone = Color(0xFFEFE6D4);
  static const Color ash = Color(0xFFBCAE94);
  static const Color dim = Color(0xFF9C917A);
  static const Color gold = Color(0xFFFFD23A);
  static const Color card = Color(0xFF120708);
  static const Color cardEdge = Color(0xFF3A2A22);
}

class MenuText {
  MenuText._();

  static const String title = 'ArefRuqaa';
  static const String body = 'Amiri';

  /// خطوط العناوين والأزرار بلا حروف لاتينية (tool/make_arabic_fonts.py): الحروف الإنجليزية
  /// بتروح لخط مطبعة قديمة (IM Fell English)، والعربي بيضل بقياساته متل ما كان.
  static const String itemArabic = 'AmiriArabic';
  static const String latin = 'IMFell';

  /// اسم اللعبة: بالإنجليزي بخط قوطي دراماتيكي (New Rocker)، والعربي بيضل بالرقعة.
  static const String logoLatin = 'NewRocker';

  static TextStyle logoStyle(double size) =>
      titleStyle(size).copyWith(fontFamilyFallback: const [logoLatin]);

  static TextStyle titleStyle(double size) => TextStyle(
        fontFamily: title,
        fontFamilyFallback: const [latin],
        fontSize: size,
        height: 1.15,
        color: MenuColors.blood,
        shadows: const [
          Shadow(color: Color(0x8CFF2814), blurRadius: 18),
          Shadow(color: Colors.black, offset: Offset(0, 2)),
        ],
      );

  static TextStyle item(double size, {Color color = MenuColors.bone}) => TextStyle(
        fontFamily: itemArabic,
        fontFamilyFallback: const [latin],
        fontWeight: FontWeight.w700,
        fontSize: size,
        height: 1.2,
        color: color,
      );

  static TextStyle small({Color color = MenuColors.dim, double size = 15}) =>
      TextStyle(fontFamily: body, fontSize: size, height: 1.3, color: color);
}

/// خلفية الشاشات الفرعية: سواد مع وهج أحمر خفيف من تحت.
const BoxDecoration menuBackdrop = BoxDecoration(
  gradient: RadialGradient(
    center: Alignment(0, 1.4),
    radius: 1.3,
    colors: [Color(0xFF3A0D0A), Color(0xFF0A0203), Colors.black],
    stops: [0, 0.55, 1],
  ),
);
