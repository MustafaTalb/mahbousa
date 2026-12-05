// ذكاء الكمبيوتر: بيجرب كل الأدوار الممكنة وبيقيّم كل وضع.

import 'dart:math';

import 'dart:convert';
import 'dart:typed_data';

import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/game/net.dart';
import 'package:mahbousa/domain/game/net_weights.dart';

/// متوسط: الشبكة بنظرة وحدة. صعب: الشبكة + كل ردود الخصم على أحسن [netBreadth] أدوار.
enum AiLevel { medium, hard }

const int netBreadth = 5;

/// الشبكة المدرّبة (tool/td_train.dart)، بتنفك مرة وحدة بكل isolate.
final NetEval _net = NetEval(Net.fromBytes(ByteData.sublistView(base64Decode(netWeightsB64))));

/// بيختار دور الكمبيوتر بالشبكة العصبية.
TurnOption chooseTurn(BoardState s, int p, List<int> dice, AiLevel level, Random rng) =>
    netChoose(s, p, dice, _net, plies: level == AiLevel.hard ? 2 : 1, breadth: netBreadth);

class _Reach {
  final int weight;
  final Set<int> points;

  _Reach(this.weight, this.points);
}

/// الـ 21 رمية المختلفة (a <= b).
final List<List<int>> _rolls = List<List<int>>.unmodifiable(<List<int>>[
  for (var a = 1; a <= 6; a++)
    for (var b = a; b <= 6; b++) List<int>.unmodifiable(<int>[a, b]),
]);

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

/// أوزان التقييم (منضبطة باللعب ضد حالها، شوف tool/ai_bench.dart).
class EvalWeights {
  final double pinBase, pinSlope, block, prime, stack;
  final double motherBase, motherProb, blotBase, blotSlope, oppMother;

  /// حابس مغطّى (حجرين أو أكتر فوق المحبوس): ما بينفك إذا انجبرنا نحرّك حجر.
  final double cover;

  /// زيادة على خطر الحجر المكشوف كل ما كان أقرب لبيته (حجار الخصم كلها هونيك وبتضل فوقه).
  final double blotNear;

  /// خطر المارس: خصمنا عنده حجر محبوس تحتنا وما شال شي، وكل ما قرّبنا على الشيل بتكبر (من 0 لـ1).
  final double mars;

  /// خطر الحجر المكشوف بيتضرب بكلفة الحبسة بمكانه (نفس حساب قيمة الحبس)، مش بس باحتمالها.
  final double blotPin;

  /// حابس لحاله وما ضل عنا حجار تانية كتير نلعب فيها: ممكن ننجبر نرفعه وتنفك الحبسة.
  final double lonePin;

  const EvalWeights({
    this.pinBase = 12,
    this.pinSlope = 1.0,
    this.block = 2,
    this.prime = 1,
    this.stack = 0.5,
    this.motherBase = 20,
    this.motherProb = 400,
    this.blotBase = 10,
    this.blotSlope = 0.6,
    this.oppMother = 10,
    this.cover = 0,
    this.blotNear = 0,
    this.mars = 0,
    this.blotPin = 0,
    this.lonePin = 0,
  });

  static const EvalWeights base = EvalWeights();

  /// الأوزان قبل الضبط (للمقارنة بـ tool/ai_bench.dart).
  static const EvalWeights legacy = EvalWeights(pinSlope: 0.5, stack: 1);

  List<double> toList() => <double>[
        pinBase,
        pinSlope,
        block,
        prime,
        stack,
        motherBase,
        motherProb,
        blotBase,
        blotSlope,
        oppMother,
        cover,
        blotNear,
        mars,
        blotPin,
        lonePin,
      ];

  static EvalWeights fromList(List<double> v) => EvalWeights(
        pinBase: v[0],
        pinSlope: v[1],
        block: v[2],
        prime: v[3],
        stack: v[4],
        motherBase: v[5],
        motherProb: v[6],
        blotBase: v[7],
        blotSlope: v[8],
        oppMother: v[9],
        cover: v.length > 10 ? v[10] : 0,
        blotNear: v.length > 11 ? v[11] : 0,
        mars: v.length > 12 ? v[12] : 0,
        blotPin: v.length > 13 ? v[13] : 0,
        lonePin: v.length > 14 ? v[14] : 0,
      );
}

/// كم حجر إلو [p] مش حابس لحاله (حجار فيه يلعب فيها بدل ما يرفع حابس وحيد).
int _spare(BoardState s, int p) {
  var n = 0;
  for (var a = 0; a < 24; a++) {
    if (s.tc[a] == p && !(s.cnt[a] == 1 && s.pin[a] != none)) n += s.cnt[a];
  }
  return n;
}

/// 0..1: قدّيش [p] قريب من مارس على خصمه (خصمه ما شال ولا حجر وعنده حجر محبوس تحت [p]).
double _marsEdge(BoardState s, int p) {
  final q = 1 - p;
  if (s.off[q] > 0) return 0;
  var held = false;
  for (var a = 0; a < 24; a++) {
    if (s.pin[a] == q) {
      held = true;
      break;
    }
  }
  if (!held) return 0;
  var home = s.off[p];
  for (var a = 0; a < 24; a++) {
    if (s.tc[a] == p && relOf(p, a) < 6) home += s.cnt[a];
  }
  return home / 15.0;
}

/// تقييم الوضع من وجهة نظر [p] (بعد ما خلص دوره).
double evaluate(BoardState s, int p, [EvalWeights w = EvalWeights.base]) {
  final q = 1 - p;
  var score = (s.pips(q) - s.pips(p)).toDouble();

  // الحبس (والحابس اللي لحاله: كل ما قلّوا حجارنا التانية، كل ما زاد خطر ننجبر نفكّها)
  final spareP = _spare(s, p), spareQ = _spare(s, q);
  for (var a = 0; a < 24; a++) {
    if (w.lonePin != 0 && s.cnt[a] == 1) {
      final v = w.pinBase + (s.pin[a] == q ? relOf(q, a) : relOf(p, a)) * w.pinSlope;
      if (s.pin[a] == q) score -= w.lonePin * v * max(0, 4 - spareP) / 4;
      if (s.pin[a] == p) score += w.lonePin * v * max(0, 4 - spareQ) / 4;
    }
    if (s.pin[a] == q) {
      score += w.pinBase + relOf(q, a) * w.pinSlope + (s.cnt[a] >= 2 ? w.cover : 0);
    } else if (s.pin[a] == p) {
      score -= w.pinBase + relOf(p, a) * w.pinSlope + (s.cnt[a] >= 2 ? w.cover : 0);
    }
  }

  // البيوت والسور
  final isBlock =
      List<bool>.generate(24, (a) => s.tc[a] == p && (s.cnt[a] >= 2 || s.pin[a] != none));
  var blocks = 0;
  for (final b in isBlock) {
    if (b) blocks++;
  }
  score += w.block * blocks;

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
        if (qBack > front) score += len * len * w.prime;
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
      score -= (s.cnt[a] - 3) * w.stack;
    }
  }

  // الحجار المكشوفة (وأهمها الأم)
  final reach = _reachSets(s, q);
  for (var a = 0; a < 24; a++) {
    if (s.tc[a] == p && s.cnt[a] == 1 && s.pin[a] == none) {
      var hits = 0;
      for (final rs in reach) {
        if (rs.points.contains(a)) hits += rs.weight;
      }
      final prob = hits / 36.0;
      if (a == myMother) {
        score -= w.motherBase + prob * w.motherProb;
      } else {
        final r = relOf(p, a);
        score -= prob *
            (w.blotBase +
                r * w.blotSlope +
                max(0, 6 - r) * w.blotNear +
                w.blotPin * (w.pinBase + r * w.pinSlope));
      }
    }
  }

  // المارس: حجر للخصم محبوس تحتنا وما شال شي = ما بيقدر يشيل؛ كل ما قرّبنا على الشيل، أقرب للنقطتين
  if (w.mars != 0) {
    score += w.mars * (_marsEdge(s, p) - _marsEdge(s, q));
  }

  // أم الخصم لحالها
  final qMother = motherPoint(q);
  if (s.tc[qMother] == q && s.cnt[qMother] == 1 && s.pin[qMother] == none) {
    score += w.oppMother;
  }
  return score;
}

/// قيمة ربح نقطة وحدة بوحدات التقييم (التقييم تقريبًا بوحدة "خانة").
const double winUnit = 400;

/// كم نقلة من الأحسن (حسب النظرة الأولى) منفحص ردود الخصم عليها.
const int hardBreadth = 6;

double _turnScore1(TurnOption t, int p, EvalWeights w) {
  final res = t.result;
  if (res != null) return 100000.0 + res.points;
  return evaluate(t.state, p, w);
}

/// القيمة المتوقعة لوضع [s] (بعد دور [p]) من نظر [p]: لكل رمية للخصم،
/// الخصم بيلعب أحسن دور إلو (حسب التقييم)، ومنحسب المعدل.
double replyValue(BoardState s, int p, {double win = winUnit, EvalWeights w = EvalWeights.base}) {
  final q = 1 - p;
  var total = 0.0;
  for (final roll in _rolls) {
    final rw = roll[0] == roll[1] ? 1 : 2;
    var best = double.negativeInfinity;
    for (final t in allTurnsFromDice(s, q, diceList(roll[0], roll[1]))) {
      final res = t.result;
      final v = res != null ? 1e6 + res.points : evaluate(t.state, q, w);
      if (v > best) best = v;
    }
    // ربح الخصم: نرجعه لوحدات التقييم.
    if (best >= 1e6) best = (best - 1e6) * win;
    total += rw * best;
  }
  return -total / 36.0;
}

/// الذكاء القديم بالتقييم اليدوي (للمقارنة بالأدوات). المتوسط: نظرة وحدة لقدام مع عشوائية.
/// المحترف: بيفحص أحسن [hardBreadth] أدوار مقابل كل رميات الخصم الممكنة.
TurnOption chooseTurnHeuristic(BoardState s, int p, List<int> dice, AiLevel level, Random rng,
    {int breadth = hardBreadth, double win = winUnit, EvalWeights w = EvalWeights.base}) {
  final turns = allTurnsFromDice(s, p, dice);
  if (turns.length == 1) return turns.first;
  final noise = switch (level) {
    AiLevel.medium => 12.0,
    AiLevel.hard => 0.0,
  };
  final scored = <(TurnOption, double)>[
    for (final t in turns)
      (
        t,
        _turnScore1(t, p, w) +
            (t.result == null && noise > 0 ? (rng.nextDouble() * 2 - 1) * noise : 0.0)
      ),
  ]..sort((a, b) => b.$2.compareTo(a.$2));
  final top = scored.first.$1;
  if (level != AiLevel.hard || top.result != null) return top;

  TurnOption? best;
  var bestScore = double.negativeInfinity;
  for (final (t, _) in scored.take(breadth)) {
    final v = replyValue(t.state, p, win: win, w: w);
    if (v > bestScore) {
      best = t;
      bestScore = v;
    }
  }
  return best!;
}

/// المحترف القديم (نظرة وحدة بدون عشوائية)، للمقارنة بالاختبارات.
TurnOption chooseTurnGreedy(BoardState s, int p, List<int> dice,
    [EvalWeights w = EvalWeights.base]) {
  TurnOption? best;
  var bestScore = double.negativeInfinity;
  for (final t in allTurnsFromDice(s, p, dice)) {
    final sc = _turnScore1(t, p, w);
    if (sc > bestScore) {
      best = t;
      bestScore = sc;
    }
  }
  return best!;
}
