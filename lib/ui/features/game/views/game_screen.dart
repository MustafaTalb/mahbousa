import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/ui/core/widgets/avatar.dart';
import 'package:flutter/services.dart';

import 'package:provider/provider.dart';

import 'package:mahbousa/data/repositories/achievements_repository.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/data/repositories/lines_repository.dart';
import 'package:mahbousa/data/repositories/settings_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/domain/achievements/achievement.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/ai_player.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/domain/story/ability.dart';
import 'package:mahbousa/domain/story/story_context.dart';
import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/core/widgets/achievement_toast.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_background.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_geometry.dart';
import 'package:mahbousa/ui/features/game/widgets/board/abyss_chains_overlay.dart';
import 'package:mahbousa/ui/features/game/widgets/board/asset_image_builder.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_painter.dart';
import 'package:mahbousa/ui/features/game/widgets/board/chain_art.dart';
import 'package:mahbousa/ui/features/game/widgets/board/checker_sprites.dart';
import 'package:mahbousa/ui/features/game/widgets/board/collapse_overlay.dart';
import 'package:mahbousa/ui/features/game/widgets/board/cellar_candles.dart';
import 'package:mahbousa/ui/features/game/widgets/board/fire_overlay.dart';
import 'package:mahbousa/ui/features/game/widgets/board/web_overlay.dart';
import 'package:mahbousa/ui/features/game/widgets/board/dice.dart';
import 'package:mahbousa/ui/features/game/widgets/candle_flicker.dart';
import 'package:mahbousa/ui/features/game/widgets/game_colors.dart';
import 'package:mahbousa/ui/features/game/widgets/game_hud.dart';
import 'package:mahbousa/ui/features/game/widgets/pause_menu.dart';
import 'package:mahbousa/ui/features/game/widgets/result_overlay.dart';
import 'package:mahbousa/ui/features/game/widgets/side_panel.dart';
import 'package:mahbousa/ui/features/game/widgets/slap_hand.dart';
import 'package:mahbousa/ui/features/game/widgets/speech_bubble.dart';
import 'package:mahbousa/ui/features/game/widgets/story_hud.dart';
import 'package:mahbousa/ui/features/settings/views/settings_screen.dart';

class _Reaction {
  final Mood mood;
  final String? text;
  final int id;

  const _Reaction(this.mood, this.text, this.id);
}

class GameScreen extends StatefulWidget {
  final GameMode mode;
  final AiLevel level;
  final int target;
  final BoardTheme theme;
  final List<Character> players;

  /// دق من وضع القصة (ما بينحفظ).
  final StoryContext? story;

  /// القصة: بعد ما تربح الشوط بينادى لحاله (أو بزر "كمّل") لينقل عالمرحلة الجاية.
  final void Function(BuildContext context)? onStoryContinue;

  const GameScreen({
    super.key,
    required this.mode,
    required this.level,
    required this.target,
    required this.theme,
    required this.players,
    this.story,
    this.onStoryContinue,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  static const int _flightMs = 330;

  late final GameViewModel viewModel;
  late final AudioRepository _audio;
  late final LinesRepository _lines;
  late final SettingsRepository _settings;

  /// طاولة شيخ الشموع: مشهد التوليع أول المباراة (العتمة وعود الكبريت وشموع الطاولة)، أو null.
  AnimationController? _cellar;
  int _cellarCue = 0;

  late final AnimationController _flight;
  late final AnimationController _impact;
  late final AnimationController _overlay;
  late final AnimationController _diceThrow;

  /// سرقة النقلة الرابعة (النبّاش): الإيد بتطلع من التراب وبتسحب الزهرة الرابعة.
  late final AnimationController _steal;

  /// الرابح بيضرب الخسران كف قبل كرت النتيجة.
  late final AnimationController _slap;
  int? _slapWinner;
  static const int _slapMs = 1100;
  late final List<AnimationController> _pop;
  final Random _rng = Random();

  FlightInfo? _flightInfo;
  int? _impactPoint;
  bool _impactBig = false;
  int _impactSeed = 0;
  int _throwFrom = white;
  int _throwSeed = 0;
  final List<_Reaction?> _reactions = <_Reaction?>[null, null];
  int _reactSeq = 0;

  bool _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_precached) return;
    _precached = true;
    // كل تعابير اللاعبين التنين، لحتى ما ترمش الصورة أول ما يتغيّر المزاج
    precacheAvatars(context, who: widget.players);
  }

  @override
  void initState() {
    super.initState();
    _audio = context.read<AudioRepository>();
    _lines = context.read<LinesRepository>();
    _settings = context.read<SettingsRepository>();
    viewModel = GameViewModel(
      mode: widget.mode,
      level: widget.level,
      target: widget.target,
      ai: context.read<AiPlayer>(),
      story: widget.story,
      storyRepo: widget.story == null ? null : context.read<StoryRepository>(),
      achievements: context.read<AchievementsRepository>(),
      lang: () => _settings.textLang,
    );
    viewModel.onEvent = _onEvent;
    // شيخ الشموع: الطاولة بالعتمة، وهو بيولّع شموعها بعود كبريت وحدة ورا التانية.
    if (widget.theme.image == 'shumu') {
      _cellar =
          AnimationController(vsync: this, duration: const Duration(milliseconds: cellarIntroMs))
            ..addListener(_cellarSounds)
            ..addStatusListener((_) {
              if (mounted) setState(() {});
            })
            ..forward();
    }
    // ضد الكمبيوتر (القصة أو روبو): الخصم بيرحّب فيك أول ما تقعد (بعد ما تضوي الشموع).
    if (widget.mode == GameMode.vsComputer) {
      final after = _cellar == null ? 1200 : (cellarIntroMs * cellarLiftFrom).round();
      Future<void>.delayed(Duration(milliseconds: after), () {
        if (mounted) _react(black, 'intro', Mood.laugh, speak: true, speakDelayMs: 200);
      });
    }
    // القصة: موسيقى رعب خاصة بكل ساكن، بصوت واطي.
    final story = widget.story;
    _audio.setInGame(true,
        music: story == null ? null : AudioRepository.storyMusic(story.chapter.id));
    _flight = AnimationController(vsync: this, duration: const Duration(milliseconds: _flightMs));
    _impact = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _overlay = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _diceThrow =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 950), value: 1);
    _slap = AnimationController(vsync: this, duration: const Duration(milliseconds: _slapMs));
    _steal = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000));
    _pop = <AnimationController>[
      AnimationController(vsync: this, duration: const Duration(milliseconds: 600)),
      AnimationController(vsync: this, duration: const Duration(milliseconds: 600)),
    ];
  }

  /// اللوحة الجانبية بتغرق بالعتمة مع الطاولة أول مشهد التوليع.
  Widget _darkPanel(Widget panel) {
    final c = _cellar;
    if (c == null || !_cellarDark) return panel;
    return AbsorbPointer(
      child: Stack(fit: StackFit.expand, children: [
        panel,
        IgnorePointer(
            child: ColoredBox(color: Colors.black.withValues(alpha: cellarDark(c.value)))),
      ]),
    );
  }

  /// أصوات مشهد التوليع: قدحة الكبريت، وولعة كل شمعة.
  void _cellarSounds() {
    final v = _cellar?.value ?? 1;
    final cues = <double>[cellarStrike, ...cellarLights];
    while (_cellarCue < cues.length && v >= cues[_cellarCue]) {
      _audio.play(_cellarCue == 0 ? Sound.match : Sound.ignite);
      _cellarCue++;
    }
  }

  /// المشهد لسا شغّال: الطاولة بالعتمة وما في لمس.
  bool get _cellarDark => (_cellar?.value ?? 1) < cellarLiftTo;

  @override
  void dispose() {
    _cellar?.dispose();
    _audio.setInGame(false);
    viewModel.onEvent = null;
    viewModel.dispose();
    _flight.dispose();
    _impact.dispose();
    _overlay.dispose();
    _diceThrow.dispose();
    _steal.dispose();
    _slap.dispose();
    for (final p in _pop) {
      p.dispose();
    }
    super.dispose();
  }

  bool _continued = false;

  /// المستخدم أكّد الطلعة: الـ pop التاني مسموح.
  bool _leaving = false;

  Future<void> _confirmLeave() async {
    final story = widget.story != null;
    final l = context.langNow;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0E0506),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Sp.m),
          side: const BorderSide(color: MenuColors.cardEdge),
        ),
        title: Text(l.t('بدك تطلع؟', 'Leave?'), style: MenuText.item(24, color: MenuColors.ember)),
        content: Text(
            story
                ? l.t('الدق ما بينحفظ: إذا طلعت هلأ بتعيده من أوله.',
                    "Games aren't saved: leave now and you'll replay this one from the start.")
                : l.t('الشوط ما بينحفظ: إذا طلعت هلأ بيروح وما بتكمّله بعدين.',
                    "Matches aren't saved: leave now and this match is lost."),
            style: MenuText.small(color: MenuColors.bone, size: 17)),
        actions: [
          TextButton(
            onPressed: () {
              _audio.play(Sound.click);
              Navigator.of(context).pop(false);
            },
            child: Text(l.t('ضل والعب', 'Stay'), style: MenuText.item(18, color: MenuColors.dim)),
          ),
          TextButton(
            onPressed: () {
              _audio.play(Sound.click);
              Navigator.of(context).pop(true);
            },
            child: Text(l.t('اطلع', 'Leave'), style: MenuText.item(18, color: MenuColors.ember)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _leaving = true);
    Navigator.of(context).pop();
  }

  /// ربحت مرحلة بالقصة: منكمّل للجاية.
  void _continueStory() {
    final go = widget.onStoryContinue;
    if (_continued || go == null || !mounted) return;
    _continued = true;
    go(context);
  }

  bool get _storyWon =>
      viewModel.isStoryRun &&
      viewModel.phase == Phase.matchOver &&
      (viewModel.starsEarned ?? 0) > 0;

  // ---------- ردود فعل الشخصيات ----------

  /// ردة فعل: الوجه بيتغيّر فورًا. إذا في جملة بتنحكى، الفقاعة بتطلع لحظة ما يبلّش صوتها
  /// (الأصوات بالدور بـ [AudioRepository.voice]، فما حدا بيحكي فوق التاني).
  void _react(int player, String event, Mood mood,
      {bool speak = false, int speakDelayMs = 500, String? fallback}) {
    final ch = widget.players[player];
    final toFemale = widget.players[1 - player].female;
    final line = _lines.pick(ch.id, event, toFemale: toFemale) ??
        (fallback == null ? null : _lines.pick(ch.id, fallback, toFemale: toFemale));
    final id = ++_reactSeq;
    final talking = speak && line != null;
    setState(() => _reactions[player] =
        _Reaction(mood, talking ? null : line?.textOf(_settings.textLang), id));
    _pop[player].forward(from: 0);
    if (!talking) {
      _hideLater(player, id, 3200);
      return;
    }
    final laugh = ch.laughs &&
        (event == 'gloat' ||
            event == 'gloat_deep' ||
            event == 'khashab_win' ||
            event == 'win' ||
            event.startsWith('double'));
    Future<void>.delayed(Duration(milliseconds: speakDelayMs), () {
      if (!mounted) return;
      if (laugh) _audio.voice('laugh_${ch.id}');
      _audio.voice(line.id, onStart: () {
        if (!mounted) return;
        // الفقاعة مع الصوت؛ بس إذا لسا هي آخر ردة فعل لهالشخصية.
        if (_reactions[player]?.id != id) return;
        setState(() => _reactions[player] = _Reaction(mood, line.textOf(_settings.textLang), id));
        _pop[player].forward(from: 0);
        _hideLater(player, id, 3400);
      });
    });
    // إذا الجملة ما انحكت أبدًا (انلغت بالدور)، الوجه بيرجع عادي.
    _hideLater(player, id, speakDelayMs + 9000);
  }

  void _hideLater(int player, int id, int ms) {
    Future<void>.delayed(Duration(milliseconds: ms), () {
      if (!mounted) return;
      if (_reactions[player]?.id == id) {
        setState(() => _reactions[player] = null);
      }
    });
  }

  /// الرد على اللي حكى قبله: هلق الأصوات بالدور، فالرد بيحكي لحاله لما يخلص الأول.
  void _reply(int player, String event, Mood mood,
      {required int firstSpeakMs, required int firstPlayer, String? fallback}) {
    _react(player, event, mood, speak: true, speakDelayMs: firstSpeakMs + 100, fallback: fallback);
  }

  // ---------- أصوات وأنميشن ----------

  /// الإنجازات اللي لسا بدها تطلع (وحدة ورا التانية).
  final List<Achievement> _toasts = <Achievement>[];

  void _showAchievement(Achievement a) {
    final idle = _toasts.isEmpty;
    setState(() => _toasts.add(a));
    if (idle) _nextToast();
  }

  void _nextToast() {
    _audio.play(Sound.ready);
    Future<void>.delayed(const Duration(milliseconds: 3200), () {
      if (!mounted || _toasts.isEmpty) return;
      setState(() => _toasts.removeAt(0));
      if (_toasts.isNotEmpty) {
        Future<void>.delayed(const Duration(milliseconds: 400), () {
          if (mounted) _nextToast();
        });
      }
    });
  }

  void _onEvent(GameEvent e) {
    switch (e.type) {
      case GameEventType.achievement:
        final a = Achievement.values.where((x) => x.name == e.tag).firstOrNull;
        if (a != null) _showAchievement(a);
        break;
      case GameEventType.dice:
        HapticFeedback.mediumImpact();
        _audio.play(Sound.dice);
        _throwFrom = e.player;
        _throwSeed = _rng.nextInt(100000);
        _diceThrow.forward(from: 0);
        if (e.dice.length == 2 && _rng.nextBool()) {
          final a = e.dice[0];
          final b = e.dice[1];
          // كل جوز إلو اسمه (دوبارة للـ 2 و 2 بس)، وشيش بيش إلها جملتها.
          if (a == b) {
            _react(e.player, 'double_$a', Mood.happy,
                speak: true, speakDelayMs: 900, fallback: 'double');
          } else if (a + b == 11) {
            _react(e.player, 'sheshbesh', Mood.happy, speak: true, speakDelayMs: 900);
          }
        }
        break;
      case GameEventType.move:
        if (e.result != null) {
          HapticFeedback.heavyImpact();
        } else {
          HapticFeedback.selectionClick();
        }
        final before = e.before;
        if (before == null || e.moves.isEmpty) break;
        _flightInfo = FlightInfo(e.player, e.moves.first.from, e.moves.last.to, before);
        _flight.forward(from: 0);
        Future<void>.delayed(const Duration(milliseconds: _flightMs), () {
          if (mounted) _land(e, before);
        });
        break;
      case GameEventType.turnEnd:
        // بعد ما تخلص آخر طيرة (الحبسة بتنسجّل بس الحجر ينزل).
        Future<void>.delayed(const Duration(milliseconds: _flightMs + 60), () {
          if (mounted) _talkPins();
        });
        break;
      case GameEventType.abilityReady:
        _audio.play(Sound.ready);
        HapticFeedback.lightImpact();
        break;
      case GameEventType.eaten:
        // الجوع: الحجر المحبوس انأكل ورجع لورا.
        if (e.moves.isEmpty) break;
        _audio.play(Sound.grab);
        HapticFeedback.heavyImpact();
        _impactPoint = e.moves.first.from;
        _impactBig = false;
        _impactSeed++;
        _impact.forward(from: 0);
        _react(black, 'eat', Mood.laugh, speak: true, fallback: 'gloat');
        _reply(white, 'pinned', Mood.shocked, firstSpeakMs: 500, firstPlayer: black);
        break;
      case GameEventType.say:
        final tag = e.tag;
        if (tag == null) break;
        if (tag == 'steal') {
          // بعد ما يوقف الزهر: الإيد بتسرق الزهرة الرابعة، وهو بيضحك وبيحكي.
          _steal.value = 0;
          Future<void>.delayed(const Duration(milliseconds: 950), () {
            if (!mounted) return;
            _steal.forward(from: 0);
            _audio.play(Sound.grab);
          });
          _react(e.player, tag, Mood.laugh, speak: true, speakDelayMs: 1500);
          break;
        }
        if (tag == 'chains') {
          // السلاسل بتطلع من الخشب بعد الحبسة بشوي
          Future<void>.delayed(const Duration(milliseconds: 350), () {
            if (mounted) _audio.play(Sound.pin);
          });
          _react(e.player, tag, Mood.laugh, speak: true, speakDelayMs: 900);
          break;
        }
        if (tag == 'collapse') {
          _react(e.player, tag, Mood.angry, speak: true, speakDelayMs: 1300);
          break;
        }
        if (tag == 'fire') {
          _react(e.player, tag, Mood.laugh, speak: true, speakDelayMs: 900);
          break;
        }
        if (tag == 'forced_release') {
          _react(e.player, tag, Mood.angry, speak: true, speakDelayMs: 300);
          _reply(1 - e.player, 'freed', Mood.happy, firstSpeakMs: 300, firstPlayer: e.player);
          break;
        }
        _react(
            e.player,
            tag,
            switch (tag) {
              'timeout' || 'jar' || 'steal' => Mood.laugh,
              _ => Mood.happy,
            },
            speak: true,
            speakDelayMs: 300);
        break;
      case GameEventType.result:
        final r = e.result;
        if (r == null) break;
        _slapWinner = r.winner;
        _slap.forward(from: 0);
        Future<void>.delayed(Duration(milliseconds: (_slapMs * slapImpact).round()), () {
          if (!mounted) return;
          _audio.play(Sound.slap);
          HapticFeedback.heavyImpact();
        });
        Future<void>.delayed(const Duration(milliseconds: _slapMs), () {
          if (!mounted) return;
          final good = viewModel.mode == GameMode.twoPlayers || r.winner == white;
          _audio.play(good ? Sound.win : Sound.lose);
          _overlay.forward(from: 0);
          // القصة: بعد ما تشوف النجوم شوي، بتنتقل لحالك.
          if (_storyWon && widget.onStoryContinue != null) {
            Future<void>.delayed(const Duration(milliseconds: 4500), _continueStory);
          }
          if (r.kind != WinKind.khashab) {
            _react(r.winner, 'win', Mood.laugh, speak: true, speakDelayMs: 1200);
            _reply(1 - r.winner, 'lose', Mood.sad, firstSpeakMs: 1200, firstPlayer: r.winner);
          }
        });
        break;
    }
  }

  /// شمعة الحريق ضربت الطاولة وولعت.
  void _fireLand() {
    if (!mounted) return;
    _audio.play(Sound.fire);
    HapticFeedback.mediumImpact();
    _impactPoint = null;
    _impactBig = false;
    _impactSeed++;
    _impact.forward(from: 0);
  }

  /// قبضة الشيطان ضربت الطاولة: رجّة قوية.
  void _collapseHit() {
    if (!mounted) return;
    _audio.play(Sound.smash);
    HapticFeedback.heavyImpact();
    _impactPoint = null;
    _impactBig = true;
    _impactSeed++;
    _impact.forward(from: 0);
  }

  void _land(GameEvent e, BoardState before) {
    final to = e.moves.last.to;
    final khashab = e.result?.kind == WinKind.khashab;
    final opp = 1 - e.player;
    final pinnedHere = to != bearOff && before.tc[to] == opp && viewModel.board.pin[to] == opp;
    if (khashab || pinnedHere) {
      _audio.play(khashab ? Sound.khashab : Sound.pin);
      HapticFeedback.heavyImpact();
      _impactPoint = to;
      _impactBig = khashab;
      _impactSeed++;
      _impact.forward(from: 0);
      if (khashab) {
        _react(e.player, 'khashab_win', Mood.laugh, speak: true, speakDelayMs: 900);
        _reply(opp, 'khashab_lose', Mood.shocked, firstSpeakMs: 900, firstPlayer: e.player);
      } else {
        // الحكي بآخر الدور، وبس إذا الحبسة لسا موجودة (إذا فكّها بنفس الدور، كأنه ما صار شي).
        _pendingPins.add((to, e.player));
      }
    } else if (to == bearOff) {
      _audio.play(Sound.bearoff);
    } else {
      _audio.play(Sound.move);
    }
  }

  /// حبسات هالدور (خانة، مين حبس): الحكي عنها بآخر الدور.
  final List<(int, int)> _pendingPins = <(int, int)>[];

  /// آخر الدور: الحبسات اللي لسا موجودة بتنحكى (الأقوى منها، يعني الأقرب لبداية المحبوس).
  void _talkPins() {
    final b = viewModel.board;
    final held = _pendingPins.where((x) => b.tc[x.$1] == x.$2 && b.pin[x.$1] == 1 - x.$2).toList();
    _pendingPins.clear();
    if (held.isEmpty) return;
    held.sort((x, y) => relOf(1 - y.$2, y.$1).compareTo(relOf(1 - x.$2, x.$1)));
    _pinTalk(held.first.$1, held.first.$2);
  }

  /// الاتنين بيحكوا، واحد ورا التاني (مين بيبلّش عشوائي). كل ما كان الحبس أقرب
  /// لخانة بداية المحبوس (جنب اليك، قريب من الخشب) الجملة أقوى.
  void _pinTalk(int to, int pinner) {
    final opp = 1 - pinner;
    final rel = relOf(opp, to);
    final tier = rel >= 18 ? '_deep' : (rel <= 11 ? '_light' : '');
    final deep = tier == '_deep';
    final victimMood = deep ? Mood.shocked : (_rng.nextBool() ? Mood.angry : Mood.shocked);
    final gloatMood = deep ? Mood.laugh : (_rng.nextBool() ? Mood.laugh : Mood.happy);
    void victim({bool first = true}) => first
        ? _react(opp, 'pinned$tier', victimMood, speak: true, fallback: 'pinned')
        : _reply(opp, 'pinned$tier', victimMood,
            firstSpeakMs: 500, firstPlayer: pinner, fallback: 'pinned');
    void gloat({bool first = true}) => first
        ? _react(pinner, 'gloat$tier', gloatMood, speak: true, fallback: 'gloat')
        : _reply(pinner, 'gloat$tier', gloatMood,
            firstSpeakMs: 500, firstPlayer: opp, fallback: 'gloat');
    if (_rng.nextBool()) {
      victim();
      gloat(first: false);
    } else {
      gloat();
      victim(first: false);
    }
  }

  /// زر الإيقاف: اللعب بيوقف وبتطلع القائمة (كمّل، سلّم، عيد الشوط، الإعدادات، اطلع).
  Future<void> _openPause() async {
    final vm = viewModel;
    _audio.play(Sound.click);
    vm.pause();
    final canResign = vm.canResign;
    final label = !canResign
        ? null
        : vm.mode == GameMode.vsComputer
            ? context.langNow.t('سلّم الدق', 'Resign the game')
            : context.langNow.t('${vm.playerName(vm.resigner)} بيسلّم الدق',
                '${vm.playerName(vm.resigner)} resigns the game');
    final res = await showDialog<PauseResult>(
      context: context,
      builder: (_) => PauseMenu(resignLabel: label, resignCost: canResign ? vm.resignCost() : null),
    );
    if (!mounted) return;
    switch (res?.choice ?? PauseChoice.resume) {
      case PauseChoice.resume:
        vm.resume();
      case PauseChoice.resign:
        vm.resign(res!.points);
      case PauseChoice.restart:
        vm.restartMatch();
      case PauseChoice.settings:
        await Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) =>
                SettingsScreen(taunter: widget.story == null ? null : widget.players[black])));
        if (!mounted) return;
        vm.resume();
        await _openPause();
      case PauseChoice.exit:
        vm.resume();
        setState(() => _leaving = true);
        Navigator.of(context).pop();
    }
  }

  // ---------- الزهر ----------

  DieSpec _spec(int value, int player, {bool used = false}) {
    final t = widget.theme;
    return DieSpec(
      value,
      face: player == white ? t.lightBase : t.darkBase,
      pip: player == white ? const Color(0xFF3A2418) : t.rim,
      used: used,
    );
  }

  /// الزهرة الرابعة لسا عم تنسرق (قبل ما يخلص الأنميشن، والزهر لساته زهر السرقة).
  bool get _stealing => viewModel.stolenDie != null && viewModel.isHumanTurn && _steal.value < 1;

  List<DieSpec> _diceSpecs() {
    final c = viewModel;
    final od = c.openingDice;
    if (c.phase == Phase.opening && od != null) {
      return <DieSpec>[_spec(od[0], white), _spec(od[1], black)];
    }
    if (c.d1 == 0) return const <DieSpec>[];
    final p = c.current;
    if (c.d1 == c.d2) {
      // سرقة النقلة الرابعة: بيبينوا 3 بس، والرابعة بتنرسم وهي عم تنسرق (لحد ما يخلص الأنميشن).
      final stolen = c.stolenDie != null && p == white;
      final count = stolen ? 3 : 4;
      final usedCount = count - c.remaining.length;
      return <DieSpec>[
        for (var i = 0; i < count; i++) _spec(c.d1, p, used: i < usedCount),
        if (stolen && _stealing) _spec(c.d1, p),
      ];
    }
    return <DieSpec>[
      _spec(c.d1, p, used: !c.remaining.contains(c.d1)),
      _spec(c.d2, p, used: !c.remaining.contains(c.d2)),
    ];
  }

  // ---------- البناء ----------

  @override
  Widget build(BuildContext context) {
    // الـ PopScope لازم يعيد البناء مع الـ ViewModel (canPop بيتغيّر لما تخلص المباراة).
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, child) => PopScope(
        canPop: _leaving || viewModel.phase == Phase.matchOver,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          await _confirmLeave();
        },
        child: child!,
      ),
      child: Scaffold(
        backgroundColor: GameColors.bg,
        body: Stack(fit: StackFit.expand, children: [
          if (widget.theme.backdrop != null)
            _Backdrop(asset: widget.theme.backdrop!, dark: _cellar),
          SafeArea(
            child: AnimatedBuilder(
              animation: Listenable.merge(<Listenable>[
                viewModel,
                _flight,
                _impact,
                _overlay,
                _diceThrow,
                _steal,
                _slap,
                _pop[0],
                _pop[1],
                if (_cellar != null) _cellar!,
              ]),
              builder: (context, _) {
                return LayoutBuilder(builder: (context, root) {
                  final total = Size(root.maxWidth, root.maxHeight);
                  final box = _boardBox(total);
                  final roll = _rollSpot(total, box);
                  return Stack(children: [
                    Padding(
                      // الطاولة بتاخد كل طول الشاشة (هي محدودة بالطول)، واللوحة بس إلها هامش.
                      padding: const EdgeInsets.symmetric(horizontal: Sp.s),
                      // اللوحة عاليمين والطاولة عاليسار بكل اللغات (الفقاعات والكف محسوبين هيك).
                      child: Row(
                        textDirection: TextDirection.rtl,
                        children: [
                          Container(
                            width: sidePanelWidth(total),
                            padding: const EdgeInsets.symmetric(vertical: Sp.s),
                            child: _darkPanel(SidePanel(
                              viewModel: viewModel,
                              theme: widget.theme,
                              players: widget.players,
                              moods: <Mood>[_moodOf(0), _moodOf(1)],
                              slapT: _slap.isAnimating ? _slap.value : 0,
                              slapWinner: _slapWinner,
                              onPause: _openPause,
                              headerAction: _headerButtons(),
                            )),
                          ),
                          const SizedBox(width: Sp.s),
                          Expanded(
                            child: Padding(
                              // لهب شموع القبو بيطلع فوق حافة الطاولة: إلها هامش فوق.
                              padding:
                                  EdgeInsets.only(top: box.top, left: roll == null ? 0 : box.lead),
                              child: Align(
                                alignment: roll == null ? Alignment.center : Alignment.centerLeft,
                                child: DecoratedBox(
                                    // ظل الطاولة على الأرض
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(box.h * 0.04),
                                      boxShadow: const [
                                        BoxShadow(
                                            color: Color(0xCC000000),
                                            blurRadius: 24,
                                            spreadRadius: 4,
                                            offset: Offset(0, 6)),
                                      ],
                                    ),
                                    child: SizedBox(
                                        width: box.w,
                                        height: box.h,
                                        child: AbsorbPointer(
                                            absorbing: _cellarDark,
                                            child: _boardArea(rollInTray: roll == null)))),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // زر الرمي بين الطاولة واللوحة (لما في محل)
                    if (roll != null && _canRoll && viewModel.resignOffer == null)
                      Positioned(
                        left: roll.left,
                        top: roll.top,
                        child: _rollButton(roll.size),
                      ),
                    _bubble(white, total),
                    _bubble(black, total),
                  ]);
                });
              },
            ),
          ),
        ]),
      ),
    );
  }

  /// حجم الطاولة: كل طول الشاشة (ناقص هامش القبو)، وما بتنمطّ أعرض من صورها.
  ({double w, double h, double top, double lead}) _boardBox(Size total) {
    final top = _cellar != null ? Sp.m : 0.0;
    final room = total.width - 3 * Sp.s - sidePanelWidth(total);
    // عالتابلت المساحة عالية: الطاولة ما بتصير أطول من kMinBoardAspect.
    final h = min(total.height - top, room / kMinBoardAspect);
    final w = min(room, h * kMaxBoardAspect);
    // شوية أرضية بتبين عشمال الطاولة (من المحل الفاضي جنبها)
    return (w: w, h: h, top: top, lead: min(Sp.m, room - w));
  }

  /// محل زر الرمي بين الطاولة واللوحة، أو null إذا ما في محل (بيرجع عالصندوق).
  ({double left, double top, double size})? _rollSpot(
      Size total, ({double w, double h, double top, double lead}) box) {
    final from = Sp.s + box.lead + box.w;
    // بيفوت شوي عحافة اللوحة: بالنص (قد الزر) ما في غير زر الإيقاف والقدرة، وهني ضعاف بالنص.
    final to = total.width - Sp.s - sidePanelWidth(total) + 30;
    final tray = BoardGeometry(Size(box.w, box.h)).trayRect.width;
    final size = min(rollButtonSize(tray), to - from - Sp.xs);
    if (size < 44) return null;
    return (
      left: (from + to - size) / 2,
      top: box.top + box.h / 2 - size / 2,
      size: size,
    );
  }

  bool get _canRoll {
    final vm = viewModel;
    return !_cellarDark &&
        vm.isHumanTurn &&
        ((vm.phase == Phase.opening && vm.openingDice == null) || vm.phase == Phase.waitingRoll);
  }

  Widget _rollButton(double size) {
    final vm = viewModel;
    return RollButton(
      key: const Key('roll_button'),
      size: size,
      onRoll: vm.phase == Phase.opening ? vm.rollOpening : vm.rollDice,
    );
  }

  Widget _boardArea({required bool rollInTray}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final g = BoardGeometry(size);
        final k = _impact.value;
        final amp = _impact.isAnimating ? (_impactBig ? 11.0 : 5.0) : 0.0;
        final dx = sin(k * pi * 10) * amp * (1 - k);
        final dieSize = g.colW * 0.66;
        final rest = Offset(g.leftField.center.dx, size.height / 2);
        final start = Offset(
            size.width + dieSize, _throwFrom == white ? size.height * 0.85 : size.height * 0.15);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Transform.translate(
              offset: Offset(dx, 0),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  final hit = g.hitTest(details.localPosition);
                  if (hit == null) {
                    viewModel.clearSelection();
                  } else if (hit == BoardGeometry.trayHit) {
                    viewModel.onOffTap();
                  } else {
                    viewModel.onPointTap(hit);
                  }
                },
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    BoardBackground(theme: widget.theme, size: size),
                    // الحريق: النار تحت الحجار، والشمعة الواقعة فوقها
                    FireOverlay(
                      fire: viewModel.fire,
                      onLand: _fireLand,
                      // الانهيار: الحفر تحت الحجار، والقبضة والغبرة فوقها
                      child: CollapseOverlay(
                        pits: viewModel.pits,
                        surface: widget.theme.imageFor(size),
                        onImpact: _collapseHit,
                        child: CheckerSpritesBuilder(
                          theme: widget.theme,
                          builder: (context, sprites) => AssetImageBuilder(
                            asset: chainTileAsset,
                            builder: (context, chainTile) => CustomPaint(
                              size: size,
                              painter: BoardPainter(
                                sprites: sprites,
                                chainTile: chainTile,
                                board: viewModel.board,
                                theme: widget.theme,
                                current: viewModel.current,
                                selected: viewModel.selected,
                                selectable: viewModel.selectablePoints,
                                destinations: viewModel.destinations,
                                trail: viewModel.trail,
                                trailPlayer: viewModel.trailPlayer,
                                flight: _flight.isAnimating ? _flightInfo : null,
                                flightT: _flight.value,
                                impactPoint: _impact.isAnimating ? _impactPoint : null,
                                impactT: k,
                                impactBig: _impactBig,
                                impactSeed: _impactSeed,
                                hungerMarks: viewModel.hungerMarks,
                                jar: viewModel.jarPoint == null
                                    ? null
                                    : (viewModel.jarPoint!, viewModel.jarLeft),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // سلاسل الهاوية: بتربط حجارك اللي جنب الحبسة
                    Positioned.fill(
                      child: AbyssChainsOverlay(board: viewModel.board, gripped: viewModel.chained),
                    ),
                    // الشبكة: خيوط عنكبوت، بتنحاك قدامك
                    Positioned.fill(child: WebOverlay(webs: viewModel.webs)),
                    IgnorePointer(
                      child: CustomPaint(
                        size: size,
                        painter: BoardDicePainter(
                          dice: _diceSpecs(),
                          t: _diceThrow.value,
                          steal: _stealing ? _steal.value : null,
                          rest: rest,
                          start: start,
                          dieSize: dieSize,
                          seed: _throwSeed,
                        ),
                      ),
                    ),
                    // بالقصة: ضو شموع بيرجف حوالين الطاولة
                    if (widget.story != null)
                      const Positioned.fill(
                        child: IgnorePointer(
                          child: CandleFlicker(key: Key('candle_flicker')),
                        ),
                      ),
                    // طاولة شيخ الشموع: شموعها المرسومة بالزوايا، بتولع بعود الكبريت أول المباراة وبتضل
                    // مولعة (اللهب بيطلع فوق حدود الطاولة)
                    if (widget.theme.image == 'shumu')
                      Positioned.fill(
                        child: CellarCandles(
                            key: const Key('cellar_candles'),
                            tall: widget.theme.imageFor(size)?.endsWith('_tall.webp') ?? false,
                            intro: _cellar),
                      ),
                  ],
                ),
              ),
            ),
            ..._hud(g, rollInTray: rollInTray),
            ResultOverlay(
              viewModel: viewModel,
              players: widget.players,
              progress: _overlay.value,
              onContinue: widget.onStoryContinue == null ? null : _continueStory,
            ),
            Positioned(
              top: Sp.s,
              left: 0,
              right: 0,
              child: Center(child: AchievementToast(achievement: _toasts.firstOrNull)),
            ),
          ],
        );
      },
    );
  }

  /// فوق الطاولة: زر الرمي بالصندوق، المساعدة بالزاوية، رسالة قصيرة، وعرض التسليم.
  List<Widget> _hud(BoardGeometry g, {required bool rollInTray}) {
    final vm = viewModel;
    final rollSize = rollButtonSize(g.trayRect.width);
    final offer = vm.resignOffer;
    return <Widget>[
      if (rollInTray && _canRoll && offer == null)
        Positioned(
          left: g.trayRect.center.dx - rollSize / 2,
          top: g.trayRect.center.dy - rollSize / 2,
          child: _rollButton(rollSize),
        ),
      if (vm.clockMs > 0)
        Positioned(
          left: g.trayRect.center.dx - 28,
          top: g.trayRect.center.dy - 28,
          child: ClockRing(
              key: const Key('clock_ring'),
              seq: vm.clockSeq,
              ms: vm.clockMs,
              graceMs: GameViewModel.clockGraceMs),
        ),
      // مفتاح ثابت: زر الرمي والمساعدة بيطلعوا وبيختفوا قبلها، وبدونه كانت تنبنى من جديد.
      Positioned.fill(
          key: const Key('notice'),
          child: Center(child: NoticeLabel(text: vm.notice, seq: vm.noticeSeq))),
      if (offer != null)
        Positioned.fill(
          child: Center(
            child: ResignOfferCard(
              key: const Key('resign_offer'),
              offer: offer,
              demon: widget.players[black],
              onAccept: vm.acceptResign,
              onDecline: vm.declineResign,
            ),
          ),
        ),
    ];
  }

  /// زر القدرة (بالقصة) باللوحة الجانبية: زر الإيقاف فوقه والشريط جنبهن.
  Widget Function(Widget pause)? _headerButtons() {
    final vm = viewModel;
    final ability = vm.ability;
    if (ability == null) return null;
    return (pause) => AbilityButton(
          key: const Key('ability_button'),
          leading: pause,
          ability: ability,
          charge: vm.abilityCharge / GameViewModel.abilityChargeMax,
          enabled: vm.canUseAbility,
          onTap: _useAbility,
        );
  }

  Future<void> _useAbility() async {
    final vm = viewModel;
    final before = vm.abilityCharge;
    await _applyAbility(vm);
    // انستعملت: البطل بيحكي جملته.
    if (mounted && vm.abilityCharge < before) {
      _react(white, 'ability', Mood.happy, speak: true, speakDelayMs: 200);
    }
  }

  Future<void> _applyAbility(GameViewModel vm) async {
    switch (vm.ability) {
      case Ability.patience:
        vm.usePatience();
      case Ability.calculation:
        final pick = await pickCalculation(context, vm.d1, vm.d2, vm.calculationChoices);
        if (pick != null && mounted) vm.useCalculation(pick.$1, pick.$2);
      case Ability.daring:
        final v = await pickDaring(context);
        if (v != null && mounted) vm.rollWithDaring(v);
      case Ability.luck:
        vm.rollWithLuck();
      case null:
        break;
    }
  }

  /// أثناء الكف: الرابح معصّب وبعدين بيضحك، والخسران مصدوم بعد الضربة.
  Mood _moodOf(int p) {
    final w = _slapWinner;
    if (_slap.isAnimating && w != null) {
      final hit = _slap.value >= slapImpact;
      if (p == w) return hit ? Mood.laugh : Mood.angry;
      return hit ? Mood.shocked : Mood.neutral;
    }
    return _reactions[p]?.mood ?? Mood.neutral;
  }

  /// فقاعة كلام جنب صورة الشخصية (الأبيض فوق، الأسود تحت).
  Widget _bubble(int player, Size total) {
    final lang = context.lang;
    final r = _reactions[player];
    final text = r?.text;
    Widget child = const SizedBox.shrink(key: ValueKey<String>('empty'));
    if (r != null && text != null) {
      final ch = widget.players[player];
      final demon = ch.isDemon;
      final v = Curves.elasticOut.transform(_pop[player].value);
      child = Transform.scale(
        key: ValueKey<int>(r.id),
        scale: 0.4 + 0.6 * v,
        alignment: Alignment.centerRight,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                constraints: BoxConstraints(maxWidth: total.width * 0.36),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: demon ? const Color(0xF21A0507) : const Color(0xF7FFFFFF),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                      color: demon ? const Color(0xFFFF1744) : GameColors.gold, width: 2.5),
                  boxShadow: [
                    BoxShadow(
                        color: (demon ? const Color(0xFFFF1744) : Colors.black).withAlpha(110),
                        blurRadius: 14),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: lang.isAr ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    Text(ch.name.of(lang),
                        textDirection: lang.isAr ? TextDirection.rtl : TextDirection.ltr,
                        style: TextStyle(
                            fontSize: 11,
                            color: demon ? const Color(0xFFFF8A80) : const Color(0xFF8D6E63),
                            fontWeight: FontWeight.bold)),
                    Text(text,
                        textDirection: lang.isAr ? TextDirection.rtl : TextDirection.ltr,
                        style: TextStyle(
                            fontSize: 18,
                            color: demon ? const Color(0xFFFFEBEE) : const Color(0xFF2B1B12),
                            fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              CustomPaint(
                size: const Size(14, 22),
                painter: TailPainter(demon ? const Color(0xFFFF1744) : GameColors.gold,
                    demon ? const Color(0xF21A0507) : const Color(0xF7FFFFFF)),
              ),
            ],
          ),
        ),
      );
    }
    final isWhite = player == white;
    return Positioned(
      right: sidePanelWidth(total) + 10,
      top: isWhite ? total.height * 0.2 : null,
      bottom: isWhite ? null : total.height * 0.2,
      child: IgnorePointer(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: child,
        ),
      ),
    );
  }
}

/// الأرض اللي تحت الطاولة: صورة بتعبّي الشاشة، مغمّقة شوي عالأطراف لتبين الطاولة.
class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.asset, this.dark});

  final String asset;

  /// مشهد توليع القبو: الأرض كمان بتبلّش بالعتمة.
  final Animation<double>? dark;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(fit: StackFit.expand, children: [
        Image.asset(asset,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
            errorBuilder: (context, error, stack) => const SizedBox.shrink()),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              radius: 1.1,
              colors: [Color(0x33000000), Color(0xB3000000)],
            ),
          ),
        ),
        if (dark != null)
          AnimatedBuilder(
            animation: dark!,
            builder: (context, _) =>
                ColoredBox(color: Colors.black.withValues(alpha: cellarDark(dark!.value))),
          ),
      ]),
    );
  }
}
