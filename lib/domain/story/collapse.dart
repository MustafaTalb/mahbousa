// لعنة الانهيار (شيطان العتمة): كل [collapseEvery] أدوار إله بتطلع قبضته العضمية من الدخان وبتضرب خانة
// فاضية بنص طريقك: المثلث بينكسر وبيوقع بحفرة. الحفرة بتضل للآخر الدق، وما حدا بينزل فيها (لا إنت ولا هو).
// بالكتير [collapseMax] حفر بالدق. القوانين ما بتتغيّر: كل لاعب بيلعب على "نسخة" من اللوح فيها الحفر مسكّرة.

import 'dart:math';

import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/story/web.dart';

const int collapseEvery = 5;
const int collapseMax = 3;

/// زوايا الأرباع بنص الطريق (بالنسبة للبطل): ما بتنكسر.
const Set<int> _corners = <int>{6, 11, 12, 17};

/// الخانة اللي بيكسرها: فاضية بنص طريق [hero] (من 7 لـ 18 بالنسبة إله)، مش زاوية ربع (جنب البار
/// أو عطرف الطاولة: حفرة هونيك بتصعّب اللعب كتير)، والأكتر حجار إله بتقدر توصلها بزهرة وحدة.
/// التعادل بالصدفة. null إذا ما في خانة.
int? collapseTarget(BoardState s, Set<int> pits, int hero, Random rng) {
  final free = <int>[
    for (var r = 6; r <= 17; r++)
      if (!_corners.contains(r) &&
          !pits.contains(absOf(hero, r)) &&
          s.tc[absOf(hero, r)] == none &&
          s.pin[absOf(hero, r)] == none)
        r,
  ]..shuffle(rng);
  if (free.isEmpty) return null;
  int reach(int r) {
    var n = 0;
    for (var d = 1; d <= 6; d++) {
      final from = r + d;
      if (from > 23) break;
      final p = absOf(hero, from);
      if (s.tc[p] == hero) n += s.cnt[p];
    }
    return n;
  }

  var best = free.first;
  var bestN = reach(best);
  for (final r in free.skip(1)) {
    final n = reach(r);
    if (n > bestN) {
      best = r;
      bestN = n;
    }
  }
  return absOf(hero, best);
}

/// اللوح متل ما بيشوفه [player]: كل حفرة مسكّرة (متل الشبكة، بس على اللاعبين التنين).
BoardState pitView(BoardState s, Set<int> pits, int player) => webView(s, pits, player);
