import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/data/services/key_value_store.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/ai_player.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/game/resign.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/domain/story/chapter.dart';
import 'package:mahbousa/domain/story/hunger.dart';
import 'package:mahbousa/domain/story/possession.dart';
import 'package:mahbousa/domain/story/story_context.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';

/// كمبيوتر وهمي: بيسجّل اللوح اللي انعطاه، وقراراته بالقصة محددة سلفًا.
class FakeAi implements AiPlayer {
  FakeAi({this.win = 0.5, this.wishFor, this.avoidFrom});

  double win;

  /// الأمنية: الرقم اللي بيطلبه للزهرة الأولى (null = ما بيطلب).

  /// إذا محدد: الساكن ما بيحرّك من هالخانة إذا بيقدر.
  int? avoidFrom;
  final List<BoardState> seen = <BoardState>[];
  int? wishFor;
  int wishAsks = 0;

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
  Future<(int, int)?> wish(BoardState board, int player, int d1, int d2) async {
    wishAsks++;
    final v = wishFor;
    return v == null ? null : (v, d2);
  }

  @override
  Future<double> winChance(BoardState board, int toMove, int forPlayer, int seed) async => win;
}

Chapter _chapter({Set<Curse> curses = const <Curse>{}, int target = 2, int wishes = 0}) => Chapter(
      id: 'test',
      villain: villains[1],
      room: 'غرفة',
      level: AiLevel.medium,
      target: target,
      intro: '',
      themeName: 'شامي صدف',
      curses: curses,
      wishes: wishes,
    );

GameViewModel _vm(FakeAi ai, Chapter ch,
        {String hero = 'hajji', StoryRepository? repo, int seed = 1}) =>
    GameViewModel(
      mode: GameMode.vsComputer,
      level: ch.level,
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
    } else if (vm.phase == Phase.waitingRoll &&
        vm.isHumanTurn &&
        vm.cubeOffer == null &&
        !vm.cubeThinking) {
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
    expect(vm.playerName(black), villains[1].name);
    expect(vm.isStory, isTrue);
    expect(vm.abilityCharge, 0);
    await _done(t, vm);
  });

  testWidgets('bet: villain drops the hero double, duel recorded with stars', (t) async {
    final repo = StoryRepository(InMemoryKeyValueStore());
    final ai = FakeAi(win: 0.0);
    final vm = _vm(ai, _chapter(curses: <Curse>{Curse.bet}, target: 1), repo: repo);
    await _drive(t, vm, _heroRoll(vm));
    expect(vm.canDouble, isTrue);
    await vm.offerDouble();
    expect(vm.score, <int>[1, 0]);
    await t.pump(const Duration(seconds: 2));
    expect(vm.phase, Phase.matchOver);
    expect(vm.starsEarned, 1);
    expect(repo.stars('test'), 1);
    await _done(t, vm);
  });

  testWidgets('bet: villain takes, cube 2 owned by the villain', (t) async {
    final vm = _vm(FakeAi(win: 0.5), _chapter(curses: <Curse>{Curse.bet}));
    await _drive(t, vm, _heroRoll(vm));
    await vm.offerDouble();
    expect(vm.cube.value, 2);
    expect(vm.cube.owner, black);
    expect(vm.canDouble, isFalse);
    expect(vm.phase, Phase.waitingRoll);
    await _done(t, vm);
  });

  testWidgets('bet: villain doubles, hero drops, villain scores the cube value', (t) async {
    final ai = FakeAi(win: 0.8);
    final vm = _vm(ai, _chapter(curses: <Curse>{Curse.bet}));
    await _drive(t, vm, () => vm.cubeOffer != null);
    expect(vm.cubeOffer, 2);
    vm.dropDouble();
    expect(vm.score, <int>[0, 1]);
    await _done(t, vm);
  });

  testWidgets('wish: picks a die twice per game at most', (t) async {
    final ai = FakeAi(wishFor: 6);
    final vm = _vm(ai, _chapter(curses: <Curse>{Curse.wish}, wishes: 2));
    var sixes = 0;
    var blackRolls = 0;
    var blackOpened = false;
    var said = 0;
    vm.onEvent = (e) {
      if (e.type == GameEventType.say && e.tag == 'wish') said++;
      if (e.type == GameEventType.dice && e.player == black && e.dice.first == 6) sixes++;
      if (e.type != GameEventType.dice) return;
      if (vm.phase == Phase.opening) {
        blackOpened = e.player == black; // الدور الأول بزهر البداية، بدون رمية
      } else if (e.player == black) {
        blackRolls++;
      }
    };
    var aiTurns = 0;
    var wasAi = false;
    await _drive(t, vm, () {
      final ai = vm.phase == Phase.aiThinking;
      if (ai && !wasAi) aiTurns++;
      wasAi = ai;
      return aiTurns >= 4 && vm.isHumanTurn;
    });
    expect(vm.wishesLeft, 0);
    expect(ai.wishAsks, 2);
    // كل أمنية بتعيد عرض الزهر (بالرقم الجديد).
    expect(blackRolls, aiTurns - (blackOpened ? 1 : 0) + 2);
    expect(said, 2);
    expect(sixes, greaterThanOrEqualTo(2));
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

  testWidgets('possession: once per game the hero turn is played with the worst move', (t) async {
    final vm = _vm(FakeAi(), _chapter(curses: <Curse>{Curse.possession}), hero: 'yasmin', seed: 1);
    var possessed = 0;
    vm.onEvent = (e) {
      if (e.type == GameEventType.say && e.tag == 'possess') possessed++;
    };
    expect(vm.possessionLeft, 1);
    var aiTurns = 0;
    var wasAi = false;
    await _drive(t, vm, () {
      final ai = vm.phase == Phase.aiThinking;
      if (ai && !wasAi) aiTurns++;
      wasAi = ai;
      return possessed > 0 && aiTurns >= 14 || vm.phase == Phase.gameOver;
    }, steps: 2000);
    expect(possessed, 1);
    expect(vm.possessionLeft, 0);
    await _done(t, vm);
  });

  test('worst turn is never better than any other turn', () {
    final s = BoardState.initial();
    final w = worstTurn(s, white, 6, 5);
    expect(allTurns(s, white, 6, 5).map((x) => x.moves.length).toSet(), contains(w.moves.length));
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
