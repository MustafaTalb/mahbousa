// بعد "العب": اختيار المود. القصة أكبر كرت (صوت باب البيت المهجور)، وجنبها ضد لاعب تاني والمباراة السريعة.

import 'package:material_ui/material_ui.dart';

import 'package:provider/provider.dart';

import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';
import 'package:mahbousa/ui/core/widgets/avatar.dart';
import 'package:mahbousa/ui/core/widgets/menu_header.dart';
import 'package:mahbousa/ui/features/home/widgets/menu_scene.dart';
import 'package:mahbousa/ui/features/play/view_models/play_view_model.dart';
import 'package:mahbousa/ui/features/play/views/quick_match_screen.dart';
import 'package:mahbousa/ui/features/play/views/two_player_screen.dart';
import 'package:mahbousa/ui/features/play/widgets/mode_card.dart';
import 'package:mahbousa/ui/features/story/story_flow.dart';

class PlayScreen extends StatefulWidget {
  const PlayScreen({super.key});

  @override
  State<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends State<PlayScreen> {
  late final PlayViewModel _viewModel = PlayViewModel(context.read<StoryRepository>());
  late final AudioRepository _audio = context.read<AudioRepository>();

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  void _push(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  void _openStory() => _push(storyFlowScreen(context.read<StoryRepository>()));

  Future<void> _story() async {
    _audio.play(Sound.door);
    if (!_viewModel.storyStarted) {
      _openStory();
      return;
    }
    final line = _viewModel.continueLine;
    final choice = await showMenuDialog<bool>(
      context,
      title: 'البيت',
      body: line == null ? 'خلصت القصة، والغرف كلها مفتوحة.' : 'وقفت عند: $line',
      actions: [
        ('قصة جديدة', false, false),
        (line == null ? 'الغرف' : 'كمّل', true, true),
      ],
    );
    if (!mounted || choice == null) return;
    if (choice) {
      _openStory();
      return;
    }
    final sure = await showMenuDialog<bool>(
      context,
      title: 'قصة جديدة؟',
      body: 'تقدّمك ونجومك بالقصة رح يروحوا، وبتبلّش من أول باب.',
      actions: [('لا', false, false), ('بلّش من جديد', true, true)],
    );
    if (!mounted || sure != true) return;
    _viewModel.resetStory();
    _openStory();
  }

  void _tap(Widget screen) {
    _audio.play(Sound.click);
    _push(screen);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MenuColors.bg,
      body: DecoratedBox(
        decoration: menuBackdrop,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Sp.l),
            child: Column(
              children: [
                const MenuHeader(title: 'شو بدك تلعب؟'),
                const SizedBox(height: Sp.m),
                Expanded(
                  child: ListenableBuilder(
                    listenable: _viewModel,
                    builder: (context, _) => Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 3,
                          child: ModeCard(
                            key: const Key('play_story'),
                            title: 'القصة',
                            sub: _storySub(),
                            titleSize: 40,
                            glow: true,
                            onTap: _story,
                            art: Image.asset(menuRoomAsset,
                                fit: BoxFit.cover, alignment: const Alignment(-0.4, 0)),
                          ),
                        ),
                        const SizedBox(width: Sp.m),
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: ModeCard(
                                  key: const Key('play_friend'),
                                  title: 'ضد لاعب تاني',
                                  sub: 'نفس الجوال • أونلاين قريبًا',
                                  titleSize: 26,
                                  onTap: () => _tap(const TwoPlayerScreen()),
                                  // صورة الكرت (tool/menu_art.json)، وقبل ما تنعمل: وجّين الأبطال
                                  art: Image.asset('assets/menu/card_two_player.webp',
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, e, s) => const HumansArt()),
                                ),
                              ),
                              const SizedBox(height: Sp.m),
                              Expanded(
                                child: ModeCard(
                                  key: const Key('play_quick'),
                                  title: 'مباراة سريعة',
                                  sub: 'روبو وسكان البيت اللي غلبتهم',
                                  titleSize: 26,
                                  onTap: () => _tap(const QuickMatchScreen()),
                                  art: Image.asset('assets/menu/card_quick_match.webp',
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, e, s) => Image.asset(
                                          avatarAsset(robot, Mood.happy),
                                          fit: BoxFit.cover,
                                          alignment: Alignment.topCenter,
                                          errorBuilder: (context, e, s) =>
                                              const SizedBox.shrink())),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _storySub() {
    final line = _viewModel.continueLine;
    if (line != null) return 'كمّل من عند $line';
    if (_viewModel.storyStarted) return 'خلصت القصة: ارجع على أي غرفة';
    return 'ورثت بيت جدّك... والباب تسكّر وراك';
  }
}

/// تنين من الأبطال جنب بعض (كرت اللعب بين لاعبين): صورتين بيعبّوا الكرت.
class HumansArt extends StatelessWidget {
  const HumansArt({super.key});

  @override
  Widget build(BuildContext context) {
    Widget face(Character c) => Expanded(
          child: Image.asset(avatarAsset(c, Mood.happy),
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              errorBuilder: (context, e, s) => const SizedBox.shrink()),
        );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [face(characters[0]), face(characters[2])],
    );
  }
}
