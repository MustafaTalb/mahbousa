import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/story/candle.dart';
import 'package:mahbousa/domain/story/collapse.dart';
import 'package:mahbousa/domain/story/fire.dart';
import 'package:mahbousa/domain/story/hunger.dart';
import 'package:mahbousa/domain/story/web.dart';
import 'dart:math';

/// الأسود حابس حجر أبيض على الخانة 10.
BoardState _pinnedAt10() {
  final s = BoardState.empty();
  s.tc[23] = white;
  s.cnt[23] = 14;
  s.tc[0] = black;
  s.cnt[0] = 14;
  s.tc[10] = black;
  s.cnt[10] = 1;
  s.pin[10] = white;
  return s;
}

void main() {
  group('hunger', () {
    test('eaten on the fifth villain turn, back onto the hero\'s farthest checker', () {
      final h = HungerTracker();
      var s = _pinnedAt10();
      expect(HungerTracker.turns, 5);
      for (var i = 0; i < HungerTracker.turns - 1; i++) {
        final r = h.afterVillainTurn(s);
        expect(r.eaten, isEmpty);
        s = r.board;
      }
      expect(h.turnsLeft(s), <int, int>{10: 1});
      final r = h.afterVillainTurn(s);
      expect(r.eaten.map((m) => (m.from, m.to)), [(10, 23)]);
      expect(r.board.pin[10], none);
      expect(r.board.tc[10], black);
      expect(r.board.cnt[23], 15);
      expect(r.board.total(white), 15);
      expect(r.board.total(black), 15);
      expect(h.turnsLeft(r.board), isEmpty);
    });

    test('goes back to the farthest checker even when the start point is empty', () {
      final h = HungerTracker();
      var s = _pinnedAt10();
      s.cnt[23] = 0;
      s.tc[23] = none;
      s.tc[20] = white;
      s.cnt[20] = 14;
      List<Move> eaten = const <Move>[];
      for (var i = 0; i < HungerTracker.turns; i++) {
        final r = h.afterVillainTurn(s);
        s = r.board;
        eaten = r.eaten;
      }
      expect(eaten.map((m) => m.to), [20]);
      expect(s.cnt[20], 15);
    });

    test('counter dropped when the pin is released', () {
      final h = HungerTracker();
      final s = _pinnedAt10();
      h.afterVillainTurn(s);
      h.afterVillainTurn(s);
      final freed = s.applyMove(black, const Move(10, 13, 3)).state;
      h.afterVillainTurn(freed);
      expect(h.counts, isEmpty);
      expect(h.afterVillainTurn(s).eaten, isEmpty);
    });

    test('never eaten (and no countdown) when it would set the checker back less than 6', () {
      final h = HungerTracker();
      final s = _pinnedAt10();
      // كل حجار الأبيض قريبة: أبعدها على 14 (4 خطوات بس لورا).
      s.cnt[23] = 0;
      s.tc[23] = none;
      s.tc[14] = white;
      s.cnt[14] = 14;
      for (var i = 0; i < HungerTracker.turns + 3; i++) {
        expect(h.afterVillainTurn(s).eaten, isEmpty);
        expect(h.turnsLeft(s), isEmpty);
      }
      // الحبسة بتضل، والعدّاد ما بينزل تحت الصفر.
      expect(h.counts[10], HungerTracker.turns);
    });

    test('at most two per game', () {
      final h = HungerTracker();
      var b = BoardState.empty();
      b.tc[23] = white;
      b.cnt[23] = 12;
      b.tc[0] = black;
      b.cnt[0] = 12;
      for (final a in <int>[8, 10, 12]) {
        b.tc[a] = black;
        b.cnt[a] = 1;
        b.pin[a] = white;
      }
      for (var i = 0; i < HungerTracker.turns + 2; i++) {
        b = h.afterVillainTurn(b).board;
      }
      expect(h.eaten, HungerTracker.maxEaten);
      expect(b.total(white), 15);
      expect(b.cnt[23], 14);
      expect(h.turnsLeft(b), isEmpty);
    });
  });

  group('candle', () {
    test('eats 8 of the charge, never below 0, never a full meter', () {
      expect(candleBite(50, 100), candleDrain);
      expect(candleBite(5, 100), 5);
      expect(candleBite(0, 100), 0);
      expect(candleBite(100, 100), 0);
    });
  });

  group('fire', () {
    test('starts on an empty middle point and walks towards the hero rear, leaving embers', () {
      final s = BoardState.empty();
      s.tc[20] = white;
      s.cnt[20] = 4;
      final f = fireStart(s, const <int>{}, white, Random(1))!;
      expect(relOf(white, f.head), inInclusiveRange(6, 17));
      expect(f.tail, isNull);
      final g = fireAdvance(s, f, white)!;
      expect(g.head, f.head + 1);
      expect(g.tail, f.head);
      expect(g.points, <int>{f.head, f.head + 1});
    });

    test('jumps a lone checker, dies on a stack, a pin or the hero start', () {
      final s = BoardState.empty();
      s.tc[11] = black;
      s.cnt[11] = 1;
      expect(fireAdvance(s, const Fire(10), white), const Fire(12, 10));
      s.cnt[11] = 2;
      expect(fireAdvance(s, const Fire(10), white), isNull);
      s.tc[11] = white;
      s.cnt[11] = 1;
      s.pin[11] = black;
      expect(fireAdvance(s, const Fire(10), white), isNull);
      expect(fireAdvance(BoardState.empty(), const Fire(22), white), isNull);
      // ما بتفوت بحفرة
      expect(fireAdvance(BoardState.empty(), const Fire(10), white, blocked: <int>{11}), isNull);
    });

    test('no one lands on the fire or the embers', () {
      final s = BoardState.initial();
      final v = pitView(s, const Fire(12, 11).points, black);
      final turns = allTurnsFromDice(v, black, <int>[6, 5]);
      for (final t in turns) {
        for (final m in t.moves) {
          expect(<int>{11, 12}, isNot(contains(m.to)));
        }
      }
    });
  });

  group('web', () {
    test('webs are empty points in the middle of the hero path, and block landing there', () {
      final s = BoardState.initial();
      final webs = spinWebs(s, white, Random(1));
      expect(webs, hasLength(webCount));
      for (final w in webs) {
        expect(relOf(white, w), inInclusiveRange(6, 17));
        expect(s.tc[w], none);
      }
      final v = webView(s, webs, white);
      for (final w in webs) {
        expect(v.canLand(white, w), isFalse);
      }
      for (final t in allTurns(v, white, 6, 5)) {
        for (final m in t.moves) {
          expect(webs.contains(m.to), isFalse);
        }
      }
    });
  });
}
