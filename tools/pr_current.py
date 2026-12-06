#!/usr/bin/env python3
"""Keep the sessions' PRs current with main (#1410; .github/workflows/pr_current.yml).

When main moves (and when a PR opens), every open same-repo PR from a `claude/` branch that
GitHub says can't merge is tried here: main is merged into it, and a conflict only in the
union-merged files (each lane's log and notes, UNION below) is settled by keeping both sides'
lines, as `.gitattributes`' merge=union does. Then the merge is pushed to the PR's branch and its
"Test and build" is started by hand with `since=` the old head, so it picks the tests as a push to
the PR would (a push made with the workflow's own token starts no workflow). A real conflict (any
other file) is left alone: the PR gets one comment naming the files, and again only when the set of
files changes; when the PR has auto-merge set it would sit stranded, so its issue gets the same comment
and the session log one line (#1550, as tools/pr_red.py does for a red build). PRs that merge cleanly
are left as they are (no CI minutes spent on them).

  python3 tools/pr_current.py --dry-run            # what it would do, nothing pushed or posted
  python3 tools/pr_current.py --pr=1234 --dry-run  # one PR
  python3 tools/pr_current.py --self-test          # the rules, offline

Needs `gh` (GH_TOKEN) and a checkout with `origin`. Writes a summary to $GITHUB_STEP_SUMMARY.
"""
import json
import os
import re
import subprocess
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pr_red  # noqa: E402 (its issue_of and session_log; the workflow copies it beside this one)

# Files whose conflicts are settled by keeping both sides (keep in step with .gitattributes).
UNION = ["docs/status/*.md", "docs/lanes/*.md", "docs/PARTS.md", "docs/parts/*.md"]
MARK = "<!-- pr-current:"
STALE_DAYS = 14  # a PR nobody touched in this long is left alone


def is_union(path):
    # As in .gitattributes, `*` stops at a `/`.
    return any(re.fullmatch(re.escape(p).replace(r"\*", "[^/]*"), path) for p in UNION)


def all_union(paths):
    return bool(paths) and all(is_union(p) for p in paths)


def sh(*args, check=True, inp=None):
    r = subprocess.run(args, capture_output=True, text=True, input=inp)
    if check and r.returncode != 0:
        raise RuntimeError(f"{' '.join(args)}: {r.stderr.strip()[:400]}")
    return r


def gh(path, *extra, method="GET", fields=None):
    args = ["gh", "api", "-X", method, path, *extra]
    for k, v in (fields or {}).items():
        args += ["-f", f"{k}={v}"]
    out = sh(*args).stdout
    return json.loads(out) if out.strip() else None


def repo():
    return os.environ.get("GITHUB_REPOSITORY") or "Kokanee25/Western"


def open_prs(only):
    if only:
        return [gh(f"repos/{repo()}/pulls/{only}")]
    prs, page = [], 1
    while True:
        batch = gh(f"repos/{repo()}/pulls?state=open&per_page=100&page={page}")
        prs += batch
        if len(batch) < 100:
            return prs
        page += 1


def wanted(pr, only):
    if pr["state"] != "open" or not pr["head"]["ref"].startswith("claude/"):
        return "not an open claude/ PR"
    if pr["head"]["repo"] is None or pr["head"]["repo"]["full_name"] != repo():
        return "from a fork"
    if pr["base"]["ref"] != "main":
        return "not into main"
    if not only:
        age = time.time() - time.mktime(time.strptime(pr["updated_at"], "%Y-%m-%dT%H:%M:%SZ"))
        if age > STALE_DAYS * 86400:
            return f"untouched for {STALE_DAYS}+ days"
    return ""


def mergeable(number):
    """GitHub works it out lazily: ask until it knows (None: still unknown)."""
    for _ in range(6):
        pr = gh(f"repos/{repo()}/pulls/{number}")
        if pr["mergeable"] is not None:
            return pr["mergeable"], pr
        time.sleep(5)
    return None, pr


def union_resolve(path):
    """Settle one conflicted file by keeping both sides; False if it can't (added/deleted)."""
    stages = {}
    for n in (1, 2, 3):
        r = sh("git", "show", f":{n}:{path}", check=False)
        if r.returncode != 0:
            return False
        stages[n] = r.stdout
    tmp = os.environ.get("RUNNER_TEMP", "/tmp")
    files = []
    for n in (2, 1, 3):
        f = os.path.join(tmp, f"union.{n}")
        with open(f, "w") as fh:
            fh.write(stages[n])
        files.append(f)
    sh("git", "merge-file", "--union", *files, check=False)
    with open(files[0]) as src, open(path, "w") as dst:
        dst.write(src.read())
    sh("git", "add", path)
    return True


def try_merge(ref):
    """Merge origin/main into the PR's head; ("clean"|"union"|"conflict", files)."""
    sh("git", "fetch", "-q", "origin", "main", ref)
    sh("git", "checkout", "-q", "-B", "pr-current", f"origin/{ref}")
    r = sh("git", "merge", "--no-edit", "-m", f"Merge main into {ref} (pr_current.yml: union-only conflicts)",
           "origin/main", check=False)
    if r.returncode == 0:
        return "clean", []
    files = sh("git", "diff", "--name-only", "--diff-filter=U").stdout.split()
    if not files:  # not a conflict: unrelated histories (a shallow clone), a dirty tree...
        sh("git", "merge", "--abort", check=False)
        raise RuntimeError("merge failed: " + (r.stderr or r.stdout).strip()[:300])
    if all_union(files) and all(union_resolve(f) for f in files):
        sh("git", "commit", "-q", "--no-edit")
        return "union", files
    sh("git", "merge", "--abort", check=False)
    return "conflict", files


def last_mark(number):
    """The file list in the newest comment this bot left on the PR, or None."""
    comments = gh(f"repos/{repo()}/issues/{number}/comments?per_page=100")
    for c in reversed(comments):
        body = c.get("body") or ""
        if MARK in body:
            return body.split(MARK, 1)[1].split("-->", 1)[0].strip()
    return None


def conflict_comment(files):
    key = ",".join(sorted(files))
    lines = "\n".join(f"- `{f}`" for f in sorted(files))
    return (f"{MARK} {key} -->\nMain has moved and this PR now conflicts with it in:\n\n{lines}\n\n"
            "Those aren't union-merged files, so the bot left them for this PR's session: "
            "`git fetch origin main && git merge origin/main`, settle them, run the tests, push.\n\n"
            "---\n_Posted by `pr_current.yml` (#1410)._"), key


def stranded_line(n, files, issue):
    """One line for the session log: a PR with auto-merge set that conflicts with main (#1550)."""
    return (f"PR #{n} conflicts with main (auto-merge set, it won't land)" + (f", issue #{issue}" if issue else "")
            + ": " + ", ".join(f"`{f}`" for f in sorted(files)) + ". Merge main in, settle them, push.")


def handle(pr, dry, log):
    n, ref, head = pr["number"], pr["head"]["ref"], pr["head"]["sha"]
    ok, pr = mergeable(n)
    if ok is None:
        return log(n, ref, "GitHub hasn't worked out whether it merges; left")
    if ok:
        return log(n, ref, "merges cleanly; left")
    kind, files = try_merge(ref)
    if kind == "conflict":
        body, key = conflict_comment(files)
        if last_mark(n) == key:
            return log(n, ref, f"real conflict in {key}; already said")
        stranded = pr.get("auto_merge") is not None
        issue = pr_red.issue_of(pr) if stranded else None
        if not dry:
            gh(f"repos/{repo()}/issues/{n}/comments", method="POST", fields={"body": body})
            if issue:
                gh(f"repos/{repo()}/issues/{issue}/comments", method="POST",
                   fields={"body": f"PR #{n} has auto-merge set, so it won't land till this is settled. "
                           + body.split("\n", 1)[1]})
            if stranded:
                gh(f"repos/{repo()}/issues/{pr_red.session_log()}/comments", method="POST",
                   fields={"body": stranded_line(n, files, issue)})
        told = "PR" + (f", #{issue}" if issue else "") + (" and the session log" if stranded else "")
        return log(n, ref, f"real conflict in {key}; " + (f"would tell {told}" if dry else f"told {told}"))
    what = "merged main in" + (f" (kept both sides of {', '.join(files)})" if files else "")
    if dry:
        return log(n, ref, what + "; dry run, not pushed")
    r = sh("git", "push", "-q", "origin", f"HEAD:refs/heads/{ref}", check=False)
    if r.returncode != 0:
        # Most likely main changed a workflow file, which this token may not push; or the session pushed.
        body = (f"{MARK} push-failed -->\nMain moved; the bot merged it into this branch but couldn't push "
                f"(`{r.stderr.strip()[:200]}`). Merge main in yourself.\n\n---\n_Posted by `pr_current.yml` (#1410)._")
        if last_mark(n) != "push-failed":
            gh(f"repos/{repo()}/issues/{n}/comments", method="POST", fields={"body": body})
        return log(n, ref, what + "; push refused, commented")
    gh(f"repos/{repo()}/actions/workflows/build.yml/dispatches", method="POST",
       fields={"ref": ref, "inputs[since]": head})
    held = clear_held(sh("git", "rev-parse", "HEAD").stdout.strip())
    return log(n, ref, what + "; pushed, Test and build started" + (f", {held} held run(s) removed" if held else ""))


def held_runs(runs, sha):
    """The PR's own "Test and build" runs that GitHub held for approval because this bot pushed (#1592)."""
    return [r for r in runs if r.get("head_sha") == sha and r.get("event") == "pull_request"
            and r.get("conclusion") == "action_required"
            and (r.get("triggering_actor") or {}).get("login") == "github-actions[bot]"]


def clear_held(sha, tries=8):
    """GitHub holds the pull_request run of a push made with this token for a person's approval
    (action_required), and a held run blocks auto-merge though the dispatched run's required checks pass
    (#1599). The dispatched run is the PR's build, so the held one is deleted: nothing of the PR's runs."""
    for _ in range(tries):
        time.sleep(8)
        runs = gh(f"repos/{repo()}/actions/workflows/build.yml/runs?head_sha={sha}&per_page=20")["workflow_runs"]
        held = held_runs(runs, sha)
        if held:
            for r in held:
                gh(f"repos/{repo()}/actions/runs/{r['id']}", method="DELETE")
            return len(held)
    return 0


def self_test():
    assert is_union("docs/status/2026-11-24_onward.md")
    assert is_union("docs/lanes/gameplay.md") and is_union("docs/PARTS.md") and is_union("docs/parts/fire.md")
    assert not is_union("docs/status/sub/x.md") and not is_union("src/main.gd") and not is_union("CLAUDE.md")
    assert all_union(["docs/PARTS.md", "docs/lanes/art.md"])
    assert not all_union([]) and not all_union(["docs/PARTS.md", "DESIGN.md"])
    body, key = conflict_comment(["b.gd", "a.gd"])
    assert key == "a.gd,b.gd" and body.split(MARK, 1)[1].split("-->", 1)[0].strip() == key
    line = stranded_line(12, ["b.gd", "a.gd"], 34)
    assert line.startswith("PR #12 conflicts") and "issue #34" in line and line.index("a.gd") < line.index("b.gd")
    bot = {"login": "github-actions[bot]"}
    runs = [{"id": 1, "head_sha": "s", "event": "pull_request", "conclusion": "action_required", "triggering_actor": bot},
            {"id": 2, "head_sha": "s", "event": "workflow_dispatch", "conclusion": None, "triggering_actor": bot},
            {"id": 3, "head_sha": "s", "event": "pull_request", "conclusion": "action_required",
             "triggering_actor": {"login": "someone"}},
            {"id": 4, "head_sha": "t", "event": "pull_request", "conclusion": "action_required", "triggering_actor": bot}]
    assert [r["id"] for r in held_runs(runs, "s")] == [1]
    attrs = open(os.path.join(os.path.dirname(__file__), "..", ".gitattributes")).read()
    for p in UNION:
        assert f"{p} merge=union" in attrs, f".gitattributes lacks {p} merge=union"
    print("pr_current self-test: ok")


def main():
    args = sys.argv[1:]
    if "--self-test" in args:
        return self_test()
    dry = "--dry-run" in args
    only = next((a.split("=", 1)[1] for a in args if a.startswith("--pr=")), "")
    sh("git", "config", "user.name", "github-actions[bot]")
    sh("git", "config", "user.email", "41898282+github-actions[bot]@users.noreply.github.com")
    rows = []

    def log(n, ref, what):
        print(f"#{n} {ref}: {what}")
        rows.append(f"| #{n} | `{ref}` | {what} |")

    for pr in open_prs(only):
        why = wanted(pr, only)
        if why:
            print(f"#{pr['number']} {pr['head']['ref']}: skipped ({why})")
            continue
        try:
            handle(pr, dry, log)
        except Exception as e:  # one PR's trouble never stops the rest
            log(pr["number"], pr["head"]["ref"], f"error: {e}")
            sh("git", "merge", "--abort", check=False)
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a") as f:
            f.write(("## Keep PRs current" + (" (dry run)" if dry else "") + "\n\n| PR | Branch | What |\n|---|---|---|\n")
                    + ("\n".join(rows) or "| | | no claude/ PR needed it |") + "\n")


if __name__ == "__main__":
    main()
