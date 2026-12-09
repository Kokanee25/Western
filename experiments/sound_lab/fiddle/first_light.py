#!/usr/bin/env python3
"""First Light (Sean, 2026-12-09, after The Last Lamp: "try again - similar idea - close to think of me
once and a while - moody, ambient, sad, with triumph"): our own piece, the score he likes for its manner
only (5/4, held notes ending on a small rising step, the voices coming in one by one, stillness), not
its notes.

    python3 experiments/sound_lab/fiddle/first_light.py [--out=...wav]

C minor, 28 bars of 5/4 at 66 a minute (~4.5 s a bar, ~2:10). **The night** (bars 1-14): the fiddle
alone on a held G stepping up to A flat, the tenor cello under it after two bars, the bass two bars
later; C minor, A flat, F minor, G, a chord a bar. **The climb** (15-22): a third cello comes in, the bass
leaps up its octaves, the harmony walks up A flat, B flat, E flat and the fiddle climbs to its B flat,
with double stops (a third, then a fifth) at the top; bar 21 the peak, forte, bowed nearer the bridge,
held a little longer. **The turn** (23-24): F minor, G, the fiddle falling to the leading note.
**First light** (25-28): C major, not minor: the bass's open C, the cellos on C and G, the fiddle on E
(the major third, the light), a bow a bar, fading out.

Played by lamp.py (the fiddle and the cellos, a bow a bar, swells, late vibrato, by ear), in a bigger,
longer room than the Last Lamp's (~2.4 s, the reverb a little after the sound): moody, ambient.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common  # noqa: E402
import lamp  # noqa: E402

FIDDLE = [
    [(79, 4), (80, 1)], [(79, 5)], [(72, 3), (74, 1), (75, 1)], [(75, 5)],                     # 1-4
    [(77, 3), (75, 1), (77, 1)], [(74, 4), (75, 1)], [(75, 4), (74, 1)], [(71, 3), (72, 1), (74, 1)],  # 5-8
    [(79, 4), (80, 1)], [(80, 4), (79, 1)], [(79, 3), (80, 1), (82, 1)], [(82, 4), (80, 1)],   # 9-12
    [(80, 3), (79, 1), (77, 1)], [(74, 3), (75, 1), (77, 1)],                                  # 13-14
    [(72, 2), (75, 1), (80, 2)], [(82, 3), (80, 1), (79, 1)], [(79, 4, 75), (82, 1)],          # 15-17
    [(79, 3), (80, 1), (82, 1)], [(80, 4), (82, 1)], [(82, 3), (80, 1), (82, 1)],              # 18-20
    [(82, 5, 75)], [(79, 3, 75), (80, 1), (82, 1)], [(80, 4), (79, 1)], [(74, 3), (71, 1), (74, 1)],  # 21-24
    [(76, 5)], [(76, 5)], [(76, 5)], [(76, 5)],                                                # 25-28
]
CELLO1 = [None, None, [(60, 5)], [(60, 5)], [(56, 5)], [(55, 4), (56, 1)], [(55, 5)], [(53, 5)],
          [(55, 5)], [(60, 5)], [(58, 5)], [(62, 5)], [(60, 5)], [(59, 5)],
          [(60, 5)], [(62, 5)], [(63, 5)], [(60, 5)], [(63, 5)], [(62, 4), (63, 1)], [(63, 5)], [(63, 5)],
          [(60, 5)], [(59, 5)], [(55, 5)], [(55, 5)], [(55, 5)], [(55, 5)]]
CELLO2 = [None] * 4 + [[(41, 5)], [(43, 5)], [(36, 5)], [(43, 5)], [(36, 5)], [(44, 5)], [(39, 5)], [(46, 5)],
                       [(41, 5)], [(43, 5)], [(44, 5)], [(46, 5)], [(39, 4), (51, 1)], [(48, 5)],
                       [(44, 4), (56, 1)], [(46, 4), (58, 1)], [(39, 5)], [(43, 5)], [(41, 5)], [(43, 5)],
                       [(36, 5)], [(36, 5)], [(36, 5)], [(36, 5)]]
CELLO3 = [None] * 14 + [[(56, 5)], [(53, 5)], [(55, 5)], [(51, 5)], [(56, 5)], [(53, 5)], [(55, 5)], [(58, 5)],
                        [(56, 5)], [(50, 5)], [(48, 5)], [(48, 5)], [(48, 5)], [(48, 5)]]
DYN = [0.38, 0.4, 0.42, 0.45, 0.48, 0.5, 0.48, 0.45, 0.5, 0.52, 0.55, 0.55, 0.52, 0.5,
       0.55, 0.62, 0.68, 0.72, 0.78, 0.85, 0.95, 0.9, 0.7, 0.55, 0.4, 0.3, 0.2, 0.12]
ARC = [-27, -26, -24.5, -24, -23, -22.5, -22.5, -23, -22, -21.5, -21, -21, -21.5, -22,
       -20, -19, -17.5, -17, -16, -14.5, -13, -13.5, -16, -19.5, -22, -25, -29, -34]
BROADEN = [0.0] * 19 + [0.02, 0.06, 0.03, 0.0, 0.05, 0.02, 0.04, 0.06, 0.08]

PIECE = {"title": "First Light", "beat": 60.0 / 66.0, "broaden": BROADEN, "dyn": DYN, "arc": ARC,
         "players": {"fiddle": FIDDLE, "cello1": CELLO1, "cello2": CELLO2, "cello3": CELLO3},
         "levels": {"fiddle": 0.0, "cello1": -2.5, "cello2": -3.0, "cello3": -4.0},
         "pan": {"fiddle": -0.3, "cello1": 0.3, "cello2": 0.1, "cello3": 0.55},
         "rt60": 2.4, "wet": -7, "predelay": 0.03, "tail": 5.0}


def main():
    opt = {a.split("=")[0][2:]: a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--") and "=" in a}
    assert all(len(b) == 28 for b in PIECE["players"].values())
    for who, bars in PIECE["players"].items():
        for i, bar in enumerate(bars):
            assert bar is None or abs(sum(x[1] for x in bar) - 5) < 1e-9, (who, i + 1)
    lamp.play(PIECE, opt.get("out", os.path.join(common.BUILD, "dry", "first_light.wav")))


if __name__ == "__main__":
    main()
