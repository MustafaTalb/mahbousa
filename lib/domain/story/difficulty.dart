// مستويات القصة بأسماء من عالم الطاولة.

import 'package:mahbousa/domain/game/ai.dart';

String levelName(AiLevel l) => switch (l) {
      AiLevel.easy => 'ابن حارة',
      AiLevel.medium => 'لعّيب قهوة',
      AiLevel.hard => 'شيخ الطاولة',
    };

String levelDesc(AiLevel l) => switch (l) {
      AiLevel.easy => 'بتعرف القواعد وبدك تتسلّى: سكان البيت بيغلطوا أحيانًا.',
      AiLevel.medium => 'بتلعب كل يوم بالقهوة: ما حدا بيعطيك شي ببلاش.',
      AiLevel.hard => 'ما حدا بيغلبك: السكان بيحسبوا كل رمية ممكنة إلك.',
    };
