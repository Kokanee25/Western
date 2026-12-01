#!/usr/bin/env python3
"""Moves only? (#1365) Every function of the unsplit file (git show BASE:FILE) is the same in the split files once
the prefixes the move added are stripped. Usage: check_moves.py BASE FILE SPLIT_FILE... ; adapt PREFIX for a new split."""
import re, subprocess, sys, difflib
PREFIX = r"\b(vf\.(roster|daybook|indoors|saver)\.|vf\.|ValleyFolk\.|Folk(Roster|DayBook|Indoors|Save)\.|(?<![\w.])(roster|daybook|indoors|saver)\.)"
def funcs(text):
    out, cur = {}, None
    for l in text.split("\n"):
        m = re.match(r"(static )?func (\w+)", l)
        if m:
            cur = m.group(2); out[cur] = [l]; continue
        if l and not l[0].isspace():
            cur = None; continue
        if cur:
            out[cur].append(l)
    return {k: "\n".join(v).rstrip() for k, v in out.items()}
def strip(s):
    return re.sub(PREFIX, "", s).replace("(vf)", "(self)").replace(" vf)", " self)").replace("= vf\n", "= self\n")
base, path, split = sys.argv[1], sys.argv[2], sys.argv[3:]
if path.endswith("spec_building.gd"):  # #1379's prefixes; the node is `bu`
    PREFIX = r"\b(bu\.(doorways|stairwork|furnisher|usepoints)\.|bu\.|SpecBuilding\.|FalseFrontBuilding\.|Structure\.|(?<![\w.])(doorways|stairwork|furnisher|usepoints)\.)"
    _strip0 = strip
    strip = lambda s: re.sub(r"\bbu\b", "self", _strip0(s))  # what's left of `bu` was `self`
orig = funcs(subprocess.run(["git", "show", "%s:%s" % (base, path)], capture_output=True, text=True).stdout)
new = {}
for f in split:
    fs = funcs(open(f).read())
    if f != path:
        fs.pop("_init", None)
    for k, v in fs.items():
        if k in orig and (k not in new or strip(v) == strip(orig[k])):
            new[k] = v
bad = 0
for k in orig:
    if k == "_init":
        continue
    if k not in new or strip(orig[k]) != strip(new[k]):
        bad += 1
        print("DIFF", k)
        for d in list(difflib.unified_diff(strip(orig[k]).split("\n"), strip(new.get(k, "")).split("\n"), lineterm="", n=0))[2:8]:
            print("  ", d[:150])
print("functions", len(orig), "differ", bad)
sys.exit(1 if bad else 0)
