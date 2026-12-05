import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/story/darkness.dart';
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

  group('darkness', () {
    test('from the villain\'s rearmost checker to his frontmost', () {
      expect(darkPoints(BoardState.initial()), <int>{0});
      final s = BoardState.initial();
      s.cnt[0] = 13;
      s.tc[4] = black;
      s.cnt[4] = 1;
      s.tc[9] = black;
      s.cnt[9] = 1;
      expect(darkPoints(s), <int>{for (var a = 0; a <= 9; a++) a});
    });

    test('a hero checker lights its point and the ones before and after', () {
      final s = BoardState.initial();
      s.cnt[0] = 13;
      s.tc[4] = black;
      s.cnt[4] = 1;
      s.tc[9] = black;
      s.cnt[9] = 1;
      s.cnt[23] = 14;
      s.tc[6] = white;
      s.cnt[6] = 1;
      expect(darkPoints(s), <int>{0, 1, 2, 3, 4, 8, 9});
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
