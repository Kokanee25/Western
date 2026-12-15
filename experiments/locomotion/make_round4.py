#!/usr/bin/env python3
"""Round 4's four films (#1961): one route, four presets (experiments/locomotion/presets/), every segment started
by a `goto` at the same place and heading, its walks, jogs and sprints timed by distance so a slower walk still covers
the same ground. The films are numbered 1-4 in a shuffled order; the key (number -> preset) is written apart in
round4_key.json, not to be read until Sean has picked.

    python3 experiments/locomotion/make_round4.py [--seed=N]
"""
import json, random, sys, os

HERE = os.path.dirname(os.path.abspath(__file__))
SPEEDS = {  # m/s: the walk, the jog, the sprint, as the presets set them (control and C: round 3's)
    "control": (2.8, 4.2, 6.0), "b": (2.0, 4.0, 6.0), "c": (2.8, 4.2, 6.0), "d": (2.0, 4.0, 6.0)}


def film(preset: str) -> str:
    w, j, s = SPEEDS[preset]
    jog_k = round(j / s, 3)
    L = []
    a = L.append

    def walk(m):  # hold forward for m metres at a walk (the first ~0.3 m is the push off)
        a("hold move_forward"); a("wait %.2f" % (m / w)); a("release move_forward")

    def jog(m):
        a("hold run"); a("hold move_forward %s" % jog_k); a("wait %.2f" % (m / j))

    def sprint(sec):
        a("hold move_forward"); a("wait %.2f" % sec)

    a("# film: valley")
    a("# #1961, round 4: the unarmed route. Standing 2 s, walk, a stop, walk to a jog to a sprint (4+ s), a release, a reversal,")
    a("# side steps, a running corner, the outside stair up and down, uneven ground by the church, a last sprint and stop.")
    a("# Same positions and headings at each segment's start for every preset; no hands, no weapon; 10:00, no townsfolk.")
    a("loco arms_walk 0"); a("loco arms_jog 0"); a("loco arms_sprint 0")
    a("loco_preset %s" % preset)
    a("weapon none"); a("time 10")
    a("# --- 1. Main Street: idle 2 s, a walk and a stop; walk, jog, sprint, a release from the sprint ---")
    a("goto -4 0.6 -2.6 90"); a("wait 2.0")
    walk(6.0); a("wait 1.2")
    walk(2.8)
    jog(8.0)
    sprint(4.4)
    a("release run"); a("release move_forward"); a("wait 1.6")
    a("# --- 2. Direction changes: a walk then back; side steps; a jog and a running corner ---")
    a("goto -4 0.6 -2.6 90"); a("wait 0.6")
    walk(3.0)
    a("hold move_back"); a("wait %.2f" % (2.5 / w)); a("release move_back")
    a("hold move_left"); a("wait 0.6"); a("release move_left")
    a("hold move_right"); a("wait 0.6"); a("release move_right"); a("wait 0.5")
    # (a reversal from a run too)
    a("hold run"); a("hold move_forward"); a("wait 2.0"); a("release move_forward"); a("hold move_back"); a("wait 0.7")
    a("release move_back"); a("release run"); a("wait 0.8")
    a("goto -4 0.6 -2.6 90"); a("wait 0.4")
    a("hold move_forward"); a("hold run"); a("wait 1.3")
    for _ in range(30):
        a("turn 3")
    a("wait 0.15"); a("release run"); a("release move_forward"); a("wait 1.2")
    a("# --- 3. Saloon B's outside stair: up at a walk, stop on the landing; turn and down ---")
    a("goto 21.0 0.6 -34.0 180"); a("wait 0.8")
    a("hold move_forward"); a("wait %.2f" % (4.7 * 2.8 / w)); a("release move_forward"); a("wait 1.0")
    for _ in range(30):
        a("turn 6")
    a("wait 0.4"); a("hold move_forward"); a("wait %.2f" % (3.6 * 2.8 / w)); a("release move_forward"); a("wait 1.0")
    a("# --- 4. Uneven ground at the church: a walk, a jog, then a last sprint and stop ---")
    a("goto church"); a("wait 0.8")
    walk(5.0)
    jog(7.0)
    a("hold move_forward"); a("wait 3.0")
    a("release run"); a("release move_forward"); a("wait 1.6")
    return "\n".join(L) + "\n"


def request(n: int, body: str) -> str:
    return ("# A film of experiments/locomotion/film_4_%d.txt on the GPU (#1961, round 4: blind number %d)\n"
            "@start --size=1280x720 --fps=60 --movie=$OUT/frames/f.png --game-args=--world=valley,--no-folk,--crash-watch=120\n"
            "%s@stop\n@encode $OUT/frames $OUT/film.mp4 60\n@still $OUT/frames 0 $OUT/film_first.jpg\n") % (n, n, body)


if __name__ == "__main__":
    seed = int(next((x.split("=")[1] for x in sys.argv if x.startswith("--seed=")), "20261215"))
    order = ["control", "b", "c", "d"]
    random.Random(seed).shuffle(order)
    key = {}
    for i, preset in enumerate(order, 1):
        body = film(preset)
        open(os.path.join(HERE, "film_4_%d.txt" % i), "w").write(body)
        open(os.path.join(HERE, "..", "..", "requests", "render", "locomotion-1961-%d.txt" % i), "w").write(request(i, body))
        key[str(i)] = preset
    json.dump({"_about": "Round 4's blind key (#1961): film number -> preset. Not to be opened until Sean has picked a favourite.",
               "key": key}, open(os.path.join(HERE, "round4_key.json"), "w"), indent=1)
    print("wrote 4 films and requests")
