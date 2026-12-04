// ignore_for_file: avoid_print
// TD(lambda) self-play training of the evaluation net (lib/domain/game/net.dart) on our exact rules.
//
//   dart run tool/td_train.dart <out.bin> <games> [--hidden=128] [--lr=0.05] [--lambda=0.7] [--workers=3]
//
// Resumes from <out.bin> if it exists. Workers play 1-ply greedy games with a weights snapshot and
// send the after-states back; the main isolate computes lambda-returns with the current net and does SGD.
// Saves <out.bin> and appends a line to <out.bin>.log every few minutes. Fair random dice.
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/game/net.dart';

const int gamesPerBatch = 16;

class Traj {
  final Int32List idx;
  final Float32List val;
  final Int32List start; // start[k]..start[k+1] = inputs of state k
  final int outcome; // from the last mover's side
  Traj(this.idx, this.val, this.start, this.outcome);
  int get length => start.length - 1;
}

Traj playGame(NetEval ev, Random r) {
  var s = BoardState.initial();
  var p = r.nextBool() ? white : black;
  final idx = <int>[], val = <double>[], start = <int>[0];
  final x = NetInput();
  for (var t = 0; t < 4000; t++) {
    final d1 = r.nextInt(6) + 1, d2 = r.nextInt(6) + 1;
    final turns = allTurnsFromDice(s, p, diceList(d1, d2));
    var best = turns.first;
    if (turns.length > 1) {
      var bv = double.negativeInfinity;
      for (final o in turns) {
        final v = ev.turnValue(o, p);
        if (v > bv) {
          bv = v;
          best = o;
        }
      }
    }
    s = best.state;
    if (best.result != null) {
      return Traj(Int32List.fromList(idx), Float32List.fromList(val), Int32List.fromList(start),
          outcomeIndex(best.result!, p));
    }
    encode(s, p, x);
    for (var k = 0; k < x.n; k++) {
      idx.add(x.idx[k]);
      val.add(x.val[k]);
    }
    start.add(idx.length);
    p = 1 - p;
  }
  throw StateError('game too long');
}

void worker(SendPort toMain) {
  final inbox = ReceivePort();
  toMain.send(inbox.sendPort);
  final r = Random();
  inbox.listen((msg) {
    final net = Net.fromBytes(
        ByteData.sublistView((msg as TransferableTypedData).materialize().asUint8List()));
    final ev = NetEval(net);
    toMain.send([
      inbox.sendPort,
      [for (var g = 0; g < gamesPerBatch; g++) playGame(ev, r)]
    ]);
  });
}

int flip(int c) => c < 3 ? c + 3 : c - 3;

Future<void> main(List<String> args) async {
  final out = args[0];
  final total = int.parse(args[1]);
  String opt(String k, String d) =>
      args.firstWhere((a) => a.startsWith('--$k='), orElse: () => '--$k=$d').split('=')[1];
  final hidden = int.parse(opt('hidden', '128'));
  final lr = double.parse(opt('lr', '0.05'));
  final lambda = double.parse(opt('lambda', '0.7'));
  final nWorkers = int.parse(opt('workers', '3'));

  final f = File(out);
  final net = f.existsSync()
      ? Net.fromBytes(ByteData.sublistView(f.readAsBytesSync()))
      : Net.random(hidden, Random(7));
  final log = File('$out.log');
  var games = 0;
  if (log.existsSync()) {
    final last = log.readAsLinesSync().where((l) => l.startsWith('games ')).lastOrNull;
    if (last != null) games = int.parse(last.split(' ')[1]);
  }
  print('start: hidden ${net.hidden}, games so far $games, lr $lr, lambda $lambda');

  final fromWorkers = ReceivePort();
  final ports = <SendPort>[];
  for (var i = 0; i < nWorkers; i++) {
    await Isolate.spawn(worker, fromWorkers.sendPort);
  }

  TransferableTypedData snap() => TransferableTypedData.fromList([net.toBytes()]);

  final h = Float64List(net.hidden), probs = Float64List(netOutputs), dh = Float64List(net.hidden);
  final x = NetInput();
  final sw = Stopwatch()..start();
  var lastSave = 0, plies = 0, errSum = 0.0, errN = 0;
  final outcomes = List<int>.filled(6, 0);

  void loadState(Traj t, int k) {
    x.n = 0;
    for (var i = t.start[k]; i < t.start[k + 1]; i++) {
      x.idx[x.n] = t.idx[i];
      x.val[x.n] = t.val[i];
      x.n++;
    }
  }

  void train(Traj t) {
    final n = t.length;
    // State k was made by the player whose last state is n-1 if (n-1-k) is even.
    final vals = List<Float64List>.generate(n, (_) => Float64List(netOutputs));
    for (var k = 0; k < n; k++) {
      loadState(t, k);
      net.forward(x, h, vals[k]);
    }
    // Targets, backwards. The winning move itself is not a stored state; the last stored state
    // (made by the loser) gets the exact result.
    final target = Float64List(netOutputs);
    final next = Float64List(netOutputs);
    final lastOutcome = flip(t.outcome); // from the side that made state n-1
    for (var k = n - 1; k >= 0; k--) {
      if (k == n - 1) {
        for (var c = 0; c < netOutputs; c++) {
          target[c] = c == lastOutcome ? 1 : 0;
        }
      } else {
        // target_k = (1-l) * flip(V_{k+1}) + l * flip(target_{k+1})
        for (var c = 0; c < netOutputs; c++) {
          next[c] = target[c];
        }
        for (var c = 0; c < netOutputs; c++) {
          target[c] = (1 - lambda) * vals[k + 1][flip(c)] + lambda * next[flip(c)];
        }
      }
      loadState(t, k);
      net.forward(x, h, probs);
      // Softmax + cross-entropy: dz = p - target.
      for (var j = 0; j < net.hidden; j++) {
        dh[j] = 0;
      }
      for (var c = 0; c < netOutputs; c++) {
        final dz = probs[c] - target[c];
        errSum += dz.abs();
        net.b2[c] -= lr * dz;
        for (var j = 0; j < net.hidden; j++) {
          dh[j] += net.w2[j * netOutputs + c] * dz;
          net.w2[j * netOutputs + c] -= lr * dz * h[j];
        }
      }
      errN++;
      for (var j = 0; j < net.hidden; j++) {
        dh[j] *= 1 - h[j] * h[j];
        net.b1[j] -= lr * dh[j];
      }
      for (var i = 0; i < x.n; i++) {
        final o = x.idx[i] * net.hidden;
        final v = lr * x.val[i];
        for (var j = 0; j < net.hidden; j++) {
          net.w1[o + j] -= v * dh[j];
        }
      }
    }
  }

  void save() {
    f.writeAsBytesSync(net.toBytes());
    final line = 'games $games plies/game ${(plies / gamesPerBatch).toStringAsFixed(0)}'
        ' err ${(errSum / max(1, errN)).toStringAsFixed(4)} lr $lr'
        ' outcomes ${outcomes.join(',')} t ${sw.elapsed.inMinutes}m';
    log.writeAsStringSync('$line\n', mode: FileMode.append);
    print(line);
    errSum = 0;
    errN = 0;
    outcomes.fillRange(0, 6, 0);
  }

  var stop = false;
  await for (final msg in fromWorkers) {
    if (msg is SendPort) {
      ports.add(msg);
      msg.send(snap());
      continue;
    }
    plies = 0;
    final reply = msg as List<Object?>;
    for (final t in reply[1]! as List<Object?>) {
      t as Traj;
      train(t);
      plies += t.length;
      outcomes[t.outcome]++;
      games++;
    }
    if (games >= total) stop = true;
    if (sw.elapsed.inSeconds - lastSave >= 300 || stop) {
      lastSave = sw.elapsed.inSeconds;
      save();
    }
    if (stop) break;
    // Send a fresh snapshot to the worker that just finished (round robin is close enough).
    (reply[0]! as SendPort).send(snap());
  }
  fromWorkers.close();
  exit(0);
}
