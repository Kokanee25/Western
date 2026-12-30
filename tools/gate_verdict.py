#!/usr/bin/env python3
"""The saloon gate's answer from its runners' readings (#2228; nightly.yml, saloon_b_people_gate).

The gate (perf_bench --gate) runs on more than one of GitHub's runners at once, each its own machine,
and a row is over only when the least of them is: the same rule as the bench's own windows (the least a
machine needs), carried across machines. A runner's neighbours can put a reading up by a third, which
no probe of the machine's speed sees (one of twenty did, 2026-12-24); a change that made the room
slower reads over on every runner.

  python3 tools/gate_verdict.py DIR [--summary=FILE]

DIR holds a folder a runner, each with gate.txt: the bench's "gate: ROW X of LIMIT ms ..." lines.
Exit 1 when a row's least is over its limit, or there is no reading, or a reading lacks a row.
"""
import glob
import os
import re
import sys

LINE = re.compile(r"gate: (\w+) ([\d.]+) of ([\d.]+) ms")


def read(folder: str) -> dict:
    """{runner: {row: (figure, limit)}} for every gate.txt under `folder`."""
    out = {}
    for path in sorted(glob.glob(os.path.join(folder, "*", "gate.txt"))):
        rows = {m.group(1): (float(m.group(2)), float(m.group(3))) for m in LINE.finditer(open(path).read())}
        out[os.path.basename(os.path.dirname(path))] = rows
    return out


def verdict(readings: dict) -> tuple:
    """(lines to print, True when the gate fails)."""
    if not readings:
        return ["gate: no reading from any runner"], True
    lines, failed = [], False
    rows = sorted({row for r in readings.values() for row in r})
    for runner, r in readings.items():
        missing = [row for row in rows if row not in r]
        if missing or not r:
            lines.append("%s: no figure for %s" % (runner, ", ".join(missing) or "any row"))
            failed = True
        else:
            lines.append("%s: %s" % (runner, ", ".join("%s %.2f" % (row, r[row][0]) for row in rows)))
    for row in rows:
        got = [r[row] for r in readings.values() if row in r]
        least = min(g[0] for g in got)
        limit = got[0][1]
        over = least > limit
        failed = failed or over
        lines.append("gate: %s %.2f of %.2f ms (the least of %d runners)%s" % (row, least, limit, len(got), " OVER" if over else ""))
    return lines, failed


def main(argv: list) -> int:
    folder = next((a for a in argv if not a.startswith("--")), "")
    summary = next((a.split("=", 1)[1] for a in argv if a.startswith("--summary=")), "")
    if not folder:
        print(__doc__)
        return 2
    lines, failed = verdict(read(folder))
    print("\n".join(lines))
    if summary:
        with open(summary, "a") as f:
            f.write("\n".join("- " + line for line in lines) + "\n")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
