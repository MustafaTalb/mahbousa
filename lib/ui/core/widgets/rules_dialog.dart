// نافذة القوانين (من الإعدادات).

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';

const String rulesText = '• كل لاعب بيبدأ بـ 15 حجر بخانة وحدة، والاتنين بيمشوا باتجاهين معاكسين.\n'
    '• إذا نزلت على حجر وحيد للخصم بتحبسه، وما بيقدر يتحرك لحتى تقوم عنه.\n'
    '• الخانة اللي فيها حجرين أو أكثر، أو حجر حابس، ما حدا بيقدر ينزل عليها.\n'
    '• الدوبارة بتنلعب 4 مرات. لازم تلعب الزهرين إذا بتقدر، وإذا بتقدر تلعب واحد بس، لازم تلعب الأكبر.\n'
    '• بس تدخّل كل حجارك على بيتك بتبلش تشيل.\n'
    '• خشب: إذا حبست آخر حجر لخصمك بخانة بدايته، بتربح الدق فورًا بـ 5 نقاط.\n'
    '• مارس: إذا شلت كل حجارك قبل ما يشيل خصمك ولا حجر = نقطتين. الربح العادي = نقطة.\n'
    '• الرابح بيبلش الدق اللي بعده.\n'
    '• ما في تراجع: اللي بينلعب ما بيرجع.\n'
    '• الشوط ما بينحفظ: إذا طلعت بنصّه بيروح.\n\n'
    'طريقة اللعب:\n'
    '• اضغط على الحجر، وبعدين على الخانة اللي بتضوي دهبي لتنقله عليها.\n'
    '• الخانات اللي بتضوي بتشمل مجموع الزهرين (مثلًا 5 و 2 = 7)، يعني بتنقل نفس الحجر بضغطة وحدة.\n'
    '• للشيل اضغط على الصندوق اللي عاليمين.\n'
    '• درب الجمر والدايرة المتقطعة بيورجوك آخر نقلات خصمك: من وين طلع الحجر ولوين وصل.\n'
    '• الحجر المعتّم المربوط بسلسلة وقفل يعني محبوس.\n'
    '• زر الإيقاف فوق: بيوقّف اللعب، ومنه بتسلّم الدق أو بتعيد الشوط.\n\n'
    'أسماء الزهر:\n'
    '• يك 1، دو 2، سي 3، جهار 4، بيش 5، شيش 6. الكبير بينقال أول: شيش بيش = 6 و 5.\n'
    '• الجوز إلو اسم: هبيك (1 و 1)، دوبارة (2 و 2)، دوسة (3 و 3)، دورجي (4 و 4)، دبش (5 و 5)، دوشيش (6 و 6).';

Future<void> showRules(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: const Color(0xFF0E0506),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Sp.m),
        side: const BorderSide(color: MenuColors.cardEdge),
      ),
      title: Text('القوانين', style: MenuText.titleStyle(30)),
      content: SingleChildScrollView(
        child: Text(
          rulesText,
          style: MenuText.small(color: MenuColors.bone, size: 16).copyWith(height: 1.6),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            context.read<AudioRepository>().play(Sound.click);
            Navigator.of(context).pop();
          },
          child: Text('تمام', style: MenuText.item(18, color: MenuColors.ember)),
        ),
      ],
    ),
  );
}
