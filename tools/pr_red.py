#!/usr/bin/env python3
"""The stranded-PR alarm (#1470's session; .github/workflows/pr_red.yml).

Auto-merge (#1410) merges a PR only once its "Test and build" is green, so a red one sits with
nobody watching. Watched: a PR's own builds and those started by hand on its claude/ branch (pr_current,
render.yml; `watched`, #1583). When a PR's "Test and build" ends in failure and the PR has auto-merge set, this
comments on the PR and on its issue (the first #N in its title, else its body, that is an issue and
not a PR) naming the failing jobs and the tests that failed in them (the `FAIL` lines of each job's
log), and posts one line to the session log (the newest open "Session log..." issue, else #951).
Once per head commit: a rerun of the same commit that fails again posts nothing new.

  python3 tools/pr_red.py --run=ID              # post for that run (what the workflow does)
  python3 tools/pr_red.py --run=ID --dry-run    # print what it would post instead
  python3 tools/pr_red.py --latest --dry-run    # the newest failed PR run with auto-merge, printed
  python3 tools/pr_red.py --sweep [--dry-run]   # stranded PRs that aren't red (below; the schedule)
  python3 tools/pr_red.py --self-test           # the rules, offline

The sweep (#1592), every half hour: an open claude/ PR with auto-merge set is stranded if its head has a
"Test and build" held for approval (`action_required`: GitHub holds the runs of a push made with the
workflows' own token), or if its required checks (`REQUIRED`) all passed more than `GRACE_MIN` minutes
ago and it still hasn't merged. Each gets the same comments as a red, once per head commit and reason.

Needs `gh` (GH_TOKEN with actions: read, issues: write, pull-requests: write).
"""
import json
import os
import re
import subprocess
import sys

FALLBACK_LOG = 951
FOOTER = "\n\n---\n_Posted by the stranded-PR alarm (`.github/workflows/pr_red.yml`)_"


def _run(args):
    r = subprocess.run(args, capture_output=True, text=True)
    if r.returncode != 0:
        raise RuntimeError(f"{' '.join(args[:4])}: {r.stderr.strip()[:300]}")
    return r.stdout


def gh(path, method="GET", fields=None):
    args = ["gh", "api", "-X", method, path]
    for k, v in (fields or {}).items():
        args += ["-f", f"{k}={v}"]
    out = _run(args)
    return json.loads(out) if out.strip() else None


def repo():
    return os.environ.get("GITHUB_REPOSITORY") or "Kokanee25/Western"


def marker(sha):
    return f"<!-- pr_red:{sha} -->"


# Main's required checks (branch protection; docs/layout/ci.md): the token can't read the protection.
REQUIRED = re.compile(r"^(test \(\d+/\d+\)|native \(.*\))$")
GRACE_MIN = 30


def stranded_marker(sha, why):
    return f"<!-- pr_red:{why}:{sha} -->"


def stranded_why(checks, held, now, grace_min=GRACE_MIN):
    """Why a PR with auto-merge set is stranded though not red, or "" (checks: its head's check runs)."""
    if held:
        return "held"
    req = [c for c in checks if REQUIRED.match(c.get("name") or "")]
    if not req or any(c.get("status") != "completed" or c.get("conclusion") not in ("success", "skipped", "neutral")
                      for c in req):
        return ""
    done = max(c.get("completed_at") or "" for c in req)
    return "unmerged" if done and minutes_since(done, now) > grace_min else ""


def minutes_since(stamp, now):
    import calendar
    import time
    return (now - calendar.timegm(time.strptime(stamp, "%Y-%m-%dT%H:%M:%SZ"))) / 60


def stranded_text(pr, why, held_runs):
    sha = pr["head"]["sha"]
    if why == "held":
        urls = ", ".join(r["html_url"] for r in held_runs)
        what = (f"its \"Test and build\" on {sha[:7]} is held for approval (`action_required`: {urls}), "
                "and a held run keeps auto-merge from firing. Merge main in and push from the PR's session "
                "(its push gets a normal build), or Sean approves the run on the PR page")
    else:
        what = (f"its required checks on {sha[:7]} passed over {GRACE_MIN} min ago and it hasn't merged. "
                "Look at the PR's merge box for what's blocking it")
    return what


def sweep(dry):
    """The stranded PRs that aren't red (#1592): held runs, or green and unmerged past the grace."""
    import time
    now = time.time()
    prs, page = [], 1
    while True:
        batch = gh(f"repos/{repo()}/pulls?state=open&per_page=100&page={page}")
        prs += batch
        if len(batch) < 100:
            break
        page += 1
    told = 0
    for pr in prs:
        if not pr.get("auto_merge") or not pr["head"]["ref"].startswith("claude/"):
            continue
        n, sha = pr["number"], pr["head"]["sha"]
        runs = gh(f"repos/{repo()}/actions/runs?head_sha={sha}&per_page=50")["workflow_runs"]
        held = [r for r in runs if r.get("conclusion") == "action_required"]
        checks = gh(f"repos/{repo()}/commits/{sha}/check-runs?per_page=100")["check_runs"]
        why = stranded_why(checks, held, now)
        if not why:
            continue
        comments = gh(f"repos/{repo()}/issues/{n}/comments?per_page=100&sort=created&direction=desc") or []
        if any(stranded_marker(sha, why) in (c.get("body") or "") for c in comments):
            print(f"PR #{n}: already told ({why}, {sha[:7]})")
            continue
        what = stranded_text(pr, why, held)
        body = (stranded_marker(sha, why) + f"\n**Stranded:** auto-merge is set but this PR won't merge: {what}."
                + FOOTER)
        issue = issue_of(pr)
        text = f"PR #{n} stranded (auto-merge set): {what}."
        targets = [n] + ([issue] if issue else [])
        log = session_log()
        told += 1
        if dry:
            print(f"would comment on #{', #'.join(map(str, targets))}: {what}\nwould post to #{log}: {text}")
            continue
        for t in targets:
            gh(f"repos/{repo()}/issues/{t}/comments", method="POST", fields={"body": body})
        gh(f"repos/{repo()}/issues/{log}/comments", method="POST", fields={"body": text})
        print(f"commented on #{', #'.join(map(str, targets))}; posted to #{log}: {text}")
    if not told:
        print("no stranded PR (held, or green and unmerged past the grace)")


def failed_tests(log, most=6):
    """`name::test` of each FAIL line in a test job's log (in order, once each), with its message."""
    out = {}
    for ln in log.splitlines():
        m = re.search(r"\bFAIL (\S+?::\S+?):\s*(.*)$", ln)
        if m and m.group(1) not in out:
            out[m.group(1)] = m.group(2).strip()[:140]
    return list(out.items())[:most]


def failing_jobs(run_id):
    """[(job name, failing step, [(test, message)])] for the run's failed jobs."""
    jobs = gh(f"repos/{repo()}/actions/runs/{run_id}/jobs?per_page=100")["jobs"]
    out = []
    for j in jobs:
        if j["conclusion"] != "failure":
            continue
        step = next((s["name"] for s in j.get("steps", []) if s["conclusion"] == "failure"), "")
        tests = []
        try:
            tests = failed_tests(_run(["gh", "api", f"repos/{repo()}/actions/jobs/{j['id']}/logs"]))
        except RuntimeError:
            pass  # logs expired or not ready: the job's name still says where
        out.append((j["name"], step, tests))
    return out


def issue_of(pr):
    """The issue a PR works: the first #N in its title, else its body, that isn't a PR (nor itself)."""
    for text in (pr.get("title") or "", pr.get("body") or ""):
        for n in re.findall(r"#(\d+)", text):
            n = int(n)
            if n == pr["number"]:
                continue
            try:
                i = gh(f"repos/{repo()}/issues/{n}")
            except RuntimeError:
                continue
            if "pull_request" not in i:
                return n
    return None


def describe(jobs):
    parts = []
    for name, step, tests in jobs:
        s = name + (f" ({step})" if step else "")
        if tests:
            s += ": " + ", ".join(f"`{t}`" for t, _ in tests)
        parts.append(s)
    return "; ".join(parts) or "a job"


def pr_comment(pr, run, jobs):
    lines = [marker(run["head_sha"]),
             f"**Stranded red:** \"Test and build\" (build {run['run_number']}, {run['head_sha'][:7]}) failed and "
             f"auto-merge is set, so this PR won't merge till it's fixed: {run['html_url']}", ""]
    for name, step, tests in jobs:
        lines.append(f"- **{name}**" + (f" ({step})" if step else ""))
        for t, msg in tests:
            lines.append(f"  - `{t}`" + (f": {msg}" if msg else ""))
    lines += ["", "Replay the shard's order with `--files=` (CLAUDE.md, #1326), fix the cause, push."]
    return "\n".join(lines) + FOOTER


def log_line(pr, run, jobs):
    return (f"PR #{pr['number']} red (auto-merge set): build {run['run_number']} ({run['head_sha'][:7]}) "
            f"failed in {describe(jobs)}: {run['html_url']}")


def session_log():
    issues = gh(f"repos/{repo()}/issues?state=open&per_page=100&sort=created&direction=desc")
    for i in issues:
        if "pull_request" not in i and i["title"].lower().startswith("session log"):
            return i["number"]
    return FALLBACK_LOG


def prs_of(run):
    nums = [p["number"] for p in run.get("pull_requests") or []]
    if not nums:  # empty for some runs: ask by the commit
        nums = [p["number"] for p in gh(f"repos/{repo()}/commits/{run['head_sha']}/pulls") or []
                if p["state"] == "open"]
    return nums


def said_already(number, sha):
    comments = gh(f"repos/{repo()}/issues/{number}/comments?per_page=100&sort=created&direction=desc") or []
    return any(marker(sha) in (c.get("body") or "") for c in comments)


def watched(run):
    """A build a PR's auto-merge waits on: the PR's own (pull_request), or one started by hand on a claude/
    branch (workflow_dispatch: pr_current.py after merging main in, render.yml after its results, #1583)."""
    return run.get("event") == "pull_request" or (
        run.get("event") == "workflow_dispatch" and str(run.get("head_branch") or "").startswith("claude/"))


def latest_run():
    runs = []
    for ev in ("pull_request", "workflow_dispatch"):
        runs += gh(f"repos/{repo()}/actions/workflows/build.yml/runs?event={ev}&status=completed&per_page=50")["workflow_runs"]
    for r in sorted(runs, key=lambda r: r.get("created_at") or "", reverse=True):
        if r["conclusion"] != "failure" or not watched(r):
            continue
        for n in prs_of(r):
            pr = gh(f"repos/{repo()}/pulls/{n}")
            if pr["state"] == "open" and pr.get("auto_merge") and pr["head"]["sha"] == r["head_sha"]:
                return r
    return None


def self_test():
    log = ("2026-12-03T15:47:19Z   ok   test_a::test_x\n"
           "2026-12-03T15:47:19Z   FAIL test_docs_size::test_each_lane_file_under_its_ceiling: docs/lanes/g.md is 12435 bytes\n"
           "  FAIL test_mop::test_head: script error: Lambda capture at index 0 was freed.\n"
           "  FAIL test_mop::test_head: script error: Lambda capture at index 0 was freed.\n"
           "  CACHE_ON_FAILURE: false\n")
    t = failed_tests(log)
    assert [x for x, _ in t] == ["test_docs_size::test_each_lane_file_under_its_ceiling", "test_mop::test_head"], t
    assert t[0][1] == "docs/lanes/g.md is 12435 bytes", t
    jobs = [("test (6/8)", "Run tests", t[:1]), ("export", "", [])]
    assert describe(jobs) == "test (6/8) (Run tests): `test_docs_size::test_each_lane_file_under_its_ceiling`; export", describe(jobs)
    run = {"run_number": 7, "head_sha": "abcdef1234", "html_url": "u/7"}
    pr = {"number": 12, "title": "#5: x", "body": ""}
    assert log_line(pr, run, jobs).startswith("PR #12 red (auto-merge set): build 7 (abcdef1) failed in test (6/8)")
    c = pr_comment(pr, run, jobs)
    assert c.startswith(marker("abcdef1234")) and "  - `test_docs_size::" in c and "- **export**" in c
    assert watched({"event": "pull_request", "head_branch": "x"})
    assert watched({"event": "workflow_dispatch", "head_branch": "claude/gameplay-x"})
    assert not watched({"event": "workflow_dispatch", "head_branch": "main"})
    assert not watched({"event": "push", "head_branch": "claude/x"})
    ok = {"name": "test (1/8)", "status": "completed", "conclusion": "success", "completed_at": "2026-12-06T01:00:00Z"}
    nat = dict(ok, name="native (ubuntu-latest, x, y)")
    other = {"name": "export", "status": "completed", "conclusion": "failure", "completed_at": "2026-12-06T01:00:00Z"}
    import calendar
    t0 = calendar.timegm((2026, 12, 6, 1, 0, 0))
    assert stranded_why([ok, nat, other], [], t0 + 31 * 60) == "unmerged"
    assert stranded_why([ok, nat], [], t0 + 29 * 60) == ""
    assert stranded_why([ok, dict(nat, status="in_progress", conclusion=None)], [], t0 + 99 * 60) == ""
    assert stranded_why([ok, dict(nat, conclusion="failure")], [], t0 + 99 * 60) == ""
    assert stranded_why([other], [], t0 + 99 * 60) == ""
    assert stranded_why([], [{"id": 1}], t0) == "held"
    assert stranded_marker("abc", "held") != stranded_marker("abc", "unmerged") != marker("abc")
    print("pr_red self-test: ok")


def main():
    args = sys.argv[1:]
    if "--self-test" in args:
        return self_test()
    dry = "--dry-run" in args
    if "--sweep" in args:
        return sweep(dry)
    run_id = next((a.split("=", 1)[1] for a in args if a.startswith("--run=")), "")
    run = gh(f"repos/{repo()}/actions/runs/{run_id}") if run_id else latest_run()
    if run is None:
        return print("no failed PR build with auto-merge set among the last 50")
    if run["conclusion"] != "failure":
        return print(f"build {run['run_number']}: {run['conclusion']}; nothing posted")
    if not watched(run):
        return print(f"build {run['run_number']}: a {run.get('event')} run on {run.get('head_branch')}; not a PR's, nothing posted")
    jobs = None
    for n in prs_of(run):
        pr = gh(f"repos/{repo()}/pulls/{n}")
        if pr["state"] != "open" or not pr.get("auto_merge"):
            print(f"PR #{n}: {'auto-merge not set' if pr['state'] == 'open' else pr['state']}; nothing posted")
            continue
        if pr["head"]["sha"] != run["head_sha"]:
            print(f"PR #{n}: moved on since {run['head_sha'][:7]}; nothing posted")
            continue
        if said_already(n, run["head_sha"]):
            print(f"PR #{n}: already told about {run['head_sha'][:7]}; nothing posted")
            continue
        jobs = jobs if jobs is not None else failing_jobs(run["id"])
        body = pr_comment(pr, run, jobs)
        issue = issue_of(pr)
        log = session_log()
        text = log_line(pr, run, jobs)
        targets = [n] + ([issue] if issue else [])
        if dry:
            print(f"would comment on #{', #'.join(map(str, targets))}:\n{body}\nwould post to #{log}: {text}")
            continue
        for t in targets:
            gh(f"repos/{repo()}/issues/{t}/comments", method="POST", fields={"body": body})
        gh(f"repos/{repo()}/issues/{log}/comments", method="POST", fields={"body": text})
        print(f"commented on #{', #'.join(map(str, targets))}; posted to #{log}: {text}")


if __name__ == "__main__":
    main()
