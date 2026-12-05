// ignore_for_file: avoid_print
// Net vs the heuristic AI or another net (1-ply), mirrored dice:
// dart run tool/nn_bench.dart <net.bin> <pairs> [greedy|hard|other.bin] [plies=1] [breadth=5]
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/game/net.dart';

typedef Pick = TurnOption Function(BoardState, int, List<int>);

int pts(Pick w, Pick b, int seed) {
  final r = Random(seed);
  var s = BoardState.initial();
  var p = seed.isEven ? white : black;
  for (var t = 0; t < 4000; t++) {
    final o = (p == white ? w : b)(s, p, diceList(r.nextInt(6) + 1, r.nextInt(6) + 1));
    s = o.state;
    if (o.result != null) return o.result!.winner == white ? o.result!.points : -o.result!.points;
    p = 1 - p;
  }
  return 0;
}

Future<void> main(List<String> a) async {
  final bytes = File(a[0]).readAsBytesSync();
  final n = int.parse(a[1]);
  final opp = a.length > 2 ? a[2] : 'hard';
  final plies = a.length > 3 ? int.parse(a[3]) : 1;
  final breadth = a.length > 4 ? int.parse(a[4]) : 5;
  final oppBytes = opp.endsWith('.bin') ? File(opp).readAsBytesSync() : null;
  final res = await Future.wait([
    for (var c = 0; c < 4; c++)
      Isolate.run(() {
        final ev = NetEval(Net.fromBytes(ByteData.sublistView(bytes)));
        TurnOption nw(BoardState s, int p, List<int> d) =>
            netChoose(s, p, d, ev, plies: plies, breadth: breadth);

        final oev =
            oppBytes == null ? null : NetEval(Net.fromBytes(ByteData.sublistView(oppBytes)));
        TurnOption od(BoardState s, int p, List<int> d) => oev != null
            ? netChoose(s, p, d, oev)
            : opp == 'greedy'
                ? chooseTurnGreedy(s, p, d)
                : chooseTurnHeuristic(s, p, d, AiLevel.hard, Random(1));
        var wins = 0, np = 0, op = 0, g = 0;
        for (var i = c; i < n; i += 4) {
          for (final x in [pts(nw, od, 9000 + i), -pts(od, nw, 9000 + i)]) {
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
  print('${a[0]} vs $opp: net wins ${s(0)}/${s(3)} (${(100 * s(0) / s(3)).toStringAsFixed(0)}%),'
      ' points ${s(1)}:${s(2)}');
}
