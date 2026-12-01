import 'package:flutter/material.dart';

import '../audio/sfx.dart';
import '../characters/avatar.dart';
import '../characters/characters.dart';
import '../game/ai.dart';
import '../game/match_controller.dart';
import 'board_theme.dart';
import 'game_screen.dart';

const _bg = Color(0xFF1B1210);
const _panel = Color(0xFF2A1D19);
const _cream = Color(0xFFF3E5C8);
const _muted = Color(0xFFBCAAA4);
const _gold = Color(0xFFFFCA28);

/// آخر اختيار للشخصيات.
final List<int> _lastPick = <int>[0, 1];

class CharacterPickerScreen extends StatefulWidget {
  final GameMode mode;
  final AiLevel level;
  final int target;
  final BoardTheme theme;

  const CharacterPickerScreen({
    super.key,
    required this.mode,
    required this.level,
    required this.target,
    required this.theme,
  });

  @override
  State<CharacterPickerScreen> createState() => _CharacterPickerScreenState();
}

class _CharacterPickerScreenState extends State<CharacterPickerScreen> {
  late final List<int> pick = List<int>.of(_lastPick);
  final List<Mood> _moods = <Mood>[Mood.neutral, Mood.neutral];

  String _label(int player) {
    if (widget.mode == GameMode.vsComputer) {
      return player == 0 ? 'شخصيتك' : 'شخصية الكمبيوتر';
    }
    return player == 0 ? 'الأبيض' : 'الأسود';
  }

  void _choose(int player, int index) {
    setState(() {
      pick[player] = index;
      _moods[player] = Mood.happy;
    });
    final line = CharacterLines.pick(characters[index].id, 'gloat');
    if (line != null) {
      Sfx.voice(line.id);
    } else {
      Sfx.play(Sound.click);
    }
    Future<void>.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _moods[player] = Mood.neutral);
    });
  }

  void _start() {
    Sfx.play(Sound.click);
    _lastPick[0] = pick[0];
    _lastPick[1] = pick[1];
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => GameScreen(
        mode: widget.mode,
        level: widget.level,
        target: widget.target,
        theme: widget.theme,
        players: <Character>[characters[pick[0]], characters[pick[1]]],
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () {
                      Sfx.play(Sound.click);
                      Navigator.of(context).maybePop();
                    },
                    icon: const Icon(Icons.arrow_back),
                    color: _cream,
                  ),
                  const Expanded(
                    child: Text('اختار الشخصيات',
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
                    child: const Text('يلا نلعب 🎲',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ],
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final rowH = (constraints.maxHeight - 8) / 2;
                    return Column(
                      children: [
                        SizedBox(height: rowH, child: _row(0, rowH)),
                        const SizedBox(height: 8),
                        SizedBox(height: rowH, child: _row(1, rowH)),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(int player, double h) {
    final avatarSize = (h - 58).clamp(36.0, 110.0).toDouble();
    return Row(
      children: [
        SizedBox(
          width: 110,
          child: Text(_label(player),
              style: const TextStyle(
                  color: _gold, fontSize: 16, fontWeight: FontWeight.bold)),
        ),
        Expanded(
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: characters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final selected = pick[player] == i;
              final ch = characters[i];
              return GestureDetector(
                onTap: () => _choose(player, i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: avatarSize + 70,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _panel,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: selected ? _gold : const Color(0xFF4E342E),
                        width: selected ? 3 : 1),
                  ),
                  child: Column(
                    children: [
                      AnimatedScale(
                        scale: selected ? 1.0 : 0.85,
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOutBack,
                        child: Avatar(
                          character: ch,
                          mood: selected ? _moods[player] : Mood.neutral,
                          size: avatarSize,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(ch.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: _cream,
                              fontSize: 13,
                              fontWeight: FontWeight.bold)),
                      Text(ch.desc,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _muted, fontSize: 10)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
