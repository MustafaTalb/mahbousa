// الشخصيات: بيانات بس (الصور مرسومة مسبقًا بـ assets/avatars).

import 'package:mahbousa/domain/game/ai.dart';

/// تعابير الوجه (صورة لكل تعبير).
enum Mood { neutral, happy, laugh, shocked, angry, sad }

class Character {
  final String id;
  final String name;
  final String desc;

  /// لون البشرة والخلفية، ARGB (الواجهة بتحوّلهم لـ Color).
  final int skin;
  final int bg;

  /// 0 = إنسان، 1 عفريت، 2 مارد، 3 شيطان العتمة.
  final int demon;

  const Character({
    required this.id,
    required this.name,
    required this.desc,
    required this.skin,
    required this.bg,
    this.demon = 0,
  });

  bool get isDemon => demon > 0;
}

const List<Character> characters = <Character>[
  Character(id: 'hajji', name: 'الحجّي أبو صالح', desc: 'شماغ أحمر وعقال، خبرة سنين', skin: 0xFFC99068, bg: 0xFF2E5E4E),
  Character(id: 'fahad', name: 'أبو فهد', desc: 'غترة بيضا ونظارة سودا، ما بيرحم', skin: 0xFFB57A52, bg: 0xFF3E3260),
  Character(id: 'nimer', name: 'نمر', desc: 'شب حماسي بكاب وكوفية', skin: 0xFFD7A57E, bg: 0xFF7A2E22),
  Character(id: 'umabed', name: 'أم العبد', desc: 'ستّ الكل، ما بتنغلب', skin: 0xFFD9A983, bg: 0xFF6B4F26),
];

const List<Character> demons = <Character>[
  Character(id: 'imp', name: 'العفريت', desc: 'مشاغب وبيحب المقالب', skin: 0xFFC0512F, bg: 0xFF3A1A08, demon: 1),
  Character(id: 'marid', name: 'المارد', desc: 'أحمر وعيونه مولّعة', skin: 0xFF9E1B1B, bg: 0xFF2A0505, demon: 2),
  Character(id: 'shaitan', name: 'شيطان العتمة', desc: 'ما حدا بيهرب منه', skin: 0xFF3B0D10, bg: 0xFF0A0204, demon: 3),
];

/// الشيطان حسب صعوبة الكمبيوتر.
Character demonFor(AiLevel level) => switch (level) {
      AiLevel.easy => demons[0],
      AiLevel.medium => demons[1],
      AiLevel.hard => demons[2],
    };
