// الشخصيات: بيانات بس (الصور مرسومة مسبقًا بـ assets/avatars).

/// تعابير الوجه (صورة لكل تعبير).
enum Mood { neutral, happy, laugh, shocked, angry, sad }

class Character {
  final String id;
  final String name;
  final String desc;

  /// لون البشرة والخلفية، ARGB (الواجهة بتحوّلهم لـ Color).
  final int skin;
  final int bg;

  /// 0 = إنسان، 3 = شيطان العتمة (الخصم الوحيد ضد الكمبيوتر).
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

/// خصم الكمبيوتر: شخصية وحدة وصعوبة وحدة (الأصعب).
const Character shaitan = Character(
    id: 'shaitan', name: 'شيطان العتمة', desc: 'ما حدا بيهرب منه', skin: 0xFF3B0D10, bg: 0xFF0A0204, demon: 3);

const List<Character> demons = <Character>[shaitan];

/// شخصية من الـ id (الحفظ القديم فيه العفريت والمارد: صاروا شيطان العتمة).
Character characterById(String id) => switch (id) {
      'imp' || 'marid' => shaitan,
      _ => <Character>[...characters, ...demons].firstWhere((c) => c.id == id),
    };
