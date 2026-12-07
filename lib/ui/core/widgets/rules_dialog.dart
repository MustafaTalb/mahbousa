// نافذة القوانين (من الإعدادات).

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';

const String _rulesAr = '• كل لاعب بيبدأ بـ 15 حجر بخانة وحدة، والاتنين بيمشوا باتجاهين معاكسين.\n'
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

const String _rulesEn =
    '• Each player starts with 15 checkers on one point, and the two move in opposite directions.\n'
    '• Land on a lone opposing checker and you pin it: it cannot move until you leave.\n'
    '• No one can land on a point holding 2 or more checkers, or a lone checker that is pinning.\n'
    '• A double is played 4 times. You must use both dice if you can; if only one can be used, it must be the larger.\n'
    '• Once all your checkers are in your home, you start bearing off.\n'
    '• Khashab: pin your opponent\'s last checker on its starting point and you win the game at once, for 5 points.\n'
    '• Mars: bear off all 15 before your opponent bears off any = 2 points. A normal win = 1 point.\n'
    '• The winner starts the next game.\n'
    '• No take-backs: a move played is final.\n'
    '• Matches are not saved: leave halfway and it is lost.\n\n'
    'How to play:\n'
    '• Tap a checker, then a point glowing gold to move it there.\n'
    '• Glowing points include the sum of both dice (say 5 and 2 = 7), so one tap can move a checker twice.\n'
    '• To bear off, tap the tray on the right.\n'
    '• The ember trail and the dashed circle show your opponent\'s last moves: where each checker left and where it landed.\n'
    '• A darkened checker bound with a chain and lock is pinned.\n'
    '• The pause button at the top stops play; from there you can resign the game or restart the match.\n\n'
    'Dice names (the old café names):\n'
    '• Yek 1, Du 2, Se 3, Jahar 4, Besh 5, Shesh 6. The larger is said first: Shesh Besh = 6 and 5.\n'
    '• Doubles have their own names: Habik (1-1), Dubara (2-2), Dusa (3-3), Dorji (4-4), Dabsh (5-5), Dushesh (6-6).';

String rulesText(Lang lang) => lang.isAr ? _rulesAr : _rulesEn;

Future<void> showRules(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: const Color(0xFF0E0506),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Sp.m),
        side: const BorderSide(color: MenuColors.cardEdge),
      ),
      title: Text(context.lang.t('القوانين', 'Rules'), style: MenuText.titleStyle(30)),
      content: SingleChildScrollView(
        child: Text(
          rulesText(context.lang),
          style: MenuText.small(color: MenuColors.bone, size: 16).copyWith(height: 1.6),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            context.read<AudioRepository>().play(Sound.click);
            Navigator.of(context).pop();
          },
          child:
              Text(context.lang.t('تمام', 'OK'), style: MenuText.item(18, color: MenuColors.ember)),
        ),
      ],
    ),
  );
}
