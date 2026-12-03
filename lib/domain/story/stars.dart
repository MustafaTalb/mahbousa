// نجوم الفصل: ربح = 1، ربح بفرق نقطتين أو أكتر = 2، ربح بدق مارس أو خشب = 3.

import 'package:mahbousa/domain/game/engine.dart';

/// [score] = [البطل (الأبيض)، الساكن]. [hadBigWin] = البطل ربح دق مارس أو خشب.
int starsFor({required List<int> score, required bool hadBigWin}) {
  if (score[white] <= score[black]) return 0;
  if (hadBigWin) return 3;
  return score[white] - score[black] >= 2 ? 2 : 1;
}
