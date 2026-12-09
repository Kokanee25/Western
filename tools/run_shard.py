#!/usr/bin/env python3
"""Run the tests as CI runs them: the valley's tests each in their own Godot process (#1412).

A test that builds the valley (scenes/valley.tscn) leaves the engine changed in ways no check can
list or put back: Jolt's bodies and their order, the physics server's caches, timers made by
SceneTree.create_timer. The next valley test then went differently in a long run than alone
(test_doctors_door after test_cast_holds, #1643; the bakery #1336; the cabin #1369). So this runs a
shard's files in their order, but each valley test in a process of its own and the other files
together between them. tests/run_tests.gd does the work; this only splits and adds up.

    python3 tools/run_shard.py --shard=3/8 [--files=a.gd,b.gd]   # CI's shard 3 of 8 (what build.yml runs)
    python3 tools/run_shard.py --only=test_valley --shuffle=42      # any of run_tests.gd's arguments
    python3 tools/run_shard.py --one-process ...                    # all in one process, as before #1412
    python3 tools/run_shard.py --replay-shard=6 --run=47573004253   # CI's shard 6 of that run, its order
    python3 tools/run_shard.py --replay-shard=6 --run=47573004253 --list   # only print the order

--replay-shard reads the job's log through `gh api` (the first `files:` line every run prints; an
older log's `time` lines), warns if this checkout isn't the run's commit, and runs those files in
that order with CI's one worker thread (override.cfg, written for the run and taken away after).
Godot is $GODOT, else ~/godot/godot, else `godot` on the PATH (--godot=PATH to choose).
"""
import json
import os
import re
import shutil
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TESTS = os.path.join(ROOT, "tests")
REPO = "Kokanee25/Western"
OVERRIDE = os.path.join(ROOT, "override.cfg")
ONE_THREAD = "[threading]\nworker_pool/max_threads=1\n"
SUMMARY = re.compile(r"^(\d+) passed, (\d+) failed \(([0-9.]+)s\)")
FILES_LINE = re.compile(r"(?:^|\s)files: (test_[\w.,]+\.gd)\s*$")
TIME_LINE = re.compile(r"\s{2}time (test_\w+\.gd) ([0-9.]+)s\s*$")
RESULT_LINE = re.compile(r"\s{2}(?:ok  |FAIL) (test_\w+)::")


def godot_path(given):
    if given:
        return given
    if os.environ.get("GODOT"):
        return os.environ["GODOT"]
    home = os.path.expanduser("~/godot/godot")
    return home if os.path.exists(home) else (shutil.which("godot") or "godot")


def valley_helpers():
    """tests/ scripts that aren't test files but build the valley (slice_whole.gd)."""
    out = []
    for f in sorted(os.listdir(TESTS)):
        if f.endswith(".gd") and not f.startswith("test_"):
            with open(os.path.join(TESTS, f), encoding="utf-8") as fh:
                if "valley.tscn" in fh.read():
                    out.append(f)
    return out


def builds_valley(name, helpers):
    """A test file that builds the valley: names scenes/valley.tscn, or a helper that does."""
    with open(os.path.join(TESTS, name), encoding="utf-8") as fh:
        text = fh.read()
    return "valley.tscn" in text or any(h in text for h in helpers)


## A file marked to run in a process of its own (#1678): a measure of the process's memory counts what the
## file before it left (test_member_memory's hotel read 20.1 KB a member after test_gang, 19.8 alone).
ALONE_MARK = "# run_shard: alone"


def runs_alone(name, helpers):
    """A file run in its own process: a valley test, or one marked ALONE_MARK."""
    if builds_valley(name, helpers):
        return True
    with open(os.path.join(TESTS, name), encoding="utf-8") as fh:
        return ALONE_MARK in fh.read()


def groups(files, isolate=True):
    """The files in their order, cut into processes: each valley test (and each marked alone) on its
    own, the rest together."""
    if not isolate:
        return [files] if files else []
    helpers = valley_helpers()
    out, batch = [], []
    for f in files:
        if runs_alone(f, helpers):
            if batch:
                out.append(batch)
                batch = []
            out.append([f])
        else:
            batch.append(f)
    if batch:
        out.append(batch)
    return out


def godot_cmd(godot, args):
    return [godot, "--headless", "--fixed-fps", "60", "-s", "res://tests/run_tests.gd", "--"] + args


def listed_files(godot, args):
    """The files run_tests.gd would run for these arguments (its --list), in its order."""
    p = subprocess.run(godot_cmd(godot, args + ["--list"]), cwd=ROOT, capture_output=True, text=True)
    files = None
    for line in p.stdout.splitlines():
        m = FILES_LINE.search(line)
        if m:
            files = m.group(1).split(",")
        elif line.startswith("files: ") and line.strip() == "files:":
            files = []
    if p.returncode != 0 or files is None:
        sys.stdout.write(p.stdout + p.stderr)
        sys.exit("run_shard: run_tests.gd --list failed (exit %d)" % p.returncode)
    return files


def run_group(godot, files, passthrough):
    """One Godot process over `files`, its output streamed. (passed, failures, seconds)."""
    cmd = godot_cmd(godot, ["--order=" + ",".join(files)] + passthrough)
    t0 = time.time()
    p = subprocess.Popen(cmd, cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                         text=True, bufsize=1)
    passed, failures, in_list, summary = 0, [], False, False
    for line in p.stdout:
        sys.stdout.write(line)
        m = SUMMARY.match(line.strip())
        if m:
            passed, summary, in_list = int(m.group(1)), True, True
            continue
        if in_list and line.startswith("  - "):
            failures.append(line[4:].rstrip())
    p.wait()
    seconds = time.time() - t0
    if p.returncode != 0 and not failures:
        failures.append("%s: the process ended with %d%s" % (
            ",".join(files), p.returncode, "" if summary else " before its summary (a crash?)"))
    sys.stdout.flush()
    return passed, failures, seconds


def gh_json(path):
    return json.loads(subprocess.run(["gh", "api", path], check=True, capture_output=True, text=True).stdout)


def replay_order(shard, run_id):
    """CI's shard `shard` of run `run_id`: (files in order, the run's commit, ran isolated?)."""
    run = gh_json("repos/%s/actions/runs/%s" % (REPO, run_id))
    jobs = []
    page = 1
    while True:
        got = gh_json("repos/%s/actions/runs/%s/jobs?per_page=100&page=%d" % (REPO, run_id, page))["jobs"]
        jobs += got
        if len(got) < 100:
            break
        page += 1
    job = next((j for j in jobs if re.match(r"test \(%d/\d+\)$" % shard, j["name"])), None)
    if job is None:
        sys.exit("run_shard: run %s has no job 'test (%d/N)'" % (run_id, shard))
    log = subprocess.run(["gh", "api", "repos/%s/actions/jobs/%d/logs" % (REPO, job["id"])],
                         check=True, capture_output=True, text=True).stdout
    for line in log.splitlines():
        m = FILES_LINE.search(line)
        if m:
            return m.group(1).split(","), run["head_sha"], "run_shard:" in log
    # (a log from before #1412: the files in the order they finished, and the one it stopped in)
    files = []
    for line in log.splitlines():
        m = TIME_LINE.search(line) or RESULT_LINE.search(line)
        if m:
            f = m.group(1) if m.group(1).endswith(".gd") else m.group(1) + ".gd"
            if f not in files:
                files.append(f)
    if not files:
        sys.exit("run_shard: no files found in job %s's log" % job["name"])
    return files, run["head_sha"], False


def main(argv):
    godot = None
    isolate = True
    list_only = False
    replay = run_id = None
    passthrough, select = [], []
    for a in argv:
        if a.startswith("--godot="):
            godot = a[len("--godot="):]
        elif a == "--one-process":
            isolate = False
        elif a == "--list":
            list_only = True
        elif a.startswith("--replay-shard="):
            replay = int(a[len("--replay-shard="):])
        elif a.startswith("--run="):
            run_id = a[len("--run="):]
        elif a.startswith(("--shard=", "--files=", "--shuffle=", "--order=")):
            select.append(a)  # (which files and their order: settled once, by --list)
        else:
            passthrough.append(a)  # (--only=, --leaks=off, --repeat=: each process takes them)
    godot = godot_path(godot)

    wrote_override = False
    if replay is not None:
        if not run_id:
            sys.exit("run_shard: --replay-shard needs --run=<the Actions run id>")
        files, sha, was_isolated = replay_order(replay, run_id)
        head = subprocess.run(["git", "rev-parse", "HEAD"], cwd=ROOT, capture_output=True, text=True).stdout.strip()
        print("replay: run %s shard %d, %d files, its commit %s%s" % (
            run_id, replay, len(files), sha[:10],
            "" if head == sha else " (this checkout is %s: `git checkout %s` to match it)" % (head[:10], sha[:10])))
        if not was_isolated:
            isolate = False
            print("replay: that run had every file in one process (before #1412): so does this one")
        if not list_only and not os.path.exists(OVERRIDE):
            with open(OVERRIDE, "w") as fh:
                fh.write(ONE_THREAD)
            wrote_override = True
            print("replay: override.cfg written for one worker thread, as CI (taken away after)")
    else:
        files = listed_files(godot, select)

    plan = groups(files, isolate)
    print("files: %s" % ",".join(files))
    print("run_shard: %d files in %d processes (%d valley tests each alone)" % (
        len(files), len(plan), sum(1 for g in plan if len(g) == 1 and builds_valley(g[0], valley_helpers()))
        if isolate else 0))
    if list_only:
        return 0

    os.environ["SALTCREEK_FEEL_APPEND"] = "1"  # (each process adds its feel numbers: tests/feel.gd)
    feel = os.path.expanduser("~/.local/share/godot/app_userdata/Salt Creek/feel_measured.json")
    if os.path.exists(feel):
        os.remove(feel)
    t0 = time.time()
    passed, failures = 0, []
    try:
        for i, g in enumerate(plan):
            print("run_shard: process %d of %d: %s" % (i + 1, len(plan), ",".join(g)))
            sys.stdout.flush()
            p, f, s = run_group(godot, g, passthrough)
            passed += p
            failures += f
            print("run_shard: process %d took %.1fs" % (i + 1, s))
    finally:
        if wrote_override:
            os.remove(OVERRIDE)
    print("\nrun_shard: %d passed, %d failed in %d processes (%.1fs)" % (
        passed, len(failures), len(plan), time.time() - t0))
    for f in failures:
        print("  - %s" % f)
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
