# Saloon B at night: the baseline (C1, #1349)

The three gunmen fought in the valley's saloon B at 22:00, with the room's evening going on around them,
96 times headless on fixed seeds. This is the baseline every later combat step (C2-C8,
`docs/reviews/2026-11-combat-audit.md` section 4) is measured against. **No behaviour changes:**
OutlawBrain, Senses, Cover, the guns and the bodies are the game's. Only where people stand is the lab's,
plus one thing held off: No Law's 22:00 murder (`ValleyFolk.murder_auto`) doesn't start mid-fight.

## The arena (`scenarios.json` `saloon_b`)

- **Where:** saloon B's bar room (`config/buildings/saloon_b.json`, lot `saloon`). Places are in the
  building's own space, put in the world by the lot's transform (the building is turned 180°).
- **The gang:** Brody at the bar (3.4, 4.8), Lyle by the middle card table (7.2, 6.6), the Kid at the
  back by the piano corner (9.0, 12.0). They have `TownLife.GANG`'s tempers and wear the studio's bodies.
- **You:** just in at the corner door (14.06, 2.4) on odd seeds, or standing at No Law's card table
  (12.0, 5.2) on even seeds (`at=door|table` overrides). You face the gang with the revolver drawn: a
  standoff, and they turn as it starts.
- **The room:** whoever ValleyFolk has there at 22:00 on the first night. In all 96 fights that was
  the same ten: the barkeep, the drifter, Earl, the fiddler, the loudmouth, the miner, the pianist, the
  rancher, the saloon girl and the town drunk, with the band and the card game going. After the clock
  jumps they get 3 s to settle, then the calm second is measured.

## How it was run

```sh
DP=all+pain_fight+floor_fight+odds+flinch   # D+: the trial fixes, as play.gd's TRIAL and every earlier D+ run
python3 experiments/gunfight_lab/run.py --scenarios=saloon_b --hours=night --weapons=revolver --styles=hold,cover,push \
    --seeds=1-16 --variant=D --fixes=all --jobs=3 --out=build/gf/D          # and --fixes=$DP --out=build/gf/Dplus
python3 experiments/gunfight_lab/run.py ... --seeds=1-2 --jobs=1 --out=build/gf/perfD   # the frame, one game at a time (and perfDplus)
python3 experiments/gunfight_lab/saloon_b.py D=build/gf/D D+=build/gf/Dplus --perf=D=build/gf/perfD,D+=build/gf/perfDplus
```

- **The matrix:** 2 variants × 3 styles × 16 seeds = 96 fights. Each fight is one game: about 60 s to
  load the valley and 70-100 s a fight with three running at once.
- **Memory:** this workspace runs out at four valley games at once.
- **D+:** the issue called D+ `all+wince`, but the D+ Sean has played (`play.gd`'s TRIAL) and every
  earlier lab result is `all+pain_fight+floor_fight+odds+flinch`, so that's what ran.
- **Records:** `fights.csv` (a row a fight) and `table.md` (the table, `saloon_b.py`'s output) are here.
  The fights' JSONs stayed in `build/gf/`.
- **Source:** main c0fa06d5 plus this branch's lab code. The worst-frame fields were added while the D
  matrix ran; they're measurement only, and the frame table below comes from the later single-job runs.

## The table (medians over seeds; never read one fight)

| fights | n | length s, median (IQR) | in 20–90 s | gang hit first (nobody hit) | you down | the men's ends: dead / down / gave up / fled / standing | unfair a fight | cover changes a man | stuck s a fight (fights) | townsfolk hit a fight |
|---|---|---|---|---|---|---|---|---|---|---|
| D hold | 16 | 17.6 (13.1–38.8) | 38% | 12% (0%) | 62% | 1 / 12 / 12 / 2 / 20 | 0.00 | 1.48 | 0.1 (1) | 1.81 |
| D cover | 16 | 47.6 (36.2–86.2) | 62% | 19% (0%) | 69% | 1 / 5 / 13 / 0 / 27 | 2.06 | 3.73 | 0.5 (6) | 1.69 |
| D push | 16 | 12.6 (6.9–33.6) | 31% | 12% (0%) | 69% | 0 / 11 / 11 / 0 / 26 | 0.06 | 1.98 | 0.2 (4) | 1.06 |
| D, you at the door | 24 | 26.3 (13.2–44.6) | 42% | 25% (0%) | 71% | 2 / 15 / 9 / 1 / 42 | 0.42 | 2.65 | 0.4 (6) | 1.92 |
| D, you at the table | 24 | 26.3 (11.1–47.8) | 46% | 4% (0%) | 62% | 0 / 13 / 27 / 1 / 31 | 1.00 | 2.14 | 0.2 (5) | 1.12 |
| **D, all** | 48 | **26.3** (12.9–46.0) | 44% | 15% (0%) | **67%** | 2 / 28 / 36 / 2 / 73 | 0.71 | 2.40 | 0.3 (11) | 1.52 |
| D+ hold | 16 | 37.9 (13.1–53.3) | 50% | 12% (0%) | 62% | 7 / 2 / 13 / 1 / 25 | 0.12 | 1.58 | 0.4 (5) | 1.75 |
| D+ cover | 16 | 75.9 (53.1–106.9) | 62% | 19% (0%) | 75% | 1 / 1 / 9 / 1 / 33 | 2.75 | 4.35 | 1.2 (10) | 1.75 |
| D+ push | 16 | 15.8 (7.0–33.3) | 44% | 12% (0%) | 69% | 2 / 6 / 13 / 0 / 27 | 0.00 | 1.92 | 0.4 (7) | 0.88 |
| D+, you at the door | 24 | 32.1 (13.8–70.9) | 50% | 25% (0%) | 83% | 6 / 5 / 9 / 1 / 50 | 0.38 | 2.82 | 0.9 (15) | 1.96 |
| D+, you at the table | 24 | 42.3 (9.6–58.8) | 54% | 4% (0%) | 54% | 4 / 4 / 26 / 1 / 35 | 1.54 | 2.42 | 0.4 (7) | 0.96 |
| **D+, all** | 48 | **34.5** (12.9–62.2) | 52% | 15% (0%) | **69%** | 10 / 9 / 35 / 2 / 85 | 0.96 | 2.62 | 0.6 (22) | 1.46 |

**How the fights ended:**

| | you down | you dead | they gave up | he went down | dead | fled | a lull | broke off | 180 s timeout |
|---|---|---|---|---|---|---|---|---|---|
| D | 28 | 4 | 6 | 6 | | 1 | 1 | 1 | 1 |
| D+ | 29 | 4 | 9 | 1 | 2 | | 2 | | 1 |

**The other headline numbers:**
- **The first shot** is yours in all 96 fights (median 1.04 s; the bot is set and drawn).
- **The first hit** comes at a median 1.1 s.
- **Shots and hits:** you hit 109 of 201 shots in D and 136 of 220 in D+. The gang fired 430 and 502
  shots, with 106 and 99 hits on you.
- **The longest quiet stretch** has a median of 7.8 s in D and 11.5 s in D+.

### What it says

1. **Saloon B isn't the old saloon's 2-second fight.** The old saloon's median was 2.0-2.4 s, and the
   gang hit first in every fight. Here the median is 26 s (D) and 34 s (D+), and about half the
   fights fall in the brief's 20-90 s.
2. **You go down in two thirds of fights** (67% D, 69% D+), and more often from the door (71% / 83%)
   than from the table (62% / 54%). Your shot comes first every time, so the gang hits first in only
   15%, but the room is wide and three men outlast one.
3. **D+ against D:**
   - D+ fights are longer (34.5 s against 26.3 s), with longer lulls (11.5 s against 7.8 s).
   - D+ kills more men outright (10 against 2) and leaves fewer down (9 against 28): `floor_fight`
     keeps a man fighting from the floor until he's finished.
   - The careful (cover) player's D+ fights run a median 76 s, the brief's long tense fight.
4. **"Unfair" shots are almost all through glass.**
   - There were 34 in D and 46 in D+, mostly in the cover style, when the bot ran out through the
     corner door to the walk.
   - In 32 of 34 (D) and 45 of 46 (D+), the man's line is stopped by a pane: the corner door's glass
     leaves or the front windows. Senses sees through glass (`senses_sees: true` in each) while the
     lab's line test counts the pane as solid.
   - So nearly every flag is the lab's test, not the gang seeing through walls. C5's "unfair shots at
     zero" needs the lab's test to see through glass the way Senses does before the count means
     anything.
5. **The townsfolk are in the line of fire:** about 1.5 hits on them a fight, more from the door
   (1.9) than the table (1.0-1.1). Mostly the bar's drinkers and the card players.
6. **Men stuck on their way to cover:** 0.3-0.6 s a fight, in 11 and 22 of 48 fights. Small, but it's
   there: the corner door's leaves and the tables.

## The frame (one game at a time, 6 fights a variant; ms here / at Sean's, ×0.65)

| system (Prof timers summed) | budget at Sean's | D here / Sean's | D+ here / Sean's |
|---|---|---|---|
| People (people_*, senses, brains, player, blood, valley_folk, saloon_room) | 4.0 | 6.18 / **4.02** | 6.08 / **3.95** |
| Physics (the engine's step) | 2.0 | 1.12 / **0.73** | 1.12 / **0.73** |
| Structures | 1.0 | 0.99 / **0.64** | 0.97 / **0.63** |
| Fire and effects | 2.0 | 0.02 / **0.01** | 0.02 / **0.01** |
| The people in the calm second before (the room, no gang) | | 4.02 / **2.62** | 4.32 / **2.81** |
| The whole frame (mean) | 14 | 14.11 / **9.17** | 13.79 / **8.97** |
| The whole frame, worst 5% | 14 | 21.37 / **13.89** | 20.41 / **13.26** |
| The worst frame of a fight (median) | 14 | 59.13 / **38.44** | 63.62 / **41.36** |
| The first-shot hitch (worst frame in the 0.3 s after the first shot, median) | | 30.26 / **19.67** | 30.68 / **19.94** |
| The gang's brains' worst frame (median) | | 18.09 / **11.76** | 18.75 / **12.18** |
| Frames over 16.7 ms here, a fight | | 270.8 | 381.0 |
| Frames over 28 ms here (twice the budget), a fight | | 23.5 | 21.7 |
| Gang brain frames over 2 ms, a fight | | 208.5 | 348.7 |

**The worst frames** (all 12 runs, with each frame's heaviest timers):

| ms here | fight | at s | people ms | its heaviest timers (ms) |
|---|---|---|---|---|
| 184.0 | D cover table s2 | 2.62 | 6.9 | people_body 2.4, people_prep 0.9, people_skeleton 1.0, structures 0.9 |
| 99.6 | D+ cover table s2 | 1.82 | 5.2 | people_body 1.8, people_prep 1.0, people_skeleton 0.7, room_light 0.7 |
| 86.0 | D+ cover table s2 | 26.93 | 8.0 | civilian_brain 1.7, people_body 2.2, train 1.0, valley_folk 1.0 |
| 82.7 | D+ hold table s2 | 3.53 | 76.1 | **outlaw_brain 71.9**, people_body 1.7, civilian_brain 0.8 |
| 77.0 | D cover door s1 | 5.72 | 6.4 | people_body 2.1, civilian_brain 0.8, people_skeleton 0.8 |
| 73.9 | D cover door s1 | 3.03 | 6.9 | fire_apply 1.3, settle_queue 1.3, senses 1.4, people_body 2.2 |

**What the frame says (for C2):**
- **The people are at the budget** (4.0 and 3.95 ms at Sean's against 4.0) with ten townsfolk in the
  room. The room alone, before the gang comes, is 2.6-2.8 ms.
- **The mean frame fits** (9 ms at Sean's), but the worst 5% is at 13-14 ms. Every fight has a
  38-41 ms frame (median), and about 22 frames a fight over twice the budget.
- **Most of the worst frames aren't in any timer:** a 60-184 ms frame whose timers add up to under
  10 ms. That's cost outside Prof: the first-shot hitch (materials, decals or blood made on first use,
  as the audit guessed), ragdolls set up, or garbage. C2 needs a frame profile of those frames,
  timers alone won't find it.
- **The cover search's long frame is there:** one gang-brain frame of 72 ms, and 200-350 frames a
  fight over 2 ms of brains.
- **Not measured:** drawing (headless; render CPU isn't counted).

## The film: not made (the software renderer crashed again)

`film_posts.sh saloon_b 2 they build/gf/film 640x360 30 post night` was tried twice.

1. **The first try** was killed for memory, because the full test suite was running beside it.
2. **The second try ran alone** and crashed before the fight:
   - Under this xvfb, Vulkan wasn't found ("VK_KHR_surface not found"), so Godot fell back to
     OpenGL 3 on llvmpipe.
   - It then crashed with signal 11 inside `libLLVM.so.20.1`: llvmpipe compiling a shader.
   - The film is 0.1 s long.

This is the third time the software renderer has crashed in saloon B (after the two of 2026-11-25,
`docs/playtests/2026-11-25-saloon-b-night.md`). As the issue asked, it's said here and not fought. A
film needs a real GPU (Sean's PC), or the lab's old saloon (the audit's fallback).
