// لعنة العتمة (شيخ الشموع والشيطان): حجار الساكن غرقانة بالعتمة، وين ما كانوا.
// ما بتعرف كم حجر إله بكل خانة، إلا اللي جنب حجارك: كل حجر للبطل (فوق أو محبوس)
// بيضوّي خانته والخانة اللي قبلها واللي بعدها. للواجهة بس.

import 'package:mahbousa/domain/game/engine.dart';

/// الخانات اللي فيها حجار للساكن (فوق أو محبوسة) وما حدا من حجار البطل جنبها.
Set<int> darkPoints(BoardState s, {int hero = white, int radius = 1}) {
  final lit = <int>[
    for (var a = 0; a < 24; a++)
      if (s.tc[a] == hero || s.pin[a] == hero) a,
  ];
  final villain = 1 - hero;
  return <int>{
    for (var a = 0; a < 24; a++)
      if ((s.tc[a] == villain || s.pin[a] == villain) && !lit.any((b) => (a - b).abs() <= radius))
        a,
  };
}
