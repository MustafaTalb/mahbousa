// اختيار الشيطان (المستوى)، وبعدها اختيار شخصيتك.

import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/ui/core/widgets/avatar.dart';
import 'package:mahbousa/ui/core/widgets/menu_header.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/features/setup/views/character_picker_screen.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';

class DemonPickScreen extends StatelessWidget {
  final int target;

  const DemonPickScreen({super.key, required this.target});

  static const List<String> _levelNames = <String>['سهل', 'متوسط', 'محترف'];

  void _pick(BuildContext context, AiLevel level) {
    context.read<AudioRepository>().play(Sound.click);
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => CharacterPickerScreen(
        mode: GameMode.vsComputer,
        level: level,
        target: target,
        theme: infernalThemes[level.index],
      ),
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
                const MenuHeader(title: 'اختار خصمك'),
                const SizedBox(height: Sp.m),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final level in AiLevel.values) ...[
                        if (level.index > 0) const SizedBox(width: Sp.m),
                        Expanded(
                          child: _DemonCard(
                            key: Key('demon_${level.name}'),
                            demon: demonFor(level),
                            levelName: _levelNames[level.index],
                            onTap: () => _pick(context, level),
                          ),
                        ),
                      ],
                    ],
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

class _DemonCard extends StatefulWidget {
  final Character demon;
  final String levelName;
  final VoidCallback onTap;

  const _DemonCard({super.key, required this.demon, required this.levelName, required this.onTap});

  @override
  State<_DemonCard> createState() => _DemonCardState();
}

class _DemonCardState extends State<_DemonCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.demon;
    return Semantics(
      button: true,
      label: '${d.name}، ${widget.levelName}',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(Sp.m),
          decoration: BoxDecoration(
            color: MenuColors.card,
            borderRadius: BorderRadius.circular(Sp.m),
            border: Border.all(
                color: _down ? MenuColors.ember : const Color(0xFF5A1010), width: 2),
            boxShadow: [
              BoxShadow(
                  color: const Color(0xFFFF1744).withValues(alpha: _down ? 0.45 : 0.18),
                  blurRadius: 20),
            ],
          ),
          child: LayoutBuilder(builder: (context, c) {
            // النص تحت حوالي 72، والصورة بتاخد الباقي
            final size = (c.maxHeight - 72).clamp(0.0, c.maxWidth).clamp(0.0, 200.0);
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (size >= 40)
                  Avatar(
                    character: d,
                    mood: _down ? Mood.laugh : Mood.neutral,
                    size: size,
                    circle: false,
                  ),
                const SizedBox(height: Sp.s),
                Text(d.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MenuText.item(22, color: MenuColors.ember)),
                Text('${widget.levelName} • ${d.desc}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MenuText.small(color: MenuColors.ash, size: 14)),
              ],
            );
          }),
        ),
      ),
    );
  }
}
