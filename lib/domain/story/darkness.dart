// لعنة العتمة (شيخ الشموع): حجار الساكن ما بتبين إلا قريب من حجارك. للواجهة بس.

import 'package:mahbousa/domain/game/engine.dart';

/// الخانات اللي فوقها حجار الساكن وما في حجر للبطل (فوق أو محبوس) على بعد [radius] خانات.
Set<int> darkPoints(BoardState s, {int hero = white, int radius = 3}) {
  final villain = 1 - hero;
  final lit = <int>[
    for (var a = 0; a < 24; a++)
      if (s.tc[a] == hero || s.pin[a] == hero) a,
  ];
  return <int>{
    for (var a = 0; a < 24; a++)
      if (s.tc[a] == villain && !lit.any((b) => (a - b).abs() <= radius)) a,
  };
}
