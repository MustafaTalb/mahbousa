// ذكاء الكمبيوتر: بيجرب كل الأدوار الممكنة وبيقيّم كل وضع.

import 'dart:math';

import 'engine.dart';

enum AiLevel { easy, medium, hard }

class _Reach {
  final int weight;
  final Set<int> points;

  _Reach(this.weight, this.points);
}

final List<List<int>> _rolls = <List<int>>[
  for (var a = 1; a <= 6; a++)
    for (var b = a; b <= 6; b++) <int>[a, b],
];

/// لكل رمية ممكنة للخصم: الخانات اللي بيقدر يوصلها (يعني يحبس فيها).
List<_Reach> _reachSets(BoardState s, int q) {
  final src = <int>[];
  for (var a = 0; a < 24; a++) {
    if (s.tc[a] == q) src.add(a);
  }
  final out = <_Reach>[];
  for (final roll in _rolls) {
    final d1 = roll[0];
    final d2 = roll[1];
    final reach = <int>{};
    if (d1 == d2) {
      for (final a in src) {
        var cur = a;
        for (var k = 0; k < 4; k++) {
          final r = relOf(q, cur) - d1;
          if (r < 0) break;
          final t = absOf(q, r);
          if (!s.canLand(q, t)) break;
          reach.add(t);
          cur = t;
        }
      }
    } else {
      for (final a in src) {
        final r = relOf(q, a);
        for (final order in <List<int>>[
          <int>[d1, d2],
          <int>[d2, d1],
        ]) {
          final r1 = r - order[0];
          if (r1 < 0) continue;
          final t1 = absOf(q, r1);
          if (!s.canLand(q, t1)) continue;
          reach.add(t1);
          final r2 = r1 - order[1];
          if (r2 >= 0) {
            final t2 = absOf(q, r2);
            if (s.canLand(q, t2)) reach.add(t2);
          }
        }
      }
    }
    out.add(_Reach(d1 == d2 ? 1 : 2, reach));
  }
  return out;
}

/// تقييم الوضع من وجهة نظر [p] (بعد ما خلص دوره).
double evaluate(BoardState s, int p) {
  final q = 1 - p;
  var score = (s.pips(q) - s.pips(p)).toDouble();

  // الحبس
  for (var a = 0; a < 24; a++) {
    if (s.pin[a] == q) {
      score += 12 + relOf(q, a) * 0.5;
    } else if (s.pin[a] == p) {
      score -= 12 + relOf(p, a) * 0.5;
    }
  }

  // البيوت والسور
  final isBlock = List<bool>.generate(
      24, (a) => s.tc[a] == p && (s.cnt[a] >= 2 || s.pin[a] != none));
  var blocks = 0;
  for (final b in isBlock) {
    if (b) blocks++;
  }
  score += 2.0 * blocks;

  var qBack = -1;
  for (var a = 0; a < 24; a++) {
    if (s.tc[a] == q || s.pin[a] == q) {
      final r = relOf(q, a);
      if (r > qBack) qBack = r;
    }
  }
  var i = 0;
  while (i < 24) {
    if (isBlock[i]) {
      var j = i;
      while (j + 1 < 24 && isBlock[j + 1]) {
        j++;
      }
      final len = j - i + 1;
      if (len >= 2) {
        final front = max(relOf(q, i), relOf(q, j));
        if (qBack > front) score += len * len * 1.0;
      }
      i = j + 1;
    } else {
      i++;
    }
  }

  // تكديس زيادة
  final myMother = motherPoint(p);
  for (var a = 0; a < 24; a++) {
    if (s.tc[a] == p && a != myMother && s.cnt[a] > 3) {
      score -= (s.cnt[a] - 3) * 1.0;
    }
  }

  // الحجار المكشوفة (وأهمها الأم)
  final reach = _reachSets(s, q);
  for (var a = 0; a < 24; a++) {
    if (s.tc[a] == p && s.cnt[a] == 1 && s.pin[a] == none) {
      var w = 0;
      for (final rs in reach) {
        if (rs.points.contains(a)) w += rs.weight;
      }
      final prob = w / 36.0;
      if (a == myMother) {
        score -= 20 + prob * 400;
      } else {
        score -= prob * (10 + relOf(p, a) * 0.6);
      }
    }
  }

  // أم الخصم لحالها
  final qMother = motherPoint(q);
  if (s.tc[qMother] == q && s.cnt[qMother] == 1 && s.pin[qMother] == none) {
    score += 10;
  }
  return score;
}

/// بيختار أحسن دور. المستويات الأسهل بتضيف عشوائية للتقييم.
TurnOption chooseTurn(
    BoardState s, int p, List<int> dice, AiLevel level, Random rng) {
  final turns = allTurnsFromDice(s, p, dice);
  final noise = switch (level) {
    AiLevel.easy => 35.0,
    AiLevel.medium => 12.0,
    AiLevel.hard => 0.0,
  };
  TurnOption? best;
  var bestScore = double.negativeInfinity;
  for (final t in turns) {
    final res = t.result;
    double sc;
    if (res != null) {
      sc = 100000.0 + res.points;
    } else {
      sc = evaluate(t.state, p);
      if (noise > 0) sc += (rng.nextDouble() * 2 - 1) * noise;
    }
    if (best == null || sc > bestScore) {
      best = t;
      bestScore = sc;
    }
  }
  return best!;
}
