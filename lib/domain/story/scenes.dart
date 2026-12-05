// مشاهد القصة بين المراحل: صور (assets/story/<مشهد>_<رقم>.webp) مع حكاية قصيرة.
//
// كل مشهد بينعرض قبل الفصل اللي بيحمل نفس الـ id (والبداية قبل أول فصل)،
// والنهاية بعد آخر فصل. الشيطان ما بينذكر بولا مشهد قبل ما توصله.

class ScenePanel {
  const ScenePanel(this.image, this.text);

  /// مسار الصورة بالـ assets.
  final String image;
  final String text;
}

class StoryScene {
  const StoryScene(this.id, this.panels);

  final String id;
  final List<ScenePanel> panels;
}

StoryScene _scene(String id, List<String> texts) => StoryScene(id, <ScenePanel>[
      for (var i = 0; i < texts.length; i++)
        ScenePanel('assets/story/${id}_${i + 1}.webp', texts[i]),
    ]);

/// مشهد صوره من أكتر من مشهد قديم (بعد ما تغيّر ترتيب البيت): (اسم الصورة، الحكاية).
StoryScene _mixed(String id, List<(String, String)> panels) => StoryScene(id, <ScenePanel>[
      for (final (img, text) in panels) ScenePanel('assets/story/$img.webp', text),
    ]);

/// المشهد قبل الفصل [chapterId] (أول فصل: البداية).
final Map<String, StoryScene> scenesBefore = <String, StoryScene>{
  'diwan': _scene('prologue', <String>[
    'وصلتك رسالة من محامي: جدك الله يرحمه ترك إلك بيته القديم بالشام القديمة.',
    'وصلت بالليل. البيت ساكت، الغبرة على كل شي، والبحرة ناشفة من سنين.',
    'بالديوان لقيت طاولة مصفوفة، كأن حدا ناطرك... وفجأة الباب انسكّر وراك.',
    'ومن العتمة إجا صوت: "بدك تطلع؟ العب معنا... واحد واحد."',
  ]),
  'kitchen': _scene('kitchen', <String>[
    'الخيال ابتسم لأول مرة من مية سنة، وتلاشى متل الدخان فوق الطاولة.',
    'باب المطبخ انفتح لحاله... وطلعت ريحة شي عم يحترق.',
  ]),
  'majlis': _mixed('majlis', <(String, String)>[
    ('cellar_1', 'الغولة صرخت ورجعت لجوّا الفرن، وضلّت الطناجر عم تغلي لحالها.'),
    (
      'majlis_2',
      'بآخر الحوش، باب المجلس مفتوح: الكراسي مصفوفة والقهوة سخنة... وحدا ناطر يلعب على رهان.'
    ),
  ]),
  'clockroom': _mixed('clockroom', <(String, String)>[
    ('locked_1', 'المقامر رمى آخر زهر وضحك: "ربحت... بس اللي فوق ما بيلعبوا عالرهان."'),
    ('clockroom_2', 'من الطابق الفوقاني سمعت تكتكة... كل ساعات البيت رجعت تمشي بنفس اللحظة.'),
  ]),
  'locked': _mixed('locked', <(String, String)>[
    ('majlis_1', 'الساعات وقفت كلها عالـ 12، وأبو الوقت ضاع بين التروس.'),
    ('locked_2', 'لفوق كمان: باب العلّية مغطّى بخيوط عنكبوت، والخيوط عم تنفتح لحالها.'),
  ]),
  'roof': _mixed('roof', <(String, String)>[
    ('abyss_1', 'الشبكة تقطّعت خيط خيط، وساحرة العناكب همست قبل ما تذوب: "أنا كنت بس الحارسة..."'),
    ('roof_2', 'ورا شبكتها درج ضيق طالع عالسطح. هبّت ريح، والنجوم قريبة كتير.'),
  ]),
  'cellar': _mixed('cellar', <(String, String)>[
    ('clockroom_1', 'المارد رجع لقمقمه، والقمقم وقع وانكسر عالسطح.'),
    (
      'cellar_2',
      'نزلت كل الدرج لتحت. بأرض المطبخ في باب خشب، ونازل منه درج للقبو... وضو شموع خفيف.'
    ),
  ]),
  'abyss': _mixed('abyss', <(String, String)>[
    ('roof_1', 'آخر شمعة انطفت، وشيخ الشموع ذاب مع الشمع.'),
    (
      'abyss_2',
      'ورا الشمع الدايب، بأعمق زاوية بالقبو، درج حجر نازل لتحت البيت... والعتمة عم تتنفس.'
    ),
    ('abyss_3', 'وبآخر الدرج، عينين حمر عم يستنوك.'),
  ]),
};

/// بعد ما تغلب آخر فصل.
final StoryScene epilogue = _scene('epilogue', <String>[
  'صرخة طويلة... والعتمة انسحبت من البيت متل جمرة انطفت.',
  'طلع الضو. باب البيت انفتح، وريحة الياسمين رجعت للحوش.',
  'البيت صار بيتك. وكل ما بدك، فيك ترجع تلاعب سكانه.',
]);

/// كل المشاهد (لأدوات توليد الصور والاختبارات).
List<StoryScene> get allScenes => <StoryScene>[...scenesBefore.values, epilogue];
