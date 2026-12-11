// الشاشة الرئيسية: القائمة نص عاليمين، وغرفة البيت المهجورة وراها.

import 'package:material_ui/material_ui.dart';

import 'package:provider/provider.dart';

import 'package:mahbousa/ui/core/theme/bronze.dart';
import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/data/repositories/achievements_repository.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/ui/features/achievements/views/achievements_screen.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/ui/core/images.dart';
import 'package:mahbousa/ui/core/widgets/avatar.dart';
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
    _viewModel =
        HomeViewModel(context.read<StoryRepository>(), context.read<AchievementsRepository>());
    _audio = context.read<AudioRepository>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      // بالترتيب: صورة الغرفة، بعدين صور القوائم (أول شي بينشاف بعدها)، بعدين الوجوه والطاولات.
      () async {
        await precacheImage(const AssetImage(menuRoomAsset), context);
        for (var i = 0; i < 7; i++) {
          if (!mounted) return;
          await precacheImage(AssetImage(candleOutAsset(i)), context);
        }
        if (!mounted) return;
        await precacheMenuImages(context);
        if (!mounted) return;
        // وجوه القوائم بس؛ تعابير الشوط وطاولته بينحمّلوا قبل ما يبلش (precacheTheme)
        await precacheAvatars(context, moods: const <Mood>[Mood.neutral, Mood.happy]);
      }();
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
        // بالإنجليزي كلشي بيتقلب: القائمة عاليسار والغرفة (مقلوبة بالمراية) عاليمين.
        final ltr = !context.lang.isAr;
        return Stack(
          children: [
            // الغرفة بتعبّي الشاشة: الطاولة عاليسار، ويمين الصورة معتم أصلاً تحت القائمة
            Positioned.fill(
              child: Transform.flip(
                flipX: ltr,
                // مفتاح بعدد الشموع: إذا ربحت والشاشة مفتوحة تحت اللعب، بيرجع ينبني وبيطفي الجديدة
                // (الأنيميشن واقف وهي مغطاية، فبتنطفى قدامك لما ترجع)
                child: ListenableBuilder(
                  listenable: _viewModel,
                  builder: (context, _) => MenuScene(
                    key: ValueKey<int>(_viewModel.candlesOut),
                    candlesOut: _viewModel.candlesOut,
                    candlesSeen: _viewModel.candlesSeen,
                    onCandlesShown: _viewModel.markCandlesSeen,
                  ),
                ),
              ),
            ),
            // الغرفة بتكمّل ورا القائمة وبتغرق بالعتمة شوي شوي (بلا خط فاصل):
            // تدرّج عريض من نص الشاشة لحد طرفها، والقائمة فوق أعتم جزء.
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: ltr ? Alignment.centerRight : Alignment.centerLeft,
                      end: ltr ? Alignment.centerLeft : Alignment.centerRight,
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
            PositionedDirectional(
              start: 0,
              top: 0,
              bottom: 0,
              width: panelW,
              child: SafeArea(
                left: ltr,
                right: !ltr,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(Sp.l, Sp.l, Sp.m, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // الاسم ثابت فوق، بس القائمة بتنزل وبتطلع إذا الشاشة قصيرة.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: GestureDetector(
                          key: const Key('home_title'),
                          onTap: _titleTap,
                          child: Text(context.lang.t('المحبوسة', 'Mahbousa'),
                              style: MenuText.logoStyle(titleSize)),
                        ),
                      ),
                      Text(
                          context.lang.t(
                              'الخشب 5 • المارس 2 • العادي 1', 'Khashab 5 • Mars 2 • Normal win 1'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: MenuText.small()),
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

  /// زر مخفي للتجربة: 7 كبسات ورا بعض عالاسم بتفتح (أو بتقفل) كل الغرف والسكان.
  int _taps = 0;
  DateTime _lastTap = DateTime(0);

  void _titleTap() {
    final now = DateTime.now();
    _taps = now.difference(_lastTap) < const Duration(milliseconds: 600) ? _taps + 1 : 1;
    _lastTap = now;
    if (_taps < 7) return;
    _taps = 0;
    final on = _viewModel.toggleTestUnlock();
    _audio.play(Sound.ready);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(
          on
              ? context.langNow.t('وضع التجربة: كلشي مفتوح', 'Test mode: everything unlocked')
              : context.langNow.t('رجع كلشي متل ما كان', 'Back to normal'),
          textAlign: TextAlign.center,
          style: MenuText.item(18)),
      backgroundColor: const Color(0xFF241A0C),
      duration: const Duration(seconds: 2),
    ));
  }

  void _openStory() {
    _audio.play(Sound.door);
    _push(storyFlowScreen(context.read<StoryRepository>()));
  }

  Widget _menu(double itemSize) {
    final l = context.lang;
    final storyLine = _viewModel.continueStoryLine(l);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (storyLine != null) ...[
          Row(
            children: [
              // ميدالية الساكن اللي ناطرك (شيطان العتمة سر: ميدالية فاضية)
              Container(
                width: itemSize * 2.1,
                height: itemSize * 2.1,
                padding: const EdgeInsets.all(2.5),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: SweepGradient(colors: bronzeRing),
                  boxShadow: [BoxShadow(color: Color(0xCC000000), blurRadius: 8)],
                ),
                child: ClipOval(
                  child: _viewModel.taunter == null
                      ? const ColoredBox(color: Color(0xFF0E0806))
                      : Image.asset(avatarAsset(_viewModel.taunter!, Mood.neutral),
                          fit: BoxFit.cover, alignment: const Alignment(0, -0.35)),
                ),
              ),
              const SizedBox(width: Sp.m),
              Flexible(
                child: MenuItem(
                  key: const Key('menu_continue_story'),
                  label: l.t('كمّل القصة', 'Continue the story'),
                  sub: storyLine,
                  highlight: true,
                  size: itemSize,
                  onTap: _openStory,
                ),
              ),
            ],
          ),
          const SizedBox(height: Sp.s),
        ],
        MenuItem(
          key: const Key('menu_play'),
          label: l.t('العب', 'Play'),
          highlight: storyLine == null,
          size: itemSize,
          onTap: () => _push(const PlayScreen()),
        ),
        const SizedBox(height: Sp.s),
        MenuItem(
          key: const Key('menu_settings'),
          label: l.t('الإعدادات', 'Settings'),
          size: itemSize * 0.8,
          onTap: () => _push(SettingsScreen(taunter: _viewModel.taunter)),
        ),
        MenuItem(
          key: const Key('menu_achievements'),
          label: l.t('الإنجازات', 'Achievements'),
          sub: _viewModel.achievementsLine(l),
          size: itemSize * 0.8,
          onTap: () => _push(const AchievementsScreen()),
        ),
      ],
    );
  }
}
