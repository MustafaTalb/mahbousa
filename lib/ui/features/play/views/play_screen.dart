// بعد "العب": اختيار المود. القصة أكبر كرت (صوت باب البيت المهجور)، وجنبها ضد لاعب تاني والمباراة السريعة.

import 'package:material_ui/material_ui.dart';

import 'package:provider/provider.dart';

import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';
import 'package:mahbousa/ui/core/images.dart';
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
    final l = context.langNow;
    final line = _viewModel.continueLine(l);
    final choice = await showMenuDialog<bool>(
      context,
      title: l.t('البيت', 'The House'),
      body: line == null
          ? l.t(
              'خلصت القصة، والغرف كلها مفتوحة.', 'You finished the story, and every room is open.')
          : l.t('وقفت عند: $line', 'You stopped at: $line'),
      actions: [
        (l.t('قصة جديدة', 'New story'), false, false),
        (line == null ? l.t('الغرف', 'Rooms') : l.t('كمّل', 'Continue'), true, true),
      ],
    );
    if (!mounted || choice == null) return;
    if (choice) {
      _openStory();
      return;
    }
    final sure = await showMenuDialog<bool>(
      context,
      title: l.t('قصة جديدة؟', 'New story?'),
      body: l.t('تقدّمك ونجومك بالقصة رح يروحوا، وبتبلّش من أول باب.',
          'Your story progress and stars will be lost, and you start again from the first door.'),
      actions: [(l.t('لا', 'No'), false, false), (l.t('بلّش من جديد', 'Start over'), true, true)],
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
                MenuHeader(title: context.lang.t('شو بدك تلعب؟', 'What do you want to play?')),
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
                            title: context.lang.t('القصة', 'The Story'),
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
                                  title: context.lang.t('ضد لاعب تاني', 'Two Players'),
                                  sub: context.lang
                                      .t('نفس الجوال • أونلاين قريبًا', 'Same phone • online soon'),
                                  titleSize: 26,
                                  onTap: () => _tap(const TwoPlayerScreen()),
                                  // صورة الكرت (tool/menu_art.json)، وقبل ما تنعمل: وجّين الأبطال
                                  art: Image(
                                      image: menuCardImage(twoPlayerCardAsset),
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, e, s) => const HumansArt()),
                                ),
                              ),
                              const SizedBox(height: Sp.m),
                              Expanded(
                                child: ModeCard(
                                  key: const Key('play_quick'),
                                  title: context.lang.t('مباراة سريعة', 'Quick Match'),
                                  sub: context.lang.t('روبو وسكان البيت اللي غلبتهم',
                                      'Robo and the residents you have beaten'),
                                  titleSize: 26,
                                  onTap: () => _tap(const QuickMatchScreen()),
                                  art: Image(
                                      image: menuCardImage(quickMatchCardAsset),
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
    final l = context.lang;
    final line = _viewModel.continueLine(l);
    if (line != null) return l.t('كمّل من عند $line', 'Continue from $line');
    if (_viewModel.storyStarted) {
      return l.t('خلصت القصة: ارجع على أي غرفة', 'Story finished: return to any room');
    }
    return l.t('ورثت بيت جدّك... والباب تسكّر وراك',
        "You inherited your grandfather's house... and the door locked behind you");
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
