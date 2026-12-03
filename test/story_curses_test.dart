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
    test('eaten on the fifth villain turn, back to the start point', () {
      final h = HungerTracker();
      var s = _pinnedAt10();
      expect(HungerTracker.turns, 5);
      for (var i = 0; i < HungerTracker.turns - 1; i++) {
        final r = h.afterVillainTurn(s);
        expect(r.eatenAt, isEmpty);
        s = r.board;
      }
      expect(h.turnsLeft(), <int, int>{10: 1});
      final r = h.afterVillainTurn(s);
      expect(r.eatenAt, <int>[10]);
      expect(r.board.pin[10], none);
      expect(r.board.tc[10], black);
      expect(r.board.cnt[23], 15);
      expect(r.board.total(white), 15);
      expect(r.board.total(black), 15);
      expect(h.turnsLeft(), isEmpty);
    });

    test('counter dropped when the pin is released', () {
      final h = HungerTracker();
      final s = _pinnedAt10();
      h.afterVillainTurn(s);
      h.afterVillainTurn(s);
      final freed = s.applyMove(black, const Move(10, 13, 3)).state;
      h.afterVillainTurn(freed);
      expect(h.counts, isEmpty);
      expect(h.afterVillainTurn(s).eatenAt, isEmpty);
    });

    test('waits while the start point is blocked, at most two per game', () {
      final h = HungerTracker();
      final s = _pinnedAt10();
      // الأسود على خانة بداية الأبيض: ما في مكان يرجع عليه.
      s.cnt[23] = 13;
      s.tc[22] = white;
      s.cnt[22] = 1;
      s.cnt[0] = 13;
      s.tc[23] = black;
      s.cnt[23] = 1;
      s.pin[23] = white;
      // هلق الأسود حابس حجرين؛ خانة 23 مش فاضية.
      for (var i = 0; i < HungerTracker.turns + 1; i++) {
        expect(h.afterVillainTurn(s).eatenAt, isEmpty);
      }
      expect(h.eaten, 0);

      final h2 = HungerTracker();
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
      for (var i = 0; i < HungerTracker.turns; i++) {
        b = h2.afterVillainTurn(b).board;
      }
      expect(h2.eaten, HungerTracker.maxEaten);
      expect(b.total(white), 15);
      expect(b.cnt[23], 14);
    });
  });

  group('hunger only when it helps her', () {
    test('a checker pinned in the top half of the board is never counted nor eaten', () {
      final h = HungerTracker();
      final s = _pinnedAt10();
      // نقل الحبسة لخانة 15 (النص الفوقاني).
      s.tc[10] = none;
      s.cnt[10] = 0;
      s.pin[10] = none;
      s.tc[15] = black;
      s.cnt[15] = 1;
      s.pin[15] = white;
      for (var i = 0; i < HungerTracker.turns + 2; i++) {
        expect(h.afterVillainTurn(s).eatenAt, isEmpty);
      }
      expect(h.turnsLeft(), isEmpty);
    });

    test('not eaten while the start point is empty (it would be an easy khashab)', () {
      final h = HungerTracker();
      final s = _pinnedAt10();
      s.cnt[23] = 0;
      s.tc[23] = none;
      s.tc[20] = white;
      s.cnt[20] = 14;
      for (var i = 0; i < HungerTracker.turns + 2; i++) {
        expect(h.afterVillainTurn(s).eatenAt, isEmpty);
      }
    });
  });

  group('darkness', () {
    test('the whole bottom half is dark at the start', () {
      expect(darkPoints(BoardState.initial()), <int>{for (var a = 0; a <= 11; a++) a});
    });

    test('a hero checker lights its point and the ones before and after', () {
      final s = BoardState.initial();
      s.cnt[23] = 14;
      s.tc[5] = white;
      s.cnt[5] = 1;
      final dark = darkPoints(s);
      expect(dark.containsAll(<int>[4, 5, 6]), isFalse);
      expect(dark.contains(3), isTrue);
      expect(dark.contains(7), isTrue);
      // النص الفوقاني ما بيعتم أبدًا.
      expect(dark.any((a) => a >= 12), isFalse);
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
