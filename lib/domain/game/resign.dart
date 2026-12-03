// هل الدق محسوم للكمبيوتر؟ تقدير سريع بلعب دقّات تجريبية من نفس الوضع.

import 'dart:math';

import 'package:mahbousa/domain/game/engine.dart';

/// نصيحة تسليم: قديش النقاط، وقديش فرصة ربح الكمبيوتر والمارس.
class ResignAdvice {
  const ResignAdvice({required this.points, required this.winChance, required this.marsChance});

  /// 1 أو 2.
  final int points;
  final double winChance;
  final double marsChance;
}

/// فرصة الربح اللازمة لنعرض التسليم، وفرصة المارس لنطلب نقطتين.
const double resignWinThreshold = 0.92;
const double resignMarsThreshold = 0.6;

/// بيرجع نصيحة إذا [human] (اللي دوره يرمي) خسران تقريبًا، وإلا null.
///
/// أول شي فحص رخيص (فرق السباق والحجار المحبوسة)، وبس إذا الوضع سيء فعلًا
/// منلعب [rollouts] دق سريع بسياسة بسيطة لنقدّر الفرص.
ResignAdvice? adviseResign(BoardState board, int human, Random rng, {int rollouts = 80}) {
  final ai = 1 - human;
  if (!_looksLost(board, human, ai)) return null;
  var aiWins = 0;
  var mars = 0;
  for (var i = 0; i < rollouts; i++) {
    final r = _rollout(board, human, rng);
    if (r == null) continue;
    if (r.winner == ai) {
      aiWins++;
      if (r.kind == WinKind.mars) mars++;
    }
    // بكّير: إذا صار مستحيل نوصل للعتبة، ما في داعي نكمّل.
    if (i >= 20 && (aiWins + (rollouts - i - 1)) / rollouts < resignWinThreshold) return null;
  }
  final win = aiWins / rollouts;
  if (win < resignWinThreshold) return null;
  final marsChance = mars / rollouts;
  return ResignAdvice(
      points: marsChance >= resignMarsThreshold ? 2 : 1, winChance: win, marsChance: marsChance);
}

/// فرصة ربح [forPlayer] من هالوضع ودور [toMove] يرمي، بـ [rollouts] دق سريع.
double estimateWinChance(BoardState board, int toMove, int forPlayer, Random rng,
    {int rollouts = 60}) {
  var wins = 0;
  var done = 0;
  for (var i = 0; i < rollouts; i++) {
    final r = _rollout(board, toMove, rng);
    if (r == null) continue;
    done++;
    if (r.winner == forPlayer) wins++;
  }
  return done == 0 ? 0.5 : wins / done;
}

int _pinned(BoardState s, int p) {
  var n = 0;
  for (var a = 0; a < 24; a++) {
    if (s.pin[a] == p) n++;
  }
  return n;
}

/// فحص رخيص: الكمبيوتر سابق بالسباق كتير، أو حابس حجار كتير، والإنسان مش حابس شي مهم.
bool _looksLost(BoardState s, int human, int ai) {
  final race = s.pips(human) - s.pips(ai);
  final humanPinned = _pinned(s, human);
  final aiPinned = _pinned(s, ai);
  if (aiPinned > humanPinned) return false;
  return race >= 60 || (humanPinned >= 2 && race >= 25) || humanPinned >= 3;
}

/// تقييم سريع (بدون حساب كل رميات الخصم): سباق + حبس + شيل.
double _quick(BoardState s, int p) {
  final q = 1 - p;
  return (s.pips(q) - s.pips(p)) +
      14.0 * (_pinned(s, q) - _pinned(s, p)) +
      2.0 * (s.off[p] - s.off[q]);
}

GameResult? _rollout(BoardState start, int toMove, Random rng) {
  var s = start;
  var p = toMove;
  for (var turn = 0; turn < 400; turn++) {
    final d1 = rng.nextInt(6) + 1;
    final d2 = rng.nextInt(6) + 1;
    TurnOption? best;
    var bestScore = double.negativeInfinity;
    for (final t in allTurns(s, p, d1, d2)) {
      final res = t.result;
      final sc = res != null ? 1e6 + res.points : _quick(t.state, p);
      if (sc > bestScore) {
        best = t;
        bestScore = sc;
      }
    }
    if (best == null) return null;
    if (best.result != null) return best.result;
    s = best.state;
    p = 1 - p;
  }
  return null;
}
