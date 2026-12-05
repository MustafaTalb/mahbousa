// لعنة السبعة (المقامر): رهانه عالسبعة. كل ما يطلعله مجموع 7 (أكتر مجموع بيطلع بزهرين: 6 من 36)،
// بآخر دوره بيرجّع حجر من حجارك [sevenBack] خطوات لورا (إذا الخانة مسكّرة: [sevenBack] + 1).
// كل ما إجا 7، إلا إذا بلّشت تشيل حجارك. بيختار الحجر اللي رجعته بتفيده أكتر (حسب الشبكة العصبية).

import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/engine.dart';

const int sevenBack = 3;

/// اللوح بعد ما يرجع حجر [hero] من [m.from] لـ [m.to].
BoardState pushBack(BoardState s, Move m, int hero) {
  final n = s.copy();
  final a = m.from;
  n.cnt[a] -= 1;
  if (n.cnt[a] == 0) {
    if (n.pin[a] != none) {
      n.tc[a] = n.pin[a];
      n.cnt[a] = 1;
      n.pin[a] = none;
    } else {
      n.tc[a] = none;
    }
  }
  n.tc[m.to] = hero;
  n.cnt[m.to] += 1;
  return n;
}

/// أحسن حجر للبطل يرجّعه الساكن [sevenBack] خطوات، أو وحدة زيادة إذا الخانة مسكّرة
/// (بينزل بس على خانة فاضية أو فيها حجار البطل)، أو null. ولا شي إذا البطل بلّش يشيل.
Move? sevenPush(BoardState s, int hero) {
  if (s.off[hero] > 0) return null;
  final villain = 1 - hero;
  Move? best;
  var bestV = double.negativeInfinity;
  bool ok(int to) => (s.tc[to] == none && s.pin[to] == none) || s.tc[to] == hero;
  for (var a = 0; a < 24; a++) {
    if (s.tc[a] != hero) continue;
    int? to;
    for (final back in <int>[sevenBack, sevenBack + 1]) {
      final r = relOf(hero, a) + back;
      if (r <= 23 && ok(absOf(hero, r))) {
        to = absOf(hero, r);
        break;
      }
    }
    if (to == null) continue;
    final m = Move(a, to, 0);
    final v = aiNet.equity(pushBack(s, m, hero), villain);
    if (v > bestV) {
      bestV = v;
      best = m;
    }
  }
  return best;
}
