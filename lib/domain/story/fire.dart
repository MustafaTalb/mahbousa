// لعنة الحريق (شيخ الشموع): بتوقع شمعة على خانة فاضية بنص طريقك وبتولّع نار. بآخر كل دور إله
// النار بتمشي خانة لقدّام باتجاه حجارك اللي لسا ورا (عكس مشيك)، والخانة اللي كانت فيها بتضل جمر
// دور واحد. النار بتنط فوق الحجر الوحيد، وبتنطفي إذا صدمت ببرج (حجرين أو أكتر) أو بحبسة أو وصلت
// لأول طريقك. بعد ما تنطفي بيوقّع شمعة جديدة بعد [fireRekindle] أدوار إله.
// ما حدا بينزل عالنار ولا عالجمر (متل الحفر): كل لاعب بيلعب على نسخة من اللوح فيها مسكّرين.

import 'dart:math';

import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/story/collapse.dart';

/// أول شمعة بتوقع بعد هالقد دور إله، والشمعة الجاية بعد هالقد دور من ما تنطفي النار.
const int fireFirst = 2;
const int fireRekindle = 2;

/// النار: [head] الخانة اللي عم تشتعل، و[tail] الجمر (الخانة اللي كانت فيها، أو null).
class Fire {
  const Fire(this.head, [this.tail]);

  final int head;
  final int? tail;

  /// الخانات المسكّرة.
  Set<int> get points => <int>{head, if (tail != null) tail!};

  @override
  bool operator ==(Object other) => other is Fire && other.head == head && other.tail == tail;

  @override
  int get hashCode => Object.hash(head, tail);
}

/// وين بتوقع الشمعة: متل ضربة الانهيار (فاضية بنص طريق [hero]، والأكتر حجار إله بتوصلها).
Fire? fireStart(BoardState s, Set<int> blocked, int hero, Random rng) {
  final p = collapseTarget(s, blocked, hero, rng);
  return p == null ? null : Fire(p);
}

/// النار بعد دور الساكن: خطوة لقدّام (لعند أول طريق [hero])، أو null إذا انطفت.
Fire? fireAdvance(BoardState s, Fire f, int hero, {Set<int> blocked = const <int>{}}) {
  var r = relOf(hero, f.head) + 1;
  while (r <= 22) {
    final p = absOf(hero, r);
    if (blocked.contains(p)) return null;
    if (s.pin[p] != none) return null; // حبسة: بتنطفي
    if (s.tc[p] == none) return Fire(p, f.head);
    if (s.cnt[p] >= 2) return null; // برج: بتنطفي
    r++; // حجر وحيد: بتنط فوقه
  }
  return null;
}
