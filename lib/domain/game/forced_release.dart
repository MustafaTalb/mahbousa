// "الزهر جبرك تفك": اللاعب قام عن حجر كان حابسه جنب خانة بداية الخصم
// (قريب من الخشب) لأنه ما كان في ولا دور بيخلّيه حابسه.

import 'package:mahbousa/domain/game/engine.dart';

/// الخانات اللي [p] انجبر يفك الحبس فيها بهالدور (من [start] لـ [end] بالزهر [d1],[d2]).
List<int> forcedReleases(BoardState start, BoardState end, int p, int d1, int d2,
    {int nearStart = 18}) {
  final q = 1 - p;
  final released = <int>[
    for (var a = 0; a < 24; a++)
      if (start.pin[a] == q && start.tc[a] == p && relOf(q, a) >= nearStart && end.pin[a] != q) a,
  ];
  if (released.isEmpty) return const <int>[];
  final turns = allTurns(start, p, d1, d2).where((t) => t.result == null).toList();
  return <int>[
    for (final a in released)
      if (!turns.any((t) => t.state.pin[a] == q)) a,
  ];
}
