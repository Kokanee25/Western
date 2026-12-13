#!/usr/bin/env python3
"""#1897 (Sean: "no props floating or through walls"): every dressed prop in plan, against the rooms as built: a standing
prop's outline inside a room of its floor (or the yard), a hung one's back on a wall (within 4 cm). The game's own test
(test_building_undertaker, test_every_dressed_prop_stays_where_it_is_put) checks they stay put as built; this one that
none was put through a wall. Prints each that isn't, exits 1 on any."""
import json
import sys
from pathlib import Path

sys.argv = sys.argv[:1]
import walkthrough as W  # noqa: E402  (its spec, kits and outlines)

ROOMS = {"ground": [r["rect"] for r in W.SPEC["rooms"] if r["level"] == "ground"],
         "cellar": [W.CROOM]}
SLACK = 0.02
bad = []
n = 0
for e in W.ALL_DRESSING:
    if e["at"][0] < 0:
        continue  # the yard's
    if e["id"].endswith("_coffin") or "on" in e:
        continue
    kit = json.loads((W.ROOT / "assets/props/kit" / ("%s.json" % e["kit"])).read_text())
    lv = "cellar" if e["at"][1] < -0.5 else "ground"
    pts = W.footprint(e)
    n += 1
    inside = any(all(r[0] - SLACK <= x <= r[2] + SLACK and r[1] - SLACK <= z <= r[3] + SLACK for x, z in pts) for r in ROOMS[lv])
    if not inside:
        bad.append("%s (%s): outside every %s room %s" % (e["id"], e["kit"], lv, [tuple(round(v, 2) for v in p) for p in pts]))
        continue
    if "hangs" in kit and "nails" in kit["hangs"]:
        # its back (its z 0, turned) on a room's edge: a wall
        import math
        a = math.radians(float(e.get("facing", 0.0)))
        bx, bz = e["at"][0], e["at"][2]
        on = any(min(abs(bx - r[0]), abs(bx - r[2])) < 0.04 or min(abs(bz - r[1]), abs(bz - r[3])) < 0.04 for r in ROOMS[lv])
        if not on:
            bad.append("%s (%s): hung, its back off every wall" % (e["id"], e["kit"]))
print("%d props in the house; %d put wrong" % (n, len(bad)))
for b in bad:
    print("  " + b)
sys.exit(1 if bad else 0)
