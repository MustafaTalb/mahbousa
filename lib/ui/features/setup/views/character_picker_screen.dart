import 'package:material_ui/material_ui.dart';

import 'package:provider/provider.dart';

import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/data/repositories/lines_repository.dart';
import 'package:mahbousa/data/repositories/settings_repository.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/domain/story/chapter.dart';
import 'package:mahbousa/domain/story/story_context.dart';
import 'package:mahbousa/ui/core/widgets/avatar.dart';
import 'package:mahbousa/ui/features/setup/view_models/character_picker_view_model.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/features/game/views/game_screen.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_background.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';

const _bg = Color(0xFF1B1210);
const _panel = Color(0xFF2A1D19);
const _cream = Color(0xFFF3E5C8);
const _muted = Color(0xFFBCAAA4);
const _gold = Color(0xFFFFCA28);

/// آخر اختيار للشخصيات.

class CharacterPickerScreen extends StatefulWidget {
  final GameMode mode;
  final AiLevel level;
  final int target;
  final BoardTheme theme;

  /// خصم الكمبيوتر (روبو، أو ساكن غلبته بالقصة).
  final Character opponent;

  /// فصل الساكن (مباراة سريعة ضد ساكن غلبته): بتلعب مع لعنته وبقدرة بطلك.
  final Chapter? chapter;

  const CharacterPickerScreen({
    super.key,
    required this.mode,
    required this.level,
    required this.target,
    required this.theme,
    this.opponent = robot,
    this.chapter,
  });

  @override
  State<CharacterPickerScreen> createState() => _CharacterPickerScreenState();
}

class _CharacterPickerScreenState extends State<CharacterPickerScreen> {
  late final CharacterPickerViewModel _viewModel =
      CharacterPickerViewModel(context.read<SettingsRepository>());
  late final AudioRepository _audio = context.read<AudioRepository>();
  late final LinesRepository _lines = context.read<LinesRepository>();

  bool _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      precacheTheme(context, widget.theme);
    }
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  List<int> get pick => _viewModel.picks;
  final List<Mood> _moods = <Mood>[Mood.neutral, Mood.neutral];
  Mood _demonMood = Mood.neutral;

  bool get _vsComputer => widget.mode == GameMode.vsComputer;

  Character get _demon => widget.opponent;

  void _choose(int player, int index) {
    _viewModel.choose(player, index);
    setState(() => _moods[player] = Mood.happy);
    final line = _lines.pick(characters[index].id, 'gloat');
    if (line != null) {
      _audio.voice(line.id);
    } else {
      _audio.play(Sound.click);
    }
    Future<void>.delayed(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _moods[player] = Mood.neutral);
    });
  }

  void _tapDemon() {
    setState(() => _demonMood = Mood.laugh);
    final line = _lines.pick(_demon.id, 'gloat');
    if (line != null) {
      _audio.voice(line.id);
    } else {
      _audio.play(Sound.click);
    }
    Future<void>.delayed(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _demonMood = Mood.neutral);
    });
  }

  void _start() {
    _audio.play(Sound.click);
    _viewModel.confirm();
    final players = <Character>[
      characters[pick[0]],
      _vsComputer ? _demon : characters[pick[1]],
    ];
    // اللعبة فوق الشاشة الرئيسية مباشرة: الرجوع منها بيوصل عالقائمة.
    Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => GameScreen(
            mode: widget.mode,
            level: widget.level,
            target: widget.target,
            theme: widget.theme,
            players: players,
            story: widget.chapter == null
                ? null
                : StoryContext(
                    chapter: widget.chapter!, hero: players[0], level: widget.level, quick: true),
          ),
        ),
        (route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Sp.l, vertical: Sp.m),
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
                  Expanded(
                    child: Text(
                        _vsComputer
                            ? context.lang.t('اختار شخصيتك', 'Choose your character')
                            : context.lang.t('اختار الشخصيات', 'Choose the characters'),
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold, color: _cream)),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, Sp.touch),
                      backgroundColor: _gold,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                    ),
                    onPressed: _start,
                    child: Text(context.lang.t('يلا نلعب', "Let's play"),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ],
              ),
              const SizedBox(height: Sp.m),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (_vsComputer) {
                      return Row(
                        children: [
                          Expanded(child: _row(0, constraints.maxHeight)),
                          const SizedBox(width: Sp.m),
                          _demonCard(constraints.maxHeight),
                        ],
                      );
                    }
                    final rowH = (constraints.maxHeight - Sp.s) / 2;
                    return Column(
                      children: [
                        SizedBox(height: rowH, child: _row(0, rowH)),
                        const SizedBox(height: Sp.s),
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

  Widget _demonCard(double h) {
    final size = (h - 100).clamp(48.0, 200.0).toDouble();
    return GestureDetector(
      key: const Key('picker_demon_card'),
      onTap: _tapDemon,
      child: Container(
        width: size + Sp.xl,
        padding: const EdgeInsets.all(Sp.s),
        decoration: BoxDecoration(
          color: const Color(0xFF0E1A1F),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF4FC3D7), width: 2),
          boxShadow: const [
            BoxShadow(color: Color(0x554FC3D7), blurRadius: 18),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(context.lang.t('خصمك', 'Your opponent'),
                style: const TextStyle(color: Color(0xFF9FE3EE), fontSize: 13)),
            const SizedBox(height: Sp.xs),
            Flexible(
              child: FittedBox(
                child: Avatar(character: _demon, mood: _demonMood, size: size, circle: false),
              ),
            ),
            const SizedBox(height: Sp.xs),
            Text(_demon.name.of(context.lang),
                style: const TextStyle(
                    color: Color(0xFF4FC3D7), fontSize: 17, fontWeight: FontWeight.bold)),
            Text(_demon.desc.of(context.lang),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _muted, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _row(int player, double h) {
    final avatarSize = (h - 72).clamp(36.0, 150.0).toDouble();
    final label = _vsComputer
        ? null
        : (player == 0 ? context.lang.t('الأبيض', 'White') : context.lang.t('الأسود', 'Black'));
    return Row(
      children: [
        if (label != null)
          SizedBox(
            width: 70,
            child: Text(label,
                style: const TextStyle(color: _gold, fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        Expanded(
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: characters.length,
            separatorBuilder: (_, __) => const SizedBox(width: Sp.m),
            itemBuilder: (context, i) {
              final selected = pick[player] == i;
              final ch = characters[i];
              return GestureDetector(
                onTap: () => _choose(player, i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: avatarSize + Sp.l,
                  padding: const EdgeInsets.all(Sp.s),
                  decoration: BoxDecoration(
                    color: _panel,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: selected ? _gold : const Color(0xFF4E342E), width: selected ? 3 : 1),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: FittedBox(
                          child: AnimatedScale(
                            scale: selected ? 1.0 : 0.88,
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOutBack,
                            child: Avatar(
                              character: ch,
                              mood: selected ? _moods[player] : Mood.neutral,
                              size: avatarSize,
                              circle: false,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: Sp.xs),
                      Text(ch.name.of(context.lang),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: _cream, fontSize: 13, fontWeight: FontWeight.bold)),
                      Text(ch.desc.of(context.lang),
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
