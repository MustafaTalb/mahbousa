// فصول وضع القصة "البيت": كل غرفة فيها ساكن، ولكل ساكن لعنة.

import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/models/character.dart';

/// لعنات السكان (بوضع القصة بس).
/// web: ساحرة العناكب بتسكّر خانات بشباكها. possession: الشيطان بيلعب دورك عنك مرة بالدق.
enum Curse { hunger, darkness, cursedDice, clock, bet, web, possession }

class Chapter {
  const Chapter({
    required this.id,
    required this.villain,
    required this.room,
    required this.level,
    required this.target,
    required this.intro,
    required this.themeName,
    this.curses = const <Curse>{},
    this.rerolls = 0,
    this.tutorial = false,
  });

  final String id;
  final Character villain;
  final String room;
  final Set<Curse> curses;
  final AiLevel level;

  /// الشوط لكم نقطة.
  final int target;

  /// كم مرة الساكن بيعيد رمية الزهر بالدق (اللعنة: الزهر الملعون).
  final int rerolls;

  /// أول فصل: نصايح قصيرة وقت اللعب.
  final bool tutorial;
  final String intro;

  /// اسم شكل الطاولة (طاولة الساكن من villainThemes، أو infernalThemes).
  final String themeName;

  bool has(Curse c) => curses.contains(c);
}

Character _v(String id) => villains.firstWhere((c) => c.id == id);

/// شرح اللعنة (لشاشة البداية).
String curseName(Curse c) => switch (c) {
      Curse.hunger => 'الجوع',
      Curse.darkness => 'العتمة',
      Curse.cursedDice => 'الزهر الملعون',
      Curse.clock => 'الساعة',
      Curse.bet => 'الرهان',
      Curse.web => 'الشبكة',
      Curse.possession => 'الاستحواذ',
    };

String curseDesc(Curse c) => switch (c) {
      Curse.hunger => 'إذا حبست حجرك بالنص التحتاني من الطاولة 5 أدوار إلها، بتاكله وبيرجع لأول الطريق (إذا في حجار إلك هونيك)، مرتين بالدق بالكتير.',
      Curse.darkness => 'النص التحتاني من الطاولة غرقان بالعتمة: ما بتشوف شو فيه، وكل حجر إلك هونيك بيضوّي خانته والخانة اللي قبلها واللي بعدها.',
      Curse.cursedDice => 'إذا ما عجبته الرمية، بيعيدها.',
      Curse.clock => '10 ثواني لكل نقلة (15 لأول نقلة بالدور)، وإذا خلص الوقت بتنلعب نقلة عشوائية عنك.',
      Curse.bet => 'كل دق رهان: فيك تضاعف (لحد 4)، وهو كمان. اللي بيرفض المضاعفة بيخسر الدق.',
      Curse.web => 'بتحيك شبكتين على خانات فاضية بنص طريقك، وما فيك تنزل عليهن. كل 3 أدوار إلها بتحيكهن بمكان جديد.',
      Curse.possession => 'مرة بالدق، بوقت ما بيختاره، بيستحوذ على إيدك وبيلعب دورك عنك... بأسوأ نقلة.',
    };

final List<Chapter> chapters = <Chapter>[
  Chapter(
    id: 'diwan',
    villain: _v('khayal'),
    room: 'الديوان',
    level: AiLevel.easy,
    target: 1,
    tutorial: true,
    themeName: 'ديوان الخيال',
    intro: 'الباب انقفل وراك. بالديوان في خيال قاعد عالطاولة من زمان، ناطر حدا يلاعبه. '
        'دق واحد: احبس حجاره، وإذا حبست آخر حجر إله ببداية طريقه بتربح خشب.',
  ),
  Chapter(
    id: 'kitchen',
    villain: _v('ghoula'),
    room: 'المطبخ',
    level: AiLevel.easy,
    target: 2,
    curses: const <Curse>{Curse.hunger},
    themeName: 'مطبخ الغولة',
    intro: 'ريحة شي عم يحترق. الغولة جوعانة، وأي حجر بتحبسه بتطوّل عليه... لا تخليه عندها.',
  ),
  Chapter(
    id: 'cellar',
    villain: _v('shumu'),
    room: 'القبو',
    level: AiLevel.medium,
    target: 2,
    curses: const <Curse>{Curse.darkness},
    themeName: 'قبو الشموع',
    intro: 'نزلت عالقبو. شيخ الشموع بيطفي كل ضو إلا اللي حوالين حجارك.',
  ),
  Chapter(
    id: 'roof',
    villain: _v('mared'),
    room: 'السطح',
    level: AiLevel.medium,
    target: 2,
    rerolls: 2,
    curses: const <Curse>{Curse.cursedDice},
    themeName: 'سطح المارد',
    intro: 'عالسطح الريح قوية، والمارد قاعد بين النجوم. الزهر بيطيعه... مرتين بالدق.',
  ),
  Chapter(
    id: 'clockroom',
    villain: _v('abulwaqt'),
    room: 'غرفة الساعة',
    level: AiLevel.medium,
    target: 2,
    curses: const <Curse>{Curse.clock},
    themeName: 'غرفة الساعة',
    intro: 'تكتكة بكل الحيطان. أبو الوقت ما بيستنى حدا: إذا فكّرت كتير، بيلعب عنك.',
  ),
  Chapter(
    id: 'majlis',
    villain: _v('muqamir'),
    room: 'المجلس',
    level: AiLevel.hard,
    target: 3,
    curses: const <Curse>{Curse.bet},
    themeName: 'مجلس المقامر',
    intro: 'المقامر بيحط الرهان عالطاولة. كل دق ممكن يصير بنقطتين أو أربعة... إذا قبلت.',
  ),
  Chapter(
    id: 'locked',
    villain: _v('ankabut'),
    room: 'العلّية',
    level: AiLevel.hard,
    target: 3,
    curses: const <Curse>{Curse.web},
    themeName: 'عرش العناكب',
    intro: 'العلّية مليانة خيوط من سقفها لأرضها. ساحرة العناكب قاعدة بنص شبكتها، '
        'وكل ما تمشي بتحيكلك خيط جديد عطريقك.',
  ),
  Chapter(
    id: 'abyss',
    villain: shaitan,
    room: 'تحت البيت',
    level: AiLevel.hard,
    target: 3,
    curses: const <Curse>{Curse.darkness, Curse.possession},
    themeName: 'عرش العتمة',
    intro: 'تحت البيت، بآخر الدرج، قاعد صاحب البيت الحقيقي: شيطان العتمة. '
        'ما حدا بيهرب منه... إلا إذا غلبته.',
  ),
];

Chapter? chapterById(String id) {
  for (final c in chapters) {
    if (c.id == id) return c;
  }
  return null;
}
