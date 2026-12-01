"""Original menu loop: dark and slow, scary but easy to leave on.

Low drone with slow beating, a dark pad drifting through Hijaz-on-D colours, sparse
soft bells, a faint distant heartbeat and wind. Everything is low-passed and quiet:
no sharp highs, nothing busy. 32 s, crossfaded so it loops without a seam.

    python3 tool/make_music.py assets/music/bg.ogg      # needs numpy, scipy, ffmpeg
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
rng = np.random.default_rng(7)
T = np.arange(int((LOOP + TAIL) * SR)) / SR


def lowpass(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, btype="low", fs=SR, output="sos"), x)


def bandpass(x, lo, hi, order=2):
    return signal.sosfilt(signal.butter(order, [lo, hi], btype="band", fs=SR, output="sos"), x)


def saw(f, t):
    return 2.0 * ((t * f) % 1.0) - 1.0


def env(t, start, attack, hold, release):
    """Smooth swell: attack, hold, release (cosine shaped)."""
    e = np.zeros_like(t)
    a = (t >= start) & (t < start + attack)
    e[a] = 0.5 - 0.5 * np.cos(np.pi * (t[a] - start) / attack)
    h = (t >= start + attack) & (t < start + attack + hold)
    e[h] = 1.0
    r0 = start + attack + hold
    r = (t >= r0) & (t < r0 + release)
    e[r] = 0.5 + 0.5 * np.cos(np.pi * (t[r] - r0) / release)
    return e


# Hijaz on D
D2, A2, D3, Eb3, Fs3, G3, A3, Bb3, C4, D4 = 73.42, 110.0, 146.83, 155.56, 185.0, 196.0, 220.0, 233.08, 261.63, 293.66
BELL = [293.66, 311.13, 369.99, 392.0, 440.0, 466.16, 523.25, 587.33]

# 1) drone: detuned pairs beat slowly; phone speakers still hear the harmonics
drone = np.zeros_like(T)
for f, g in ((D2, 0.9), (A2, 0.5), (D3, 0.35)):
    for det in (-0.18, 0.21):
        drone += g * (np.sin(2 * np.pi * (f + det) * T) + 0.35 * saw(f + det, T))
drone = lowpass(drone, 420, 3)
drone *= 0.75 + 0.25 * np.sin(2 * np.pi * T / 16.0)  # slow breathing

# 2) dark pad: chords swell every 8 s
pad = np.zeros_like(T)
chords = [(D3, A3, Eb3 * 2), (D3, Fs3, A3), (Eb3, G3, Bb3), (D3, A3, C4)]
for k, chord in enumerate(chords):
    e = env(T, k * 8.0, 3.0, 3.5, 4.0)
    for f in chord:
        pad += e * (saw(f * 0.998, T) + saw(f * 1.003, T)) * 0.5
pad = lowpass(pad, 700, 3)

# 3) sparse soft bells (inharmonic partials, long decay)
bells = np.zeros_like(T)
times = [1.5, 6.2, 9.8, 14.4, 18.1, 22.7, 26.3, 29.9]
notes = [0, 2, 1, 4, 3, 5, 2, 0]
for tt, n in zip(times, notes):
    f = BELL[n]
    i0 = int(tt * SR)
    dur = int(3.5 * SR)
    t = np.arange(dur) / SR
    tone = (np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 2.5)
            + 0.15 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 5))
    tone *= np.exp(-t * 1.1) * np.minimum(1, t / 0.008)
    seg = bells[i0:i0 + dur]
    seg += tone[:len(seg)] * 0.5
bells = lowpass(bells, 3000, 2)

# 4) faint distant heartbeat (lub-dub), only from 8 s to 28 s, fading in/out
heart = np.zeros_like(T)
beat = 60.0 / 54.0
for k in range(int(LOOP / beat)):
    for off, g in ((0.0, 1.0), (0.28, 0.7)):
        t0 = k * beat + off
        i0 = int(t0 * SR)
        n = int(0.22 * SR)
        t = np.arange(n) / SR
        thump = np.sin(2 * np.pi * (95 - 40 * t / 0.22) * t) * np.exp(-t * 18)
        seg = heart[i0:i0 + n]
        seg += g * thump[:len(seg)]
heart = lowpass(heart, 300, 2) * env(T, 8.0, 5.0, 10.0, 5.0)

# 5) wind: filtered noise with slow gusts
noise = rng.standard_normal(len(T))
wind = bandpass(noise, 250, 900, 2)
wind *= 0.5 + 0.5 * np.sin(2 * np.pi * T / 11.0 + 1.0) ** 2

mix = drone * 0.30 + pad * 0.16 + bells * 0.22 + heart * 0.55 + wind * 0.05

# reverb (long, dark)
n = int(SR * 3.0)
tt = np.arange(n) / SR
ir = rng.standard_normal(n) * np.exp(-tt / 0.9)
ir = lowpass(ir, 2500)
ir[: int(0.03 * SR)] = 0
ir /= np.sqrt(np.sum(ir ** 2))
wet = signal.fftconvolve(mix, ir)[: len(mix)]
mix = mix * 0.8 + wet * 0.35
mix = lowpass(mix, 4000, 4)

# seamless loop: equal-power crossfade of what follows the loop end into its start,
# so the last sample flows into the first (no doubling, no step)
L = int(LOOP * SR)
F = len(mix) - L
loop = mix[:L].copy()
ramp = np.linspace(0, np.pi / 2, F)
loop[:F] = mix[:F] * np.sin(ramp) + mix[L:] * np.cos(ramp)
loop = loop - np.mean(loop)
loop = loop / np.max(np.abs(loop)) * 10 ** (-6 / 20)  # peak -6 dBFS

out = sys.argv[1] if len(sys.argv) > 1 else "assets/music/bg.ogg"
with tempfile.TemporaryDirectory() as tmp:
    wav = Path(tmp) / "bg.wav"
    wavfile.write(wav, SR, (loop * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "3", out], check=True)
print(f"loop {LOOP:.1f}s -> {out}")
