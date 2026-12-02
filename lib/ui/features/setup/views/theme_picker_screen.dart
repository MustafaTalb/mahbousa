import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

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

const _bg = Color(0xFF1B1210);
const _panel = Color(0xFF2A1D19);
const _cream = Color(0xFFF3E5C8);
const _muted = Color(0xFFBCAAA4);
const _gold = Color(0xFFFFCA28);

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
      backgroundColor: _bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Sp.l),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () {
                      _audio.play(Sound.click);
                      Navigator.of(context).maybePop();
                    },
                    icon: const Icon(Icons.arrow_back),
                    color: _cream,
                  ),
                  const Expanded(
                    child: Text('اختار شكل الطاولة',
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: _cream)),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _gold,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 22, vertical: 12),
                    ),
                    onPressed: _start,
                    child: const Text('التالي ←',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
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
                      itemBuilder: (context, k) =>
                          _card(shown[k], cardW),
                    );
                  },
                ),
              ),
            ],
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
          color: _panel,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: selected ? _gold : const Color(0xFF4E342E),
              width: selected ? 3 : 1),
          boxShadow: selected
              ? [BoxShadow(color: _gold.withAlpha(90), blurRadius: 16)]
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
                            hint: const <Move>[],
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
                  child: Text(theme.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: _cream,
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                ),
                if (selected)
                  const Icon(Icons.check_circle, color: _gold, size: 20),
              ],
            ),
            Text(theme.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
