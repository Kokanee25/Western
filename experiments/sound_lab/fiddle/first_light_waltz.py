#!/usr/bin/env python3
"""First Light, the fiddler's waltz (Sean, 2026-12-09: "do the solo fiddle waltz version"): the score's
tune as the town's own lone fiddler might play it in the saloon at night, so it can be heard in the world
and come back as the full score at the moment that matters.

    python3 experiments/sound_lab/fiddle/first_light_waltz.py [--out=...wav]

**The arrangement:** first_light.FIDDLE's tune, its 5/4 bars each laid out as two bars of a slow 3/4
(the bar's first note held a beat longer, so its step up falls on the second bar's last beat and leads
into the next, as a waltz lament's pickups do), at ~84 a minute; the 1880s had waltzes and laments, not
5/4. A phrase is two of the score's bars (four of the waltz's), with a breath after it. With no cellos,
the fiddle carries the chords itself: a double stop under each phrase's held note, a note of the bar's
chord on the string below (G over E flat for C minor (the A flat bar left single: its under note rang over the tune), D over G, the sixth
under A flat, and at the end E over C, the major third of first light), kept under the tune (the lower
string's note at a fifth of its share: the body favours the lower strings, which buried the tune).
**How he plays it:** air.py's slow-air player (free time, each phrase pushing through its middle and
holding back at its end, slow bows swelling, vibrato late and growing, fingers a little off), the
phrases louder through the climb and digging in at its top (bar 21's B flat over E flat), then the turn,
then the C major ending, soft, with a long breath before it. Close, in the empty saloon (~1.3 s).
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import air  # noqa: E402
import bowed  # noqa: E402
import common  # noqa: E402
import first_light  # noqa: E402

BEAT = 60.0 / 84.0
# the chord tone under each score bar's held note (its first note), by bar (1-based); none where it walks
UNDER = {2: 75, 6: 67, 10: 72, 12: 74, 14: 65, 16: 74, 18: 75, 19: 72, 20: 74, 23: 72, 24: 65,
         25: 72, 26: 67, 27: 72, 28: 72}
# phrases: (score bars, breath after in s, loudness 0-1), with the bars that dig in
PHRASES = [((1, 2), 1.0, 0.32), ((3, 4), 1.1, 0.36), ((5, 6), 1.0, 0.4), ((7, 8), 1.3, 0.38),
           ((9, 10), 0.9, 0.45), ((11, 12), 0.9, 0.5), ((13, 14), 1.2, 0.45),
           ((15, 16), 0.5, 0.55), ((17, 18), 0.5, 0.65), ((19, 20), 0.4, 0.75), ((21, 22), 0.8, 0.95),
           ((23, 24), 1.8, 0.6), ((25, 26), 0.9, 0.35), ((27, 28), 2.5, 0.22)]
DIG = {20, 21}
# each phrase's level (dB): the climb louder, the light soft (on top of the bow's own dynamics)
LEVELS = [-6, -5.5, -5, -5, -4, -3.5, -4, -2.5, -1.5, -0.5, 0, -2, -6, -9]


def phrases():
    out = []
    for (b0, b1), breath, loud in PHRASES:
        notes = []
        for b in range(b0, b1 + 1):
            bar = first_light.FIDDLE[b - 1]
            for j, (m, k, *ds) in enumerate(bar):
                opt = {}
                if j == 0:
                    k += 1  # 5/4 into two bars of 3/4: the held note a beat longer
                    under = ds[0] if ds else UNDER.get(b)
                    if under is not None:
                        opt["ds"] = under
                    if b in DIG:
                        opt["dig"] = 1
                elif j == len(bar) - 1 and len(bar) == 3:
                    opt["s"] = 1  # the bar's two steps in one bow
                elif ds:
                    opt["ds"] = ds[0]
                notes.append((m, k, opt))
        out.append((notes, breath, loud))
    return out


def main():
    import scipy.io.wavfile as wavfile
    opt = {a.split("=")[0][2:]: a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--") and "=" in a}
    sc = air.arrange(1882, phrases(), BEAT, "First Light (the fiddler's waltz)",
                     "Written for Salt Creek (2026): First Light's tune for the fiddle alone, as a slow waltz",
                     ds_voice="under")  # the double stops under the tune, not over it
    sr = common.SR
    y = bowed.render(sc, sr, 1882)
    y = np.concatenate([y, np.zeros(3 * sr)])
    # each phrase to its level, eased over the breaths
    g = np.full(len(y), 10 ** (LEVELS[-1] / 20))
    mel = [n for n in sc["notes"] if n["voice"] == "melody"]
    for p in range(len(PHRASES)):
        mine = [n for n in mel if n["phrase"] == p]
        nxt = [n for n in mel if n["phrase"] == p + 1]
        i0 = 0 if p == 0 else int(mine[0]["t"] * sr)
        i1 = int(nxt[0]["t"] * sr) if nxt else len(y)
        g[i0:i1] = 10 ** (LEVELS[p] / 20)
    k = int(0.6 * sr)
    g = np.convolve(np.pad(g, (k, k), mode="edge"), np.ones(k) / k, mode="same")[k:-k]
    st = air.room(y * g, sr)
    st *= 10 ** ((-16.0 - common.loudness(st.mean(axis=1), sr)) / 20)
    peak = np.max(np.abs(st))
    if peak > 10 ** (-1 / 20):
        st *= 10 ** (-1 / 20) / peak
    tail = np.arange(len(st)) / sr
    end = mel[-1]["t"] + mel[-1]["dur"] + 2.5
    st *= np.clip((end - tail) / 1.0, 0, 1)[:, None]
    st = st[: int(end * sr)]
    out = opt.get("out", os.path.join(common.BUILD, "dry", "first_light_waltz.wav"))
    wavfile.write(out, sr, (np.clip(st, -1, 1) * 32767).astype(np.int16))
    print(f"{out}: {len(mel)} notes, {len(st) / sr:.1f} s, {common.loudness(st.mean(axis=1), sr):.1f} LUFS, "
          f"peak {20 * np.log10(np.max(np.abs(st))):.1f} dBFS")


if __name__ == "__main__":
    main()
