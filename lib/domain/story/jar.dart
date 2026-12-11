// لعنة القمقم (المارد): كل [jarEvery] أدوار إله بيسجن كومة من حجارك بقمقمه، [jarTurns] أدوار إلك:
// ما بتتحرك منها ولا بتنزل عليها. بيختار الكومة اللي سجنها بيضرّك أكتر (حسب الشبكة العصبية).
// القوانين ما بتتغيّر: البطل بيلعب على "نسخة" من اللوح فيها الكومة مسكّرة (متل الشبكة).

import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/engine.dart';

const int jarEvery = 3;
const int jarTurns = 2;

/// ما بيسجن كومة فيها أكتر من هيك حجار (متل حجار البداية): سجنها بيخنق اللعبة كلها.
const int jarMaxStack = 5;

/// اللوح متل ما بيشوفه [hero] والكومة على [point] بالقمقم: ما بتتحرك ولا حدا بينزل عليها.
/// (الحجار بتنحسب إله بـ pin، لحتى "كل حجارك بالبيت" والشيل يضلوا صح.)
BoardState jarView(BoardState s, int? point, int hero) {
  if (point == null || s.tc[point] != hero) return s;
  final v = s.copy();
  v.tc[point] = 1 - hero;
  if (v.cnt[point] < 2) v.cnt[point] = 2;
  v.pin[point] = hero;
  return v;
}

final List<(int, int, int)> _rolls = <(int, int, int)>[
  for (var a = 1; a <= 6; a++)
    for (var b = a; b <= 6; b++) (a, b, a == b ? 1 : 2),
];

/// الكومة اللي سجنها بيضرّ [hero] أكتر: أقل معدّل لأحسن دور إله على كل الرميات.
/// الكوَم الأكبر من [jarMaxStack] ما بتنحسب؛ إذا ما في غيرها بيرجع null.
int? jarTarget(BoardState s, int hero) {
  int? pick;
  var pickV = double.infinity;
  for (var p = 0; p < 24; p++) {
    if (s.tc[p] != hero || s.cnt[p] > jarMaxStack) continue;
    final view = jarView(s, p, hero);
    var total = 0.0;
    for (final (a, b, w) in _rolls) {
      var best = double.negativeInfinity;
      for (final t in allTurns(view, hero, a, b)) {
        // نفس النقلات عاللوح الحقيقي (ما بتلمس الكومة المسجونة).
        var real = s;
        GameResult? res;
        for (final m in t.moves) {
          final ap = real.applyMove(hero, m);
          real = ap.state;
          res = ap.result;
          if (res != null) break;
        }
        final v = res != null
            ? (res.winner == hero ? res.points.toDouble() : -res.points.toDouble())
            : aiNet.equity(real, hero);
        if (v > best) best = v;
      }
      total += w * best;
    }
    if (total < pickV) {
      pickV = total;
      pick = p;
    }
  }
  return pick;
}
