// زر شاشة اللعب.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/ui/core/widgets/controls.dart';

/// زر بستايل اللعبة (نفس أزرار القوائم)، مع صوت كبسة.
class ActionButton extends StatelessWidget {
  const ActionButton(this.label, this.onTap, {super.key, this.kind = ButtonKind.main});

  final String label;
  final VoidCallback onTap;
  final ButtonKind kind;

  @override
  Widget build(BuildContext context) {
    return MenuButton(
      label,
      kind: kind,
      onPressed: () {
        context.read<AudioRepository>().play(Sound.click);
        onTap();
      },
    );
  }
}
