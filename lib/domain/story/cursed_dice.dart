// لعنة الزهر الملعون (المارد): بيعيد الرمية إذا أحسن دور إلها أقل بكتير من معدّل كل الرميات.

import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/engine.dart';

double _bestScore(BoardState s, int p, int d1, int d2) {
  var best = double.negativeInfinity;
  for (final t in allTurns(s, p, d1, d2)) {
    final res = t.result;
    final v = res != null ? winUnit * res.points : evaluate(t.state, p);
    if (v > best) best = v;
  }
  return best;
}

/// بيعيد الرمية إذا أحسن نتيجة بـ [d1],[d2] أقل من معدّل الـ 21 رمية بـ [margin].
bool shouldReroll(BoardState s, int p, int d1, int d2, {double margin = 25}) {
  final mine = _bestScore(s, p, d1, d2);
  var total = 0.0;
  for (var a = 1; a <= 6; a++) {
    for (var b = a; b <= 6; b++) {
      final v = (a == d1 && b == d2) || (a == d2 && b == d1) ? mine : _bestScore(s, p, a, b);
      total += (a == b ? 1 : 2) * v;
    }
  }
  return mine < total / 36 - margin;
}
