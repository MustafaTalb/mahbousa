// الشاشة الرئيسية: القائمة نص عاليمين، والشيطان عاليسار.

import 'dart:async';

import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/data/repositories/saved_match_repository.dart';
import 'package:mahbousa/ui/core/widgets/avatar.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_background.dart';
import 'package:mahbousa/ui/core/widgets/menu_item.dart';
import 'package:mahbousa/ui/features/home/view_models/home_view_model.dart';
import 'package:mahbousa/ui/features/game/views/game_screen.dart';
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
  Timer? _laughTimer;
  bool _precached = false;

  @override
  void initState() {
    super.initState();
    _viewModel = HomeViewModel(context.read<SavedMatchRepository>());
    _audio = context.read<AudioRepository>();
    // الشاشة الرئيسية بتنبنى مرة وحدة لما ينفتح التطبيق: الشيطان بيضحك مرة.
    _laughTimer = Timer(const Duration(milliseconds: 700), () => _audio.voice('laugh_shaitan'));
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
    _laughTimer?.cancel();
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
            // تلاشي المشهد بالسواد عند القائمة
            Positioned(
              right: panelW - Sp.xxl * 2,
              top: 0,
              bottom: 0,
              width: Sp.xxl * 3,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Color(0x00000000), Colors.black],
                  ),
                ),
              ),
            ),
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: panelW - Sp.xxl,
              child: const ColoredBox(color: Colors.black),
            ),
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: panelW,
              child: SafeArea(
                left: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(Sp.m, Sp.l, Sp.l, Sp.l),
                  child: ListenableBuilder(
                    listenable: _viewModel,
                    builder: (context, _) => _menu(titleSize, itemSize),
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _menu(double titleSize, double itemSize) {
    final resume = _viewModel.resume;
    final saved = resume == null ? null : GameScreen.fromSaved(resume.data);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('المحبوسة', style: MenuText.titleStyle(titleSize)),
        Text('الخشب 5 • المارس 2 • العادي 1', style: MenuText.small()),
        const SizedBox(height: Sp.l),
        if (saved != null) ...[
          MenuItem(
            key: const Key('menu_resume'),
            label: 'كمّل الشوط',
            sub: resume!.line,
            highlight: true,
            size: itemSize,
            onTap: () => _push(saved),
          ),
          const SizedBox(height: Sp.s),
        ],
        MenuItem(
          key: const Key('menu_story'),
          label: 'القصة',
          sub: 'البيت',
          size: itemSize,
          onTap: () => _push(storyFlowScreen(context.read<StoryRepository>())),
        ),
        const SizedBox(height: Sp.s),
        MenuItem(
          key: const Key('menu_play'),
          label: 'العب',
          highlight: saved == null,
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
            '• الشوط بينحفظ لحاله، وإذا طلعت بتكمّله من الشاشة الرئيسية.\n\n'
            'طريقة اللعب:\n'
            '• اضغط على الحجر، وبعدين على الخانة الخضرا اللي بدك تنقله عليها.\n'
            '• الخانات الخضرا بتشمل مجموع الزهرين (مثلًا 5 و 2 = 7)، يعني بتنقل نفس الحجر بضغطة وحدة.\n'
            '• للشيل اضغط على الصندوق اللي عاليمين.\n'
            '• زر "اقتراح" (ضد الكمبيوتر بس) بيورجيك أحسن نقلة بدرب برتقالي مرقّم.\n'
            '• درب الجمر والدايرة المتقطعة بيورجوك آخر نقلات خصمك: من وين طلع الحجر ولوين وصل.\n'
            '• الحجر اللي حواليه حلقة حمرا يعني محبوس.',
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
