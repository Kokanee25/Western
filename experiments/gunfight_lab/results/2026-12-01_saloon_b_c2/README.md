# Saloon B at night: the fight's frame (C2, #1374)

C1's baseline (`../2026-11-28_saloon_b/README.md`) found the people at their whole 4 ms budget with the
room's ten townsfolk in, a 40-60 ms frame in every fight, a hitch on the first shot, and most of the
worst frames outside every Prof timer. This step found where those frames go, cut what was waste, and
measured the same seeded fights before and after. **Nothing the player sees or does changed:** the same
ways are found (held to it by `test_places` and the route bench below), the cover search finds the same
spot (it may find it a tick or two later), the bug recorder records the same.

## How it was run

```sh
# The fights, before (main 47c87a8 in a worktree, with this branch's lab files) and after (this branch):
python3 experiments/gunfight_lab/run.py --scenarios=saloon_b --hours=night --weapons=revolver --styles=hold,cover,push \
    --variant=D --seeds=1-8 --fixes=all --jobs=3 --out=build/gf/DA      # (DB before; DPA/DPB with D+'s fixes)
# The frame, as the game spends it (--wallclock: the game's millisecond budgets), one game at a time,
# before and after run in turn so the machine's drift falls on both:
python3 experiments/gunfight_lab/run.py ... --seeds=1-7 --jobs=1 --wallclock --out=build/gf/wA     # (wB before, seeds 1-4)
python3 experiments/gunfight_lab/saloon_b.py before=build/gf/DB after=build/gf/DA --perf=before=build/gf/wB,after=build/gf/wA
GF_PROBE=1 python3 experiments/gunfight_lab/run.py ...          # the subtree profile (subtree_probe.gd)
GF_ROUTE_BENCH=tag python3 experiments/gunfight_lab/run.py ... --styles=hold --seeds=1   # the ways' bench (route_bench.gd)
```

**This workspace was slower today than C1's day** (the same 2.1 GHz Xeon): C1's own commit (6447ee1)
ran here at people 8.7-9.0 ms where C1 measured 6.2. So the "at Sean's" columns (×0.65) overstate
today's numbers by about 1.4×; compare before with after, run side by side, not with C1's table.

## Where the worst frames went

Three tools (all the lab's, measurement only):

- **The frame's parts** (`PhysicsWindow`'s window, step, idle, after) and the timers' sum on each worst
  frame, read the tick after it (they close a frame as the next begins: read on the same tick they
  belonged to the frame before, which made C1's worst frames look untimed).
- **A subtree profile** (`subtree_probe.gd`, `GF_PROBE=1`): marker nodes between the tree's busy
  branches, so the time between two markers is what the nodes between them cost, timer or not.
- **The lab's own work** taken out of the frame: the bot that plays you (its cover finder,
  `Cover.find`, unbudgeted, was 70-90 ms on some ticks) and the watchers. A player thinks for free.

What the "untimed" worst frames were:

| what | how long (here) | where |
|---|---|---|
| The lab's bot choosing your cover | 70-90 ms | the lab, not the game: now out of the frame |
| A man's way to a wounded mate, a townsman's way out (`Waypoints.route_to_point` → `route`) | 15-67 ms, every 0.5 s while it lasts | the search back from the place (6-18 ms) and two script-comparator sorts of ~640 places (3-8 ms each), every call |
| The bug recorder's look round each second (`BugRecorder.positions`) and its snapshot each 30 s | 12 ms, 17 ms | `World.root`'s `find_child` over the valley's ~77,000 nodes, every time |
| A cover search's step over its 4 ms (`Cover.Search.step`) | 8-50 ms | one piece did a whole `Cover.route` (up to 13 sphere sweeps) or `routes_from` (a sweep a place in reach) |
| The first shot | 40-60 ms | spread: senses taking the changed bodies (`sight_sync`, 18-22 ms once), the ball (6-11 ms), your smoke (8-10 ms, headless only: on a screen `GunSmoke.warm_up` has made it), the gang's first cover searches |
| Tables knocked over, a ball into wood | 10-20 ms | `kit_balance`, `fire_apply`/`settle_queue` |

A sweep is the cost: in saloon B one sphere sweep (`Cover.path_clear`) is **0.75 ms**, a ray 0.007 ms.

## What was cut (waste only)

1. **The ways** (`src/people/waypoints.gd`): each place's ways back (`_ways_to`, a search over the
   whole graph) are kept between routes and cleared by any `add`, `link` or `mark_stair`; the two sorts
   are the engine's own `Array.sort()` of [distance, order, name], the same order the comparator gave.
   The route bench (128 routes from the men's and your places to the room and the town, each asked 3
   times): **to_point 624 → 213 ms, route 288 → 96 ms, the same 128 answers** (`route_bench_*.json`).
   `Cover._town_way`'s nearest-places sort the same.
2. **The bug recorder** (`src/debug/bug_recorder.gd`): the street and the clock kept while they're in
   the tree. **12 ms → 0.04 ms a second, the snapshot 17 → 0.03 ms.**
3. **The cover search's pieces** (`src/bodies/cover.gd`): `Cover.route` is asked a query a piece
   (`Cover.RouteAsk`; `Cover.route` runs it to the end, the same questions in the same order), and the
   ways to the town's places (`routes_from`) a place a piece (`routes_asks`, `start_ok`, `routes_on`;
   `routes_from` is the three in one). In the game a step now stops within one query of its 4 ms.

## The frame (one game at a time, --wallclock)

| system (Prof timers summed) | budget at Sean's | before here / Sean's | after here / Sean's |
|---|---|---|---|
| People | 4.0 | 9.46 / **6.15** | 10.00 / **6.50** |
| Physics (the engine's step) | 2.0 | 1.84 / **1.19** | 2.05 / **1.33** |
| Structures | 1.0 | 1.53 / **1.00** | 1.61 / **1.04** |
| Fire and effects | 2.0 | 0.03 / **0.02** | 0.04 / **0.02** |
| The people in the calm second before |  | 6.42 / **4.17** | 6.81 / **4.43** |
| The whole frame (mean) | 14 (the frame) | 22.58 / **14.68** | 23.82 / **15.48** |
| The whole frame, worst 5% | 14 (the frame) | 32.86 / **21.36** | 33.27 / **21.62** |
| The worst frame of a fight (median) | 14 (the frame) | 63.41 / **41.22** | 72.21 / **46.94** |
| The first-shot hitch (worst frame in 0.3 s after the first shot, median) |  | 42.38 / **27.55** | 42.49 / **27.62** |
| The gang's brains' worst frame (median) |  | 19.19 / **12.47** | 16.86 / **10.96** |
| Frames over 16.7 ms here, a fight | | 1396.1 | 2377.7 |
| Frames over 28 ms here, a fight | | 192.8 | 366.6 |
| Frames over 43 ms here (28 at Sean's, twice the budget), a fight; the fights with none | | 11.6; 0 of 12 | 10.8; 1 of 12 |
| Gang brain frames over 2 ms, a fight | | 94.3 | 207.9 |

Per 1000 frames (the after fights ran longer under the wall clock, 37 s median against 25): over 43 ms
here **8.5 before, 8.3 after**; over 28 ms here 145 and 187 (the after runs' calm second and engine step,
which nothing here touched, were 6-11% up too: the machine's drift, not the change).

What the long frames (over 43 ms here, in the eight worst of each fight) had in them, after: the
people's bodies (46 frames, 5.4 ms on average), structures (35, 12.2 ms: tables knocked over, members
hit), the gang's brains (35, 12.9 ms; their worst frame 19.2 → 16.9 ms median), the townsfolk's brains
(18, 12.8 ms), senses (12), a townsman's way out (11, 15.0 ms: a new place each time, so the kept ways
don't help the first), the ball (9, 14.6 ms), sight taking changed bodies (7, 15.5 ms).

## The fights before and after (deterministic, 8 seeds × 3 styles a variant)

| fights | n | length s, median (IQR) | in 20–90 s | gang hit first (nobody hit) | you down | the men's ends: dead / down / gave up / fled / standing | unfair a fight | cover changes a man | stuck s a fight (fights) | townsfolk hit a fight |
|---|---|---|---|---|---|---|---|---|---|---|
| D before hold | 8 | 32.2 (18.0–35.6) | 50% | 12% (0%) | 50% | 1 / 6 / 10 / 0 / 7 | 0.00 | 1.46 | 0.0 (0) | 2.00 |
| D before cover | 8 | 31.5 (14.0–58.8) | 50% | 12% (0%) | 50% | 1 / 3 / 6 / 1 / 9 | 1.00 | 2.21 | 0.2 (1) | 1.25 |
| D before push | 8 | 20.6 (14.5–36.0) | 50% | 25% (0%) | 75% | 1 / 2 / 4 / 0 / 17 | 0.00 | 2.42 | 0.1 (1) | 0.88 |
| **D before, all** | 24 | 27.0 (14.9–41.1) | 50% | 17% (0%) | 58% | 3 / 11 / 20 / 1 / 33 | 0.33 | 2.03 | 0.1 (2) | 1.38 |
| D after hold | 8 | 26.9 (18.0–43.1) | 62% | 12% (0%) | 62% | 1 / 5 / 11 / 0 / 7 | 0.00 | 1.46 | 0.0 (0) | 2.50 |
| D after cover | 8 | 39.4 (34.2–59.1) | 88% | 12% (0%) | 38% | 1 / 4 / 8 / 1 / 6 | 1.50 | 2.17 | 0.2 (1) | 1.38 |
| D after push | 8 | 36.1 (18.2–46.8) | 75% | 25% (0%) | 75% | 1 / 3 / 6 / 0 / 14 | 0.25 | 3.25 | 0.4 (3) | 1.00 |
| **D after, all** | 24 | 38.3 (19.6–52.7) | 75% | 17% (0%) | 58% | 3 / 12 / 25 / 1 / 27 | 0.58 | 2.29 | 0.2 (4) | 1.62 |
| D+ before hold | 8 | 38.1 (19.0–64.5) | 50% | 12% (0%) | 62% | 4 / 2 / 5 / 1 / 12 | 0.00 | 1.83 | 0.5 (3) | 1.50 |
| D+ before cover | 8 | 51.1 (40.1–64.1) | 88% | 12% (0%) | 62% | 0 / 1 / 4 / 1 / 15 | 2.12 | 2.83 | 0.3 (3) | 1.25 |
| D+ before push | 8 | 19.0 (10.8–44.0) | 38% | 25% (0%) | 75% | 1 / 2 / 4 / 1 / 16 | 0.00 | 2.50 | 0.1 (1) | 0.88 |
| **D+ before, all** | 24 | 39.4 (19.0–64.5) | 58% | 17% (0%) | 67% | 5 / 5 / 13 / 3 / 43 | 0.71 | 2.39 | 0.3 (7) | 1.21 |
| D+ after hold | 8 | 55.0 (37.2–78.0) | 50% | 12% (0%) | 38% | 5 / 2 / 7 / 2 / 8 | 0.00 | 2.00 | 0.4 (3) | 1.75 |
| D+ after cover | 8 | 55.6 (36.1–77.0) | 75% | 12% (0%) | 75% | 1 / 1 / 3 / 1 / 13 | 2.25 | 2.54 | 0.3 (3) | 1.62 |
| D+ after push | 8 | 25.4 (16.6–35.9) | 62% | 25% (0%) | 75% | 1 / 3 / 4 / 0 / 16 | 0.00 | 2.58 | 0.2 (2) | 0.88 |
| **D+ after, all** | 24 | 42.7 (19.6–67.5) | 62% | 17% (0%) | 62% | 7 / 6 / 14 / 3 / 37 | 0.75 | 2.38 | 0.3 (8) | 1.42 |

Endings: D before {'you_down': 14, 'broke_off': 2, 'surrendered': 6, 'lull': 1, 'down': 1}; D after {'broke_off': 2, 'you_down': 14, 'fled': 1, 'surrendered': 5, 'down': 2}; D+ before {'you_down': 15, 'timeout': 1, 'you_dead': 1, 'broke_off': 1, 'lull': 2, 'down': 1, 'dead': 1, 'surrendered': 1, 'fled': 1}; D+ after {'you_down': 15, 'broke_off': 1, 'lull': 2, 'surrendered': 3, 'timeout': 1, 'fled': 1, 'dead': 1}

**No worse:** who hits first (the gang 17% in both, both variants), you down (58/58% D, 67/62% D+), the
men's ends and the endings are the same within a seed or two; unfair shots 0.33 → 0.58 a fight (D) and
0.71 → 0.75 (D+), inside C1's own spread (0.71 and 0.96 over 48 fights each); fights a little longer
(D 27 → 38 s, D+ 39 → 43 s median, the IQRs overlapping). The cut changes when a search finishes by a
tick or two, so each seed's fight goes its own way after the first search: medians over seeds only.

## What the frame says now

- **The cuts are real but don't move the fight's long frames.** The spikes they were (a way's 15-67 ms,
  the bug recorder's 12-17 ms, a search step's 8-50 ms) are gone or bounded, and the townsfolk's and
  the gang's worst frames are lower, but the share of frames over twice the budget is the same.
- **The frame is long because the base is high.** The mean frame is ~23 ms here (~15 at Sean's on
  C1's scale, ~10 by today's), people ~9.5-10 ms here of it with the room's ten in (6.4-6.8 ms before
  the gang comes): any of a dozen ordinary events (a table knocked over, a man hit, a ball into wood,
  a townsman running, a search step) on top of it crosses 43 ms here.
- **Not met:** the people budget with the room's cast (6.2-6.5 at Sean's on C1's scale; ~4.3-4.6 on
  today's calibration against C1's commit), and no frame over 28 ms at Sean's: 0-1 of 12 fights had
  none.
- **Ruled out:** materials, decals or blood made on first use (headless makes no materials; the first
  shot's frame is the senses, the ball and the gang's first searches, 40-45 ms here before and after);
  garbage (GDScript counts references); ragdoll set-up (never among the heaviest); untimed engine work
  (the frame's parts add up to its length once read on the right tick).
- **The first-shot hitch isn't cut:** 42.4 → 42.5 ms here (median). It is the senses taking the
  changed bodies, the ball and the gang's first searches, each ordinary work, none made on first use.
- **What moves it next** is the people's base cost with the room in: unseen townsfolk thinking less
  often and resting bodies not ticking (Sean decided it 2026-11-27, #1321 finding 2; not faking). That
  is #1323's work (sixty people in the frame); this README's numbers and commands are its baseline.
  The room's cast stays (Sean wants ~40 in the saloon).

## Found on the way (not changed here)

- **The lab's budget isn't the game's.** Under `--deterministic` (every lab fight, every test) the
  cover search's step is 400 queries, set to what 4 ms buys in rays (#1123). A sweep counts as one,
  so a step there can be 40 ms of sweeps where the game's 4 ms buys five. Weighting a sweep as 100
  rays was tried: the lab's gang then takes cover many ticks later and the fights change (gang hit
  first 17% → 0%, push fights 21 → 7 s, 24 fights). That is closer to the game's gang, which runs on
  the wall clock, but it moves every lab result and test, so it was taken out again. It's for a combat
  step to decide (#1323 or a later combat step): the lab's fights may show a quicker gang than the game has.
- **The first shot's smoke is made on first use headless only.** On a screen
  `RevolverViewmodel._warm_up` makes it at load; the lab never draws.
- `test_save_game::test_a_structure_comes_back` ("and lies still") failed once with a fight running
  beside it and passed alone: a rubble's sleep under load, not this change.
