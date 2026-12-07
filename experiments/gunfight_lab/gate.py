#!/usr/bin/env python3
"""Saloon B's fight under its gate (sixty people step 11, #1667): the nightly's saloon_b leg.

    python3 experiments/gunfight_lab/gate.py OUT [--summary=FILE] [--calm-ref=MS]

OUT is a run.py --out folder of saloon B's 12 fights (--wallclock, --jobs=1). A fight passes when its
worst frame is no more than the gate (config/saloon_b_gate.json: 43 ms on the workspace the gate was
set on, 28 at Sean's) scaled by this machine: the fights' median `people_calm_ms` (the calm second
before the gang comes, two townsfolk and you: the same work on any machine) over the workspace's.
Exit 1 when fewer than `need` of `fights` pass (a fight with no record fails). Markdown to stdout
(and appended to --summary, e.g. $GITHUB_STEP_SUMMARY): the scale, then a row a fight with its worst
frame, here and as the workspace's ms, and that frame's heaviest system (`perf.worst[].top`).
"""
import glob
import json
import os
import statistics as st
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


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


def judge(fights, cfg, calm_ref=None):
    """(rows, verdict) for the fights' records; pure, for the tests."""
    ref = float(calm_ref or cfg["calm_ref_ms"])
    calms = [f["perf"]["people_calm_ms"] for f in fights if f.get("perf", {}).get("people_calm_ms", 0) > 0]
    scale = st.median(calms) / ref if calms else float("nan")
    gate = cfg["gate_ms"] * scale
    rows = []
    for f in sorted(fights, key=lambda f: (f.get("seed", 0), ["hold", "cover", "push"].index(f.get("style", "hold"))
                                            if f.get("style") in ("hold", "cover", "push") else 9)):
        p = f.get("perf", {})
        worst = p.get("worst", [])
        w0 = worst[0] if worst else {}
        mx = float(p.get("frame_max_ms", w0.get("ms", 0.0)))
        over = [w for w in worst if float(w["ms"]) > gate]
        rows.append({"fight": "%s s%s" % (f.get("style", "?"), f.get("seed", "?")), "ending": f.get("ending", "?"),
                     "timed": float(w0.get("timed_ms", float("nan"))), "window": float((w0.get("parts") or {}).get("window", float("nan"))),
                     "length_s": f.get("length_s", 0.0), "calm": p.get("people_calm_ms", float("nan")), "worst": mx,
                     "worst_here": mx / scale if scale == scale else float("nan"), "at": w0.get("t", float("nan")),
                     "top": heaviest(w0), "over": len(over), "ok": bool(p) and scale == scale and mx <= gate,
                     "over_tops": [heaviest(w) for w in over]})
    passed = sum(1 for r in rows if r["ok"])
    return rows, {"scale": scale, "gate": gate, "calm": st.median(calms) if calms else float("nan"), "passed": passed,
                  "n": len(rows), "need": cfg["need"], "fights": cfg["fights"],
                  "green": passed >= cfg["need"] and len(rows) >= cfg["fights"]}


def report(rows, v, cfg):
    sean = cfg["sean"]
    out = ["## Saloon B's fight under its gate (#1667)", "",
           "**%s: %d of %d fights with no frame over the gate** (need %d of %d). The machine: the calm second's people "
           "%.2f ms (median of %d) against the workspace's %.2f, **scale %.2f**; the gate here **%.1f ms** (%.0f on the "
           "workspace, %.0f at Sean's)." % ("Green" if v["green"] else "RED", v["passed"], v["n"], v["need"], v["fights"],
                                            v["calm"], v["n"], cfg["calm_ref_ms"], v["scale"], v["gate"], cfg["gate_ms"],
                                            cfg["gate_ms"] * sean),
           "", "| fight | ending | length s | calm people ms | worst frame ms here | as the workspace's (Sean's) | at s "
               "| its heaviest system (ms) | its timers summed / our ticks' span ms | frames over the gate | |",
           "|---|---|---|---|---|---|---|---|---|---|---|"]
    for r in rows:
        out.append("| %s | %s | %.0f | %.2f | %.1f | %.1f (%.1f) | %.1f | %s | %.1f / %.1f | %s | %s |" % (
            r["fight"], r["ending"], r["length_s"], r["calm"], r["worst"], r["worst_here"], r["worst_here"] * sean, r["at"],
            r["top"], r["timed"], r["window"], r["over"] if r["over"] < 8 else "8+", "ok" if r["ok"] else "**over**"))
    if v["n"] < v["fights"]:
        out.append("\n**%d fights have no record** (see the logs)." % (v["fights"] - v["n"]))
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
    with open(os.path.join(ROOT, "config", "saloon_b_gate.json")) as fh:
        cfg = json.load(fh)
    fights = []
    for p in sorted(glob.glob(os.path.join(roots[0], "fights", "*.json"))):
        with open(p) as fh:
            fights.append(json.load(fh))
    rows, v = judge(fights, cfg, opt(argv, "calm-ref"))
    text = report(rows, v, cfg)
    print(text)
    if "--dump" in argv:  # every fight's worst frames, whole (the log keeps them where an artifact can't be fetched)
        for f in fights:
            print("worst %s s%s %s" % (f.get("style"), f.get("seed"), json.dumps(f.get("perf", {}).get("worst", []), separators=(",", ":"))))
    summary = opt(argv, "summary")
    if summary:
        with open(summary, "a") as fh:
            fh.write(text + "\n")
    return 0 if v["green"] else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
