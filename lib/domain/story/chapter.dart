// فصول وضع القصة "البيت": كل غرفة فيها ساكن، ولكل ساكن لعنة.

import 'package:mahbousa/domain/i18n/lang.dart';
import 'package:mahbousa/domain/models/character.dart';

/// لعنات السكان (بوضع القصة بس).
/// jar: المارد بيسجن كومة من حجارك. steal: بياخد نقلة من كل جوز إلك وبيلعبها هو.
/// web: ساحرة العناكب بتسكّر خانات بشباكها. collapse: الشيطان بيكسر خانات بقبضته (حفر).
/// chains: لما يحبس، بيربط حجارك اللي جنب الحبسة دور واحد.
/// candle: شيخ الشموع بياكل من شحنة قدرتك (شمعة البركة). fire: نار ماشية عطريقك (الحريق).
enum Curse { hunger, jar, clock, steal, web, candle, fire, collapse, chains }

class Chapter {
  const Chapter({
    required this.id,
    required this.villain,
    required this.room,
    required this.target,
    required this.intro,
    required this.themeName,
    this.curses = const <Curse>{},
    this.tutorial = false,
  });

  final String id;
  final Character villain;
  final Txt room;
  final Set<Curse> curses;

  /// الشوط لكم نقطة.
  final int target;

  /// أول فصل: نصايح قصيرة وقت اللعب.
  final bool tutorial;
  final Txt intro;

  /// اسم شكل الطاولة (طاولة الساكن من villainThemes، أو infernalThemes).
  final String themeName;

  bool has(Curse c) => curses.contains(c);
}

Character _v(String id) => villains.firstWhere((c) => c.id == id);

/// شرح اللعنة (لشاشة البداية).
String curseName(Curse c, Lang l) => switch (c) {
      Curse.hunger => l.t('الجوع', 'Hunger'),
      Curse.candle => l.t('شمعة البركة', 'The Leeching Candle'),
      Curse.fire => l.t('الحريق', 'The Fire'),
      Curse.jar => l.t('القمقم', 'The Jar'),
      Curse.clock => l.t('الساعة', 'The Clock'),
      Curse.steal => l.t('سرقة النقلة الرابعة', 'The Stolen Move'),
      Curse.web => l.t('الشبكة', 'The Web'),
      Curse.collapse => l.t('البيت بينهار', 'The House Collapses'),
      Curse.chains => l.t('سلاسل الهاوية', 'Chains of the Abyss'),
    };

String curseDesc(Curse c, Lang l) => switch (c) {
      Curse.hunger => l.t(
          'إذا حبست حجرك 5 أدوار إلها بتاكله، وبيرجع لورا فوق أبعد حجر إلك عن البيت (إذا هيك بيتأخر 6 خطوات أو أكتر). مرتين بالدق بالكتير.',
          'If she keeps one of your checkers pinned for 5 of her turns, she eats it: it goes back onto your farthest checker from home (only if that sets it back 6 pips or more). At most twice a game.'),
      Curse.candle => l.t(
          'شمعته على عدّاد قدرتك، وبتاكل 8 من شحنتك بآخر كل دور إله. احبسله حجر لتطفيها، وبعد 3 أدوار بيرجع يولّعها.',
          'His candle sits on your power meter and eats 8 charge after each of his turns. Pin one of his checkers to blow it out; he relights it 3 turns later.'),
      Curse.fire => l.t(
          'بيوقّع شمعة على خانة فاضية بطريقك وبتولع نار. بكل دور إله النار بتمشي خانة باتجاه حجارك اللي ورا وبتترك جمر. ما حدا بينزل عالنار ولا عالجمر، وبتنطفي إذا صدمت ببرج.',
          'He drops a candle on an empty point of your path and it catches fire. Each of his turns the fire moves one point towards your rear checkers, leaving embers. No one lands on fire or embers; it dies when it hits a stack.'),
      Curse.jar => l.t(
          'كل 3 أدوار إله بيسجن كومة من حجارك بقمقمه دورين إلك: ما بتتحرك منها ولا بتنزل عليها.',
          'Every 3 of his turns he locks one of your stacks in his jar for 2 of your turns: nothing moves off it and nothing lands on it.'),
      Curse.clock => l.t(
          '10 ثواني لكل نقلة (15 لأول نقلة بالدور)، وإذا خلص الوقت بتنلعب نقلة عشوائية عنك.',
          '10 seconds per move (15 for the first move of a turn). When time runs out, a random move is played for you.'),
      Curse.steal => l.t(
          'كل ما ترمي جوز، بتلعب 3 نقلات بس، والرابعة بياخدها هو وبيلعبها بحجاره قبل ما يرمي.',
          'Whenever you roll a double you play only 3 moves. He steals the 4th and plays it with his own checkers before he rolls.'),
      Curse.web => l.t(
          'بتحيك شبكتين على خانات فاضية بنص طريقك، وما فيك تنزل عليهن. كل 3 أدوار إلها بتحيكهن بمكان جديد.',
          'She spins two webs on empty points in the middle of your path, and you cannot land there. Every 3 of her turns she spins them somewhere new.'),
      Curse.collapse => l.t(
          'كل 4 أدوار إله بتطلع قبضته من الدخان وبتكسر خانة فاضية بنص طريقك: بتصير حفرة لآخر الدق، وما حدا بينزل فيها. 3 حفر بالكتير.',
          'Every 4 of his turns his fist bursts out of the smoke and smashes an empty point in the middle of your path. It stays a pit for the rest of the game and no one can land there. At most 3 pits.'),
      Curse.chains => l.t(
          'كل ما يحبس حجر إلك، بتطلع سلاسل وبتربط حجارك اللي عالخانتين جنب الحبسة لدورك الجاي: ما بتتحرك ولا بتنزل عليها.',
          'Whenever he pins one of your checkers, chains burst out and bind your checkers on the two points beside it for your next turn: they cannot move and nothing lands on them.'),
    };

/// ترتيب البيت: الطابق الأرضي (الديوان، المطبخ، الحديقة)، لفوق (غرفة الساعة، العلّية، السطح)،
/// وبعدين نزول لتحت (القبو، وتحت البيت).
final List<Chapter> chapters = <Chapter>[
  Chapter(
    id: 'diwan',
    villain: _v('khayal'),
    room: Txt('الديوان', 'The Diwan'),
    target: 1,
    tutorial: true,
    themeName: 'ديوان الخيال',
    intro: Txt(
        'الباب انقفل وراك. بالديوان في خيال قاعد عالطاولة من زمان، ناطر حدا يلاعبه. '
            'دق واحد: احبس حجاره، وإذا حبست آخر حجر إله ببداية طريقه بتربح خشب.',
        'The door locked behind you. In the diwan a shade has sat at the board for ages, waiting for someone to play. One game: pin his checkers, and if you pin his last checker on its starting point, you win by khashab.'),
  ),
  Chapter(
    id: 'kitchen',
    villain: _v('ghoula'),
    room: Txt('المطبخ', 'The Kitchen'),
    target: 2,
    curses: const <Curse>{Curse.hunger},
    themeName: 'مطبخ الغولة',
    intro: Txt('ريحة شي عم يحترق. الغولة جوعانة، وأي حجر بتحبسه بتطوّل عليه... لا تخليه عندها.',
        'Something is burning. The ghoula is hungry, and any checker she pins she keeps for a long time... don\'t leave it with her.'),
  ),
  Chapter(
    id: 'garden',
    villain: _v('nabbash'),
    room: Txt('الحديقة', 'The Garden'),
    target: 2,
    curses: const <Curse>{Curse.steal},
    themeName: 'حديقة النبّاش',
    intro: Txt(
        'بالحديقة الأرض محفورة، وفي حدا عم ينبش بالعتمة. النبّاش بياخد اللي مش إله... '
            'وأول شي بياخده: حظّك.',
        'The garden is full of holes, and someone is digging in the dark. The gravedigger takes what isn\'t his... and the first thing he takes is your luck.'),
  ),
  Chapter(
    id: 'clockroom',
    villain: _v('abulwaqt'),
    room: Txt('غرفة الساعة', 'Clock Room'),
    target: 2,
    curses: const <Curse>{Curse.clock},
    themeName: 'غرفة الساعة',
    intro: Txt('تكتكة بكل الحيطان. أبو الوقت ما بيستنى حدا: إذا فكّرت كتير، بيلعب عنك.',
        'Ticking in every wall. The Timekeeper waits for no one: think too long and he plays for you.'),
  ),
  Chapter(
    id: 'locked',
    villain: _v('ankabut'),
    room: Txt('العلّية', 'The Attic'),
    target: 3,
    curses: const <Curse>{Curse.web},
    themeName: 'عرش العناكب',
    intro: Txt(
        'العلّية مليانة خيوط من سقفها لأرضها. ساحرة العناكب قاعدة بنص شبكتها، '
            'وكل ما تمشي بتحيكلك خيط جديد عطريقك.',
        'The attic is threaded from ceiling to floor. The spider witch sits in the middle of her web, and with every step you take she spins a new thread across your path.'),
  ),
  Chapter(
    id: 'roof',
    villain: _v('mared'),
    room: Txt('السطح', 'The Roof'),
    target: 3,
    curses: const <Curse>{Curse.jar},
    themeName: 'سطح المارد',
    intro: Txt('عالسطح الريح قوية، والمارد قاعد بين النجوم، وقمقمه جنبه... ناطر يسجن فيه حجارك.',
        'The wind is strong on the roof. The marid sits among the stars with his jar beside him... waiting to lock your checkers inside.'),
  ),
  Chapter(
    id: 'cellar',
    villain: _v('shumu'),
    room: Txt('القبو', 'The Cellar'),
    target: 3,
    curses: const <Curse>{Curse.candle, Curse.fire},
    themeName: 'قبو الشموع',
    intro: Txt(
        'رجعت نزلت لتحت، للقبو. شيخ الشموع قاعد بالعتمة بين شموعه: شمعة بتشرب قوّتك، '
            'وشمعة بتولّع الطاولة تحت حجارك.',
        'Back down, all the way to the cellar. The Candle Sheikh sits in the dark among his candles: one drinks your power, another sets the board on fire beneath your checkers.'),
  ),
  Chapter(
    id: 'abyss',
    villain: shaitan,
    room: Txt('تحت البيت', 'Beneath the House'),
    target: 3,
    curses: const <Curse>{Curse.collapse, Curse.chains},
    themeName: 'عرش العتمة',
    intro: Txt(
        'تحت البيت، بآخر الدرج، قاعد صاحب البيت الحقيقي: شيطان العتمة. '
            'ما حدا بيهرب منه... إلا إذا غلبته.',
        'Beneath the house, at the bottom of the stairs, sits the true master of the house: the Demon of Darkness. No one escapes him... unless they beat him.'),
  ),
];
