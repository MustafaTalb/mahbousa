import 'package:material_ui/material_ui.dart';

import 'package:provider/provider.dart';

import 'package:mahbousa/ui/core/widgets/portrait_card.dart';
import 'package:mahbousa/ui/core/widgets/menu_header.dart';
import 'package:mahbousa/ui/core/widgets/controls.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/bronze.dart';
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
      // ضحكة الخصم (وجوه الفرح محمّلة من الشاشة الرئيسية)
      precacheAvatars(context, who: <Character>[_demon], moods: const <Mood>[Mood.laugh]);
    }
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  List<int> get pick => _viewModel.picks;

  bool get _vsComputer => widget.mode == GameMode.vsComputer;

  /// الوجه المؤقت على كرت كل لاعب (فرحان لما ينختار) وعلى الخصم (بيضحك لما تكبسه).
  final List<int?> _happy = <int?>[null, null];
  bool _demonLaughs = false;

  Character get _demon => widget.opponent;

  void _choose(int player, int index) {
    setState(() {
      _viewModel.choose(player, index);
      _happy[player] = index;
    });
    Future<void>.delayed(const Duration(milliseconds: 1600), () {
      if (mounted && _happy[player] == index) setState(() => _happy[player] = null);
    });
    final line = _lines.pick(characters[index].id, 'gloat');
    if (line != null) {
      _audio.voice(line.id);
    } else {
      _audio.play(Sound.click);
    }
  }

  void _tapDemon() {
    setState(() => _demonLaughs = true);
    Future<void>.delayed(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _demonLaughs = false);
    });
    final line = _lines.pick(_demon.id, 'gloat');
    if (line != null) {
      _audio.voice(line.id);
    } else {
      _audio.play(Sound.click);
    }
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
    final l = context.lang;
    return Scaffold(
      backgroundColor: MenuColors.bg,
      body: DecoratedBox(
        decoration: menuBackdrop,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Sp.l, Sp.m, Sp.l, Sp.m),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: MenuHeader(
                          title: _vsComputer
                              ? l.t('اختار شخصيتك', 'Choose your character')
                              : l.t('اختار الشخصيات', 'Choose the characters')),
                    ),
                    const SizedBox(width: Sp.m),
                    MenuButton(l.t('يلا نلعب', "Let's play"),
                        kind: ButtonKind.main, onPressed: _start),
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
                            const SizedBox(width: Sp.l),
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
      ),
    );
  }

  /// خصم الكمبيوتر: نفس الكرت، باسمه بالأحمر (بتكبس عليه بيحكي).
  Widget _demonCard(double h) {
    final l = context.lang;
    return SizedBox(
      width: h * 0.72,
      child: PortraitCard(
        key: const Key('picker_demon_card'),
        image: cardAsset(_demon),
        imageAlign: const Alignment(0, -0.4),
        title: _demon.name.of(l),
        titleColor: MenuColors.ember,
        reaction: _demonLaughs ? avatarAsset(_demon, Mood.laugh) : null,
        details: [CardTag(label: l.t('خصمك', 'Your opponent'), color: MenuColors.ash)],
        extra: [CardNote(_demon.desc.of(l), maxLines: 1)],
        onTap: _tapDemon,
      ),
    );
  }

  Widget _row(int player, double h) {
    final l = context.lang;
    final label =
        _vsComputer ? null : (player == 0 ? l.t('الأبيض', 'White') : l.t('الأسود', 'Black'));
    return Row(
      children: [
        if (label != null)
          SizedBox(
            width: 72,
            child: Text(label, style: MenuText.item(18, color: bronzeLight)),
          ),
        Expanded(
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: characters.length,
            separatorBuilder: (_, __) => const SizedBox(width: Sp.m),
            itemBuilder: (context, i) {
              final ch = characters[i];
              return SizedBox(
                width: h * 0.72,
                child: PortraitCard(
                  image: cardAsset(ch),
                  imageAlign: const Alignment(0, -0.35),
                  title: ch.name.of(l),
                  selected: pick[player] == i,
                  reaction: _happy[player] == i ? avatarAsset(ch, Mood.happy) : null,
                  extra: [CardNote(ch.desc.of(l), maxLines: 1)],
                  onTap: () => _choose(player, i),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
