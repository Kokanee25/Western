#!/usr/bin/env python3
"""Delete the dead claude/* branches (#1587, Sean's A, 2026-12-05).

The rule: a remote claude/* branch goes when it is fully merged into main, or every PR from it is
closed (merged or not); never one with an open PR, and never one whose tip was committed in the
last 7 days. Everything else stays. No history is rewritten.

Run in a full (or blobless) clone with `origin` able to push: `.github/workflows/prune_branches.yml`
runs it by hand (dry run by default). Sessions can't: their proxy refuses branch deletes.

    python3 tools/prune_branches.py              # say what it would delete, delete nothing
    python3 tools/prune_branches.py --apply      # delete them (git push --delete, 50 a push)
"""
import argparse
import collections
import json
import os
import subprocess
import sys
import time

REPO = os.environ.get("GITHUB_REPOSITORY", "Kokanee25/Western")
KEEP_DAYS = 7


def git(*args: str) -> str:
    return subprocess.run(["git", *args], check=True, capture_output=True, text=True).stdout


def pr_states() -> dict:
    """head ref -> the states of its PRs from this repo (open / closed)."""
    states = collections.defaultdict(list)
    page = 1
    while True:
        out = subprocess.run(["gh", "api", f"repos/{REPO}/pulls?state=all&per_page=100&page={page}"],
                             check=True, capture_output=True, text=True).stdout
        prs = json.loads(out)
        if not prs:
            return states
        for pr in prs:
            head = pr["head"]
            if (head.get("repo") or {}).get("full_name") == REPO:
                states[head["ref"]].append(pr["state"])
        page += 1


def plan(now: float) -> tuple[list[str], collections.Counter]:
    git("fetch", "-q", "--prune", "origin", "+refs/heads/main:refs/remotes/origin/main",
        "+refs/heads/claude/*:refs/remotes/origin/claude/*")
    branches = [b.strip() for b in git("for-each-ref", "--format=%(refname:short)", "refs/remotes/origin/claude/").splitlines()]
    merged = {b.strip() for b in git("branch", "-r", "--merged", "origin/main", "--list", "origin/claude/*").splitlines()}
    prs = pr_states()
    why: collections.Counter = collections.Counter()
    delete = []
    for ref in branches:
        name = ref.removeprefix("origin/")
        states = prs.get(name, [])
        tip = int(git("log", "-1", "--format=%ct", ref).strip() or 0)
        if "open" in states:
            why["kept: an open PR"] += 1
        elif now - tip < KEEP_DAYS * 86400:
            why[f"kept: pushed in the last {KEEP_DAYS} days"] += 1
        elif ref in merged:
            why["to delete: merged into main"] += 1
            delete.append(name)
        elif states and all(s == "closed" for s in states):
            why["to delete: its PR closed"] += 1
            delete.append(name)
        else:
            why["kept: not merged, no PR"] += 1
    return delete, why


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--apply", action="store_true", help="delete them (default: only say)")
    args = ap.parse_args()
    delete, why = plan(time.time())
    for k, v in sorted(why.items()):
        print(f"{k}: {v}")
    print(f"{'deleting' if args.apply else 'would delete'}: {len(delete)}")
    for name in delete:
        print("  " + name)
    if args.apply:
        for i in range(0, len(delete), 50):
            git("push", "-q", "origin", "--delete", *delete[i:i + 50])
        print(f"deleted {len(delete)}")
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a") as f:
            f.write("".join(f"- {k}: {v}\n" for k, v in sorted(why.items())))
            f.write(f"- {'deleted' if args.apply else 'would delete'}: **{len(delete)}**\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
