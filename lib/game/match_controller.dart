// بيدير الشوط: الأدوار، الزهر، نقلات اللاعب، الكمبيوتر، والنقاط.

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'ai.dart';
import 'engine.dart';

enum GameMode { vsComputer, twoPlayers }

enum Phase { opening, waitingRoll, moving, confirm, aiThinking, gameOver, matchOver }

class MatchController extends ChangeNotifier {
  MatchController({
    required this.mode,
    required this.level,
    required this.target,
  }) {
    _startGame(opening: true, starter: white);
  }

  final GameMode mode;
  final AiLevel level;
  final int target;
  final Random _rng = Random();

  BoardState board = BoardState.initial();
  final List<int> score = <int>[0, 0];
  int current = white;
  Phase phase = Phase.opening;
  int d1 = 0;
  int d2 = 0;
  List<int> remaining = <int>[];
  int used = 0;
  List<Move> allowed = <Move>[];
  int? selected;
  List<Move> movesThisTurn = <Move>[];
  List<Move> lastMoves = <Move>[];
  List<Move> hint = <Move>[];
  List<int>? openingDice;
  GameResult? lastResult;
  String message = '';

  TurnRules? _rules;
  final List<BoardState> _undoBoards = <BoardState>[];
  final List<List<int>> _undoRemaining = <List<int>>[];
  bool _disposed = false;

  /// بيتغير مع كل دور جديد، لحتى ما ينفذ مؤقت قديم على دور جديد.
  int _token = 0;

  // ---------- معلومات للواجهة ----------

  bool get isHumanTurn => mode == GameMode.twoPlayers || current == white;
  bool get canUndo => _undoBoards.isNotEmpty;
  bool get hasMoves => allowed.isNotEmpty;

  Set<int> get selectablePoints => (phase == Phase.moving && isHumanTurn)
      ? allowed.map((m) => m.from).toSet()
      : <int>{};

  Set<int> get destinations {
    final s = selected;
    if (s == null || phase != Phase.moving) return <int>{};
    return allowed.where((m) => m.from == s).map((m) => m.to).toSet();
  }

  /// أسهم آخر نقلات (للخصم، أو للكمبيوتر وهو عم يلعب).
  List<Move> get trail => phase == Phase.aiThinking ? movesThisTurn : lastMoves;
  int get trailPlayer => phase == Phase.aiThinking ? current : 1 - current;

  String playerName(int p) {
    if (mode == GameMode.vsComputer) return p == white ? 'أنت' : 'الكمبيوتر';
    return p == white ? 'الأبيض' : 'الأسود';
  }

  String resultTitle(GameResult r) => switch (r.kind) {
        WinKind.khashab => 'خشب! 🪵',
        WinKind.mars => 'مارس! 🔥',
        WinKind.normal => 'ربح الدق ✅',
      };

  String resultSubtitle(GameResult r) {
    final youWon = mode == GameMode.vsComputer && r.winner == white;
    final aiWon = mode == GameMode.vsComputer && r.winner == black;
    final w = playerName(r.winner);
    final l = playerName(1 - r.winner);
    if (r.kind == WinKind.khashab) {
      if (youWon) return 'حبست أم الكمبيوتر وأخدت 5 نقاط';
      if (aiWon) return 'الكمبيوتر حبس أمك وأخد 5 نقاط';
      return '$w حبس أم $l وأخد 5 نقاط';
    }
    if (r.kind == WinKind.mars) {
      if (youWon) return 'شلت كل حجارك قبل ما يشيل ولا حجر، نقطتين إلك';
      if (aiWon) return 'الكمبيوتر شال كل حجاره قبل ما تشيل ولا حجر، نقطتين إله';
      return '$w شال كل حجاره قبل ما يشيل $l ولا حجر، نقطتين';
    }
    if (youWon) return 'ربحت الدق، نقطة إلك';
    if (aiWon) return 'الكمبيوتر ربح الدق، نقطة إله';
    return '$w ربح الدق، نقطة';
  }

  String matchWinnerText() {
    final r = lastResult;
    if (r == null) return '';
    if (mode == GameMode.vsComputer) {
      return r.winner == white
          ? 'مبروك! ربحت الشوط 👑'
          : 'الكمبيوتر ربح الشوط، جرّب كمان مرة 💪';
    }
    return 'مبروك! ${playerName(r.winner)} ربح الشوط 👑';
  }

  // ---------- أدوات داخلية ----------

  int _die() => _rng.nextInt(6) + 1;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _later(int ms, void Function() fn) {
    Future<void>.delayed(Duration(milliseconds: ms), () {
      if (!_disposed) fn();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  // ---------- سير اللعبة ----------

  void _startGame({required bool opening, required int starter}) {
    _token++;
    board = BoardState.initial();
    current = starter;
    d1 = 0;
    d2 = 0;
    remaining = <int>[];
    used = 0;
    allowed = <Move>[];
    selected = null;
    _rules = null;
    _undoBoards.clear();
    _undoRemaining.clear();
    movesThisTurn = <Move>[];
    lastMoves = <Move>[];
    hint = <Move>[];
    openingDice = null;
    lastResult = null;
    if (opening) {
      phase = Phase.opening;
      message = 'ارمِ الزهر لنشوف مين بيبلش';
    } else {
      _toWaitingRoll();
    }
  }

  void _toWaitingRoll() {
    phase = Phase.waitingRoll;
    d1 = 0;
    d2 = 0;
    remaining = <int>[];
    if (isHumanTurn) {
      message = mode == GameMode.vsComputer
          ? 'دورك، ارمِ الزهر'
          : 'دور ${playerName(current)}، ارمِ الزهر';
    } else {
      message = 'الكمبيوتر عم يرمي...';
      final id = _token;
      _later(700, () {
        if (id == _token && phase == Phase.waitingRoll && !isHumanTurn) {
          _beginTurn(_die(), _die());
        }
      });
    }
  }

  void rollOpening() {
    if (phase != Phase.opening || openingDice != null) return;
    int a;
    int b;
    do {
      a = _die();
      b = _die();
    } while (a == b);
    openingDice = <int>[a, b];
    current = a > b ? white : black;
    if (mode == GameMode.vsComputer) {
      message = 'أنت $a والكمبيوتر $b، '
          '${current == white ? 'أنت بتبلش' : 'الكمبيوتر بيبلش'}';
    } else {
      message = 'الأبيض $a والأسود $b، ${playerName(current)} بيبلش';
    }
    HapticFeedback.mediumImpact();
    _notify();
    final id = _token;
    _later(1600, () {
      if (id == _token) _beginTurn(a, b);
    });
  }

  void rollDice() {
    if (phase != Phase.waitingRoll || !isHumanTurn) return;
    HapticFeedback.mediumImpact();
    _beginTurn(_die(), _die());
  }

  void _beginTurn(int a, int b) {
    _token++;
    d1 = a;
    d2 = b;
    remaining = diceList(a, b);
    used = 0;
    movesThisTurn = <Move>[];
    _undoBoards.clear();
    _undoRemaining.clear();
    hint = <Move>[];
    selected = null;
    openingDice = null;
    final rules = TurnRules(board, current, a, b);
    _rules = rules;

    if (rules.maxLen == 0) {
      allowed = <Move>[];
      phase = Phase.moving;
      message = isHumanTurn
          ? 'ما في ولا نقلة ممكنة، الدور رح ينتقل'
          : 'الكمبيوتر ما عنده نقلات';
      _notify();
      final id = _token;
      _later(1700, () {
        if (id == _token) _endTurn();
      });
      return;
    }

    if (isHumanTurn) {
      phase = Phase.moving;
      allowed = rules.allowed(board, remaining, used);
      message = mode == GameMode.vsComputer
          ? 'اختار حجر وبعدين الخانة الخضرا'
          : '${playerName(current)}: اختار حجر وبعدين الخانة الخضرا';
      _notify();
    } else {
      phase = Phase.aiThinking;
      allowed = <Move>[];
      message = 'الكمبيوتر عم يلعب...';
      _notify();
      unawaited(_runAi());
    }
  }

  Future<void> _runAi() async {
    final id = _token;
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (_disposed || id != _token) return;
    final choice = chooseTurn(board, current, remaining, level, _rng);
    for (final m in choice.moves) {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (_disposed || id != _token) return;
      final ap = board.applyMove(current, m);
      board = ap.state;
      remaining.remove(m.die);
      used++;
      movesThisTurn = <Move>[...movesThisTurn, m];
      HapticFeedback.selectionClick();
      final res = ap.result;
      if (res != null) {
        _finishGame(res);
        return;
      }
      _notify();
    }
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (_disposed || id != _token) return;
    _endTurn();
  }

  // ---------- لمسات اللاعب ----------

  void onPointTap(int point) {
    if (phase != Phase.moving || !isHumanTurn) return;
    final sel = selected;
    if (sel != null) {
      final cands =
          allowed.where((m) => m.from == sel && m.to == point).toList();
      if (cands.isNotEmpty) {
        _humanMove(_smallestDie(cands));
        return;
      }
    }
    if (selectablePoints.contains(point) && sel != point) {
      selected = point;
    } else {
      selected = null;
    }
    _notify();
  }

  void onOffTap() {
    if (phase != Phase.moving || !isHumanTurn) return;
    final sel = selected;
    if (sel == null) return;
    final cands =
        allowed.where((m) => m.from == sel && m.to == bearOff).toList();
    if (cands.isNotEmpty) _humanMove(_smallestDie(cands));
  }

  void clearSelection() {
    if (selected != null) {
      selected = null;
      _notify();
    }
  }

  Move _smallestDie(List<Move> c) {
    c.sort((x, y) => x.die.compareTo(y.die));
    return c.first;
  }

  void _humanMove(Move m) {
    final rules = _rules;
    if (rules == null) return;
    _undoBoards.add(board);
    _undoRemaining.add(List<int>.of(remaining));
    final ap = board.applyMove(current, m);
    board = ap.state;
    remaining.remove(m.die);
    used++;
    movesThisTurn = <Move>[...movesThisTurn, m];
    selected = null;
    hint = <Move>[];
    HapticFeedback.selectionClick();
    final res = ap.result;
    if (res != null) {
      _finishGame(res);
      return;
    }
    allowed = rules.allowed(board, remaining, used);
    if (allowed.isEmpty) {
      phase = Phase.confirm;
      message = 'خلصت نقلاتك، أكّد أو تراجع';
    } else if (m.to != bearOff && selectablePoints.contains(m.to)) {
      // كمّل بنفس الحجر إذا بدك.
      selected = m.to;
    }
    _notify();
  }

  void undo() {
    if (!isHumanTurn || _undoBoards.isEmpty) return;
    if (phase != Phase.moving && phase != Phase.confirm) return;
    final rules = _rules;
    if (rules == null) return;
    board = _undoBoards.removeLast();
    remaining = _undoRemaining.removeLast();
    used--;
    movesThisTurn = movesThisTurn.sublist(0, movesThisTurn.length - 1);
    selected = null;
    hint = <Move>[];
    phase = Phase.moving;
    allowed = rules.allowed(board, remaining, used);
    message = 'اختار حجر وبعدين الخانة الخضرا';
    _notify();
  }

  void confirmTurn() {
    if (phase == Phase.confirm) _endTurn();
  }

  void requestHint() {
    if (phase != Phase.moving || !isHumanTurn || allowed.isEmpty) return;
    final choice = chooseTurn(board, current, remaining, AiLevel.hard, _rng);
    hint = choice.moves;
    selected = null;
    message = 'الأسهم البرتقالية هي أحسن نقلة';
    _notify();
  }

  void _endTurn() {
    _token++;
    lastMoves = movesThisTurn;
    movesThisTurn = <Move>[];
    current = 1 - current;
    allowed = <Move>[];
    selected = null;
    hint = <Move>[];
    _undoBoards.clear();
    _undoRemaining.clear();
    _rules = null;
    _toWaitingRoll();
    _notify();
  }

  void _finishGame(GameResult r) {
    _token++;
    lastResult = r;
    score[r.winner] += r.points;
    allowed = <Move>[];
    selected = null;
    hint = <Move>[];
    phase = score[r.winner] >= target ? Phase.matchOver : Phase.gameOver;
    message = resultTitle(r);
    HapticFeedback.heavyImpact();
    _notify();
  }

  /// الدق اللي بعده: الرابح بيبلش.
  void nextGame() {
    if (phase != Phase.gameOver) return;
    final starter = lastResult?.winner ?? white;
    _startGame(opening: false, starter: starter);
    _notify();
  }

  void newMatch() {
    score[0] = 0;
    score[1] = 0;
    _startGame(opening: true, starter: white);
    _notify();
  }
}
