"""Validate bridge checkpoints for route.txt. Keep private raw logs local."""
import argparse
import json
import math
from pathlib import Path
from lab import HERE, ORIGINAL, COPY, digest, require


def check(log, take):
    lines = log.read_text(encoding="utf-8", errors="replace").splitlines()
    spec = digest(COPY if take == "copy" else ORIGINAL)
    require(f"REALISM01 LIVE {take} {spec}" in lines, "Wrong take or saloon spec")
    require(any(s.startswith("REALISM01 T1 private/sean_metahuman_t1_lod1 ") for s in lines), "Missing T1")
    rows = [json.loads(s[9:]) for s in lines if s.startswith("[bridge] {")]
    require([r["cmd"] for r in rows] == (HERE / "route.txt").read_text().splitlines(), "Route changed")
    for r in rows:
        require(r["ok"] and r.get("arrived", True), f"Stopped at {r['cmd']}")
    require(rows[1]["clock"] == "21:30", "Wrong hour")
    points = [r["player"]["at"] for r in rows if r["cmd"] == "read player"]
    targets = [(16.35, 1.11, -15.45), (9.55, 1.11, -16.45), (9.55, 5.07, -23.05),
               (8.28, 5.07, -22.92), (8.28, 5.07, -18.85), (8.52, 5.07, -18.85)]
    require(len(points) == len(targets), "Missing checkpoints")
    for actual, expected in zip(points, targets):
        require(math.dist(actual, expected) < 0.25, f"Off route at {actual}")
    # The inner rail is at local X 11.54, world X 8.86. Push toward the open well.
    require(0.05 < points[-1][0] - points[-2][0] and points[-1][0] < 8.86, "Check the rail")
    require(abs(points[-1][1] - points[-2][1]) < 0.05, "Lost footing at the rail")
    return points


def compare(control, copy):
    a, b = check(control, "control"), check(copy, "copy")
    delta = max(math.dist(x, y) for x, y in zip(a, b))
    require(delta < 0.1, "Control and copy differ by at least 10 cm")
    return dict(control=a, copy=b, max_separation_m=round(delta, 3),
                rise_m=[round(p[2][1] - p[1][1], 2) for p in (a, b)])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("control", type=Path)
    parser.add_argument("copy", type=Path)
    args = parser.parse_args()
    print(json.dumps(compare(args.control, args.copy), indent=2))
