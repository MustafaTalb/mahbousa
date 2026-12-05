import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/game/net.dart';

void main() {
  test('opening 6-5 has 2 distinct turns', () {
    expect(allTurns(BoardState.initial(), white, 6, 5).length, 2);
  });

  test('khashab: pinning the last checker on its start point wins 5', () {
    final s = BoardState.empty();
    s.tc[23] = white;
    s.cnt[23] = 1;
    s.tc[20] = white;
    s.cnt[20] = 14;
    s.tc[19] = black;
    s.cnt[19] = 15;
    final turns = allTurns(s, black, 4, 1);
    expect(
        turns.any(
            (t) => t.result != null && t.result!.kind == WinKind.khashab && t.result!.points == 5),
        isTrue);
  });

  test('mars is 2 points, normal win is 1', () {
    final s = BoardState.empty();
    s.tc[0] = white;
    s.cnt[0] = 1;
    s.off[white] = 14;
    s.tc[10] = black;
    s.cnt[10] = 15;
    var t = allTurns(s, white, 3, 2);
    expect(t.first.result!.kind, WinKind.mars);
    expect(t.first.result!.points, 2);
    s.off[black] = 1;
    s.cnt[10] = 14;
    t = allTurns(s, white, 3, 2);
    expect(t.first.result!.kind, WinKind.normal);
    expect(t.first.result!.points, 1);
  });

  test('bear off with a higher die only from the highest point', () {
    final s = BoardState.empty();
    s.tc[2] = white;
    s.cnt[2] = 1;
    s.tc[4] = white;
    s.cnt[4] = 1;
    s.off[white] = 13;
    s.tc[12] = black;
    s.cnt[12] = 15;
    final m = s.movesForDie(white, 6);
    expect(m.length, 1);
    expect(m.first.from, 4);
    expect(m.first.to, bearOff);
  });

  test('pin and release', () {
    final s = BoardState.empty();
    s.tc[10] = black;
    s.cnt[10] = 1;
    s.tc[13] = white;
    s.cnt[13] = 15;
    s.tc[0] = black;
    s.cnt[0] = 14;
    final n = s.applyMove(white, const Move(13, 10, 3)).state;
    expect(n.pin[10], black);
    expect(n.tc[10], white);
    expect(n.canLand(black, 10), isFalse);
    final n2 = n.applyMove(white, const Move(10, 7, 3)).state;
    expect(n2.tc[10], black);
    expect(n2.pin[10], none);
  });

  test('turn rules agree with allTurns on random games', () {
    final rng = Random(3);
    for (var g = 0; g < 10; g++) {
      var s = BoardState.initial();
      var p = white;
      for (var turn = 0; turn < 400; turn++) {
        final d1 = rng.nextInt(6) + 1;
        final d2 = rng.nextInt(6) + 1;
        final rules = TurnRules(s, p, d1, d2);
        final rem = diceList(d1, d2);
        var cur = s;
        var used = 0;
        GameResult? res;
        while (true) {
          final al = rules.allowed(cur, rem, used);
          if (al.isEmpty) break;
          final m = al[rng.nextInt(al.length)];
          final ap = cur.applyMove(p, m);
          cur = ap.state;
          rem.remove(m.die);
          used++;
          res = ap.result;
          if (res != null) break;
        }
        final keys = allTurns(s, p, d1, d2).map((t) => t.state.key).toSet();
        expect(keys.contains(cur.key), isTrue);
        expect(cur.total(white), 15);
        expect(cur.total(black), 15);
        s = cur;
        if (res != null) break;
        p = 1 - p;
      }
    }
  });

  test('hard AI looks at replies: an exposed mother point is very costly', () {
    BoardState pos(int onMother) {
      final s = BoardState.empty();
      s.tc[23] = white;
      s.cnt[23] = onMother;
      s.tc[20] = white;
      s.cnt[20] = 15 - onMother;
      s.tc[19] = black;
      s.cnt[19] = 15;
      return s;
    }

    // Black (to roll) pins the lone white checker on 23 with any 4, 3-1, 2-2: khashab.
    final exposed = replyEquity(aiNet, pos(1), white);
    final safe = replyEquity(aiNet, pos(2), white);
    expect(exposed, lessThan(-5 * 0.3));
    expect(safe - exposed, greaterThan(1));
  });

  test('hard AI always picks a legal turn', () {
    // Smoke test only (strength: tool/nn_bench.dart).
    final rng = Random(11);
    var s = BoardState.initial();
    var p = white;
    for (var turn = 0; turn < 40; turn++) {
      final dice = diceList(rng.nextInt(6) + 1, rng.nextInt(6) + 1);
      final hard = chooseTurn(s, p, dice, AiLevel.hard, rng);
      final legal = allTurnsFromDice(s, p, dice).map((t) => t.state.key).toSet();
      expect(legal.contains(hard.state.key), isTrue);
      if (hard.result != null) break;
      s = hard.state;
      p = 1 - p;
    }
  });

  test('computer beats random play', () {
    final rng = Random(5);
    var aiWins = 0;
    for (var g = 0; g < 10; g++) {
      var s = BoardState.initial();
      var p = g.isEven ? white : black;
      GameResult? res;
      for (var turn = 0; turn < 2000 && res == null; turn++) {
        final dice = diceList(rng.nextInt(6) + 1, rng.nextInt(6) + 1);
        final TurnOption pick;
        if (p == white) {
          pick = chooseTurn(s, p, dice, AiLevel.hard, rng);
        } else {
          final all = allTurnsFromDice(s, p, dice);
          pick = all[rng.nextInt(all.length)];
        }
        s = pick.state;
        res = pick.result;
        p = 1 - p;
      }
      expect(res, isNotNull);
      if (res!.winner == white) aiWins++;
    }
    expect(aiWins, greaterThanOrEqualTo(8));
  });
}
