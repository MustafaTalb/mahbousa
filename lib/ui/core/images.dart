// الصور بتطلع فورًا: كل صورة بتنحمّل بالذاكرة قبل ما تنفتح شاشتها، ومفكوكة بحجم عرضها (مش بحجم الملف)
// لحتى يساع الكاش الكل. القاعدة: أي صورة بشاشة قوائم بتنعرض عن طريق هالملف، ونفس الـ provider
// بينحمّل مسبقًا وبينعرض (نفس المفتاح = نفس النسخة بالكاش، فما في فك تاني).

import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/ui/core/widgets/avatar.dart';

/// عرض فك صور كروت الشخصيات (الكرت ما بيوصل 320 dp × كثافة ~2.6).
const int cardDecodeWidth = 840;

/// عرض فك صور كروت شاشة "شو بدك تلعب؟".
const int menuCardDecodeWidth = 1400;

const String twoPlayerCardAsset = 'assets/menu/card_two_player.webp';
const String quickMatchCardAsset = 'assets/menu/card_quick_match.webp';

/// صورة كرت شخصية (مفكوكة بعرض الكرت).
ImageProvider cardImage(String asset) =>
    ResizeImage(AssetImage(asset), width: cardDecodeWidth, allowUpscaling: false);

/// صورة كرت بشاشة المودات.
ImageProvider menuCardImage(String asset) =>
    ResizeImage(AssetImage(asset), width: menuCardDecodeWidth, allowUpscaling: false);

Future<void> _load(BuildContext context, ImageProvider p) async {
  if (!context.mounted) return;
  try {
    await precacheImage(p, context, onError: (e, s) {});
  } catch (_) {}
}

/// صور شاشات القوائم كلها (المودات، كروت الأبطال والسكان وروبو). بتنحمّل من الشاشة الرئيسية،
/// قبل الصور التانية، لأنها أول شي بيشوفه اللاعب بعدها.
Future<void> precacheMenuImages(BuildContext context) async {
  final all = <ImageProvider>[
    for (final a in <String>[twoPlayerCardAsset, quickMatchCardAsset]) menuCardImage(a),
    for (final c in <Character>[...characters, robot, ...villains]) cardImage(cardAsset(c)),
  ];
  for (final p in all) {
    if (!context.mounted) return;
    await _load(context, p);
  }
}

/// صورة كبيرة بحجمها الكامل (مشاهد القصة، صورة بداية الفصل).
Future<void> precacheFull(BuildContext context, Iterable<String> assets) async {
  for (final a in assets) {
    if (!context.mounted) return;
    await _load(context, AssetImage(a));
  }
}
