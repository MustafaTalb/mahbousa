// ignore_for_file: avoid_print (command-line tool)
// مقارنة قوة الكمبيوتر: dart run tool/ai_bench.dart [games] [seed]
// المحترف الجديد (نظرتين + أوزان مضبوطة) ضد القديم (نظرة وحدة، الأوزان القديمة). كل رميات الزهر بتنعاد
// مع تبديل الأطراف، لحتى يكون الحظ نفسه للطرفين.

import 'dart:isolate';
import 'dart:math';

import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/engine.dart';

typedef Picker = TurnOption Function(BoardState s, int p, List<int> dice);

({int winner, int points, int turns, int ms}) play(Picker whiteAi, Picker blackAi, int seed) {
  final rng = Random(seed);
  var s = BoardState.initial();
  var p = seed.isEven ? white : black;
  final sw = Stopwatch()..start();
  for (var turn = 0; turn < 3000; turn++) {
    final dice = diceList(rng.nextInt(6) + 1, rng.nextInt(6) + 1);
    final pick = (p == white ? whiteAi : blackAi)(s, p, dice);
    s = pick.state;
    final r = pick.result;
    if (r != null) {
      return (winner: r.winner, points: r.points, turns: turn, ms: sw.elapsedMilliseconds);
    }
    p = 1 - p;
  }
  throw StateError('no result');
}

const int _breadth = int.fromEnvironment('BREADTH', defaultValue: hardBreadth);
const double _win = int.fromEnvironment('WIN', defaultValue: 400) * 1.0;

TurnOption newAi(BoardState s, int p, List<int> d) =>
    chooseTurnHeuristic(s, p, d, AiLevel.hard, Random(1), breadth: _breadth, win: _win);
TurnOption oldAi(BoardState s, int p, List<int> d) => chooseTurnGreedy(s, p, d, EvalWeights.legacy);

Future<void> main(List<String> args) async {
  final games = args.isNotEmpty ? int.parse(args[0]) : 40;
  final seed0 = args.length > 1 ? int.parse(args[1]) : 1000;
  final jobs = <Future<List<int>>>[];
  for (var g = 0; g < games; g++) {
    final seed = seed0 + g;
    jobs.add(Isolate.run(() {
      final a = play(newAi, oldAi, seed); // new = white
      final b = play(oldAi, newAi, seed); // new = black, same dice
      return <int>[
        a.winner == white ? a.points : -a.points,
        b.winner == black ? b.points : -b.points,
        a.ms + b.ms,
        a.turns + b.turns,
      ];
    }));
  }
  var newPts = 0, oldPts = 0, newWins = 0, ms = 0, turns = 0;
  for (final r in await Future.wait(jobs)) {
    for (final v in r.take(2)) {
      if (v > 0) {
        newPts += v;
        newWins++;
      } else {
        oldPts += -v;
      }
    }
    ms += r[2];
    turns += r[3];
  }
  print('breadth $_breadth win $_win');
  print('games: ${games * 2}  new wins: $newWins  points new $newPts : old $oldPts');
  print('avg ms per turn (both sides): ${(ms / turns).toStringAsFixed(1)}');
}
