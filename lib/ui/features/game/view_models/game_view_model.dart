// بيدير الشوط: الأدوار، الزهر، نقلات اللاعب، الكمبيوتر، والنقاط.

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/ai_player.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/game/resign.dart';
import 'package:mahbousa/data/repositories/saved_match_repository.dart';

enum GameMode { vsComputer, twoPlayers }

enum Phase {
  opening,
  waitingRoll,
  moving,
  confirm,
  aiThinking,
  ending,
  gameOver,
  matchOver,
}

enum GameEventType { dice, move, result }

/// أحداث للواجهة (أصوات وأنميشن).
class GameEvent {
  final GameEventType type;
  final int player;
  final List<Move> moves;
  final BoardState? before;

  /// النقلة حبست حجر.
  final bool pinned;
  final GameResult? result;
  final List<int> dice;

  const GameEvent(
    this.type, {
    this.player = white,
    this.moves = const <Move>[],
    this.before,
    this.pinned = false,
    this.result,
    this.dice = const <int>[],
  });
}

/// حالة الشوط وسيره (MVVM: الـ ViewModel تبع شاشة اللعب).
///
/// ما بيعرف شي عن الواجهة: الأصوات والأنميشن والاهتزاز بتصير بالـ View
/// من خلال [onEvent].
class GameViewModel extends ChangeNotifier {
  GameViewModel({
    required this.mode,
    required this.level,
    required this.target,
    required AiPlayer ai,
    SavedMatchRepository? savedMatch,
    Map<String, dynamic> saveExtras = const <String, dynamic>{},
    Map<String, dynamic>? resume,
    Random? random,
  })  : _ai = ai,
        _savedMatch = savedMatch,
        _saveExtras = saveExtras,
        _rng = random ?? Random() {
    if (resume != null) {
      try {
        _restore(resume);
        return;
      } catch (_) {
        score[0] = 0;
        score[1] = 0;
      }
    }
    _startGame(opening: true, starter: white);
  }

  final GameMode mode;
  final AiLevel level;
  final int target;
  final AiPlayer _ai;
  final SavedMatchRepository? _savedMatch;

  /// بيتخزّن مع الشوط (الطاولة والشخصيات) لحتى ترجع الشاشة متل ما كانت.
  final Map<String, dynamic> _saveExtras;
  final Random _rng;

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

  /// كم مساعدة باقية بهالدق.
  int hintsLeft = 0;

  /// عرض تسليم من الكمبيوتر (null = ما في عرض).
  ResignAdvice? resignOffer;
  ResignAdvice? _declined;

  /// رسالة مهمة قصيرة بتطلع لحظة فوق الطاولة؛ [noticeSeq] بيزيد مع كل وحدة.
  String? notice;
  int noticeSeq = 0;

  /// الكمبيوتر عم يلعب عنك حركة إجبارية (اللمسات بتنتجاهل).
  bool _autoPlaying = false;
  int? _restoredHints;
  List<int>? openingDice;
  GameResult? lastResult;
  String message = '';

  TurnRules? _rules;

  /// اللوح ببداية الدور (للحفظ: النقلات بتنعاد عليه).
  BoardState _turnStart = BoardState.initial();
  final List<BoardState> _undoBoards = <BoardState>[];
  final List<List<int>> _undoRemaining = <List<int>>[];
  final List<int> _undoMoveCounts = <int>[];
  bool _disposed = false;

  /// لكل خانة ممكن يوصلها الحجر المختار: النقلات اللازمة (وحدة أو أكتر).
  Map<int, List<Move>> _selPaths = <int, List<Move>>{};

  /// بيتغير مع كل دور جديد، لحتى ما ينفذ مؤقت قديم على دور جديد.
  int _token = 0;

  /// بيزيد مع كل رمية زهر (للأنميشن).
  int rollSeq = 0;

  void Function(GameEvent event)? onEvent;

  void _emit(GameEvent e) {
    if (!_disposed) onEvent?.call(e);
  }

  bool _isPin(BoardState before, Move m, int player) =>
      m.to != bearOff && before.tc[m.to] == 1 - player;

  // ---------- معلومات للواجهة ----------

  bool get isHumanTurn => mode == GameMode.twoPlayers || current == white;
  /// ما في تأكيد ولا تراجع: اللي بينلعب ما بيرجع.
  bool get undoAvailable => false;
  bool get canUndo => undoAvailable && _undoBoards.isNotEmpty;
  bool get hasMoves => allowed.isNotEmpty;
  bool get hintAvailable => mode == GameMode.vsComputer && hintsLeft > 0;

  /// حد المساعدات بكل دق: المحترف 3، المتوسط 6، السهل 10، وبين لاعبين ما في.
  static int hintLimit(GameMode mode, AiLevel level) => mode == GameMode.twoPlayers
      ? 0
      : switch (level) {
          AiLevel.hard => 3,
          AiLevel.medium => 6,
          AiLevel.easy => 10,
        };

  void _showNotice(String text) {
    notice = text;
    noticeSeq++;
  }

  Set<int> get selectablePoints => (phase == Phase.moving && isHumanTurn)
      ? allowed.map((m) => m.from).toSet()
      : <int>{};

  Set<int> get destinations {
    if (selected == null || phase != Phase.moving) return <int>{};
    return _selPaths.keys.toSet();
  }

  void _select(int? point) {
    selected = point;
    _selPaths = point == null ? <int, List<Move>>{} : _pathsFrom(point);
  }

  /// كل الخانات اللي بيوصلها الحجر من [from]، بزهر واحد أو بمجموع الزهرات
  /// (مثلًا 5 و 2 = 7). الأقصر أول.
  Map<int, List<Move>> _pathsFrom(int from) {
    final rules = _rules;
    final result = <int, List<Move>>{};
    if (rules == null) return result;
    var frontier = <_PathNode>[
      _PathNode(board, List<int>.of(remaining), used, from, <Move>[]),
    ];
    while (frontier.isNotEmpty) {
      final next = <_PathNode>[];
      for (final node in frontier) {
        final moves = (node.path.isEmpty
                ? allowed
                : rules.allowed(node.state, node.rem, node.used))
            .where((m) => m.from == node.at)
            .toList()
          ..sort((x, y) => x.die.compareTo(y.die));
        for (final m in moves) {
          final path = <Move>[...node.path, m];
          result.putIfAbsent(m.to, () => path);
          if (m.to == bearOff) continue;
          final ap = node.state.applyMove(current, m);
          if (ap.result != null) continue;
          final r2 = List<int>.of(node.rem)..remove(m.die);
          if (r2.isEmpty) continue;
          next.add(_PathNode(ap.state, r2, node.used + 1, m.to, path));
        }
      }
      frontier = next;
    }
    return result;
  }

  /// أسهم آخر نقلات (للخصم، أو للكمبيوتر وهو عم يلعب).
  List<Move> get trail => phase == Phase.aiThinking ? movesThisTurn : lastMoves;
  int get trailPlayer => phase == Phase.aiThinking ? current : 1 - current;

  String playerName(int p) {
    if (mode == GameMode.vsComputer) return p == white ? 'أنت' : 'الكمبيوتر';
    return p == white ? 'الأبيض' : 'الأسود';
  }

  String resultTitle(GameResult r) => switch (r.kind) {
        WinKind.khashab => 'خشب!',
        WinKind.mars => 'مارس!',
        WinKind.normal => 'ربح الدق',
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
          ? 'ربحت الشوط'
          : 'الشيطان ربح الشوط... جرّب كمان مرة إذا بتتجرأ';
    }
    return '${playerName(r.winner)} ربح الشوط';
  }

  // ---------- أدوات داخلية ----------

  int _die() => _rng.nextInt(6) + 1;

  void _notify() {
    if (_disposed) return;
    saveNow();
    notifyListeners();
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

  // ---------- الحفظ ----------

  static const int _saveVersion = 1;

  /// بيحفظ حالة الشوط (أو بيمسح الحفظ إذا الشوط خلص).
  void saveNow() {
    final repo = _savedMatch;
    if (repo == null) return;
    final snap = toJson();
    repo.save(snap == null ? null : <String, dynamic>{...snap, ..._saveExtras});
  }

  /// حالة الشوط كـ JSON، أو null إذا الشوط خلص (ما في شي ينحفظ).
  ///
  /// ببداية الدور بينحفظ الزهر واللوح قبل النقلات، ونقلات اللاعب اللي
  /// انلعبت (النقلات نهائية). دور الكمبيوتر بيرجع من أوله بنفس الزهر.
  Map<String, dynamic>? toJson() {
    final base = <String, dynamic>{
      'v': _saveVersion,
      'mode': mode.name,
      'level': level.name,
      'target': target,
      'score': score,
      'current': current,
      'lastMoves': <List<int>>[for (final m in lastMoves) m.toJson()],
      'hints': hintsLeft,
    };
    final r = lastResult;
    switch (phase) {
      case Phase.matchOver:
        return null;
      case Phase.ending:
      case Phase.gameOver:
        if (r == null) return null;
        if (score[r.winner] >= target) return null;
        return <String, dynamic>{
          ...base,
          'phase': 'over',
          'board': board.toJson(),
          'result': <int>[r.winner, r.kind.index],
        };
      case Phase.opening:
        final od = openingDice;
        if (od == null) {
          return <String, dynamic>{...base, 'phase': 'opening'};
        }
        // الرمية الأولى انرمت: الدور الأول بهالزهر.
        return <String, dynamic>{
          ...base,
          'phase': 'turn',
          'board': board.toJson(),
          'dice': <int>[od[0], od[1]],
          'moves': const <List<int>>[],
        };
      case Phase.waitingRoll:
        return <String, dynamic>{
          ...base,
          'phase': 'roll',
          'board': board.toJson(),
        };
      case Phase.moving:
      case Phase.confirm:
      case Phase.aiThinking:
        return <String, dynamic>{
          ...base,
          'phase': 'turn',
          'board': _turnStart.toJson(),
          'dice': <int>[d1, d2],
          'moves': isHumanTurn
              ? <List<int>>[for (final m in movesThisTurn) m.toJson()]
              : const <List<int>>[],
        };
    }
  }

  /// معلومات الشوط المحفوظ بدون ما نبنيه (للشاشة الرئيسية).
  static ({GameMode mode, AiLevel level, int target, List<int> score})?
      peek(Map<String, dynamic> j) {
    try {
      if (j['v'] != _saveVersion) return null;
      final sc = (j['score'] as List<dynamic>).cast<int>();
      return (
        mode: GameMode.values.byName(j['mode'] as String),
        level: AiLevel.values.byName(j['level'] as String),
        target: j['target'] as int,
        score: <int>[sc[0], sc[1]],
      );
    } catch (_) {
      return null;
    }
  }

  void _restore(Map<String, dynamic> j) {
    if (j['v'] != _saveVersion) throw const FormatException('version');
    if (j['mode'] != mode.name || j['level'] != level.name || j['target'] != target) {
      throw const FormatException('settings mismatch');
    }
    final sc = (j['score'] as List<dynamic>).cast<int>();
    score[0] = sc[0];
    score[1] = sc[1];
    final cur = j['current'] as int;
    if (cur != white && cur != black) throw const FormatException('current');
    List<Move> moves(String k) => <Move>[
          for (final m in (j[k] as List<dynamic>? ?? const <dynamic>[]))
            Move.fromJson(m as List<dynamic>),
        ];
    final last = moves('lastMoves');
    _restoredHints = j['hints'] as int?;
    switch (j['phase']) {
      case 'opening':
        _startGame(opening: true, starter: white);
      case 'roll':
        _startGame(opening: false, starter: cur);
        board = BoardState.fromJson(j['board'] as Map<String, dynamic>);
        lastMoves = last;
        _toWaitingRoll();
      case 'over':
        final r = (j['result'] as List<dynamic>).cast<int>();
        final res = GameResult(r[0], WinKind.values[r[1]]);
        if (score[res.winner] >= target) throw const FormatException('over');
        _startGame(opening: false, starter: cur);
        _token++;
        board = BoardState.fromJson(j['board'] as Map<String, dynamic>);
        lastMoves = last;
        lastResult = res;
        phase = Phase.gameOver;
        message = resultTitle(res);
      case 'turn':
        final dice = (j['dice'] as List<dynamic>).cast<int>();
        final a = dice[0];
        final b = dice[1];
        if (a < 1 || a > 6 || b < 1 || b > 6) throw const FormatException('dice');
        _startGame(opening: false, starter: cur);
        _token++;
        board = BoardState.fromJson(j['board'] as Map<String, dynamic>);
        lastMoves = last;
        _beginTurn(a, b);
        final done = isHumanTurn ? moves('moves') : const <Move>[];
        if (done.isEmpty) return;
        // دور اللاعب: نعيد النقلات اللي انلعبت.
        final rules = _rules!;
        for (final m in done) {
          final ok = allowed.any(
              (x) => x.from == m.from && x.to == m.to && x.die == m.die);
          if (!ok) throw const FormatException('illegal saved move');
          final ap = board.applyMove(current, m);
          if (ap.result != null) throw const FormatException('saved win');
          board = ap.state;
          remaining.remove(m.die);
          used++;
          movesThisTurn = <Move>[...movesThisTurn, m];
          allowed = rules.allowed(board, remaining, used);
        }
        if (allowed.isEmpty) {
          phase = Phase.confirm;
          message = mode == GameMode.vsComputer
              ? 'خلصت نقلاتك'
              : 'خلصت نقلات ${playerName(current)}';
          final id = _token;
          _later(900, () {
            if (id == _token && phase == Phase.confirm) _endTurn();
          });
        }
      default:
        throw const FormatException('phase');
    }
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
    _select(null);
    _rules = null;
    _undoBoards.clear();
    _undoRemaining.clear();
    _undoMoveCounts.clear();
    movesThisTurn = <Move>[];
    lastMoves = <Move>[];
    hint = <Move>[];
    openingDice = null;
    lastResult = null;
    hintsLeft = _restoredHints ?? hintLimit(mode, level);
    _restoredHints = null;
    resignOffer = null;
    _declined = null;
    notice = null;
    _autoPlaying = false;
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
    if (isHumanTurn && mode == GameMode.vsComputer) unawaited(_maybeOfferResign());
    if (isHumanTurn) {
      message = mode == GameMode.vsComputer
          ? 'دورك، ارمِ الزهر'
          : 'دور ${playerName(current)}، ارمِ الزهر';
    } else {
      message = 'الكمبيوتر عم يرمي...';
      final id = _token;
      _later(700, () {
        if (id == _token && phase == Phase.waitingRoll && !isHumanTurn) {
          final a = _die();
          final b = _die();
          rollSeq++;
          _emit(GameEvent(GameEventType.dice,
              player: current, dice: <int>[a, b]));
          _beginTurn(a, b);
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
    _showNotice(message);
    rollSeq++;
    _emit(GameEvent(GameEventType.dice, player: current, dice: <int>[a, b]));
    _notify();
    final id = _token;
    _later(1700, () {
      if (id == _token) _beginTurn(a, b);
    });
  }

  void rollDice() {
    if (phase != Phase.waitingRoll || !isHumanTurn) return;
    final a = _die();
    final b = _die();
    rollSeq++;
    _emit(GameEvent(GameEventType.dice, player: current, dice: <int>[a, b]));
    _beginTurn(a, b);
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
    _undoMoveCounts.clear();
    hint = <Move>[];
    _select(null);
    openingDice = null;
    _turnStart = board;
    final rules = TurnRules(board, current, a, b);
    _rules = rules;

    if (rules.maxLen == 0) {
      allowed = <Move>[];
      phase = Phase.moving;
      message = isHumanTurn
          ? 'ما في ولا نقلة ممكنة، الدور رح ينتقل'
          : 'الكمبيوتر ما عنده نقلات';
      _showNotice(isHumanTurn ? 'ما في نقلات' : 'ما عنده نقلات');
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
      // ضد الكمبيوتر: إذا في دور واحد بس ممكن، بينلعب لحالو.
      if (mode == GameMode.vsComputer) {
        final turns = allTurns(board, current, a, b);
        if (turns.length == 1 && turns.first.moves.isNotEmpty) {
          unawaited(_autoPlay(turns.first.moves));
        }
      }
    } else {
      phase = Phase.aiThinking;
      allowed = <Move>[];
      message = 'الكمبيوتر عم يلعب...';
      _notify();
      unawaited(_runAi());
    }
  }

  /// الكمبيوتر بيفكّر من خلال [AiPlayer] (بالتطبيق: isolate لحاله، لحتى ما يعلّق الأنميشن).
  Future<TurnOption> _think(
          BoardState b, int p, List<int> dice, AiLevel level, int seed) =>
      _ai.choose(b, p, dice, level, seed);

  Future<void> _runAi() async {
    final id = _token;
    final thinking = _think(
        board, current, List<int>.of(remaining), level, _rng.nextInt(1 << 30));
    await Future<void>.delayed(const Duration(milliseconds: 850));
    final choice = await thinking;
    if (_disposed || id != _token) return;
    for (final m in choice.moves) {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (_disposed || id != _token) return;
      final before = board;
      final ap = board.applyMove(current, m);
      board = ap.state;
      _emit(GameEvent(GameEventType.move,
          player: current,
          moves: <Move>[m],
          before: before,
          pinned: _isPin(before, m, current),
          result: ap.result));
      remaining.remove(m.die);
      used++;
      movesThisTurn = <Move>[...movesThisTurn, m];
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
    if (phase != Phase.moving || !isHumanTurn || _autoPlaying) return;
    final sel = selected;
    if (sel != null) {
      final path = _selPaths[point];
      if (path != null) {
        _humanMoves(path);
        return;
      }
    }
    if (selectablePoints.contains(point) && sel != point) {
      _select(point);
    } else {
      _select(null);
    }
    _notify();
  }

  void onOffTap() {
    if (phase != Phase.moving || !isHumanTurn || _autoPlaying) return;
    if (selected == null) return;
    final path = _selPaths[bearOff];
    if (path != null) _humanMoves(path);
  }

  void clearSelection() {
    if (selected != null) {
      _select(null);
      _notify();
    }
  }

  /// بينفذ نقلة وحدة أو أكتر لنفس الحجر، وكلها بتنرجع بضغطة تراجع وحدة.
  void _humanMoves(List<Move> path) {
    final rules = _rules;
    if (rules == null || path.isEmpty) return;
    _undoBoards.add(board);
    _undoRemaining.add(List<int>.of(remaining));
    _undoMoveCounts.add(movesThisTurn.length);
    _select(null);
    hint = <Move>[];
    final before = board;
    var pinned = false;
    GameResult? res;
    final done = <Move>[];
    for (final m in path) {
      if (_isPin(board, m, current)) pinned = true;
      final ap = board.applyMove(current, m);
      board = ap.state;
      remaining.remove(m.die);
      used++;
      movesThisTurn = <Move>[...movesThisTurn, m];
      done.add(m);
      res = ap.result;
      if (res != null) break;
    }
    _emit(GameEvent(GameEventType.move,
        player: current,
        moves: done,
        before: before,
        pinned: pinned,
        result: res));
    final finalRes = res;
    if (finalRes != null) {
      _finishGame(finalRes);
      return;
    }
    allowed = rules.allowed(board, remaining, used);
    final last = path.last.to;
    if (allowed.isEmpty) {
      phase = Phase.confirm;
      if (undoAvailable) {
        message = 'خلصت نقلاتك، أكّد أو تراجع';
      } else {
        message = mode == GameMode.vsComputer
            ? 'خلصت نقلاتك'
            : 'خلصت نقلات ${playerName(current)}';
        final id = _token;
        _later(900, () {
          if (id == _token && phase == Phase.confirm) _endTurn();
        });
      }
    } else if (last != bearOff && selectablePoints.contains(last)) {
      // كمّل بنفس الحجر إذا بدك.
      _select(last);
    }
    _notify();
  }

  void undo() {
    if (!undoAvailable || !isHumanTurn || _undoBoards.isEmpty) return;
    if (phase != Phase.moving && phase != Phase.confirm) return;
    final rules = _rules;
    if (rules == null) return;
    board = _undoBoards.removeLast();
    remaining = _undoRemaining.removeLast();
    final count = _undoMoveCounts.removeLast();
    movesThisTurn = movesThisTurn.sublist(0, count);
    used = count;
    _select(null);
    hint = <Move>[];
    phase = Phase.moving;
    allowed = rules.allowed(board, remaining, used);
    message = 'اختار حجر وبعدين الخانة الخضرا';
    _notify();
  }

  void confirmTurn() {
    if (phase == Phase.confirm) _endTurn();
  }

  Future<void> requestHint() async {
    if (!hintAvailable || phase != Phase.moving || !isHumanTurn || allowed.isEmpty) {
      return;
    }
    // الاقتراح من بداية الدور الحالي (النقلات اللي انلعبت ما بترجع).
    final id = _token;
    final at = movesThisTurn.length;
    message = 'عم فكّر...';
    _notify();
    final choice = await _think(board, current, List<int>.of(remaining),
        AiLevel.hard, _rng.nextInt(1 << 30));
    if (_disposed || id != _token || movesThisTurn.length != at ||
        phase != Phase.moving) {
      return;
    }
    hint = choice.moves;
    hintsLeft--;
    _select(null);
    message = 'الدرب البرتقالي هو أحسن نقلة';
    _notify();
  }

  void _endTurn() {
    _token++;
    lastMoves = movesThisTurn;
    movesThisTurn = <Move>[];
    current = 1 - current;
    allowed = <Move>[];
    _select(null);
    hint = <Move>[];
    _undoBoards.clear();
    _undoRemaining.clear();
    _undoMoveCounts.clear();
    _rules = null;
    _toWaitingRoll();
    _notify();
  }

  void _finishGame(GameResult r) {
    _token++;
    resignOffer = null;
    lastResult = r;
    score[r.winner] += r.points;
    allowed = <Move>[];
    _select(null);
    hint = <Move>[];
    phase = Phase.ending;
    message = resultTitle(r);
    _notify();
    final id = _token;
    _later(r.kind == WinKind.khashab ? 1600 : 1000, () {
      if (id != _token) return;
      phase = score[r.winner] >= target ? Phase.matchOver : Phase.gameOver;
      _emit(GameEvent(GameEventType.result, player: r.winner, result: r));
      _notify();
    });
  }

  // ---------- حركة إجبارية وتسليم ----------

  Future<void> _autoPlay(List<Move> moves) async {
    final id = _token;
    _autoPlaying = true;
    for (final m in moves) {
      await Future<void>.delayed(const Duration(milliseconds: 550));
      if (_disposed || id != _token || phase != Phase.moving) break;
      _humanMoves(<Move>[m]);
    }
    _autoPlaying = false;
  }

  Future<void> _maybeOfferResign() async {
    final id = _token;
    final advice = await _ai.adviseResign(board, current, _rng.nextInt(1 << 30));
    if (_disposed || id != _token || phase != Phase.waitingRoll || advice == null) return;
    if (!shouldOfferResign(advice, _declined)) return;
    resignOffer = advice;
    _notify();
  }

  /// بعد ما ترفض: منرجع نعرض بس إذا النقاط زادت، أو مرة وحدة إذا صار شبه أكيد (98%).
  static bool shouldOfferResign(ResignAdvice next, ResignAdvice? declined) {
    if (declined == null) return true;
    if (next.points > declined.points) return true;
    return next.winChance >= 0.98 && declined.winChance < 0.98;
  }

  /// بتسلّم الدق: الكمبيوتر بياخد نقاط العرض.
  void acceptResign() {
    final o = resignOffer;
    if (o == null || !isHumanTurn) return;
    _finishGame(GameResult(1 - current, o.points >= 2 ? WinKind.mars : WinKind.normal));
  }

  /// بتكمّل اللعب.
  void declineResign() {
    final o = resignOffer;
    if (o == null) return;
    _declined = o;
    resignOffer = null;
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

class _PathNode {
  final BoardState state;
  final List<int> rem;
  final int used;
  final int at;
  final List<Move> path;

  _PathNode(this.state, this.rem, this.used, this.at, this.path);
}
