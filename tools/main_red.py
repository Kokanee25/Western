#!/usr/bin/env python3
"""The red-main alarm (#1410; .github/workflows/main_red.yml).

When main's "Test and build" ends in failure, or cancelled (#1326: merges never cancel each other on main, so that
is a job past its time limit: eleven of a hundred in December 2026 released nothing, unsaid), post one line to the session log (the newest open
issue titled "Session log...", else #951) with the build number, the commit, the failing jobs and
the run's link. Once per red: nothing is posted when main's previous finished build (by run
number) had failed too; the next green build ends the red.

  python3 tools/main_red.py --run=ID              # post for that run (what the workflow does)
  python3 tools/main_red.py --run=ID --dry-run    # print the line instead
  python3 tools/main_red.py --latest --dry-run    # the start of main's newest red, printed
  python3 tools/main_red.py --self-test           # the rules, offline

Needs `gh` (GH_TOKEN with actions: read, issues: write).
"""
import json
import os
import subprocess
import sys

FALLBACK_LOG = 951
RED = ("failure", "cancelled", "timed_out")


def gh(path, method="GET", fields=None):
    args = ["gh", "api", "-X", method, path]
    for k, v in (fields or {}).items():
        args += ["-f", f"{k}={v}"]
    r = subprocess.run(args, capture_output=True, text=True)
    if r.returncode != 0:
        raise RuntimeError(f"gh api {path}: {r.stderr.strip()[:300]}")
    return json.loads(r.stdout) if r.stdout.strip() else None


def repo():
    return os.environ.get("GITHUB_REPOSITORY") or "Kokanee25/Western"


def main_runs():
    """main's finished push builds that passed or failed, newest run number first."""
    runs = gh(f"repos/{repo()}/actions/workflows/build.yml/runs?branch=main&event=push&status=completed&per_page=50")
    done = [r for r in runs["workflow_runs"] if r["conclusion"] in ("success",) + RED]
    return sorted(done, key=lambda r: r["run_number"], reverse=True)


def first_of_red(run, runs):
    """True when `run` failed and the build before it (by run number) didn't."""
    if run["conclusion"] not in RED:
        return False
    before = [r for r in runs if r["run_number"] < run["run_number"]]
    return not before or before[0]["conclusion"] not in RED


def failing_jobs(run_id):
    jobs = gh(f"repos/{repo()}/actions/runs/{run_id}/jobs?per_page=100")["jobs"]
    out = []
    for j in jobs:
        if j["conclusion"] in RED:
            step = next((s["name"] for s in j.get("steps", []) if s["conclusion"] in RED), "")
            late = "" if j["conclusion"] == "failure" else "ran out of time or was cancelled"
            out.append(j["name"] + (f" ({', '.join(x for x in (step, late) if x)})" if step or late else ""))
    return out


def line(run, jobs):
    title = (run.get("head_commit") or {}).get("message", "").splitlines()[0][:90] if run.get("head_commit") else ""
    return (f"main red: build {run['run_number']} ({run['head_sha'][:7]}{', ' + title if title else ''}) "
            f"failed in {', '.join(jobs) or 'a job'}: {run['html_url']}")


def session_log():
    issues = gh(f"repos/{repo()}/issues?state=open&per_page=100&sort=created&direction=desc")
    for i in issues:
        if "pull_request" not in i and i["title"].lower().startswith("session log"):
            return i["number"]
    return FALLBACK_LOG


def self_test():
    def r(n, c):
        return {"run_number": n, "conclusion": c, "head_sha": "abcdef1234", "html_url": f"u/{n}",
                "head_commit": {"message": f"Merge PR {n}\n\nbody"}}
    runs = [r(10, "failure"), r(9, "failure"), r(8, "success"), r(7, "failure")]
    assert not first_of_red(runs[0], runs)      # still red: said at 9
    assert first_of_red(runs[1], runs)          # green before it: the first of a red
    assert not first_of_red(runs[2], runs)      # green
    assert first_of_red(runs[3], runs)          # nothing before it
    assert first_of_red(r(11, "failure"), [r(11, "failure")])
    late = [r(6, "failure"), r(5, "cancelled"), r(4, "success")]
    assert first_of_red(late[1], late)          # a job past its time limit: red too (#1326)
    assert not first_of_red(late[0], late)      # said at 5
    out = line(runs[1], ["test (3/8) (Run tests)"])
    assert out == "main red: build 9 (abcdef1, Merge PR 9) failed in test (3/8) (Run tests): u/9", out
    print("main_red self-test: ok")


def main():
    args = sys.argv[1:]
    if "--self-test" in args:
        return self_test()
    dry = "--dry-run" in args
    runs = main_runs()
    run_id = next((a.split("=", 1)[1] for a in args if a.startswith("--run=")), "")
    if run_id:
        run = gh(f"repos/{repo()}/actions/runs/{run_id}")
    else:
        run = next((r for r in runs if first_of_red(r, runs)), None)
        if run is None:
            return print("main has no red among its last 50 builds")
    if not first_of_red(run, runs if any(r["id"] == run["id"] for r in runs) else [run] + runs):
        return print(f"build {run['run_number']}: {run['conclusion']}, not the first of a red; nothing posted")
    text = line(run, failing_jobs(run["id"]))
    log = session_log()
    if dry:
        return print(f"would post to #{log}: {text}")
    gh(f"repos/{repo()}/issues/{log}/comments", method="POST", fields={"body": text})
    print(f"posted to #{log}: {text}")


if __name__ == "__main__":
    main()
