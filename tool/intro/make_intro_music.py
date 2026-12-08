#!/usr/bin/env python3
"""The intro film's soundtrack, fitted to its timeline (Awad style), played on real orchestra samples.

A sneaky comic underscore at 120 bpm in Hijaz on D: pizzicato strings and double bass, a staccato
clarinet / bassoon / oboe tune, muted horn and harmon-trumpet stabs, hand drums (tumba = doum, quinto = tek)
and tambourine (riq). Each caller gets a colour: claves tick-tock for the clockmaker, tuba and bass drum for
the gravedigger. A creeping timpani roll and cymbal swell under the khayal's invitation stop dead before
"محبوسة؟"; silence for the scare; then a maqsum dance drop with an oboe (mizmar-like) hook under the logo,
ending on a tutti hit.

Samples: VS Chamber Orchestra Community Edition (VSCO-2-CE), CC0 1.0, https://github.com/sgossner/VSCO-2-CE
(SFZ branch). Fetch only what is used:
  git clone --filter=blob:none --no-checkout --depth 1 -b SFZ https://github.com/sgossner/VSCO-2-CE vsco
  cd vsco && git checkout HEAD -- '*.sfz' Percussion \\
     'Strings/Solo Contrabass/Pizz' 'Strings/Cello Section/pizzT' 'Strings/Violin Section/Pizz' \\
     'Strings/Viola Section/pizz' 'Woodwinds/Bassoon/stac' 'Woodwinds/Clarinet/stac' 'Woodwinds/Oboe/Stacc' \\
     'Brass/F Horn/mute' 'Brass/F Horn/stac' 'Brass/Trumpet/stac' 'Brass/Trumpet/harmonM-sus' 'Brass/Tuba/stac'

  python3 tool/intro/make_intro_music.py vsco_dir out.wav "s0 s1 ... logo"   (shot start times, assemble.py)
"""
import glob
import os
import re
import sys
import warnings

import numpy as np
from scipy import signal
from scipy.io import wavfile

warnings.filterwarnings("ignore", category=wavfile.WavFileWarning)
SR = 44100
VS, out = sys.argv[1], sys.argv[2]
S = [float(x) for x in sys.argv[3].split()]
END = S[-1] + 6.0
N = int((END + 2) * SR)
MIX = np.zeros((N, 2))
rng = np.random.default_rng(7)
BEAT = 0.5
D3 = 50
HIJAZ = [0, 1, 4, 5, 7, 8, 10]  # D Eb F# G A Bb C


def deg(d, octave=0):
    """Hijaz degree (0 = D3; 7 = D4; negative goes down) to MIDI."""
    return D3 + 12 * (d // 7 + octave) + HIJAZ[d % 7]


def load(path):
    sr, x = wavfile.read(path)
    x = x.astype(np.float64) / (32768.0 if x.dtype == np.int16 else 2147483648.0 if x.dtype == np.int32 else 1)
    if x.ndim == 1:
        x = np.stack([x, x], 1)
    if sr != SR:
        x = signal.resample_poly(x, SR, sr, axis=0)
    return x


class Sfz:
    """The few SFZ opcodes VSCO uses: sample, pitch_keycenter, lokey/hikey, lovel/hivel, volume."""

    def __init__(self, name, gain_db=0.0):
        txt = open(os.path.join(VS, name), encoding="latin-1").read()
        base = re.search(r"default_path=([^\r\n]+)", txt).group(1).strip().replace("\\", "/")
        self.regions = []
        grp = {}
        for kind, body in re.findall(r"<(group|region)>([^<]*)", txt):
            ops = dict(re.findall(r"(\w+)=(\S+)", body))
            if kind == "group":
                grp = ops
                continue
            o = {**grp, **ops}
            self.regions.append(dict(path=os.path.join(VS, base, o["sample"]),
                                     key=int(o.get("pitch_keycenter", o.get("key", 60))),
                                     lokey=int(o.get("lokey", 0)), hikey=int(o.get("hikey", 127)),
                                     lovel=int(o.get("lovel", 0)), hivel=int(o.get("hivel", 127)),
                                     vol=float(o.get("volume", 0))))
        self.gain = 10 ** (gain_db / 20)
        self.cache = {}

    def note(self, midi, vel=90, dur=None, rel=0.08):
        vel = int(np.clip(vel + rng.integers(-9, 10), 1, 127))   # a player never hits twice the same
        cand = [r for r in self.regions if r["lokey"] <= midi <= r["hikey"] and r["lovel"] <= vel <= r["hivel"]]
        if not cand:
            cand = sorted(self.regions, key=lambda r: abs(r["key"] - midi))[:2]
        r = cand[rng.integers(len(cand))]
        if r["path"] not in self.cache:
            self.cache[r["path"]] = load(r["path"])
        x = self.cache[r["path"]]
        ratio = 2 ** ((midi - r["key"]) / 12)
        if abs(ratio - 1) > 1e-4:
            idx = np.arange(0, len(x) - 1, ratio)
            x = np.stack([np.interp(idx, np.arange(len(x)), x[:, c]) for c in (0, 1)], 1)
        x = x * 10 ** (r["vol"] / 20) * self.gain * (vel / 127) ** 0.6
        if dur is not None:
            n = min(len(x), int((dur + rel) * SR))
            x = x[:n].copy()
            k = min(n, int(rel * SR))
            x[n - k:] *= np.linspace(1, 0, k)[:, None]
        return x


class Kit:
    """One-shot percussion files by glob, random round robin."""

    def __init__(self, gain_db=0.0, **globs):
        self.files = {k: sorted(glob.glob(os.path.join(VS, g))) for k, g in globs.items()}
        for k, v in self.files.items():
            assert v, (k, globs[k])
        self.gain = 10 ** (gain_db / 20)
        self.cache = {}

    def hit(self, name, semis=0.0):
        f = self.files[name][rng.integers(len(self.files[name]))]
        if f not in self.cache:
            self.cache[f] = load(f)
        x = self.cache[f]
        if semis:
            idx = np.arange(0, len(x) - 1, 2 ** (semis / 12))
            x = np.stack([np.interp(idx, np.arange(len(x)), x[:, c]) for c in (0, 1)], 1)
        return x * self.gain * 10 ** (rng.uniform(-1.8, 1.8) / 20)


def put(x, t, g=1.0, pan=0.0, human=0.009):
    t = t + (rng.uniform(-human, human) if human else 0)
    i = int(t * SR)
    if i >= N or i + len(x) <= 0:
        return
    if i < 0:
        x, i = x[-i:], 0
    e = min(N, i + len(x))
    lg = np.cos((pan + 1) * np.pi / 4) * np.sqrt(2)
    rg = np.sin((pan + 1) * np.pi / 4) * np.sqrt(2)
    MIX[i:e, 0] += g * lg * x[:e - i, 0]
    MIX[i:e, 1] += g * rg * x[:e - i, 1]


cbass = Sfz("ContrabassPizz.sfz", 2)
cello = Sfz("CelloEnsPizz.sfz")
viola = Sfz("ViolaEnsPizz.sfz")
violin = Sfz("ViolinEnsPizz.sfz")
bsn = Sfz("BassoonStac.sfz")
clar = Sfz("ClarinetStac.sfz")
oboe = Sfz("OboeStac.sfz")
hmute = Sfz("FHornMute.sfz")
hstac = Sfz("FHornStac.sfz")
tpt = Sfz("TrumpetStac.sfz")
harmon = Sfz("TrumpetHarmonMuteSus.sfz")
tuba = Sfz("TubaStac.sfz")
P = "Percussion/"
kit = Kit(
    doum=P + "Tumba-HitN_v[23]_*", doum_soft=P + "Tumba-HitN_v1_*",
    tek=P + "Quinto-Tap1_*", tek_open=P + "Quinto-HitN_v[23]_*", ka=P + "Conga-Tap1_*",
    tamb=P + "Tamb1-Hit_v2_*", tamb_soft=P + "Tamb1-Hit_v1_*", shake=P + "Tamb1-Shake_*",
    clave=P + "Claves1_Hit_v[12]_*", log_hi=P + "LogDrumHi_MedM_v2_*", log_lo=P + "LogDrumLo_MedM_v2_*",
    rim=P + "Snare2-HitSN_v[35]_*",
    bdrum=P + "BDrumNewhit_v[45]_*", bdrum_big=P + "BDrumNewhit_v7_*",
    crash=P + "cymbal-crash1_ff_*", swell=P + "susCymb1-cresc-Median*",
    timp_roll=P + "Timpani/Rolls/Timpani2_Roll*", timp=P + "Timpani/Timpani*",
)
for k in ("timp_roll", "timp"):
    assert kit.files[k], k


def chord_stab(inst, degs, t, vel=95, dur=0.25, g=1.0, pan=0.0, octave=0):
    for k, d in enumerate(degs):
        put(inst.note(deg(d, octave), vel, dur), t + k * 0.008, g, pan)


# ---------------------------------------------------------------- 0 .. S1: the house
put(kit.hit("timp_roll"), 0.3, 0.28)
for k, (b, d) in enumerate([(0, 0), (1.5, 0), (2, 1), (3.5, 0), (4.5, -2), (5, -3), (6, -2), (6.5, 0)]):
    put(cello.note(deg(d, -1), 70 + 4 * k, 0.6), 1.25 + b * 0.43, 0.9, -0.3)
put(kit.hit("swell"), S[1] - 2.2, 0.35, 0.2)

# ---------------------------------------------------------------- the comic groove, bars aligned to shots 3..7
G0 = S[2] - 3 * 2.0                        # groove bars start here (shot 2 is 6.5 s: a one-beat pickup first)
for k, d in enumerate((-3, -2, -1)):        # pickup: pizz walk-up into bar 1
    put(cbass.note(deg(d, -1), 100, 0.3), G0 - 0.5 + k * 0.166, 1.0)

BASS = [[0, 4, 7, 4], [1, 4, 6, 4], [0, 4, 7, 4], [-2, -3, -1, -2]]   # walking pizz bass per bar (Hijaz degrees)
# sneaky tune: (beat offset in the 2-bar phrase, degree, length in beats); grace notes as (beat, deg, len, "g")
TUNE_A = [(0, 0, .4), (.5, 1, .4), (1, 2, .4), (1.75, 3, .25), (2, 2, .9), (3, 1, .4), (3.5, 0, .4),
          (4.5, 4, .4), (5, 3, .25), (5.25, 2, .25), (5.5, 1, .4), (6, 2, .4), (6.5, 0, 1.2)]
TUNE_B = [(0, 4, .4), (.5, 5, .4), (1, 4, .25), (1.25, 3, .25), (1.5, 2, .4), (2, 4, .9), (3, 7, .3),
          (3.5, 6, .3), (4, 5, .4), (4.5, 4, .4), (5, 3, .4), (5.5, 2, .4), (6, 1, .4), (6.5, 0, 1.2)]
TUNE_CLOCK = [(e * 0.5, d, .25) for e, d in enumerate([4, 3, 4, 3, 4, 5, 4, 3, 2, 1, 2, 1, 2, 3, 2, 0])]

bars = int((S[6] - G0) / 2.0 + 0.01)
for b in range(bars):
    bt = G0 + b * 2.0
    sec = max(i for i in range(len(S)) if S[i] <= bt + 0.01)   # which shot this bar is in
    inshot = int((bt - S[sec]) / 2.0 + 0.01) if sec >= 2 else b    # bar index inside the shot
    loud = 1.0 if sec != 1 else 0.85
    # bass: double bass pizz (tuba doubles under the gravedigger)
    for q, d in enumerate(BASS[inshot % 4]):
        put(cbass.note(deg(d, -1), 105 if q == 0 else 88, 0.4), bt + q * BEAT, 1.0 * loud, -0.1)
        if sec == 4 and inshot < 2:            # tuba under the gravedigger, out before his deep line
            put(tuba.note(deg(d, -1), 85, 0.3), bt + q * BEAT, 0.38, -0.1)
    # off-beat pizz chords (violins + violas), 16ths for the clockmaker
    if sec == 5:
        for e in range(8):
            put(violin.note(deg([7, 9, 11, 9][e % 4]), 75 if e % 2 else 90, 0.15), bt + e * BEAT / 2, 0.28, 0.4)
    else:
        for q in (1, 3):
            chord_stab(viola, (0, 2), bt + q * BEAT, 80, 0.3, 0.5, -0.35)
            chord_stab(violin, (4, 7), bt + q * BEAT, 80, 0.3, 0.45, 0.4)
    # percussion: darbuka-like hand drums + tambourine
    put(kit.hit("doum"), bt, 0.9 * loud, 0.05)
    put(kit.hit("tek"), bt + BEAT, 0.55 * loud, 0.2)
    put(kit.hit("ka"), bt + 1.5 * BEAT, 0.4 * loud, 0.2)
    put(kit.hit("doum_soft"), bt + 2 * BEAT, 0.55 * loud, 0.05)
    put(kit.hit("tek"), bt + 3 * BEAT, 0.55 * loud, 0.2)
    put(kit.hit("ka"), bt + 3.5 * BEAT, 0.35 * loud, 0.2)
    for e in range(8):
        put(kit.hit("tamb" if e % 2 == 0 else "tamb_soft"), bt + e * BEAT / 2, 0.22 * loud, -0.45)
    if sec == 5:   # tick-tock
        for q in range(4):
            put(kit.hit("log_hi" if q % 2 == 0 else "log_lo"), bt + q * BEAT, 0.4, 0.55, human=0)
            put(kit.hit("clave"), bt + q * BEAT + 0.25, 0.25, -0.55, human=0)
    if sec == 4 and inshot < 2:   # the gravedigger's heavy steps
        put(kit.hit("bdrum"), bt, 0.42); put(kit.hit("bdrum"), bt + 2 * BEAT, 0.3)
    if sec in (2, 4):
        put(kit.hit("rim"), bt + 3.5 * BEAT, 0.2, 0.3)
    # the tune: clarinet (khayal), bassoon (ghoula, gravedigger), oboe+clarinet (khayal again), harmon trumpet (clock)
    half = inshot % 2
    if sec == 5:
        tune, inst, octave, g = TUNE_CLOCK, harmon, 1, 0.32
        notes = tune[half * 8:half * 8 + 8]
        for (o, d, ln) in notes:
            put(inst.note(deg(d, octave), 80, ln * BEAT * 0.9, 0.05), bt + (o - half * 4) * BEAT, g, 0.15)
        continue
    tune = TUNE_A if (inshot // 2) % 2 == 0 else TUNE_B
    if sec in (2, 4):
        insts, octave = [(bsn, 0.42)], 0
    elif sec == 3:
        insts, octave = [(oboe, 0.35), (clar, 0.28)], 1
    else:
        insts, octave = [(clar, 0.75)], 1
    for (o, d, ln) in tune:
        if half * 4 <= o < half * 4 + 4:
            for inst, g in insts:
                put(inst.note(deg(d, octave), 95, ln * BEAT * 0.85, 0.06), bt + (o - half * 4) * BEAT, g, 0.15)
# a muted-horn "wah" and a pizz run into each new caller
for s in S[2:7]:
    chord_stab(hmute, (0, 2, 4), s - 0.02, 90, 0.35, 0.5, -0.2, -1)
    for k, d in enumerate((0, 2, 4, 7)):
        put(violin.note(deg(d, 1), 95, 0.2), s - 0.26 + k * 0.06, 0.4, 0.3, human=0)

# ---------------------------------------------------------------- S6 .. stop: creeping suspense, dead stop
stop = S[6] + 5.75
rev = kit.hit("crash")[:int(1.6 * SR)][::-1] * np.linspace(0, 1, int(1.6 * SR))[:, None] ** 2
put(rev, S[6] - 1.6, 0.35, human=0)
put(kit.hit("bdrum_big"), S[6], 0.55, human=0)
put(kit.hit("timp", -2), S[6], 1.2, human=0)
put(kit.hit("timp_roll"), S[6] + 0.2, 0.45)
put(kit.hit("timp_roll"), stop - 3.2, 0.6)
sw = kit.hit("swell")
put(sw[:int(3.6 * SR)], stop - 3.6, 0.5)
t = S[6]
k = 0
while t < stop - 0.1:                     # pizz D-Eb ostinato that speeds up and swells
    frac = (t - S[6]) / (stop - S[6])
    put(cello.note(deg(k % 2, -1), int(60 + 55 * frac), 0.25), t, 0.6 + 0.6 * frac, -0.2)
    put(cbass.note(deg(k % 2, -1), int(60 + 55 * frac), 0.25), t, 0.5 + 0.5 * frac, -0.1)
    t += 0.5 - 0.3 * frac
    k += 1
i = int(stop * SR)
MIX[i:i + 600] *= np.linspace(1, 0, 600)[:, None]
MIX[i + 600:int(S[7] * SR)] = 0
put(kit.hit("bdrum_big"), S[7], 0.6)

# ---------------------------------------------------------------- logo: maqsum dance drop, oboe hook, tutti hit
L0 = S[-1] + 0.12
for k in range(6):                         # darbuka roll into the drop
    put(kit.hit("tek_open"), L0 - 0.5 + k * 0.083, 0.25 + 0.1 * k, 0.1, human=0)
MAQ = [(0, "doum", 1.0), (0.5, "tek_open", .42), (1.0, "ka", .5), (1.5, "tek_open", .42), (2, "doum", .9),
       (2.5, "ka", .5), (3, "tek_open", .42), (3.5, "tek", .8)]
for b in range(2):
    bt = L0 + b * 2
    for off, kind, g in MAQ:
        put(kit.hit(kind), bt + off * BEAT, g, 0.08)
    for e in range(8):
        put(kit.hit("tamb" if e % 2 == 0 else "tamb_soft"), bt + e * BEAT / 2, 0.35, -0.45)
    put(kit.hit("rim"), bt + BEAT, 0.3, 0.3); put(kit.hit("rim"), bt + 3 * BEAT, 0.3, 0.3)
    for q, d in enumerate((0, 0, 4, 1)):
        put(cbass.note(deg(d, -1), 115, 0.4), bt + q * BEAT, 1.1)
        put(tuba.note(deg(d, -1), 95, 0.3), bt + q * BEAT, 0.5)
    for q in (1, 3):
        chord_stab(hstac, (0, 2, 4), bt + q * BEAT, 95, 0.2, 0.45, -0.2)
HOOK = [7, 6, 5, 4, 5, 4, 1, 0, 7, 6, 5, 4, 3, 2, 1, 0]
for e, d in enumerate(HOOK):
    put(oboe.note(deg(d, 1), 110, BEAT * 0.4, 0.05), L0 + e * BEAT / 2, 0.7, 0.15)
    put(clar.note(deg(d, 0), 100, BEAT * 0.4, 0.05), L0 + e * BEAT / 2, 0.35, 0.25)
put(kit.hit("crash"), L0, 0.45, -0.3)
hit = L0 + 4
put(kit.hit("bdrum_big"), hit, 0.9, human=0)
put(kit.hit("timp", -3), hit, 1.6, human=0)
put(kit.hit("bdrum_big"), hit + 0.004, 0.6, human=0)
put(kit.hit("crash"), hit, 0.6, 0.3, human=0)
put(kit.hit("doum"), hit, 1.0, human=0)
for inst, oc, g in ((tpt, 0, 0.6), (hstac, -1, 0.6), (tuba, -1, 0.7), (cbass, -1, 1.0), (bsn, -1, 0.6)):
    chord_stab(inst, (0, 2, 4) if inst not in (tuba, cbass) else (0,), hit, 120, 0.35, g, 0.0, oc)
put(violin.note(deg(7, 1), 100, 0.15), hit + 0.55, 0.5, 0.4, human=0)   # the comic "plink" at the end

# ---------------------------------------------------------------- room, master
n = int(SR * 2.4); tt = np.arange(n) / SR
for c, seed in ((0, 3), (1, 4)):
    r = np.random.default_rng(seed)
    ir = r.standard_normal(n) * np.exp(-tt / 0.62)
    ir = signal.sosfilt(signal.butter(2, 4500, "low", fs=SR, output="sos"), ir)
    ir[:int(0.03 * SR)] = 0
    for d, g in zip(r.uniform(0.008, 0.03, 8), np.linspace(0.6, 0.25, 8)):   # early reflections
        ir[int(d * SR)] += g * np.sqrt(np.sum(ir ** 2)) * 0.05
    ir /= np.sqrt(np.sum(ir ** 2))
    MIX[:, c] = MIX[:, c] * 0.86 + signal.fftconvolve(MIX[:, c], ir)[:N] * 0.24
MIX = signal.sosfilt(signal.butter(2, 35, "high", fs=SR, output="sos"), MIX, axis=0)
MIX = 0.55 * MIX + 0.45 * signal.sosfilt(signal.butter(2, 6500, "low", fs=SR, output="sos"), MIX, axis=0)  # soft top
ref = MIX[int(S[2] * SR):int(S[6] * SR)]
MIX *= 10 ** (-18 / 20) / np.sqrt(np.mean(ref ** 2))
MIX = np.tanh(MIX / 0.8) * 0.8
MIX = MIX[:int(END * SR)]
fade = int(0.3 * SR)
MIX[-fade:] *= np.linspace(1, 0, fade)[:, None]
wavfile.write(out, SR, (MIX * 32767).astype(np.int16))
print(out, f"{len(MIX) / SR:.1f}s")
