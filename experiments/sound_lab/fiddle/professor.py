#!/usr/bin/env python3
"""Faster, Professor (Sean, 2026-12-17: Rush E is a 2021 piece and someone owns it; instead "it'd be
funny to see the piano player going nuts trying to play it"): our own piece for the saloon upright and
a pianist (a saloon's piano man was "the Professor") who can't keep up. A gag piece for the game: the
music is the man failing.

    python3 experiments/sound_lab/fiddle/professor.py [--out=...wav]

**What happens** (the tune and every note ours, made here):
1. **The polite waltz** (~0:00-0:15): a genteel tune in E, oom-pah-pah, as the Professor plays it when
   nobody's watching him.
2. **The push** (~0:15-0:32): the same tune again, each bar faster than the last; his right hand starts
   hammering each tune note twice, then three times.
3. **The E** (~0:32-0:52): he gives up the tune for the note itself: E after E in both hands, sixteenths,
   faster and faster, the tune's bits thrown in up an octave; and he starts to go wrong: missed keys, the
   key next door, his hands drifting apart, too hard, too soft.
4. **The impossible** (~0:52-1:03): the pedal down, sweeps up and down the keys with the flat of his hand,
   palm slams, E faster than fingers go; by now as many wrong notes as right ones and the left hand on its
   own clock.
5. **The collapse**: both forearms down on the keyboard, a string lets go (a twang, its pitch falling as it
   slackens), it all rings out. Silence. Then one small, sorry E at the top, and it's out of tune.

**How it's played:** piano.py's upright (the honky-tonk tuning, 12 cents a key), the events made here by
section, each humanised by how far gone he is (`wreck`, 0-1): timing scatter (5 ms to 35 ms), a key
missed (to 20%), the neighbouring key hit instead (to 35%) or as well (a smear), velocity wild; at full
tilt more notes a second (~30) than anyone plays. The room: a saloon, close (~0.9 s).
"""
import os
import sys

import numpy as np
from scipy.signal import butter, fftconvolve, lfilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common  # noqa: E402
import piano  # noqa: E402
import sections  # noqa: E402

SR = common.SR
E = {"E": [40, 44, 47], "A": [45, 49, 52], "B7": [47, 51, 54, 57], "C#m": [49, 52, 56]}
# the polite waltz: right hand (midi, beats) a bar of 3/4, the bar's chord
TUNE = [([(80, 2), (76, 1)], "E"), ([(83, 2), (80, 1)], "E"), ([(81, 1), (80, 1), (78, 1)], "B7"),
        ([(76, 2), (71, 1)], "E"), ([(73, 2), (76, 1)], "A"), ([(81, 2), (85, 1)], "A"),
        ([(83, 1), (81, 1), (78, 1)], "B7"), ([(76, 3)], "E")]


class Player:
    def __init__(self, seed=1882):
        self.rng = np.random.default_rng(seed)
        self.keys = []

    def hit(self, t, midi, dur, vel, wreck=0.0, hand="right"):
        """A key as he means it, and as it comes out: scattered, missed, the neighbour, both."""
        r = self.rng
        if r.random() < 0.2 * wreck ** 1.5:
            return  # missed it
        t = t + r.normal(0, 0.005 + 0.03 * wreck)
        vel = float(np.clip(vel * np.exp(r.normal(0, 0.05 + 0.35 * wreck)), 0.15, 1.0))
        m = midi
        if r.random() < 0.35 * wreck ** 1.3:
            m = midi + int(r.choice([-2, -1, 1, 2]))  # the key next door
        self.keys.append({"t": float(max(0.0, t)), "midi": int(np.clip(m, 21, 108)), "dur": dur, "vel": vel,
                          "hand": hand})
        if r.random() < 0.25 * wreck ** 1.2:  # and its neighbour too: a smear
            self.keys.append({"t": float(max(0.0, t + 0.004)), "midi": int(np.clip(m + r.choice([-1, 1]), 21, 108)),
                              "dur": dur, "vel": vel * 0.7, "hand": hand})


def waltz(p, t, bpm_from, bpm_to, repeats, wreck_from, wreck_to):
    """The tune once through, the tempo sliding bar by bar; the right hand strikes each tune note
    `repeats(bar)` times (1 polite, then 2, then 3: hammering it); oom-pah-pah under it."""
    pedal = []
    for b, (notes, ch) in enumerate(TUNE):
        x = b / (len(TUNE) - 1)
        bpm = bpm_from * (bpm_to / bpm_from) ** x
        beat = 60.0 / bpm
        wreck = wreck_from + (wreck_to - wreck_from) * x
        u = 0.0
        for m, k in notes:
            reps = repeats(b) if k <= 2 else 1
            step = k * beat / reps
            for j in range(reps):
                p.hit(t + u * beat + j * step, m, step * 0.9, 0.55 + 0.1 * (j == 0) + 0.15 * x, wreck)
                if k >= 2 and j == 0:
                    p.hit(t + u * beat + 0.006, m - 12, k * beat * 0.9, 0.4, wreck)  # the octave under, polite
            u += k
        root, chord = E[ch][0] - 12, E[ch]
        p.hit(t, root, beat * 0.9, 0.55, wreck, "left")
        for q in (1, 2):
            for c in chord:
                p.hit(t + q * beat + 0.004, c, beat * 0.5, 0.38, wreck, "left")
        pedal.append([t + 0.05, t + 3 * beat - 0.03])
        t += 3 * beat
    return t, pedal


def hammer(p, t, seconds, bpm_from, bpm_to, sub, wreck_from, wreck_to, tune_bits=True):
    """The E: both hands on E, `sub` notes a beat, the tempo climbing; every two beats a bit of the tune
    thrown in up the octave; the left hand's clock drifting from the right as he goes."""
    end = t + seconds
    k = 0
    drift = 0.0
    while t < end:
        x = 1 - (end - t) / seconds
        bpm = bpm_from + (bpm_to - bpm_from) * x
        step = 60.0 / bpm / sub
        wreck = wreck_from + (wreck_to - wreck_from) * x
        beat_pos = k % sub == 0
        if tune_bits and (k // sub) % 4 == 3 and k % sub in (0, 2):  # a bit of the tune, wildly
            m = int(p.rng.choice([80, 83, 85, 88]))
        else:
            m = 76 if k % 2 == 0 else 88  # E5 and E6, alternating
        p.hit(t, m, step * 0.8, 0.7 + 0.2 * beat_pos, wreck)
        drift += p.rng.normal(0, 0.002 * wreck) + 0.0008 * wreck
        if k % 2 == 0:
            p.hit(t + drift, 40 if k % 4 == 0 else 52, step * 1.6, 0.75 + 0.2 * beat_pos, wreck, "left")
        t += step
        k += 1
    return t


def impossible(p, t, seconds):
    """Past fingers: sweeps of the white keys with the flat of the hand, palm slams, E at ~30 a second,
    the pedal down. Returns the end time and the pedal span."""
    white = [m for m in range(36, 97) if m % 12 in (0, 2, 4, 5, 7, 9, 11)]
    t0, end = t, t + seconds
    up = True
    while t < end:
        x = (t - t0) / seconds
        what = p.rng.random()
        if what < 0.35:  # a sweep, up or down, ~35 keys a second
            run = white[10:] if up else white[::-1][:40]
            for j, m in enumerate(run[:int(p.rng.integers(14, 28))]):
                p.hit(t + j / 35.0, m, 0.08, 0.8 * (0.6 + 0.3 * x), 0.4)
            t += 0.55
            up = not up
        elif what < 0.6:  # palm slams: a fistful of keys, twice
            for _ in range(2):
                c = int(p.rng.integers(52, 84))
                for m in range(c, c + int(p.rng.integers(5, 9))):
                    p.hit(t, m, 0.25, 0.8 * (0.85 + 0.15 * x), 0.3)
                t += 0.22
        else:  # E faster than fingers: ~30 a second, both hands, crashing into each other
            for j in range(int(p.rng.integers(12, 24))):
                p.hit(t + j / 30.0, 76 if j % 2 == 0 else 64, 0.05, 0.64, 0.8)
                if j % 3 == 0:
                    p.hit(t + j / 30.0 + 0.01, 40, 0.1, 0.72, 0.8, "left")
            t += 0.6
    return t, [t0, t + 3.5]


def snap(sr, t0, n):
    """A string letting go: a bright twang whose pitch falls as the tension goes (~2 kHz down to a few
    hundred Hz in a tenth of a second), and the slack wire's buzz against its neighbours."""
    y = np.zeros(n)
    L = int(0.9 * sr)
    k = np.arange(L) / sr
    f = 300 + 1700 * np.exp(-k / 0.08)
    ph = 2 * np.pi * np.cumsum(f) / sr
    tw = sum(np.sin(h * ph) / h for h in range(1, 6)) * np.exp(-k / 0.25)
    rng = np.random.default_rng(7)
    buzz = lfilter(*butter(2, [800 / (sr / 2), 4000 / (sr / 2)], "band"), rng.standard_normal(L)) * np.exp(-k / 0.12)
    s = tw / np.max(np.abs(tw)) + 0.3 * buzz / np.max(np.abs(buzz))
    i = int(t0 * sr)
    y[i:i + L] += s[:n - i]
    return y


def main():
    import scipy.io.wavfile as wavfile
    opt = {a.split("=")[0][2:]: a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--") and "=" in a}
    p = Player()
    t = 0.4
    t, pedal = waltz(p, t, 104, 108, lambda b: 1, 0.0, 0.02)                           # 1. polite
    t, ped2 = waltz(p, t, 116, 190, lambda b: 1 if b < 2 else (2 if b < 5 else 3), 0.03, 0.2)  # 2. the push
    pedal += ped2
    t_e = t
    t = hammer(p, t, 20.0, 170, 250, 4, 0.2, 0.7)                                       # 3. the E
    t, ped3 = impossible(p, t, 11.0)                                                   # 4. impossible
    pedal.append(ped3)
    t_crash = t + 0.05
    # 5. both forearms, each landing elbow to wrist over ~40 ms (all at once was a spike the limiter
    # flattened, no louder than the frenzy before it)
    for j, m in enumerate(range(47, 27, -1)):
        p.hit(t_crash + 0.002 * j, m, 3.0, 1.0, 0.1, "left")
    for j, m in enumerate(range(70, 92)):
        p.hit(t_crash + 0.015 + 0.002 * j, m, 3.0, 1.0, 0.1)
    pedal.append([t_crash - 0.1, t_crash + 4.5])
    t_plink = t_crash + 6.5
    part = {"tune": "Faster, Professor", "keys": sorted(p.keys, key=lambda e: e["t"]), "pedal": pedal,
            "seed": 1880, "length_s": t_plink + 3.0}
    piano.OUT_OF_TUNE = 12.0
    y = piano.render(part)
    n = len(y)
    # the sorry last E, soft, and 40 cents flat (its own render, set at the waltz's level less 6 dB)
    last = np.zeros(n)
    piano.play_note(last, SR, np.random.default_rng(3), 88, t_plink, 1.2, 0.3, -40.0)
    last = fftconvolve(last, piano.board_ir(SR))[:n]
    i0, i1 = int(0.4 * SR), int(t_e * SR)
    j0, j1 = int(t_plink * SR), int((t_plink + 0.5) * SR)
    y = y + 0.5 * np.sqrt(np.mean(y[i0:i1] ** 2) / (np.mean(last[j0:j1] ** 2) + 1e-20)) * last
    y = y + 0.18 * np.max(np.abs(y)) * snap(SR, t_crash + 0.35, n)
    rng = np.random.default_rng(1880)
    irl, irr = sections.room_ir(SR, rng, rt60=0.9)
    wet = 10 ** (-12 / 20)
    st = np.stack([y + wet * fftconvolve(y, irl)[:n], y + wet * fftconvolve(y, irr)[:n]], axis=1)
    st *= 10 ** ((-14.0 - common.loudness(st.mean(axis=1), SR)) / 20)
    pk = np.max(np.abs(st))
    if pk > 10 ** (-1 / 20):
        import places
        st = places.level_and_limit(st, SR, -14.0)
    out = opt.get("out", os.path.join(common.BUILD, "dry", "faster_professor.wav"))
    os.makedirs(os.path.dirname(out), exist_ok=True)
    wavfile.write(out, SR, (np.clip(st, -1, 1) * 32767).astype(np.int16))
    print(f"{out}: {len(part['keys'])} keys, {n / SR:.1f} s; the E from {t_e:.1f} s, the crash {t_crash:.1f} s, "
          f"the last E {t_plink:.1f} s; {common.loudness(st.mean(axis=1), SR):.1f} LUFS")


if __name__ == "__main__":
    main()
