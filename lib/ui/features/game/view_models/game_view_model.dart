// بيدير الشوط: الأدوار، الزهر، نقلات اللاعب، الكمبيوتر، والنقاط.

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'package:mahbousa/data/repositories/achievements_repository.dart';
import 'package:mahbousa/domain/achievements/achievement.dart';
import 'package:mahbousa/domain/achievements/tracker.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/ai_player.dart';
import 'package:mahbousa/domain/game/dice_names.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/game/forced_release.dart';
import 'package:mahbousa/domain/game/resign.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/domain/story/ability.dart';
import 'package:mahbousa/domain/story/chapter.dart';
import 'package:mahbousa/domain/story/darkness.dart';
import 'package:mahbousa/domain/story/hunger.dart';
import 'package:mahbousa/domain/story/jar.dart';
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
/// say: الساكن بيحكي جملة ([GameEvent.tag] = الحدث بـ lines.json، مثلًا steal).
/// turnEnd: خلص دور [GameEvent.player] (الحكي عن الحبسات اللي لسا موجودة).
/// achievement: انفتح إنجاز جديد ([GameEvent.tag] = اسمه بـ [Achievement]).
enum GameEventType { dice, move, result, eaten, say, abilityReady, turnEnd, achievement }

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
    required AiLevel level,
    required this.target,
    required AiPlayer ai,
    Random? random,
    this.story,
    StoryRepository? storyRepo,
    AchievementsRepository? achievements,
  })  : _level = level,
        _ai = ai,
        _storyRepo = storyRepo,
        _achievements = achievements,
        _tracker = AchievementTracker(
          villainId: story?.chapter.villain.id,
          vsRobot: story == null && mode == GameMode.vsComputer,
          twoPlayers: mode == GameMode.twoPlayers,
        ),
        _rng = random ?? Random() {
    _startGame(opening: true, starter: white);
  }

  final GameMode mode;
  final AiLevel _level;

  /// مستوى الكمبيوتر. ضد سكان البيت بيتبع مستوى القصة، ولو تغيّر من الإعدادات بنص الدق.
  AiLevel get level => story != null ? (_storyRepo?.playLevel ?? _level) : _level;

  /// أسهل مستوى لعب فيه الكمبيوتر بهالشوط ("شيخ الطاولة" بس إذا الشوط كله صعب).
  AiLevel _lowest = AiLevel.hard;

  final AchievementsRepository? _achievements;
  final AchievementTracker _tracker;
  final int target;
  final AiPlayer _ai;

  /// دق من وضع القصة (لعنات وقدرات)، أو null للعب العادي.
  final StoryContext? story;
  final StoryRepository? _storyRepo;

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

  /// اللعب واقف (قائمة الإيقاف مفتوحة): الكمبيوتر والساعة بيستنّوا.
  bool paused = false;
  Completer<void>? _resume;

  /// الساعة وقت الإيقاف: قديش باقي منها.
  int? _clockLeft;
  DateTime _clockStart = DateTime.now();
  int _clockTotal = 0;

  /// مين سلّم آخر دق (null = الدق خلص لعب).
  int? _resignedBy;

  /// عرض تسليم من الكمبيوتر (null = ما في عرض).
  ResignAdvice? resignOffer;
  ResignAdvice? _declined;

  /// رسالة مهمة قصيرة بتطلع لحظة فوق الطاولة؛ [noticeSeq] بيزيد مع كل وحدة.
  String? notice;
  int noticeSeq = 0;

  /// الكمبيوتر عم يلعب عنك حركة إجبارية (اللمسات بتنتجاهل).
  bool _autoPlaying = false;
  List<int>? openingDice;
  GameResult? lastResult;
  String message = '';

  TurnRules? _rules;

  // ---------- وضع القصة ----------

  final HungerTracker _hunger = HungerTracker();

  /// شحنة القدرة: بتبدأ فاضية كل دق، وبتعبّى مع تقدّم البطل ([abilityChargeMax] = جاهزة).
  /// كل خانة 1 وكل حبسة 20 زيادة: الدق كله تقريبًا 360 خانة، يعني 3-4 مرات بالدق (أكتر شوي مع الحبس).
  int abilityCharge = 0;
  static const int abilityChargeMax = 100;
  static const int pinCharge = 20;

  /// كم مرة باقي الساكن يعيد الزهر بهالدق.

  /// الشبكة: خانات مسكّرة عالبطل، وكم دور للساحرة لحد ما تحيكهن من جديد.
  Set<int> webs = const <int>{};
  int _webTurns = 0;

  /// الاستحواذ: كم مرة باقي الشيطان يلعب دورك عنك بهالدق، وكم دور لعبت.
  int possessionLeft = 0;
  int _heroTurns = 0;

  /// الحصّة: زهرة الجوز اللي أخدها الساكن من دورك، بيلعبها قبل ما يرمي (أو null).
  int? stolenDie;

  /// القمقم: الكومة المسجونة من حجارك (أو null) وكم دور إلك باقي.
  int? jarPoint;
  int jarLeft = 0;
  int _jarCount = 0;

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

  /// اللوح ببداية الدور.
  BoardState _turnStart = BoardState.initial();
  bool _disposed = false;

  /// لكل خانة ممكن يوصلها الحجر المختار: النقلات اللازمة (وحدة أو أكتر).
  Map<int, List<Move>> _selPaths = <int, List<Move>>{};

  /// بيتغير مع كل دور جديد، لحتى ما ينفذ مؤقت قديم على دور جديد.
  int _token = 0;

  /// بيزيد مع كل رمية زهر (للأنميشن).
  int rollSeq = 0;

  void Function(GameEvent event)? onEvent;

  void _emit(GameEvent e) {
    switch (e.type) {
      case GameEventType.move:
        _award(_tracker.onBoard(board));
      case GameEventType.eaten:
        _tracker.onEaten();
      case GameEventType.say when e.tag == 'timeout':
        _tracker.onTimeout();
      default:
        break;
    }
    if (!_disposed) onEvent?.call(e);
  }

  /// بيفتح الإنجازات الجديدة وبيخبّر الواجهة فيهن.
  void _award(Iterable<Achievement> earned) {
    final repo = _achievements;
    if (repo == null || earned.isEmpty) return;
    for (final a in repo.unlock(earned)) {
      _emit(GameEvent(GameEventType.achievement, tag: a.name));
    }
  }

  bool _isPin(BoardState before, Move m, int player) =>
      m.to != bearOff && before.tc[m.to] == 1 - player;

  // ---------- معلومات للواجهة ----------

  bool get isHumanTurn => mode == GameMode.twoPlayers || current == white;
  bool get hasMoves => allowed.isNotEmpty;

  bool get isStory => story != null;

  /// فصل من القصة نفسها (مش مباراة سريعة ضد ساكن): بيتسجّل وبيكمّل القصة.
  bool get isStoryRun => story != null && !story!.quick;

  /// اللوح اللي بتنحسب عليه نقلات البطل: بالشبكة، خاناتها مسكّرة (النقلات صحيحة عاللوح الحقيقي).
  BoardState get _rulesBoard =>
      isHumanTurn ? jarView(webView(board, webs, white), jarPoint, white) : board;
  bool _has(Curse c) => story?.chapter.has(c) ?? false;
  Ability? get ability => story?.ability;

  /// العتمة: خانات حجار الساكن اللي ما بتنشاف.
  /// (قبل أول نقلة للساكن بالدق ما في عتمة.)
  Set<int> get hiddenPoints =>
      _has(Curse.darkness) && _villainMoved ? darkPoints(board) : const <int>{};

  /// الساكن لعب أول دور إله بهالدق (العتمة بتبلّش بعده).
  bool _villainMoved = false;

  /// الجوع: خانة الحجر المحبوس -> كم دور باقي قبل ما ينأكل.
  Map<int, int> get hungerMarks =>
      _has(Curse.hunger) ? _hunger.turnsLeft(board) : const <int, int>{};

  bool get abilityReady => abilityCharge >= abilityChargeMax;

  bool get _diceAbilityReady {
    final a = ability;
    return a != null && isDiceAbility(a) && abilityReady;
  }

  /// القدرة متاحة هلق؟
  bool get canUseAbility {
    final a = ability;
    if (a == null || !abilityReady || !isHumanTurn) {
      return false;
    }
    return switch (a) {
      Ability.patience ||
      Ability.calculation =>
        phase == Phase.moving && used == 0 && !_autoPlaying && d1 > 0,
      Ability.daring || Ability.luck => phase == Phase.waitingRoll,
    };
  }

  /// خيارات الحساب للزهر الحالي.
  List<(int, int)> get calculationChoices => calculationOptions(d1, d2);

  String get _opp => story?.chapter.villain.name ?? 'الكمبيوتر';

  void _showNotice(String text) {
    notice = text;
    noticeSeq++;
  }

  Set<int> get selectablePoints =>
      (phase == Phase.moving && isHumanTurn) ? allowed.map((m) => m.from).toSet() : <int>{};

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
        final moves = (node.path.isEmpty ? allowed : rules.allowed(node.state, node.rem, node.used))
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

  bool _isResign(GameResult r) => _resignedBy != null && identical(r, lastResult);

  String resultTitle(GameResult r) => _isResign(r)
      ? 'تسليم'
      : switch (r.kind) {
          WinKind.khashab => 'خشب!',
          WinKind.mars => 'مارس!',
          WinKind.normal => 'ربح الدق',
        };

  String resultSubtitle(GameResult r) {
    final youWon = mode == GameMode.vsComputer && r.winner == white;
    final aiWon = mode == GameMode.vsComputer && r.winner == black;
    final w = playerName(r.winner);
    final l = playerName(1 - r.winner);
    if (_isResign(r)) {
      if (aiWon) return 'سلّمت الدق، ${_pts(r.points)} لـ $_opp';
      return '$l سلّم الدق، ${_pts(r.points)} لـ $w';
    }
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

  /// "نقطة" / "نقطتين" / "5 نقاط".
  String _pts(int n) => switch (n) {
        1 => 'نقطة',
        2 => 'نقطتين',
        _ => '$n نقاط',
      };

  String matchWinnerText() {
    final r = lastResult;
    if (r == null) return '';
    final st = story;
    if (st != null && st.quick) {
      return r.winner == white
          ? 'ربحت الشوط'
          : '${st.chapter.villain.name} ربح الشوط... جرّب كمان مرة';
    }
    if (st != null) {
      return r.winner == white
          ? 'غلبت ${st.chapter.villain.name}! الباب اللي بعده انفتح'
          : '${st.chapter.villain.name} غلبك... جرّب كمان مرة';
    }
    if (mode == GameMode.vsComputer) {
      return r.winner == white ? 'ربحت الشوط' : 'روبو ربح الشوط... جرّب كمان مرة';
    }
    return '${playerName(r.winner)} ربح الشوط';
  }

  // ---------- أدوات داخلية ----------

  int _die() => _rng.nextInt(6) + 1;

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  void _later(int ms, void Function() fn) {
    unawaited(_wait(ms).then((_) {
      if (!_disposed) fn();
    }));
  }

  /// مهلة بتوقف مع الإيقاف المؤقت: بعد [ms] بتستنى لحتى يكمّل اللعب.
  Future<void> _wait(int ms) async {
    await Future<void>.delayed(Duration(milliseconds: ms));
    while (paused && !_disposed) {
      await (_resume ??= Completer<void>()).future;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _resume?.complete();
    _resume = null;
    super.dispose();
  }

  /// للاختبارات: بيحط الطاولة جاهزة لدور اللاعب (مع زهر، أو بانتظار الرمي إذا [dice] null).
  @visibleForTesting
  void debugSetPosition(BoardState b, {List<int>? dice}) {
    _startGame(opening: false, starter: white);
    _token++;
    board = b;
    if (dice == null) {
      _toWaitingRoll();
    } else {
      _beginTurn(dice[0], dice[1]);
    }
    _notify();
  }

  // ---------- سير اللعبة ----------

  void _startGame({required bool opening, required int starter}) {
    _token++;
    if (opening) {
      _tracker.newMatch();
      _lowest = level;
    } else {
      _tracker.newGame();
    }
    board = BoardState.initial();
    current = starter;
    d1 = 0;
    d2 = 0;
    remaining = <int>[];
    used = 0;
    allowed = <Move>[];
    _select(null);
    _rules = null;
    movesThisTurn = <Move>[];
    lastMoves = <Move>[];
    openingDice = null;
    lastResult = null;
    resignOffer = null;
    _declined = null;
    _resignedBy = null;
    _clockLeft = null;
    notice = null;
    _autoPlaying = false;
    _hunger.reset();
    _villainMoved = false;
    abilityCharge = 0;
    webs = _has(Curse.web) ? spinWebs(BoardState.initial(), white, _rng) : const <int>{};
    _webTurns = 0;
    possessionLeft = _has(Curse.possession) ? 1 : 0;
    _heroTurns = 0;
    stolenDie = null;
    jarPoint = null;
    jarLeft = 0;
    _jarCount = 0;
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
    final jp = jarPoint;
    if (jp != null && board.tc[jp] != white) jarPoint = null; // انحبس تحت حجر إله: خلص السجن
    if (isHumanTurn && mode == GameMode.vsComputer) unawaited(_maybeOfferResign());
    if (isHumanTurn) {
      message = mode == GameMode.vsComputer
          ? 'دورك، ارمِ الزهر'
          : 'دور ${playerName(current)}، ارمِ الزهر';
    } else {
      message = '$_opp عم يرمي...';
      final id = _token;
      _later(700, () {
        if (id == _token && phase == Phase.waitingRoll && !isHumanTurn) {
          unawaited(_aiRoll(id));
        }
      });
    }
  }

  /// رمية الساكن (وقبلها نقلة الحصّة إذا أخد وحدة من جوزك).
  Future<void> _aiRoll(int id) async {
    final stolen = stolenDie;
    if (stolen != null) {
      stolenDie = null;
      if (!await _playStolen(id, stolen)) return;
    }
    final a = _die();
    final b = _die();
    rollSeq++;
    _showNotice(rollName(a, b));
    _emit(GameEvent(GameEventType.dice, player: current, dice: <int>[a, b]));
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
    if (phase != Phase.waitingRoll || !isHumanTurn) return;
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
    // الحصّة: جوزك بـ 3 نقلات، والرابعة للساكن.
    final steal = isStory && isHumanTurn && _has(Curse.steal) && a == b;
    remaining = steal ? <int>[a, a, a] : diceList(a, b);
    if (steal) {
      stolenDie = a;
      _showNotice('$_opp سرق النقلة الرابعة!');
      _emit(GameEvent(GameEventType.say, player: black, tag: 'steal'));
    }
    used = 0;
    movesThisTurn = <Move>[];
    _select(null);
    openingDice = null;
    _turnStart = board;
    final rules = TurnRules(_rulesBoard, current, a, b, dice: List<int>.of(remaining));
    _rules = rules;

    if (rules.maxLen == 0) {
      allowed = <Move>[];
      phase = Phase.moving;
      message = isHumanTurn ? 'ما في ولا نقلة ممكنة، الدور رح ينتقل' : 'الكمبيوتر ما عنده نقلات';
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
      // (صبر/حساب) منستنى لتقرر، إلا إذا الرمية جوز وكل نقلاتها شيل (ما في داعي للقدرة).
      if (mode == GameMode.vsComputer) {
        final turns = allTurnsFromDice(_rulesBoard, current, remaining);
        if (turns.length == 1 && turns.first.moves.isNotEmpty) {
          final moves = turns.first.moves;
          final goodRoll = a == b && moves.every((m) => m.to == bearOff);
          if (!_diceAbilityReady || goodRoll) {
            unawaited(_autoPlay(moves));
            return;
          }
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
  Future<TurnOption> _think(BoardState b, int p, List<int> dice, AiLevel level, int seed) =>
      _ai.choose(b, p, dice, level, seed);

  Future<void> _runAi() async {
    final id = _token;
    if (level.index < _lowest.index) _lowest = level;
    final thinking = _think(board, current, List<int>.of(remaining), level, _rng.nextInt(1 << 30));
    await _wait(850);
    final choice = await thinking;
    if (_disposed || id != _token) return;
    for (final m in choice.moves) {
      await _wait(600);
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
          player: current, moves: <Move>[m], before: before, pinned: pinned, result: ap.result));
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
    await _wait(500);
    if (_disposed || id != _token) return;
    if (isStory && _has(Curse.jar) && jarPoint == null && ++_jarCount >= jarEvery) {
      final p = await _ai.jarTarget(board, white);
      if (_disposed || id != _token) return;
      if (p != null) {
        _jarCount = 0;
        jarPoint = p;
        jarLeft = jarTurns;
        _showNotice('$_opp سجن حجارك بالقمقم!');
        _emit(GameEvent(GameEventType.say, player: black, tag: 'jar'));
        _notify();
        await _wait(700);
        if (_disposed || id != _token) return;
      }
    }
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

  /// شحن قدرة البطل: +1 لكل خطوة فعلية (الشيل بالخطوات اللي انصرفت)، و+20 لما بيحبس حجر.
  void _charge(Move m, bool pin) {
    if (story == null || current != white) return;
    final pips = m.to == bearOff ? min(m.die, relOf(current, m.from) + 1) : m.die;
    final was = abilityReady;
    abilityCharge = min(abilityChargeMax, abilityCharge + pips + (pin ? pinCharge : 0));
    // صوت صغير بس (بلا جملة)
    if (!was && abilityReady) _emit(const GameEvent(GameEventType.abilityReady));
  }

  /// بينفذ نقلة وحدة أو أكتر لنفس الحجر (ما في تأكيد ولا تراجع: اللي بينلعب ما بيرجع).
  void _humanMoves(List<Move> path) {
    final rules = _rules;
    if (rules == null || path.isEmpty) return;
    _select(null);
    final before = board;
    var pinned = false;
    GameResult? res;
    final done = <Move>[];
    for (final m in path) {
      final isPin = _isPin(board, m, current);
      if (isPin) pinned = true;
      _charge(m, isPin);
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
        player: current, moves: done, before: before, pinned: pinned, result: res));
    final finalRes = res;
    if (finalRes != null) {
      _finishGame(finalRes);
      return;
    }
    allowed = rules.allowed(_rulesBoard, remaining, used);
    final last = path.last.to;
    if (allowed.isEmpty) {
      phase = Phase.confirm;
      message = mode == GameMode.vsComputer ? 'خلصت نقلاتك' : 'خلصت نقلات ${playerName(current)}';
      final id = _token;
      _later(900, () {
        if (id == _token && phase == Phase.confirm) _endTurn();
      });
    } else if (last != bearOff && selectablePoints.contains(last)) {
      // كمّل بنفس الحجر إذا بدك.
      _select(last);
    }
    if (allowed.isNotEmpty) _startClock(clockMoveMs);
    _notify();
  }

  void _endTurn() {
    _token++;
    _stopClock();
    _checkForcedRelease();
    if (isStory && current == black && _has(Curse.hunger)) _feedHunger();
    if (current == white && jarPoint != null && --jarLeft <= 0) {
      jarPoint = null;
      _showNotice('انفتح القمقم');
    }
    if (isStory && current == black && _has(Curse.web) && ++_webTurns >= webRespinTurns) {
      _webTurns = 0;
      webs = spinWebs(board, white, _rng);
      _showNotice('$_opp حاكت شباك جديدة');
      _emit(GameEvent(GameEventType.say, player: black, tag: 'web'));
    }
    if (current == black && movesThisTurn.isNotEmpty) _villainMoved = true;
    _emit(GameEvent(GameEventType.turnEnd, player: current));
    lastMoves = movesThisTurn;
    movesThisTurn = <Move>[];
    current = 1 - current;
    allowed = <Move>[];
    _select(null);
    _rules = null;
    _toWaitingRoll();
    _notify();
  }

  void _finishGame(GameResult r) {
    _token++;
    resignOffer = null;
    lastResult = r;
    _stopClock();
    score[r.winner] += r.points;
    if (r.winner == white && r.kind != WinKind.normal) _heroBigWin = true;
    final st = story;
    if (st != null && score[r.winner] >= target) {
      final won = r.winner == white;
      starsEarned = won ? starsFor(score: score, hadBigWin: _heroBigWin) : 0;
      if (!st.quick) {
        _storyRepo?.record(st.chapter.id,
            won: won, stars: starsEarned!, hard: _lowest == AiLevel.hard && level == AiLevel.hard);
      }
    }
    _awardGame(r);
    allowed = <Move>[];
    _select(null);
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

  /// إنجازات آخر الدق (والشوط، والقصة).
  void _awardGame(GameResult r) {
    final earned = _tracker.onGameEnd(r, score, target);
    final repo = _achievements;
    if (repo != null && mode == GameMode.vsComputer && r.winner == white) {
      if (r.kind == WinKind.khashab) earned.addAll(repo.addKhashabWin());
    }
    final sr = _storyRepo;
    if (sr != null && isStoryRun) {
      earned.addAll(
          storyAchievements(<int>[for (final c in chapters) sr.stars(c.id)], allHard: sr.allHard));
    }
    _award(earned);
  }

  // ---------- حركة إجبارية وتسليم ----------

  Future<void> _autoPlay(List<Move> moves) async {
    final id = _token;
    _autoPlaying = true;
    for (final m in moves) {
      await _wait(550);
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
    _resignedBy = current;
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

  /// الساكن بيلعب الزهرة اللي أخدها من جوزك (أحسن نقلة إله بالشبكة). false إذا خلص الدق أو انقطع.
  Future<bool> _playStolen(int id, int die) async {
    TurnOption? best;
    var bv = double.negativeInfinity;
    for (final t in allTurnsFromDice(board, current, <int>[die])) {
      if (t.moves.isEmpty) continue;
      final v = turnValue(t, current);
      if (v > bv) {
        bv = v;
        best = t;
      }
    }
    if (best == null) return true;
    await _wait(600);
    if (_disposed || id != _token || phase != Phase.waitingRoll) return false;
    final m = best.moves.first;
    final before = board;
    final ap = board.applyMove(current, m);
    board = ap.state;
    _showNotice('$_opp لعب النقلة المسروقة');
    _emit(GameEvent(GameEventType.move,
        player: current,
        moves: <Move>[m],
        before: before,
        pinned: _isPin(before, m, current),
        result: ap.result));
    final res = ap.result;
    if (res != null) {
      _finishGame(res);
      return false;
    }
    _notify();
    await _wait(700);
    return !_disposed && id == _token && phase == Phase.waitingRoll;
  }

  void _feedHunger() {
    final r = _hunger.afterVillainTurn(board);
    if (r.eaten.isEmpty) return;
    final before = board;
    board = r.board;
    final ate = story?.chapter.villain.id == 'ghoula' ? 'أكلت' : 'أكل';
    _showNotice('$_opp $ate حجرك! رجع لورا');
    _emit(GameEvent(GameEventType.eaten, player: black, moves: r.eaten, before: before));
  }

  void _stopClock() {
    if (clockMs == 0) return;
    clockMs = 0;
    clockSeq++;
  }

  /// الساعة: إذا ما نقلت خلال [ms] (بعد مهلة الأنميشن) بتنلعب نقلة عشوائية عنك.
  void _startClock(int ms) {
    if (!_has(Curse.clock) ||
        !isHumanTurn ||
        phase != Phase.moving ||
        allowed.isEmpty ||
        _autoPlaying) {
      return;
    }
    clockMs = ms;
    _clockStart = DateTime.now();
    _clockTotal = ms + clockGraceMs;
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
    abilityCharge = 0;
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
    abilityCharge = 0;
    _showNotice('حسبتها: $a و $b');
    _beginTurn(a, b);
  }

  /// الجرأة: بترمي وأنت مختار رقم زهر واحد.
  void rollWithDaring(int value) {
    if (ability != Ability.daring || !canUseAbility || value < 1 || value > 6) return;
    abilityCharge = 0;
    final (a, b) = daringRoll(value, _rng);
    rollSeq++;
    _emit(GameEvent(GameEventType.dice, player: current, dice: <int>[a, b]));
    _beginTurn(a, b);
  }

  /// الحظ: بترمي جوز أكيد (الرقم عالحظ).
  void rollWithLuck() {
    if (ability != Ability.luck || !canUseAbility) return;
    abilityCharge = 0;
    final (a, b) = luckRoll(_rng);
    rollSeq++;
    _showNotice('الحظ معك: ${rollName(a, b)}!');
    _emit(GameEvent(GameEventType.dice, player: current, dice: <int>[a, b]));
    _beginTurn(a, b);
  }

  /// للاختبارات: بيحط وضع معيّن عاللوح (قبل الرمية).
  // ---------- الإيقاف المؤقت والتسليم من القائمة ----------

  /// بيوقّف اللعب (الكمبيوتر بيستنى، والساعة بتحفظ الوقت الباقي).
  void pause() {
    if (paused) return;
    paused = true;
    if (clockMs > 0) {
      final spent = DateTime.now().difference(_clockStart).inMilliseconds;
      _clockLeft = max(2000, _clockTotal - spent - clockGraceMs);
      _stopClock();
    }
    _notify();
  }

  /// بيكمّل اللعب من وين وقف.
  void resume() {
    if (!paused) return;
    paused = false;
    _resume?.complete();
    _resume = null;
    final left = _clockLeft;
    _clockLeft = null;
    if (left != null) _startClock(left);
    _notify();
  }

  /// مين بيسلّم من القائمة: انت ضد الكمبيوتر، واللي دوره باللعب على نفس الجوال.
  int get resigner => mode == GameMode.vsComputer ? white : current;

  /// في دق عم ينلعب هلق؟
  bool get canResign => const <Phase>{
        Phase.waitingRoll,
        Phase.moving,
        Phase.confirm,
        Phase.aiThinking,
      }.contains(phase);

  /// قديش بياخد الخصم إذا سلّمت هلق (1، أو 2 إذا المارس قريب).
  Future<int> resignCost() => _ai.resignPoints(board, resigner);

  /// [resigner] بيسلّم الدق بـ [points] نقطة.
  void resign(int points) {
    if (!canResign) return;
    final r = resigner;
    paused = false;
    _resume?.complete();
    _resume = null;
    _clockLeft = null;
    _resignedBy = r;
    _finishGame(GameResult(1 - r, points >= 2 ? WinKind.mars : WinKind.normal));
  }

  /// بيصفّر النتيجة وبيبلّش الشوط من أوله.
  void restartMatch() {
    paused = false;
    _resume?.complete();
    _resume = null;
    newMatch();
  }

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
