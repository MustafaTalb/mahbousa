import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/i18n/lang.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/data/services/key_value_store.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/ai_player.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/game/resign.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/domain/story/chapter.dart';
import 'package:mahbousa/domain/story/hunger.dart';
import 'package:mahbousa/domain/story/abyss_chains.dart';
import 'package:mahbousa/domain/story/collapse.dart';
import 'package:mahbousa/domain/story/fire.dart';
import 'package:mahbousa/domain/story/story_context.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';

/// كمبيوتر وهمي: بيسجّل اللوح اللي انعطاه، وقراراته بالقصة محددة سلفًا.
class FakeAi implements AiPlayer {
  FakeAi({this.jarAt, this.avoidFrom});

  /// القمقم: الخانة اللي بيسجنها (null = أول كومة للبطل).
  int? jarAt;
  int jarAsks = 0;

  /// إذا محدد: الساكن ما بيحرّك من هالخانة إذا بيقدر.
  int? avoidFrom;
  final List<BoardState> seen = <BoardState>[];

  @override
  Future<TurnOption> choose(
      BoardState board, int player, List<int> dice, AiLevel level, int seed) async {
    seen.add(board);
    final turns = allTurnsFromDice(board, player, dice);
    final avoid = avoidFrom;
    if (avoid != null) {
      final keep = turns.where((t) => t.moves.every((m) => m.from != avoid)).toList();
      if (keep.isNotEmpty) return keep.first;
    }
    return chooseTurn(board, player, dice, AiLevel.medium, Random(seed));
  }

  @override
  Future<ResignAdvice?> adviseResign(BoardState board, int human, int seed) async => null;

  @override
  Future<int> resignPoints(BoardState board, int resigner) async => 1;

  @override
  Future<int?> jarTarget(BoardState board, int hero) async {
    jarAsks++;
    final at = jarAt;
    if (at != null) return at;
    for (var a = 0; a < 24; a++) {
      if (board.tc[a] == hero) return a;
    }
    return null;
  }
}

Chapter _chapter({Set<Curse> curses = const <Curse>{}, int target = 2}) => Chapter(
      id: 'test',
      villain: villains[1],
      room: const Txt('غرفة', 'Room'),
      target: target,
      intro: const Txt('', ''),
      themeName: 'شامي صدف',
      curses: curses,
    );

GameViewModel _vm(FakeAi ai, Chapter ch,
        {String hero = 'hajji', StoryRepository? repo, int seed = 1}) =>
    GameViewModel(
      mode: GameMode.vsComputer,
      level: AiLevel.medium,
      target: ch.target,
      ai: ai,
      random: Random(seed),
      story: StoryContext(chapter: ch, hero: characterById(hero)),
      storyRepo: repo,
    );

/// بيلعب عن البطل (أول نقلة مسموحة) لحد ما يصير [until].
Future<void> _drive(WidgetTester t, GameViewModel vm, bool Function() until,
    {int steps = 600}) async {
  for (var i = 0; i < steps && !until(); i++) {
    if (vm.phase == Phase.opening && vm.openingDice == null) {
      vm.rollOpening();
    } else if (vm.phase == Phase.waitingRoll && vm.isHumanTurn) {
      vm.rollDice();
    } else if (vm.phase == Phase.moving && vm.isHumanTurn && vm.allowed.isNotEmpty) {
      final m = vm.allowed.first;
      vm.onPointTap(m.from);
      if (m.to == bearOff) {
        vm.onOffTap();
      } else {
        vm.onPointTap(m.to);
      }
    } else if (vm.phase == Phase.gameOver) {
      vm.nextGame();
    }
    await t.pump(const Duration(milliseconds: 200));
  }
  expect(until(), isTrue, reason: 'never reached the expected state');
}

Future<void> _done(WidgetTester t, GameViewModel vm) async {
  vm.dispose();
  await t.pump(const Duration(seconds: 30));
}

bool Function() _heroRoll(GameViewModel vm) =>
    () => vm.phase == Phase.waitingRoll && vm.isHumanTurn;
bool Function() _heroFirstMove(GameViewModel vm) =>
    () => vm.phase == Phase.moving && vm.isHumanTurn && vm.used == 0 && vm.allowed.isNotEmpty;

void main() {
  testWidgets('story names: the villain instead of the computer', (t) async {
    final vm = _vm(FakeAi(), _chapter());
    expect(vm.playerName(black), villains[1].name.ar);
    expect(vm.isStory, isTrue);
    expect(vm.abilityCharge, 0);
    await _done(t, vm);
  });

  testWidgets('a won duel is recorded with stars', (t) async {
    final repo = StoryRepository(InMemoryKeyValueStore());
    final vm = _vm(FakeAi(), _chapter(target: 1), repo: repo);
    await _drive(t, vm, _heroRoll(vm));
    // آخر حجر للبطل ببيته، والباقي مشال: أي رمية بتربّح.
    final b = BoardState.empty();
    b.off[white] = 14;
    b.tc[0] = white;
    b.cnt[0] = 1;
    b.tc[12] = black;
    b.cnt[12] = 15;
    vm.debugSetBoard(b);
    await _drive(t, vm, () => vm.phase == Phase.matchOver);
    expect(vm.score[white], greaterThanOrEqualTo(1)); // مارس: الأسود ما شال شي
    expect(vm.starsEarned, greaterThanOrEqualTo(1));
    expect(repo.stars('test'), vm.starsEarned);
    await _done(t, vm);
  });

  testWidgets('steal: a hero double plays 3 moves, the villain plays the 4th before rolling',
      (t) async {
    final vm = _vm(FakeAi(), _chapter(curses: <Curse>{Curse.steal}), hero: 'nimer');
    var said = 0;
    var stolenMoves = 0;
    var heroDoubleMoves = -1;
    vm.onEvent = (e) {
      if (e.type == GameEventType.say && e.tag == 'steal') said++;
      // نقلة للساكن وهو لسا ما رمى (حالة انتظار الرمية) = نقلة الحصّة.
      if (e.type == GameEventType.move && e.player == black && vm.phase == Phase.waitingRoll) {
        stolenMoves++;
      }
    };
    await _drive(t, vm, () {
      if (vm.isHumanTurn && vm.phase == Phase.moving && vm.d1 == vm.d2 && vm.d1 > 0) {
        heroDoubleMoves = vm.used + vm.remaining.length;
      }
      return stolenMoves > 0;
    }, steps: 3000);
    expect(said, greaterThanOrEqualTo(1));
    expect(heroDoubleMoves, 3);
    await _done(t, vm);
  });

  testWidgets('jar: every 3 villain turns a hero stack is locked for 2 hero turns', (t) async {
    final ai = FakeAi();
    final vm = _vm(ai, _chapter(curses: <Curse>{Curse.jar}), hero: 'nimer');
    var said = 0;
    vm.onEvent = (e) {
      if (e.type == GameEventType.say && e.tag == 'jar') said++;
    };
    var bad = 0;
    var lockedTurns = 0;
    var wasHuman = false;
    await _drive(t, vm, () {
      final jp = vm.jarPoint;
      final human = vm.isHumanTurn && vm.phase == Phase.moving;
      if (jp != null && human) {
        if (vm.allowed.any((m) => m.from == jp || m.to == jp)) bad++;
        if (!wasHuman) lockedTurns++;
      }
      wasHuman = human;
      return said >= 1 && vm.jarPoint == null && lockedTurns > 0;
    });
    expect(ai.jarAsks, greaterThanOrEqualTo(1));
    expect(bad, 0);
    expect(lockedTurns, lessThanOrEqualTo(2));
    await _done(t, vm);
  });

  testWidgets('patience rerolls once, before the first move only', (t) async {
    final vm = _vm(FakeAi(), _chapter(), hero: 'hajji');
    await _drive(t, vm, _heroFirstMove(vm));
    expect(vm.canUseAbility, isFalse); // فاضية
    vm.abilityCharge = GameViewModel.abilityChargeMax;
    expect(vm.canUseAbility, isTrue);
    final seq = vm.rollSeq;
    vm.usePatience();
    expect(vm.rollSeq, seq + 1);
    expect(vm.abilityCharge, 0);
    expect(vm.canUseAbility, isFalse);
    await _done(t, vm);
  });

  testWidgets('calculation changes one die', (t) async {
    final vm = _vm(FakeAi(), _chapter(), hero: 'fahad');
    await _drive(t, vm, _heroFirstMove(vm));
    vm.abilityCharge = GameViewModel.abilityChargeMax;
    final (a, b) = vm.calculationChoices.first;
    vm.useCalculation(9, 9); // مش من الخيارات
    expect(vm.abilityCharge, GameViewModel.abilityChargeMax);
    vm.useCalculation(a, b);
    expect(<int>[vm.d1, vm.d2], <int>[a, b]);
    expect(vm.abilityCharge, 0);
    await _done(t, vm);
  });

  testWidgets('daring picks one die before rolling', (t) async {
    final vm = _vm(FakeAi(), _chapter(), hero: 'nimer');
    await _drive(t, vm, _heroRoll(vm));
    vm.abilityCharge = GameViewModel.abilityChargeMax;
    vm.rollWithDaring(6);
    expect(vm.d1, 6);
    expect(vm.abilityCharge, 0);
    await _done(t, vm);
  });

  testWidgets('luck rolls a double before rolling', (t) async {
    final vm = _vm(FakeAi(), _chapter(), hero: 'yasmin');
    await _drive(t, vm, _heroRoll(vm));
    vm.abilityCharge = GameViewModel.abilityChargeMax;
    expect(vm.canUseAbility, isTrue);
    vm.rollWithLuck();
    expect(vm.d1, vm.d2);
    expect(vm.abilityCharge, 0);
    expect(vm.canUseAbility, isFalse);
    await _done(t, vm);
  });

  testWidgets('clock: a move is played for you after 15 s, nothing on the villain turn', (t) async {
    final vm = _vm(FakeAi(), _chapter(curses: <Curse>{Curse.clock}), hero: 'yasmin');
    final tags = <String?>[];
    vm.onEvent = (e) {
      if (e.type == GameEventType.say) tags.add(e.tag);
    };
    await _drive(t, vm, _heroFirstMove(vm));
    expect(vm.clockMs, GameViewModel.clockFirstMs);
    await t.pump(const Duration(
        milliseconds: GameViewModel.clockFirstMs + GameViewModel.clockGraceMs - 300));
    expect(vm.used, 0);
    await t.pump(const Duration(milliseconds: 400));
    expect(vm.used, 1);
    expect(tags, <String>['timeout']);
    // دور الساكن: الساعة واقفة.
    await _drive(t, vm, () => vm.phase == Phase.aiThinking);
    expect(vm.clockMs, 0);
    await _done(t, vm);
  });

  testWidgets('hunger: a hero checker pinned for five villain turns is eaten', (t) async {
    final ai = FakeAi(avoidFrom: 10);
    final vm = _vm(ai, _chapter(curses: <Curse>{Curse.hunger}), hero: 'nimer');
    var eaten = 0;
    vm.onEvent = (e) {
      if (e.type == GameEventType.eaten) eaten++;
    };
    await _drive(t, vm, _heroRoll(vm));
    final b = vm.board.copy();
    // حجر أبيض محبوس تحت حجر أسود على الخانة 10.
    var src = 0;
    while (b.tc[src] != black || b.cnt[src] < 2) {
      src++;
    }
    var wsrc = 23;
    while (b.tc[wsrc] != white || b.cnt[wsrc] < 2) {
      wsrc--;
    }
    expect(b.tc[10], none);
    b.cnt[src] -= 1;
    b.cnt[wsrc] -= 1;
    b.tc[10] = black;
    b.cnt[10] = 1;
    b.pin[10] = white;
    vm.debugSetBoard(b);
    expect(vm.hungerMarks, isEmpty);
    var aiTurns = 0;
    var wasAi = false;
    await _drive(t, vm, () {
      final ai = vm.phase == Phase.aiThinking;
      if (ai && !wasAi) aiTurns++;
      wasAi = ai;
      return eaten > 0 || aiTurns > HungerTracker.turns + 1;
    });
    expect(eaten, 1);
    expect(vm.board.pin[10], none);
    expect(vm.board.total(white), 15);
    await _done(t, vm);
  });

  testWidgets('web: the hero can never land on a web, webs move every few villain turns',
      (t) async {
    final vm = _vm(FakeAi(), _chapter(curses: <Curse>{Curse.web}), hero: 'nimer');
    expect(vm.webs, hasLength(2));
    var bad = 0;
    var checks = 0;
    final seenWebs = <String>{};
    await _drive(t, vm, () {
      seenWebs.add((vm.webs.toList()..sort()).join(','));
      if (vm.phase == Phase.moving && vm.isHumanTurn) {
        checks++;
        if (vm.allowed.any((m) => vm.webs.contains(m.to))) bad++;
      }
      return seenWebs.length >= 2 && checks > 10;
    }, steps: 1500);
    expect(bad, 0);
    await _done(t, vm);
  });

  testWidgets('collapse: pits appear every few demon turns, at most 3, and no one lands in them',
      (t) async {
    final vm = _vm(FakeAi(), _chapter(curses: <Curse>{Curse.collapse}), hero: 'nimer');
    expect(vm.pits, isEmpty);
    var said = 0;
    vm.onEvent = (e) {
      if (e.type == GameEventType.say && e.tag == 'collapse') said++;
    };
    var bad = 0;
    var heroChecks = 0;
    await _drive(t, vm, () {
      for (final p in vm.pits) {
        if (vm.board.tc[p] != none || vm.board.pin[p] != none) bad++;
      }
      if (vm.phase == Phase.moving && vm.isHumanTurn) {
        heroChecks++;
        if (vm.allowed.any((m) => vm.pits.contains(m.to))) bad++;
      }
      return vm.pits.length >= 2 && heroChecks > 20 ||
          vm.phase == Phase.gameOver ||
          vm.phase == Phase.matchOver;
    }, steps: 3000);
    expect(vm.pits, isNotEmpty);
    expect(vm.pits.length, lessThanOrEqualTo(collapseMax));
    expect(said, vm.pits.length);
    expect(bad, 0);
    await _done(t, vm);
  });

  testWidgets('fire: a candle falls, the fire walks towards the hero rear, no one lands on it',
      (t) async {
    final vm = _vm(FakeAi(), _chapter(curses: <Curse>{Curse.fire}), hero: 'nimer');
    expect(vm.fire, isNull);
    var said = 0;
    vm.onEvent = (e) {
      if (e.type == GameEventType.say && e.tag == 'fire') said++;
    };
    var bad = 0;
    var heroChecks = 0;
    var walked = 0;
    Fire? last;
    await _drive(t, vm, () {
      final f = vm.fire;
      if (f != null) {
        for (final p in f.points) {
          if (vm.board.tc[p] != none || vm.board.pin[p] != none) bad++;
        }
        if (last != null && f.tail == last!.head) walked++;
      }
      last = f;
      if (vm.phase == Phase.moving && vm.isHumanTurn) {
        heroChecks++;
        if (vm.allowed.any((m) => vm.blocked.contains(m.to))) bad++;
      }
      return said >= 2 && walked >= 1 && heroChecks > 20 ||
          vm.phase == Phase.gameOver ||
          vm.phase == Phase.matchOver;
    }, steps: 4000);
    expect(said, greaterThanOrEqualTo(1));
    expect(walked, greaterThanOrEqualTo(1));
    expect(bad, 0);
    await _done(t, vm);
  });

  testWidgets('candle: eats the charge each villain turn, a hero pin blows it out', (t) async {
    final vm = _vm(FakeAi(), _chapter(curses: <Curse>{Curse.candle}), hero: 'nimer', seed: 3);
    expect(vm.candleLit, isTrue);
    var out = 0;
    var relit = 0;
    vm.onEvent = (e) {
      if (e.type == GameEventType.say && e.tag == 'candle_out') out++;
      if (e.type == GameEventType.say && e.tag == 'candle') relit++;
    };
    var bites = 0;
    var seq = vm.candleSeq;
    await _drive(t, vm, () {
      if (vm.candleSeq != seq) {
        seq = vm.candleSeq;
        if (vm.candleLit) bites++;
      }
      return out >= 1 && bites >= 2 || vm.phase == Phase.gameOver || vm.phase == Phase.matchOver;
    }, steps: 4000);
    expect(bites, greaterThanOrEqualTo(2));
    expect(out, greaterThanOrEqualTo(1));
    expect(relit, lessThanOrEqualTo(out));
    await _done(t, vm);
  });

  testWidgets('chains: a demon pin binds the hero checkers beside it for one hero turn', (t) async {
    final vm = _vm(FakeAi(), _chapter(curses: <Curse>{Curse.chains}), hero: 'hajji', seed: 3);
    var gripped = 0;
    vm.onEvent = (e) {
      if (e.type == GameEventType.say && e.tag == 'chains') gripped++;
    };
    var bad = 0;
    var boundTurns = 0;
    var sawBound = false;
    await _drive(t, vm, () {
      final c = vm.chained;
      if (vm.phase == Phase.moving && vm.isHumanTurn && c.isNotEmpty) {
        sawBound = true;
        if (vm.allowed.any((m) => c.contains(m.from) || c.contains(m.to))) bad++;
      }
      if (vm.phase == Phase.aiThinking && sawBound) {
        boundTurns++;
        sawBound = false;
        // بعد دورك ما عاد في سلاسل (لحد ما يحبس من جديد)
        if (vm.chained.isNotEmpty) bad++;
      }
      return boundTurns >= 2 || vm.phase == Phase.gameOver || vm.phase == Phase.matchOver;
    }, steps: 4000);
    expect(gripped, greaterThanOrEqualTo(1));
    expect(boundTurns, greaterThanOrEqualTo(1));
    expect(bad, 0);
    await _done(t, vm);
  });

  test('collapse target: an empty middle point the hero can reach the most', () {
    final b = BoardState.empty();
    b.tc[20] = white; // البطل (أبيض) بيمشي من 23 لـ 0
    b.cnt[20] = 4;
    b.tc[23] = white;
    b.cnt[23] = 1;
    b.tc[15] = black;
    b.cnt[15] = 2;
    final p = collapseTarget(b, const <int>{}, white, Random(1))!;
    expect(relOf(white, p), inInclusiveRange(6, 17));
    expect(b.tc[p], none);
    expect(p, inInclusiveRange(14, 19)); // بزهرة وحدة من الكومة على 20
    expect(p, isNot(15));
    // زوايا الأرباع ما بتنكسر
    expect(const <int>{6, 11, 12, 17}, isNot(contains(relOf(white, p))));
    // الحفر الموجودة ما بتنعاد
    final again = collapseTarget(b, <int>{p}, white, Random(1))!;
    expect(again, isNot(p));
    // اللاعبين التنين ما بينزلوا بالحفرة
    final v = pitView(b, <int>{p}, black);
    expect(v.canLand(black, p), isFalse);
    expect(pitView(b, <int>{p}, white).canLand(white, p), isFalse);
  });

  test('chains: the hero checkers beside the pin are bound, nothing else', () {
    final b = BoardState.empty();
    b.tc[9] = white;
    b.cnt[9] = 2;
    b.tc[10] = black; // حبسة الشيطان
    b.cnt[10] = 1;
    b.pin[10] = white;
    b.tc[11] = white;
    b.cnt[11] = 1;
    b.tc[12] = white;
    b.cnt[12] = 3;
    final c = chainedBy(b, 10, white);
    expect(c, <int>{9, 11});
    final v = chainView(b, c, white);
    final froms = <int>{
      for (final turn in allTurns(v, white, 4, 5))
        for (final m in turn.moves) m.from,
    };
    expect(froms.intersection(c), isEmpty);
    expect(froms, contains(12));
  });

  group('ability charge', () {
    BoardState pos({bool lone = false}) {
      final b = BoardState.empty();
      b.tc[12] = white;
      b.cnt[12] = 1;
      b.tc[10] = white;
      b.cnt[10] = 1;
      b.tc[20] = black;
      b.cnt[20] = 2;
      if (lone) {
        b.tc[7] = black;
        b.cnt[7] = 1;
      }
      return b;
    }

    GameViewModel mk({String hero = 'hajji', bool lone = false, List<int>? dice}) {
      final vm = _vm(FakeAi(), _chapter(), hero: hero)
        ..debugSetPosition(pos(lone: lone), dice: dice ?? <int>[3, 2]);
      return vm;
    }

    testWidgets('starts empty; each pip moved adds 1', (t) async {
      final vm = mk();
      expect(vm.abilityCharge, 0);
      vm.onPointTap(12);
      vm.onPointTap(9); // 3 pips
      expect(vm.abilityCharge, 3);
      await _done(t, vm);
    });

    testWidgets('pinning adds 20 on top of the pips', (t) async {
      final vm = mk(lone: true);
      vm.onPointTap(10);
      vm.onPointTap(7); // 3 pips + pin
      expect(vm.abilityCharge, 23);
      await _done(t, vm);
    });

    testWidgets('capped at the max; the ready sound event fires once, no notice', (t) async {
      final vm = mk();
      vm.abilityCharge = GameViewModel.abilityChargeMax - 3;
      var ready = 0;
      vm.onEvent = (e) {
        if (e.type == GameEventType.abilityReady) ready++;
      };
      final seq = vm.noticeSeq;
      vm.onPointTap(12);
      vm.onPointTap(9); // +3 -> full
      expect(vm.abilityCharge, GameViewModel.abilityChargeMax);
      expect(ready, 1);
      expect(vm.noticeSeq, seq);
      vm.onPointTap(10);
      vm.onPointTap(8); // +2, already full
      expect(vm.abilityCharge, GameViewModel.abilityChargeMax);
      expect(ready, 1);
      await _done(t, vm);
    });

    testWidgets('using it resets to 0 and it refills and is ready again', (t) async {
      final vm = _vm(FakeAi(), _chapter(), hero: 'yasmin')..debugSetPosition(pos(), dice: null);
      vm.abilityCharge = GameViewModel.abilityChargeMax;
      vm.rollWithLuck();
      expect(vm.abilityCharge, 0);
      expect(vm.abilityReady, isFalse);
      vm.abilityCharge = GameViewModel.abilityChargeMax - 1;
      var ready = 0;
      vm.onEvent = (e) {
        if (e.type == GameEventType.abilityReady) ready++;
      };
      // double on a tiny board: the turn is auto-played for the hero, which charges too
      await t.pump(const Duration(seconds: 3));
      expect(vm.abilityReady, isTrue);
      expect(ready, 1);
      await _done(t, vm);
    });
  });
}
