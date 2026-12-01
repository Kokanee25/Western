#!/usr/bin/env python3
"""The trestle lab's collapse runs (#623): each in a fresh headless game through the dev bridge
(`trestle_lab`, then `trestle_collapse`, collapse.gd), then the frame table of every collapse
against #492's gate (one hitch under ~100 ms at Sean's, back over 50 fps within half a second;
here's frames x0.65 for his clock, as step 5's derail runs), with what fell and the piece counts.

    python3 experiments/trestle_lab/collapse_runs.py --out=build/trestle/runs
    python3 experiments/trestle_lab/collapse_runs.py --out=... --only=bent_blown,two_under_40
    python3 experiments/trestle_lab/collapse_runs.py --table=build/trestle/runs   # the table again
    python3 experiments/trestle_lab/collapse_runs.py --world=valley --out=...    # on the valley's canyon (G3)

--world=valley: each run in the valley world (the main line's great trestle, its bents footed on the
baked canyon; ValleyRailway), not the lab's gorge line.
"""
import functools
import json
import os
import subprocess
import sys

print = functools.partial(print, flush=True)
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BRIDGE = [sys.executable, os.path.join(ROOT, "tools", "bridge.py")]

# name: (what it is, collapse.gd's spec). Charges are bundles of four sticks a post (0.8 kg, touching
# it: since heavy timber was made tough, #647, three sticks don't cut a 12 x 12 in post; these were
# two sticks 5 cm off before), at the foot of the tallest bent's bottom story unless said.
RUNS = {
    "bent_blown": ("one bent blown, no train", {"how": "stick", "posts": "all", "sticks": 4}),
    "bent_blown_one_tick": ("the same, all eight on one tick", {"how": "stick", "posts": "all", "sticks": 4, "stagger": 0}),
    "rim_bent_blown": ("a short bent near the rim (the 8th) blown, no train", {"bent": 8, "how": "stick", "posts": "all", "sticks": 4}),
    "two_bents_blown": ("two bents side by side blown, no train", {"how": "stick", "posts": "all", "sticks": 4, "bents": 2}),
    "light_then_engine_30": ("a light charge (the two inner posts), then the train at 30 km/h", {"how": "stick", "posts": "inner", "sticks": 4, "train": "cross", "when": "before", "kmh": 30}),
    "light_then_engine_15": ("the same at 15 km/h", {"how": "stick", "posts": "inner", "sticks": 4, "train": "cross", "when": "before", "kmh": 15}),
    "one_under_40": ("one bent blown as the engine comes on (40 m short) at 40 km/h", {"how": "stick", "posts": "all", "sticks": 4, "train": "cross", "when": "under", "lead": 40, "kmh": 40}),
    "two_under_40": ("two bents blown as the engine comes on (40 m short) at 40 km/h", {"how": "stick", "posts": "all", "sticks": 4, "bents": 2, "train": "cross", "when": "under", "lead": 40, "kmh": 40}),
    "two_under_40_coach": ("the same, twelve men seated in the coach", {"how": "stick", "posts": "all", "sticks": 4, "bents": 2, "train": "cross", "when": "under", "lead": 40, "kmh": 40, "riders": 12}),
    "three_under_40": ("three bents blown as the engine comes on (60 m short) at 40 km/h", {"how": "stick", "posts": "all", "sticks": 4, "bents": 3, "train": "cross", "when": "under", "lead": 60, "kmh": 40}),
    "three_blown": ("three bents blown, no train", {"how": "stick", "posts": "all", "sticks": 4, "bents": 3}),
    # Round 3 (#658): the range of jobs, poor to proper, with the bundles against the rails too.
    "one_post_under_40": ("a poor job: one bundle on one post, as the engine comes on (40 m short) at 40 km/h", {"how": "stick", "posts": 1, "sticks": 4, "train": "cross", "when": "under", "lead": 40, "kmh": 40}),
    "two_rails_under_40": ("two bents and bundles against both rails over them, as the engine comes on (40 m short) at 40 km/h", {"how": "stick", "posts": "all", "sticks": 4, "bents": 2, "rails": "all", "train": "cross", "when": "under", "lead": 40, "kmh": 40}),
    "three_rails_blown": ("a proper job, no train: three bents and bundles against both rails at the hole's two ends", {"how": "stick", "posts": "all", "sticks": 4, "bents": 3, "rails": "edges"}),
    "three_rails_under_40": ("a proper job: three bents and both rails at the hole's ends, as the engine comes on (60 m short) at 40 km/h", {"how": "stick", "posts": "all", "sticks": 4, "bents": 3, "rails": "edges", "train": "cross", "when": "under", "lead": 60, "kmh": 40}),
    "three_rails_early": ("the same fired early (120 m short, ~11 s before)", {"how": "stick", "posts": "all", "sticks": 4, "bents": 3, "rails": "edges", "train": "cross", "when": "under", "lead": 120, "kmh": 40}),
    "three_rails_late": ("the same fired late (25 m short, ~2 s before)", {"how": "stick", "posts": "all", "sticks": 4, "bents": 3, "rails": "edges", "train": "cross", "when": "under", "lead": 25, "kmh": 40}),
    "three_under_40_coach": ("the same, twelve men seated in the coach", {"how": "stick", "posts": "all", "sticks": 4, "bents": 3, "train": "cross", "when": "under", "lead": 60, "kmh": 40, "riders": 12}),
    # Bundles (#647): two bundles of four sticks on the tallest bent's two inner posts (the light
    # charge), fired by the plunger (a tick apart, the game's fire_spread_ticks), as the engine comes
    # on; with no train; and the same on one tick for comparison.
    "bundles_two": ("two bundles of four on the inner posts, the plunger, no train", {"how": "stick", "posts": "inner", "sticks": 4, "stagger": 1}),
    "bundles_two_one_tick": ("the same, both on one tick", {"how": "stick", "posts": "inner", "sticks": 4, "stagger": 0}),
    "bundles_two_under_40": ("two bundles of four on the inner posts, the plunger as the engine comes on (40 m short) at 40 km/h", {"how": "stick", "posts": "inner", "sticks": 4, "stagger": 1, "train": "cross", "when": "under", "lead": 40, "kmh": 40}),
    # Round 4 (#1372): Sean's trial on #1371. The proper job as three_rails_under_40, with the couplers
    # held in the air (A, round 3's) or letting go past TrainTuning.coupler_air_pull_b (B), at line
    # speed (40 km/h, ~11 m/s: round 3's runs were already at it when the engine left the rails) and
    # at 25 km/h (~7 m/s, the speed round 3's engine had as it went over).
    "r4_a": ("A: the proper job at 40 km/h, the couplers holding in the air (round 3's)", {"how": "stick", "posts": "all", "sticks": 4, "bents": 3, "rails": "edges", "train": "cross", "when": "under", "lead": 60, "kmh": 40}),
    "r4_b": ("B: the same, a coupler in the air letting go past 390 kN", {"how": "stick", "posts": "all", "sticks": 4, "bents": 3, "rails": "edges", "train": "cross", "when": "under", "lead": 60, "kmh": 40, "couplers": "air"}),
    "r4_b_fast": ("B at 60 km/h (~17 m/s: faster than the line's, to see what carries it to the far bents)", {"how": "stick", "posts": "all", "sticks": 4, "bents": 3, "rails": "edges", "train": "cross", "when": "under", "lead": 90, "kmh": 60, "couplers": "air"}),
    "r4_b_slow": ("B at 25 km/h (~7 m/s)", {"how": "stick", "posts": "all", "sticks": 4, "bents": 3, "rails": "edges", "train": "cross", "when": "under", "lead": 40, "kmh": 25, "couplers": "air"}),
    # The landing, step 1 (#1383): A (Sean's pick on #1377) at line speed, and faster, the engine
    # coming down on the creek bed: where it digs in, how it turns over, how far it slides.
    "l1_a_58": ("A at 58 km/h (~16 m/s): the engine carried further, striking flatter", {"how": "stick", "posts": "all", "sticks": 4, "bents": 3, "rails": "edges", "train": "cross", "when": "under", "lead": 90, "kmh": 58}),
}


# The train going over is chaotic (Jolt's threads, where the charges fall against the frames): these
# run three times each (name_r2, name_r3 beside name).
REPEAT = ["one_under_40", "two_under_40", "three_under_40", "three_under_40_coach", "bundles_two_under_40",
          "one_post_under_40", "two_rails_under_40", "three_rails_under_40", "three_rails_early", "three_rails_late",
          "r4_a", "r4_b", "r4_b_slow", "r4_b_fast", "l1_a_58"]
for _n in REPEAT:
    for _k in (2, 3):
        RUNS[f"{_n}_r{_k}"] = (RUNS[_n][0] + f" (run {_k})", RUNS[_n][1])


def opt(name, default=None):
    for a in sys.argv[1:]:
        if a.startswith(f"--{name}="):
            return a.split("=", 1)[1]
    return default


def run_one(name, spec, out):
    path = os.path.abspath(os.path.join(out, f"{name}.json"))
    args = " ".join(f"{k}={v}" for k, v in spec.items())
    start = BRIDGE + ["start", "--headless", "--fps=60"]
    if opt("world"):
        start.append(f"--game-args=--world={opt('world')}")
    subprocess.run(start, cwd=ROOT, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        r = subprocess.run(BRIDGE + ["trestle_lab", f"trestle_collapse {args} secs=12 out={path}"], cwd=ROOT,
                           capture_output=True, text=True, timeout=1200)
        last = r.stdout.strip().splitlines()[-1][:200] if r.stdout.strip() else r.stderr[-200:]
        print(name, last)
    finally:
        subprocess.run(BRIDGE + ["stop"], cwd=ROOT, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def table(out):
    rows = ["| Run | What | Broke | Bents down | Rails gone | Train | Cars in the gorge | Rubble pieces (awake at the end) | Worst frame here / at Sean's (ms) | Slow spell (s) | Gate | The fall's worst at Sean's (ms) |",
            "|---|---|---|---|---|---|---|---|---|---|---|---|"]
    for name, (what, _spec) in RUNS.items():
        p = os.path.join(out, f"{name}.json")
        if not os.path.exists(p):
            continue
        d = json.load(open(p))
        a = d["after"]
        fr = d["frames"]
        w = d.get("wreck", {})
        empty = d.get("empty")
        train = d["outcome"]
        if empty is not None:
            train += f" (empty first: {empty['broken']} broke, {empty['rails_gone']} rails gone)"
        fall = d.get("frames_fall", {})
        rows.append(f"| {name} | {what} | {a['broken']} | {a['bents_down']} | {a['rails_gone']} | {train} | "
                    f"{w.get('fell_into_gorge', '-')} of {w.get('bodies', '-')} | {d['rubble']['pieces']} ({d['rubble']['awake_at_end']}) | "
                    f"{fr['worst_ms']} / {fr['sean_worst_ms']} | {fr['slow_spell_s']} | {fr['gate']} | "
                    f"{fall.get('sean_worst_ms', '-')} {('(' + fall['gate'] + ')') if fall else ''} |")
    text = "\n".join(rows) + "\n"
    with open(os.path.join(out, "table.md"), "w") as f:
        f.write(text)
    print(text)


def outcome3(d):
    """What a run came to (#658): no train / crossed / held (stopped on the bridge) / wedged (the
    engine down in the hole short of the gorge's floor) / dipped (into the gorge, off the deck's end
    under 3 m/s) / flew (into the gorge at speed)."""
    if d["outcome"] != "fell":
        return d["outcome"]
    f = d.get("flight") or {}
    tr = f.get("trace") or []
    eng = [c for r in tr for c in r["cars"] if c[0] == 0]
    if not f.get("engine_down"):
        return "wedged" if eng and min(c[2] for c in eng) < -3 else "held"
    # its speed along as it went 3 m under the rail
    under = [c for c in eng if c[2] < -3]
    return "flew" if under and under[0][4] >= 3.0 else "dipped"


def table3(out, names):
    rows = ["| Run | What | Rails cut / hanging / gave / let go | Train | Engine: off at s, carried (m) | Its speed going over (m/s) | Couplers torn before the first car down | Cars down (of 7) | Carried with it | Worst frame here / Sean's (ms) | Slow spell (s) | Gate |",
            "|---|---|---|---|---|---|---|---|---|---|---|---|"]
    for name in names:
        p = os.path.join(out, f"{name}.json")
        if not os.path.exists(p):
            continue
        d = json.load(open(p))
        ev = d.get("rail_events", [])
        cut = sum(1 for k, v in d["after"]["by_kind"].items() if k == "rail")
        n = lambda w: sum(1 for e in ev if e["what"] == w)
        f = d.get("flight") or {}
        tr = f.get("trace") or []
        eng = [c for r in tr for c in r["cars"] if c[0] == 0]
        under = [c for c in eng if c[2] < -3]
        speed = f"{under[0][4]:.1f}" if under else "-"
        ed = f.get("engine_down") or {}
        carried = f"{f.get('left_at_s', '-')}, {ed.get('carried_m', '-')}" if f else "-"
        down = len(f.get("over_edge_t", {})) if f else "-"
        fr = d["frames"]
        rails = f"{n('cut')} / {n('hangs')} / {n('gives')} / {n('joints let go')}"
        rows.append(f"| {name} | {RUNS[name][0]} | {rails} | {outcome3(d)} | {carried} | {speed} | {f.get('torn_before_first_down', '-') if f else '-'} | {down} | "
                    f"{d.get('carried', {})} | {fr['worst_ms']} / {fr['sean_worst_ms']} | {fr['slow_spell_s']} | {fr['gate']} |")
    text = "\n".join(rows) + "\n"
    with open(os.path.join(out, "table3.md"), "w") as fh:
        fh.write(text)
    print(text)


ROUND3 = ["bent_blown", "three_blown", "three_rails_blown"] + [f"{n}{k}" for n in
          ["one_post_under_40", "bundles_two_under_40", "one_under_40", "two_under_40", "two_rails_under_40",
           "three_under_40", "three_rails_under_40", "three_rails_early", "three_rails_late"] for k in ("", "_r2", "_r3")]


ROUND4 = [f"{n}{k}" for n in ["r4_a", "r4_b", "r4_b_slow", "r4_b_fast"] for k in ("", "_r2", "_r3")]


def table4(out, names):
    """The trial (#1372): how far the engine carried (at 20 m down, and where it lay at the end), the
    bents and stringers the train broke after it left the rails, where the cars ended, the couplers."""
    rows = ["| Run | Train | Off at (km/h) | Engine carried: 20 m down / at rest (m) | Couplers let go in the air (kN) | Most pull held in the air (kN) | Bents it struck (fresh / already hurt) | Broken after it left the rails | Cars at rest: s past the end, m down |",
            "|---|---|---|---|---|---|---|---|---|"]
    for name in names:
        p = os.path.join(out, f"{name}.json")
        if not os.path.exists(p):
            continue
        d = json.load(open(p))
        f = d.get("flight") or {}
        w = d.get("wreck") or {}
        s0 = f.get("left_at_s", 0)
        ed = f.get("engine_down") or {}
        ev = w.get("events", [])
        kmh = next((e["kmh"] for e in ev if e["what"] == "fell"), 0)
        pulled = [f"{e['between'][0]}-{e['between'][1]} {e['kn']} @{e['t']:.1f}s" for e in ev if e["what"] == "coupler pulled"]
        rest = []
        eng_rest = "-"
        for x in w.get("where", []):
            car, part = x.split(" ")[0].split("/")
            bits = x.split(" ")
            ss = float(bits[1][1:]); dy = float(bits[2][2:])
            if part in ("whole", "front"):
                rest.append(f"{car}: {ss - s0:+.0f}, {-dy:.0f}")
            if car == "0":
                eng_rest = f"{ss - s0:.1f}"
        bh = d.get("bents_hit") or {}
        ap = d.get("air_pull_kn") or {}
        rows.append(f"| {name} | {outcome3(d)} | {kmh:.0f} | {ed.get('carried_m', '-')} / {eng_rest} | {'; '.join(pulled) or '-'} | "
                    f"{max(ap.values()) if ap else '-'} | {len(bh.get('new_bents', []))} / {len(bh.get('hurt_bents_more', []))} | {bh.get('broken_after_by_kind', {})} | {'; '.join(rest)} |")
    text = "\n".join(rows) + "\n"
    with open(os.path.join(out, "table4.md"), "w") as fh:
        fh.write(text)
    print(text)


LANDING = ["r4_a", "r4_a_r2", "r4_a_r3", "l1_a_58", "l1_a_58_r2", "l1_a_58_r3"]


def lands(d):
    """The engine's landing (#1383) from a run: its trace (s, dy, pitch, speed along, down, roll, tilt,
    turn) and the wreck's events (landed, dug in)."""
    f = d.get("flight") or {}
    ev = (d.get("wreck") or {}).get("events", [])
    s0 = f.get("left_at_s", 0)
    tr = [(x["t"], c) for x in f.get("trace", []) for c in x["cars"] if c[0] == 0]
    digs = [e for e in ev if e["what"] == "dug in" and e["car"] == 0]
    land = next((e for e in ev if e["what"] == "landed" and e["car"] == 0), None)
    t0 = digs[0]["t"] if digs else (land["t"] if land else None)
    if t0 is None or not tr:
        return None
    before = [c for t, c in tr if t <= t0 - 0.05] or [tr[0][1]]
    at = before[-1]
    after = [c for t, c in tr if t >= t0]
    rest = tr[-1][1]
    tilt_max = max((c[7] for c in after), default=at[7])
    tilt = rest[7]
    lie = "on its wheels" if tilt < 45 else ("on its side" if tilt < 135 else "on its back")
    if rest[3] < -35:
        lie = "on its nose"  # (#1399: stood nose down, whatever its roll)
    turned = "folded over (nose to back)" if tilt_max >= 135 else ("rolled" if abs(rest[6]) > 45 else "righted")
    return {"t": t0, "v_down": -at[5], "v_along": at[4], "pitch": at[3], "roll": at[6], "s_at": at[1] - s0,
            "digs": digs, "rest_pitch": rest[3], "rest_roll": rest[6], "tilt": tilt, "tilt_max": tilt_max,
            "lie": lie, "turned": turned, "slide": rest[1] - at[1], "s_rest": rest[1] - s0, "down": -rest[2]}


def table_landing(out, names):
    rows = ["| Run | Engine strikes: s past the end, speed down / along (m/s), pitch, roll | Craters it dug (depth x radius m, m^3, at m/s) | Turned | At rest: pitch, roll, how it lies | Slid after (m along the line) | At rest: s past the end, m down |",
            "|---|---|---|---|---|---|---|"]
    for name in names:
        p = os.path.join(out, f"{name}.json")
        if not os.path.exists(p):
            continue
        L = lands(json.load(open(p)))
        if not L:
            rows.append(f"| {name} | (no landing) | | | | | |")
            continue
        craters = "; ".join(f"{e['depth_m']:.2f} x {e['radius_m']:.2f}, {e['m3']:.1f}, {e['v']:.0f}" for e in L["digs"]) or "none (on the timber)"
        rows.append(f"| {name} | {L['s_at']:.1f}, {L['v_down']:.0f} / {L['v_along']:.0f}, {L['pitch']:.0f}, {L['roll']:.0f} | {craters} | {L['turned']} (most tilt {L['tilt_max']:.0f}) | "
                    f"{L['rest_pitch']:.0f}, {L['rest_roll']:.0f}, {L['lie']} | {L['slide']:+.1f} | {L['s_rest']:.1f}, {L['down']:.1f} |")
    text = "\n".join(rows) + "\n"
    with open(os.path.join(out, "table_landing.md"), "w") as fh:
        fh.write(text)
    print(text)


def table_rest(out, names):
    """What holds the engine where it rests (#1399, step 0): its pitch and the tender's, the coupler
    between them (fold in pitch, yaw, roll, degrees, against the joint's stop), what it touches (where
    along it, m behind its front), and its pitch 4 s after that coupler is cut."""
    rows = ["| Run | Engine pitch at rest | Tender pitch | Coupler to the tender (pitch, yaw, roll fold) | Touching (m behind its front) | Frozen (it; what it touches) | Pitch 4 s after they're let go | Pitch 4 s after the coupler is cut |",
            "|---|---|---|---|---|---|---|---|"]
    for name in names:
        p = os.path.join(out, f"{name}.json")
        if not os.path.exists(p):
            continue
        r = json.load(open(p)).get("engine_rest") or {}
        if not r:
            rows.append(f"| {name} | (no engine) | | | | | | |")
            continue
        c = r.get("coupler")
        touch = sorted(set(t.rsplit(" y", 1)[0] for t in r.get("touch", [])))
        rows.append(f"| {name} | {r['pitch']:.0f} | {r.get('tender_pitch', '-')} | {', '.join(str(x) for x in c[1:]) if c else 'torn'} | "
                    f"{'; '.join(touch[:8]) or '-'} | {'yes' if r.get('frozen') else 'no'}; {r.get('touching_frozen', '-')} | {r.get('woken_pitch', '-')} | {r.get('cut_pitch', '-')} |")
    text = "\n".join(rows) + "\n"
    with open(os.path.join(out, "table_rest.md"), "w") as fh:
        fh.write(text)
    print(text)


def table_breaks(out, names):
    """What breaks (#1399): each part torn off (car, part, the force on it kN, its speed and its body's
    at the blow, how far it lies from where it came off), frames split at their sills (where, of their
    hold), boilers split, and every car's worst bending against its sills' hold."""
    rows = ["| Run | Frames split at the sills (car at u m, x hold) | Parts torn off (car part: kN, its m/s / body's, thrown m) | Boilers split (kN) | Cars broken (why) | Worst bend of the whole cars (x hold) |",
            "|---|---|---|---|---|---|"]
    for name in names:
        p = os.path.join(out, f"{name}.json")
        if not os.path.exists(p):
            continue
        d = json.load(open(p))
        ev = (d.get("wreck") or {}).get("events", [])
        pieces = {(x["car"], x["part"], round(x["t"], 2)): x for x in d.get("pieces", [])}
        sills = [f"{e['car']} at {e['at_u']:.1f}, x{e['of_hold']:.2f}" for e in ev if e["what"] == "sills broke"]
        torn = []
        for e in ev:
            if e["what"] != "torn off":
                continue
            pc = pieces.get((e["car"], e["part"], round(e["t"], 2)))
            thrown = f", {pc['thrown_m']:.1f} m" if pc else ""
            torn.append(f"{e['car']} {e['part']}: {e['kn']:.0f}, {e['v']:.0f}/{e.get('body_v', 0):.0f}{thrown}")
        split = [f"{e['kn']:.0f}" for e in ev if e["what"] == "boiler split"]
        broke = {}
        for e in ev:
            if e["what"] == "car broken":
                broke[e["why"]] = broke.get(e["why"], 0) + 1
        bend = d.get("worst_bend") or {}
        rows.append(f"| {name} | {'; '.join(sills) or '-'} | {'; '.join(torn) or '-'} | {', '.join(split) or '-'} | "
                    f"{', '.join(f'{v} {k}' for k, v in broke.items()) or '-'} | {', '.join(f'{k}: {v:.2f}' for k, v in sorted(bend.items())) or '-'} |")
    text = "\n".join(rows) + "\n"
    with open(os.path.join(out, "table_breaks.md"), "w") as fh:
        fh.write(text)
    print(text)


def pile(d):
    """The pile (#1395) from a run: how the cars lie (on what), telescoping, couplers torn, cars
    broken, the pile's spread, and how the train behind took the front's stop (each car's speed along
    on the deck just before the engine landed and 0.5 s after)."""
    w = d.get("wreck") or {}
    ev = w.get("events", [])
    f = d.get("flight") or {}
    s0 = f.get("left_at_s", 0)
    on = []
    spots = []
    eng = None
    near = []
    for x in w.get("where", []):
        head = x.split(" ")[0]
        bits = x.split(" ")
        ss = float(bits[1][1:]); dy = float(bits[2][2:])
        if dy > -100:
            spots.append((ss - s0, dy))
        if head == "0/whole":
            eng = (ss, dy)
    for x in w.get("where", []):
        head = x.split(" ")[0]
        bits = x.split(" ")
        ss = float(bits[1][1:]); dy = float(bits[2][2:])
        if eng and not head.startswith("0/") and abs(ss - eng[0]) < 8 and abs(dy - eng[1]) < 6:
            near.append(f"{head} {ss - eng[0]:+.0f}")
        if " on " in x:
            under = x.split(" on ", 1)[1].split(" ")[0]
            if "Wreck" in under:
                on.append(f"{head} on {under.replace('Wreck', '').lower()}")
    tele = [f"{e['car']}{'' if e.get('part') == 'whole' else e.get('part', '')[:1]}>{e['into']}{'' if e.get('into_part') == 'whole' else e.get('into_part', '')[:1]} {e['v']:.0f} m/s" for e in ev if e["what"] == "telescoping"]
    tele_m = [f"{e['m']:.2f}" for e in ev if e["what"] == "telescoped"]
    torn = [f"{e['between'][0]}-{e['between'][1]} {e['t']:.1f} {e['why'][:5]}" for e in ev if e["what"] == "coupler torn"]
    broke = {}
    for e in ev:
        if e["what"] == "car broken":
            broke[e["why"]] = broke.get(e["why"], 0) + 1
    land = next((e for e in ev if e["what"] == "landed" and e["car"] == 0), None)
    jolt = []
    if land:
        tr = f.get("trace", [])
        def at(t):
            best = min(tr, key=lambda x: abs(x["t"] - t)) if tr else None
            return {c[0]: c for c in best["cars"]} if best else {}
        a, b = at(land["t"] - 0.1), at(land["t"] + 0.5)
        for car in sorted(a):
            if car in b and a[car][2] > -3 and car > 0:
                jolt.append(f"{car}: {a[car][4]:.0f}>{b[car][4]:.0f}")
    bed = [p for p in spots if p[1] < -15]
    spread = f"{min(p[0] for p in bed):+.0f} to {max(p[0] for p in bed):+.0f}, {max(p[1] for p in bed) - min(p[1] for p in bed):.1f} high" if bed else "-"
    return {"near": near, "on": on, "tele": tele, "tele_m": tele_m, "torn": torn, "broke": broke, "jolt": jolt, "spread": spread,
            "on_bed": len(bed), "bodies": len(spots)}


def table_pile(out, names):
    rows = ["| Run | By the engine (within 8 m along, 6 m up or down: m along from it) | Lying on another car | Telescoped (car > into, at; m) | Couplers torn (t s, why) | Cars broken | On the bed: pieces, m along past the end, height | The stop through the train (speed along on the deck, m/s: as the engine landed > 0.5 s on) |",
            "|---|---|---|---|---|---|---|---|"]
    for name in names:
        p = os.path.join(out, f"{name}.json")
        if not os.path.exists(p):
            continue
        P = pile(json.load(open(p)))
        tele = "; ".join(f"{t} ({m} m)" for t, m in zip(P["tele"], P["tele_m"] + ["?"] * len(P["tele"]))) or "-"
        rows.append(f"| {name} | {'; '.join(P['near']) or '-'} | {'; '.join(P['on']) or '-'} | {tele} | {'; '.join(P['torn']) or '-'} | "
                    f"{', '.join(f'{v} {k}' for k, v in P['broke'].items()) or '-'} | {P['on_bed']} of {P['bodies']}, {P['spread']} | {'; '.join(P['jolt']) or '-'} |")
    text = "\n".join(rows) + "\n"
    with open(os.path.join(out, "table_pile.md"), "w") as fh:
        fh.write(text)
    print(text)


def main():
    if opt("landing"):
        out = opt("out", "build/trestle/landing")
        if not opt("table"):
            os.makedirs(out, exist_ok=True)
            for n in (opt("only").split(",") if opt("only") else LANDING):
                run_one(n, RUNS[n][1], out)
        table_landing(out, list(dict.fromkeys(LANDING + (opt("only").split(",") if opt("only") else []))))
        table_pile(out, list(dict.fromkeys(LANDING + (opt("only").split(",") if opt("only") else []))))
        table_rest(out, list(dict.fromkeys(LANDING + (opt("only").split(",") if opt("only") else []))))
        table_breaks(out, list(dict.fromkeys(LANDING + (opt("only").split(",") if opt("only") else []))))
        return
    if opt("round4"):
        out = opt("out", "build/trestle/r4")
        if not opt("table"):
            os.makedirs(out, exist_ok=True)
            for n in (opt("only").split(",") if opt("only") else ROUND4):
                run_one(n, RUNS[n][1], out)
        table4(out, ROUND4)
        return
    if opt("round3"):
        out = opt("out", "build/trestle/r3")
        if not opt("table"):
            os.makedirs(out, exist_ok=True)
            for n in (opt("only").split(",") if opt("only") else ROUND3):
                run_one(n, RUNS[n][1], out)
        table3(out, ROUND3)
        return
    out = opt("out", "build/trestle/runs")
    if opt("table"):
        table(opt("table"))
        return
    os.makedirs(out, exist_ok=True)
    only = opt("only")
    names = only.split(",") if only else list(RUNS)
    for n in names:
        run_one(n, RUNS[n][1], out)
    table(out)


if __name__ == "__main__":
    main()
