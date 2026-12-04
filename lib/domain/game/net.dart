// شبكة عصبية صغيرة بتقيّم الوضع (تدريب TD باللعب ضد حالها، tool/td_train.dart).
//
// الدخل: الوضع بعد دور [me]، والخصم عليه الدور. الخرج: احتمالات 6 نتايج لـ [me]:
// ربح 1، ربح مارس 2، ربح خشب 5، خسارة 1، خسارة مارس 2، خسارة خشب 5.

import 'dart:math';
import 'dart:typed_data';

import 'package:mahbousa/domain/game/engine.dart';

const int netInputs = 2 * (24 * 5 + 4);
const int netOutputs = 6;
const List<double> outcomePoints = <double>[1, 2, 5, -1, -2, -5];

/// الدخل كقائمة متفرقة: [idx] و[val] (أول [n] بس مستعملين).
class NetInput {
  final Int32List idx = Int32List(netInputs);
  final Float64List val = Float64List(netInputs);
  int n = 0;

  void _add(int i, double v) {
    idx[n] = i;
    val[n] = v;
    n++;
  }
}

/// ترميز الوضع من جهة [me]. كل لاعب بخاناته النسبية (0 = أعمق خانة ببيته).
void encode(BoardState s, int me, NetInput out) {
  out.n = 0;
  for (var side = 0; side < 2; side++) {
    final p = side == 0 ? me : 1 - me;
    final base = side * (24 * 5 + 4);
    for (var a = 0; a < 24; a++) {
      final o = base + relOf(p, a) * 5;
      if (s.tc[a] == p) {
        final c = s.cnt[a];
        out._add(o, 1);
        if (c >= 2) out._add(o + 1, 1);
        if (c >= 3) out._add(o + 2, 1);
        if (c > 3) out._add(o + 3, (c - 3) / 4);
      }
      if (s.pin[a] == p) out._add(o + 4, 1);
    }
    final e = base + 24 * 5;
    if (s.off[p] > 0) out._add(e, 1);
    if (s.off[p] > 0) out._add(e + 1, s.off[p] / 15);
    if (s.allHome(p)) out._add(e + 2, 1);
    out._add(e + 3, s.pips(p) / 167);
  }
}

/// أوزان الشبكة: دخل -> [hidden] (tanh) -> 6 (softmax).
class Net {
  final int hidden;
  final Float64List w1; // [netInputs * hidden]
  final Float64List b1;
  final Float64List w2; // [hidden * netOutputs]
  final Float64List b2;

  Net._(this.hidden, this.w1, this.b1, this.w2, this.b2);

  factory Net.random(int hidden, Random r) {
    final n = Net._(hidden, Float64List(netInputs * hidden), Float64List(hidden),
        Float64List(hidden * netOutputs), Float64List(netOutputs));
    for (var i = 0; i < n.w1.length; i++) {
      n.w1[i] = (r.nextDouble() * 2 - 1) * 0.15;
    }
    for (var i = 0; i < n.w2.length; i++) {
      n.w2[i] = (r.nextDouble() * 2 - 1) * 0.15;
    }
    return n;
  }

  /// من float32 مرصوصة: hidden ثم w1, b1, w2, b2.
  factory Net.fromBytes(ByteData d) {
    final hidden = d.getInt32(0, Endian.little);
    var o = 4;
    Float64List read(int len) {
      final l = Float64List(len);
      for (var i = 0; i < len; i++, o += 4) {
        l[i] = d.getFloat32(o, Endian.little);
      }
      return l;
    }

    return Net._(hidden, read(netInputs * hidden), read(hidden), read(hidden * netOutputs),
        read(netOutputs));
  }

  Uint8List toBytes() {
    final all = [w1, b1, w2, b2];
    final d = ByteData(4 + 4 * all.fold<int>(0, (t, l) => t + l.length));
    d.setInt32(0, hidden, Endian.little);
    var o = 4;
    for (final l in all) {
      for (final v in l) {
        d.setFloat32(o, v, Endian.little);
        o += 4;
      }
    }
    return d.buffer.asUint8List();
  }

  /// بيحسب الطبقة المخفية بـ [h] والاحتمالات بـ [probs].
  void forward(NetInput x, Float64List h, Float64List probs) {
    for (var j = 0; j < hidden; j++) {
      h[j] = b1[j];
    }
    for (var k = 0; k < x.n; k++) {
      final o = x.idx[k] * hidden;
      final v = x.val[k];
      for (var j = 0; j < hidden; j++) {
        h[j] += w1[o + j] * v;
      }
    }
    for (var j = 0; j < hidden; j++) {
      final z = h[j];
      h[j] = z > 15 ? 1.0 : (z < -15 ? -1.0 : _tanh(z));
    }
    var mx = double.negativeInfinity;
    for (var c = 0; c < netOutputs; c++) {
      var z = b2[c];
      for (var j = 0; j < hidden; j++) {
        z += h[j] * w2[j * netOutputs + c];
      }
      probs[c] = z;
      if (z > mx) mx = z;
    }
    var sum = 0.0;
    for (var c = 0; c < netOutputs; c++) {
      probs[c] = exp(probs[c] - mx);
      sum += probs[c];
    }
    for (var c = 0; c < netOutputs; c++) {
      probs[c] /= sum;
    }
  }
}

double _tanh(double z) {
  final e = exp(2 * z);
  return (e - 1) / (e + 1);
}

double equityOf(Float64List probs) {
  var e = 0.0;
  for (var c = 0; c < netOutputs; c++) {
    e += probs[c] * outcomePoints[c];
  }
  return e;
}

/// نتيجة منتهية من جهة [me] كرقم خرج (0..5).
int outcomeIndex(GameResult r, int me) {
  final k = switch (r.kind) {
    WinKind.normal => 0,
    WinKind.mars => 1,
    WinKind.khashab => 2,
  };
  return r.winner == me ? k : k + 3;
}

/// بيقيّم الأدوار بالشبكة (نظرة وحدة). أدوات مشتركة للعب والتدريب.
class NetEval {
  final Net net;
  final NetInput _x = NetInput();
  late final Float64List _h = Float64List(net.hidden);
  final Float64List probs = Float64List(netOutputs);

  NetEval(this.net);

  /// قيمة الوضع بالنقاط لـ [me] بعد ما لعب (الخصم عليه الدور).
  double equity(BoardState s, int me) {
    encode(s, me, _x);
    net.forward(_x, _h, probs);
    return equityOf(probs);
  }

  double turnValue(TurnOption t, int me) {
    final r = t.result;
    if (r != null) return outcomePoints[outcomeIndex(r, me)];
    return equity(t.state, me);
  }
}
