// مشاهد القصة بين المراحل: صور (assets/story/<مشهد>_<رقم>.webp) مع حكاية قصيرة.
//
// كل مشهد بينعرض قبل الفصل اللي بيحمل نفس الـ id (والبداية قبل أول فصل)،
// والنهاية بعد آخر فصل. الشيطان ما بينذكر بولا مشهد قبل ما توصله.

import 'package:mahbousa/domain/i18n/lang.dart';

class ScenePanel {
  const ScenePanel(this.image, this.text);

  /// مسار الصورة بالـ assets.
  final String image;
  final Txt text;
}

class StoryScene {
  const StoryScene(this.id, this.panels);

  final String id;
  final List<ScenePanel> panels;
}

StoryScene _scene(String id, List<Txt> texts) => StoryScene(id, <ScenePanel>[
      for (var i = 0; i < texts.length; i++)
        ScenePanel('assets/story/${id}_${i + 1}.webp', texts[i]),
    ]);

/// مشهد صوره من أكتر من مشهد قديم (بعد ما تغيّر ترتيب البيت): (اسم الصورة، الحكاية).
StoryScene _mixed(String id, List<(String, Txt)> panels) => StoryScene(id, <ScenePanel>[
      for (final (img, text) in panels) ScenePanel('assets/story/$img.webp', text),
    ]);

/// المشهد قبل الفصل [chapterId] (أول فصل: البداية).
final Map<String, StoryScene> scenesBefore = <String, StoryScene>{
  'diwan': _scene('prologue', <Txt>[
    Txt('وصلتك رسالة من محامي: جدك الله يرحمه ترك إلك بيته القديم بالشام القديمة.',
        'A letter from a lawyer: your late grandfather, God rest him, left you his old house in Old Damascus.'),
    Txt('وصلت بالليل. البيت ساكت، الغبرة على كل شي، والبحرة ناشفة من سنين.',
        'You arrive at night. The house is silent, dust on everything, the fountain dry for years.'),
    Txt('بالديوان لقيت طاولة مصفوفة، كأن حدا ناطرك... وفجأة الباب انسكّر وراك.',
        'In the diwan you find a board already set, as if someone was waiting for you... and suddenly the door slams behind you.'),
    Txt('ومن العتمة إجا صوت: "بدك تطلع؟ العب معنا... واحد واحد."',
        'And from the dark a voice: "You want out? Play with us... one by one."'),
  ]),
  'kitchen': _scene('kitchen', <Txt>[
    Txt('الخيال ابتسم لأول مرة من مية سنة، وتلاشى متل الدخان فوق الطاولة.',
        'The shade smiles for the first time in a hundred years and fades like smoke above the board.'),
    Txt('باب المطبخ انفتح لحاله... وطلعت ريحة شي عم يحترق.',
        'The kitchen door opens by itself... and the smell of something burning drifts out.'),
  ]),
  'garden': _mixed('garden', <(String, Txt)>[
    (
      'cellar_1',
      Txt('الغولة صرخت ورجعت لجوّا الفرن، وضلّت الطناجر عم تغلي لحالها.',
          'The ghoula shrieks and crawls back into the oven, and the pots keep boiling on their own.')
    ),
    (
      'garden_2',
      Txt('باب الحديقة كان مفتوح. الأرض كلها حفر، والقنديل عالأرض... وصوت رفش عم ينبش بالعتمة.',
          'The garden door stands open. The ground is all holes, a lantern lies in the dirt... and a shovel is digging in the dark.')
    ),
  ]),
  'clockroom': _mixed('clockroom', <(String, Txt)>[
    (
      'garden_1',
      Txt('النبّاش نزل لتحت التراب، وما ضل منه غير رفشه ومفاتيحه الصدية.',
          'The gravedigger sinks under the soil, leaving only his shovel and his rusty keys.')
    ),
    (
      'clockroom_2',
      Txt('من الطابق الفوقاني سمعت تكتكة... كل ساعات البيت رجعت تمشي بنفس اللحظة.',
          'From the floor above comes ticking... every clock in the house started again at the same moment.')
    ),
  ]),
  'locked': _mixed('locked', <(String, Txt)>[
    (
      'majlis_1',
      Txt('الساعات وقفت كلها عالـ 12، وأبو الوقت ضاع بين التروس.',
          'Every clock stops at 12, and the Timekeeper is lost among the gears.')
    ),
    (
      'locked_2',
      Txt('لفوق كمان: باب العلّية مغطّى بخيوط عنكبوت، والخيوط عم تنفتح لحالها.',
          'Further up: the attic door is covered in cobwebs, and the threads are parting on their own.')
    ),
  ]),
  'roof': _mixed('roof', <(String, Txt)>[
    (
      'abyss_1',
      Txt('الشبكة تقطّعت خيط خيط، وساحرة العناكب همست قبل ما تذوب: "أنا كنت بس الحارسة..."',
          'The web snaps thread by thread, and the spider witch whispers before she melts away: "I was only the guard..."')
    ),
    (
      'roof_2',
      Txt('ورا شبكتها درج ضيق طالع عالسطح. هبّت ريح، والنجوم قريبة كتير.',
          'Behind her web, a narrow stair climbs to the roof. The wind rises, and the stars are very close.')
    ),
  ]),
  'cellar': _mixed('cellar', <(String, Txt)>[
    (
      'clockroom_1',
      Txt('المارد رجع لقمقمه، والقمقم وقع وانكسر عالسطح.',
          'The marid is pulled back into his jar, and the jar falls and shatters on the roof.')
    ),
    (
      'cellar_2',
      Txt('نزلت كل الدرج لتحت. بأرض المطبخ في باب خشب، ونازل منه درج للقبو... وضو شموع خفيف.',
          'You go all the way back down. In the kitchen floor there is a wooden hatch, and stairs down to the cellar... and faint candlelight.')
    ),
  ]),
  'abyss': _mixed('abyss', <(String, Txt)>[
    (
      'roof_1',
      Txt('آخر شمعة انطفت، وشيخ الشموع ذاب مع الشمع.',
          'The last candle dies, and the Candle Sheikh melts away with the wax.')
    ),
    (
      'abyss_2',
      Txt('ورا الشمع الدايب، بأعمق زاوية بالقبو، درج حجر نازل لتحت البيت... والعتمة عم تتنفس.',
          'Behind the melted wax, in the deepest corner of the cellar, stone steps lead down beneath the house... and the darkness is breathing.')
    ),
    (
      'abyss_3',
      Txt('وبآخر الدرج، عينين حمر عم يستنوك.',
          'And at the bottom of the stairs, two red eyes are waiting for you.')
    ),
  ]),
};

/// بعد ما تغلب آخر فصل.
final StoryScene epilogue = _scene('epilogue', <Txt>[
  Txt('صرخة طويلة... والعتمة انسحبت من البيت متل جمرة انطفت.',
      'A long scream... and the darkness leaves the house like a dying ember.'),
  Txt('طلع الضو. باب البيت انفتح، وريحة الياسمين رجعت للحوش.',
      'Dawn breaks. The front door opens, and the scent of jasmine returns to the courtyard.'),
  Txt('البيت صار بيتك. وكل ما بدك، فيك ترجع تلاعب سكانه.',
      'The house is yours now. And whenever you like, you can come back and play its residents.'),
]);

/// كل المشاهد (لأدوات توليد الصور والاختبارات).
List<StoryScene> get allScenes => <StoryScene>[...scenesBefore.values, epilogue];
