#!/usr/bin/env python3
"""The stutter lab's table (#1624): each run's st_stop and st_warmup from a replies.jsonl.

    python3 experiments/stutter_lab/summary.py out/replies.jsonl [--over=25]

One block a run (a run is each st_stop): per step its frames, worst frame, frames over --over ms and
those of them with compiles in them, and the pipelines compiled (surface, special = specialised in
the background, draw = a draw waited on one); then the warm-up's frames, ms and compiles."""
import json, sys

over = 25.0
for a in sys.argv[2:]:
    if a.startswith("--over="):
        over = float(a[7:])
run = 0
for line in open(sys.argv[1]):
    r = json.loads(line)
    cmd, reply = r["command"], r["reply"]
    try:
        d = json.loads(reply.strip().splitlines()[-1])
    except (ValueError, IndexError):
        continue
    if cmd.startswith("@start"):
        print("\n%s" % cmd)
    if cmd.startswith("st_stop"):
        run += 1
        print("  %-10s %6s %8s %8s %8s  %s" % ("step", "frames", "worst", ">%gms" % over, "w/comp", "pipelines compiled"))
        slow = d.get("slow", [])
        for name, m in d.get("by_mark", {}).items():
            n_over = sum(1 for f in slow if f["mark"] == name and f["ms"] > over)
            n_comp = sum(1 for f in slow if f["mark"] == name and f["ms"] > over and f["compiles"])
            print("  %-10s %6d %8.1f %8d %8d  %s" % (name, m["frames"], m["worst_ms"], n_over, n_comp, m["compiles"] or "none"))
    if cmd.startswith("st_warmup"):
        print("  warm-up: %s; caches %s; %s" % (d.get("warmup"), d.get("caches"), d.get("gpu")))
