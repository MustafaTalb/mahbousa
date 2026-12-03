// بيدير الشوط: الأدوار، الزهر، نقلات اللاعب، الكمبيوتر، والنقاط.

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/ai_player.dart';
import 'package:mahbousa/domain/game/dice_names.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/game/forced_release.dart';
import 'package:mahbousa/domain/game/resign.dart';
import 'package:mahbousa/data/repositories/saved_match_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/domain/story/ability.dart';
import 'package:mahbousa/domain/story/chapter.dart';
import 'package:mahbousa/domain/story/cube.dart';
import 'package:mahbousa/domain/story/darkness.dart';
import 'package:mahbousa/domain/story/hunger.dart';
import 'package:mahbousa/domain/story/possession.dart';
import 'package:mahbousa/domain/story/stars.dart';
import 'package:mahbousa/domain/story/story_context.dart';
import 'package:mahbousa/domain/story/web.dart';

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

/// eaten: الجوع أكل حجر للبطل ([GameEvent.moves] = الخانة لـ خانة البداية).
/// say: الساكن بيحكي جملة ([GameEvent.tag] = الحدث بـ lines.json، مثلًا reroll).
enum GameEventType { dice, move, result, eaten, say }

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

  /// للجمل ([GameEventType.say]).
  final String? tag;

  const GameEvent(
    this.type, {
    this.player = white,
    this.moves = const <Move>[],
    this.before,
    this.pinned = false,
    this.result,
    this.dice = const <int>[],
    this.tag,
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
    this.story,
    StoryRepository? storyRepo,
  })  : _ai = ai,
        _savedMatch = savedMatch,
        _storyRepo = storyRepo,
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

  /// دق من وضع القصة (لعنات وقدرات)، أو null للعب العادي.
  final StoryContext? story;
  final StoryRepository? _storyRepo;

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

  // ---------- وضع القصة ----------

  final HungerTracker _hunger = HungerTracker();

  /// كم مرة باقي تستعمل القدرة بهالدق.
  int abilityLeft = 0;

  /// كم مرة باقي الساكن يعيد الزهر بهالدق.
  int rerollsLeft = 0;

  /// الشبكة: خانات مسكّرة عالبطل، وكم دور للساحرة لحد ما تحيكهن من جديد.
  Set<int> webs = const <int>{};
  int _webTurns = 0;

  /// الاستحواذ: كم مرة باقي الشيطان يلعب دورك عنك بهالدق، وكم دور لعبت.
  int possessionLeft = 0;
  int _heroTurns = 0;

  /// مكعب الرهان (بالرهان بس بيتغيّر عن 1).
  final Cube cube = Cube();

  /// الساكن عم يعرض مضاعفة لهالقيمة (ناطر جوابك)، أو null.
  int? cubeOffer;

  /// عم نستنى قرار الساكن بالرهان.
  bool cubeThinking = false;

  /// الساعة: [clockMs] مدة العد الحالي (0 = ما في)، و[clockSeq] بيزيد مع كل عدّ جديد.
  int clockMs = 0;
  int clockSeq = 0;

  /// نجوم الفصل (بآخر الشوط بالقصة).
  int? starsEarned;
  bool _heroBigWin = false;
  bool _tipStart = false;
  bool _tipPin = false;
  bool _tipPinned = false;

  /// كم مللي ثانية بيستنى قبل ما يبلّش عد الساعة (أنميشن النقلة).
  static const int clockGraceMs = 400;
  static const int clockFirstMs = 15000;
  static const int clockMoveMs = 10000;

  /// حركة إجبارية ومعك قدرة عالزهر: هالمهلة لتستعملها قبل ما تنلعب لحالها.
  static const int forcedAbilityWindowMs = 2500;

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

  bool get isStory => story != null;

  /// اللوح اللي بتنحسب عليه نقلات البطل: بالشبكة، خاناتها مسكّرة (النقلات صحيحة عاللوح الحقيقي).
  BoardState get _rulesBoard => isHumanTurn && webs.isNotEmpty ? webView(board, webs, white) : board;
  bool _has(Curse c) => story?.chapter.has(c) ?? false;
  bool get hasCube => _has(Curse.bet);
  Ability? get ability => story?.ability;

  /// العتمة: خانات حجار الساكن اللي ما بتنشاف.
  Set<int> get hiddenPoints => _has(Curse.darkness) ? darkPoints(board) : const <int>{};

  /// الجوع: خانة الحجر المحبوس -> كم دور باقي قبل ما ينأكل.
  Map<int, int> get hungerMarks => _has(Curse.hunger) ? _hunger.turnsLeft() : const <int, int>{};

  bool get _diceAbilityReady {
    final a = ability;
    return a != null && isDiceAbility(a) && abilityLeft > 0;
  }

  /// القدرة متاحة هلق؟
  bool get canUseAbility {
    final a = ability;
    if (a == null || abilityLeft <= 0 || !isHumanTurn || cubeOffer != null || cubeThinking) return false;
    return switch (a) {
      Ability.patience || Ability.calculation =>
        phase == Phase.moving && used == 0 && !_autoPlaying && d1 > 0,
      Ability.daring || Ability.luck => phase == Phase.waitingRoll,
    };
  }

  /// خيارات الحساب للزهر الحالي.
  List<(int, int)> get calculationChoices => calculationOptions(d1, d2);

  /// فيك تضاعف الرهان هلق (قبل ما ترمي).
  bool get canDouble =>
      hasCube && isHumanTurn && phase == Phase.waitingRoll && cubeOffer == null && !cubeThinking &&
      cube.canDouble(white);

  String get _opp => story?.chapter.villain.name ?? 'الكمبيوتر';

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
      _PathNode(_rulesBoard, List<int>.of(remaining), used, from, <Move>[]),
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
  List<Move> get trail {
    // بالعتمة ما منورجي درب الساكن.
    if (_has(Curse.darkness) && trailPlayer == black) return const <Move>[];
    return phase == Phase.aiThinking ? movesThisTurn : lastMoves;
  }

  int get trailPlayer => phase == Phase.aiThinking ? current : 1 - current;

  String playerName(int p) {
    if (mode == GameMode.vsComputer) return p == white ? 'أنت' : _opp;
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
      if (youWon) return 'حبست أم $_opp وأخدت ${_pts(5)}';
      if (aiWon) return '$_opp حبس أمك وأخد ${_pts(5)}';
      return '$w حبس أم $l وأخد 5 نقاط';
    }
    if (r.kind == WinKind.mars) {
      if (youWon) return 'شلت كل حجارك قبل ما يشيل ولا حجر، ${_pts(2)} إلك';
      if (aiWon) return '$_opp شال كل حجاره قبل ما تشيل ولا حجر، ${_pts(2)} إله';
      return '$w شال كل حجاره قبل ما يشيل $l ولا حجر، نقطتين';
    }
    if (youWon) return 'ربحت الدق، ${_pts(1)} إلك';
    if (aiWon) return '$_opp ربح الدق، ${_pts(1)} إله';
    return '$w ربح الدق، نقطة';
  }

  /// "نقطة" / "نقطتين" / "5 نقاط"، مضروبة بالرهان.
  String _pts(int base) {
    final n = base * cube.value;
    final word = switch (n) {
      1 => 'نقطة',
      2 => 'نقطتين',
      _ => '$n نقاط',
    };
    return cube.value > 1 ? '$word (الرهان ×${cube.value})' : word;
  }

  String matchWinnerText() {
    final r = lastResult;
    if (r == null) return '';
    final st = story;
    if (st != null) {
      return r.winner == white
          ? 'غلبت ${st.chapter.villain.name}! الباب اللي بعده انفتح'
          : '${st.chapter.villain.name} غلبك... جرّب كمان مرة';
    }
    if (mode == GameMode.vsComputer) {
      return r.winner == white
          ? 'ربحت الشوط'
          : 'روبو ربح الشوط... جرّب كمان مرة';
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
          allowed = rules.allowed(_rulesBoard, remaining, used);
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
    _hunger.reset();
    abilityLeft = story?.usesPerGame ?? 0;
    rerollsLeft = story?.chapter.rerolls ?? 0;
    webs = _has(Curse.web) ? spinWebs(BoardState.initial(), white, _rng) : const <int>{};
    _webTurns = 0;
    possessionLeft = _has(Curse.possession) ? 1 : 0;
    _heroTurns = 0;
    cube.reset();
    cubeOffer = null;
    cubeThinking = false;
    _stopClock();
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
    if (isHumanTurn && mode == GameMode.vsComputer && !hasCube) unawaited(_maybeOfferResign());
    if (isHumanTurn) {
      message = mode == GameMode.vsComputer
          ? 'دورك، ارمِ الزهر'
          : 'دور ${playerName(current)}، ارمِ الزهر';
    } else {
      message = '$_opp عم يرمي...';
      final id = _token;
      _later(700, () {
        if (id == _token && phase == Phase.waitingRoll && !isHumanTurn) {
          unawaited(_aiPreRoll(id));
        }
      });
    }
  }

  /// قبل رمية الساكن: بالرهان ممكن يضاعف.
  Future<void> _aiPreRoll(int id) async {
    if (hasCube && cube.canDouble(current)) {
      final chance = await _ai.winChance(board, current, current, _rng.nextInt(1 << 30));
      if (_disposed || id != _token || phase != Phase.waitingRoll) return;
      if (chance >= cubeDoubleAt) {
        cubeOffer = cube.value * 2;
        _emit(GameEvent(GameEventType.say, player: current, tag: 'cube_offer'));
        message = '$_opp بدّه يضاعف الرهان لـ ×$cubeOffer';
        _showNotice('$_opp بيضاعف الرهان!');
        _notify();
        return; // ناطر جوابك
      }
    }
    await _aiRoll(id);
  }

  /// رمية الساكن، ومعها الزهر الملعون.
  Future<void> _aiRoll(int id) async {
    var a = _die();
    var b = _die();
    rollSeq++;
    _showNotice(rollName(a, b));
    _emit(GameEvent(GameEventType.dice, player: current, dice: <int>[a, b]));
    if (_has(Curse.cursedDice) && rerollsLeft > 0) {
      d1 = a;
      d2 = b;
      remaining = diceList(a, b);
      _notify();
      final again = await _ai.wantsReroll(board, current, a, b);
      if (_disposed || id != _token || phase != Phase.waitingRoll) return;
      if (again) {
        await Future<void>.delayed(const Duration(milliseconds: 900));
        if (_disposed || id != _token || phase != Phase.waitingRoll) return;
        rerollsLeft--;
        _showNotice('$_opp لعن الزهر!');
        _emit(GameEvent(GameEventType.say, player: current, tag: 'reroll'));
        a = _die();
        b = _die();
        rollSeq++;
        _showNotice('$_opp لعن الزهر! ${rollName(a, b)}');
        _emit(GameEvent(GameEventType.dice, player: current, dice: <int>[a, b]));
      }
    }
    _beginTurn(a, b);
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
    if (phase != Phase.waitingRoll || !isHumanTurn || cubeThinking || cubeOffer != null) return;
    final a = _die();
    final b = _die();
    rollSeq++;
    _showNotice(rollName(a, b));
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
    final rules = TurnRules(_rulesBoard, current, a, b);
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
      // إذا معك قدرة عالزهر، منستنى شوي أكتر لحتى تلحق تستعملها.
      _later(isHumanTurn && _diceAbilityReady ? 2500 : 1700, () {
        if (id == _token) _endTurn();
      });
      return;
    }

    if (isHumanTurn) {
      phase = Phase.moving;
      allowed = rules.allowed(_rulesBoard, remaining, used);
      if (mode == GameMode.vsComputer) _heroTurns++;
      if (_maybePossess(a, b)) return;
      if ((story?.chapter.tutorial ?? false) && !_tipStart) {
        _tipStart = true;
        _showNotice('احبس حجاره: انزل على حجر وحيد إله');
      }
      message = mode == GameMode.vsComputer
          ? 'اختار حجر وبعدين الخانة الخضرا'
          : '${playerName(current)}: اختار حجر وبعدين الخانة الخضرا';
      _notify();
      // ضد الكمبيوتر: إذا في دور واحد بس ممكن، بينلعب لحالو. إذا معك قدرة عالزهر
      // (صبر/حساب) في مهلة قصيرة لتستعملها قبل ما ينلعب.
      if (mode == GameMode.vsComputer) {
        final turns = allTurns(_rulesBoard, current, a, b);
        if (turns.length == 1 && turns.first.moves.isNotEmpty) {
          final moves = turns.first.moves;
          if (!_diceAbilityReady) {
            unawaited(_autoPlay(moves));
            return;
          }
          _showNotice('حركة إجبارية... إلا إذا بدك تستعمل قدرتك');
          final id = _token;
          _later(forcedAbilityWindowMs, () {
            if (id == _token && phase == Phase.moving && used == 0) unawaited(_autoPlay(moves));
          });
          return;
        }
      }
      _startClock(clockFirstMs);
    } else {
      phase = Phase.aiThinking;
      allowed = <Move>[];
      message = '$_opp عم يلعب...';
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
      final pinned = _isPin(before, m, current);
      if (pinned && ap.result == null && (story?.chapter.tutorial ?? false) && !_tipPinned) {
        _tipPinned = true;
        _showNotice('انحبس حجرك! ما بيتحرك لحتى يقوم عنه');
      }
      _emit(GameEvent(GameEventType.move,
          player: current,
          moves: <Move>[m],
          before: before,
          pinned: pinned,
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
    if (pinned && res == null && (story?.chapter.tutorial ?? false) && !_tipPin) {
      _tipPin = true;
      _showNotice('حبسته! ما بيتحرك لحتى تقوم عنه');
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
    allowed = rules.allowed(_rulesBoard, remaining, used);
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
    if (allowed.isNotEmpty) _startClock(clockMoveMs);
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
    allowed = rules.allowed(_rulesBoard, remaining, used);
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
    final clockWasOn = clockMs > 0;
    _stopClock();
    _notify();
    final choice = await _think(_rulesBoard, current, List<int>.of(remaining),
        AiLevel.hard, _rng.nextInt(1 << 30));
    if (_disposed || id != _token || movesThisTurn.length != at ||
        phase != Phase.moving) {
      return;
    }
    hint = choice.moves;
    hintsLeft--;
    _select(null);
    message = 'الدرب البرتقالي هو أحسن نقلة';
    if (clockWasOn) _startClock(clockMoveMs);
    _notify();
  }

  void _endTurn() {
    _token++;
    _stopClock();
    _checkForcedRelease();
    if (isStory && current == black && _has(Curse.hunger)) _feedHunger();
    if (isStory && current == black && _has(Curse.web) && ++_webTurns >= webRespinTurns) {
      _webTurns = 0;
      webs = spinWebs(board, white, _rng);
      _showNotice('$_opp حاكت شباك جديدة');
      _emit(GameEvent(GameEventType.say, player: black, tag: 'web'));
    }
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
    _stopClock();
    cubeOffer = null;
    cubeThinking = false;
    score[r.winner] += r.points * cube.value;
    if (r.winner == white && r.kind != WinKind.normal) _heroBigWin = true;
    final st = story;
    if (st != null && score[r.winner] >= target) {
      final won = r.winner == white;
      starsEarned = won ? starsFor(score: score, hadBigWin: _heroBigWin) : 0;
      _storyRepo?.record(st.chapter.id, won: won, stars: starsEarned!);
    }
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

  /// الزهر جبر اللاعب يقوم عن حجر كان حابسه جنب خانة بداية الخصم (قريب من الخشب)؟
  void _checkForcedRelease() {
    if (d1 == 0) return;
    if (forcedReleases(_turnStart, board, current, d1, d2).isNotEmpty) {
      _emit(GameEvent(GameEventType.say, player: current, tag: 'forced_release'));
    }
  }

  /// الاستحواذ: مرة بالدق (بعد كم دور، وبس إذا في خيارات)، الشيطان بيلعب دورك بأسوأ نقلة.
  bool _maybePossess(int a, int b) {
    if (possessionLeft <= 0 || _heroTurns < 3 || _rng.nextInt(100) >= 40) return false;
    if (allTurns(board, current, a, b).length < 3) return false;
    possessionLeft--;
    final worst = worstTurn(board, current, a, b);
    _showNotice('$_opp استحوذ على إيدك!');
    _emit(GameEvent(GameEventType.say, player: 1 - current, tag: 'possess'));
    message = '$_opp عم يلعب عنك...';
    _notify();
    unawaited(_autoPlay(worst.moves));
    return true;
  }

  // ---------- وضع القصة: الجوع والساعة ----------

  void _feedHunger() {
    final r = _hunger.afterVillainTurn(board);
    if (r.eatenAt.isEmpty) return;
    final before = board;
    board = r.board;
    final ate = story?.chapter.villain.id == 'ghoula' ? 'أكلت' : 'أكل';
    _showNotice('$_opp $ate حجرك! رجع لأول الطريق');
    _emit(GameEvent(GameEventType.eaten,
        player: black,
        moves: <Move>[for (final a in r.eatenAt) Move(a, motherPoint(white), 0)],
        before: before));
  }

  void _stopClock() {
    if (clockMs == 0) return;
    clockMs = 0;
    clockSeq++;
  }

  /// الساعة: إذا ما نقلت خلال [ms] (بعد مهلة الأنميشن) بتنلعب نقلة عشوائية عنك.
  void _startClock(int ms) {
    if (!_has(Curse.clock) || !isHumanTurn || phase != Phase.moving || allowed.isEmpty || _autoPlaying) {
      return;
    }
    clockMs = ms;
    final seq = ++clockSeq;
    final id = _token;
    _later(ms + clockGraceMs, () {
      if (id != _token || seq != clockSeq || phase != Phase.moving || !isHumanTurn) return;
      if (allowed.isEmpty || _autoPlaying) return;
      final m = allowed[_rng.nextInt(allowed.length)];
      _showNotice('خلص الوقت!');
      _emit(const GameEvent(GameEventType.say, player: black, tag: 'timeout'));
      _humanMoves(<Move>[m]);
    });
  }

  // ---------- وضع القصة: القدرات ----------

  /// الصبر: بتعيد رمية الزهرين.
  void usePatience() {
    if (ability != Ability.patience || !canUseAbility) return;
    abilityLeft--;
    _showNotice('صبرت... ورميت من جديد');
    final a = _die();
    final b = _die();
    rollSeq++;
    _emit(GameEvent(GameEventType.dice, player: current, dice: <int>[a, b]));
    _beginTurn(a, b);
  }

  /// الحساب: زهر واحد +1 أو -1 (واحد من [calculationChoices]).
  void useCalculation(int a, int b) {
    if (ability != Ability.calculation || !canUseAbility) return;
    if (!calculationChoices.contains((a, b))) return;
    abilityLeft--;
    _showNotice('حسبتها: $a و $b');
    _beginTurn(a, b);
  }

  /// الجرأة: بترمي وأنت مختار رقم زهر واحد.
  void rollWithDaring(int value) {
    if (ability != Ability.daring || !canUseAbility || value < 1 || value > 6) return;
    abilityLeft--;
    final (a, b) = daringRoll(value, _rng);
    rollSeq++;
    _emit(GameEvent(GameEventType.dice, player: current, dice: <int>[a, b]));
    _beginTurn(a, b);
  }

  /// الحظ: بترمي جوز أكيد (الرقم عالحظ).
  void rollWithLuck() {
    if (ability != Ability.luck || !canUseAbility) return;
    abilityLeft--;
    final (a, b) = luckRoll(_rng);
    rollSeq++;
    _showNotice('الحظ معك: ${rollName(a, b)}!');
    _emit(GameEvent(GameEventType.dice, player: current, dice: <int>[a, b]));
    _beginTurn(a, b);
  }

  // ---------- وضع القصة: الرهان ----------

  /// بتضاعف الرهان قبل ما ترمي: الساكن بيقبل أو بيخسر الدق.
  Future<void> offerDouble() async {
    if (!canDouble) return;
    final id = _token;
    cubeThinking = true;
    message = '$_opp عم يفكّر بالرهان...';
    _notify();
    final chance = await _ai.winChance(board, current, 1 - current, _rng.nextInt(1 << 30));
    if (_disposed || id != _token || phase != Phase.waitingRoll) return;
    cubeThinking = false;
    if (chance >= cubeTakeAt) {
      cube.take(1 - current);
      _emit(GameEvent(GameEventType.say, player: 1 - current, tag: 'cube_take'));
      _showNotice('$_opp قبل: الرهان صار ×${cube.value}');
      message = 'دورك، ارمِ الزهر';
      _notify();
    } else {
      _showNotice('$_opp رفض الرهان');
      _emit(GameEvent(GameEventType.say, player: 1 - current, tag: 'cube_drop'));
      _finishGame(GameResult(current, WinKind.normal));
    }
  }

  /// بتقبل مضاعفة الساكن: المكعب بيصير معك، وهو بيرمي.
  void acceptDouble() {
    if (cubeOffer == null || phase != Phase.waitingRoll || isHumanTurn) return;
    cubeOffer = null;
    cube.take(white);
    _showNotice('قبلت: الرهان صار ×${cube.value}');
    message = '$_opp عم يرمي...';
    _notify();
    unawaited(_aiRoll(_token));
  }

  /// بترفض: الساكن بياخد الدق بقيمة الرهان الحالية.
  void dropDouble() {
    if (cubeOffer == null || phase != Phase.waitingRoll || isHumanTurn) return;
    cubeOffer = null;
    _finishGame(GameResult(current, WinKind.normal));
  }

  /// للاختبارات: بيحط وضع معيّن عاللوح (قبل الرمية).
  @visibleForTesting
  void debugSetBoard(BoardState b) {
    board = b;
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
    starsEarned = null;
    _heroBigWin = false;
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
