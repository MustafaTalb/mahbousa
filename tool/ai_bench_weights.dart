// ignore_for_file: avoid_print
// Hard vs hard with other weights: dart run tool/ai_bench_weights.dart <games> <breadth> <w1,...,w12> (mirrored dice).
import 'dart:isolate';
import 'dart:math';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/engine.dart';

int pts(TurnOption Function(BoardState, int, List<int>) w,
    TurnOption Function(BoardState, int, List<int>) b, int seed) {
  final r = Random(seed);
  var s = BoardState.initial();
  var p = seed.isEven ? white : black;
  for (var t = 0; t < 3000; t++) {
    final o = (p == white ? w : b)(s, p, diceList(r.nextInt(6) + 1, r.nextInt(6) + 1));
    s = o.state;
    if (o.result != null) return o.result!.winner == white ? o.result!.points : -o.result!.points;
    p = 1 - p;
  }
  return 0;
}

Future<void> main(List<String> a) async {
  final n = int.parse(a[0]);
  final breadth = int.parse(a[1]);
  final v = a[2].split(',').map(double.parse).toList();
  final wNew = EvalWeights.fromList(v);
  final res = await Future.wait([
    for (var c = 0; c < 4; c++)
      Isolate.run(() {
        TurnOption nw(BoardState s, int p, List<int> d) =>
            chooseTurnHeuristic(s, p, d, AiLevel.hard, Random(1), breadth: breadth, w: wNew);
        TurnOption od(BoardState s, int p, List<int> d) =>
            chooseTurnHeuristic(s, p, d, AiLevel.hard, Random(1));
        var wins = 0, np = 0, op = 0, g = 0;
        for (var i = c; i < n; i += 4) {
          for (final x in [pts(nw, od, 5000 + i), -pts(od, nw, 5000 + i)]) {
            g++;
            if (x > 0) {
              wins++;
              np += x;
            } else {
              op -= x;
            }
          }
        }
        return [wins, np, op, g];
      })
  ]);
  int s(int k) => res.fold(0, (t, r) => t + r[k]);
  print(
      '${a[2]} b$breadth: new wins ${s(0)}/${s(3)} (${(100 * s(0) / s(3)).toStringAsFixed(0)}%), points ${s(1)}:${s(2)}');
}
