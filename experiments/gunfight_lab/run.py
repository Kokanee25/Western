#!/usr/bin/env python3
"""The gunfight lab's runner (README.md): every fight in its own headless game, a few at a time.

    python3 experiments/gunfight_lab/run.py --out=build/gunfight_lab/base            # the baseline matrix
    python3 experiments/gunfight_lab/run.py --scenarios=street --hours=golden --weapons=revolver \\
        --styles=hold,cover,push --seeds=1-8 --bodies=studio --out=build/gunfight_lab/try
    python3 experiments/gunfight_lab/run.py --list --out=...                          # what it would run
    python3 experiments/gunfight_lab/run.py --sheet=street_golden_revolver_cover_studio_s2 --out=...  # drawn, its sheet

Each fight is `gf_fight ...` as the game's --bridge-script (so it starts on the same frame every
time: a seed gives the same fight), its record in OUT/fights/<name>.json, its log in OUT/logs/.
A fight already recorded is skipped, so a run can be resumed. --jobs=N games at once (default: the
cores). --max=S caps a fight (180 s). --opening=draw: your gun starts away and they turn after 3 s (as you play it); --variant=A|B|C the gang's (OutlawBrain.Variant; C, all three
fixes, unless said). Then analyse.py OUT writes OUT/baseline.md and .json.
--sheet=NAME draws that one fight (xvfb and lavapipe; --every=S between pairs of frames, --size=WxH)
into OUT/sheets/NAME/ (fight.json, shots/, sheet.png): the same fight as the headless one.
--physics-thread=on|off: physics on its own thread or not for this run's games (more-cores step 6;
written to the game's user://engine.cfg while it runs, then put back); without it, as the game is set.
--joe=1: Joe beside you (CompanionBrain, #843); the record gets a "joe" part (joe_stats.py sums them).
--cap=off: no cap on the men ticking full near you (PeopleTick.cap_on, #1670), for an A/B of the fight;
--cap=every2: the cap's men all every 2nd tick (step 12's; PeopleTick.cap_far_on off, #1694).
--cap=N: the cap's numbers (PeopleTickTuning.full_cap and cap_middle) both N (12: step 12's), for step 17's A/B (#1735).
--tick=off: a full man's tick as before step 14 (HumanBody.lean_pose and quiet_fingers off, #1700), its A/B.
--pose=off: the library men's pose in script, not native (HumanBody.native_pose off, step 15, #1714), its A/B.
--look=off: the look's maths in script, not native (Senses.native_look off, step 16, #1717), its A/B.
--leans=off: a native man's leans summed joint by joint (HumanBody.sparse_leans off, step 18, #1762), its A/B.
--threads=off: the men's first halves on the main thread, not the worker pool (Settings.people_threads, step 18).
--yardstick: the machine's yardstick (yardstick.gd) timed before each fight, for saloon B's gate (#1867).
--wallclock: the game's millisecond budgets, not --deterministic's counts (for the frame; C2, #1374).
--render-thread=on|off: the renderer on its own thread or not for the fights (more-cores step 7;
Godot's --render-thread separate|safe on each game's command line); without it, as the game is set.
A --sheet is always drawn on the main thread (its shots are the frames it sets up).
"""
import itertools
import json
import queue
import os
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def opt(args, name, default=None):
    for a in args:
        if a.startswith(f"--{name}="):
            return a.split("=", 1)[1]
        if a == f"--{name}":
            return True
    return default


def seeds(spec):
    out = []
    for part in str(spec).split(","):
        if "-" in part:
            a, b = part.split("-")
            out += list(range(int(a), int(b) + 1))
        elif part:
            out.append(int(part))
    return out


def name_of(f):
    name = "{scenario}_{hour}_{weapon}_{style}_{bodies}_s{seed}".format(**f)
    return name + ("_" + f["opening"] if f.get("opening") else "")


def matrix(args):
    keys = {
        "scenario": opt(args, "scenarios", "street,saloon,ambush").split(","),
        "hour": opt(args, "hours", "golden,night").split(","),
        "weapon": opt(args, "weapons", "revolver,shotgun").split(","),
        "style": opt(args, "styles", "hold,cover,push").split(","),
        "bodies": opt(args, "bodies", "studio").split(","),
        "seed": seeds(opt(args, "seeds", "1-6")),
        "variant": [opt(args, "variant", "C")],
        "opening": opt(args, "opening", "").split(","),
        "fixes": [opt(args, "fixes", "all")],  # variant D's: all, none, a+b, -a (all but a)  # "" (as the arena starts), draw, shoot; several: a,b
    }
    return [dict(zip(keys, combo)) for combo in itertools.product(*keys.values())]


def world_of(scenario):
    with open(os.path.join(ROOT, "experiments", "gunfight_lab", "scenarios.json")) as fh:
        return json.load(fh)["scenarios"].get(scenario, {}).get("world", "town")


def yardstick(out, name, godot):
    """The machine's yardstick (yardstick.gd) timed just before a fight, nothing else of ours running
    (--jobs=1): OUT/yardstick/NAME.json, the gate's scale (gate.py; #1867)."""
    d = os.path.join(out, "yardstick")
    os.makedirs(d, exist_ok=True)
    cmd = [godot, "--headless", "--path", ROOT, "-s", "res://experiments/gunfight_lab/yardstick.gd", "--",
           "--out=" + os.path.abspath(os.path.join(d, name + ".json"))]
    try:
        subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=300)
    except subprocess.TimeoutExpired:
        pass


def run_one(f, out, ports, max_s, godot):
    name = name_of(f)
    rec = os.path.join(out, "fights", name + ".json")
    if os.path.exists(rec):
        return name, "kept", 0.0
    script = os.path.join(out, "scripts", name + ".txt")
    with open(script, "w") as fh:
        fh.write("gf_fight {scenario} hour={hour} weapon={weapon} style={style} bodies={bodies} seed={seed} variant={variant} opening={opening} fixes={fixes} dress={dress} falls={falls} momentum={momentum} joe={joe} cap={cap} tick={tick} pose={pose} look={look} leans={leans} threads={threads} max={max} out={out}\nquit\n".format(
            max=max_s, out=os.path.abspath(rec), dress=opt(sys.argv[1:], "dress", ""), joe=opt(sys.argv[1:], "joe", ""), cap=opt(sys.argv[1:], "cap", ""), tick=opt(sys.argv[1:], "tick", ""), pose=opt(sys.argv[1:], "pose", ""), look=opt(sys.argv[1:], "look", ""), leans=opt(sys.argv[1:], "leans", ""), threads=opt(sys.argv[1:], "threads", ""),
            falls=opt(sys.argv[1:], "falls", ""), momentum=opt(sys.argv[1:], "momentum", ""), **f))
    # --wallclock: spread work by the game's own milliseconds (WorkBudget), not World.deterministic's
    # counts, for the frame as the game has it (C2, #1374: a cover step's 400 "asks" could be 40 ms of
    # sweeps where the game's 4 ms buys five). The fights' choices then depend on the machine.
    det = [] if "--wallclock" in sys.argv[1:] else ["--deterministic"]
    cmd = [godot, "--headless", "--fixed-fps", "60", "--path", ROOT, "--", "--dev-bridge"] + det + ["--bridge-port=PORT",
           f"--bridge-script={os.path.abspath(script)}"]
    # --game-args=A,B: more of the game's own (--jolt-sight: sight lines asked of Jolt, the before).
    cmd += [a for a in opt(sys.argv[1:], "game-args", "").split(",") if a]
    # An arena in the valley (saloon B, C1 #1349) loads the valley, not the old town.
    if world_of(f["scenario"]) == "valley" and "--world=valley" not in cmd:
        cmd.append("--world=valley")
    render = opt(sys.argv[1:], "render-thread")
    if render:
        cmd[1:1] = ["--render-thread", "separate" if render == "on" else "safe"]
    if "--yardstick" in sys.argv[1:]:
        yardstick(out, name, godot)
    t0 = time.time()
    port = ports.get()
    cmd[cmd.index("--bridge-port=PORT")] = f"--bridge-port={port}"
    try:
        with open(os.path.join(out, "logs", name + ".log"), "w") as log:
            subprocess.run(cmd, stdout=log, stderr=subprocess.STDOUT, timeout=1800)
    except subprocess.TimeoutExpired:
        return name, "timed out", time.time() - t0
    finally:
        ports.put(port)
    return name, "done" if os.path.exists(rec) else "FAILED (see logs/%s.log)" % name, time.time() - t0


def sheet(name, out, every, size, variant="C"):
    """One fight drawn (xvfb, lavapipe: drawn only round each capture), then its contact sheet."""
    parts = name.split("_")
    f = dict(zip(["scenario", "hour", "weapon", "style", "bodies"], parts[:5]), seed=int(parts[5][1:]), variant=variant)
    d = os.path.abspath(os.path.join(out, "sheets", name))
    os.makedirs(d, exist_ok=True)
    script = os.path.join(d, "fight.txt")
    with open(script, "w") as fh:
        fh.write("gf_fight {scenario} hour={hour} weapon={weapon} style={style} bodies={bodies} seed={seed} variant={variant} out={d}/fight.json "
                 "shots={d}/shots every={every}\nquit\n".format(d=d, every=every, **f))
    godot = os.environ.get("GODOT", "godot")
    cmd = ["xvfb-run", "-a", "-s", f"-screen 0 {size}x24", godot, "--path", ROOT, "--render-thread", "safe", "--rendering-driver", "vulkan", "--resolution", size,
           "--fixed-fps", "60", "--", "--dev-bridge", "--deterministic", "--bridge-port=8899", f"--bridge-script={script}"]
    with open(os.path.join(d, "godot.log"), "w") as log:
        subprocess.run(cmd, stdout=log, stderr=subprocess.STDOUT, timeout=7200)
    here = os.path.dirname(os.path.abspath(__file__))
    return subprocess.run([sys.executable, os.path.join(here, "sheet.py"), os.path.join(d, "fight.json"), os.path.join(d, "shots"),
                           f"--out={os.path.join(d, 'sheet.png')}"]).returncode


def engine_cfg():
    """The game's user://engine.cfg (Settings.ENGINE_PATH): engine settings read at start."""
    data = os.environ.get("XDG_DATA_HOME") or os.path.join(os.path.expanduser("~"), ".local", "share")
    return os.path.join(data, "godot", "app_userdata", "Salt Creek", "engine.cfg")


def physics_thread(on):
    """Physics on its own thread (more-cores step 6) for the games this run starts: written to
    user://engine.cfg (read at start, as the game's own setting); returns what was there, to put back."""
    path = engine_cfg()
    old = open(path).read() if os.path.exists(path) else None
    lines = [l for l in (old or "").splitlines() if not l.startswith("3d/run_on_separate_thread")]
    if "[physics]" not in lines:
        lines += ["", "[physics]"]
    lines.insert(lines.index("[physics]") + 1, "3d/run_on_separate_thread=%s" % ("true" if on else "false"))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as fh:
        fh.write("\n".join(lines).strip() + "\n")
    return old


def restore_engine_cfg(old):
    path = engine_cfg()
    if old is None:
        if os.path.exists(path):
            os.remove(path)
    else:
        with open(path, "w") as fh:
            fh.write(old)


def main(argv):
    if "-h" in argv or "--help" in argv:
        print(__doc__)
        return 0
    out = opt(argv, "out", os.path.join(ROOT, "build", "gunfight_lab", "base"))
    if opt(argv, "sheet"):
        return sheet(opt(argv, "sheet"), out, float(opt(argv, "every", 1.5)), opt(argv, "size", "960x540"), opt(argv, "variant", "C"))
    fights = matrix(argv)
    if opt(argv, "list"):
        for f in fights:
            print(name_of(f))
        print(len(fights), "fights")
        return 0
    for d in ("fights", "scripts", "logs"):
        os.makedirs(os.path.join(out, d), exist_ok=True)
    jobs = int(opt(argv, "jobs", os.cpu_count() or 2))
    max_s = float(opt(argv, "max", 180))
    godot = os.environ.get("GODOT", "godot")
    sha = subprocess.run(["git", "-C", ROOT, "rev-parse", "--short", "HEAD"], capture_output=True, text=True).stdout.strip()
    version = subprocess.run([godot, "--version"], capture_output=True, text=True).stdout.strip()
    thread = opt(argv, "physics-thread")
    with open(os.path.join(out, "manifest.json"), "w") as fh:
        json.dump({"source": sha, "godot": version, "cpu": os.cpu_count(), "jobs": jobs, "max_s": max_s,
                   "physics_thread": thread or "as set", "render_thread": opt(argv, "render-thread") or "as set", "command": " ".join(["run.py"] + argv), "fights": len(fights)}, fh, indent=1)
    if thread:
        old_cfg = physics_thread(thread == "on")
        try:
            return run_all(fights, out, jobs, max_s, godot)
        finally:
            restore_engine_cfg(old_cfg)
    return run_all(fights, out, jobs, max_s, godot)


def run_all(fights, out, jobs, max_s, godot):
    t0 = time.time()
    done = 0
    failed = []
    ports = queue.Queue()
    for i in range(jobs):
        ports.put(int(opt(sys.argv[1:], "port_base", "8800")) + i)
    with ThreadPoolExecutor(max_workers=jobs) as pool:
        futures = [pool.submit(run_one, f, out, ports, max_s, godot) for f in fights]
        for fu in futures:
            name, status, secs = fu.result()
            done += 1
            if status.startswith("FAILED") or status == "timed out":
                failed.append(name)
            if status != "kept":
                print(f"[{done}/{len(fights)}] {name}: {status} ({secs:.0f} s; {time.time() - t0:.0f} s in all)", flush=True)
    print(f"{done} fights, {len(failed)} failed, {time.time() - t0:.0f} s")
    for n in failed:
        print("  failed:", n)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
