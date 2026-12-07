// ضد لاعب تاني: على نفس الجوال، أو أونلاين (مقفول لهلأ: قريبًا).

import 'package:material_ui/material_ui.dart';

import 'package:provider/provider.dart';

import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';
import 'package:mahbousa/ui/core/widgets/menu_header.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/ui/features/play/view_models/play_view_model.dart';
import 'package:mahbousa/ui/features/play/views/play_screen.dart';
import 'package:mahbousa/ui/features/play/widgets/mode_card.dart';
import 'package:mahbousa/ui/features/setup/views/theme_picker_screen.dart';

class TwoPlayerScreen extends StatefulWidget {
  const TwoPlayerScreen({super.key});

  @override
  State<TwoPlayerScreen> createState() => _TwoPlayerScreenState();
}

class _TwoPlayerScreenState extends State<TwoPlayerScreen> {
  late final PlayViewModel _viewModel = PlayViewModel(context.read<StoryRepository>());

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  void _samePhone() {
    context.read<AudioRepository>().play(Sound.click);
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => ThemePickerScreen(
            mode: GameMode.twoPlayers, level: AiLevel.hard, target: _viewModel.target)));
  }

  void _online() {
    context.read<AudioRepository>().play(Sound.click);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        backgroundColor: MenuColors.card,
        duration: const Duration(seconds: 2),
        content: Text(context.langNow.t('الأونلاين جاي قريبًا', 'Online is coming soon'),
            style: MenuText.small(color: MenuColors.bone)),
      ));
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
                MenuHeader(title: context.lang.t('ضد لاعب تاني', 'Two Players')),
                const SizedBox(height: Sp.m),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: ModeCard(
                          key: const Key('play_same_phone'),
                          title: context.lang.t('على نفس الجوال', 'On the same phone'),
                          sub: context.lang.t('تنين، دور بدور', 'Two of you, taking turns'),
                          onTap: _samePhone,
                          art: const HumansArt(),
                        ),
                      ),
                      const SizedBox(width: Sp.l),
                      Expanded(
                        child: ModeCard(
                          key: const Key('play_online'),
                          title: context.lang.t('أونلاين', 'Online'),
                          sub: context.lang
                              .t('العب مع صاحبك من جواله', 'Play a friend on their phone'),
                          locked: true,
                          badge: context.lang.t('قريبًا', 'Soon'),
                          onTap: _online,
                          art: const Padding(
                            padding: EdgeInsets.only(bottom: Sp.xxl),
                            child: Icon(Icons.public, size: 96, color: Color(0xFF4FC3D7)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Sp.m),
                ListenableBuilder(
                  listenable: _viewModel,
                  builder: (context, _) => LengthChips(
                    lengths: PlayViewModel.lengths,
                    selected: _viewModel.target,
                    onSelect: _viewModel.selectTarget,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
