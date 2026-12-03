// لعنة الشبكة (ساحرة العناكب): بتحيك شباك على خانات فاضية بنص طريقك، وما بتقدر تنزل عليها.
// الساكن عادي. القوانين ما بتتغيّر: البطل بيلعب على "نسخة" من اللوح فيها كل شبكة مسكّرة.

import 'dart:math';

import 'package:mahbousa/domain/game/engine.dart';

/// كم شبكة بالمرة، وكل كم دور للساحرة بتحيكهن من جديد.
const int webCount = 2;
const int webRespinTurns = 3;

/// شباك جديدة على خانات فاضية بنص طريق [hero] (من خانة 7 لـ 18 بالنسبة إله).
Set<int> spinWebs(BoardState s, int hero, Random rng, {int count = webCount}) {
  final free = <int>[
    for (var r = 6; r <= 17; r++)
      if (s.tc[absOf(hero, r)] == none && s.pin[absOf(hero, r)] == none) absOf(hero, r),
  ]..shuffle(rng);
  return free.take(count).toSet();
}

/// اللوح متل ما بيشوفه [hero]: كل خانة فيها شبكة مسكّرة (ما بينزل عليها ولا بيحبس فيها).
BoardState webView(BoardState s, Set<int> webs, int hero) {
  if (webs.isEmpty) return s;
  final v = s.copy();
  for (final w in webs) {
    if (v.tc[w] == hero) continue; // حجره قاعد هون من قبل: بيضل
    if (v.tc[w] == none) v.tc[w] = 1 - hero;
    if (v.cnt[w] < 2) v.cnt[w] = 2;
  }
  return v;
}
