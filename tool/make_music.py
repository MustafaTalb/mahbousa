"""Original background loop: oud-like plucks in maqam Hijaz on D, darbuka (maqsum), drone."""
import sys
import subprocess
import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 32000
BPM = 92
BEAT = 60.0 / BPM
BARS = 16
LOOP = BARS * 4 * BEAT
rng = np.random.default_rng(3)

N = {
    "C4": 261.63, "D3": 146.83, "Eb3": 155.56, "F#3": 185.0, "G3": 196.0, "A3": 220.0,
    "Bb3": 233.08, "D4": 293.66, "Eb4": 311.13, "F#4": 369.99, "G4": 392.0, "A4": 440.0,
    "Bb4": 466.16, "C5": 523.25, "D5": 587.33,
}


def lowpass(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, btype="low", fs=SR, output="sos"), x)


def bandpass(x, lo, hi, order=2):
    return signal.sosfilt(signal.butter(order, [lo, hi], btype="band", fs=SR, output="sos"), x)


def pluck(f, dur, bright=0.5, decay=0.996):
    """Karplus-Strong plucked string."""
    n = int(dur * SR)
    p = int(SR / f)
    buf = rng.uniform(-1, 1, p)
    buf = lowpass(buf, 1500 + 4000 * bright)
    out = np.zeros(n)
    idx = 0
    for i in range(n):
        out[i] = buf[idx]
        nxt = (idx + 1) % p
        buf[idx] = decay * 0.5 * (buf[idx] + buf[nxt])
        idx = nxt
    # body resonance
    body = bandpass(out, 180, 420) * 0.6 + bandpass(out, 900, 2600) * 0.3
    y = out * 0.7 + body
    y *= np.exp(-np.arange(n) / SR / (dur * 0.9 + 0.2))
    a = int(0.002 * SR)
    y[:a] *= np.linspace(0, 1, a)
    return y


def place(buf, x, at, gain=1.0):
    i = max(0, int(round(at * SR)))
    if i >= len(buf):
        return
    n = min(len(x), len(buf) - i)
    buf[i:i + n] += x[:n] * gain


total = int((LOOP + 3.0) * SR)
oud = np.zeros(total)
perc = np.zeros(total)
drone = np.zeros(total)

phrases = [
    [("D4", 1), ("Eb4", .5), ("F#4", .5), ("G4", 1), ("A4", 1),
     ("G4", .5), ("F#4", .5), ("Eb4", .5), ("F#4", .5), ("D4", 2)],
    [("A4", 1), ("Bb4", .5), ("A4", .5), ("G4", 1), ("F#4", 1),
     ("G4", .5), ("F#4", .5), ("Eb4", .5), ("D4", .5), ("Eb4", 1), ("D4", 1)],
    [("C5", 1), ("Bb4", .5), ("A4", .5), ("Bb4", 1), ("G4", 1),
     ("A4", .5), ("G4", .5), ("F#4", .5), ("G4", .5), ("A4", 2)],
    [("G4", 1), ("F#4", .5), ("G4", .5), ("Eb4", 1), ("F#4", 1),
     ("Eb4", .5), ("D4", .5), ("C4", .5), ("Eb4", .5), ("D4", 2)],
]


def play_phrase(ph, start_beat, octave_down=False, tremolo=False):
    t = start_beat
    for name, dur in ph:
        f = N[name] / (2 if octave_down else 1)
        at = t * BEAT
        if tremolo and dur >= 2:
            # oud "rish": fast repeated picking on long notes
            k = int(dur * 4)
            for j in range(k):
                place(oud, pluck(f, BEAT * 0.5, 0.35), at + j * BEAT / 4, 0.45 + 0.1 * (j == 0))
        else:
            place(oud, pluck(f, max(0.35, dur * BEAT * 1.4), 0.55), at, 0.8)
        t += dur


beat = 0
for rep in range(2):
    for i, ph in enumerate(phrases):
        play_phrase(ph, beat, octave_down=(rep == 1 and i % 2 == 1), tremolo=(rep == 1))
        beat += 8

# darbuka: maqsum  D T . T D . T .
def doum():
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    f = 55 + 45 * np.exp(-t / 0.03)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.14)
    y += lowpass(rng.standard_normal(n), 400) * np.exp(-t / 0.02) * 0.3
    return y


def tek(level=1.0):
    n = int(0.12 * SR)
    t = np.arange(n) / SR
    y = bandpass(rng.standard_normal(n), 2200, 6500) * np.exp(-t / 0.025)
    y += np.sin(2 * np.pi * 1750 * t) * np.exp(-t / 0.03) * 0.5
    return y * level


def riq():
    n = int(0.1 * SR)
    t = np.arange(n) / SR
    return bandpass(rng.standard_normal(n), 6000, 12000) * np.exp(-t / 0.035)


pattern = [("D", 0), ("T", 1), ("k", 2), ("T", 3), ("D", 4), ("k", 5), ("T", 6), ("k", 7)]
for bar in range(BARS):
    base = bar * 4 * BEAT
    for kind, pos in pattern:
        at = base + pos * BEAT / 2 + rng.normal(0, 0.003)
        if kind == "D":
            place(perc, doum(), at, 0.9)
        elif kind == "T":
            place(perc, tek(), at, 0.55)
        else:
            place(perc, tek(0.5), at, 0.35)
    for e in range(8):
        if e % 2 == 1:
            place(perc, riq(), base + e * BEAT / 2, 0.12)
    if bar % 4 == 3:  # little fill
        for j in range(4):
            place(perc, tek(0.8), base + (3.0 + j * 0.25) * BEAT, 0.4)

# drone: D2 + A2 with slow swell
t = np.arange(total) / SR
for f, a in [(73.42, 0.5), (110.0, 0.3), (146.83, 0.2)]:
    tone = sum(np.sin(2 * np.pi * f * h * t) / h for h in (1, 2, 3))
    drone += tone * a
drone *= 0.55 + 0.45 * np.sin(2 * np.pi * t / (LOOP / 4))
drone = lowpass(drone, 600)

mix = oud * 0.62 + perc * 0.5 + drone * 0.12

# reverb
n = int(SR * 1.8)
tt = np.arange(n) / SR
ir = rng.standard_normal(n) * np.exp(-tt / 0.35)
ir = lowpass(ir, 4500)
ir[: int(0.015 * SR)] = 0
ir /= np.sqrt(np.sum(ir ** 2))
wet = signal.fftconvolve(mix, ir)[: len(mix)]
mix = mix + 0.22 * wet

# seamless loop: fold the tail back to the start
L = int(LOOP * SR)
loop = mix[:L].copy()
tail = mix[L:]
loop[: len(tail)] += tail
loop = np.tanh(loop / np.max(np.abs(loop)) * 1.2)
loop = loop / np.max(np.abs(loop)) * 0.8

out = sys.argv[1]
wav = "/tmp/bg.wav"
wavfile.write(wav, SR, (loop * 32767).astype(np.int16))
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "3", out], check=True)
print(f"loop {LOOP:.1f}s -> {out}")
