# The gunfight lab

Roadmap 3.0's arena (`docs/briefs/labs.md` "Gunfight lab", `docs/briefs/three-gunmen.md`): you
against Brody, Lyle and the Kid on the existing street, fought hundreds of times headless with a
scripted player, with numbers that tell a dead fight from a tense one. Built on the ragdoll lab's
pattern (`experiments/physics_lab/`). **It changes nothing about how the game plays and claims no
improvement:** the men are the game's (`TownLife.GANG`'s tempers, nerve and pride; `OutlawBrain`,
`Senses`, `Cover`, untouched), the guns are yours as the keys work them. Only where everyone
stands, which bodies the three wear, the hour and the lamps are the lab's.

Since 2026-10-22 its fixes are **variants of the gang** (`OutlawBrain.Variant`): A as the game
played until 2026-10-23, B (fixes 1 and 2: aim by the hand, a moment to react, the town's cover),
C (B and fix 3, shaken first), and since 2026-10-23 **D, the game's default**: C and fights that
commit (nine fixes, `OutlawBrain.D_FIXES`, `fixes=` picks them; `results/2026-10-23_commit/`).
The lab runs C unless told (`variant=`, `run.py --variant=`).

**Since 2026-10-23 the lab fights in the new saloon** (the building lab's: `spec_*` arenas, below)
and **you can play it there**: Y, X, Z (`play.gd`, `PLAYTEST.md`). The street arenas stay as they
were.

Everything is in this folder. Outputs go under `build/gunfight_lab/` (git-ignored). The baseline's
numbers and its contact sheet are in `baseline/`.

## Commands

```sh
# the baseline matrix: 3 arenas x golden/night x revolver/shotgun x 3 styles x seeds, one game each
python3 experiments/gunfight_lab/run.py --out=build/gunfight_lab/base --bodies=studio --seeds=1-10
python3 experiments/gunfight_lab/run.py --out=build/gunfight_lab/base --bodies=outlaw --seeds=1-5
python3 experiments/gunfight_lab/analyse.py build/gunfight_lab/base      # baseline.md, baseline.json, fights.csv
# a narrower set (any of --scenarios --hours --weapons --styles --bodies --seeds=1-4,7)
python3 experiments/gunfight_lab/run.py --scenarios=street --styles=cover --seeds=1-20 --out=build/gunfight_lab/try
python3 experiments/gunfight_lab/run.py --list ...                         # what it would run
python3 experiments/gunfight_lab/run.py ... --game-args=--jolt-sight      # the game's own flags too (here: sight lines asked of Jolt)
python3 experiments/gunfight_lab/perf.py ROOT [ROOT...]                     # what a frame cost: each run's frame, worst 5%, systems
python3 experiments/gunfight_lab/moves.py ROOT [ROOT...]                    # how the gang moves: runs, stays, drops, posts, the galleries
# one fight, drawn, with a pair of frames every 1.5 s (overview + your eyes) for the contact sheet
xvfb-run -a -s "-screen 0 960x540x24" godot --path . --rendering-driver vulkan --resolution 960x540 --fixed-fps 60 \
    -- --dev-bridge --bridge-script=FILE   # FILE: "gf_fight street seed=2 style=cover out=/abs/f.json shots=/abs/shots every=1.5" and "quit"
python3 experiments/gunfight_lab/sheet.py /abs/f.json /abs/shots --out=sheet.png
# a film of one fight, the camera on a man at a post (gf_postcam) and else your eyes: mp4 + cuts
experiments/gunfight_lab/film_posts.sh spec_hall 17 shoot build/film 640x360 30
```

The bridge commands (`bridge.gd`, `python3 tools/bridge.py help` lists them with the game running):

- `gf_fight SCENARIO [hour=golden|night|H] [weapon=revolver|shotgun] [style=hold|cover|push|human]
  [variant=A|B|C|D] [fixes=...] [opening=draw|shoot] [bodies=studio|outlaw|game] [seed=N] [max=S] [out=FILE.json] [shots=DIR every=S]`:
  one fight to its end; answers the headline, writes the whole record to `out`. `style=human`
  has no bot: you (or nobody) play it, your gun starts away, and they turn when you draw or after
  `count=S` (3).
- `gf_cover X Y Z [EYE_X EYE_Y EYE_Z]`: is there cover within 1.5 m of a spot from that eye, by
  the gang's own test (`Cover.evaluate`). How the ambushers' spots were placed.
- `gf_coverwhy X Y Z EYE_X EYE_Y EYE_Z [TRAVEL] [levels]`: the gang's cover search from a spot:
  every candidate and why it was turned down, what the search picks and what it cost.
- `gf_map [X Z R]`: what stands round the arena (props, troughs, lamps, places).

`run.py` starts one game per fight with `gf_fight` as its `--bridge-script`, so a fight starts on
the same frame every time; `--jobs=N` games at once (the cores by default); a fight already
recorded is kept, so a run resumes. The 540-fight baseline took ~45 minutes on this workspace's 4
cores. A drawn fight (lavapipe) is drawn only round each capture
(`RenderingServer.render_loop_enabled` off between), ~8 minutes for a 7.5 s fight with a pair of
frames a second; `run.py --sheet=NAME` does it and makes the sheet.

**Every man down** (2026-10-28, issue #446): `run.py ... --falls=1` adds `fall_log.gd`, and each
record a `falls` list (his speed and heading as he went limp, what's within 2 m ahead, his travel
once limp, what he touched and broke); `falls.py ROOT [ROOT...] [--each]` sums them. The bridge
waits up to 4 s after the fight for the last fall. `--momentum=on` is `HumanBody.keep_stride`.
Numbers: `experiments/physics_lab/results/2026-10-28_momentum/`.

## Playing it (`play.gd`, `PLAYTEST.md`)

`main.gd` adds `GunfightPlay` when this folder is in the build. Y starts the next of nine blind
runs in the saloon (each variant once on each of three seeds, a Latin square), X runs the last
one again, Z is free play (the next variant, shown). Each run reloads the scene, so the town is
whole again; `fight.gd` (style `human`) records it to `user://gunfight_runs/` (a JSON a run and
`runs.csv`). F3 shows each man's last decision and why (`OutlawBrain.decision`). The sheet and the
protocol for Sean (and anyone else who plays) are in `PLAYTEST.md`.

## In the new saloon (2026-10-23)

The building lab's saloon (`experiments/building_lab/`, F5's eighth stop) is built out in the
desert west of town by `spec_saloon.gd` when a `spec_*` arena needs it, and its ways (48 places:
in at the batwings, along the bar, round its open end to behind it, the tables, the kitchen round
its open cellar trap, the back room, the yard, the hall stair, the galleries, the rooms, the street
balcony) joined to the town's (`Waypoints`). Every link walked by a man (`gf_ways`: 52 of 52).
What it took: the batwings were solid members (on `Layers.DEBRIS` now in the builder: a ball still
hits them, anyone walks through), and the places. Positions are in the saloon's own space.

| Setup | You | Brody | Lyle | The Kid |
|---|---|---|---|---|
| `spec_hall` | just in at the batwings | at the bar | by the middle card table | by the far table |
| `spec_stair` | in the hall by the door | behind the bar | at the foot of the hall stair | a third of the way up it |
| `spec_gallery` | in the middle of the hall | at the bar | on the west gallery, at its rail | on the back gallery over the tables |
| `spec_back` | between the far tables | by the back room's door | behind the bar's far end, by the kitchen | at the back gallery's rail |
| `spec_front` | in the desert by the boardwalk's steps | on the street balcony | along the boardwalk | at the batwings |

**Openings:** as each arena starts (a standoff: they turn on you at once), or `opening=shoot`
(`run.py --opening=,shoot`): your gun away and the men at their drink, the bot draws and fires
first (as Sean did), and the men take it up by the game's own rules. Played (`play.gd`,
`gf_play`), drawing doesn't start it (they warn you off, as in town): your shot does, or they go
for theirs when the count's out (6 s).

**How they quit:** `quits.py ROOT...` (by variant and opening): how often and how soon anyone
quits, on how many hits, who first, from what fear (the brain's own ledger,
`OutlawBrain.fear_from`), whether they fired at all, and the shooting's length (to the last shot:
the lab ends a fight on 45 s of quiet, which isn't fighting). The baseline, the nine steps and
the final table are in `results/2026-10-23_commit/README.md`.

**The blind playtest** plays it through the bridge: `gf_play SETUP [seed=N]` and `gf_result`
(`PLAYTEST_AGENT.md`; its report `docs/playtests/2026-10-23-gunfight.md`).

## In the valley's saloon B (C1, #1349, 2026-11-28)

`saloon_b`: the valley's saloon B at night, the room's evening round it (ValleyFolk's ten at 22:00:
the bar's drinkers, No Law's card game, the band), Brody at the bar, Lyle by the middle card table, the
Kid by the piano corner; you in at the corner door (odd seeds) or at the card table (even; `at=`).
Places in the building's own space, set by its lot's transform. `run.py` and `film_posts.sh` load the
valley for it (`world` in scenarios.json); No Law's murder is held off while it runs. **Played:** in
the valley Y/X/Z play it (door/table x D/D+, `play.gd`'s SALOON_B_RUNS); the card to fill is
`SCORECARD.md`. The baseline (96 fights) and the frame: `results/2026-11-28_saloon_b/README.md`
(`saloon_b.py` makes its table). Each record now has `room_cast`, `start_at` and, in `perf`, the worst
frames (`worst`, with their heaviest timers), `first_shot_frame_ms`, `outlaw_brain_max_ms` and
`frames_over_ms`. Memory: four valley games at once is too many here (`--jobs=3`). **The frame (C2,
#1374):** `results/2026-12-01_saloon_b_c2/README.md`. The frame leaves out the lab's own work (the bot
that plays you, the watchers); a worst frame's `parts` and `timed_ms` say where it went; `--wallclock`
runs the game's millisecond budgets (the frame as the game has it; `--deterministic`'s counts let a
cover step spend ~40 ms of sweeps); `GF_PROBE=1` adds a profile by subtree (`subtree_probe.gd`) and
`GF_ROUTE_BENCH=tag` times the ways and the bug recorder in the valley and quits (`route_bench.gd`).

## The arenas (`scenarios.json`)

| Scenario | Set-up | Start |
|---|---|---|
| `street` | You at the trough's street side (3.6, -5.2); Brody on the saloon porch at the door, Lyle by the porch's crates and barrel, the Kid on the street below the porch steps; 7–10 m apart, a tied horse between | A standoff: everyone in plain sight; the gang turns on you (the bridge's `fight`: `relations.provoke`) and you know where all three are |
| `saloon` | Every saloon lamp lit; you just in at the door; Brody at the bar, Lyle at the card table, the Kid at the back; 4–8 m | Standoff, as the street |
| `ambush` | You walk east down the street from (-2, -7.8), gun away; the Kid flat behind the trough, Lyle behind the porch rail's west end, Brody behind the tied horse, each in the spot `Cover.evaluate` finds from where you start, already turned | They open fire when it starts; you know nothing till a shot, a near miss or a man you pick out |

Each at **golden hour** (17.4; the clock runs as in the game, so a 90 s fight ends near 18.2,
when the lamps light) and **night** (22.0), with the **revolver** and the **shotgun**.

The clock isn't stopped: bodies bleed on the day clock's time (`physiology.step(delta *
time_scale)` in `PlayerWounds` and `HumanBody`), so a stopped clock stops every wound.

**Bodies:** `bodies=studio` dresses the three in the character studio's men from
`assets/people/` (Brody `bold_cowboy_s0`, Lyle `old_rancher_s1`, the Kid `young_drifter_s1`),
set on each `HumanBody.body_model` by the lab; the game's own gang (`TownLife.GANG`) isn't
touched (its models change in roadmap 2.1). `bodies=outlaw` is the gang as the game had it before the Studio's men
(Brody and Lyle the MakeHuman `outlaw`, the Kid `kid`), so earlier results still compare.
`bodies=game` follows whatever `TownLife.GANG` wears now (since #160/#162 Brody `bold_cowboy_s0`,
Lyle `hothead_lyle_s1`, the Kid `young_drifter_s1`); it isn't in the baseline.

**Seeds:** seed N gives the men `rng_seed` 200 + i + 10N (their aim, thinking and range
judgement), the scripted player his own, and Godot's global `seed()`. The same build gives the
same fight: the same seed in two processes, or headless and drawn, gave the same record event for
event (perf aside). Across machines or Godot builds, compare within a tolerance.
`python3 experiments/gunfight_lab/same_fight.py RUN_A RUN_B` says so for two runs: each fight
paired by name, compared event for event (the timeline, the ending, every man's and your shots
and hits), the first divergence printed; exit 0 when all are the same. The more-cores steps
(docs/briefs/more-cores.md) are each gated on it: the same seeds twice on the new build.

## The scripted player (`player_bot.gd`)

Plays you through the keys as the dev bridge does (aim, cock, fire, reload, crouch, move), so the
gun's own sway, kick and ball along the barrel decide where his shots go.

- **Eyes and ears: the gang's rules.** `Senses`' range by daylight (60 m day, 14 m at night),
  sharp ahead and dim to the side, nothing behind, a clear line to head, chest or pelvis,
  awareness built over a moment, a crouched or still man harder to pick out. He hears their shots
  roughly where they came from (10% of the range off, as `Senses.note`). Neither side sees by
  lamplight: `Senses` takes only the day's light.
- **His hand.** 0.25–0.45 s to take in that it's started; turns onto a man with a lag (0.08 s)
  and an error that settles (2.5° sd at first, gone in ~0.35 s); a per-shot aim error of 0.7° sd
  (0.5° up and down), drawn again each shot (where he thinks the man is); 0.2–0.6 s settled before
  each shot; cocks after each shot; reloads when empty (and when nobody's in sight with rounds
  spent, but not pushing); fires only at a man he can see and who's still in it (not one who's
  given up or is down).
- **Styles.** `hold`: stays on his spot, crouched, up to shoot when he can't see over it, up to
  look every 2.5–4.5 s when nobody's in sight. `cover`: as hold, and after 2–3 shots, a hit, three
  near misses in 4 s, a man with a line to him crouched for 1.5 s, or 12 s with nobody in sight,
  runs for the next spot (`Cover.find`, the gang's own finder, against where he last knew the
  nearest man) and shoots from its peek. `push`: walks at the nearest man he knows of, shooting as
  he goes, stops 4 m off, reloads where he stands.
- **In the ambush** he walks east, gun away, until a shot, a near miss, a hit or a man picked
  out; then he draws (about a second) and plays his style.

He's a fair, decent shot, not a test of the gang's limits: his hit rate is in the tables, to set
against Sean's.

## What's measured (each fight's record: `fights/<name>.json`)

The fight starts when the gang turns. It ends when you're out (unconscious or dead), when all
three are out of it (dead, down, given up, fled 4 s or 25 m, or calm again having lost you 3 s),
after 45 s with no shot from anyone (a lull), or at 180 s.

- **Fight length**; **who shot and who hit first** and when; **hits per side** (a shotgun charge
  counts once; pellets apart); **time before you're first hit**; **near misses a minute** on you
  (the game's `near_miss`: a ball passing within its radius); **longest quiet stretch** (the
  longest gap between shots, from the start to the end).
- **Per man:** shots, hits on you, hits taken, **cover changes** (his tactic into MOVING), peeks,
  **flanks** (his `flank` callout: a flanker calls it as he goes), **suppressing shots** (fired
  while covering a friend or without seeing you), times **pinned** (heads down from a near miss),
  reloads, every mood change, and how he ended; and since fix 1, each shot's error
  (`shot_errors`: time, how far his barrel was off where he meant in degrees, range, at your
  head, his fear); and since fix 2, why he was in the open (`open_searching`, `open_waiting`,
  `searches_empty`); since 2026-10-22 his decisions and why (`decisions`: time and
  `OutlawBrain.decision`), how his flanks and his looking for you came out (`flanks_made`,
  `flanks_failed`, `searches_found`, `searches_failed`), seconds stuck on the way to cover
  (`stuck_s`), and in the record `unfair`: a man firing at you, or calling he's spotted you, with
  no clear line from his eyes to you for over half a second; since 2026-10-28 each run for cover
  (`moves`) and each stay behind it (`stays`, with what a drop was against), to a post or up on the
  galleries, and his hits on you from up there (`hits_from_up`); and since fix 3, where his fear came from (`fear_from`), what he'd been through
  when he quit (`quit`), and times shaken and rallied (also situations `shaken`, `rallied`).
- **Situation changes:** **cover shot away** (a member broken within 2.5 m of a hidden man's
  spot, or of yours; once a second), **lamps hit** (an `OilLamp` broken), **fires started**,
  **dust on a line** (a ball into the ground within 1 m of your line of sight to a man still in
  it), **surrenders**, **flights**, hats shot, townsfolk hit.
- **What the three men cost a frame:** Prof's people timers (people_body, people_skeleton,
  senses, outlaw/civilian brains, player, town_life, blood) a frame through the fight, against the
  second before the gang came (you, the barkeep and the storekeeper); and the whole physics frame
  (headless, so no drawing). This workspace's core; x0.65 for Sean's (CLAUDE.md).
- A **timeline** (shots, hits, near misses, words, callouts, moods, cover runs, situations) and a
  **track** (everyone's place, tactic, mood and pose every 0.5 s), for the contact sheet's strip.

`analyse.py` pools them (several runs at once, `--where=scenario=street` to keep some): by bodies, by arena x hour x gun, by style, by arena x style, each man,
the situation changes, the frame, and the first half of the seeds against the second.

## Baseline (2026-10-21, source 4db0224)

Measured on 4db0224; after merging main (8a92fec: the Studio's men cast in town, no drawn
fingers on a whole man) eight of its fights, both bodies and every arena, replayed identically.

540 fights: the 36 setups x 10 seeds on the studio men, x 5 on the old bodies. Everything is in
`baseline/`: `baseline.md` (every table: by bodies, by arena x hour x gun, by style, by arena x
style, each man, situation changes, the frame, steadiness, diagnostics), `baseline.json`,
`fights.csv` (one row a fight), `manifest.json`, the contact sheet of a typical fight, the line-up
of the five bodies and the body check (`bodies.json`). `analyse.py experiments/gunfight_lab/baseline
NEW_ROOT` isn't a diff tool yet: run `analyse.py` on the new root and set the tables side by side.

### The table (studio men; the three styles pooled, 30 fights a row)

| arena | hour | gun | length s, median | in 45–90 s | gang hit first | you first hit at, s (never hit) | hits you / gang | near misses a min | longest quiet s | you down |
|---|---|---|---|---|---|---|---|---|---|---|
| street | golden | revolver | 7.3 | 7% | 43% | 0.9 (37%) | 1.9 / 0.9 | 27 | 2.3 | 13% |
| street | golden | shotgun | 9.8 | 3% | 50% | 1.0 (30%) | 1.7 / 1.2 | 21 | 4.0 | 23% |
| street | night | revolver | 9.6 | 10% | 10% | 2.4 (80%) | 2.2 / 0.2 | 25 | 3.7 | 7% |
| street | night | shotgun | 8.5 | 0% | 20% | 3.4 (60%) | 2.0 / 1.0 | 19 | 2.8 | 17% |
| saloon | golden | revolver | 2.0 | 0% | 100% | 0.7 (0%) | 1.1 / 3.2 | 97 | 0.9 | 70% |
| saloon | golden | shotgun | 1.9 | 0% | 100% | 0.7 (0%) | 1.1 / 3.1 | 100 | 0.8 | 50% |
| saloon | night | revolver | 2.4 | 0% | 100% | 0.7 (0%) | 1.2 / 2.5 | 69 | 1.0 | 70% |
| saloon | night | shotgun | 2.2 | 0% | 100% | 0.7 (0%) | 1.2 / 2.3 | 71 | 1.1 | 50% |
| ambush | golden | revolver | 11.7 | 0% | 40% | 2.6 (7%) | 1.9 / 1.8 | 24 | 4.7 | 53% |
| ambush | golden | shotgun | 13.6 | 3% | 50% | 2.6 (20%) | 1.7 / 1.9 | 26 | 5.8 | 50% |
| ambush | night | revolver | 4.5 | 0% | 97% | 2.5 (3%) | 0.6 / 2.4 | 43 | 2.5 | 93% |
| ambush | night | shotgun | 4.4 | 0% | 97% | 2.6 (0%) | 0.3 / 2.5 | 40 | 2.5 | 97% |

All 360: **median 5.1 s, 2% in 45–90 s, 83% under 15 s.** The gang hits first in 67%; you're
first hit at 0.9 s (median; never in 20%). How they end: you down 49%, the last man gives up 25%,
goes down wounded 11%, runs 10%, they lose you 4%, dead under 1%. The three styles end alike
(medians 4.6–5.6 s); the per-man, per-style and situation tables are in `baseline/baseline.md`.

Per man and fight (studio): shots 1.2–2.1, cover changes 0.3–0.8, peeks 0.3–1.2, suppressing
shots 0.5–1.1, pinned ~1, flanks ~0 (6 flank callouts in 360 fights). Situation changes a fight:
cover shot away 0.00–0.13, a lamp hit 0.13 (saloon only), fires 0, dust thrown across your sight
of a man 6.7 in the street (0.7–0.8 elsewhere; it hides nobody), dust round a man 0.6, surrenders
1–2, flights 0.1–0.6, a seated townsman hit 0.7 in the street (the bench man and the porch
loafer in the line of fire).

**What the three men cost a frame:** 1.36 ms headless here for the studio men, 1.37 for the old
bodies (people timers in the fight 3.8 ms against 2.4 the second before they came) = **~0.9 ms
on Sean's core**, inside the people budget (4.0 ms). People p95 6.4 ms here (a man going limp, a
cover search). The whole physics frame 6.9 ms here (~4.5 at Sean's). Drawing isn't measured.

**Steadiness:** a seed gives the same fight every time. The street, the main arena, run with 20
seeds more (`baseline/street_extra.md`): across three blocks of ten seeds each arena x hour x gun
row (30 fights) keeps its median length within 1–2 s and its rates within about 10 points, so
the 30-fight rows above are steady enough to measure a fix against; a single setup (10 fights)
is only an indication. All 360 street fights: median 8.5 s, the gang hits first in 27%, you go
down in 16%, 4% in 45–90 s.

**Sensitivity to the scripted player:** with his per-shot aim error at 0.7° (an earlier run of
the same matrix) he hit 81% of his shots against 76% at 1.0°, and the medians didn't move (5.1 s
both): at 2–10 m the opening decides the fight, not his aim.

### The contact sheet of a typical fight

`baseline/sheet_street_golden_revolver_hold_studio_s8.jpg`: the street at golden hour, revolver,
holding the trough, seed 8; 7.5 s, the street-golden-revolver median (7.3). A frame a second
(the overview, men labelled, above; your eyes below), and the strip of the whole fight above them.
Lyle fires first (0.85 s, dust kicked up short of you), Brody puts a ball through your left
forearm at 1.0 s; your first shot (1.6 s) takes Brody in the chest and he goes down and gives up;
your second hits Lyle's arm (2.5 s); after your third the Kid calls "fall back" (3.4 s) and he
and Lyle run; at 7.5 s it's over. Five times the dust of a ball crosses your sight of a man. The
tied horse stands between you and the porch.

### The five biggest reasons fights aren't 45–90 tense seconds

1. **The first hit decides it, and it's theirs.** The gang's first shot comes 0.85 s after they
   turn and hits you in 56% of fights; you go down in 68% of the fights where they hit first and
   11% where you do (in the street 38% against 8%, the ambush 92% against 29%; in the saloon they
   hit first every time). `OutlawBrain` fires 0.6–1.1 s after the fight starts (`_start_fight`'s
   `_next_shot`) through a 2.4° random cone (`spread_degrees`): nothing about drawing, turning
   or a gun settling, and at the arena's 2–10 m a 2.4° cone covers a chest. In the saloon you're
   hit at 0.7 s in every fight.
2. **A man quits on the first hit, or none.** Of 550 quits by the studio men, 152 came with no
   hit at all and 153 after one; fear per hit (0.25, +0.14 severe) against nerve (the Kid 0.3,
   Lyle 0.7, Brody 0.95), and a friend's fall or surrender frightens the rest
   (`FEAR_MATE_OUT`), so one breaks and the others follow. Brody, the cool one, gives up in 47%
   of fights. A man dead is under 1% of endings.
3. **One hit takes your gun.** In 21% of fights a ball in your right arm puts the revolver away
   (median 2.2 s in): `arm_disabled`, with no left-hand shooting, and the coach gun needs both
   arms. From then on you can't shoot back.
4. **They fight standing in the open.** While fighting, the men spend 45% of their time OPEN,
   16% hidden, 11% peeking, 4% moving: they shoot from where they stand while the cover search
   runs (`_combat`'s OPEN case fights), and change cover 0.3–0.8 times a fight. There's no
   back-and-forth from cover to make the fight last.
5. **Nothing changes the situation and there are no lulls.** Flanking waits for 10–18 s in cover
   or four peeks (`_flank_after`), so it almost never happens (6 flank callouts in 360 fights); cover is
   almost never shot away (0.00 a fight in the street); no fires; a lamp only in the saloon
   (0.13); dust crosses your sight 6.7 times a street fight but hides nobody (neither `Senses` nor
   your eyes look for it). The longest quiet stretch is 2 s (median); 19% of fights have a 5 s
   lull. Night barely changes the street (both sides see 14 m and the arena is inside it; lamps
   don't count for sight); the night ambush is you down in ~4.5 s in 93–97%.

### What doesn't work on the new men

From the body check (`gf_bodies`, `baseline/bodies.json`), the line-up (`gf_lineup`,
`baseline/lineup.jpg`: top guns up, bottom holstered; left to right `hothead_lyle_s1` (the
game's Lyle since #162), the old Kid and outlaw, then `young_drifter_s1`, `old_rancher_s1`,
`bold_cowboy_s0`) and the fights:

- **No gun belt or holster.** A whole man wears nothing of BodyMesh's (`PeopleBodies`), belts
  included, so the holstered revolver hangs at his right hip in the air; `hothead_lyle_s1` too.
  (The old outlaw and the Kid have theirs.)
- Their open hands: a second, drawn hand on theirs was fixed on main while this ran (#162); the
  line-up is drawn on the merged build.
- **What you see of them isn't all hittable.** The hitboxes are the anatomy's capsules, the same
  for every man; the new men's clothes are one skin round them. More than 3 cm outside every
  hitbox: `old_rancher_s1` 35% of his surface (3.6% more than 8 cm: coat and sleeves),
  `bold_cowboy_s0` 20%, `hothead_lyle_s1` 18%, `young_drifter_s1` 14%, against 2.6% on the old
  outlaw (the old Kid is 26% too). A ball through the rancher's flapping coat touches nothing.
- **Brody (`bold_cowboy_s0`) has no hat**, so no hat to shoot off his head (a hat shot is one of
  the situation changes). The other two have hats with hitboxes, and they come off.
- Otherwise the fights don't tell them apart: lengths, hits, endings and the frame cost (1.36
  against 1.37 ms) are within the seeds' noise. Their guns come up and point right (line-up).

### The first fix I'd make (not made)

**The gang's aim from the gun's state, starting with the draw and the first shot** (the brief's
gap 2): replace `spread_degrees`' random cone with the player's own sway model (the gun comes up
and has to settle after drawing, turning or moving; breathing, fear, pain and being shot at
shake it), so a man's first shot comes later and less sure. It goes at reason 1, which decides
two fights in three. Measured against this baseline: the gang's first-shot hit rate (56%), your
first hit (0.9 s), how often you go down when they hit first (68%), and fight length. It won't
make 45–90 s alone (reasons 2, 4 and 5 stay), but it gives you the moment to react that both
playtests asked for.

## Fixes measured against it

Each in `results/<date>_<name>/` (a README, `compare.md` from `analyse.py NEW --vs=BASE_ROOT
--where=bodies=studio`, and the new run's tables). The baseline above stays as it was.

- `2026-10-21_gun_hand/`: the gang's aim from the gun's state (`GunHand`, the player's `Sway`)
  and a moment to react. Their first shot 0.85 → 2.1 s and hitting first 67% → 33%, but fights
  5.1 → 6.5 s: the opening now goes to whoever's gun is up, and reasons 2, 4 and 5 stand.
- `2026-10-21_cover/`: cover first, by finding the cover that's there (spots up or down a step,
  the town's ways in at doors and round the bar, wide cover a few metres off). Their time in the
  open 42% → 22%, cover changes 0.42 → 0.97 a man, the street 7.1 → 12.7 s, fights 6.5 → 8.5 s;
  now men quitting on 0–1 hits ends most fights.
- `2026-10-21_nerve/`: shaken, not broken (past his nerve behind cover he goes to ground for up
  to 6 s and gets his breath back there; he breaks if it doesn't pass or he's well past it).
  Quits on no hit 0.53 → 0.34 a fight, a third of shaken men rally; the street 12.7 → 16.9 s
  (45–90 s: 3% → 10%), fights 7.2 → 10.1 s; the ambush unchanged.
- `2026-10-22_abc/`: the fixes as variants A/B/C, played and measured in the saloon (a quick draw in
  every variant); `2026-10-22_perception/`: the perception lab's fix 1 merged in locally, and the
  fairness check widened to what a man knows. No leak before or after; the street's fights run
  longer, but cover dropped on arrival doubles (47 → 95).
- `2026-10-23_commit/`: in the new saloon, fights that commit (variant D, the game's default):
  you shooting first, A → D, someone quits in 98% → 88% of fights, the first at 1.4 → 3.8 s,
  2.3 → 1.4 quits a fight, the shooting 3.5 → 15.3 s (20 s+: 12% → 38%); Brody quits 76% → 38%,
  Lyle 78% → 32%, the Kid 80% → 72% and first to go. 45–90 s of shooting is still rare (4–12%):
  hits decide it now. The night's round (four more fixes: rescue and pressing by the town's ways,
  staying in while a friend's on you, a knee under fire, one man pressing on your reload; two tried
  and dropped): 45–90 s of shooting 4% → 14% when you shoot first, 12% → 16% when they do.

- `2026-10-28_hold_cover/`: how the gang moves (`moves.py`: runs, stays, posts, the galleries),
  and `hold_cover` (#294, in D): behind cover he holds it against the idea of you he chose it by,
  not every new guess at a sound, and a heard shot puts you at your feet. Cover left within 2 s of
  getting there 39% → 23% of arrivals (they draw first), 27% → 19% (you shoot first); stays twice
  as long; the fights as long and as dangerous. Posts and the galleries next.

- `2026-11-02_step_out/`: `step_out` (#566, in D): at a post he points round it near, steps out
  past its edge to aim far (`PostStepTuning`, `config/post_step.tres`: range, nerve, your fire,
  pain), and back in when shot at or after his hold. 96 / 74 steps out in a hundred fights, a
  second each; from out one hit on you in 3.2 shots, pointed one in 11; the fights as long and as
  dangerous (`shots.py`, `steps.py`; films by `film_posts.sh`).

- `2026-11-02_climb/`: `climb` (#572, in D): his cover stale with you below the galleries, he goes
  up the stair and fights from the rail (`Cover.climb_search`, `ClimbTuning`, `config/climb.tres`);
  up over you a balustrade is a screen (`Cover._screen_spot`). 34 climbs in 200 fights (none
  before), stays up 268 -> 415; hits on you from up unchanged (50 -> 52); the fights as long and as
  dangerous inside the noise, the medians a little lower (`climbs.py`; a film by
  `film_posts.sh ... climb`; a drawn fight is the headless one at `--fixed-fps 30` with the same
  script).

## Joe beside you (2026-11-12, #843)

`run.py ... --joe=1` (or `gf_fight ... joe=1`, `gf_play SETUP joe=1`, Shift+Y to play it) puts Joe,
the companion (`CompanionBrain`), 2.2 m to your right and a pace back, his gun out. The record gets
a `joe` part: his shots and hits (and those on your man), who put each man out (the last ball in
him), his seconds in your line of fire and steps out of it, how often he held fire on your man, your
balls in him, the gang's shots at him and hits on him, his downs, his calls. The timeline has his
changes of mind (`joe`) and his words. `joe_stats.py RUN [RUN...]` sets runs side by side.
20 fights without him and 20 with: `results/2026-11-12_joe/README.md`. The blind playtest:
`PLAYTEST_JOE.md`, `docs/playtests/2026-11-12-joe.md`.

## Limitations

- Headless numbers aren't play: the brief's measure is Sean playing three fights and saying which
  was best. The numbers only catch dead fights.
- The scripted player is one model of a player; his hit rate and reaction are in the tables. His
  eyes are the gang's (no lamplight, no muzzle flash, no smoke or dust blocking sight: neither side
  has those today).
- "Dust on a line" counts dust thrown up across your sight of a man; it hides nobody today
  (`Senses` and the bot's eyes don't look for it). It measures how often it could.
- Hits on you come from `bullet_hit` (`PlayerWounds` doesn't name the shooter in `body_hit`).
- Frame times are headless (no drawing, no skinning on the GPU); render cost isn't measured.
