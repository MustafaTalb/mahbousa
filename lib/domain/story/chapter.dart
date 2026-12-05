// فصول وضع القصة "البيت": كل غرفة فيها ساكن، ولكل ساكن لعنة.

import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/models/character.dart';

/// لعنات السكان (بوضع القصة بس).
/// wish: المارد بيختار رقم زهرة. web: ساحرة العناكب بتسكّر خانات بشباكها. possession: الشيطان بيلعب دورك عنك مرة بالدق.
enum Curse { hunger, darkness, wish, clock, bet, web, possession }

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
    this.wishes = 0,
    this.tutorial = false,
  });

  final String id;
  final Character villain;
  final String room;
  final Set<Curse> curses;
  final AiLevel level;

  /// الشوط لكم نقطة.
  final int target;

  /// كم مرة الساكن بيختار رقم زهرة بالدق (اللعنة: الأمنية).
  final int wishes;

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
      Curse.wish => 'الأمنية',
      Curse.clock => 'الساعة',
      Curse.bet => 'الرهان',
      Curse.web => 'الشبكة',
      Curse.possession => 'الاستحواذ',
    };

String curseDesc(Curse c) => switch (c) {
      Curse.hunger =>
        'إذا حبست حجرك 5 أدوار إلها بتاكله، وبيرجع لورا فوق أبعد حجر إلك عن البيت (إذا هيك بيتأخر 6 خطوات أو أكتر). مرتين بالدق بالكتير.',
      Curse.darkness =>
        'حجاره مخبّاية بالعتمة وين ما راحوا: ما بتعرف كم حجر إله بكل خانة، إلا جنب حجارك (كل حجر إلك بيضوّي خانته واللي قبلها واللي بعدها).',
      Curse.wish => 'مرتين بالدق، بعد ما يرمي، بيختار رقم وحدة من زهراته متل ما بدّه.',
      Curse.clock =>
        '10 ثواني لكل نقلة (15 لأول نقلة بالدور)، وإذا خلص الوقت بتنلعب نقلة عشوائية عنك.',
      Curse.bet => 'كل دق رهان: فيك تضاعف (لحد 4)، وهو كمان. اللي بيرفض المضاعفة بيخسر الدق.',
      Curse.web =>
        'بتحيك شبكتين على خانات فاضية بنص طريقك، وما فيك تنزل عليهن. كل 3 أدوار إلها بتحيكهن بمكان جديد.',
      Curse.possession =>
        'مرة بالدق، بوقت ما بيختاره، بيستحوذ على إيدك وبيلعب دورك عنك... بأسوأ نقلة.',
    };

/// ترتيب البيت: الطابق الأرضي (الديوان، المطبخ، المجلس)، لفوق (غرفة الساعة، العلّية، السطح)،
/// وبعدين نزول لتحت (القبو، وتحت البيت).
final List<Chapter> chapters = <Chapter>[
  Chapter(
    id: 'diwan',
    villain: _v('khayal'),
    room: 'الديوان',
    level: AiLevel.medium,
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
    level: AiLevel.medium,
    target: 2,
    curses: const <Curse>{Curse.hunger},
    themeName: 'مطبخ الغولة',
    intro: 'ريحة شي عم يحترق. الغولة جوعانة، وأي حجر بتحبسه بتطوّل عليه... لا تخليه عندها.',
  ),
  Chapter(
    id: 'majlis',
    villain: _v('muqamir'),
    room: 'المجلس',
    level: AiLevel.medium,
    target: 2,
    curses: const <Curse>{Curse.bet},
    themeName: 'مجلس المقامر',
    intro: 'المقامر بيحط الرهان عالطاولة. كل دق ممكن يصير بنقطتين أو أربعة... إذا قبلت.',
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
    id: 'roof',
    villain: _v('mared'),
    room: 'السطح',
    level: AiLevel.hard,
    target: 3,
    wishes: 2,
    curses: const <Curse>{Curse.wish},
    themeName: 'سطح المارد',
    intro:
        'عالسطح الريح قوية، والمارد قاعد بين النجوم. الزهر بيطيعه: مرتين بالدق بيطلب الرقم اللي بدّه.',
  ),
  Chapter(
    id: 'cellar',
    villain: _v('shumu'),
    room: 'القبو',
    level: AiLevel.hard,
    target: 3,
    curses: const <Curse>{Curse.darkness},
    themeName: 'قبو الشموع',
    intro: 'رجعت نزلت لتحت، للقبو. شيخ الشموع بيخبّي حجاره بالعتمة، وما بيضوي إلا حوالين حجارك.',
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
