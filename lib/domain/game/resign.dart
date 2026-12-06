// هل الدق محسوم للكمبيوتر؟ الشبكة العصبية بتعطي احتمالات النتايج مباشرة.

import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/engine.dart';

/// نصيحة تسليم: قديش النقاط، وقديش فرصة ربح الكمبيوتر والمارس.
class ResignAdvice {
  const ResignAdvice({required this.points, required this.winChance, required this.marsChance});

  /// 1 أو 2.
  final int points;
  final double winChance;
  final double marsChance;
}

/// فرصة الربح اللازمة لنعرض التسليم، وفرصة المارس لنطلب نقطتين.
const double resignWinThreshold = 0.92;
const double resignMarsThreshold = 0.6;

/// إذا فرصة الخشب أكتر من هيك ما منعرض تسليم (الكمبيوتر ناطر 5 نقاط).
const double _khashabCap = 0.1;

/// احتمالات النتايج لـ [p] اللي لعب هلق والخصم دوره يرمي (الشبكة العصبية).
List<double> _outcomes(BoardState s, int p) {
  aiNet.equity(s, p);
  return List<double>.of(aiNet.probs);
}

/// بيرجع نصيحة إذا [human] (اللي دوره يرمي) خسران تقريبًا حسب تقدير الشبكة، وإلا null.
ResignAdvice? adviseResign(BoardState board, int human) {
  final o = _outcomes(board, 1 - human);
  final win = o[0] + o[1] + o[2];
  if (win < resignWinThreshold || o[2] > _khashabCap) return null;
  final mars = o[1];
  return ResignAdvice(
      points: mars >= resignMarsThreshold ? 2 : 1, winChance: win, marsChance: mars);
}

/// فرصة المارس (أو الخشب) اللي فوقها التسليم من اللاعب بيكلّف نقطتين.
const double playerResignMarsThreshold = 0.5;

/// اللاعب [resigner] بيسلّم الدق: قديش بياخد خصمه (1 أو 2) حسب فرصة المارس عند الشبكة.
int resignPoints(BoardState board, int resigner) {
  final o = _outcomes(board, 1 - resigner);
  return o[1] + o[2] >= playerResignMarsThreshold ? 2 : 1;
}
