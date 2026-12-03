// الشاشة الرئيسية: القائمة نص عاليمين، وغرفة البيت المهجورة وراها.

import 'package:material_ui/material_ui.dart';

import 'package:provider/provider.dart';

import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/ui/core/widgets/avatar.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_background.dart';
import 'package:mahbousa/ui/core/widgets/menu_item.dart';
import 'package:mahbousa/ui/features/home/view_models/home_view_model.dart';
import 'package:mahbousa/ui/features/home/widgets/menu_scene.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/features/play/views/play_screen.dart';
import 'package:mahbousa/ui/features/settings/views/settings_screen.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/ui/features/story/story_flow.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final HomeViewModel _viewModel;
  late final AudioRepository _audio;
  bool _precached = false;

  @override
  void initState() {
    super.initState();
    _viewModel = HomeViewModel(context.read<StoryRepository>());
    _audio = context.read<AudioRepository>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      precacheAvatars(context);
      precacheImage(const AssetImage(menuRoomAsset), context);
      precacheBoardImages(context, MediaQuery.sizeOf(context));
    }
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  void _push(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MenuColors.bg,
      body: LayoutBuilder(builder: (context, c) {
        final panelW = (c.maxWidth * 0.40).clamp(260.0, 460.0);
        final h = c.maxHeight;
        final titleSize = (h * 0.15).clamp(40.0, 64.0);
        final itemSize = (h * 0.075).clamp(22.0, 32.0);
        return Stack(
          children: [
            // الغرفة بتعبّي الشاشة: الطاولة عاليسار، ويمين الصورة معتم أصلاً تحت القائمة
            const Positioned.fill(child: MenuScene()),
            // الغرفة بتكمّل ورا القائمة وبتغرق بالعتمة شوي شوي (بلا خط فاصل):
            // تدرّج عريض من نص الشاشة لحد طرفها، والقائمة فوق أعتم جزء.
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: const [
                        Color(0x00000000),
                        Color(0x00000000),
                        Color(0x59000000),
                        Color(0xB3000000),
                        Color(0xE6000000),
                        Color(0xF2000000),
                      ],
                      stops: _fadeStops(c.maxWidth, panelW),
                    ),
                  ),
                ),
              ),
            ),
            // عتمة خفيفة فوق وتحت لتلمّ الصورة مع القائمة
            const Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x66000000),
                        Color(0x00000000),
                        Color(0x00000000),
                        Color(0x80000000)
                      ],
                      stops: [0, 0.22, 0.7, 1],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: panelW,
              child: SafeArea(
                left: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Sp.m, Sp.l, Sp.l, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // الاسم ثابت فوق، بس القائمة بتنزل وبتطلع إذا الشاشة قصيرة.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text('المحبوسة', style: MenuText.titleStyle(titleSize)),
                      ),
                      Text('الخشب 5 • المارس 2 • العادي 1',
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: MenuText.small()),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.only(top: Sp.m, bottom: Sp.l),
                          child: ListenableBuilder(
                            listenable: _viewModel,
                            builder: (context, _) => _menu(itemSize),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  /// وين بيبلّش التلاشي وأديش بيعتم، حسب عرض القائمة: بيبلّش قبل القائمة بعرضها تقريبًا،
  /// وبيوصل لأعتم شي عند النص.
  static List<double> _fadeStops(double width, double panelW) {
    // يمين الصورة معتم أصلًا: التلاشي بيبلّش عند القائمة، لتضل الشمعة الحمرا باينة.
    final edge = ((width - panelW) / width + 0.04).clamp(0.3, 0.84);
    final mid = (edge + 0.1).clamp(edge, 1.0);
    final dark = (edge + 0.2).clamp(mid, 1.0);
    final darker = (edge + 0.3).clamp(dark, 1.0);
    return <double>[0, edge, mid, dark, darker, 1];
  }

  void _openStory() {
    _audio.play(Sound.door);
    _push(storyFlowScreen(context.read<StoryRepository>()));
  }

  Widget _menu(double itemSize) {
    final storyLine = _viewModel.continueStoryLine;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (storyLine != null) ...[
          MenuItem(
            key: const Key('menu_continue_story'),
            label: 'كمّل القصة',
            sub: storyLine,
            highlight: true,
            size: itemSize,
            onTap: _openStory,
          ),
          const SizedBox(height: Sp.s),
        ],
        MenuItem(
          key: const Key('menu_play'),
          label: 'العب',
          highlight: storyLine == null,
          size: itemSize,
          onTap: () => _push(const PlayScreen()),
        ),
        const SizedBox(height: Sp.s),
        MenuItem(
          key: const Key('menu_settings'),
          label: 'الإعدادات',
          size: itemSize * 0.8,
          onTap: () => _push(const SettingsScreen()),
        ),
        MenuItem(
          key: const Key('menu_rules'),
          label: 'القوانين',
          size: itemSize * 0.8,
          onTap: _showRules,
        ),
      ],
    );
  }

  void _showRules() {
    showDialog<void>(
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
            '• كل لاعب بيبدأ بـ 15 حجر بخانة وحدة، والاتنين بيمشوا باتجاهين معاكسين.\n'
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
            '• اضغط على الحجر، وبعدين على الخانة الخضرا اللي بدك تنقله عليها.\n'
            '• الخانات الخضرا بتشمل مجموع الزهرين (مثلًا 5 و 2 = 7)، يعني بتنقل نفس الحجر بضغطة وحدة.\n'
            '• للشيل اضغط على الصندوق اللي عاليمين.\n'
            '• زر "اقتراح" (ضد الكمبيوتر بس) بيورجيك أحسن نقلة بدرب برتقالي مرقّم.\n'
            '• درب الجمر والدايرة المتقطعة بيورجوك آخر نقلات خصمك: من وين طلع الحجر ولوين وصل.\n'
            '• الحجر اللي حواليه حلقة حمرا يعني محبوس.\n\n'
            'أسماء الزهر:\n'
            '• يك 1، دو 2، سي 3، جهار 4، بيش 5، شيش 6. الكبير بينقال أول: شيش بيش = 6 و 5.\n'
            '• الجوز إلو اسم: هبيك (1 و 1)، دوبارة (2 و 2)، دوسة (3 و 3)، دورجي (4 و 4)، دبش (5 و 5)، دوشيش (6 و 6).',
            style: MenuText.small(color: MenuColors.bone, size: 16).copyWith(height: 1.6),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              _audio.play(Sound.click);
              Navigator.of(context).pop();
            },
            child: Text('تمام', style: MenuText.item(18, color: MenuColors.ember)),
          ),
        ],
      ),
    );
  }
}
