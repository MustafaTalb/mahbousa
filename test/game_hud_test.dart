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
        BoardState? board,
        List<int>? dice}) =>
    GameViewModel(
        mode: mode, level: level, target: 5, ai: const InlineAiPlayer(), random: Random(3))
      ..debugSetPosition(board ?? BoardState.initial(), dice: dice);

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
  group('auto-play', () {
    test('a single legal turn is played for the human against the computer', () async {
      final b = BoardState.empty();
      b.tc[3] = white;
      b.cnt[3] = 1;
      b.off[white] = 14;
      b.tc[12] = black;
      b.cnt[12] = 15;
      final vm = _vm(board: b, dice: <int>[6, 5]);
      await _settle();
      expect(vm.lastResult?.winner, white);
      vm.dispose();
    });

    test('no auto-play when there is a choice', () async {
      final vm = _vm(dice: <int>[6, 5]);
      await _settle(900);
      expect(vm.movesThisTurn, isEmpty);
      expect(vm.phase, Phase.moving);
      vm.dispose();
    });
  });

  group('resign offer', () {
    test('no offer in an even position', () {
      expect(adviseResign(BoardState.initial(), white), isNull);
    });

    test('offer with 2 points when the game is lost and mars is close', () {
      final a = adviseResign(_crushed(), white);
      expect(a, isNotNull);
      expect(a!.points, 2);
      expect(a.winChance, greaterThanOrEqualTo(0.92));
    });

    test('the view model offers it before the human rolls; accepting scores it', () async {
      final vm = _vm(board: _crushed());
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
      final vm = _vm(board: _crushed());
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

  group('pause menu', () {
    test('resign costs 1 in an even game and 2 when mars is close', () {
      expect(resignPoints(BoardState.initial(), white), 1);
      expect(resignPoints(_crushed(), white), 2);
    });

    test('resigning gives the opponent the points and says so', () async {
      final vm = _vm(board: _crushed());
      final pts = await vm.resignCost();
      vm.resign(pts);
      expect(vm.score[black], 2);
      expect(vm.phase, Phase.ending);
      expect(vm.resultTitle(vm.lastResult!), 'تسليم');
      expect(vm.resultSubtitle(vm.lastResult!), contains('سلّمت الدق'));
      vm.dispose();
    });

    test('two players: the side to play resigns', () {
      final vm = _vm(mode: GameMode.twoPlayers, dice: <int>[6, 5]);
      expect(vm.resigner, white);
      vm.resign(1);
      expect(vm.score[black], 1);
      vm.dispose();
    });

    test('paused: the computer waits until resume', () async {
      final b = BoardState.initial();
      final vm = _vm(board: b, dice: <int>[6, 5]);
      vm.onPointTap(23);
      vm.onPointTap(17);
      vm.onPointTap(23);
      vm.onPointTap(18);
      expect(vm.phase, Phase.confirm);
      vm.pause();
      await _settle(4000);
      expect(vm.current, white, reason: 'the turn did not pass while paused');
      vm.resume();
      await _settle(1200);
      expect(vm.current, black);
      vm.dispose();
    });

    test('restart clears the score and starts with the opening roll', () async {
      final vm = _vm(board: _crushed());
      vm.resign(2);
      vm.restartMatch();
      expect(vm.score, <int>[0, 0]);
      expect(vm.phase, Phase.opening);
      vm.dispose();
    });
  });
}
