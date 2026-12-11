import 'package:material_ui/material_ui.dart';

import 'package:provider/provider.dart';

import 'package:mahbousa/ui/core/widgets/menu_header.dart';
import 'package:mahbousa/ui/core/widgets/controls.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/bronze.dart';
import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/data/repositories/settings_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/ui/features/setup/view_models/theme_picker_view_model.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_background.dart';
import 'package:mahbousa/ui/features/game/widgets/board/checker_sprites.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_painter.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/features/setup/views/character_picker_screen.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';

/// آخر شكل اختاره اللاعب.

class ThemePickerScreen extends StatefulWidget {
  final GameMode mode;
  final AiLevel level;
  final int target;

  const ThemePickerScreen({
    super.key,
    required this.mode,
    required this.level,
    required this.target,
  });

  @override
  State<ThemePickerScreen> createState() => _ThemePickerScreenState();
}

class _ThemePickerScreenState extends State<ThemePickerScreen> {
  late final ThemePickerViewModel _viewModel =
      ThemePickerViewModel(context.read<SettingsRepository>(), context.read<StoryRepository>());
  late final AudioRepository _audio = context.read<AudioRepository>();

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  static final BoardState _sample = _makeSample();

  static BoardState _makeSample() {
    final s = BoardState.empty();
    s.tc[23] = white;
    s.cnt[23] = 8;
    s.tc[17] = white;
    s.cnt[17] = 3;
    s.tc[13] = white;
    s.cnt[13] = 2;
    s.tc[8] = white;
    s.cnt[8] = 1;
    s.tc[0] = black;
    s.cnt[0] = 9;
    s.tc[6] = black;
    s.cnt[6] = 3;
    s.tc[10] = black;
    s.cnt[10] = 2;
    s.tc[15] = black;
    s.cnt[15] = 1;
    s.pin[15] = white;
    return s;
  }

  void _start() {
    _audio.play(Sound.click);
    _viewModel.confirm();
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => CharacterPickerScreen(
        mode: widget.mode,
        level: widget.level,
        target: widget.target,
        theme: _viewModel.theme,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) => Scaffold(
        backgroundColor: MenuColors.bg,
        body: DecoratedBox(
          decoration: menuBackdrop,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(Sp.l),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: MenuHeader(
                            title: context.lang.t('اختار شكل الطاولة', 'Choose a board')),
                      ),
                      const SizedBox(width: Sp.m),
                      MenuButton(context.lang.t('التالي', 'Next'),
                          kind: ButtonKind.main, onPressed: _start),
                    ],
                  ),
                  const SizedBox(height: Sp.m),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        // الاسم والوصف تحت حوالي 56، والباقي للمعاينة
                        final previewH = (constraints.maxHeight - 72).clamp(40.0, 600.0);
                        final cardW = previewH * 1.7 + Sp.m;
                        final shown = _viewModel.available;
                        return ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: shown.length,
                          separatorBuilder: (_, __) => const SizedBox(width: Sp.m),
                          itemBuilder: (context, k) => _card(shown[k], cardW),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(int i, double w) {
    final theme = pickerThemes[i];
    final selected = _viewModel.selected == i;
    return GestureDetector(
      onTap: () {
        _audio.play(Sound.click);
        _viewModel.select(i);
      },
      onDoubleTap: () {
        _viewModel.select(i);
        _start();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: w,
        padding: const EdgeInsets.all(Sp.s),
        decoration: BoxDecoration(
          color: MenuColors.card,
          borderRadius: BorderRadius.circular(Sp.s + 2),
          border: Border.all(color: selected ? bronzeLight : bronzeDeep, width: selected ? 2.5 : 1),
          boxShadow: selected
              ? [BoxShadow(color: bronzeLight.withValues(alpha: 0.4), blurRadius: 18)]
              : const <BoxShadow>[],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, c) {
                  final size = Size(c.maxWidth, c.maxHeight);
                  return Stack(
                    children: [
                      BoardBackground(theme: theme, size: size),
                      CheckerSpritesBuilder(
                        theme: theme,
                        builder: (context, sprites) => CustomPaint(
                          size: size,
                          painter: BoardPainter(
                            sprites: sprites,
                            board: _sample,
                            theme: theme,
                            current: white,
                            selected: null,
                            selectable: const <int>{},
                            destinations: const <int>{},
                            trail: const <Move>[],
                            trailPlayer: black,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: Sp.s),
            Row(
              children: [
                Expanded(
                  child: Text(theme.label(context.lang),
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: MenuText.item(18)),
                ),
                if (selected) const Icon(Icons.check_circle, color: bronzeLight, size: 20),
              ],
            ),
            Text(theme.sub(context.lang),
                maxLines: 1, overflow: TextOverflow.ellipsis, style: MenuText.small(size: 13)),
          ],
        ),
      ),
    );
  }
}
