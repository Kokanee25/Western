#!/usr/bin/env python3
"""Saloon B's fight under its gate (sixty people step 11, #1667): the nightly's saloon_b leg.

    python3 experiments/gunfight_lab/gate.py OUT [--summary=FILE] [--calm-ref=MS] [--dump]

OUT is a run.py --out folder of saloon B's 12 fights (--wallclock, --jobs=1, --yardstick). A fight passes when none
of its worst frames (`perf.worst`, the 8 longest) has more of the game in it than the gate
(gate.json beside this: 43 ms on the workspace the gate was set on, 28 at Sean's) scaled to this
machine. The scale: the machine's yardstick (yardstick.gd: fixed script and ray work, none of the
game's code, timed before each fight by run.py --yardstick; OUT/yardstick/) over the workspace's
(`yardstick_ref_ms`), #1867. Without it, as before: the fights' median `people_calm_ms` (the calm
second before the gang comes) over the workspace's; but that second is the game's own people, so
every merge that made them cheaper shrank the gate (GitHub's went 3.3 -> 2.2 ms, the gate 40 -> 25,
while the fights' ordinary frames stayed ~17 ms). The game's part of a frame: its
measured parts (`parts`: our ticks' span, the engine's step, its idle and deferred work), no more than
the frame; what's in none of them is the machine (a shared runner's stall: 70-88 ms frames whose
heaviest timer was 2-5 ms on GitHub, 2026-12-07), shown but not judged. If all 8 frames are over by the
clock but not by the game, a longer game frame could hide behind them: the fight fails.
Exit 1 when fewer than `need` of `fights` pass (a fight with no record fails). Markdown to stdout (and
appended to --summary, e.g. $GITHUB_STEP_SUMMARY): the scale, a row a fight (its worst game frame, here
and as the workspace's ms, when, its heaviest system from `perf.worst[].top`). --dump prints each
fight's worst frames as JSON lines too (the log keeps them where the artifact can't be fetched).
"""
import glob
import json
import os
import statistics as st
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PARTS = ("window", "step", "rest_idle", "rest_after")
STYLES = ["hold", "cover", "push"]


def opt(args, name, default=None):
    for a in args:
        if a.startswith(f"--{name}="):
            return a.split("=", 1)[1]
    return default


def heaviest(w):
    top = w.get("top", {})
    if not top:
        return "–"
    k = max(top, key=lambda k: top[k])
    return "%s %.1f" % (k, top[k])


def game_ms(w):
    """The game's part of a worst frame: its measured parts, at most the frame (no parts: all of it)."""
    p = w.get("parts") or {}
    if not p:
        return float(w["ms"])
    return min(float(w["ms"]), sum(float(p.get(k, 0.0)) for k in PARTS))


def judge(fights, cfg, calm_ref=None, yards=None):
    """(rows, verdict) for the fights' records; pure, for the tests. `yards`: the machine's yardstick
    (yardstick.gd) ms, one before each fight: with them the scale is the yardstick's (#1867), else
    the calm second's (the game's own people: it moved with every merge that made them cheaper)."""
    ref = float(calm_ref or cfg["calm_ref_ms"])
    calms = [f["perf"]["people_calm_ms"] for f in fights if f.get("perf", {}).get("people_calm_ms", 0) > 0]
    calm_scale = st.median(calms) / ref if calms else float("nan")
    yards = [y for y in (yards or []) if y > 0]
    yard_scale = st.median(yards) / float(cfg["yardstick_ref_ms"]) if yards and cfg.get("yardstick_ref_ms") else float("nan")
    scale = yard_scale if yard_scale == yard_scale else calm_scale
    gate = cfg["gate_ms"] * scale
    rows = []
    order = lambda f: (f.get("seed", 0), STYLES.index(f["style"]) if f.get("style") in STYLES else 9)
    for f in sorted(fights, key=order):
        p = f.get("perf", {})
        worst = p.get("worst", [])
        w0 = max(worst, key=game_ms) if worst else {}
        g0 = game_ms(w0) if w0 else 0.0
        over = [w for w in worst if game_ms(w) > gate]
        hidden = len(worst) >= 8 and all(float(w["ms"]) > gate for w in worst)
        rows.append({"fight": "%s s%s" % (f.get("style", "?"), f.get("seed", "?")), "ending": f.get("ending", "?"),
                     "length_s": f.get("length_s", 0.0), "calm": p.get("people_calm_ms", float("nan")),
                     "game": g0, "wall": float(w0.get("ms", 0.0)), "here": g0 / scale if scale == scale else float("nan"),
                     "at": w0.get("t", float("nan")), "top": heaviest(w0), "over": len(over), "hidden": hidden,
                     "wall_over": sum(1 for w in worst if float(w["ms"]) > gate),
                     "ok": bool(worst) and scale == scale and not over and not hidden,
                     "over_tops": [heaviest(w) for w in over],
                     "brain_ms": p.get("outlaw_tick_max_ms", 0.0), "brain_why": p.get("outlaw_tick_max_why", "")})
    passed = sum(1 for r in rows if r["ok"])
    return rows, {"scale": scale, "gate": gate, "calm": st.median(calms) if calms else float("nan"), "passed": passed,
                  "calm_scale": calm_scale, "yard_scale": yard_scale, "yard": st.median(yards) if yards else float("nan"),
                  "n": len(rows), "need": cfg["need"], "fights": cfg["fights"],
                  "green": passed >= cfg["need"] and len(rows) >= cfg["fights"]}


def report(rows, v, cfg):
    sean = cfg["sean"]
    yard = v["yard_scale"] == v["yard_scale"]
    how = ("the machine's yardstick (yardstick.gd) %.2f ms (median of %d) against the workspace's %.2f; the calm "
           "second's people would make it %.2f" % (v["yard"], v["n"], cfg.get("yardstick_ref_ms", float("nan")), v["calm_scale"])
           if yard else "the calm second's people %.2f ms (median of %d) against the workspace's %.2f (no yardstick)" % (
               v["calm"], v["n"], cfg["calm_ref_ms"]))
    out = ["## Saloon B's fight under its gate (#1667)", "",
           "**%s: %d of %d fights with no frame over the gate** (need %d of %d). The machine: %s, **scale %.2f**; the "
           "gate here **%.1f ms** (%.0f on the workspace, %.0f at Sean's), on the game's part of a frame (its measured "
           "parts; the rest is the machine)." % (
               "Green" if v["green"] else "RED", v["passed"], v["n"], v["need"], v["fights"], how, v["scale"], v["gate"],
               cfg["gate_ms"], cfg["gate_ms"] * sean),
           "", "| fight | ending | length s | calm people ms | worst frame: the game's ms here (the whole frame) "
               "| as the workspace's (Sean's) | at s | its heaviest system (ms) | frames over the gate: the game's (by the clock) | |",
           "|---|---|---|---|---|---|---|---|---|---|"]
    for r in rows:
        out.append("| %s | %s | %.0f | %.2f | %.1f (%.1f) | %.1f (%.1f) | %.1f | %s | %d (%s) | %s |" % (
            r["fight"], r["ending"], r["length_s"], r["calm"], r["game"], r["wall"], r["here"], r["here"] * sean, r["at"],
            r["top"], r["over"], "8+" if r["wall_over"] >= 8 else r["wall_over"],
            "ok" if r["ok"] else ("**hidden**" if r["hidden"] and not r["over"] else "**over**")))
    if v["n"] < v["fights"]:
        out.append("\n**%d fights have no record** (see the logs)." % (v["fights"] - v["n"]))
    slow = [r for r in rows if not r["ok"] and r["brain_why"]]
    if slow:
        # (#1867: an outlaw's tick was the commonest frame over the gate, a different one each night.)
        out.append("\nThe slowest outlaw tick in each fight that failed (ms here, his last decision then):")
        out += ["- %s: %.1f ms, %s" % (r["fight"], r["brain_ms"], r["brain_why"]) for r in slow]
    over = [t.split(" ")[0] for r in rows for t in r["over_tops"]]
    if over:
        out.append("\nThe frames over the gate, by their heaviest system: " +
                   ", ".join("%s %d" % (k, over.count(k)) for k in sorted(set(over), key=lambda k: -over.count(k))) + ".")
    return "\n".join(out)


def main(argv):
    roots = [a for a in argv if not a.startswith("--")]
    if not roots:
        print(__doc__)
        return 2
    with open(os.path.join(ROOT, "experiments", "gunfight_lab", "gate.json")) as fh:
        cfg = json.load(fh)
    fights = []
    for p in sorted(glob.glob(os.path.join(roots[0], "fights", "*.json"))):
        with open(p) as fh:
            fights.append(json.load(fh))
    yards = []
    for p in sorted(glob.glob(os.path.join(roots[0], "yardstick", "*.json"))):
        with open(p) as fh:
            yards.append(float(json.load(fh).get("ms", 0.0)))
    rows, v = judge(fights, cfg, opt(argv, "calm-ref"), yards)
    text = report(rows, v, cfg)
    print(text)
    if "--dump" in argv:
        for f in fights:
            print("worst %s s%s %s" % (f.get("style"), f.get("seed"), json.dumps(f.get("perf", {}).get("worst", []), separators=(",", ":"))))
    summary = opt(argv, "summary")
    if summary:
        with open(summary, "a") as fh:
            fh.write(text + "\n")
    return 0 if v["green"] else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
