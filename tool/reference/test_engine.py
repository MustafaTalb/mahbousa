import random, time, collections
from engine import *


def check(s):
    assert s.total(0) == 15 and s.total(1) == 15, (s.total(0), s.total(1))
    for a in range(24):
        if s.pin[a] != NONE:
            assert s.tc[a] == 1 - s.pin[a] and s.cnt[a] >= 1
        if s.tc[a] == NONE:
            assert s.cnt[a] == 0 and s.pin[a] == NONE
        else:
            assert s.cnt[a] >= 1


def play_game(pl, rng, max_turns=2000):
    s = State.initial()
    # opening
    while True:
        a, b = rng.randint(1, 6), rng.randint(1, 6)
        if a != b:
            break
    p = 0 if a > b else 1
    d1, d2 = a, b
    turns = 0
    passes = 0
    while turns < max_turns:
        turns += 1
        path, st, res = pl[p](s, p, d1, d2, rng)
        check(st)
        passes = passes + 1 if not path else 0
        s = st
        if res is not None:
            return p, res, turns
        p = 1 - p
        d1, d2 = rng.randint(1, 6), rng.randint(1, 6)
    return None, None, turns


def rand_player(s, p, d1, d2, rng):
    t = all_turns(s, p, d1, d2)
    return rng.choice(t)


def human_like(s, p, d1, d2, rng):
    """Random play through TurnRules (the UI path); verify final state is in all_turns."""
    rules = TurnRules(s, p, d1, d2)
    rem = list(rules.dice)
    used = 0
    cur = s
    path = []
    res = None
    while True:
        al = rules.allowed(cur, rem, used)
        if not al:
            break
        a, t, d = rng.choice(al)
        cur, res = apply(cur, p, a, t)
        rem.remove(d)
        used += 1
        path.append((a, t, d))
        if res is not None:
            break
    turns = all_turns(s, p, d1, d2)
    keys = set(x[1].key() for x in turns)
    assert cur.key() in keys, "UI path reached a state not allowed by all_turns"
    if res is None:
        assert used == rules.max_len, (used, rules.max_len)
    return path, cur, res


def hard(s, p, d1, d2, rng):
    return choose(s, p, d1, d2, "hard", rng)


def easy(s, p, d1, d2, rng):
    return choose(s, p, d1, d2, "easy", rng)


def match(n, A, B, seed):
    rng = random.Random(seed)
    wins = [0, 0]
    pts = [0, 0]
    kinds = collections.Counter()
    tl = []
    unfinished = 0
    for i in range(n):
        pl = [A, B] if i % 2 == 0 else [B, A]
        w, res, turns = play_game(pl, rng)
        if w is None:
            unfinished += 1
            continue
        who = w if i % 2 == 0 else 1 - w  # 0 means A
        wins[who] += 1
        pts[who] += res[1]
        kinds[res[0]] += 1
        tl.append(turns)
    return wins, pts, kinds, sum(tl) / max(1, len(tl)), unfinished


if __name__ == "__main__":
    # unit checks
    s = State.initial()
    # white 6-5 from start
    t = all_turns(s, 0, 6, 5)
    print("opening 6-5 turns:", len(t))
    # pin & khashab test
    s = State()
    s.tc[23] = 0; s.cnt[23] = 1          # white mother alone
    s.tc[20] = 0; s.cnt[20] = 14
    s.tc[19] = 1; s.cnt[19] = 15        # black checkers 4 away from 23
    t = all_turns(s, 1, 4, 1)
    assert any(x[2] and x[2][0] == "khashab" for x in t)
    print("khashab detection ok")
    # mars test
    s = State()
    s.tc[0] = 0; s.cnt[0] = 1; s.off[0] = 14
    s.tc[10] = 1; s.cnt[10] = 15
    t = all_turns(s, 0, 3, 2)
    assert t[0][2] == ("mars", 2), t
    s.off[1] = 1; s.cnt[10] = 14
    t = all_turns(s, 0, 3, 2)
    assert t[0][2] == ("normal", 1), t
    print("mars/normal ok")
    # bear off higher die rule
    s = State()
    s.tc[2] = 0; s.cnt[2] = 1; s.tc[4] = 0; s.cnt[4] = 1; s.off[0] = 13
    s.tc[12] = 1; s.cnt[12] = 15
    m = moves_for_die(s, 0, 6)
    assert m == [(4, -1)], m
    print("bear-off rule ok")
    # pinned release
    s = State()
    s.tc[10] = 1; s.cnt[10] = 1
    s.tc[13] = 0; s.cnt[13] = 15
    s.tc[0] = 1; s.cnt[0] = 14
    n, r = apply(s, 0, 13, 10)
    assert n.pin[10] == 1 and n.tc[10] == 0
    n2, r = apply(n, 0, 10, 7)
    assert n2.tc[10] == 1 and n2.cnt[10] == 1 and n2.pin[10] == NONE
    # can't land on a pinner sitting on my checker
    assert not can_land(n, 1, 10)
    print("pin/release ok")

    t0 = time.time()
    print("UI-path random games:", match(40, human_like, human_like, 1), round(time.time() - t0, 1), "s")
    t0 = time.time()
    print("hard vs random:", match(60, hard, rand_player, 2), round(time.time() - t0, 1), "s")
    t0 = time.time()
    print("hard vs easy:", match(60, hard, easy, 3), round(time.time() - t0, 1), "s")
