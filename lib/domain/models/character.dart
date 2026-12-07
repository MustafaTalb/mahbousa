// الشخصيات: بيانات بس (الصور مرسومة مسبقًا بـ assets/avatars).

import 'package:mahbousa/domain/i18n/lang.dart';

/// تعابير الوجه (صورة لكل تعبير).
enum Mood { neutral, happy, laugh, shocked, angry, sad }

class Character {
  final String id;
  final Txt name;
  final Txt desc;

  /// لون البشرة والخلفية، ARGB (الواجهة بتحوّلهم لـ Color).
  final int skin;
  final int bg;

  /// 0 = إنسان، 1 = ساكن من سكان البيت (القصة)، 3 = شيطان العتمة (الخصم ضد الكمبيوتر).
  final int demon;

  /// إلها صوت ضحكة (`laugh_<id>`).
  final bool laughs;

  const Character({
    required this.id,
    required this.name,
    required this.desc,
    required this.skin,
    required this.bg,
    this.demon = 0,
    this.laughs = false,
  });

  bool get isDemon => demon > 0;

  /// بنت: اللي بيحكوا معها بيحكوا بصيغة المؤنث.
  bool get female => const <String>{'yasmin', 'ghoula', 'ankabut'}.contains(id);
}

const List<Character> characters = <Character>[
  Character(
      id: 'hajji',
      name: Txt('الحجّي أبو صالح', 'Hajji Abu Saleh'),
      desc: Txt('شماغ أحمر وعقال، خبرة سنين', 'Red shemagh and agal, years of know-how'),
      skin: 0xFFC99068,
      bg: 0xFF2E5E4E),
  Character(
      id: 'fahad',
      name: Txt('أبو فهد', 'Abu Fahad'),
      desc: Txt('غترة بيضا ونظارة سودا، ما بيرحم', 'White ghutra, dark glasses, no mercy'),
      skin: 0xFFB57A52,
      bg: 0xFF3E3260),
  Character(
      id: 'nimer',
      name: Txt('نمر', 'Nimer'),
      desc: Txt('شب حماسي بكاب وكوفية', 'A fired-up kid in a cap and keffiyeh'),
      skin: 0xFFD7A57E,
      bg: 0xFF7A2E22),
  Character(
      id: 'yasmin',
      name: Txt('ياسمين', 'Yasmin'),
      desc: Txt('صبية شامية، حلوة وذكية', 'A Damascene girl, sweet and sharp'),
      skin: 0xFFE2B48F,
      bg: 0xFF5A2A3A),
];

/// خصم المباراة السريعة (ضد الكمبيوتر، كلاسيك): روبوت لعّيب.
const Character robot = Character(
    id: 'robot',
    name: Txt('روبو', 'Robo'),
    desc: Txt('روبوت لعّيب، ما بيغلط... تقريبًا', 'A gaming robot. Never makes mistakes... almost'),
    skin: 0xFF6FA8B8,
    bg: 0xFF14232A);

/// البوس الأخير بالقصة (سري لحتى توصله).
const Character shaitan = Character(
    id: 'shaitan',
    name: Txt('شيطان العتمة', 'The Demon of Darkness'),
    desc: Txt('ما حدا بيهرب منه', 'No one escapes him'),
    skin: 0xFF3B0D10,
    bg: 0xFF0A0204,
    demon: 3,
    laughs: true);

const List<Character> demons = <Character>[shaitan];

/// خصوم الكمبيوتر خارج القصة.
const List<Character> computerPlayers = <Character>[robot];

/// سكان البيت (وضع القصة)، بالترتيب.
const List<Character> villains = <Character>[
  Character(
      id: 'khayal',
      name: Txt('الخيال', 'The Shade'),
      desc: Txt('لاعب قديم ما فلّ من الديوان', 'An old player who never left the diwan'),
      skin: 0xFF8FA3A8,
      bg: 0xFF141C20,
      demon: 1),
  Character(
      id: 'ghoula',
      name: Txt('الغولة', 'The Ghoula'),
      desc: Txt('جوعانة دايمًا', 'Always hungry'),
      skin: 0xFF6E7A4A,
      bg: 0xFF1A1408,
      demon: 1),
  Character(
      id: 'shumu',
      name: Txt('شيخ الشموع', 'The Candle Sheikh'),
      desc: Txt('بيطفي الضو على اللي قدامه', 'Puts out the light on whoever faces him'),
      skin: 0xFFB08850,
      bg: 0xFF120C04,
      demon: 1),
  Character(
      id: 'mared',
      name: Txt('المارد', 'The Marid'),
      desc: Txt('الزهر بيطيعه', 'Even the dice obey him'),
      skin: 0xFF3E5A8A,
      bg: 0xFF060A14,
      demon: 1),
  Character(
      id: 'abulwaqt',
      name: Txt('أبو الوقت', 'The Timekeeper'),
      desc: Txt('ما بيستنى حدا', 'Waits for no one'),
      skin: 0xFF9A8A6A,
      bg: 0xFF14100A,
      demon: 1),
  Character(
      id: 'nabbash',
      name: Txt('النبّاش', 'The Gravedigger'),
      desc: Txt('بياخد اللي مش إله', "Takes what isn't his"),
      skin: 0xFFA89A88,
      bg: 0xFF12100A,
      demon: 1),
  Character(
      id: 'ankabut',
      name: Txt('ساحرة العناكب', 'The Spider Witch'),
      desc: Txt('بتحيك شباكها عطريقك', 'Spins her webs across your path'),
      skin: 0xFFE8E4EC,
      bg: 0xFF0E0C12,
      demon: 1),
];

/// شخصية من الـ id (الحفظ القديم فيه العفريت والمارد: صاروا شيطان العتمة).
Character characterById(String id) => switch (id) {
      'imp' || 'marid' => shaitan,
      // أم العبد انشالت: الحفظ القديم بيكمّل مع ياسمين.
      'umabed' => characters[3],
      _ => <Character>[...characters, ...computerPlayers, ...demons, ...villains]
          .firstWhere((c) => c.id == id),
    };
