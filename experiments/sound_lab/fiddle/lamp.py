#!/usr/bin/env python3
"""The Last Lamp (Sean, 2026-12-08: "something like this song", a three-cello score he sent, with the
brief): "slow and sorrowful, in 5/4 time at about 68 BPM, so it sways unevenly. Very quiet throughout
(pianissimo), fading to near silence at the end. It begins with a lone fiddle playing a simple melody of
long held notes, each phrase ending with a small rising step. After two bars a low cello enters
underneath with its own slow held line; two bars later a second cello adds a soft, deep bass. Mostly
stillness ... Warm, worn, close-up ... an empty wooden room late at night. No drums, no vocals. About
1 minute 45 seconds, ending by settling on repeated held notes that fade out."

    python3 experiments/sound_lab/fiddle/lamp.py [--out=...wav]

**Our own piece**, in the manner asked for, not the score's notes: G minor (the score is in another key),
24 bars of 5/4 at 68 a minute (~4.4 s a bar). Each bar the fiddle holds a note three or four beats and
steps up at its end; the harmony moves a chord a bar (G minor, E flat, B flat, C minor, F, D, an A flat
once, near the end); the middle cello holds a chord tone a bar, now and then a step; the low cello the
roots, an open G or C left to ring. From bar 19, all three settle and repeat: the fiddle's D, the
cello's B flat, the bass's G, a bow each bar, fading away.

**The cellos** are bowed.py's strings tuned C2 G2 D3 A3 on a bigger body (`body_scale` 0.4: the air
mode near 110 Hz, the wood's main modes near 180-220, the bridge's hill near 1 kHz; the high-pass at
30 Hz, not the fiddle's 70; below ~180 Hz lifted ~8 dB, the low notes' fundamentals, which the scaled
fiddle body left 10-17 dB under their second partial). **How they play:** one bow a bar, as the score's slurs (a same-pitch note
tied on, not re-struck); slow bows swelling through the bar; vibrato late and slow on held stopped notes
(the bass's open strings left plain); each bar's chord change a few ms apart between the players; the
time breathing a little bar to bar and broadening into the end. Pianissimo: light, slow bows a little
off the bridge (sul tasto), the dynamics a bar at a time (a swell through bars 10-13, the last six
dying to near nothing). **The room:** close, an empty wooden room (~1.4 s), a little darkened (worn);
the fiddle a little left, the cellos right of it.
"""
import os
import random
import sys

import numpy as np
from scipy.signal import butter, fftconvolve, lfilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bowed  # noqa: E402
import common  # noqa: E402
import sections  # noqa: E402
import tune  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
SR = common.SR
BEAT = 60.0 / 68.0
LEAD = 0.5
CELLO = {"C": 36, "G": 43, "D": 50, "A": 57}

# a bar each: [(midi, beats)], five beats a bar
FIDDLE = [[(74, 4), (75, 1)], [(74, 3), (72, 1), (74, 1)], [(70, 4), (72, 1)], [(74, 3), (75, 1), (77, 1)],
          [(75, 4), (74, 1)], [(72, 3), (74, 1), (75, 1)], [(74, 5)], [(67, 3), (69, 1), (70, 1)],
          [(72, 4), (74, 1)], [(75, 3), (77, 1), (79, 1)], [(77, 4), (75, 1)], [(74, 3), (75, 1), (78, 1)],
          [(79, 4), (77, 1)], [(75, 3), (74, 1), (75, 1)], [(72, 4), (74, 1)], [(70, 3), (69, 1), (70, 1)],
          [(69, 5)], [(70, 3), (72, 1), (74, 1)]] + [[(74, 5)]] * 6
CELLO1 = [None, None, [(55, 5)], [(53, 5)], [(55, 4), (57, 1)], [(57, 5)], [(53, 5)], [(55, 5)],
          [(55, 4), (57, 1)], [(58, 5)], [(57, 5)], [(54, 5)], [(55, 5)], [(55, 5)], [(56, 5)], [(55, 5)],
          [(54, 5)], [(55, 5)]] + [[(58, 5)]] * 6
CELLO2 = [None] * 4 + [[(48, 4), (50, 1)], [(41, 5)], [(46, 4), (48, 1)], [(43, 5)], [(48, 4), (50, 1)],
                       [(39, 5)], [(41, 5)], [(38, 5)], [(43, 5)], [(36, 5)], [(44, 5)], [(43, 5)], [(38, 5)],
                       [(43, 5)]] + [[(43, 5)]] * 6
# the mix's loudness a bar (LUFS): the arc the whole follows
ARC = [-26, -25, -23, -22, -21, -21, -21, -21, -20.5, -19.5, -19, -19, -19.5, -20.5, -21, -21, -21, -21.5,
       -22.5, -24, -26.5, -29.5, -33, -37]
# how loud each bar is (0-1): pp, a swell through the middle, dying away over the last six
DYN = [0.4, 0.42, 0.45, 0.5, 0.55, 0.5, 0.48, 0.45, 0.5, 0.58, 0.62, 0.6, 0.58, 0.52, 0.5, 0.48, 0.45, 0.42,
       0.38, 0.32, 0.26, 0.2, 0.15, 0.1]


def bar_times(seed=1882, bars=None, beat=None, broaden=None):
    """Each bar's start: 68 a minute (or `beat`), breathing a little bar to bar, broadening over the last
    four (or by `broaden`, a factor per bar)."""
    rnd = random.Random(seed)
    t, out = LEAD, []
    for b in range(bars or len(FIDDLE)):
        out.append(t)
        f = 1.0 + rnd.uniform(-0.025, 0.025) + (broaden[b] if broaden else max(0, b - 19) * 0.03)
        t += 5 * (beat or BEAT) * f
    out.append(t)
    return out


def place_cello(midi, sing):
    """Highest string the note sits on (within seven semitones of it); a singing voice moves a held open
    note to the string below under the fourth finger, so it can have vibrato."""
    for s in ["A", "D", "G", "C"]:
        if 0 <= midi - CELLO[s] <= 7:
            if midi == CELLO[s] and sing and s != "C":
                lower = {"A": "D", "D": "G", "G": "C"}[s]
                return lower, 4
            return s, (0 if midi == CELLO[s] else max(1, min(4, (midi - CELLO[s] + 1) // 2)))
    raise ValueError(midi)


def place_fiddle(midi):
    s, f = tune.string_finger(midi)
    if f == 0 and s != "G":
        lower = {"E": "A", "A": "D", "D": "G"}[s]
        return lower, 4  # a held open note under the fourth finger, to sing
    return s, f


def part(bars, who, times, seed, dyns=None, title="The Last Lamp"):
    """The note data for one player (the format bowed.py plays): a bow a bar, same-pitch notes tied; a
    note written (midi, beats, under) has a double stop `under` it. Louder bars bow nearer the bridge."""
    dyns = dyns or DYN
    rnd = random.Random(seed)
    notes, strokes = [], []
    direction = "up"
    for b, bar in enumerate(bars):
        if not bar:
            continue
        t0, t1 = times[b], times[b + 1]
        beat = (t1 - t0) / 5
        lag = rnd.uniform(0.0, 0.03) if who != "fiddle" else rnd.uniform(-0.01, 0.01)
        # same pitch running on: tied (one note)
        merged = []
        for m, k, *ds in bar:
            if merged and merged[-1][0] == m and not ds:
                merged[-1] = (m, merged[-1][1] + k, merged[-1][2])
            else:
                merged.append((m, k, ds[0] if ds else None))
        direction = "down" if direction == "up" else "up"
        dyn = dyns[b]
        pos = round(0.13 - 0.03 * max(0.0, dyn - 0.5) / 0.5, 3)  # forte: nearer the bridge, brighter
        L = t1 - t0
        speed = round(0.55 / L * (0.55 + 0.7 * dyn), 3)
        st = {"index": len(strokes), "t0": round(t0 + lag, 4), "t1": round(t1 - 0.03, 4), "dir": direction,
              "strings": [], "pressure": 0.0, "speed": speed, "pos": pos,
              "shape": [(0.0, 0.55), (0.45, 1.0), (1.0, 0.7)], "rise": 0.15}
        strokes.append(st)
        u = 0.0
        for j, (m, k, under) in enumerate(merged):
            if who == "fiddle":
                s, f = place_fiddle(m)
            else:
                s, f = place_cello(m, sing=(who != "cello2"))
            if s not in st["strings"]:
                st["strings"].append(s)
            ts = t0 + lag + u * beat
            dur = k * beat + (0.03 if j == len(merged) - 1 else 0.0)
            if j == len(merged) - 1:
                dur = t1 - ts - 0.03 + 0.05
            held = k >= 3
            notes.append({"t": round(ts, 4), "dur": round(dur, 4), "midi": m,
                          "cents": 0.0 if f == 0 else round(rnd.gauss(0, 5.0), 1),
                          "string": s, "finger": f, "stroke": st["index"], "slur": j > 0, "bow": direction,
                          "pressure": round(0.12 + 0.25 * dyn + 0.25 * max(0.0, dyn - 0.6), 3), "accent": 0.05, "pos": pos, "speed": speed,
                          "slide_from": None, "slide_s": 0.0, "voice": "melody",
                          "vib": (round(rnd.uniform(10, 15), 1) if who == "fiddle" else round(rnd.uniform(12, 18), 1)) if held else 0.0,
                          "vib_hz": round(rnd.uniform(4.6, 5.2) if who != "fiddle" else rnd.uniform(5.0, 5.5), 2),
                          "vib_delay": 0.6, "vib_grow": 1.2})
            if j == 0 or notes[-2]["string"] != s:
                notes[-1]["f_rise"] = 0.12  # the bow settles onto the string, no bite
            if under is not None:
                mel = notes[-1]
                us, uf = (place_fiddle(under) if who == "fiddle" else place_cello(under, sing=False))
                if us == s:
                    us = {"E": "A", "A": "D", "D": "G", "G": "C"}[s]
                    uf = 4
                notes.append(dict(mel, midi=under, string=us, finger=uf, voice="double", vib=0.0,
                                  cents=0.0 if uf == 0 else round(-0.5 * mel["cents"], 1),
                                  pressure=round(mel["pressure"] * 0.8, 3), f_rise=0.12))
                if us not in st["strings"]:
                    st["strings"].append(us)
            u += k
        st["pressure"] = notes[-1]["pressure"]
    sc = {"tune": f"{title} ({who})", "notes": notes, "strokes": strokes,
          "length_s": round(max(n["t"] + n["dur"] for n in notes), 3),
          "player": {"vibrato_cents": 0.0, "wander_cents": 3.0}}
    if who != "fiddle":
        sc.update({"open": CELLO, "body_scale": 0.4, "highpass": 30})
    return sc


def by_ear(y, times, dyns=None):
    """The player balancing by ear: the model's body makes some notes boom (a note on one of its strong
    modes) and others thin, up to ~9 dB bar to bar, which a player evens out with the bow; so each bar is
    brought to the level its dynamics ask (DYN, ~10 dB from the quietest to the loudest), the change
    eased over a quarter second across the bar line. Returns the part at a fixed reference level."""
    n = len(y)
    g = np.ones(n)
    for b in range(len(times) - 1):
        i0, i1 = int(times[b] * SR), min(n, int(times[b + 1] * SR))
        seg = y[i0:i1]
        if i1 <= i0 or np.max(np.abs(seg)) < 1e-6:
            continue
        want = -20.0 + 20 * np.log10((dyns or DYN)[b] / 0.5) * 0.7
        g[i0:i1] = 10 ** (np.clip(want - common.loudness(seg, SR), -12, 30) / 20)
    k = int(0.25 * SR)
    g = np.convolve(np.pad(g, (k, k), mode="edge"), np.ones(k) / k, mode="same")[k:-k]
    return y * g


def play(piece, out):
    """A piece for fiddle and cellos: piece = {players {who: bars}, dyn, arc, beat, broaden, rt60, wet,
    predelay, title, levels, pan}; written to `out`."""
    import scipy.io.wavfile as wavfile
    nb = len(piece["players"]["fiddle"])
    times = bar_times(bars=nb, beat=piece.get("beat"), broaden=piece.get("broaden"))
    dyns = piece.get("dyn", DYN)
    tail = piece.get("tail", 3.5)
    n = int((times[-1] + tail) * SR)
    L, R = np.zeros(n), np.zeros(n)
    for i, (who, bars) in enumerate(piece["players"].items()):
        sc = part(bars, who, times, 1882 + i, dyns, piece.get("title", "The Last Lamp"))
        y = bowed.render(sc, SR, 1882 + i)
        if who != "fiddle":
            # the cello's low end: its fundamental under ~180 Hz up ~8 dB (the box's air and the room's
            # floor, which the scaled-down fiddle body leaves thin on the low notes)
            y = y + 1.5 * lfilter(*butter(2, 180 / (SR / 2)), y)
        y = np.concatenate([y, np.zeros(max(0, n - len(y)))])[:n]
        y = by_ear(y, times, dyns) * 10 ** (piece["levels"][who] / 20)
        th = (piece["pan"][who] + 1) * np.pi / 4
        L += np.cos(th) * y
        R += np.sin(th) * y
        print(f"rendered {who}")
    rng = np.random.default_rng(1882)
    irl, irr = sections.room_ir(SR, rng, rt60=piece.get("rt60", 1.4))
    pre = np.zeros(int(piece.get("predelay", 0.0) * SR))
    irl, irr = np.concatenate([pre, irl]), np.concatenate([pre, irr])
    wet = 10 ** (piece.get("wet", -10) / 20)
    y = np.stack([L + wet * fftconvolve(L, irl)[:n], R + wet * fftconvolve(R, irr)[:n]], axis=1)
    y = lfilter(*butter(1, 6500 / (SR / 2)), y, axis=0)  # worn: a little darkened
    # the whole, bar by bar, to the arc (an engineer riding the fader)
    arc = piece.get("arc", ARC)
    g = np.ones(n)
    for b in range(len(times) - 1):
        i0, i1 = int(times[b] * SR), int(times[b + 1] * SR)
        g[i0:i1] = 10 ** ((arc[b] - common.loudness(y[i0:i1].mean(axis=1), SR)) / 20)
    g[:int(times[0] * SR)] = g[int(times[0] * SR)]
    g[int(times[-1] * SR):] = g[int(times[-1] * SR) - 1]
    k = int(0.4 * SR)
    g = np.convolve(np.pad(g, (k, k), mode="edge"), np.ones(k) / k, mode="same")[k:-k]
    kk = np.arange(n) / SR
    g *= np.clip((n / SR - kk) / (n / SR - times[-1]), 0, 1)  # and the last ring let go to nothing
    y *= g[:, None]
    if np.max(np.abs(y)) > 10 ** (-1 / 20):  # a loud peak (First Light's): held under -1 dBFS, nothing else
        import places
        y = places.level_and_limit(y, SR, common.loudness(y.mean(axis=1), SR))
    wavfile.write(out, SR, (np.clip(y, -1, 1) * 32767).astype(np.int16))
    print(f"{out}: {n / SR:.1f} s, {common.loudness(y.mean(axis=1), SR):.1f} LUFS, "
          f"peak {20 * np.log10(np.max(np.abs(y))):.1f} dBFS")
    return times


def main():
    opt = {a.split("=")[0][2:]: a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--") and "=" in a}
    piece = {"players": {"fiddle": FIDDLE, "cello1": CELLO1, "cello2": CELLO2},
             "levels": {"fiddle": 0.0, "cello1": -2.5, "cello2": -3.0},
             "pan": {"fiddle": -0.3, "cello1": 0.25, "cello2": 0.1}}
    play(piece, opt.get("out", os.path.join(common.BUILD, "dry", "last_lamp.wav")))


if __name__ == "__main__":
    main()
