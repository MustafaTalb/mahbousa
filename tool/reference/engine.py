"""Reference engine for Mahbousa (Plakoto-style backgammon), mirrors the Dart code.

Board: absolute points 0..23.
White (0) starts with 15 on point 23 and moves toward 0 (home 0..5).
Black (1) starts with 15 on point 0 and moves toward 23 (home 18..23).
No hitting: landing on a lone opponent checker pins it.
Khashab: pinning the opponent's last checker on its start point -> instant win, 5 points.
Mars: winner bears off all 15 while loser has borne off none -> 2 points. Else 1.
"""
import random

WHITE, BLACK = 0, 1
NONE = -1


def rel(p, a):
    return a if p == WHITE else 23 - a


def absp(p, r):
    return r if p == WHITE else 23 - r


class State:
    __slots__ = ("tc", "cnt", "pin", "off")

    def __init__(self):
        self.tc = [NONE] * 24
        self.cnt = [0] * 24
        self.pin = [NONE] * 24
        self.off = [0, 0]

    @staticmethod
    def initial():
        s = State()
        s.tc[23] = WHITE
        s.cnt[23] = 15
        s.tc[0] = BLACK
        s.cnt[0] = 15
        return s

    def copy(self):
        n = State()
        n.tc = self.tc[:]
        n.cnt = self.cnt[:]
        n.pin = self.pin[:]
        n.off = self.off[:]
        return n

    def key(self):
        return (tuple(self.tc), tuple(self.cnt), tuple(self.pin), tuple(self.off))

    def total(self, p):
        t = self.off[p]
        for a in range(24):
            if self.tc[a] == p:
                t += self.cnt[a]
            if self.pin[a] == p:
                t += 1
        return t

    def pips(self, p):
        t = 0
        for a in range(24):
            if self.tc[a] == p:
                t += self.cnt[a] * (rel(p, a) + 1)
            if self.pin[a] == p:
                t += rel(p, a) + 1
        return t


def can_land(s, p, t):
    c = s.tc[t]
    if c == NONE or c == p:
        return True
    return s.cnt[t] == 1 and s.pin[t] == NONE


def all_home(s, p):
    for a in range(24):
        if rel(p, a) >= 6 and (s.tc[a] == p or s.pin[a] == p):
            return False
    return True


def own_above(s, p, r):
    for rr in range(r + 1, 6):
        a = absp(p, rr)
        if s.tc[a] == p or s.pin[a] == p:
            return True
    return False


def target(s, p, a, d):
    """Target abs point, -1 for bear off, None if illegal."""
    if s.tc[a] != p:
        return None
    r = rel(p, a)
    nr = r - d
    if nr >= 0:
        t = absp(p, nr)
        return t if can_land(s, p, t) else None
    if not all_home(s, p):
        return None
    if nr == -1:
        return -1
    if own_above(s, p, r):
        return None
    return -1


def apply(s, p, a, t):
    """Returns (new_state, result) where result is None or (kind, points)."""
    n = s.copy()
    n.cnt[a] -= 1
    if n.cnt[a] == 0:
        if n.pin[a] != NONE:
            n.tc[a] = n.pin[a]
            n.cnt[a] = 1
            n.pin[a] = NONE
        else:
            n.tc[a] = NONE
    khashab = False
    if t == -1:
        n.off[p] += 1
    else:
        c = n.tc[t]
        if c == NONE:
            n.tc[t] = p
            n.cnt[t] = 1
        elif c == p:
            n.cnt[t] += 1
        else:
            n.pin[t] = c
            n.tc[t] = p
            n.cnt[t] = 1
            if t == absp(c, 23):
                khashab = True
    if khashab:
        return n, ("khashab", 5)
    if n.off[p] == 15:
        q = 1 - p
        return n, (("mars", 2) if n.off[q] == 0 else ("normal", 1))
    return n, None


def moves_for_die(s, p, d):
    res = []
    for a in range(24):
        if s.tc[a] == p:
            t = target(s, p, a, d)
            if t is not None:
                res.append((a, t))
    return res


def dice_list(d1, d2):
    return [d1] * 4 if d1 == d2 else [d1, d2]


def all_turns(s, p, d1, d2):
    """List of (path, final_state, result). Applies max-dice and larger-die rules."""
    dice = dice_list(d1, d2)
    results = {}
    visited = set()

    def rec(st, rem, path):
        k = (st.key(), tuple(sorted(rem)))
        if k in visited:
            return
        visited.add(k)
        moved = False
        for d in sorted(set(rem)):
            for (a, t) in moves_for_die(st, p, d):
                moved = True
                n, res = apply(st, p, a, t)
                r2 = list(rem)
                r2.remove(d)
                m = (a, t, d)
                if res is not None:
                    wk = ("W",) + n.key()
                    if wk not in results:
                        results[wk] = (path + [m], n, res)
                else:
                    rec(n, r2, path + [m])
        if not moved:
            fk = st.key()
            if fk not in results:
                results[fk] = (path, st, None)

    rec(s, dice, [])
    turns = list(results.values())
    normal = [t for t in turns if t[2] is None]
    wins = [t for t in turns if t[2] is not None]
    if normal:
        max_len = max(len(t[0]) for t in normal)
        normal = [t for t in normal if len(t[0]) == max_len]
        if max_len == 1 and d1 != d2:
            big = max(d1, d2)
            bigs = [t for t in normal if t[0][0][2] == big]
            if bigs:
                normal = bigs
    return wins + normal


# ---------- incremental legality for human play ----------

def best_len(s, p, rem, memo=None):
    if memo is None:
        memo = {}
    if not rem:
        return 0
    k = (s.key(), tuple(sorted(rem)))
    if k in memo:
        return memo[k]
    best = 0
    for d in set(rem):
        for (a, t) in moves_for_die(s, p, d):
            n, res = apply(s, p, a, t)
            if res is not None:
                best = len(rem)
            else:
                r2 = list(rem)
                r2.remove(d)
                best = max(best, 1 + best_len(n, p, r2, memo))
            if best == len(rem):
                memo[k] = best
                return best
    memo[k] = best
    return best


class TurnRules:
    def __init__(self, s, p, d1, d2):
        self.p = p
        self.dice = dice_list(d1, d2)
        self.max_len = best_len(s, p, self.dice)
        self.force_big = None
        if self.max_len == 1 and d1 != d2:
            big = max(d1, d2)
            if moves_for_die(s, p, big):
                self.force_big = big

    def allowed(self, s, rem, used):
        need = self.max_len - used
        out = []
        if need <= 0:
            return out
        for d in sorted(set(rem)):
            if self.force_big is not None and d != self.force_big:
                continue
            for (a, t) in moves_for_die(s, self.p, d):
                n, res = apply(s, self.p, a, t)
                ok = res is not None
                if not ok:
                    r2 = list(rem)
                    r2.remove(d)
                    ok = 1 + best_len(n, self.p, r2) >= need
                if ok:
                    out.append((a, t, d))
        return out


# ---------- AI ----------

ROLLS = [(a, b) for a in range(1, 7) for b in range(a, 7)]


def reach_sets(s, q):
    src = [a for a in range(24) if s.tc[a] == q]
    out = []
    for (d1, d2) in ROLLS:
        reach = set()
        if d1 == d2:
            for a in src:
                cur = a
                for _ in range(4):
                    r = rel(q, cur) - d1
                    if r < 0:
                        break
                    t = absp(q, r)
                    if not can_land(s, q, t):
                        break
                    reach.add(t)
                    cur = t
        else:
            for a in src:
                r = rel(q, a)
                for (x, y) in ((d1, d2), (d2, d1)):
                    r1 = r - x
                    if r1 < 0:
                        continue
                    t1 = absp(q, r1)
                    if not can_land(s, q, t1):
                        continue
                    reach.add(t1)
                    r2 = r1 - y
                    if r2 >= 0:
                        t2 = absp(q, r2)
                        if can_land(s, q, t2):
                            reach.add(t2)
        out.append((1 if d1 == d2 else 2, reach))
    return out


def evaluate(s, p):
    q = 1 - p
    score = (s.pips(q) - s.pips(p)) * 1.0
    for a in range(24):
        if s.pin[a] == q:
            score += 12 + rel(q, a) * 0.5
        elif s.pin[a] == p:
            score -= 12 + rel(p, a) * 0.5
    # blocks and primes
    is_block = [s.tc[a] == p and (s.cnt[a] >= 2 or s.pin[a] != NONE) for a in range(24)]
    score += 2.0 * sum(is_block)
    # furthest-back opponent checker in q-rel terms
    q_back = -1
    for a in range(24):
        if s.tc[a] == q or s.pin[a] == q:
            q_back = max(q_back, rel(q, a))
    a = 0
    while a < 24:
        if is_block[a]:
            b = a
            while b + 1 < 24 and is_block[b + 1]:
                b += 1
            L = b - a + 1
            if L >= 2:
                front = max(rel(q, a), rel(q, b))
                if q_back > front:
                    score += L * L * 1.0
            a = b + 1
        else:
            a += 1
    my_mother = absp(p, 23)
    for a in range(24):
        if s.tc[a] == p and a != my_mother and s.cnt[a] > 3:
            score -= (s.cnt[a] - 3) * 1.0
    # blots
    reach = reach_sets(s, q)
    for a in range(24):
        if s.tc[a] == p and s.cnt[a] == 1 and s.pin[a] == NONE:
            w = 0
            for (wt, rs) in reach:
                if a in rs:
                    w += wt
            prob = w / 36.0
            if a == my_mother:
                score -= 20 + prob * 400
            else:
                score -= prob * (10 + rel(p, a) * 0.6)
    q_mother = absp(q, 23)
    if s.tc[q_mother] == q and s.cnt[q_mother] == 1 and s.pin[q_mother] == NONE:
        score += 10
    return score


def choose(s, p, d1, d2, level="hard", rng=random):
    turns = all_turns(s, p, d1, d2)
    best = None
    best_score = None
    for (path, st, res) in turns:
        if res is not None:
            sc = 100000 + res[1]
        else:
            sc = evaluate(st, p)
            if level == "easy":
                sc += rng.uniform(-35, 35)
        if best_score is None or sc > best_score:
            best_score = sc
            best = (path, st, res)
    return best
