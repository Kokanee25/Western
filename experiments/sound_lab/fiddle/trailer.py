#!/usr/bin/env python3
"""The trailer cue (Sean, 2026-12-08): 72 s, 120 a minute, 4/4, D: "an 1880s frontier saloon band
playing a fast, rowdy payday-night reel with modern trailer energy", to a timeline:

    0:00-0:02 four heavy boot stomps, nothing else
    0:02      the whole band slams in on the downbeat
    0:02-0:30 the reel (tunes/payday_trailer.abc, our own), a strong accent on every bar (every 2 s)
    0:30-0:50 the build: a step up (E), the fiddle in double time, the kick on every beat, the stomps harder
    0:50-1:02 full tilt: the fiddle racing, everyone stomping
    1:02      cut dead, mid-phrase (the score runs on past it; nothing rings on, the room cut too)
    1:02-1:06 silence
    1:06-1:12 one long low fiddle note, fading out by 1:12

    python3 experiments/sound_lab/fiddle/trailer.py [--out=...wav]

The band: fiddle (bowed.py, the sixteenths sawn a bow each), banjo (three-finger rolls), the saloon
upright (piano.py accompanying, oom-pah, further out of tune than the bench's: the honky-tonk), upright
bass (driving), a bass drum (drums.py, the snare silent). The crowd's boots on the boards (`boot`):
heel strikes on a plank floor, heard in the room (the boards' knock as well as the joists' thump); a
dozen people on the beat through the reel, two dozen through the build (on every beat), forty-odd at full
tilt with the off-beats; the first beat of every bar the heaviest (the cut points). No hand claps (Sean,
2026-11-16: the lab's clap "sounds horrible"; to come back only once it doesn't). A packed wooden room
(~0.9 s), the band across the stage, the bus pushed loud (sections.glue_and_limit).
"""
import json
import os
import sys

import numpy as np
from scipy.signal import butter, fftconvolve, lfilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import banjo  # noqa: E402
import bass  # noqa: E402
import bowed  # noqa: E402
import common  # noqa: E402
import drums  # noqa: E402
import piano  # noqa: E402
import rhythm  # noqa: E402
import sections  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
SR = common.SR
IN, BUILD_AT, FULL_AT, CUT, TITLE, END = 2.0, 30.0, 50.0, 62.0, 66.0, 72.0
LEVELS = {"fiddle": 0.0, "banjo": -3.0, "piano": -4.0, "bass": -2.0, "kick": -1.0, "boots": -4.0}
PAN = {"fiddle": -0.1, "banjo": 0.5, "piano": -0.5, "bass": 0.0, "kick": 0.0}


def boot(rng, heavy=1.0):
    """A boot heel on plank floor: the plank's knock (a burst through the boards' modes, 150-1200 Hz),
    the joists' thump under it (60-110 Hz), and the heel's own crack, brief."""
    n = int(0.3 * SR)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for f, d, a in ((rng.uniform(62, 75), 0.07, 1.0), (rng.uniform(95, 115), 0.05, 0.6)):
        y += a * np.exp(-t / d) * np.sin(2 * np.pi * f * t) * (1 - np.exp(-t / 0.002))
    for _ in range(6):  # the plank's own modes
        f = rng.uniform(150, 1200)
        y += rng.uniform(0.15, 0.4) * np.exp(-t / rng.uniform(0.015, 0.04)) * np.sin(2 * np.pi * f * t + rng.uniform(0, 6))
    L = int(0.006 * SR)
    crack = rng.standard_normal(L) * np.exp(-np.arange(L) / (0.0012 * SR))
    crack = lfilter(*butter(2, [1500 / (SR / 2), 5000 / (SR / 2)], "band"), crack)
    y[:L] += 0.35 * heavy * crack / (np.max(np.abs(crack)) + 1e-12)
    return heavy * y / np.max(np.abs(y))


def crowd_boots(times, people, rng, n, weight=1.0, spread=0.016):
    """`people` boots on each time, a little early or late."""
    bank = [boot(rng) for _ in range(20)]
    y = np.zeros(n)
    for t in times:
        for _ in range(people):
            b = bank[rng.integers(len(bank))]
            i = int((t + rng.normal(0, spread)) * SR)
            if 0 <= i < n:
                seg = y[i:i + len(b)]
                seg += weight * rng.uniform(0.5, 1.0) * b[:len(seg)]
    return y


def band_parts(sc):
    drums.SNARE = 0.0
    piano.STYLE, piano.MELODY, piano.OUT_OF_TUNE = "oompah", False, 12.0
    banjo.strings("modern")
    bass.STYLE = "drive"
    parts = {"fiddle": bowed.render(sc), "banjo": banjo.render(banjo.arrange_rolls(sc)),
             "piano": piano.render(piano.arrange(sc)), "bass": bass.render(bass.arrange(sc))}
    drums.STYLE = "stomp"
    parts["kick2"] = drums.render(drums.arrange(sc))  # the reel: the kick on 1 and 3
    drums.STYLE = "four"
    parts["kick4"] = drums.render(drums.arrange(sc))  # the build on: every beat
    return parts


def title_note(seed=1882):
    """1:06-1:12: one long low note, the D on the G string under the fourth finger, a slow bow swelling
    in and dying away, a slow wide vibrato coming in late; an empty room's long tail."""
    t0, dur = 0.05, 5.6
    st = {"index": 0, "t0": t0, "t1": t0 + dur, "dir": "down", "strings": ["G"], "pressure": 0.3,
          "speed": 0.1, "pos": 0.13, "shape": [(0.0, 0.3), (0.3, 1.0), (0.7, 0.6), (1.0, 0.0)]}
    note = {"t": t0, "dur": dur, "midi": 62, "cents": -3.0, "string": "G", "finger": 4, "stroke": 0,
            "slur": False, "bow": "down", "pressure": 0.22, "accent": 0.0, "pos": 0.13, "speed": 0.1,
            "slide_from": None, "slide_s": 0.0, "voice": "melody", "vib": 14.0, "vib_hz": 4.8,
            "vib_delay": 0.8, "vib_grow": 1.5}
    sc = {"tune": "title", "notes": [note], "strokes": [st], "length_s": t0 + dur,
          "player": {"vibrato_cents": 0.0, "wander_cents": 3.0}}
    y = bowed.render(sc, SR, seed)
    rng = np.random.default_rng(seed)
    irl, irr = sections.room_ir(SR, rng, rt60=2.2)
    out = np.stack([y + 0.35 * fftconvolve(y, irl)[:len(y)], y + 0.35 * fftconvolve(y, irr)[:len(y)]], axis=1)
    m = int((END - TITLE) * SR)
    out = np.concatenate([out, np.zeros((max(0, m - len(out)), 2))])[:m]
    k = np.arange(m) / SR
    out *= np.clip((END - TITLE - 0.02 - k) / 1.5, 0, 1)[:, None]  # nothing left by 1:12
    return out


def main():
    import scipy.io.wavfile as wavfile
    opt = {a.split("=")[0][2:]: a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--") and "=" in a}
    sc = json.load(open(os.path.join(HERE, "payday_trailer.json")))
    when, _, _, _ = rhythm.grid(sc)
    starts = sc["bar_units"]
    shift = when(starts[1]) - IN  # the score's bar 1 lands at 0:02 exactly
    n = int(END * SR)
    cache = os.path.join(common.BUILD, "parts")
    os.makedirs(cache, exist_ok=True)
    parts = {}
    names = ["fiddle", "banjo", "piano", "bass", "kick2", "kick4"]
    if all(os.path.exists(os.path.join(cache, f"payday_trailer_{p}.wav")) for p in names) and "--fresh" not in sys.argv:
        parts = {p: common.read_wav(os.path.join(cache, f"payday_trailer_{p}.wav"))[1] for p in names}
    else:
        parts = band_parts(sc)
        for p, x in parts.items():
            common.write_wav(os.path.join(cache, f"payday_trailer_{p}.wav"), common.normalise(x))
        parts = {p: common.read_wav(os.path.join(cache, f"payday_trailer_{p}.wav"))[1] for p in names}

    def aligned(x):
        i = int(round(shift * SR))
        y = x[i:] if i >= 0 else np.concatenate([np.zeros(-i), x])
        return np.concatenate([y, np.zeros(max(0, n - len(y)))])[:n]

    k = np.arange(n) / SR
    band_on = ((k < CUT) * np.clip((k - (IN - 0.006)) / 0.006, 0, 1))  # in on the downbeat, nothing early
    # the build and full tilt lift the band (dB), on the bar line
    lift = np.where(k >= FULL_AT, 3.0, np.where(k >= BUILD_AT, 1.5, 0.0))
    L, R = np.zeros(n), np.zeros(n)
    for p in ["fiddle", "banjo", "piano", "bass"]:
        y = aligned(parts[p]) * band_on * 10 ** ((LEVELS[p] + lift) / 20)
        th = (PAN[p] + 1) * np.pi / 4
        L += np.cos(th) * y
        R += np.sin(th) * y
    kick = np.where(k < BUILD_AT, aligned(parts["kick2"]), aligned(parts["kick4"])) * band_on
    kick *= 10 ** ((LEVELS["kick"] + lift) / 20)
    L += kick / np.sqrt(2)
    R += kick / np.sqrt(2)
    band_rms = np.std(np.concatenate([L[band_on > 0.5], R[band_on > 0.5]]))
    # the boots: the count-in (four men, together, heavy), then the crowd
    rng = np.random.default_rng(1880)
    boots_l, boots_r = np.zeros(n), np.zeros(n)
    count = crowd_boots([0.0, 0.5, 1.0, 1.5], 4, rng, n, weight=1.0, spread=0.006)
    beat = 0.5
    reel1 = [IN + i * beat for i in range(int((BUILD_AT - IN) / beat)) if i % 4 == 0]
    reel = [IN + i * beat for i in range(int((BUILD_AT - IN) / beat)) if i % 4 == 2]
    build1 = [BUILD_AT + i * beat for i in range(int((FULL_AT - BUILD_AT) / beat)) if i % 4 == 0]
    build = [BUILD_AT + i * beat for i in range(int((FULL_AT - BUILD_AT) / beat)) if i % 4]
    full1 = [FULL_AT + i * beat for i in range(int((CUT - FULL_AT) / beat)) if i % 4 == 0]
    full = [FULL_AT + i * beat for i in range(int((CUT - FULL_AT) / beat)) if i % 4]
    offs = [FULL_AT + (i + 0.5) * beat for i in range(int((CUT - FULL_AT) / beat))]
    for ch in (boots_l, boots_r):
        ch += crowd_boots(reel1, 12, rng, n, 1.0) + crowd_boots(reel, 12, rng, n, 0.6)
        ch += crowd_boots(build1, 24, rng, n, 1.0) + crowd_boots(build, 24, rng, n, 0.7)
        ch += crowd_boots(full1, 44, rng, n, 1.0) + crowd_boots(full, 44, rng, n, 0.8) + crowd_boots(offs, 20, rng, n, 0.45)
    crowd_ref = np.std(boots_l[(k >= IN) & (k < BUILD_AT)]) + 1e-12
    g = 10 ** (LEVELS["boots"] / 20) * band_rms / crowd_ref
    boots_l = boots_l * g * band_on  # the crowd's first boots with the band, none early
    boots_r = boots_r * g * band_on
    count *= 1.6 * g * np.std(boots_l[(k >= IN) & (k < BUILD_AT)]) / (np.std(count[:int(IN * SR)]) + 1e-12) / g
    L += boots_l + count
    R += boots_r + count
    # the packed room, then the bus
    irl, irr = sections.room_ir(SR, rng, rt60=0.9)
    wet = 10 ** (-12 / 20)
    L2 = L + wet * fftconvolve(L, irl)[:n]
    R2 = R + wet * fftconvolve(R, irr)[:n]
    y = sections.glue_and_limit(np.stack([L2, R2], axis=1), SR, -9.5)
    # the bus flattens the level, so the climb is laid on after it: the reel 3 dB under full tilt, the
    # build 1.5 under, each step on its bar line
    climb = np.where(k >= FULL_AT, 0.0, np.where(k >= BUILD_AT, -1.5, -3.0))
    # the accent on every bar (the cut points): after the bus, the bar's first ~0.2 s left at full
    # level and the rest of the bar let down 3.5 dB (a modern trailer's pump; Sean's "strong accent
    # every 2 seconds"), so the downbeat stands out after the limiter
    since = np.where(k >= IN, (k - IN) % 2.0, 0.0)
    pump = np.where(k >= IN, -3.5 + 3.5 * np.exp(-np.maximum(since - 0.08, 0) / 0.12), 0.0)
    y *= (10 ** ((climb + pump) / 20))[:, None]
    # back up to loud after the pump (full tilt ~-10 LUFS), the peaks held under -1 dBFS
    import places
    full = (k >= FULL_AT) & (k < CUT)
    y = places.level_and_limit(y, SR, common.loudness(y.mean(axis=1), SR) + (-10.0 - common.loudness(y[full].mean(axis=1), SR)))
    # 1:02: cut dead (2 ms, no click), then silence
    c = int(CUT * SR)
    y[c - int(0.002 * SR):c] *= np.linspace(1, 0, int(0.002 * SR))[:, None]
    y[c:] = 0.0
    # 1:06-1:12: the title note, quiet against what came before
    tn = title_note()
    ref = common.loudness(y[int(IN * SR):c].mean(axis=1), SR)
    tn *= 10 ** ((ref - 9.0 - common.loudness(tn.mean(axis=1), SR)) / 20)
    y[int(TITLE * SR):int(TITLE * SR) + len(tn)] += tn
    out = opt.get("out", os.path.join(common.BUILD, "dry", "payday_trailer.wav"))
    wavfile.write(out, SR, (np.clip(y, -1, 1) * 32767).astype(np.int16))
    print(f"{out}: {len(y) / SR:.2f} s, band {ref:.1f} LUFS, peak {20 * np.log10(np.max(np.abs(y))):.1f} dBFS")


if __name__ == "__main__":
    main()
