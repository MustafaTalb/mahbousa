import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../audio/sfx.dart';
import '../game/ai.dart';
import '../game/engine.dart';
import '../game/match_controller.dart';
import 'board_painter.dart';
import 'board_theme.dart';
import 'dice.dart';

const _bg = Color(0xFF1B1210);
const _panel = Color(0xFF2A1D19);
const _cream = Color(0xFFF3E5C8);
const _muted = Color(0xFFBCAAA4);
const _gold = Color(0xFFFFCA28);

class GameScreen extends StatefulWidget {
  final GameMode mode;
  final AiLevel level;
  final int target;
  final BoardTheme theme;

  const GameScreen({
    super.key,
    required this.mode,
    required this.level,
    required this.target,
    required this.theme,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  static const int _flightMs = 330;

  late final MatchController ctrl;
  late final AnimationController _flight;
  late final AnimationController _impact;
  late final AnimationController _overlay;
  FlightInfo? _flightInfo;
  int? _impactPoint;
  bool _impactBig = false;

  @override
  void initState() {
    super.initState();
    ctrl = MatchController(
        mode: widget.mode, level: widget.level, target: widget.target);
    ctrl.onEvent = _onEvent;
    _flight = AnimationController(
        vsync: this, duration: const Duration(milliseconds: _flightMs));
    _impact = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 750));
    _overlay = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
  }

  @override
  void dispose() {
    ctrl.onEvent = null;
    ctrl.dispose();
    _flight.dispose();
    _impact.dispose();
    _overlay.dispose();
    super.dispose();
  }

  // ---------- أصوات وأنميشن ----------

  void _onEvent(GameEvent e) {
    switch (e.type) {
      case GameEventType.dice:
        Sfx.play(Sound.dice);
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
        final good = ctrl.mode == GameMode.twoPlayers || r.winner == white;
        Sfx.play(good ? Sound.win : Sound.lose);
        _overlay.forward(from: 0);
        break;
    }
  }

  void _land(GameEvent e, BoardState before) {
    final to = e.moves.last.to;
    final khashab = e.result?.kind == WinKind.khashab;
    final opp = 1 - e.player;
    final pinnedHere = to != bearOff &&
        before.tc[to] == opp &&
        ctrl.board.pin[to] == opp;
    if (khashab || pinnedHere) {
      Sfx.play(khashab ? Sound.khashab : Sound.pin);
      HapticFeedback.heavyImpact();
      _impactPoint = to;
      _impactBig = khashab;
      _impact.forward(from: 0);
    } else if (to == bearOff) {
      Sfx.play(Sound.bearoff);
    } else {
      Sfx.play(Sound.move);
    }
  }

  void _toggleSound() {
    setState(() => Sfx.enabled = !Sfx.enabled);
    Sfx.play(Sound.click);
  }

  // ---------- البناء ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[ctrl, _flight, _impact, _overlay]),
          builder: (context, _) {
            return Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  SizedBox(
                    width: 190,
                    child: _SidePanel(
                      ctrl: ctrl,
                      theme: widget.theme,
                      onToggleSound: _toggleSound,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: _boardArea()),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _boardArea() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final k = _impact.value;
        final amp = _impact.isAnimating ? (_impactBig ? 11.0 : 5.0) : 0.0;
        final dx = sin(k * pi * 10) * amp * (1 - k);
        return Stack(
          children: [
            Transform.translate(
              offset: Offset(dx, 0),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  final hit =
                      BoardGeometry(size).hitTest(details.localPosition);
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
                constraints: const BoxConstraints(maxWidth: 380),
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

class _SidePanel extends StatelessWidget {
  final MatchController ctrl;
  final BoardTheme theme;
  final VoidCallback onToggleSound;

  const _SidePanel({
    required this.ctrl,
    required this.theme,
    required this.onToggleSound,
  });

  @override
  Widget build(BuildContext context) {
    final c = ctrl;
    return Container(
      decoration: BoxDecoration(
          color: _panel, borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      child: SingleChildScrollView(
        child: Column(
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
                  onPressed: onToggleSound,
                  icon: Icon(
                      Sfx.enabled ? Icons.volume_up : Icons.volume_off),
                  color: _cream,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            _playerRow(c, white),
            const SizedBox(height: 4),
            _playerRow(c, black),
            const SizedBox(height: 8),
            SizedBox(
              height: 40,
              child: Center(
                child: DiceRoller(rollSeq: c.rollSeq, dice: _diceSpecs(c)),
              ),
            ),
            const SizedBox(height: 6),
            Text(c.message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: _cream)),
            const SizedBox(height: 8),
            ..._buttons(c),
          ],
        ),
      ),
    );
  }

  Widget _playerRow(MatchController c, int p) {
    final active = c.current == p &&
        c.phase != Phase.opening &&
        c.phase != Phase.ending &&
        c.phase != Phase.gameOver &&
        c.phase != Phase.matchOver;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: active ? const Color(0xFF4E342E) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: active ? _gold : const Color(0xFF4E342E)),
      ),
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: p == white ? theme.lightBase : theme.darkBase,
              border: Border.all(color: theme.rim, width: 1.5),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.playerName(p),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Colors.white)),
                Text('المسافة: ${c.board.pips(p)}',
                    style: const TextStyle(fontSize: 10, color: _muted)),
              ],
            ),
          ),
          Text('${c.score[p]}',
              style: const TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold, color: _gold)),
        ],
      ),
    );
  }

  DieSpec _spec(int value, int player, {bool used = false, double size = 34}) {
    return DieSpec(
      value,
      face: player == white ? theme.lightBase : theme.darkBase,
      pip: player == white ? const Color(0xFF3A2418) : theme.rim,
      used: used,
      size: size,
    );
  }

  List<DieSpec> _diceSpecs(MatchController c) {
    final od = c.openingDice;
    if (c.phase == Phase.opening && od != null) {
      return <DieSpec>[_spec(od[0], white), _spec(od[1], black)];
    }
    if (c.d1 == 0) return const <DieSpec>[];
    final p = c.current;
    if (c.d1 == c.d2) {
      final usedCount = 4 - c.remaining.length;
      return <DieSpec>[
        for (var i = 0; i < 4; i++)
          _spec(c.d1, p, used: i < usedCount, size: 30),
      ];
    }
    return <DieSpec>[
      _spec(c.d1, p, used: !c.remaining.contains(c.d1)),
      _spec(c.d2, p, used: !c.remaining.contains(c.d2)),
    ];
  }

  List<Widget> _buttons(MatchController c) {
    final out = <Widget>[];
    void add(String label, VoidCallback onTap, {Color color = _gold}) {
      out.add(Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: _actionButton(label, onTap, color: color),
      ));
    }

    switch (c.phase) {
      case Phase.opening:
        if (c.openingDice == null) add('ارمِ الزهر 🎲', c.rollOpening);
        break;
      case Phase.waitingRoll:
        if (c.isHumanTurn) add('ارمِ الزهر 🎲', c.rollDice);
        break;
      case Phase.moving:
        if (c.isHumanTurn && c.canUndo) {
          add('تراجع ↩', c.undo, color: _muted);
        }
        if (c.isHumanTurn && c.hasMoves && c.hintAvailable) {
          add('اقتراح 💡', c.requestHint, color: const Color(0xFFFFB74D));
        }
        break;
      case Phase.confirm:
        if (c.undoAvailable) {
          add('تأكيد ✓', c.confirmTurn, color: const Color(0xFF66BB6A));
          if (c.canUndo) add('تراجع ↩', c.undo, color: _muted);
        }
        break;
      default:
        break;
    }
    return out;
  }
}
