"""Original horror loops for story mode: one per room / villain, played quietly during the duel.

Same recipe as tool/make_music.py (synthesized, low-passed, long dark reverb, seamless
32 s loop), but each room has its own colour and maqam. Kept soft so they can play under a
whole duel; the final boss (شيطان العتمة) is a driving drum ostinato, a bit of action.

    python3 tool/make_story_music.py [chapter ...]     # needs numpy, scipy, ffmpeg
Writes assets/music/story_<chapter id>.ogg (ids from lib/domain/story/chapter.dart).
"""
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 32000
LOOP = 32.0
TAIL = 4.0
N = int((LOOP + TAIL) * SR)
T = np.arange(N) / SR
OUT = Path(__file__).resolve().parent.parent / "assets" / "music"


def lowpass(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, btype="low", fs=SR, output="sos"), x)


def highpass(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, btype="high", fs=SR, output="sos"), x)


def bandpass(x, lo, hi, order=2):
    return signal.sosfilt(signal.butter(order, [lo, hi], btype="band", fs=SR, output="sos"), x)


def saw(f, t):
    return 2.0 * ((t * f) % 1.0) - 1.0


def env(t, start, attack, hold, release):
    e = np.zeros_like(t)
    a = (t >= start) & (t < start + attack)
    e[a] = 0.5 - 0.5 * np.cos(np.pi * (t[a] - start) / attack)
    h = (t >= start + attack) & (t < start + attack + hold)
    e[h] = 1.0
    r0 = start + attack + hold
    r = (t >= r0) & (t < r0 + release)
    e[r] = 0.5 + 0.5 * np.cos(np.pi * (t[r] - r0) / release)
    return e


def note(root, st):
    """Frequency [st] semitones (may be fractional: quarter tones) above [root]."""
    return root * 2 ** (st / 12)


# maqam steps in semitones (1.5 = three quarter tones)
HIJAZ = [0, 1, 4, 5, 7, 8, 10, 12]
NAHAWAND = [0, 2, 3, 5, 7, 8, 11, 12]
BAYATI = [0, 1.5, 3, 5, 7, 8, 10, 12]
SABA = [0, 1.5, 3, 4, 7, 8, 10, 12]
KURD = [0, 1, 3, 5, 7, 8, 10, 12]


def add(buf, sig, t0):
    """Adds [sig] at time [t0]; what runs past the loop end wraps to its start."""
    i0 = int(t0 * SR) % int(LOOP * SR)
    end = min(len(buf), i0 + len(sig))
    buf[i0:end] += sig[: end - i0]


def drone(fs, gain=1.0, cutoff=420, breath=16.0):
    d = np.zeros(N)
    for f, g in fs:
        for det in (-0.18, 0.21):
            d += g * (np.sin(2 * np.pi * (f + det) * T) + 0.35 * saw(f + det, T))
    d = lowpass(d, cutoff, 3)
    return gain * d * (0.75 + 0.25 * np.sin(2 * np.pi * T / breath))


def pad(chords, every=8.0, cutoff=700, attack=3.0):
    p = np.zeros(N)
    for k, chord in enumerate(chords):
        e = env(T, k * every, attack, every - attack - 0.5, attack + 1.0)
        for f in chord:
            p += e * (saw(f * 0.998, T) + saw(f * 1.003, T)) * 0.5
    return lowpass(p, cutoff, 3)


def choir(chords, every=8.0):
    """Breathy 'ooh': saws through two vowel formants."""
    p = pad(chords, every, cutoff=2400, attack=3.5)
    return bandpass(p, 280, 420, 2) * 1.4 + bandpass(p, 650, 900, 2) * 0.6


def bell(f, dur=3.5, decay=1.1):
    t = np.arange(int(dur * SR)) / SR
    tone = (np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 2.5)
            + 0.15 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 5))
    return tone * np.exp(-t * decay) * np.minimum(1, t / 0.008)


def pluck(f, dur=1.6, bright=1.0):
    """Oud / music-box like pluck: decaying harmonics, the high ones die first."""
    t = np.arange(int(dur * SR)) / SR
    s = np.zeros_like(t)
    for h in range(1, 7):
        s += (0.7 ** h) * np.sin(2 * np.pi * f * h * t) * np.exp(-t * (2.0 + h * 1.5 / bright))
    return s * np.minimum(1, t / 0.004)


def drum(kind, dur=0.5):
    """doum (deep), tek (dry), tom (big, action)."""
    t = np.arange(int(dur * SR)) / SR
    rng = np.random.default_rng(len(kind))
    if kind == "doum":
        return np.sin(2 * np.pi * (90 - 35 * t / dur) * t) * np.exp(-t * 9)
    if kind == "tom":
        body = np.sin(2 * np.pi * (70 - 30 * t / dur) * t) * np.exp(-t * 6)
        hit = lowpass(rng.standard_normal(len(t)), 900) * np.exp(-t * 40) * 0.6
        return body + hit
    noise = bandpass(rng.standard_normal(len(t)), 1500, 4500)
    return noise * np.exp(-t * 45) * 0.8 + np.sin(2 * np.pi * 330 * t) * np.exp(-t * 30) * 0.3


def click(sharp=1.0):
    t = np.arange(int(0.05 * SR)) / SR
    rng = np.random.default_rng(3)
    return bandpass(rng.standard_normal(len(t)), 1800 * sharp, 5000) * np.exp(-t * 160)


def heartbeat(bpm, gain=1.0):
    h = np.zeros(N)
    beat = 60.0 / bpm
    for k in range(int(LOOP / beat)):
        for off, g in ((0.0, 1.0), (0.28, 0.7)):
            n = int(0.22 * SR)
            t = np.arange(n) / SR
            add(h, g * np.sin(2 * np.pi * (95 - 40 * t / 0.22) * t) * np.exp(-t * 18), k * beat + off)
    return lowpass(h, 300, 2) * gain


def noise_bed(lo, hi, gust=11.0, seed=7):
    rng = np.random.default_rng(seed)
    w = bandpass(rng.standard_normal(N), lo, hi, 2)
    return w * (0.5 + 0.5 * np.sin(2 * np.pi * T / gust + 1.0) ** 2)


def melody(buf, root, scale, steps, times, voice, gain=1.0, octave=0):
    for st, tt in zip(steps, times):
        if st is None:
            continue
        add(buf, gain * voice(note(root, scale[st % len(scale)] + 12 * (st // len(scale) + octave))), tt)


def finish(mix, cutoff=4000, room=0.9, wet=0.35, rms_db=-23.0, peak_db=-4.0):
    rng = np.random.default_rng(11)
    n = int(SR * 3.0)
    tt = np.arange(n) / SR
    ir = rng.standard_normal(n) * np.exp(-tt / room)
    ir = lowpass(ir, 2500)
    ir[: int(0.03 * SR)] = 0
    ir /= np.sqrt(np.sum(ir ** 2))
    w = signal.fftconvolve(mix, ir)[: len(mix)]
    mix = lowpass(mix * 0.8 + w * wet, cutoff, 4)
    mix = highpass(mix, 35, 2)
    L = int(LOOP * SR)
    F = len(mix) - L
    loop = mix[:L].copy()
    ramp = np.linspace(0, np.pi / 2, F)
    loop[:F] = mix[:F] * np.sin(ramp) + mix[L:] * np.cos(ramp)
    loop -= np.mean(loop)
    # same loudness for every room (RMS), peaks rounded off softly below the ceiling
    loop *= 10 ** (rms_db / 20) / np.sqrt(np.mean(loop ** 2))
    ceil = 10 ** (peak_db / 20)
    return np.tanh(loop / ceil) * ceil


# ---------------------------------------------------------------- rooms

def diwan():
    """الخيال: a ghost's music box in an old diwan. Nahawand on A, slow and sad."""
    A = 220.0
    box = np.zeros(N)
    steps = [7, 4, 5, 2, 3, None, 0, 1, 2, 4, 3, None, 7, 6, 4, 2]
    melody(box, A, NAHAWAND, steps, [i * 2.0 for i in range(16)], lambda f: pluck(f, 2.2, 2.5), 0.5, octave=1)
    melody(box, A, NAHAWAND, [0, 3, 5, 0], [0.0, 8.0, 16.0, 24.0], lambda f: pluck(f, 3.0, 0.6), 0.5, octave=-1)
    p = choir([(note(A, 0), note(A, 3), note(A, 7)), (note(A, 5), note(A, 8), note(A, 12)),
               (note(A, -2), note(A, 3), note(A, 7)), (note(A, 0), note(A, 3), note(A, 7))])
    mix = drone([(A / 2, 0.8), (A * 0.75, 0.3)]) * 0.18 + p * 0.12 + box * 0.30 + noise_bed(400, 1400, 9.0) * 0.03
    return finish(mix, cutoff=5000, room=1.2, wet=0.45)


def kitchen():
    """الغولة: boiling pots, a slow uneven darbuka, metal clanks. Hijaz on D, 75 bpm."""
    D = 146.83
    beat = 60 / 75
    drums = np.zeros(N)
    for bar in range(int(LOOP / (beat * 4))):
        b0 = bar * beat * 4
        for off, k, g in ((0, "doum", 1.0), (1.5, "tek", 0.5), (2, "doum", 0.7), (3, "tek", 0.6), (3.5, "tek", 0.35)):
            add(drums, g * drum(k), b0 + off * beat)
    rng = np.random.default_rng(5)
    bubbles = np.zeros(N)
    for tt in rng.uniform(0, LOOP, 140):
        f = rng.uniform(300, 700)
        t = np.arange(int(0.08 * SR)) / SR
        add(bubbles, np.sin(2 * np.pi * (f + 900 * t) * t) * np.exp(-t * 60), tt)
    clank = np.zeros(N)
    for tt, f in ((3.1, 520), (13.7, 610), (21.2, 470), (29.4, 560)):
        add(clank, bell(f, 2.0, 2.2) * 0.6, tt)
    low = np.zeros(N)
    melody(low, D / 2, HIJAZ, [0, 1, 2, 1, 0, None, 4, 3, 2, 1, 0, None, 0, 2, 1, 0],
           [i * beat * 2.5 for i in range(16)], lambda f: pluck(f, 1.8, 0.7), 0.6)
    mix = (drone([(D / 2, 0.9), (D * 0.75, 0.4)]) * 0.20 + drums * 0.35 + bubbles * 0.06
           + clank * 0.12 + low * 0.30 + noise_bed(200, 600, 7.0) * 0.04)
    return finish(mix, cutoff=4500, room=0.8)


def cellar():
    """شيخ الشموع: almost nothing, candle crackle, a far choir. Saba on C."""
    C = 130.81
    rng = np.random.default_rng(9)
    crackle = np.zeros(N)
    for tt in rng.uniform(0, LOOP, 90):
        add(crackle, click(rng.uniform(0.7, 1.4)) * rng.uniform(0.2, 1.0), tt)
    p = choir([(note(C, 0), note(C, 3), note(C, 7)), (note(C, 1.5), note(C, 4), note(C, 8)),
               (note(C, 0), note(C, 3), note(C, 10)), (note(C, -2), note(C, 1.5), note(C, 7))])
    bells = np.zeros(N)
    melody(bells, C, SABA, [3, 1, 0, 2], [4.0, 12.0, 20.0, 28.0], lambda f: bell(f, 5.0, 0.6), 0.5, octave=1)
    mix = (drone([(C / 2, 1.0), (note(C / 2, 1.5), 0.25)], cutoff=300, breath=20) * 0.30 + p * 0.16
           + crackle * 0.05 + bells * 0.16 + heartbeat(48, 0.35))
    return finish(mix, cutoff=3500, room=1.4, wet=0.5)


def roof():
    """المارد: night wind on the roof, shimmering stars, big slow booms. Hijaz on E."""
    E = 164.81
    shimmer = np.zeros(N)
    rng = np.random.default_rng(4)
    for tt in np.arange(0, LOOP, 0.5):
        st = HIJAZ[rng.integers(0, len(HIJAZ))] + 24
        add(shimmer, bell(note(E, st), 1.5, 3.0) * rng.uniform(0.2, 0.6), tt)
    booms = np.zeros(N)
    for tt in (0.0, 8.0, 16.0, 24.0):
        add(booms, drum("tom", 2.0) * 1.0, tt)
    oud = np.zeros(N)
    melody(oud, E / 2, HIJAZ, [0, 1, 2, 3, 2, 1, 0, None, 4, 3, 2, 1, 2, 1, 0, None],
           [i * 2.0 for i in range(16)], lambda f: pluck(f, 1.8, 1.0), 0.6, octave=1)
    p = pad([(note(E, 0), note(E, 4), note(E, 7)), (note(E, 1), note(E, 5), note(E, 8)),
             (note(E, 0), note(E, 4), note(E, 10)), (note(E, -2), note(E, 1), note(E, 7))])
    mix = (drone([(E / 2, 0.8), (E * 0.75, 0.4)]) * 0.18 + p * 0.12 + shimmer * 0.05 + booms * 0.30
           + oud * 0.24 + noise_bed(250, 1200, 6.0, seed=2) * 0.10)
    return finish(mix, cutoff=5000, room=1.3, wet=0.4)


def clockroom():
    """أبو الوقت: tick-tock, a pendulum bell every 4 s, uneasy pulse. Kurd on B, 60 bpm."""
    B = 123.47
    ticks = np.zeros(N)
    for k in range(int(LOOP * 2)):
        add(ticks, click(1.3 if k % 2 == 0 else 0.8) * (0.8 if k % 2 == 0 else 0.55), k * 0.5)
    pend = np.zeros(N)
    for k in range(8):
        add(pend, bell(note(B, KURD[[0, 3, 1, 4][k % 4]] + 12), 3.5, 1.0), k * 4.0)
    pulse = np.zeros(N)
    for k in range(int(LOOP)):
        add(pulse, drum("doum", 0.6) * (0.8 if k % 4 == 0 else 0.4), k * 1.0)
    p = pad([(note(B, 0), note(B, 3), note(B, 7)), (note(B, 1), note(B, 5), note(B, 8)),
             (note(B, 0), note(B, 3), note(B, 6)), (note(B, -1), note(B, 3), note(B, 7))])
    mix = drone([(B / 2, 0.8)]) * 0.18 + p * 0.12 + ticks * 0.10 + pend * 0.16 + pulse * 0.22
    return finish(mix, cutoff=4500, room=0.9)


def garden():
    """النبّاش: the night garden, someone digging. Slow shovel strikes (low thud + soil scrape)
    every two beats, dry wind, a low Kurd drone and a sparse, crooked oud line. Kurd on C#, 66 bpm."""
    R = 138.59
    beat = 60 / 66
    rng = np.random.default_rng(11)
    digs = np.zeros(N)
    n = int(LOOP / (beat * 2))
    for k in range(n):
        t0 = k * beat * 2
        add(digs, 0.9 * drum("doum", 0.7), t0)
        # الرفش بيحك بالتراب: نويز ممسوح قصير بعد الضربة
        m = int(0.35 * SR)
        scrape = bandpass(rng.standard_normal(m), 900, 3200) * np.exp(-np.linspace(0, 6, m))
        add(digs, 0.25 * scrape, t0 + 0.12)
    bass = np.zeros(N)
    melody(bass, R / 2, KURD, [0, None, 1, 0, None, 3, 1, None] * 4,
           [i * beat * 2 for i in range(32)], lambda f: pluck(f, 1.8, 0.6), 0.5)
    lead = np.zeros(N)
    melody(lead, R, KURD, [4, None, 3, None, 1, 2, None, 0], [i * 4.0 for i in range(8)],
           lambda f: pluck(f, 2.8, 1.2), 0.35, octave=1)
    wind = noise_bed(200, 1400, gust=9.0, seed=5)
    p = pad([(note(R, 0), note(R, 3), note(R, 7)), (note(R, 1), note(R, 5), note(R, 8)),
             (note(R, 0), note(R, 3), note(R, 10)), (note(R, -2), note(R, 1), note(R, 7))])
    mix = (drone([(R / 2, 0.8), (R / 4, 0.5)]) * 0.16 + p * 0.08 + digs * 0.32 + bass * 0.26
           + lead * 0.18 + wind * 0.10)
    return finish(mix, cutoff=3800, room=0.85, wet=0.35)


def locked():
    """ساحرة العناكب: heavy low strings, a dissonant cluster, a slow heart, a door creaking far away. Kurd on A."""
    A = 110.0
    p = pad([(note(A, 0), note(A, 1), note(A, 7)), (note(A, 0), note(A, 3), note(A, 8)),
             (note(A, -1), note(A, 0), note(A, 6)), (note(A, 0), note(A, 1), note(A, 7))], cutoff=600)
    creak = np.zeros(N)
    for tt in (6.0, 22.5):
        t = np.arange(int(1.8 * SR)) / SR
        f = 180 + 120 * np.sin(np.pi * t / 1.8) + 15 * np.sin(2 * np.pi * 7 * t)
        add(creak, bandpass(saw(1, np.cumsum(f) / SR), 300, 1800) * np.sin(np.pi * t / 1.8) * 0.6, tt)
    bells = np.zeros(N)
    melody(bells, A, KURD, [0, 1, 0, 6], [2.0, 10.0, 18.0, 26.0], lambda f: bell(f, 5.0, 0.5), 0.6)
    mix = (drone([(A / 2, 1.0), (note(A / 2, 1), 0.3)], cutoff=350) * 0.30 + p * 0.18 + creak * 0.07
           + bells * 0.14 + heartbeat(50, 0.5))
    return finish(mix, cutoff=3500, room=1.3, wet=0.45)


def abyss():
    """شيطان العتمة (final boss): action, but easy to play under a whole duel. 135 bpm (18 bars = 32 s).
    A darbuka maqsum groove over taiko-like toms, a pumping Hijaz bass in eighths, low staccato strings
    answering each other, brass stabs and a dark choir. The groove builds over bars 1-8, is full over 9-16,
    and bars 17-18 drop to toms and a fill that throws back into the start. Highs are kept soft (no bright
    bells, a low-passed tek) so it drives without tiring the ear."""
    D = 73.42
    beat = 60 / 135
    bars = 18
    bar = beat * 4
    drums = np.zeros(N)
    # maqsum: D T . T D . T .  (eighths)
    maqsum = [(0, "doum", 1.0), (0.5, "tek", 0.45), (1.5, "tek", 0.35), (2, "doum", 0.8), (3, "tek", 0.45)]
    for k in range(bars):
        b0 = k * bar
        full = 8 <= k < 16
        drop = k >= 16
        for off, kind, g in maqsum:
            if drop and kind == "tek":
                continue
            add(drums, g * drum(kind, 0.5), b0 + off * beat)
        # taiko: on 1 and the "and" of 3, more in the full part
        toms = [(0, 1.0), (2.5, 0.6)] + ([(1.75, 0.45), (3.5, 0.5)] if full else [])
        if drop:
            toms = [(0, 1.0), (1, 0.6), (2, 0.8), (3, 0.6)]
        for off, g in toms:
            add(drums, g * drum("tom", 0.8), b0 + off * beat)
        # light eighth shaker in the full part (low-passed: no hiss)
        if full:
            for e in range(8):
                add(drums, (0.18 if e % 2 else 0.1) * click(0.7), b0 + e * beat / 2)
    # fill into the loop start: rolling toms over the last two beats
    for e in range(8):
        add(drums, (0.35 + 0.08 * e) * drum("tom", 0.6), (bars - 1) * bar + 2 * beat + e * beat / 4)
    drums = lowpass(drums, 3800, 2)

    # pumping bass: eighths on the root with Hijaz turns, each note ducked like a sidechain
    bass = np.zeros(N)
    roots = [0, 0, 1, 0, 0, 0, 4, 1]  # one per bar
    for k in range(bars):
        if k >= 16:
            continue
        st = HIJAZ[roots[k % 8]]
        for e in range(8):
            f = note(D / 2, st + (12 if e in (3, 7) else 0))
            t = np.arange(int(beat / 2 * SR)) / SR
            tone = (saw(f, t) + 0.6 * np.sin(2 * np.pi * f * t)) * np.minimum(1, t / 0.02) * np.exp(-t * 4)
            add(bass, tone * (0.6 if k < 8 else 1.0), k * bar + e * beat / 2)
    bass = lowpass(bass, 750, 3)

    # staccato low strings: a call (bars 1-2 of each 4) and an answer a fifth up
    strings = np.zeros(N)
    call = [0, 1, 2, 1, 0, None, 3, 2]
    for k in range(bars):
        if k >= 16 or k % 2:
            continue
        up = 7 if (k // 2) % 2 else 0
        for e, stp in enumerate(call):
            if stp is None:
                continue
            f = note(D, HIJAZ[stp] + up)
            t = np.arange(int(0.22 * SR)) / SR
            tone = (saw(f * 0.997, t) + saw(f * 1.004, t)) * np.exp(-t * 11) * np.minimum(1, t / 0.006)
            add(strings, tone * (0.5 if k < 8 else 0.85), k * bar + e * beat / 2)
    strings = lowpass(strings, 2200, 3)

    # brass stabs on the downbeat every two bars in the full part
    brass = np.zeros(N)
    for k in range(8, 16, 2):
        t = np.arange(int(1.2 * SR)) / SR
        chord = [note(D, 0), note(D, 7), note(D, 12), note(D, 16 if k % 4 == 0 else 13)]
        st = sum(saw(f, t) + saw(f * 1.005, t) for f in chord) * np.exp(-t * 3.2) * np.minimum(1, t / 0.03)
        # filter opens on the attack: a brassy "bwah"
        cut = 500 + 1600 * np.exp(-t * 6)
        y = np.zeros_like(st)
        z = 0.0
        for i in range(len(st)):
            a = 1 - np.exp(-2 * np.pi * cut[i] / SR)
            z += a * (st[i] - z)
            y[i] = z
        add(brass, y, k * bar)

    ch = choir([(note(D * 2, 0), note(D * 2, 4), note(D * 2, 7)), (note(D * 2, 1), note(D * 2, 5), note(D * 2, 8)),
                (note(D * 2, -2), note(D * 2, 1), note(D * 2, 5)), (note(D * 2, 0), note(D * 2, 4), note(D * 2, 7))],
               every=LOOP / 4)
    # phone speakers barely play below ~200 Hz: the drive has to live in the low mids too
    mix = (drone([(D / 2, 1.0)], cutoff=260) * 0.08 + drums * 0.40 + bass * 0.24 + strings * 0.30
           + brass * 0.15 + ch * 0.16)
    return finish(mix, cutoff=4200, room=0.7, wet=0.22, rms_db=-22.0)


ROOMS = {"diwan": diwan, "kitchen": kitchen, "cellar": cellar, "roof": roof, "clockroom": clockroom,
         "garden": garden, "locked": locked, "abyss": abyss}


def main():
    names = sys.argv[1:] or list(ROOMS)
    OUT.mkdir(parents=True, exist_ok=True)
    for name in names:
        loop = ROOMS[name]()
        out = OUT / f"story_{name}.ogg"
        with tempfile.TemporaryDirectory() as tmp:
            wav = Path(tmp) / "m.wav"
            wavfile.write(wav, SR, (loop * 32767).astype(np.int16))
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav), "-c:a", "libvorbis",
                            "-q:a", "3", str(out)], check=True)
        print(f"{name}: {LOOP:.0f}s -> {out.relative_to(OUT.parent.parent)}")


if __name__ == "__main__":
    main()
