#!/usr/bin/env python3
"""Saloon B's baseline table (C1, #1349): the fights of one or more run.py roots, a row a variant x
style (and each start, the door and the card table), and what a frame cost by the budget's systems.

    python3 experiments/gunfight_lab/saloon_b.py D=build/gf/D D+=build/gf/Dplus [--perf=D=build/gf/perfD,D+=build/gf/perfDplus]

Each LABEL=ROOT is a run.py --out folder. The fights' numbers come from every root; the frame's from
the --perf roots (run with --jobs=1, so the cores aren't shared) when given, else from the same.
Numbers are this workspace's core, headless (no drawing); x0.65 for Sean's (CLAUDE.md's budget).
Markdown to stdout.
"""
import glob
import json
import os
import statistics as st
import sys
from collections import Counter

MEN = ["brody", "lyle", "kid"]
SEAN = 0.65  # this workspace's core to Sean's (CLAUDE.md "Frame budget")
PEOPLE = ["people_body", "people_prep", "people_skeleton", "senses", "outlaw_brain", "civilian_brain", "player", "town_life",
          "blood", "valley_folk", "saloon_room"]
# CLAUDE.md's budget table's rows (ms at Sean's core) and the Prof timers each sums.
BUDGET = [("People", 4.0, PEOPLE), ("Physics (the engine's step)", 2.0, ["step"]),
          ("Structures", 1.0, ["structures", "voxels", "ballistics"]), ("Fire and effects", 2.0, ["fire", "smoke", "dynamite"])]


def load(root):
    out = []
    for p in sorted(glob.glob(os.path.join(root, "fights", "*.json"))):
        with open(p) as fh:
            out.append(json.load(fh))
    return out


def med(xs):
    return st.median(xs) if xs else float("nan")


def q(xs, p):
    if not xs:
        return float("nan")
    s = sorted(xs)
    i = (len(s) - 1) * p
    lo, hi = int(i), min(int(i) + 1, len(s) - 1)
    return s[lo] + (s[hi] - s[lo]) * (i - lo)


def pct(n, d):
    return 100.0 * n / d if d else float("nan")


def ending_of(f):
    """you down / they're dead / gave up / fled / down / a lull, from the record's ending and outcomes."""
    e = f.get("ending", "?")
    if e in ("you_down", "you_dead"):
        return e
    return e


def row(label, fights):
    n = len(fights)
    L = [f["length_s"] for f in fights]
    gang_first = sum(1 for f in fights if f.get("first_hit_by") == "gang")
    nobody = sum(1 for f in fights if f.get("first_hit_by", "none") == "none")
    you_down = sum(1 for f in fights if f.get("ending") in ("you_down", "you_dead"))
    out = Counter()
    for f in fights:
        for k, v in f.get("outcomes", {}).items():
            out[k] += v
    unfair = sum(len(f.get("unfair", [])) for f in fights)
    cover = sum(sum(m.get("cover_changes", 0) for m in f["men"].values()) for f in fights)
    stuck = [sum(float(m.get("stuck_s", 0.0) or 0.0) for m in f["men"].values()) for f in fights]
    folk = sum(f.get("situations", {}).get("townsfolk_hit", 0) for f in fights)
    in_band = sum(1 for x in L if 20.0 <= x <= 90.0)
    return ("| %s | %d | %.1f (%.1f–%.1f) | %.0f%% | %.0f%% (%.0f%%) | %.0f%% | %d / %d / %d / %d / %d | %.2f | %.2f | %.1f (%d) | %.2f |" % (
        label, n, med(L), q(L, 0.25), q(L, 0.75), pct(in_band, n), pct(gang_first, n), pct(nobody, n), pct(you_down, n),
        out["dead"], out["down"], out["surrendered"], out["fled"], out["standing"], unfair / n, cover / n / 3.0,
        st.mean(stuck), sum(1 for s in stuck if s > 0), folk / n))


HEAD = ("| fights | n | length s, median (IQR) | in 20–90 s | gang hit first (nobody hit) | you down | "
        "the men's ends: dead / down / gave up / fled / standing | unfair a fight | cover changes a man | stuck s a fight (fights) | townsfolk hit a fight |\n"
        "|---|---|---|---|---|---|---|---|---|---|---|")


def perf_table(groups):
    lines = ["| system (Prof timers summed) | budget at Sean's | " + " | ".join("%s here / Sean's" % g for g in groups) + " |",
             "|---|---|" + "---|" * len(groups)]
    pm = {g: [f["perf"] for f in fs if "perf" in f] for g, fs in groups.items()}
    for name, budget, keys in BUDGET:
        cells = []
        for g, ps in pm.items():
            v = st.mean([sum(p["per_system_ms"].get(k, 0.0) for k in keys) for p in ps]) if ps else float("nan")
            cells.append("%.2f / **%.2f**" % (v, v * SEAN))
        lines.append("| %s | %.1f | %s |" % (name, budget, " | ".join(cells)))
    for name, key in [("The people in the calm second before", "people_calm_ms"), ("The whole frame (mean)", "frame_ms"),
                      ("The whole frame, worst 5%", "frame_p95_ms"), ("The worst frame of a fight (median)", "frame_max_ms"),
                      ("The first-shot hitch (worst frame in 0.3 s after the first shot, median)", "first_shot_frame_ms"),
                      ("The gang's brains' worst frame (median)", "outlaw_brain_max_ms")]:
        cells = []
        for g, ps in pm.items():
            xs = [p[key] for p in ps if key in p]
            v = (st.mean(xs) if key in ("people_calm_ms", "frame_ms", "frame_p95_ms") else med(xs)) if xs else float("nan")
            cells.append("%.2f / **%.2f**" % (v, v * SEAN))
        lines.append("| %s | %s | %s |" % (name, "14 (the frame)" if "frame" in key and "hitch" not in name else "", " | ".join(cells)))
    for name, key in [("Frames over 16.7 ms here, a fight", "16.7"), ("Frames over 28 ms here, a fight", "28"),
                      ("Frames over 43 ms here (28 at Sean's, twice the budget), a fight; the fights with none", "43")]:
        cells = []
        for g, ps in pm.items():
            xs = [p.get("frames_over_ms", {}).get(key, 0) for p in ps if key in p.get("frames_over_ms", {})]
            cells.append(("%.1f" % st.mean(xs) + ("; %d of %d" % (sum(1 for x in xs if x == 0), len(xs)) if key == "43" else "")) if xs else "–")
        lines.append("| %s | | %s |" % (name, " | ".join(cells)))
    for name, key in [("Gang brain frames over 2 ms, a fight", "outlaw_brain_long_frames")]:
        cells = []
        for g, ps in pm.items():
            xs = [p[key] for p in ps if key in p]
            cells.append("%.1f" % st.mean(xs) if xs else "–")
        lines.append("| %s | | %s |" % (name, " | ".join(cells)))
    return "\n".join(lines)


def worst(groups, n=8):
    rows = []
    for g, fs in groups.items():
        for f in fs:
            for w in f.get("perf", {}).get("worst", []):
                rows.append((w["ms"], g, "%s %s s%d" % (f.get("style"), f.get("start_at"), f.get("seed")), w))
    rows.sort(key=lambda r: -r[0])
    lines = ["| ms here | fight | at s | people ms | its heaviest timers (ms) |", "|---|---|---|---|---|"]
    for ms, g, name, w in rows[:n]:
        lines.append("| %.1f | %s %s | %.2f | %.1f | %s |" % (ms, g, name, w["t"], w["people_ms"],
                     ", ".join("%s %.1f" % (k, v) for k, v in w["top"].items())))
    return "\n".join(lines)


def main(argv):
    roots = dict(a.split("=", 1) for a in argv if not a.startswith("--"))
    perf_roots = roots
    for a in argv:
        if a.startswith("--perf="):
            perf_roots = dict(x.split("=", 1) for x in a.split("=", 1)[1].split(","))
    fights = {g: load(r) for g, r in roots.items()}
    print(HEAD)
    for g, fs in fights.items():
        for style in ["hold", "cover", "push"]:
            sub = [f for f in fs if f.get("style") == style]
            if sub:
                print(row("%s %s" % (g, style), sub))
        for at in ["door", "table"]:
            sub = [f for f in fs if f.get("start_at") == at]
            if sub:
                print(row("%s, you at the %s" % (g, at), sub))
        print(row("**%s, all**" % g, fs))
    print()
    print("Endings:", "; ".join("%s %s" % (g, dict(Counter(f.get("ending") for f in fs))) for g, fs in fights.items()))
    casts = Counter()
    for fs in fights.values():
        for f in fs:
            casts[len(f.get("room_cast", []))] += 1
    print("\nThe room's cast as it starts (people in the bar room: fights):", dict(sorted(casts.items())))
    who = Counter()
    for fs in fights.values():
        for f in fs:
            who.update(f.get("room_cast", []))
    print("Who:", ", ".join("%s %d" % kv for kv in who.most_common()))
    pf = {g: load(r) for g, r in perf_roots.items()}
    print("\n### The frame (%s)\n" % ", ".join("%s: %d fights" % (g, len(fs)) for g, fs in pf.items()))
    print(perf_table(pf))
    print("\n### The worst frames\n")
    print(worst(pf))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
