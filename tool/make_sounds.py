"""Synthesize the game's sound effects as 16-bit mono WAV files.

    python3 tool/make_sounds.py assets/sounds [names...]   # all, or only the named ones
"""
import sys
import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 44100
rng = np.random.default_rng(7)
OUT = sys.argv[1]


def t_axis(dur):
    return np.arange(int(SR * dur)) / SR


def env_exp(dur, tau):
    return np.exp(-t_axis(dur) / tau)


def bandpass(x, lo, hi, order=2):
    sos = signal.butter(order, [lo, hi], btype="band", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def lowpass(x, f, order=2):
    sos = signal.butter(order, f, btype="low", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def highpass(x, f, order=2):
    sos = signal.butter(order, f, btype="high", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def place(buf, x, at):
    i = int(at * SR)
    n = min(len(x), len(buf) - i)
    if n > 0:
        buf[i:i + n] += x[:n]


def modes(dur, freqs, taus, amps):
    t = t_axis(dur)
    y = np.zeros_like(t)
    for f, tau, a in zip(freqs, taus, amps):
        y += a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / tau)
    return y


def sweep_sine(dur, f0, f1, tau):
    t = t_axis(dur)
    f = f1 + (f0 - f1) * np.exp(-t / (dur / 4))
    phase = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(phase) * np.exp(-t / tau)


def reverb(x, wet=0.25, decay=0.6, predelay=0.012):
    n = int(SR * decay * 1.5)
    t = np.arange(n) / SR
    ir = rng.standard_normal(n) * np.exp(-t / (decay / 5))
    ir = lowpass(ir, 5000)
    ir[: int(predelay * SR)] = 0
    ir /= np.sqrt(np.sum(ir ** 2))
    w = signal.fftconvolve(x, ir)
    dry = np.zeros(len(w))
    dry[: len(x)] = x
    return dry + wet * w


def finish(x, peak=0.85, fade=0.01):
    x = x - np.mean(x)
    m = np.max(np.abs(x)) or 1
    x = x / m * peak
    nf = int(fade * SR)
    x[-nf:] *= np.linspace(1, 0, nf)
    # trim trailing silence
    thr = 0.002
    idx = np.where(np.abs(x) > thr)[0]
    if len(idx):
        x = x[: min(len(x), idx[-1] + int(0.02 * SR))]
    return x


def save(name, x):
    x = finish(x)
    wavfile.write(f"{OUT}/{name}.wav", SR, (x * 32767).astype(np.int16))
    print(name, f"{len(x) / SR:.2f}s")


# ---- click: soft UI tock
def click():
    x = modes(0.06, [1750, 900, 3200], [0.006, 0.012, 0.003], [0.8, 0.5, 0.3])
    n = highpass(rng.standard_normal(int(0.004 * SR)), 2000) * 0.3
    place(x, n, 0)
    return x


# ---- dice: two dice rattling and landing on wood
def dice_hit(strength):
    dur = 0.06
    f = rng.uniform(2300, 4300, 3)
    y = modes(dur, f, rng.uniform(0.008, 0.02, 3), rng.uniform(0.4, 1.0, 3))
    y += modes(dur, [rng.uniform(260, 380)], [0.015], [0.6])
    n = bandpass(rng.standard_normal(int(0.006 * SR)), 1500, 7000) * 0.8
    place(y, n, 0)
    return y * strength


def dice():
    buf = np.zeros(int(SR * 0.9))
    for die in range(2):
        t = rng.uniform(0, 0.02)
        s = 1.0
        gap = 0.05
        while t < 0.62:
            place(buf, dice_hit(s * rng.uniform(0.6, 1.0)), t)
            t += gap * rng.uniform(0.7, 1.3)
            gap *= 1.12
            s *= 0.86
    return reverb(buf, wet=0.12, decay=0.25)


# ---- move: checker placed on the board (wood clack)
def move():
    x = modes(0.2, [240, 610, 1380, 2950], [0.045, 0.028, 0.012, 0.005], [1.0, 0.7, 0.45, 0.25])
    n = lowpass(rng.standard_normal(int(0.008 * SR)), 3500) * 0.9
    place(x, n, 0)
    x = np.tanh(x * 1.5)
    return reverb(x, wet=0.1, decay=0.2)


# ---- bearoff: slide + soft pop
def bearoff():
    buf = np.zeros(int(SR * 0.35))
    sl = rng.standard_normal(int(0.16 * SR))
    sl = bandpass(sl, 600, 2500) * np.linspace(0.1, 0.5, len(sl))
    place(buf, sl, 0)
    place(buf, modes(0.2, [660, 1320], [0.05, 0.02], [0.8, 0.3]), 0.15)
    return reverb(buf, wet=0.15, decay=0.3)


# ---- pin: iron chains burst from the ground, rattle around the checker and lock with a clunk
def resonate_noise(dur, freqs, qs, burst=0.003):
    """noise burst through narrow resonators: a short metallic knock, not a chime."""
    n = int(dur * SR)
    x = np.zeros(n)
    m = int(burst * SR)
    x[:m] = rng.standard_normal(m) * np.exp(-np.arange(m) / (m / 4))
    y = np.zeros(n)
    for f, q in zip(freqs, qs):
        b, a = signal.iirpeak(min(f, SR / 2 - 100), q, fs=SR)
        y += signal.lfilter(b, a, x)
    return y


def clink(strength, lo=1400, hi=3600):
    # حلقة حديد: رنّة معدن قصيرة غير متناغمة
    base = rng.uniform(lo, hi)
    freqs = [base * r * rng.uniform(0.97, 1.03) for r in (1.0, 1.59, 2.37, 3.3)]
    y = resonate_noise(0.12, freqs, rng.uniform(20, 45, 4), burst=rng.uniform(0.0006, 0.0014))
    y *= env_exp(0.12, rng.uniform(0.025, 0.045))
    return highpass(y, 800) * strength / (np.abs(y).max() + 1e-9)


def pin():
    buf = np.zeros(int(SR * 1.3))
    # الأرض بتنشق: ضربة واطية مكتومة
    place(buf, sweep_sine(0.35, 100, 45, 0.1) * 0.6, 0)
    # السلسلة طالعة حلقة ورا حلقة: كل حلقة بتدق بالي قبلها (دقتين)، ومعها خشخشة خفيفة
    t = 0.03
    n = 26
    for i in range(n):
        k = i / n
        loud = 0.55 + 0.4 * np.sin(np.pi * k)
        place(buf, clink(loud), t)
        place(buf, clink(loud * rng.uniform(0.4, 0.7)), t + rng.uniform(0.006, 0.014))
        if rng.random() < 0.5:
            place(buf, clink(0.25, 2500, 5500), t + rng.uniform(0.01, 0.02))
        t += rng.uniform(0.022, 0.034)
    # بتنشد: آخر حلقتين أقوى وأوطى، وبعدين بتهدا بخشخشة
    place(buf, clink(1.0, 900, 1600), t + 0.03)
    place(buf, clink(0.6, 900, 1600), t + 0.045)
    for k in range(6):
        place(buf, clink(0.18, 2500, 5000), t + 0.09 + k * rng.uniform(0.025, 0.05))
    buf = np.tanh(buf * 1.3)
    return reverb(buf, wet=0.2, decay=0.45)


# ---- grab: whoosh + punchy impact + metallic ring (the steal hand, hunger)
def grab():
    buf = np.zeros(int(SR * 1.4))
    wd = 0.24
    w = rng.standard_normal(int(wd * SR))
    # rising whoosh: band-pass sweep implemented in chunks
    chunks = 12
    out = np.zeros_like(w)
    for c in range(chunks):
        a, b = int(c * len(w) / chunks), int((c + 1) * len(w) / chunks)
        lo = 300 + 2200 * c / chunks
        out[a:b] = bandpass(w, lo, lo * 2.2)[a:b]
    out *= np.linspace(0.0, 0.7, len(out)) ** 2
    place(buf, out, 0)
    hit = 0.22
    place(buf, sweep_sine(0.8, 95, 38, 0.32) * 1.4, hit)
    place(buf, lowpass(rng.standard_normal(int(0.12 * SR)), 1600) * env_exp(0.12, 0.03) * 1.2, hit)
    place(buf, modes(1.0, [523, 1330, 2230, 3110], [0.5, 0.35, 0.25, 0.15], [0.25, 0.2, 0.12, 0.08]), hit)
    buf = np.tanh(buf * 1.8)
    return reverb(buf, wet=0.3, decay=0.9)


# ---- khashab: dun dun DUUN + gong + dark brass swell
def tom(f0, f1, strength):
    y = sweep_sine(0.45, f0, f1, 0.18)
    n =lowpass(rng.standard_normal(int(0.05 * SR)), 2000) * env_exp(0.05, 0.012)
    place(y, n * 0.8, 0)
    return y * strength


def saw(f, dur):
    t = t_axis(dur)
    return 2 * ((t * f) % 1.0) - 1


def khashab():
    buf = np.zeros(int(SR * 3.0))
    place(buf, tom(130, 70, 0.6), 0.0)
    place(buf, tom(120, 65, 0.75), 0.26)
    big = 0.55
    place(buf, sweep_sine(1.6, 70, 30, 0.6) * 1.5, big)
    place(buf, lowpass(rng.standard_normal(int(0.2 * SR)), 1800) * env_exp(0.2, 0.05) * 1.3, big)
    place(buf, modes(2.2, [180, 467, 731, 1043, 1490], [1.2, 0.9, 0.7, 0.5, 0.35], [0.35, 0.3, 0.22, 0.15, 0.1]), big)
    # brass swell: A minor
    dur = 1.9
    chord = sum(saw(f * (1 + rng.uniform(-0.003, 0.003)), dur) for f in [110, 164.8, 220, 261.6, 329.6])
    chord = lowpass(chord, 1400, order=4)
    t = t_axis(dur)
    env = np.minimum(1, t / 0.12) * np.exp(-np.maximum(0, t - 0.3) / 0.7)
    place(buf, chord * env * 0.22, big)
    buf = np.tanh(buf * 1.5)
    return reverb(buf, wet=0.35, decay=1.4)


# ---- win: bright bell arpeggio
def bell(f, dur=1.2):
    return modes(dur, [f, f * 2.76, f * 5.4, f * 2.0], [0.6, 0.25, 0.1, 0.4], [1.0, 0.4, 0.2, 0.3])


def win():
    buf = np.zeros(int(SR * 2.0))
    for i, f in enumerate([523.3, 659.3, 784.0, 1046.5]):
        place(buf, bell(f) * 0.6, i * 0.11)
    for f in [523.3, 659.3, 784.0, 1046.5]:
        place(buf, bell(f, 1.4) * 0.3, 0.5)
    return reverb(buf, wet=0.3, decay=1.0)


# ---- lose: gentle descending notes
def lose():
    buf = np.zeros(int(SR * 1.8))
    notes = [392.0, 370.0, 349.2, 329.6]
    for i, f in enumerate(notes):
        dur = 0.32 if i < 3 else 0.9
        t = t_axis(dur)
        vib = 1 + (0.012 * np.sin(2 * np.pi * 6 * t) if i == 3 else 0)
        ph = 2 * np.pi * np.cumsum(np.full(len(t), f) * vib) / SR
        tone = np.sign(np.sin(ph)) * 0.3 + np.sin(ph)
        tone = lowpass(tone, 1800)
        env = np.minimum(1, t / 0.02) * np.exp(-t / (0.25 if i < 3 else 0.5))
        place(buf, tone * env * 0.5, i * 0.3)
    return reverb(buf, wet=0.2, decay=0.6)


# ---- slap: sharp crack of a palm on a cheek, with a little body
def slap():
    buf = np.zeros(int(SR * 0.5))
    crack = highpass(rng.standard_normal(int(0.006 * SR)), 1200) * np.linspace(1, 0, int(0.006 * SR)) ** 2
    smack = bandpass(rng.standard_normal(int(0.08 * SR)), 350, 3200) * env_exp(0.08, 0.018)
    thump = np.sin(2 * np.pi * 140 * t_axis(0.09)) * env_exp(0.09, 0.025)
    place(buf, crack * 1.0, 0)
    place(buf, smack * 0.8, 0.001)
    place(buf, thump * 0.5, 0.002)
    return reverb(buf, wet=0.12, decay=0.3)


# ---- door: an old wooden door creaking open in an empty house (story card).
# Stick-slip friction: a pulse train whose rate wanders (slow ticks -> a groaning tone -> ticks)
# rings the door's wooden plate modes and a little hinge metal; latch click first, big room after.
def creak_train(dur, rate_pts, amp_pts):
    n = int(SR * dur)
    t = np.arange(n) / SR
    rate = np.interp(t, *zip(*rate_pts))
    # slow wobble of the pitch, like a hand pushing unevenly
    rate *= 1 + 0.07 * np.sin(2 * np.pi * 3.1 * t + 1.3) + 0.04 * np.sin(2 * np.pi * 7.7 * t)
    amp = np.interp(t, *zip(*amp_pts))
    exc = np.zeros(n)
    pos = 0.0
    while True:
        i = int(pos * SR)
        if i >= n:
            break
        exc[i] += amp[i] * rng.uniform(0.7, 1.15)
        # slow ticks are uneven; once it sings the period is steady (a tone with harmonics)
        j = 0.08 if rate[i] < 40 else 0.012
        pos += (1 / rate[i]) * rng.uniform(1 - j, 1 + j)
    # the slip is a short, sharp kick
    kick = np.exp(-np.arange(int(0.0006 * SR)) / (0.00015 * SR))
    return np.convolve(exc, kick)[:n]


def resonate(x, freqs, qs, gains):
    y = np.zeros_like(x)
    for f, q, g in zip(freqs, qs, gains):
        b, a = signal.iirpeak(f, q, fs=SR)
        y += g * signal.lfilter(b, a, x)
    return y


def door():
    dur = 3.4
    buf = np.zeros(int(SR * dur))
    # latch: small metal click + the door leaving the frame
    latch = modes(0.05, [2300, 3650, 5200], [0.008, 0.005, 0.003], [0.6, 0.45, 0.3])
    place(buf, latch * 0.12, 0.0)
    place(buf, highpass(sweep_sine(0.12, 160, 90, 0.03), 80) * 0.04, 0.01)
    # two pushes: the first opens it a crack, the second swings it wide and slowly
    rate = [(0, 16), (0.25, 22), (0.55, 95), (0.8, 150), (1.05, 120), (1.25, 40), (1.4, 14),
            (1.6, 18), (1.9, 110), (2.3, 190), (2.6, 160), (2.85, 90), (3.05, 30), (3.3, 12)]
    amp = [(0, 0), (0.12, 0.35), (0.55, 0.8), (1.1, 0.7), (1.38, 0.0), (1.55, 0.0), (1.7, 0.4),
           (2.2, 1.0), (2.7, 0.8), (3.1, 0.25), (3.4, 0.0)]
    exc = creak_train(dur - 0.1, rate, amp)
    wood = resonate(exc, [190, 340, 560, 880, 1320, 1900, 2650, 3500],
                    [6, 8, 9, 11, 12, 14, 14, 16], [0.5, 0.8, 1.0, 0.9, 0.7, 0.5, 0.35, 0.2])
    hinge = resonate(exc, [4300, 6100], [30, 40], [0.12, 0.06])
    # a little rubbing noise under the creak
    rub = bandpass(rng.standard_normal(len(exc)), 700, 2600) * np.interp(
        np.arange(len(exc)) / SR, *zip(*amp)) * 0.04
    place(buf, (wood + hinge) / 6 + rub, 0.1)
    buf = highpass(lowpass(buf, 7000), 90)
    # empty stone room: long dark tail
    return reverb(buf, wet=0.45, decay=1.6, predelay=0.03)


# ---- ready: the hero's ability is charged (two soft rising chimes, short)
def ready():
    buf = np.zeros(int(SR * 0.9))
    place(buf, bell(1318.5, 0.6) * 0.35, 0.0)
    place(buf, bell(1975.5, 0.7) * 0.3, 0.09)
    return reverb(buf, wet=0.25, decay=0.6)


def crackle(dur, rate, lo=1800, hi=6500, seed_amp=1.0):
    """random tiny wood pops (burning)."""
    buf = np.zeros(int(SR * dur))
    n = int(rate * dur)
    for _ in range(n):
        at = rng.uniform(0, dur - 0.01)
        k = int(rng.uniform(0.0006, 0.003) * SR)
        pop = rng.standard_normal(k) * np.exp(-np.arange(k) / (k / 4)) * rng.uniform(0.2, 1.0)
        place(buf, pop * seed_amp, at)
    return bandpass(buf, lo, hi)


# ---- match: a match struck on the box (rough scrape), it catches (pff) and burns softly
def match():
    buf = np.zeros(int(SR * 1.3))
    d = 0.16
    t = t_axis(d)
    grit = np.zeros(len(t))
    for _ in range(140):
        i = int(rng.uniform(0, len(t) - 40))
        grit[i:i + 30] += rng.standard_normal(30) * np.exp(-np.arange(30) / 6) * rng.uniform(0.3, 1)
    scrape = bandpass(rng.standard_normal(len(t)) * 0.35 + grit, 1500, 7500) * np.sin(np.pi * t / d) ** 0.6
    place(buf, scrape * 0.9, 0.0)
    pff_d = 0.5
    tt = t_axis(pff_d)
    pff = lowpass(rng.standard_normal(len(tt)), 2600) * (1 - np.exp(-tt / 0.012)) * np.exp(-tt / 0.12)
    place(buf, pff * 0.9, 0.13)
    place(buf, crackle(0.5, 40) * 0.35, 0.15)
    burn_d = 1.0
    tb = t_axis(burn_d)
    burn = lowpass(rng.standard_normal(len(tb)), 700) * np.exp(-tb / 0.35) * 0.18
    place(buf, burn, 0.25)
    return reverb(highpass(buf, 120), wet=0.18, decay=0.7)


# ---- ignite: a candle wick catches (soft low fwump with a few crackles)
def ignite():
    buf = np.zeros(int(SR * 0.9))
    d = 0.6
    t = t_axis(d)
    fw = lowpass(rng.standard_normal(len(t)), 900) * (1 - np.exp(-t / 0.03)) * np.exp(-t / 0.16)
    place(buf, fw, 0.0)
    place(buf, np.sin(2 * np.pi * 110 * t) * np.exp(-t / 0.08) * 0.35, 0.0)
    place(buf, crackle(0.5, 22, 1500, 5000) * 0.25, 0.04)
    return reverb(highpass(buf, 60), wet=0.25, decay=0.8)


# ---- snuff: the candle is blown out (a short breath, a tiny tss, then the wick hisses)
def snuff():
    buf = np.zeros(int(SR * 0.9))
    d = 0.42
    t = t_axis(d)
    breath = bandpass(rng.standard_normal(len(t)), 350, 2400) * np.sin(np.pi * np.minimum(t / d, 1)) ** 1.5
    place(buf, breath, 0.0)
    td = t_axis(0.35)
    tss = bandpass(rng.standard_normal(len(td)), 3500, 9000) * np.exp(-td / 0.09) * 0.25
    place(buf, tss, 0.3)
    return reverb(buf, wet=0.2, decay=0.6)


# ---- fire: a lit candle drops on the board: whoosh, a wooden knock, and the board burns
def fire():
    buf = np.zeros(int(SR * 2.4))
    d = 0.7
    t = t_axis(d)
    noise = rng.standard_normal(len(t))
    # whoosh: lowpass opening up, swelling and dying
    sos_lo = signal.butter(2, 400, btype="low", fs=SR, output="sos")
    sos_hi = signal.butter(2, 3000, btype="low", fs=SR, output="sos")
    k = np.clip(t / d, 0, 1)
    wh = signal.sosfilt(sos_lo, noise) * (1 - k) + signal.sosfilt(sos_hi, noise) * k
    wh *= (1 - np.exp(-t / 0.05)) * np.exp(-t / 0.25)
    place(buf, wh * 1.2, 0.0)
    knock = modes(0.4, [95, 170, 320], [0.09, 0.06, 0.03], [1.0, 0.6, 0.3])
    place(buf, knock * 0.8, 0.0)
    rd = 2.2
    tr = t_axis(rd)
    roar = lowpass(rng.standard_normal(len(tr)), 450) * (1 - np.exp(-tr / 0.1)) * np.exp(-tr / 0.8) * 0.5
    place(buf, roar, 0.05)
    place(buf, crackle(2.0, 70) * np.exp(-t_axis(2.0) / 0.9)[: int(SR * 2.0)] * 0.6, 0.1)
    return reverb(highpass(buf, 50), wet=0.3, decay=1.0)


SOUNDS = [("click", click), ("dice", dice), ("move", move), ("bearoff", bearoff),
          ("pin", pin), ("grab", grab), ("khashab", khashab), ("win", win), ("lose", lose), ("slap", slap),
          ("door", door), ("ready", ready), ("match", match), ("ignite", ignite), ("snuff", snuff),
          ("fire", fire)]
only = set(sys.argv[2:])  # e.g. `make_sounds.py assets/sounds slap` makes just that one
for name, fn in SOUNDS:
    x = fn()  # always run, so the random sequence (and every other sound) stays the same
    if not only or name in only:
        save(name, x)
