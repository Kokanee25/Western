# Saloon B's fight after sixty people steps 1-7, and Sight's tree off the frame (step 8, #1542)

C2's measure again (`../2026-12-01_saloon_b_c2/`): the same 12 fights (seeds 1-4 × hold, cover, push; variant D,
fixes all), `--wallclock`, `--jobs=1`, one game at a time, on 2026-12-04.

- **C2:** C2's own commit (main 13f939f, a worktree with its own plugin build), run **alternating fight by fight**
  with the next column, so the day's drift falls on both.
- **steps 1-7:** main 27a7fcc (steps 1-3, and step 6's #1537) with step 7's PR #1543 merged in, which carries steps 4, 5,
  5b-5d (#1492, #1497, #1504, #1516, #1534); none of 4, 5 or 7 on main yet.
- **+tree:** that and this step's fix (Sight's tree rebuilt on its own thread). **Run after the others, not
  alternated:** its calm second (before the gang comes, nothing rebuilt) read 25% lower, so the machine ran faster
  then; its means overstate the fix (the frame's mean ~−20% of it is drift). The long frames' counts are the fix's
  (see the A/B below).

```sh
python3 experiments/gunfight_lab/run.py --scenarios=saloon_b --hours=night --weapons=revolver --styles=hold,cover,push \
    --variant=D --seeds=1-4 --fixes=all --jobs=1 --wallclock --out=build/gf/w_fix
python3 experiments/gunfight_lab/saloon_b.py C2=build/gf/w_base steps1-7=build/gf/w_new +tree=build/gf/w_fix
```

| system (Prof timers summed) | budget at Sean's | C2 here / Sean's | steps1-7 here / Sean's | +tree here / Sean's |
|---|---|---|---|---|
| People | 4.0 | 9.10 / **5.92** | 8.22 / **5.34** | 6.38 / **4.15** |
| Physics (the engine's step) | 2.0 | 1.80 / **1.17** | 1.34 / **0.87** | 1.08 / **0.70** |
| Structures | 1.0 | 1.42 / **0.92** | 0.92 / **0.60** | 0.80 / **0.52** |
| Fire and effects | 2.0 | 0.03 / **0.02** | 0.03 / **0.02** | 0.02 / **0.01** |
| The people in the calm second before |  | 6.13 / **3.98** | 5.57 / **3.62** | 4.17 / **2.71** |
| The whole frame (mean) | 14 (the frame) | 21.04 / **13.67** | 18.54 / **12.05** | 14.47 / **9.41** |
| The whole frame, worst 5% | 14 (the frame) | 32.23 / **20.95** | 27.89 / **18.13** | 20.39 / **13.26** |
| The worst frame of a fight (median) | 14 (the frame) | 65.51 / **42.58** | 52.00 / **33.80** | 42.73 / **27.77** |
| The first-shot hitch (worst frame in 0.3 s after the first shot, median) |  | 40.50 / **26.33** | 31.74 / **20.63** | 20.63 / **13.41** |
| The gang's brains' worst frame (median) |  | 14.47 / **9.41** | 16.79 / **10.91** | 13.11 / **8.52** |
| Frames over 16.7 ms here, a fight | | 1235.8 | 989.0 | 338.3 |
| Frames over 28 ms here, a fight | | 234.7 | 119.2 | 7.8 |
| Frames over 43 ms here (28 at Sean's, twice the budget), a fight; the fights with none | | 15.2; 0 of 12 | 11.6; 2 of 12 | 0.8; 6 of 12 |
| Gang brain frames over 2 ms, a fight | | 245.2 | 170.1 | 107.0 |

People here is the lab's list (C2's: without `faces`, the bands, the sight; all of people's timers: C2 9.65, steps 1-7
9.17 here).

**The long frames (over 43 ms here, in each fight's eight worst), by the timer over 8 ms in them:** C2 71 (structures 24,
people_body 12, senses 6, the gang's brains 6, `sight_sync` 5); steps 1-7 42 (people_body 12, the prepare 8, the gang's
brains 8, `sight_sync` 5, senses 5); +tree 9 (the gang's brains 4, one each people_body, civilian_brain, fire_route,
people_skeleton).

**What they were:** `SightWorld` rebuilt its tree (all ~122,000 prims of the valley's sight layers) on the spot once
256 prims sat beside it: 38-64 ms here, about six times a fight (members carved and broken, rubble, a table knocked
over), charged to whatever asked Sight next (`sight_sync`, `lines_senses`, `people_sight`, the gang's cover lines).
And the rebuild sized its list exactly, so the next body taken copied all of it (12-13 ms here).

**The fix (A/B in one game):** `perf_bench --world=valley --scene=night --sight-tree-ab --ab-blocks=10` (each block
moves 300 of saloon B's members 1 mm so the next question rebuilds): the block's worst frame **76.4 → 19.9 ms** here
(on the spot 54-118, on its thread 17-24; the scene's own p99 is 19), the block's frame 13.2 → 10.5 ms.

**Left:** the gang's brains (`outlaw_brain`, 10-113 ms on single frames in both builds), what's left over 28 ms at
Sean's in 6 fights of 12 (the brief's gate wants 9 of 12 with none).
