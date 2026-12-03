import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/ai_player.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/game/resign.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';

GameViewModel _vm(
        {AiLevel level = AiLevel.hard,
        GameMode mode = GameMode.vsComputer,
        Map<String, dynamic>? resume}) =>
    GameViewModel(
        mode: mode,
        level: level,
        target: 5,
        ai: const InlineAiPlayer(),
        resume: resume,
        random: Random(3));

Map<String, dynamic> _snap(BoardState b,
        {required String phase, int current = white, List<int>? dice}) =>
    <String, dynamic>{
      'v': 1,
      'mode': GameMode.vsComputer.name,
      'level': AiLevel.hard.name,
      'target': 5,
      'score': <int>[0, 0],
      'current': current,
      'lastMoves': <List<int>>[],
      'phase': phase,
      'board': b.toJson(),
      if (dice != null) 'dice': dice,
      if (dice != null) 'moves': <List<int>>[],
    };

/// Black (computer) has nearly everything home and borne off; white is stuck far back with pins.
BoardState _crushed() {
  final b = BoardState.empty();
  b.off[black] = 10;
  b.tc[22] = black;
  b.cnt[22] = 2;
  b.tc[20] = black;
  b.cnt[20] = 1;
  b.pin[20] = white;
  b.tc[19] = black;
  b.cnt[19] = 1;
  b.pin[19] = white;
  b.tc[18] = black;
  b.cnt[18] = 1;
  b.pin[18] = white;
  b.tc[23] = white;
  b.cnt[23] = 12;
  return b;
}

Future<void> _settle([int ms = 1500]) => Future<void>.delayed(Duration(milliseconds: ms));

void main() {
  group('hints', () {
    test('limit per game depends on the level; none between two players', () {
      expect(_vm(level: AiLevel.hard).hintsLeft, 3);
      expect(_vm(level: AiLevel.medium).hintsLeft, 6);
      expect(_vm(level: AiLevel.easy).hintsLeft, 10);
      expect(_vm(mode: GameMode.twoPlayers).hintsLeft, 0);
    });

    test('each hint uses one, and the count is saved with the match', () async {
      final b = BoardState.initial();
      final vm = _vm(resume: _snap(b, phase: 'turn', dice: <int>[6, 5]));
      await vm.requestHint();
      expect(vm.hint, isNotEmpty);
      expect(vm.hintsLeft, 2);
      final again = _vm(resume: vm.toJson());
      expect(again.hintsLeft, 2);
      vm.dispose();
      again.dispose();
    });

    test('no hint when none are left', () async {
      final b = BoardState.initial();
      final vm = _vm(resume: <String, dynamic>{
        ..._snap(b, phase: 'turn', dice: <int>[6, 5]),
        'hints': 0
      });
      expect(vm.hintsLeft, 0);
      await vm.requestHint();
      expect(vm.hint, isEmpty);
      vm.dispose();
    });
  });

  group('auto-play', () {
    test('a single legal turn is played for the human against the computer', () async {
      final b = BoardState.empty();
      b.tc[3] = white;
      b.cnt[3] = 1;
      b.off[white] = 14;
      b.tc[12] = black;
      b.cnt[12] = 15;
      final vm = _vm(resume: _snap(b, phase: 'turn', dice: <int>[6, 5]));
      await _settle();
      expect(vm.lastResult?.winner, white);
      vm.dispose();
    });

    test('no auto-play when there is a choice', () async {
      final vm = _vm(resume: _snap(BoardState.initial(), phase: 'turn', dice: <int>[6, 5]));
      await _settle(900);
      expect(vm.movesThisTurn, isEmpty);
      expect(vm.phase, Phase.moving);
      vm.dispose();
    });
  });

  group('resign offer', () {
    test('no offer in an even position', () {
      expect(adviseResign(BoardState.initial(), white, Random(1)), isNull);
    });

    test('offer with 2 points when the game is lost and mars is close', () {
      final a = adviseResign(_crushed(), white, Random(1));
      expect(a, isNotNull);
      expect(a!.points, 2);
      expect(a.winChance, greaterThanOrEqualTo(0.92));
    });

    test('the view model offers it before the human rolls; accepting scores it', () async {
      final vm = _vm(resume: _snap(_crushed(), phase: 'roll'));
      await _settle(2500);
      final offer = vm.resignOffer;
      expect(offer, isNotNull);
      vm.acceptResign();
      expect(vm.score[black], offer!.points);
      expect(vm.resignOffer, isNull);
      expect(vm.phase, Phase.ending);
      vm.dispose();
    });

    test('declining keeps playing and does not ask again at the same stake', () async {
      final vm = _vm(resume: _snap(_crushed(), phase: 'roll'));
      await _settle(2500);
      expect(vm.resignOffer, isNotNull);
      vm.declineResign();
      expect(vm.resignOffer, isNull);
      expect(vm.phase, Phase.waitingRoll);
      vm.dispose();
    });

    test('after a no: ask again only for more points, or once when it becomes near certain', () {
      const one = ResignAdvice(points: 1, winChance: 0.93, marsChance: 0.1);
      const two = ResignAdvice(points: 2, winChance: 0.95, marsChance: 0.7);
      const sure = ResignAdvice(points: 1, winChance: 0.99, marsChance: 0.1);
      expect(GameViewModel.shouldOfferResign(one, null), isTrue);
      expect(GameViewModel.shouldOfferResign(one, one), isFalse);
      expect(GameViewModel.shouldOfferResign(two, one), isTrue);
      expect(GameViewModel.shouldOfferResign(sure, one), isTrue);
      expect(GameViewModel.shouldOfferResign(sure, sure), isFalse);
    });
  });
}
