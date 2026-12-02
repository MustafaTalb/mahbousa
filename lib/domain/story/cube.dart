// لعنة الرهان (المقامر): مكعب مضاعفة 1 -> 2 -> 4.

import 'package:mahbousa/domain/game/engine.dart';

/// الساكن بيضاعف إذا فرصته بالربح هيك أو أكتر، وبيقبل إذا هيك أو أكتر.
const double cubeDoubleAt = 0.70;
const double cubeTakeAt = 0.25;

class Cube {
  static const int maxValue = 4;

  int value = 1;

  /// مين معه المكعب ([none] = بالنص، الكل بيقدر يضاعف).
  int owner = none;

  bool canDouble(int p) => value < maxValue && (owner == none || owner == p);

  /// [taker] قبل المضاعفة: المكعب بيصير معه.
  void take(int taker) {
    value *= 2;
    owner = taker;
  }

  void reset() {
    value = 1;
    owner = none;
  }
}
