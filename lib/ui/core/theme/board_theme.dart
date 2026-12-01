// أشكال الطاولة الخمسة.

import 'package:flutter/material.dart';

enum FrameStyle { mosaic, marble, leather, lacquer, infernal }

enum FieldStyle { wood, leather, velvet, obsidian }

enum CheckerStyle { classic, pearl, goldRim, insert }

class BoardTheme {
  final String name;
  final String subtitle;
  final FrameStyle frameStyle;

  /// تدرّج الإطار.
  final List<Color> frame;

  /// لون الزخرفة: صدف، عروق الرخام، الدرزات، أو الخيط الذهبي.
  final Color frameAccent;
  final FieldStyle fieldStyle;
  final List<Color> field;
  final Color fieldAccent;

  /// تدرّج المثلثات (من القاعدة للرأس).
  final List<Color> pointA;
  final List<Color> pointB;
  final Color pointEdge;
  final Color bar;
  final Color tray;
  final CheckerStyle checkerStyle;

  /// [لمعة، لون أساسي، طرف] لحجار الأبيض.
  final List<Color> light;

  /// [لمعة، لون أساسي، طرف] لحجار الأسود.
  final List<Color> dark;
  final Color rim;

  const BoardTheme({
    required this.name,
    required this.subtitle,
    required this.frameStyle,
    required this.frame,
    required this.frameAccent,
    required this.fieldStyle,
    required this.field,
    required this.fieldAccent,
    required this.pointA,
    required this.pointB,
    required this.pointEdge,
    required this.bar,
    required this.tray,
    required this.checkerStyle,
    required this.light,
    required this.dark,
    required this.rim,
  });

  Color get lightBase => light[1];
  Color get darkBase => dark[1];
}

const List<BoardTheme> boardThemes = <BoardTheme>[
  BoardTheme(
    name: 'شامي صدف',
    subtitle: 'خشب جوز مطعّم بالصدف',
    frameStyle: FrameStyle.mosaic,
    frame: [Color(0xFF5E3722), Color(0xFF341C10)],
    frameAccent: Color(0xFFF1EADB),
    fieldStyle: FieldStyle.wood,
    field: [Color(0xFFE6CC9F), Color(0xFFCFAE7A)],
    fieldAccent: Color(0x26000000),
    pointA: [Color(0xFF3E1F12), Color(0xFF6B3A22)],
    pointB: [
      Color(0xFFF7F2E8),
      Color(0xFFE4EFF1),
      Color(0xFFF3E7EF),
      Color(0xFFF7F2E8),
    ],
    pointEdge: Color(0xFF2E1A10),
    bar: Color(0xFF3B2114),
    tray: Color(0xFF2A160C),
    checkerStyle: CheckerStyle.pearl,
    light: [Color(0xFFFFFFFF), Color(0xFFEDE6D8), Color(0xFFB4A88F)],
    dark: [Color(0xFF6A4A3A), Color(0xFF2E1D14), Color(0xFF120A06)],
    rim: Color(0xFFD9C9A8),
  ),
  BoardTheme(
    name: 'رخام أبيض وجلد',
    subtitle: 'رخام أرابيسكاتو مع جلد كريمي',
    frameStyle: FrameStyle.marble,
    frame: [Color(0xFFF6F4F0), Color(0xFFDEDAD3)],
    frameAccent: Color(0xFF8C8782),
    fieldStyle: FieldStyle.leather,
    field: [Color(0xFFF0E4CD), Color(0xFFE2D0AF)],
    fieldAccent: Color(0xFFB0956E),
    pointA: [Color(0xFF4F3221), Color(0xFF7A5038)],
    pointB: [Color(0xFFCDAA78), Color(0xFFE9D1A8)],
    pointEdge: Color(0x55000000),
    bar: Color(0xFFD9D5CE),
    tray: Color(0xFFCCC7BF),
    checkerStyle: CheckerStyle.insert,
    light: [Color(0xFFF7E8CC), Color(0xFFDDBF8E), Color(0xFFA6855A)],
    dark: [Color(0xFF8A5F44), Color(0xFF4E3021), Color(0xFF26170E)],
    rim: Color(0xFFB0956E),
  ),
  BoardTheme(
    name: 'بورتورو أسود وذهب',
    subtitle: 'رخام أسود بعروق ذهبية',
    frameStyle: FrameStyle.marble,
    frame: [Color(0xFF23211F), Color(0xFF0C0B0A)],
    frameAccent: Color(0xFFC9A44C),
    fieldStyle: FieldStyle.leather,
    field: [Color(0xFF2C2926), Color(0xFF1B1917)],
    fieldAccent: Color(0xFFC9A44C),
    pointA: [Color(0xFFA9832F), Color(0xFFEBCB72)],
    pointB: [Color(0xFFE3DAC6), Color(0xFFFFF9EA)],
    pointEdge: Color(0xFF000000),
    bar: Color(0xFF151412),
    tray: Color(0xFF0A0908),
    checkerStyle: CheckerStyle.goldRim,
    light: [Color(0xFFFFFDF6), Color(0xFFEDE5D2), Color(0xFFB3A584)],
    dark: [Color(0xFF444444), Color(0xFF171717), Color(0xFF000000)],
    rim: Color(0xFFD4AF37),
  ),
  BoardTheme(
    name: 'جلد أخضر كلاسيكي',
    subtitle: 'جلد أخضر وأبيض مع درزات',
    frameStyle: FrameStyle.leather,
    frame: [Color(0xFF8E5D35), Color(0xFF5B391D)],
    frameAccent: Color(0xFFEAD5A8),
    fieldStyle: FieldStyle.leather,
    field: [Color(0xFF22603F), Color(0xFF16452D)],
    fieldAccent: Color(0xFFCFE3D6),
    pointA: [Color(0xFFE9E4D8), Color(0xFFFFFFFF)],
    pointB: [Color(0xFF6E1A1A), Color(0xFFA32E2E)],
    pointEdge: Color(0x66000000),
    bar: Color(0xFF5B391D),
    tray: Color(0xFF452A15),
    checkerStyle: CheckerStyle.classic,
    light: [Color(0xFFFFFFFF), Color(0xFFF0ECE2), Color(0xFFB2AB9C)],
    dark: [Color(0xFF505050), Color(0xFF1F1F1F), Color(0xFF050505)],
    rim: Color(0xFFEAD5A8),
  ),
  BoardTheme(
    name: 'ملكي كحلي وذهب',
    subtitle: 'مخمل كحلي مع إطار ماهوغني لامع',
    frameStyle: FrameStyle.lacquer,
    frame: [Color(0xFF66171A), Color(0xFF2A0708)],
    frameAccent: Color(0xFFD4AF37),
    fieldStyle: FieldStyle.velvet,
    field: [Color(0xFF233669), Color(0xFF0D1633)],
    fieldAccent: Color(0xFFD4AF37),
    pointA: [Color(0xFFA9832F), Color(0xFFF2D47C)],
    pointB: [Color(0xFFAEB7C4), Color(0xFFEDF1F7)],
    pointEdge: Color(0x66000000),
    bar: Color(0xFF2A0708),
    tray: Color(0xFF1B0405),
    checkerStyle: CheckerStyle.goldRim,
    light: [Color(0xFFFFFFFF), Color(0xFFE9E5EF), Color(0xFFA39DB0)],
    dark: [Color(0xFF9A3445), Color(0xFF5A1020), Color(0xFF26050D)],
    rim: Color(0xFFD4AF37),
  ),
];

/// طاولات الشيطان (ضد الكمبيوتر)، حسب الصعوبة.
const List<BoardTheme> infernalThemes = <BoardTheme>[
  BoardTheme(
    name: 'عرين العفريت',
    subtitle: 'خشب محروق وجمر خافت',
    frameStyle: FrameStyle.infernal,
    frame: [Color(0xFF1A0F0A), Color(0xFF070403)],
    frameAccent: Color(0xFFC75B12),
    fieldStyle: FieldStyle.obsidian,
    field: [Color(0xFF1C1410), Color(0xFF0C0907)],
    fieldAccent: Color(0xFFA34A10),
    pointA: [Color(0xFF2E0E04), Color(0xFF6E2A0A)],
    pointB: [Color(0xFF1E1B19), Color(0xFF4A443F)],
    pointEdge: Color(0xFF000000),
    bar: Color(0xFF070403),
    tray: Color(0xFF050302),
    checkerStyle: CheckerStyle.goldRim,
    light: [Color(0xFFE8DCC0), Color(0xFFBFAF8E), Color(0xFF6E604A)],
    dark: [Color(0xFF3A2418), Color(0xFF140A06), Color(0xFF000000)],
    rim: Color(0xFFC75B12),
  ),
  BoardTheme(
    name: 'جمر المارد',
    subtitle: 'دم ناشف وحمم',
    frameStyle: FrameStyle.infernal,
    frame: [Color(0xFF1A0808), Color(0xFF060202)],
    frameAccent: Color(0xFFB3200E),
    fieldStyle: FieldStyle.obsidian,
    field: [Color(0xFF1A0C0C), Color(0xFF0A0404)],
    fieldAccent: Color(0xFF8E1010),
    pointA: [Color(0xFF2A0606), Color(0xFF5E0B0B)],
    pointB: [Color(0xFF1E1B19), Color(0xFF4A443F)],
    pointEdge: Color(0xFF000000),
    bar: Color(0xFF060202),
    tray: Color(0xFF040101),
    checkerStyle: CheckerStyle.goldRim,
    light: [Color(0xFFE3D6BA), Color(0xFFB8A787), Color(0xFF685A44)],
    dark: [Color(0xFF40100E), Color(0xFF150404), Color(0xFF000000)],
    rim: Color(0xFFB3200E),
  ),
  BoardTheme(
    name: 'عرش العتمة',
    subtitle: 'عتمة وجماجم',
    frameStyle: FrameStyle.infernal,
    frame: [Color(0xFF0E080B), Color(0xFF020102)],
    frameAccent: Color(0xFF8E0000),
    fieldStyle: FieldStyle.obsidian,
    field: [Color(0xFF120709), Color(0xFF050203)],
    fieldAccent: Color(0xFF6E0012),
    pointA: [Color(0xFF1E0303), Color(0xFF4A0606)],
    pointB: [Color(0xFF191617), Color(0xFF3E393B)],
    pointEdge: Color(0xFF000000),
    bar: Color(0xFF020102),
    tray: Color(0xFF010001),
    checkerStyle: CheckerStyle.goldRim,
    light: [Color(0xFFD9CCB0), Color(0xFFA89A80), Color(0xFF5A4E3E)],
    dark: [Color(0xFF2A0A10), Color(0xFF0A0204), Color(0xFF000000)],
    rim: Color(0xFF8E0000),
  ),
];
