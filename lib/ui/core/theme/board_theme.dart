// أشكال الطاولة الخمسة.

import 'package:material_ui/material_ui.dart';
import 'package:mahbousa/domain/i18n/lang.dart';

enum FrameStyle { mosaic, marble, leather, lacquer, infernal }

enum FieldStyle { wood, leather, velvet, obsidian }

enum CheckerStyle { classic, pearl, goldRim, insert, mosaic }

class BoardTheme {
  /// الاسم العربي هو المفتاح (الحفظ والقصة بيدوروا فيه).
  final String name;
  final String subtitle;
  final String nameEn;
  final String subtitleEn;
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

  /// صورة جاهزة للطاولة بدل الرسم (`assets/boards/<image>_wide.webp` و `_tall.webp`، tool/make_board.py).
  final String? image;

  /// صور جاهزة للحجار بدل الرسم (`assets/boards/<checkers>_checker_light.webp` و `_dark.webp`، tool/make_checkers.py).
  final String? checkers;

  /// الأرض اللي الطاولة محطوطة عليها، بتعبّي الشاشة ورا الطاولة واللوحة
  /// (`assets/backdrops/<image>.webp`، tool/backdrop_art.json)، بس للطاولات المصوّرة.
  String? get backdrop => image == null ? null : 'assets/backdrops/$image.webp';

  const BoardTheme({
    required this.name,
    required this.subtitle,
    required this.nameEn,
    required this.subtitleEn,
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
    this.image,
    this.checkers,
  });

  String? checkerAsset({required bool light}) => checkers == null
      ? null
      : 'assets/boards/${checkers}_checker_${light ? 'light' : 'dark'}.webp';

  String label(Lang l) => l.t(name, nameEn);
  String sub(Lang l) => l.t(subtitle, subtitleEn);

  /// الصورة الأقرب لنسبة الطاولة: عريضة للجوال (~1.62)، أطول للتابلت (~1.33).
  String? imageFor(Size size) => image == null
      ? null
      : 'assets/boards/${image}_${size.aspectRatio < 1.47 ? 'tall' : 'wide'}.webp';

  Color get lightBase => light[1];
  Color get darkBase => dark[1];
}

const List<BoardTheme> boardThemes = <BoardTheme>[
  BoardTheme(
    name: 'شامي صدف',
    subtitle: 'خشب جوز مطعّم بالصدف',
    nameEn: 'Damascene Mother-of-Pearl',
    subtitleEn: 'Walnut inlaid with mother-of-pearl',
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
    checkerStyle: CheckerStyle.mosaic,
    light: [Color(0xFFFFFBF2), Color(0xFFEFE3CC), Color(0xFFA88F6A)],
    dark: [Color(0xFF5C4434), Color(0xFF261911), Color(0xFF0A0604)],
    rim: Color(0xFFD8B46E),
    image: 'shami',
    checkers: 'shami',
  ),
  BoardTheme(
    name: 'رخام أبيض وجلد',
    subtitle: 'رخام أرابيسكاتو مع جلد كريمي',
    nameEn: 'White Marble & Leather',
    subtitleEn: 'Arabescato marble with cream leather',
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
    nameEn: 'Portoro Black & Gold',
    subtitleEn: 'Black marble with golden veins',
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
    nameEn: 'Classic Green Leather',
    subtitleEn: 'Green and white leather with stitching',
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
    nameEn: 'Royal Navy & Gold',
    subtitleEn: 'Navy velvet with a glossy mahogany frame',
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

/// طاولة الشيطان (ضد الكمبيوتر).
const List<BoardTheme> infernalThemes = <BoardTheme>[
  BoardTheme(
    name: 'عرش العتمة',
    subtitle: 'عتمة وجماجم',
    nameEn: 'Throne of Darkness',
    subtitleEn: 'Darkness and skulls',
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
    image: 'shaitan',
    checkers: 'shaitan',
  ),
];

/// طاولات سكان البيت (وضع القصة): كل فصل على طاولة ساكنه، وبتنفتح بين لاعبين بعد ما تربحه
/// (`tool/make_board_sources.py` + `tool/make_board.py` + `tool/make_checkers.py`).
const List<BoardTheme> villainThemes = <BoardTheme>[
  BoardTheme(
    name: 'ديوان الخيال',
    subtitle: 'جوز عتيق وصدف شاحب',
    nameEn: "The Shade's Diwan",
    subtitleEn: 'Old walnut and pale mother-of-pearl',
    frameStyle: FrameStyle.mosaic,
    frame: [Color(0xFF4A3426), Color(0xFF241810)],
    frameAccent: Color(0xFFC9D6DC),
    fieldStyle: FieldStyle.wood,
    field: [Color(0xFF3A2A20), Color(0xFF241A14)],
    fieldAccent: Color(0x26000000),
    pointA: [Color(0xFF2A1C14), Color(0xFF4A3426)],
    pointB: [Color(0xFFB8C6CC), Color(0xFFE4EEF1)],
    pointEdge: Color(0xFFC9D6DC),
    bar: Color(0xFF2E2018),
    tray: Color(0xFF1E140E),
    checkerStyle: CheckerStyle.pearl,
    light: [Color(0xFFF4F8FA), Color(0xFFD6E0E4), Color(0xFF8E9CA2)],
    dark: [Color(0xFF5A4232), Color(0xFF2E2018), Color(0xFF100A06)],
    rim: Color(0xFFC9D6DC),
    image: 'khayal',
    checkers: 'khayal',
  ),
  BoardTheme(
    name: 'مطبخ الغولة',
    subtitle: 'نحاس محروق وخشب تقطيع',
    nameEn: "The Ghoula's Kitchen",
    subtitleEn: 'Burnt copper and chopping wood',
    frameStyle: FrameStyle.leather,
    frame: [Color(0xFF7A4326), Color(0xFF3A1E10)],
    frameAccent: Color(0xFFD08A50),
    fieldStyle: FieldStyle.wood,
    field: [Color(0xFF5A3E28), Color(0xFF3A2818)],
    fieldAccent: Color(0x33000000),
    pointA: [Color(0xFF3A1E10), Color(0xFF7A4326)],
    pointB: [Color(0xFFCDB894), Color(0xFFE8D8B8)],
    pointEdge: Color(0xFFD08A50),
    bar: Color(0xFF3A1E10),
    tray: Color(0xFF26140A),
    checkerStyle: CheckerStyle.classic,
    light: [Color(0xFFF6EEDC), Color(0xFFE0D2B4), Color(0xFF9C8C6C)],
    dark: [Color(0xFF8A5030), Color(0xFF4E2814), Color(0xFF1E0E06)],
    rim: Color(0xFFD08A50),
    image: 'ghoula',
    checkers: 'ghoula',
  ),
  BoardTheme(
    name: 'قبو الشموع',
    subtitle: 'حجر أسود وشمع وذهب',
    nameEn: 'Cellar of Candles',
    subtitleEn: 'Black stone, wax and gold',
    frameStyle: FrameStyle.marble,
    frame: [Color(0xFF242220), Color(0xFF0C0B0A)],
    frameAccent: Color(0xFFC9A44C),
    fieldStyle: FieldStyle.obsidian,
    field: [Color(0xFF1E1C1A), Color(0xFF0E0D0C)],
    fieldAccent: Color(0xFFC9A44C),
    pointA: [Color(0xFF151413), Color(0xFF2E2B28)],
    pointB: [Color(0xFFE0D2B0), Color(0xFFF8F0DC)],
    pointEdge: Color(0xFFC9A44C),
    bar: Color(0xFF121110),
    tray: Color(0xFF080807),
    checkerStyle: CheckerStyle.goldRim,
    light: [Color(0xFFFFFBEE), Color(0xFFEDE2C6), Color(0xFFB0A280)],
    dark: [Color(0xFF444140), Color(0xFF171615), Color(0xFF000000)],
    rim: Color(0xFFD4AF37),
    image: 'shumu',
    checkers: 'shumu',
  ),
  BoardTheme(
    name: 'سطح المارد',
    subtitle: 'لازورد وفضة النجوم',
    nameEn: "The Marid's Roof",
    subtitleEn: 'Lapis lazuli and star silver',
    frameStyle: FrameStyle.lacquer,
    frame: [Color(0xFF1E3470), Color(0xFF0A1434)],
    frameAccent: Color(0xFFD8DEE8),
    fieldStyle: FieldStyle.velvet,
    field: [Color(0xFF14224A), Color(0xFF080E24)],
    fieldAccent: Color(0xFFD8DEE8),
    pointA: [Color(0xFF14286A), Color(0xFF2E4A9A)],
    pointB: [Color(0xFFAEB7C4), Color(0xFFEDF1F7)],
    pointEdge: Color(0xFFD8DEE8),
    bar: Color(0xFF0A1434),
    tray: Color(0xFF060C22),
    checkerStyle: CheckerStyle.goldRim,
    light: [Color(0xFFFFFFFF), Color(0xFFDDE2EA), Color(0xFF8E96A4)],
    dark: [Color(0xFF3A5AA8), Color(0xFF16286A), Color(0xFF060C28)],
    rim: Color(0xFFD8DEE8),
    image: 'mared',
    checkers: 'mared',
  ),
  BoardTheme(
    name: 'غرفة الساعة',
    subtitle: 'نحاس أصفر وماهوغني',
    nameEn: 'The Clock Room',
    subtitleEn: 'Brass and mahogany',
    frameStyle: FrameStyle.lacquer,
    frame: [Color(0xFF5A2418), Color(0xFF2A0E08)],
    frameAccent: Color(0xFFD0A850),
    fieldStyle: FieldStyle.wood,
    field: [Color(0xFF4A2016), Color(0xFF2A100A)],
    fieldAccent: Color(0x33000000),
    pointA: [Color(0xFF3A140C), Color(0xFF6A2A1A)],
    pointB: [Color(0xFFB08A3A), Color(0xFFE6C878)],
    pointEdge: Color(0xFFD0A850),
    bar: Color(0xFF2A0E08),
    tray: Color(0xFF1C0804),
    checkerStyle: CheckerStyle.goldRim,
    light: [Color(0xFFFFF0C0), Color(0xFFDDB860), Color(0xFF8E6E28)],
    dark: [Color(0xFF7A3424), Color(0xFF441810), Color(0xFF1C0804)],
    rim: Color(0xFFD0A850),
    image: 'abulwaqt',
    checkers: 'abulwaqt',
  ),
  BoardTheme(
    name: 'حديقة النبّاش',
    subtitle: 'تراب وخشب وحديد صدي',
    nameEn: "The Gravedigger's Garden",
    subtitleEn: 'Soil, wood and rusted iron',
    frameStyle: FrameStyle.lacquer,
    frame: [Color(0xFF3A2C20), Color(0xFF1A130C)],
    frameAccent: Color(0xFF8A5A32),
    fieldStyle: FieldStyle.velvet,
    field: [Color(0xFF2E2A1E), Color(0xFF17140D)],
    fieldAccent: Color(0xFF8A5A32),
    pointA: [Color(0xFF2A221A), Color(0xFF3E3226)],
    pointB: [Color(0xFFB8AA8C), Color(0xFFD6C8A8)],
    pointEdge: Color(0xFF8A5A32),
    bar: Color(0xFF15100A),
    tray: Color(0xFF0E0A06),
    checkerStyle: CheckerStyle.goldRim,
    light: [Color(0xFFE6DCC6), Color(0xFFC8BCA2), Color(0xFF8A7E66)],
    dark: [Color(0xFF5A4636), Color(0xFF3A2C20), Color(0xFF1A120A)],
    rim: Color(0xFF8A5A32),
    image: 'nabbash',
    checkers: 'nabbash',
  ),
  BoardTheme(
    name: 'عرش العناكب',
    subtitle: 'خشب أسود وخيوط فضة',
    nameEn: 'Throne of Spiders',
    subtitleEn: 'Black wood and silver threads',
    frameStyle: FrameStyle.infernal,
    frame: [Color(0xFF3A0A0C), Color(0xFF160304)],
    frameAccent: Color(0xFF5A5A5E),
    fieldStyle: FieldStyle.wood,
    field: [Color(0xFF2E0A0C), Color(0xFF160405)],
    fieldAccent: Color(0x33000000),
    pointA: [Color(0xFF151517), Color(0xFF34343A)],
    pointB: [Color(0xFFB8B0A4), Color(0xFFDCD4C8)],
    pointEdge: Color(0xFF000000),
    bar: Color(0xFF160304),
    tray: Color(0xFF0C0202),
    checkerStyle: CheckerStyle.classic,
    light: [Color(0xFFEDE6DA), Color(0xFFC8BEB0), Color(0xFF7A7064)],
    dark: [Color(0xFF4A4A50), Color(0xFF1C1C20), Color(0xFF000000)],
    rim: Color(0xFF5A5A5E),
    image: 'ankabut',
    checkers: 'ankabut',
  ),
];

/// كل الأشكال (للبحث بالاسم وللتحميل المسبق).
const List<BoardTheme> allThemes = <BoardTheme>[
  ...boardThemes,
  ...villainThemes,
  ...infernalThemes
];

/// أشكال شاشة الاختيار (بين لاعبين): الخمسة الكلاسيكية، وبعدها طاولات السكان (بتنفتح بالقصة).
const List<BoardTheme> pickerThemes = <BoardTheme>[...boardThemes, ...villainThemes];

/// الشكل من اسمه (الحفظ والقصة)، وإذا ما لقيناه: طاولة الشيطان.
BoardTheme themeByName(String name) =>
    allThemes.firstWhere((t) => t.name == name, orElse: () => infernalThemes.first);
