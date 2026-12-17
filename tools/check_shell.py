#!/usr/bin/env python3
"""Syntax-check every bash `run:` step in the workflows and composite actions with `bash -n`.

#2010: an apostrophe in a comment inside a single-quoted `bash -c '...'` closed the quote, and the
native build failed with "syntax error near unexpected token" only once it ran on GitHub. The
select job runs this first, so such a slip fails in seconds, on any PR.
"""
import glob
import subprocess
import sys

import yaml


def steps(doc):
    if "runs" in doc:  # a composite action
        yield from doc["runs"].get("steps", [])
    for job in (doc.get("jobs") or {}).values():
        yield from job.get("steps", [])


def main():
    bad = 0
    files = sorted(glob.glob(".github/workflows/*.yml") + glob.glob(".github/actions/*/action.yml"))
    for path in files:
        with open(path) as f:
            doc = yaml.safe_load(f)
        for i, st in enumerate(steps(doc)):
            run = st.get("run")
            if not run or not str(st.get("shell", "bash")).startswith("bash"):
                continue
            r = subprocess.run(["bash", "-n"], input=run, text=True, capture_output=True)
            if r.returncode:
                bad += 1
                print(f"{path}: step {i} ({st.get('name', '?')}): {r.stderr.strip()}")
    print(f"check_shell: {len(files)} files, {bad} bad step(s)")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
