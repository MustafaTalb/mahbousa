// قوانين المحبوسة.
//
// الخانات من 0 لـ 23.
// الأبيض بيبدأ بـ 15 حجر على الخانة 23 وبيمشي نحو 0 (بيته 0..5).
// الأسود بيبدأ بـ 15 حجر على الخانة 0 وبيمشي نحو 23 (بيته 18..23).
// ما في ضرب: النزول على حجر وحيد للخصم بيحبسه.
// خشب: حبس آخر حجر للخصم على خانة بدايته = ربح فوري بـ 5 نقاط.
// مارس: الشيل كله قبل ما يشيل الخصم ولا حجر = نقطتين. غير هيك نقطة.

import 'dart:math';

const int white = 0;
const int black = 1;
const int none = -1;

/// هدف الحركة لما يكون شيل (برّا اللوح).
const int bearOff = -1;

/// موقع الخانة بالنسبة للاعب: 0 = أعمق خانة ببيته، 23 = خانة بدايته.
int relOf(int p, int a) => p == white ? a : 23 - a;

/// عكس relOf.
int absOf(int p, int r) => p == white ? r : 23 - r;

/// خانة البداية (الأم) للاعب.
int motherPoint(int p) => absOf(p, 23);

enum WinKind { normal, mars, khashab }

class GameResult {
  final int winner;
  final WinKind kind;

  const GameResult(this.winner, this.kind);

  int get points => switch (kind) {
        WinKind.khashab => 5,
        WinKind.mars => 2,
        WinKind.normal => 1,
      };
}

class Move {
  final int from;

  /// خانة الوصول، أو [bearOff] للشيل.
  final int to;
  final int die;

  const Move(this.from, this.to, this.die);

  List<int> toJson() => <int>[from, to, die];

  factory Move.fromJson(List<dynamic> j) => Move(j[0] as int, j[1] as int, j[2] as int);
}

class Applied {
  final BoardState state;
  final GameResult? result;

  const Applied(this.state, this.result);
}

class BoardState {
  /// لون الحجار اللي فوق بكل خانة، أو [none].
  final List<int> tc;

  /// عدد الحجار اللي فوق.
  final List<int> cnt;

  /// لون الحجر المحبوس تحتهم، أو [none].
  final List<int> pin;

  /// عدد الحجار المشالة لكل لاعب.
  final List<int> off;

  BoardState._(this.tc, this.cnt, this.pin, this.off);

  factory BoardState.empty() => BoardState._(
        List<int>.filled(24, none),
        List<int>.filled(24, 0),
        List<int>.filled(24, none),
        <int>[0, 0],
      );

  factory BoardState.initial() {
    final s = BoardState.empty();
    s.tc[23] = white;
    s.cnt[23] = 15;
    s.tc[0] = black;
    s.cnt[0] = 15;
    return s;
  }

  BoardState copy() => BoardState._(
        List<int>.of(tc),
        List<int>.of(cnt),
        List<int>.of(pin),
        List<int>.of(off),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'tc': tc,
        'cnt': cnt,
        'pin': pin,
        'off': off,
      };

  factory BoardState.fromJson(Map<String, dynamic> j) {
    List<int> ints(String k, int n) {
      final l = (j[k] as List<dynamic>).cast<int>();
      if (l.length != n) throw FormatException('bad $k');
      return List<int>.of(l);
    }

    final s = BoardState._(ints('tc', 24), ints('cnt', 24), ints('pin', 24), ints('off', 2));
    if (s.total(white) != 15 || s.total(black) != 15) {
      throw const FormatException('bad checker count');
    }
    return s;
  }

  String get key => '${tc.join(',')}|${cnt.join(',')}|${pin.join(',')}|${off.join(',')}';

  /// كل حجار اللاعب (فوق + محبوسة + مشالة). لازم تكون 15 دايمًا.
  int total(int p) {
    var t = off[p];
    for (var a = 0; a < 24; a++) {
      if (tc[a] == p) t += cnt[a];
      if (pin[a] == p) t += 1;
    }
    return t;
  }

  /// المسافة الباقية لحتى يشيل اللاعب كل حجاره.
  int pips(int p) {
    var t = 0;
    for (var a = 0; a < 24; a++) {
      if (tc[a] == p) t += cnt[a] * (relOf(p, a) + 1);
      if (pin[a] == p) t += relOf(p, a) + 1;
    }
    return t;
  }

  bool canLand(int p, int t) {
    final c = tc[t];
    if (c == none || c == p) return true;
    // حجر وحيد للخصم وما تحته حدا محبوس -> منحبسه.
    return cnt[t] == 1 && pin[t] == none;
  }

  bool allHome(int p) {
    for (var a = 0; a < 24; a++) {
      if (relOf(p, a) >= 6 && (tc[a] == p || pin[a] == p)) return false;
    }
    return true;
  }

  bool ownAbove(int p, int r) {
    for (var rr = r + 1; rr < 6; rr++) {
      final a = absOf(p, rr);
      if (tc[a] == p || pin[a] == p) return true;
    }
    return false;
  }

  /// خانة الوصول لحجر من [a] بزهر [d]: رقم خانة، أو [bearOff]، أو null إذا ممنوع.
  int? target(int p, int a, int d) {
    if (tc[a] != p) return null;
    final r = relOf(p, a);
    final nr = r - d;
    if (nr >= 0) {
      final t = absOf(p, nr);
      return canLand(p, t) ? t : null;
    }
    if (!allHome(p)) return null;
    if (nr == -1) return bearOff;
    if (ownAbove(p, r)) return null;
    return bearOff;
  }

  List<Move> movesForDie(int p, int d) {
    final res = <Move>[];
    for (var a = 0; a < 24; a++) {
      if (tc[a] == p) {
        final t = target(p, a, d);
        if (t != null) res.add(Move(a, t, d));
      }
    }
    return res;
  }

  Applied applyMove(int p, Move m) {
    final n = copy();
    final a = m.from;
    n.cnt[a] -= 1;
    if (n.cnt[a] == 0) {
      if (n.pin[a] != none) {
        // الحجر المحبوس بيتحرر.
        n.tc[a] = n.pin[a];
        n.cnt[a] = 1;
        n.pin[a] = none;
      } else {
        n.tc[a] = none;
      }
    }
    var khashab = false;
    final t = m.to;
    if (t == bearOff) {
      n.off[p] += 1;
    } else {
      final c = n.tc[t];
      if (c == none) {
        n.tc[t] = p;
        n.cnt[t] = 1;
      } else if (c == p) {
        n.cnt[t] += 1;
      } else {
        n.pin[t] = c;
        n.tc[t] = p;
        n.cnt[t] = 1;
        if (t == motherPoint(c)) khashab = true;
      }
    }
    if (khashab) return Applied(n, GameResult(p, WinKind.khashab));
    if (n.off[p] == 15) {
      final q = 1 - p;
      return Applied(n, GameResult(p, n.off[q] == 0 ? WinKind.mars : WinKind.normal));
    }
    return Applied(n, null);
  }
}

List<int> diceList(int d1, int d2) => d1 == d2 ? <int>[d1, d1, d1, d1] : <int>[d1, d2];

String _remKey(List<int> rem) {
  final c = List<int>.of(rem)..sort();
  return c.join();
}

class TurnOption {
  final List<Move> moves;
  final BoardState state;
  final GameResult? result;

  const TurnOption(this.moves, this.state, this.result);
}

/// كل الأدوار الممكنة (بدون تكرار بنفس النتيجة) مع قاعدة "العب أكتر زهر ممكن"
/// و"إذا بتقدر تلعب زهر واحد بس، لازم الأكبر".
List<TurnOption> allTurns(BoardState s, int p, int d1, int d2) =>
    allTurnsFromDice(s, p, diceList(d1, d2));

List<TurnOption> allTurnsFromDice(BoardState s, int p, List<int> dice) {
  final results = <String, TurnOption>{};
  final visited = <String>{};

  void rec(BoardState st, List<int> rem, List<Move> path) {
    final k = '${st.key}#${_remKey(rem)}';
    if (!visited.add(k)) return;
    var moved = false;
    final distinct = rem.toSet().toList()..sort();
    for (final d in distinct) {
      for (final m in st.movesForDie(p, d)) {
        moved = true;
        final ap = st.applyMove(p, m);
        final r2 = List<int>.of(rem)..remove(d);
        final np = <Move>[...path, m];
        if (ap.result != null) {
          results.putIfAbsent('W${ap.state.key}', () => TurnOption(np, ap.state, ap.result));
        } else {
          rec(ap.state, r2, np);
        }
      }
    }
    if (!moved) {
      results.putIfAbsent(st.key, () => TurnOption(path, st, null));
    }
  }

  rec(s, List<int>.of(dice), <Move>[]);

  final all = results.values.toList();
  final wins = all.where((t) => t.result != null).toList();
  var normal = all.where((t) => t.result == null).toList();
  if (normal.isNotEmpty) {
    var maxLen = 0;
    for (final t in normal) {
      if (t.moves.length > maxLen) maxLen = t.moves.length;
    }
    normal = normal.where((t) => t.moves.length == maxLen).toList();
    if (maxLen == 1 && dice.length == 2 && dice[0] != dice[1]) {
      final big = max(dice[0], dice[1]);
      final bigs = normal.where((t) => t.moves.first.die == big).toList();
      if (bigs.isNotEmpty) normal = bigs;
    }
  }
  return <TurnOption>[...wins, ...normal];
}

/// أكبر عدد زهر ممكن ينلعب من هالوضع.
int bestLen(BoardState s, int p, List<int> rem, [Map<String, int>? memo]) {
  if (rem.isEmpty) return 0;
  final mm = memo ?? <String, int>{};
  final k = '${s.key}#${_remKey(rem)}';
  final cached = mm[k];
  if (cached != null) return cached;
  var best = 0;
  for (final d in rem.toSet()) {
    for (final m in s.movesForDie(p, d)) {
      final ap = s.applyMove(p, m);
      if (ap.result != null) {
        best = rem.length;
      } else {
        final r2 = List<int>.of(rem)..remove(d);
        final v = 1 + bestLen(ap.state, p, r2, mm);
        if (v > best) best = v;
      }
      if (best == rem.length) {
        mm[k] = best;
        return best;
      }
    }
  }
  mm[k] = best;
  return best;
}

/// بتحدد النقلات المسموحة للاعب خطوة بخطوة (للعب باليد).
class TurnRules {
  final int player;
  final List<int> dice;
  late final int maxLen;
  int? forceBig;

  /// [dice] بدل الرمية العادية (مثلًا جوز بـ 3 نقلات بس بلعنة الحصة).
  TurnRules(BoardState s, this.player, int d1, int d2, {List<int>? dice})
      : dice = dice ?? diceList(d1, d2) {
    maxLen = bestLen(s, player, this.dice);
    if (maxLen == 1 && d1 != d2) {
      final big = max(d1, d2);
      if (s.movesForDie(player, big).isNotEmpty) forceBig = big;
    }
  }

  List<Move> allowed(BoardState s, List<int> rem, int used) {
    final need = maxLen - used;
    final out = <Move>[];
    if (need <= 0) return out;
    final memo = <String, int>{};
    for (final d in rem.toSet()) {
      if (forceBig != null && d != forceBig) continue;
      for (final m in s.movesForDie(player, d)) {
        final ap = s.applyMove(player, m);
        var ok = ap.result != null;
        if (!ok) {
          final r2 = List<int>.of(rem)..remove(d);
          ok = 1 + bestLen(ap.state, player, r2, memo) >= need;
        }
        if (ok) out.add(m);
      }
    }
    return out;
  }
}
