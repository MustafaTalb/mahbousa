// لعنة الأمنية (المارد): بعد ما يرمي، بيختار رقم وحدة من زهراته متل ما بدّه، مرتين بالدق.
// بيستعملها بس إذا بتفرق كتير (حسب الشبكة العصبية).

import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/engine.dart';

double _best(BoardState s, int p, int d1, int d2) {
  var best = double.negativeInfinity;
  for (final t in allTurns(s, p, d1, d2)) {
    final v = turnValue(t, p);
    if (v > best) best = v;
  }
  return best;
}

/// الزهرين الجداد إذا تبديل زهرة وحدة بيربّحه [margin] نقاط أو أكتر، وإلا null.
(int, int)? bestWish(BoardState s, int p, int d1, int d2, {double margin = 0.25}) {
  final now = _best(s, p, d1, d2);
  (int, int)? pick;
  var pickV = now + margin;
  for (var v = 1; v <= 6; v++) {
    for (final (a, b) in <(int, int)>[(v, d2), (d1, v)]) {
      if ((a, b) == (d1, d2)) continue;
      final x = _best(s, p, a, b);
      if (x >= pickV) {
        pickV = x;
        pick = (a, b);
      }
    }
  }
  return pick;
}
