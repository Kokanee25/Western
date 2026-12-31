#!/usr/bin/env python3
"""Play the game live on the GPU pod from a session, turn by turn (#1853, the mission critic).

    python3 tools/pod_play.py start NAME [--start=opening|found|packed|carried|door|evening] [--game-args=--world=valley,--missions]
                                         [--post=ISSUE] [--idle=15] [--max=40]
    python3 tools/pod_play.py turn NAME [--blind] "CMD" "CMD" ...      (or --file=TURN.txt)
    python3 tools/pod_play.py end NAME
    python3 tools/pod_play.py status NAME

`start` makes the channel (a branch claude/play-NAME: tools/gpu/play_channel.py), writes
requests/render/play-NAME.txt (`@live`), commits only that and pushes this claude/ branch: that push
starts render.yml, which builds the game, takes a GPU pod (the $30/month cap, config/gpu_budget.json),
starts the game there with its dev bridge, and relays (tools/gpu/live_relay.py). It waits until the game
answers (about 10-15 minutes: the build, the pod, the valley's load) and prints the status.

`turn` sends one turn: the commands run in order with the game going, then a last screenshot and `read
screen`, then the game stands still until the next turn (your thinking costs no game time). It waits for
the answers (a turn's round trip is about 15-30 s plus its own waits) and prints them; the screenshots are
saved in build/play/NAME/NNNN/ (NAME.jpg for each `screenshot NAME`, last.jpg always): open them.
`--blind` (the critic's hands and eyes, tools/playtest.md) refuses any other command: key, hold, release,
press, turn, nod, shake, wait, screenshot, read screen; and @restart [START] (after a crash), @end. The test keys
(Ctrl + anything, Ctrl+T's fast clock with them) are refused too (#1879).

`end` ends the run (the pod is terminated and checked gone; the record goes to gpu-renders/play-NAME/
with the cost). A run also ends itself after --idle minutes with no turn, or --max in all.
"""
import json
import os
import re
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools", "gpu"))
from play_channel import Channel, answer_path, branch_of, status_of, turn_path, turns_in  # noqa: E402

BLIND_OK = re.compile(r"^(key|hold|release|press|turn|nod|shake|wait|screenshot)\b|^read screen\b|^@restart\b|^@end\b",
                      re.IGNORECASE)
# The test keys aren't a player's (#1879): Ctrl+T's fast clock cost two blind runs their days.
BLIND_NOT = re.compile(r"^key\s+ctrl\+|^(press|hold)\s+(debug_|gunfight)", re.IGNORECASE)


def not_a_players(cmds):
    """The commands of a blind turn that aren't a player's hands or eyes."""
    return [c for c in cmds if not BLIND_OK.match(c) or BLIND_NOT.match(c)]


def _opt(args, name, default=None):
    for a in args:
        if a.startswith(f"--{name}="):
            return a.split("=", 1)[1]
    return default


def _git(*a, check=True):
    r = subprocess.run(["git", "-C", ROOT] + list(a), capture_output=True, text=True)
    if check and r.returncode != 0:
        raise SystemExit(f"git {' '.join(a[:2])}: {r.stderr.strip()[:300]}")
    return r.stdout.strip()


def _push_branch(branch):
    for i in range(4):
        r = subprocess.run(["git", "-C", ROOT, "push", "-q", "-u", "origin", branch], capture_output=True, text=True)
        if r.returncode == 0:
            return
        time.sleep(2 ** (i + 1))
    raise SystemExit(f"couldn't push {branch}: {r.stderr.strip()[:300]}")


def local_dir(name):
    d = os.path.join(ROOT, "build", "play", name)
    os.makedirs(d, exist_ok=True)
    return d


def wait_status(ch, until, minutes):
    deadline = time.time() + minutes * 60
    last = None
    while time.time() < deadline:
        if ch.fetch():
            st = status_of(ch)
            if st.get("state") != last:
                last = st.get("state")
                print(f"[{time.strftime('%H:%M:%S')}] {json.dumps(st)}", flush=True)
            if st.get("state") in until:
                return st
        time.sleep(15)
    return None


def start(name, args):
    branch = _git("rev-parse", "--abbrev-ref", "HEAD")
    if not branch.startswith("claude/"):
        raise SystemExit(f"start from a claude/ branch (render.yml runs only there), not {branch}")
    st = _opt(args, "start", "opening")
    lines = ["# A live play on the GPU (#1853): tools/pod_play.py wrote this; tools/gpu/live_relay.py plays it.",
             f"@live {branch_of(name)}",
             f"@game-args {_opt(args, 'game-args', '--world=valley,--missions')}",
             f"@start {st}",
             f"@idle {_opt(args, 'idle', '15')}",
             f"@max {_opt(args, 'max', '40')}"]
    if _opt(args, "post"):
        lines.append(f"@post {_opt(args, 'post')}")
    ch = Channel(ROOT, branch_of(name))
    ch.commit({"README.md": f"# {branch_of(name)}\n\nA live play's channel (#1853, tools/gpu/play_channel.py): "
               "turns in in/, answers in out/. Made by tools/pod_play.py; the runner deletes it when the play ends.\n"},
              f"play {name}: the channel", create=True)
    req = os.path.join("requests", "render", f"play-{name}.txt")
    os.makedirs(os.path.join(ROOT, "requests", "render"), exist_ok=True)
    open(os.path.join(ROOT, req), "w").write("\n".join(lines) + "\n")
    _git("add", req)
    _git("commit", "-q", "-m", f"Live play {name} on the GPU pod (#1853): its request", "--", req)
    _push_branch(branch)
    print(f"pushed {req}: render.yml builds the game and takes a pod (about 10-15 min before it answers)", flush=True)
    s = wait_status(ch, ("live", "ended"), 45)
    if not s:
        print("no answer from the runner in 45 min: look at Actions -> GPU render")
        return 1
    return 0 if s.get("state") == "live" else 1


def turn(name, args):
    cmds = [a for a in args if not a.startswith("--")]
    f = _opt(args, "file")
    if f:
        cmds += [l.rstrip("\n") for l in open(f)]
    cmds = [c.strip() for c in cmds if c.strip() and not c.strip().startswith("#")]
    if not cmds:
        raise SystemExit("a turn needs commands")
    if "--blind" in args:
        bad = not_a_players(cmds)
        if bad:
            raise SystemExit(f"not a player's hands or eyes (tools/playtest.md): {bad}")
    ch = Channel(ROOT, branch_of(name))
    if not ch.fetch():
        raise SystemExit(f"no play {name} (no {branch_of(name)} on GitHub)")
    st = status_of(ch)
    if st.get("state") != "live":
        raise SystemExit(f"the play isn't live: {json.dumps(st)}")
    n = (max(turns_in(ch.files("in")) or [0])) + 1
    ch.commit({turn_path(n): "\n".join(cmds) + "\n"}, f"play {name}: turn {n}")
    waits = sum(float(c.split()[1]) for c in cmds if c.startswith("wait ") and len(c.split()) > 1
                and re.fullmatch(r"[\d.]+", c.split()[1]))
    deadline = time.time() + 300 + waits * 1.5 + (900 if any(c.startswith("@restart") for c in cmds) else 0)
    while time.time() < deadline:
        time.sleep(3)
        if not ch.fetch():
            continue
        text = ch.read(answer_path(n))
        if text is None:
            if status_of(ch).get("state") == "ended":
                print(f"the play ended before turn {n} was answered: {json.dumps(status_of(ch))}")
                return 1
            continue
        d = os.path.join(local_dir(name), f"{n:04d}")
        os.makedirs(d, exist_ok=True)
        open(os.path.join(d, "answers.jsonl"), "w").write(text)
        for p in ch.files(f"out/{n:04d}/"):
            data = ch.read(p, binary=True)
            if data is not None:
                open(os.path.join(d, os.path.basename(p)), "wb").write(data)
        print(f"turn {n}:")
        for line in text.splitlines():
            a = json.loads(line)
            if a.get("cmd") in ("pause off", "pause on"):
                continue
            if str(a.get("cmd", "")).startswith("screenshot "):
                continue
            print(json.dumps(a))
        for p in sorted(os.listdir(d)):
            if p.endswith(".jpg"):
                print("screenshot:", os.path.relpath(os.path.join(d, p), ROOT))
        return 0
    print(f"no answer to turn {n} in time: `status {name}`")
    return 1


def end(name):
    ch = Channel(ROOT, branch_of(name))
    if not ch.fetch():
        print("no such play (or already ended and its channel deleted)")
        return 0
    if status_of(ch).get("state") != "ended":
        n = (max(turns_in(ch.files("in")) or [0])) + 1
        ch.commit({turn_path(n): "@end\n"}, f"play {name}: end")
        st = wait_status(ch, ("ended",), 10)
    else:
        st = status_of(ch)
    print(json.dumps(st or {}))
    print(f"the record and the cost: requests/render/out/play-{name}/ once published "
          f"(python3 tools/gpu_render.py wait play-{name})")
    return 0


def status(name):
    ch = Channel(ROOT, branch_of(name))
    if not ch.fetch():
        print("no such play (or ended and its channel deleted)")
        return 1
    print(json.dumps(status_of(ch), indent=1))
    return 0


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 0
    what, name, rest = argv[0], argv[1], argv[2:]
    if what == "start":
        return start(name, rest)
    if what == "turn":
        return turn(name, rest)
    if what == "end":
        return end(name)
    if what == "status":
        return status(name)
    print(__doc__)
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
