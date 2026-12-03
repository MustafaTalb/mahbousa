// ignore_for_file: avoid_print (command-line tool)
// ضبط أوزان التقييم بالنظرة الوحدة (سريع): كل وزن منجرّبه أقل وأكتر،
// ومنخلّي التغيير إذا ربح ضد الأوزان الحالية.
//   dart compile exe tool/ai_tune.dart -o /tmp/tune && /tmp/tune [seeds]
// الرمية نفسها للطرفين (تبديل الأطراف)، ومنعدّ النقاط مش بس الربح.

import 'dart:isolate';
import 'dart:math';

import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/engine.dart';

int playGreedy(List<double> wa, List<double> wb, int seed, bool aWhite) {
  final a = EvalWeights.fromList(wa), b = EvalWeights.fromList(wb);
  final rng = Random(seed);
  var s = BoardState.initial();
  var p = seed.isEven ? white : black;
  for (var turn = 0; turn < 3000; turn++) {
    final dice = diceList(rng.nextInt(6) + 1, rng.nextInt(6) + 1);
    final isA = (p == white) == aWhite;
    final pick = chooseTurnGreedy(s, p, dice, isA ? a : b);
    s = pick.state;
    final r = pick.result;
    if (r != null) return ((r.winner == white) == aWhite) ? r.points : -r.points;
    p = 1 - p;
  }
  return 0;
}

/// نقاط [a] ناقص نقاط [b]، وعدد الدقات.
Future<(int, int)> match(List<double> a, List<double> b, int seeds, int seed0) async {
  const chunks = 8;
  final per = (seeds / chunks).ceil();
  final res = await Future.wait([
    for (var c = 0; c < chunks; c++)
      Isolate.run(() {
        var diff = 0;
        for (var i = c * per; i < min(seeds, (c + 1) * per); i++) {
          diff += playGreedy(a, b, seed0 + i, true);
          diff += playGreedy(a, b, seed0 + i, false);
        }
        return diff;
      }),
  ]);
  return (res.fold<int>(0, (x, y) => x + y), seeds * 2);
}

Future<void> main(List<String> args) async {
  final seeds = args.isNotEmpty ? int.parse(args[0]) : 300;
  const names = [
    'pinBase',
    'pinSlope',
    'block',
    'prime',
    'stack',
    'motherBase',
    'motherProb',
    'blotBase',
    'blotSlope',
    'oppMother'
  ];
  var cur = EvalWeights.base.toList();
  var seed0 = 50000;
  final rounds = args.length > 1 ? int.parse(args[1]) : 1;
  for (var round = 0; round < rounds; round++) {
    for (var i = 0; i < cur.length; i++) {
      for (final f in [0.5, 2.0]) {
        final cand = List<double>.of(cur)..[i] = cur[i] * f;
        final (diff, games) = await match(cand, cur, seeds, seed0);
        seed0 += seeds;
        final pct = diff / games;
        print(
            'r$round ${names[i]} x$f -> ${cand[i]}: ${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(3)} pts/game');
        // لازم يكون الفرق واضح (أكبر من الضجيج تقريبًا).
        if (pct > 0.08) {
          cur = cand;
          print('   keep: $cur');
          break;
        }
      }
    }
  }
  print('final: $cur');
  final (diff, games) = await match(cur, EvalWeights.base.toList(), seeds * 2, 900000);
  print(
      'final vs base (fresh dice): ${(diff / games).toStringAsFixed(3)} pts/game over $games games');
}
