import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:mahbousa/audio/music.dart';
import 'package:mahbousa/audio/sfx.dart';
import 'package:mahbousa/ui/core/widgets/avatar.dart';
import 'package:mahbousa/characters/characters.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';
import 'package:mahbousa/settings/saved_match.dart';
import 'package:mahbousa/ui/features/game/widgets/board/board_painter.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';
import 'package:mahbousa/ui/features/game/widgets/board/dice.dart';
import 'package:mahbousa/ui/features/settings/views/settings_screen.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';

const _bg = Color(0xFF1B1210);
const _panel = Color(0xFF2A1D19);
const _cream = Color(0xFFF3E5C8);
const _muted = Color(0xFFBCAAA4);
const _gold = Color(0xFFFFCA28);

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

  /// شوط محفوظ نكمّله (من [SavedMatch]).
  final Map<String, dynamic>? resume;

  const GameScreen({
    super.key,
    required this.mode,
    required this.level,
    required this.target,
    required this.theme,
    required this.players,
    this.resume,
  });

  /// بيبني شاشة اللعب من شوط محفوظ، أو null إذا الحفظ مش صالح.
  static GameScreen? fromSaved(Map<String, dynamic> data) {
    final info = MatchController.peek(data);
    if (info == null) return null;
    try {
      final themeName = data['theme'] as String;
      final theme = <BoardTheme>[...boardThemes, ...infernalThemes]
          .firstWhere((t) => t.name == themeName);
      final ids = (data['players'] as List<dynamic>).cast<String>();
      final all = <Character>[...characters, ...demons];
      final players = <Character>[
        for (final id in ids) all.firstWhere((c) => c.id == id),
      ];
      if (players.length != 2) return null;
      return GameScreen(
        mode: info.mode,
        level: info.level,
        target: info.target,
        theme: theme,
        players: players,
        resume: data,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  static const int _flightMs = 330;

  late final MatchController ctrl;
  late final AnimationController _flight;
  late final AnimationController _impact;
  late final AnimationController _overlay;
  late final AnimationController _diceThrow;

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

  @override
  void initState() {
    super.initState();
    ctrl = MatchController(
        mode: widget.mode,
        level: widget.level,
        target: widget.target,
        resume: widget.resume);
    ctrl.onEvent = _onEvent;
    ctrl.onSave = (snap) => SavedMatch.save(snap == null
        ? null
        : <String, dynamic>{
            ...snap,
            'theme': widget.theme.name,
            'players': <String>[for (final p in widget.players) p.id],
          });
    // بعد أول فريم: الحفظ بيحدّث الشاشة الرئيسية، وما بصير نعمل هيك وقت البناء.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ctrl.saveNow();
    });
    Music.setInGame(true);
    _flight = AnimationController(
        vsync: this, duration: const Duration(milliseconds: _flightMs));
    _impact = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _overlay = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _diceThrow = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 950), value: 1);
    _slap = AnimationController(
        vsync: this, duration: const Duration(milliseconds: _slapMs));
    _pop = <AnimationController>[
      AnimationController(vsync: this, duration: const Duration(milliseconds: 600)),
      AnimationController(vsync: this, duration: const Duration(milliseconds: 600)),
    ];
    // رجعنا على شاشة نتيجة دق: نعرضها فورًا.
    if (ctrl.phase == Phase.gameOver || ctrl.phase == Phase.matchOver) {
      _overlay.value = 1;
    }
  }

  @override
  void dispose() {
    Music.setInGame(false);
    ctrl.onEvent = null;
    ctrl.onSave = null;
    ctrl.dispose();
    _flight.dispose();
    _impact.dispose();
    _overlay.dispose();
    _diceThrow.dispose();
    _slap.dispose();
    for (final p in _pop) {
      p.dispose();
    }
    super.dispose();
  }

  // ---------- ردود فعل الشخصيات ----------

  void _react(int player, String event, Mood mood,
      {bool speak = false, int speakDelayMs = 500}) {
    final ch = widget.players[player];
    final line = CharacterLines.pick(ch.id, event);
    final id = ++_reactSeq;
    setState(() => _reactions[player] = _Reaction(mood, line?.text, id));
    _pop[player].forward(from: 0);
    var delay = speakDelayMs;
    if (speak &&
        ch.isDemon &&
        (event == 'gloat' || event == 'khashab_win' || event == 'win' || event == 'double')) {
      Future<void>.delayed(Duration(milliseconds: speakDelayMs), () {
        if (mounted) Sfx.voice('laugh_${ch.id}');
      });
      delay += 2200;
    }
    if (speak && line != null) {
      Future<void>.delayed(Duration(milliseconds: delay), () {
        if (mounted) Sfx.voice(line.id);
      });
    }
    Future<void>.delayed(Duration(milliseconds: 3200 + (ch.isDemon ? 1500 : 0)), () {
      if (!mounted) return;
      if (_reactions[player]?.id == id) {
        setState(() => _reactions[player] = null);
      }
    });
  }

  // ---------- أصوات وأنميشن ----------

  void _onEvent(GameEvent e) {
    switch (e.type) {
      case GameEventType.dice:
        Sfx.play(Sound.dice);
        _throwFrom = e.player;
        _throwSeed = _rng.nextInt(100000);
        _diceThrow.forward(from: 0);
        if (e.dice.length == 2 && e.dice[0] == e.dice[1] && _rng.nextBool()) {
          _react(e.player, 'double', Mood.happy, speak: true, speakDelayMs: 900);
        }
        break;
      case GameEventType.move:
        final before = e.before;
        if (before == null || e.moves.isEmpty) break;
        _flightInfo =
            FlightInfo(e.player, e.moves.first.from, e.moves.last.to, before);
        _flight.forward(from: 0);
        Future<void>.delayed(const Duration(milliseconds: _flightMs), () {
          if (mounted) _land(e, before);
        });
        break;
      case GameEventType.result:
        final r = e.result;
        if (r == null) break;
        _slapWinner = r.winner;
        _slap.forward(from: 0);
        Future<void>.delayed(Duration(milliseconds: (_slapMs * _slapImpact).round()), () {
          if (!mounted) return;
          Sfx.play(Sound.slap);
          HapticFeedback.heavyImpact();
        });
        Future<void>.delayed(const Duration(milliseconds: _slapMs), () {
          if (!mounted) return;
          final good = ctrl.mode == GameMode.twoPlayers || r.winner == white;
          Sfx.play(good ? Sound.win : Sound.lose);
          _overlay.forward(from: 0);
          if (r.kind != WinKind.khashab) {
            _react(r.winner, 'win', Mood.laugh, speak: true, speakDelayMs: 1200);
            _react(1 - r.winner, 'lose', Mood.sad);
          }
        });
        break;
    }
  }

  void _land(GameEvent e, BoardState before) {
    final to = e.moves.last.to;
    final khashab = e.result?.kind == WinKind.khashab;
    final opp = 1 - e.player;
    final pinnedHere =
        to != bearOff && before.tc[to] == opp && ctrl.board.pin[to] == opp;
    if (khashab || pinnedHere) {
      Sfx.play(khashab ? Sound.khashab : Sound.pin);
      HapticFeedback.heavyImpact();
      _impactPoint = to;
      _impactBig = khashab;
      _impactSeed++;
      _impact.forward(from: 0);
      if (khashab) {
        _react(e.player, 'khashab_win', Mood.laugh, speak: true, speakDelayMs: 900);
        _react(opp, 'khashab_lose', Mood.shocked);
      } else {
        final victimSpeaks = _rng.nextBool();
        _react(opp, 'pinned', _rng.nextBool() ? Mood.angry : Mood.shocked,
            speak: victimSpeaks);
        _react(e.player, 'gloat', _rng.nextBool() ? Mood.laugh : Mood.happy,
            speak: !victimSpeaks);
      }
    } else if (to == bearOff) {
      Sfx.play(Sound.bearoff);
    } else {
      Sfx.play(Sound.move);
    }
  }

  void _openSettings() {
    Sfx.play(Sound.click);
    Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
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

  List<DieSpec> _diceSpecs() {
    final c = ctrl;
    final od = c.openingDice;
    if (c.phase == Phase.opening && od != null) {
      return <DieSpec>[_spec(od[0], white), _spec(od[1], black)];
    }
    if (c.d1 == 0) return const <DieSpec>[];
    final p = c.current;
    if (c.d1 == c.d2) {
      final usedCount = 4 - c.remaining.length;
      return <DieSpec>[
        for (var i = 0; i < 4; i++) _spec(c.d1, p, used: i < usedCount),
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
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[
            ctrl,
            _flight,
            _impact,
            _overlay,
            _diceThrow,
            _slap,
            _pop[0],
            _pop[1],
          ]),
          builder: (context, _) {
            return LayoutBuilder(builder: (context, root) {
              final total = Size(root.maxWidth, root.maxHeight);
              return Stack(children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  SizedBox(
                    width: _panelWidth,
                    child: _SidePanel(
                      ctrl: ctrl,
                      theme: widget.theme,
                      players: widget.players,
                      moods: <Mood>[_moodOf(0), _moodOf(1)],
                      slapT: _slap.isAnimating ? _slap.value : 0,
                      slapWinner: _slapWinner,
                      onSettings: _openSettings,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: _boardArea()),
                ],
              ),
            ),
            _bubble(white, total),
            _bubble(black, total),
          ]);
            });
          },
        ),
      ),
    );
  }

  Widget _boardArea() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final g = BoardGeometry(size);
        final k = _impact.value;
        final amp = _impact.isAnimating ? (_impactBig ? 11.0 : 5.0) : 0.0;
        final dx = sin(k * pi * 10) * amp * (1 - k);
        final dieSize = g.colW * 0.66;
        final rest = Offset(g.leftField.center.dx, size.height / 2);
        final start = Offset(size.width + dieSize,
            _throwFrom == white ? size.height * 0.85 : size.height * 0.15);
        return Stack(
          children: [
            Transform.translate(
              offset: Offset(dx, 0),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  final hit = g.hitTest(details.localPosition);
                  if (hit == null) {
                    ctrl.clearSelection();
                  } else if (hit == BoardGeometry.trayHit) {
                    ctrl.onOffTap();
                  } else {
                    ctrl.onPointTap(hit);
                  }
                },
                child: Stack(
                  children: [
                    RepaintBoundary(
                      child: CustomPaint(
                        size: size,
                        painter: BoardBackgroundPainter(widget.theme),
                      ),
                    ),
                    CustomPaint(
                      size: size,
                      painter: BoardPainter(
                        board: ctrl.board,
                        theme: widget.theme,
                        current: ctrl.current,
                        selected: ctrl.selected,
                        selectable: ctrl.selectablePoints,
                        destinations: ctrl.destinations,
                        hint: ctrl.hint,
                        trail: ctrl.trail,
                        trailPlayer: ctrl.trailPlayer,
                        flight: _flight.isAnimating ? _flightInfo : null,
                        flightT: _flight.value,
                        impactPoint: _impact.isAnimating ? _impactPoint : null,
                        impactT: k,
                        impactBig: _impactBig,
                        impactSeed: _impactSeed,
                      ),
                    ),
                    IgnorePointer(
                      child: CustomPaint(
                        size: size,
                        painter: BoardDicePainter(
                          dice: _diceSpecs(),
                          t: _diceThrow.value,
                          rest: rest,
                          start: start,
                          dieSize: dieSize,
                          seed: _throwSeed,
                        ),
                      ),
                    ),
                    // ضد الشيطان: ضو شموع بيرجف حوالين الطاولة
                    if (widget.mode == GameMode.vsComputer)
                      const Positioned.fill(
                        child: IgnorePointer(
                          child: _CandleFlicker(key: Key('candle_flicker')),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            _resultOverlay(context),
          ],
        );
      },
    );
  }

  static const double _panelWidth = 215;

  /// أثناء الكف: الرابح معصّب وبعدين بيضحك، والخسران مصدوم بعد الضربة.
  Mood _moodOf(int p) {
    final w = _slapWinner;
    if (_slap.isAnimating && w != null) {
      final hit = _slap.value >= _slapImpact;
      if (p == w) return hit ? Mood.laugh : Mood.angry;
      return hit ? Mood.shocked : Mood.neutral;
    }
    return _reactions[p]?.mood ?? Mood.neutral;
  }

  /// فقاعة كلام جنب صورة الشخصية (الأبيض فوق، الأسود تحت).
  Widget _bubble(int player, Size total) {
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
                      color: demon ? const Color(0xFFFF1744) : _gold, width: 2.5),
                  boxShadow: [
                    BoxShadow(
                        color: (demon ? const Color(0xFFFF1744) : Colors.black)
                            .withAlpha(110),
                        blurRadius: 14),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(ch.name,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                            fontSize: 11,
                            color: demon ? const Color(0xFFFF8A80) : const Color(0xFF8D6E63),
                            fontWeight: FontWeight.bold)),
                    Text(text,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                            fontSize: 18,
                            color: demon ? const Color(0xFFFFEBEE) : const Color(0xFF2B1B12),
                            fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              CustomPaint(
                size: const Size(14, 22),
                painter: _TailPainter(
                    demon ? const Color(0xFFFF1744) : _gold,
                    demon ? const Color(0xF21A0507) : const Color(0xF7FFFFFF)),
              ),
            ],
          ),
        ),
      );
    }
    final isWhite = player == white;
    return Positioned(
      right: _panelWidth + 10,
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

  Widget _resultOverlay(BuildContext context) {
    final r = ctrl.lastResult;
    final over = ctrl.phase == Phase.gameOver || ctrl.phase == Phase.matchOver;
    if (r == null || !over) return const SizedBox.shrink();
    final matchOver = ctrl.phase == Phase.matchOver;
    final v = _overlay.value;
    final fade = Curves.easeOut.transform(min(1.0, v * 2));
    final scale = 0.3 + 0.7 * Curves.elasticOut.transform(v);
    final khashab = r.kind == WinKind.khashab;
    return Positioned.fill(
      child: Container(
        color: Color.fromARGB((170 * fade).round(), 0, 0, 0),
        alignment: Alignment.center,
        child: SingleChildScrollView(
          child: Opacity(
            opacity: fade,
            child: Transform.scale(
              scale: scale,
              child: Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(18),
                constraints: const BoxConstraints(maxWidth: 420),
                decoration: BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _gold, width: khashab ? 3 : 2),
                  boxShadow: [
                    BoxShadow(
                      color: (khashab ? _gold : Colors.black).withAlpha(120),
                      blurRadius: khashab ? 30 : 12,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Avatar(
                        character: widget.players[r.winner],
                        mood: Mood.laugh,
                        size: 64),
                    const SizedBox(height: 6),
                    Text(ctrl.resultTitle(r),
                        style: TextStyle(
                            fontSize: khashab ? 36 : 28,
                            fontWeight: FontWeight.bold,
                            color: _gold)),
                    const SizedBox(height: 6),
                    Text(ctrl.resultSubtitle(r),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 15, color: _cream)),
                    const SizedBox(height: 10),
                    _scoreLine(),
                    if (matchOver) ...[
                      const SizedBox(height: 10),
                      Text(ctrl.matchWinnerText(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                    ],
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: matchOver
                          ? [
                              _actionButton('شوط جديد', ctrl.newMatch),
                              _actionButton('القائمة',
                                  () => Navigator.of(context).maybePop(),
                                  color: _muted),
                            ]
                          : [_actionButton('الدق اللي بعده', ctrl.nextGame)],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _scoreLine() {
    const big = TextStyle(
        fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white);
    const name = TextStyle(fontSize: 15, color: _muted);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(ctrl.playerName(white), style: name),
        const SizedBox(width: 8),
        Text('${ctrl.score[white]}', style: big),
        const Text('  :  ', style: big),
        Text('${ctrl.score[black]}', style: big),
        const SizedBox(width: 8),
        Text(ctrl.playerName(black), style: name),
      ],
    );
  }
}

Widget _actionButton(String label, VoidCallback onTap, {Color color = _gold}) {
  return ElevatedButton(
    style: ElevatedButton.styleFrom(
      backgroundColor: color,
      foregroundColor: Colors.black,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
    ),
    onPressed: () {
      Sfx.play(Sound.click);
      onTap();
    },
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
  );
}

class _TailPainter extends CustomPainter {
  final Color border;
  final Color fill;

  _TailPainter(this.border, this.fill);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height * 0.2)
      ..lineTo(size.width, size.height * 0.5)
      ..lineTo(0, size.height * 0.8)
      ..close();
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = border);
  }

  @override
  bool shouldRepaint(covariant _TailPainter oldDelegate) => false;
}

class _SidePanel extends StatelessWidget {
  final MatchController ctrl;
  final BoardTheme theme;
  final List<Character> players;
  final List<Mood> moods;
  final VoidCallback onSettings;

  /// 0..1 أثناء الكف، 0 باقي الوقت.
  final double slapT;
  final int? slapWinner;

  const _SidePanel({
    required this.ctrl,
    required this.theme,
    required this.players,
    required this.moods,
    required this.onSettings,
    this.slapT = 0,
    this.slapWinner,
  });

  @override
  Widget build(BuildContext context) {
    final c = ctrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
              visualDensity: VisualDensity.compact,
            ),
            Expanded(
              child: Text('الشوط لـ ${c.target}',
                  style: const TextStyle(color: _muted, fontSize: 13)),
            ),
            IconButton(
              onPressed: onSettings,
              icon: const Icon(Icons.settings),
              color: _cream,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        Expanded(child: _playerCard(c, white)),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(c.message,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: _cream)),
              const SizedBox(height: 6),
              ..._buttons(c),
            ],
          ),
        ),
        Expanded(child: _playerCard(c, black)),
      ],
    );
  }

  Widget _playerCard(MatchController c, int p) {
    final ch = players[p];
    final active = c.current == p &&
        c.phase != Phase.opening &&
        c.phase != Phase.ending &&
        c.phase != Phase.gameOver &&
        c.phase != Phase.matchOver;
    final accent = ch.isDemon ? const Color(0xFFFF1744) : _gold;
    final radius = BorderRadius.circular(Sp.m);
    final card = AnimatedContainer(
      key: Key('card_$p'),
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: radius,
        border: Border.all(
            color: active ? accent : const Color(0xFF3A2A22), width: active ? 2.5 : 1),
        boxShadow: active
            ? [BoxShadow(color: accent.withAlpha(110), blurRadius: 16)]
            : const <BoxShadow>[],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              avatarAsset(ch, moods[p]),
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.25),
              gaplessPlayback: true,
              filterQuality: FilterQuality.medium,
              errorBuilder: (context, error, stack) => ColoredBox(color: Color(ch.bg)),
            ),
            // النتيجة: رقم صغير بزاوية الصورة
            PositionedDirectional(
              start: Sp.s,
              bottom: Sp.s,
              child: Container(
                constraints: const BoxConstraints(minWidth: 30),
                padding: const EdgeInsets.symmetric(horizontal: Sp.s, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xB3000000),
                  borderRadius: BorderRadius.circular(Sp.s),
                ),
                child: Text('${c.score[p]}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold, color: accent)),
              ),
            ),
            // ومضة حمرا على الخسران وقت الكف
            if (_slapFlash(p) > 0)
              ColoredBox(color: const Color(0xFFFF1744).withValues(alpha: _slapFlash(p) * 0.45)),
          ],
        ),
      ),
    );
    final w = slapWinner;
    if (slapT <= 0 || w == null) return card;
    return LayoutBuilder(builder: (context, box) {
      // الأبيض فوق والأسود تحت: الرابح بيهجم باتجاه الخسران
      final toward = p == white ? 1.0 : -1.0;
      if (p == w) {
        final lunge = slapT < _slapImpact
            ? Curves.easeIn.transform(slapT / _slapImpact)
            : 1 - Curves.easeOut.transform(((slapT - _slapImpact) / (1 - _slapImpact)).clamp(0.0, 1.0));
        return Transform.translate(
          offset: Offset(0, toward * lunge * box.maxHeight * 0.18),
          child: card,
        );
      }
      final after = ((slapT - _slapImpact) / (1 - _slapImpact)).clamp(0.0, 1.0);
      final decay = slapT < _slapImpact ? 0.0 : pow(1 - after, 2).toDouble();
      final shake = sin(after * 40) * 14 * decay;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Transform.translate(
            offset: Offset(shake, 0),
            child: Transform.rotate(angle: -0.08 * decay * toward, child: card),
          ),
          if (slapT < 0.7)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  key: const Key('slap_hand'),
                  painter: _HandPainter(
                    t: slapT,
                    fromTop: p == black, // الرابح فوق = الإيد نازلة من فوق
                    skin: Color(players[w].skin),
                    claws: players[w].isDemon,
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }

  /// قوة الومضة الحمرا على الخسران (0..1).
  double _slapFlash(int p) {
    final w = slapWinner;
    if (slapT <= 0 || w == null || p == w || slapT < _slapImpact) return 0;
    return pow(1 - ((slapT - _slapImpact) / 0.4).clamp(0.0, 1.0), 2).toDouble();
  }

  List<Widget> _buttons(MatchController c) {
    final out = <Widget>[];
    void add(String label, VoidCallback onTap, {Color color = _gold}) {
      out.add(Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: _actionButton(label, onTap, color: color),
      ));
    }

    switch (c.phase) {
      case Phase.opening:
        if (c.openingDice == null) add('ارمِ الزهر', c.rollOpening);
        break;
      case Phase.waitingRoll:
        if (c.isHumanTurn) add('ارمِ الزهر', c.rollDice);
        break;
      case Phase.moving:
        if (c.isHumanTurn && c.hasMoves && c.hintAvailable) {
          add('اقتراح', c.requestHint, color: const Color(0xFFFFB74D));
        }
        break;
      default:
        break;
    }
    return out;
  }
}

/// عتمة على أطراف الطاولة بترجف متل ضو الشموع (ضد الكمبيوتر بس).
class _CandleFlicker extends StatefulWidget {
  const _CandleFlicker({super.key});

  @override
  State<_CandleFlicker> createState() => _CandleFlickerState();
}

class _CandleFlickerState extends State<_CandleFlicker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2400))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final v = _c.value * 2 * pi;
        // جيبين بسرعات مختلفة = رجفة مش منتظمة، بين 0.25 و 0.4
        final a = 0.325 + 0.05 * sin(v * 3) + 0.025 * sin(v * 7 + 1.3);
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              radius: 0.95,
              colors: [
                const Color(0x00000000),
                const Color(0x00000000),
                Colors.black.withValues(alpha: a),
              ],
              stops: const [0, 0.55, 1],
            ),
          ),
        );
      },
    );
  }
}

/// لحظة الضربة ضمن أنميشن الكف.
const double _slapImpact = 0.42;

/// إيد مفتوحة بتنزل عوجه الخسران.
class _HandPainter extends CustomPainter {
  _HandPainter({required this.t, required this.fromTop, required this.skin, required this.claws});

  final double t;
  final bool fromTop;
  final Color skin;
  final bool claws;

  @override
  void paint(Canvas canvas, Size size) {
    // دخول لحد الضربة، وبعدين بتفضل شوي وبتختفي
    final enter = (t / _slapImpact).clamp(0.0, 1.0);
    final fade = t < 0.5 ? 1.0 : (1 - (t - 0.5) / 0.2).clamp(0.0, 1.0);
    if (fade <= 0) return;
    final e = Curves.easeIn.transform(enter);
    final s = size.shortestSide * 0.55;
    final startY = fromTop ? -s : size.height + s;
    final c = Offset(
      size.width * (0.95 - 0.45 * e),
      startY + (size.height * 0.45 - startY) * e,
    );
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate((fromTop ? 0.9 : -0.9) * (1 - e) + (fromTop ? 0.25 : -0.25));
    if (!fromTop) canvas.scale(1, -1);
    final bounds = Rect.fromCenter(center: Offset.zero, width: s, height: s * 1.2);
    final paint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.2),
        radius: 0.9,
        colors: [
          Color.lerp(skin, Colors.white, 0.18)!.withValues(alpha: fade),
          skin.withValues(alpha: fade),
          Color.lerp(skin, Colors.black, 0.35)!.withValues(alpha: fade),
        ],
        stops: const [0, 0.55, 1],
      ).createShader(bounds);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.025
      ..color = Colors.black.withValues(alpha: 0.55 * fade);
    final crease = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.018
      ..strokeCap = StrokeCap.round
      ..color = Colors.black.withValues(alpha: 0.28 * fade);
    // كف مدوّر
    final palm = Path()
      ..addRRect(RRect.fromRectAndCorners(
          Rect.fromCenter(center: Offset(0, s * 0.14), width: s * 0.6, height: s * 0.56),
          topLeft: Radius.circular(s * 0.12),
          topRight: Radius.circular(s * 0.12),
          bottomLeft: Radius.circular(s * 0.26),
          bottomRight: Radius.circular(s * 0.26)));
    // أصابع مفرودة شوي لبرا
    const spread = <double>[-0.16, -0.05, 0.05, 0.15];
    final tips = <Offset>[];
    final fingers = <Path>[];
    for (var i = 0; i < 4; i++) {
      final base = Offset(-s * 0.22 + i * s * 0.147, -s * 0.08);
      final len = s * (i == 0 ? 0.36 : i == 3 ? 0.32 : 0.44);
      final m = Matrix4.identity()
        ..translateByDouble(base.dx, base.dy, 0, 1)
        ..rotateZ(spread[i]);
      final f = Path()
        ..addRRect(RRect.fromRectAndRadius(
            Rect.fromLTWH(-s * 0.062, -len, s * 0.124, len + s * 0.08), Radius.circular(s * 0.062)));
      fingers.add(f.transform(m.storage));
      tips.add(MatrixUtils.transformPoint(m, Offset(0, -len)));
    }
    final thumb = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(-s * 0.06, -s * 0.3, s * 0.13, s * 0.34), Radius.circular(s * 0.065)));
    final thumbM = Matrix4.identity()
      ..translateByDouble(s * 0.3, s * 0.2, 0, 1)
      ..rotateZ(1.0);
    // شكل واحد (اتحاد) لحتى يطلع الإطار بس عالحواف
    var hand = palm;
    for (final f in [...fingers, thumb.transform(thumbM.storage)]) {
      hand = Path.combine(PathOperation.union, hand, f);
    }
    canvas.drawPath(hand, paint);
    canvas.drawPath(hand, edge);
    // خطوط الكف
    canvas.drawArc(Rect.fromCenter(center: Offset(0, s * 0.18), width: s * 0.36, height: s * 0.3),
        0.3, 2.2, false, crease);
    canvas.drawLine(Offset(-s * 0.2, s * 0.02), Offset(s * 0.14, s * 0.06), crease);
    if (claws) {
      final claw = Paint()..color = const Color(0xFF0A0505).withValues(alpha: fade);
      for (var i = 0; i < 4; i++) {
        final t = tips[i];
        canvas.save();
        canvas.translate(t.dx, t.dy);
        canvas.rotate(spread[i]);
        canvas.drawPath(
            Path()
              ..moveTo(-s * 0.05, s * 0.05)
              ..quadraticBezierTo(0, -s * 0.06, s * 0.012, -s * 0.12)
              ..lineTo(s * 0.05, s * 0.05)
              ..close(),
            claw);
        canvas.restore();
      }
    }
    // خطوط سرعة
    if (enter < 1) {
      final speed = Paint()
        ..color = Colors.white.withValues(alpha: 0.35 * (1 - enter))
        ..strokeWidth = s * 0.025
        ..strokeCap = StrokeCap.round;
      for (var k = -1; k <= 1; k++) {
        canvas.drawLine(Offset(k * s * 0.2, s * 0.5), Offset(k * s * 0.2, s * 0.95), speed);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HandPainter old) => old.t != t;
}
