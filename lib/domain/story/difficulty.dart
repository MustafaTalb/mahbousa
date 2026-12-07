// مستويات القصة بأسماء من عالم الطاولة.

import 'dart:math';

import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/i18n/lang.dart';

String levelName(AiLevel l, Lang lang) => switch (l) {
      AiLevel.easy => lang.t('ابن حارة', 'Street Kid'),
      AiLevel.medium => lang.t('لعّيب قهوة', 'Café Regular'),
      AiLevel.hard => lang.t('شيخ الطاولة', 'Master of the Board'),
    };

String levelDesc(AiLevel l, Lang lang) => switch (l) {
      AiLevel.easy => lang.t('بتعرف القواعد وبدك تتسلّى: سكان البيت بيغلطوا أحيانًا.',
          'You know the rules and want some fun: the residents slip up sometimes.'),
      AiLevel.medium => lang.t('بتلعب كل يوم بالقهوة: ما حدا بيعطيك شي ببلاش.',
          'You play at the café every day: nobody gives you anything for free.'),
      AiLevel.hard => lang.t('ما حدا بيغلبك: السكان بيحسبوا كل رمية ممكنة إلك.',
          'Nobody beats you: the residents weigh every roll you could get.'),
    };

/// جملة لما يغيّر المستوى بنص القصة: استهزاء إذا نزل للأسهل، وتحدّي إذا طلع للأصعب.
/// [female]: البطلة بنت (ياسمين)، فالحكي بصيغة المؤنث.
/// بالإنجليزي جملة وحدة للاتنين (التالت بكل سطر).
String levelTaunt(AiLevel from, AiLevel to,
    {required bool female, required Random rng, Lang lang = Lang.ar}) {
  String pick(List<(String, String, String)> lines) {
    final l = lines[rng.nextInt(lines.length)];
    return lang.isAr ? (female ? l.$2 : l.$1) : l.$3;
  }

  if (to.index < from.index) {
    if (from == AiLevel.hard && to == AiLevel.easy) {
      return pick(const [
        (
          'من شيخ لابن حارة دغري؟ عيب عليك.',
          'من شيخة لبنت حارة دغري؟ عيب عليكي.',
          'From master to street kid in one go? Shame on you.'
        ),
        (
          'نزلت درجتين مرة وحدة؟ شو، ركبك عم ترجف؟',
          'نزلتي درجتين مرة وحدة؟ شو، ركبك عم ترجف؟',
          'Two steps down at once? What, knees shaking?'
        ),
      ]);
    }
    return pick(const [
      (
        'خفت؟ سكان البيت عم يضحكوا عليك هلق.',
        'خفتي؟ سكان البيت عم يضحكوا عليكي هلق.',
        'Scared? The residents are laughing at you right now.'
      ),
      (
        'نزلت لتحت؟ جدّك لو شافك كان استحى فيك.',
        'نزلتي لتحت؟ جدّك لو شافك كان استحى فيكي.',
        "Going down? If your grandfather saw you, he'd be ashamed."
      ),
      (
        'هربت من الصعب؟ بكرا كل الحارة بتحكي عنك.',
        'هربتي من الصعب؟ بكرا كل الحارة بتحكي عنك.',
        'Running from the hard one? Tomorrow the whole street will talk about you.'
      ),
      (
        'شو، تعبت؟ روح اشرب حليب ونام بكير.',
        'شو، تعبتي؟ روحي اشربي حليب ونامي بكير.',
        'What, tired? Go drink some milk and get to bed early.'
      ),
      (
        'ولا يهمك... السهل إلك، والطاولة لأصحابها.',
        'ولا يهمك... السهل إلك، والطاولة لأصحابها.',
        'Never mind... easy is for you; the board is for those who own it.'
      ),
    ]);
  }
  if (to == AiLevel.hard) {
    return pick(const [
      (
        'بدك تصير شيخ الطاولة؟ الكرسي بدّو حدا قدّو.',
        'بدك تصيري شيخة الطاولة؟ الكرسي بدّو حدا قدّو.',
        'Want to be Master of the Board? That chair needs someone worthy of it.'
      ),
      (
        'هيك الشطّار! بس انتبه، البيت ما بيرحم.',
        'هيك الشطّار! بس انتبهي، البيت ما بيرحم.',
        "That's the spirit! But careful, this house shows no mercy."
      ),
      (
        'سكان البيت صحيوا... وصاروا جوعانين.',
        'سكان البيت صحيوا... وصاروا جوعانين.',
        "The residents woke up... and now they're hungry."
      ),
    ]);
  }
  return pick(const [
    (
      'طلعت لفوق؟ خلّينا نشوف إذا قدّها.',
      'طلعتي لفوق؟ خلّينا نشوف إذا قدّها.',
      "Moving up? Let's see if you can handle it."
    ),
    (
      'الكلام سهل، ورجينا شو عندك.',
      'الكلام سهل، ورجينا شو عندك.',
      "Talk is cheap. Show us what you've got."
    ),
    (
      'منيح، بلّشت تصير لعّيب. هلق الجد.',
      'منيح، بلّشتي تصيري لعّيبة. هلق الجد.',
      "Good, you're becoming a real player. Now it gets serious."
    ),
  ]);
}
