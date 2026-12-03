// زر شاشة اللعب.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/ui/features/game/widgets/game_colors.dart';

/// زر بستايل اللعبة، مع صوت كبسة.
class ActionButton extends StatelessWidget {
  const ActionButton(this.label, this.onTap, {super.key, this.color = GameColors.gold});

  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.black,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      ),
      onPressed: () {
        context.read<AudioRepository>().play(Sound.click);
        onTap();
      },
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }
}
