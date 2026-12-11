// مباراة سريعة: ضد روبو (كلاسيك)، أو ضد أي ساكن غلبته بالقصة (عطاولته وبمستواه ومع لعنته).
// اللي لسا ما غلبته مقفول ومخفي (لا اسم ولا وجه) لحتى ما تنحرق القصة. شيطان العتمة سري: ما بيطلع هون.

import 'package:material_ui/material_ui.dart';

import 'package:provider/provider.dart';

import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/domain/story/chapter.dart';
import 'package:mahbousa/domain/story/difficulty.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';
import 'package:mahbousa/ui/core/widgets/avatar.dart';
import 'package:mahbousa/ui/core/widgets/menu_header.dart';
import 'package:mahbousa/ui/core/widgets/portrait_card.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/ui/features/play/view_models/play_view_model.dart';
import 'package:mahbousa/ui/features/play/widgets/mode_card.dart' show LengthChips;
import 'package:mahbousa/ui/features/setup/views/character_picker_screen.dart';

class QuickMatchScreen extends StatefulWidget {
  const QuickMatchScreen({super.key});

  @override
  State<QuickMatchScreen> createState() => _QuickMatchScreenState();
}

class _QuickMatchScreenState extends State<QuickMatchScreen> {
  late final PlayViewModel _viewModel = PlayViewModel(context.read<StoryRepository>());
  late final AudioRepository _audio = context.read<AudioRepository>();

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  static String _levelName(QuickOpponent o, Lang l) {
    final ch = o.chapter;
    if (ch == null) return l.t('الأصعب', 'Hardest');
    final level = levelName(o.level, l);
    final curses = ch.curses.map((c) => curseName(c, l)).join(' + ');
    return curses.isEmpty ? level : '$level • $curses';
  }

  /// طاولة الساكن إذا موجودة، وإلا الشامي الكلاسيك.
  static BoardTheme _themeOf(QuickOpponent o) {
    final ch = o.chapter;
    if (ch == null) return boardThemes.first;
    return allThemes.firstWhere((t) => t.name == ch.themeName, orElse: () => boardThemes.first);
  }

  void _pick(QuickOpponent o) {
    _audio.play(Sound.click);
    if (!o.unlocked) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          backgroundColor: MenuColors.card,
          duration: const Duration(seconds: 2),
          content: Text(
              context.langNow.t('كمّل القصة لتفتح هالخصم', 'Unlock this opponent in the story'),
              style: MenuText.small(color: MenuColors.bone)),
        ));
      return;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => CharacterPickerScreen(
              mode: GameMode.vsComputer,
              level: o.level,
              target: _viewModel.target,
              theme: _themeOf(o),
              opponent: o.character,
              chapter: o.chapter,
            )));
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
            child: ListenableBuilder(
              listenable: _viewModel,
              builder: (context, _) {
                final opponents = _viewModel.quickOpponents;
                return Column(
                  children: [
                    MenuHeader(
                        title: context.lang
                            .t('مباراة سريعة: اختار خصمك', 'Quick match: pick your opponent')),
                    const SizedBox(height: Sp.m),
                    Expanded(
                      child: LayoutBuilder(builder: (context, c) {
                        final w = (c.maxHeight * 0.72).clamp(140.0, 320.0);
                        return ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: opponents.length,
                          separatorBuilder: (context, i) => const SizedBox(width: Sp.m),
                          itemBuilder: (context, i) {
                            final o = opponents[i];
                            return SizedBox(
                              width: w,
                              child: PortraitCard(
                                key: Key('quick_${o.character.id}'),
                                locked: !o.unlocked,
                                image: o.unlocked ? cardAsset(o.character) : null,
                                imageAlign: const Alignment(0, -0.4),
                                title: o.unlocked
                                    ? o.character.name.of(context.lang)
                                    : context.lang.t('؟؟؟', '???'),
                                titleColor: MenuColors.ember,
                                details: [
                                  CardNote(
                                      o.unlocked
                                          ? _levelName(o, context.lang)
                                          : context.lang
                                              .t('كمّل القصة لتفتحه', 'Unlock in the story'),
                                      maxLines: 1),
                                ],
                                // المقفول كمان بينكبس: بيقول ليش مقفول
                                onTap: () => _pick(o),
                              ),
                            );
                          },
                        );
                      }),
                    ),
                    const SizedBox(height: Sp.m),
                    LengthChips(
                      lengths: PlayViewModel.lengths,
                      selected: _viewModel.target,
                      onSelect: _viewModel.selectTarget,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
