import 'package:flutter/material.dart';

import '../game/ai.dart';
import '../game/engine.dart';
import '../game/match_controller.dart';
import 'board_painter.dart';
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

  const GameScreen({
    super.key,
    required this.mode,
    required this.level,
    required this.target,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final MatchController ctrl;

  @override
  void initState() {
    super.initState();
    ctrl = MatchController(
        mode: widget.mode, level: widget.level, target: widget.target);
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: ctrl,
          builder: (context, _) {
            return Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  SizedBox(width: 190, child: _SidePanel(ctrl: ctrl)),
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
        return Stack(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (details) {
                final hit = BoardGeometry(size).hitTest(details.localPosition);
                if (hit == null) {
                  ctrl.clearSelection();
                } else if (hit == BoardGeometry.trayHit) {
                  ctrl.onOffTap();
                } else {
                  ctrl.onPointTap(hit);
                }
              },
              child: CustomPaint(
                size: size,
                painter: BoardPainter(
                  board: ctrl.board,
                  current: ctrl.current,
                  selected: ctrl.selected,
                  selectable: ctrl.selectablePoints,
                  destinations: ctrl.destinations,
                  hint: ctrl.hint,
                  trail: ctrl.trail,
                  trailPlayer: ctrl.trailPlayer,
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
    return Positioned.fill(
      child: Container(
        color: const Color(0xAA000000),
        alignment: Alignment.center,
        child: SingleChildScrollView(
          child: Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(18),
            constraints: const BoxConstraints(maxWidth: 380),
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _gold, width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(ctrl.resultTitle(r),
                    style: const TextStyle(
                        fontSize: 28,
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
    onPressed: onTap,
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
  );
}

class _SidePanel extends StatelessWidget {
  final MatchController ctrl;

  const _SidePanel({required this.ctrl});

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
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back),
                  color: _cream,
                  visualDensity: VisualDensity.compact,
                ),
                Expanded(
                  child: Text('الشوط لـ ${c.target}',
                      style: const TextStyle(color: _muted, fontSize: 13)),
                ),
              ],
            ),
            _playerRow(c, white),
            const SizedBox(height: 4),
            _playerRow(c, black),
            const SizedBox(height: 8),
            SizedBox(height: 36, child: Center(child: _dice(c))),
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
        c.phase != Phase.gameOver &&
        c.phase != Phase.matchOver;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: active ? const Color(0xFF4E342E) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border:
            Border.all(color: active ? _gold : const Color(0xFF4E342E)),
      ),
      child: Row(
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: p == white
                  ? const Color(0xFFF5F0E6)
                  : const Color(0xFF2B2B2B),
              border: Border.all(color: Colors.grey),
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

  Widget _dice(MatchController c) {
    final od = c.openingDice;
    if (c.phase == Phase.opening && od != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DieFace(value: od[0]),
          const SizedBox(width: 8),
          DieFace(value: od[1], dark: true),
        ],
      );
    }
    if (c.d1 == 0) return const SizedBox.shrink();
    final dark = c.current == black;
    final faces = <Widget>[];
    if (c.d1 == c.d2) {
      final usedCount = 4 - c.remaining.length;
      for (var i = 0; i < 4; i++) {
        faces.add(
            DieFace(value: c.d1, dark: dark, used: i < usedCount, size: 30));
      }
    } else {
      faces.add(DieFace(
          value: c.d1, dark: dark, used: !c.remaining.contains(c.d1)));
      faces.add(DieFace(
          value: c.d2, dark: dark, used: !c.remaining.contains(c.d2)));
    }
    return Wrap(spacing: 6, children: faces);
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
        add('تأكيد ✓', c.confirmTurn, color: const Color(0xFF66BB6A));
        if (c.canUndo) add('تراجع ↩', c.undo, color: _muted);
        break;
      default:
        break;
    }
    return out;
  }
}
