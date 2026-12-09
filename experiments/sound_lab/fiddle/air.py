#!/usr/bin/env python3
"""The main theme (Sean, 2026-12-08): "a sad, slow solo fiddle, completely alone ... a simple,
heartbroken melody played with feeling and freedom (rubato), lots of space between phrases, long held
notes with a little vibrato, a few gentle double stops ... one man playing for himself in an empty
wooden saloon late at night, a little rough and human ... D minor, around 60 BPM ... under 2 minutes,
with an ending that can loop back to the start."

    python3 experiments/sound_lab/fiddle/air.py [--out=...wav] [--seed=N]

**The tune** is our own ("The Empty Room"): five phrases, each a breath. The first two state it (down
from D to A, then the answer that comes home to D); the third and fourth climb to the top of the fiddle's
first position and break there (A, then B flat, the cry), and fall back to the open A and E, a bare
fifth; the last is the first again, quieter, going all the way down to the low D under the open A. Its
last note's tail runs over the loop's end into the start, so the file loops without a seam.

**How he plays it** (the note data bowed.py plays, written here rather than by tune.arrange, whose
rules are a dance's): the beat at ~60 a minute but free: each phrase pushes a little through its middle
and holds back into its end, the last note held longer (a fermata), every note a few per cent off; a
silence between phrases, the bow off the string, the open strings ringing on. Slow bows (~0.15-0.3 m/s)
a little further from the bridge than the dance tunes (warmer, less bite), each held note swelling and
easing (the stroke's `shape`); the short notes slurred in pairs. Vibrato only on held, stopped notes:
late, slow-ish (~5.2 Hz) and growing as the note is held; a held note an open string would take is put
on the string below under the fourth finger, so it can sing (as fiddlers do), except the phrase ends that
want the bare open fifth. A few double stops: a sixth under the held D and F, open fifths at the ends.
Rough: the fingers land a few cents off (s.d. 7), a couple of slides up into the high notes, the
bow digs in harder at the top.
**The room:** close to him, in an empty wooden room (the saloon after hours, ~1.3 s), the room a little
behind the fiddle; stereo from the room alone.
"""
import json
import os
import random
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bowed  # noqa: E402
import common  # noqa: E402
import tune  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
BEAT = 1.0  # s: 60 a minute
LEAD = 0.6  # s of silence before the first note (and so before the loop comes round)

# phrases: (notes, breath after in s, loudness 0-1); a note (midi, beats, options)
# options: s slurred to the note before; ds a double stop under it (midi); open keep an open string;
# slide the pitch it slides up from; dig the bow leans in
PHRASES = [
    ([(69, 1, {}), (74, 2.5, {}), (76, 0.5, {"s": 1}), (77, 1, {}),
      (76, 1.5, {}), (74, 0.5, {"s": 1}), (72, 1, {}), (69, 1, {}),
      (70, 2, {}), (69, 1, {}), (67, 1, {}),
      (69, 4, {"open": 1, "ds": 62})], 1.3, 0.35),
    ([(69, 1, {}), (74, 2.5, {}), (76, 0.5, {"s": 1}), (77, 1, {}),
      (79, 1.5, {}), (77, 0.5, {"s": 1}), (76, 1, {}), (74, 1, {}),
      (73, 1, {}), (74, 1, {}), (76, 1, {}), (69, 1, {}),
      (74, 4, {"ds": 65})], 1.6, 0.45),
    ([(77, 2, {"slide": 74}), (79, 1, {}), (81, 1, {}),
      (81, 3, {"dig": 1}), (79, 0.5, {}), (77, 0.5, {"s": 1}),
      (76, 1.5, {}), (77, 0.5, {"s": 1}), (79, 1, {}), (72, 1, {}),
      (77, 4, {"ds": 69})], 1.0, 0.7),
    ([(82, 2, {"slide": 81, "dig": 1}), (81, 1, {}), (79, 1, {}),
      (77, 1.5, {}), (76, 0.5, {"s": 1}), (74, 1, {}), (77, 1, {}),
      (76, 2, {}), (74, 1, {}), (73, 1, {}),
      (69, 4, {"open": 1, "ds": 76})], 2.2, 0.6),
    ([(69, 1, {}), (74, 2.5, {}), (76, 0.5, {"s": 1}), (77, 1, {}),
      (76, 1.5, {}), (74, 0.5, {"s": 1}), (72, 1, {}), (69, 1, {}),
      (70, 2, {}), (67, 1, {}), (64, 1, {}),
      (65, 1, {}), (64, 1, {}), (62, 6, {"open": 1, "ds": 69})], 2.4, 0.3),
]
LOWER = {"E": "A", "A": "D", "D": "G"}


def place(midi, beats, opt):
    """String and finger: first position, but a held note an open string would take goes on the
    string below under the fourth finger (so it can have vibrato), unless the phrase wants it open."""
    s, f = tune.string_finger(midi)
    if f == 0 and beats >= 1.5 and not opt.get("open") and s in LOWER:
        lo = LOWER[s]
        if midi - common.OPEN[lo] == 7:
            return lo, 4
    return s, f


def arrange(seed=1882, phrases=None, beat=None, title="The Empty Room", source=None, ds_voice="drone"):
    """The note data (bowed.py's) for `phrases` (default this file's PHRASES) at `beat` s a beat."""
    rnd = random.Random(seed)
    BEAT = beat or globals()["BEAT"]
    notes, strokes = [], []
    t = LEAD
    direction = "up"
    for pi, (phrase, breath, loud) in enumerate(phrases or PHRASES):
        total = sum(b for _, b, _ in phrase)
        pos = 0.0
        direction = "up"  # each phrase starts on a fresh down bow
        for k, (midi, beats, opt) in enumerate(phrase):
            x = (pos + beats / 2) / total
            # rubato: a push through the middle of the phrase, held back into its end
            f = 1.06 - 0.10 * np.sin(np.pi * x) + 0.22 * x ** 4
            f *= rnd.uniform(0.95, 1.05)
            last = k == len(phrase) - 1
            if last:
                f *= 1.35  # the fermata
            if k == 0 and beats <= 1:
                f *= 1.1   # the pickup, taken gently
            dur = beats * BEAT * f
            s, fing = place(midi, beats, opt)
            slur = bool(opt.get("s"))
            if not slur:
                direction = "down" if direction == "up" else "up"
                strokes.append({"index": len(strokes), "t0": t, "t1": t + dur, "dir": direction,
                                "strings": [s], "pressure": 0.0, "speed": 0.0, "pos": 0.0})
            st = strokes[-1]
            st["t1"] = t + dur
            if s not in st["strings"]:
                st["strings"].append(s)
            # the phrase's dynamics: loudest a little past its middle
            arc = 0.75 + 0.35 * np.sin(np.pi * min(1.0, x * 1.15))
            pressure = float(np.clip(loud * arc * rnd.uniform(0.9, 1.1), 0.08, 1.0))
            accent = 0.8 if opt.get("dig") else (0.25 if not slur else 0.1)
            cents = 0.0 if fing == 0 else round(rnd.gauss(0.0, 7.0), 1)
            n = {"t": round(t + rnd.uniform(-0.01, 0.01), 4), "dur": round(dur, 4), "midi": midi, "cents": cents,
                 "string": s, "finger": fing, "stroke": st["index"], "slur": slur, "bow": st["dir"],
                 "pressure": round(pressure, 3), "accent": accent, "pos": 0.0, "speed": 0.0,
                 "slide_from": opt.get("slide"), "slide_s": 0.22 if opt.get("slide") else 0.0,
                 "voice": "melody", "phrase": pi,
                 "vib": round(rnd.uniform(12, 18), 1) if dur >= 1.2 else 6.0,
                 "vib_hz": round(rnd.uniform(5.0, 5.5), 2), "vib_delay": 0.35, "vib_grow": 0.9}
            if last:
                n["dur"] = round(dur + 0.4, 4)  # he lets the last note go as the bow lifts
            notes.append(n)
            if opt.get("ds"):
                ds, df = tune.string_finger(opt["ds"])
                if ds == s:  # both on one string: the lower note goes to the string below
                    ds = LOWER[s]
                    df = 4
                d = dict(n, midi=opt["ds"], string=ds, finger=df, voice=ds_voice, vib=0.0,  # the softer share: under the tune
                         cents=0.0 if df == 0 else round(-0.5 * cents, 1),
                         pressure=round(pressure * 0.7, 3), slide_from=None, slide_s=0.0)
                notes.append(d)
                if ds not in st["strings"]:
                    st["strings"].append(ds)
            t += dur
            pos += beats
        t += breath
    loop_s = t  # where the loop comes round (the last breath counted, the first note's LEAD before it)
    for st in strokes:
        L = st["t1"] - st["t0"]
        mine = [n for n in notes if n["stroke"] == st["index"] and n["voice"] == "melody"]
        st["pressure"] = round(max(n["pressure"] for n in mine), 3)
        # slow bows: a long note ~0.15 m/s, a short one up to ~0.3, the louder phrases a little faster
        st["speed"] = round(min(0.3, 0.6 / max(L, 0.3)) * (0.8 + 0.4 * st["pressure"]), 3)
        st["pos"] = 0.125 if L > 1.2 else 0.11
        if L > 1.2:
            st["shape"] = [(0.0, 0.75), (0.45, 1.0), (1.0, 0.55)]  # the swell, easing away
        st["t0"], st["t1"] = round(st["t0"], 4), round(st["t1"], 4)
        for n in notes:
            if n["stroke"] == st["index"]:
                n["speed"], n["pos"] = st["speed"], st["pos"]
                # the force by the bow's speed (Schelleng: slower bow, lighter arm), from the note's pressure
                n["pressure"] = round(n["pressure"] * (0.55 + 0.45 * st["speed"] / 0.3), 3)
    notes.sort(key=lambda n: (n["t"], n["voice"] != "melody"))
    return {"tune": title, "source": source or "Written for Salt Creek (2026): the main theme, a slow air for "
            "the fiddle alone; tune ours", "tempo_half_bpm": 30.0, "tuning": tune.STRINGS, "seed": seed,
            "player": {"vibrato_cents": 0.0, "wander_cents": 4.0},
            "loop_s": round(loop_s, 3), "length_s": round(max(n["t"] + n["dur"] for n in notes), 3),
            "notes": notes, "strokes": strokes}


def room(y, sr, seed=1882):
    """The empty saloon round him: close, the room a little behind (stereo from the room alone), and the
    loop: the tail past loop_s laid back over the start."""
    from scipy.signal import fftconvolve
    import sections
    rng = np.random.default_rng(seed)
    irl, irr = sections.room_ir(sr, rng, rt60=1.3)
    wet = 10 ** (-11 / 20)
    return np.stack([y + wet * fftconvolve(y, irl)[:len(y)], y + wet * fftconvolve(y, irr)[:len(y)]], axis=1)


def main():
    import scipy.io.wavfile as wavfile
    opt = {a.split("=")[0][2:]: a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--") and "=" in a}
    seed = int(opt.get("seed", 1882))
    sc = arrange(seed)
    json.dump(sc, open(os.path.join(HERE, "empty_room.json"), "w"), indent=1)
    sr = common.SR
    y = bowed.render(sc, sr, seed)
    n = int(sc["loop_s"] * sr)
    y = np.concatenate([y, np.zeros(max(0, n + 3 * sr - len(y)))])
    st = room(y, sr, seed)
    loop = st[:n].copy()
    tail = st[n:]
    loop[:len(tail)] += tail[:n]  # the last note's ring and the room's tail carry on into the start
    loop *= 10 ** ((-16.0 - common.loudness(loop.mean(axis=1), sr)) / 20)
    peak = np.max(np.abs(loop))
    if peak > 10 ** (-1 / 20):
        loop *= 10 ** (-1 / 20) / peak
    out = opt.get("out", os.path.join(common.BUILD, "dry", "empty_room.wav"))
    os.makedirs(os.path.dirname(out), exist_ok=True)
    wavfile.write(out, sr, (np.clip(loop, -1, 1) * 32767).astype(np.int16))
    mel = [x for x in sc["notes"] if x["voice"] == "melody"]
    print(f"{out}: {sc['tune']}, {len(mel)} notes, loop {sc['loop_s']:.1f} s, "
          f"{common.loudness(loop.mean(axis=1), sr):.1f} LUFS, peak {20 * np.log10(np.max(np.abs(loop))):.1f} dBFS")


if __name__ == "__main__":
    main()
