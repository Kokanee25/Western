# Sixty people in the frame (gameplay, #1323, 2026-12-01)

**Goal:** 60 townsfolk in the valley inside the frame budget (CLAUDE.md "Frame budget": people 4.0, physics
2.0, else 1.0 ms at Sean's 3.25 GHz core), by day on Main Street, at night in saloon B, and in the hard case,
60 in one room (the Railroad Saloon). **Without faking what the player sees** (Sean, 2026-10-25). Sean's rule
for this work (2026-11-27): *an unseen man may think less often; a body at rest may stop ticking until touched.*

**References:** `docs/reviews/2026-11-slice-week3.md` findings 2 and 7; `docs/reviews/2026-11-valley-bench.md`;
`docs/briefs/more-cores.md` (the pool, the bands); combat C2's saloon B baseline
(`experiments/gunfight_lab/results/2026-12-01_saloon_b_c2/README.md`; #1323's comment of 2026-12-01).

## What the first session found (#1323)

Measured with `godot --headless --fixed-fps 60 -s res://tools/perf_bench.gd -- --world=valley --scene=day|night
--townsfolk=N --no-ablate --seconds=10 --frame-parts`, the private cast on (the MetaHuman stand-ins), one game at
a time. **This workspace ran ~1.4× slower than on 2026-11-27** (the people's +0 read 3.19 against 2.23): compare
only rows measured the same day.

- **Physics: one hand towel.** The physics step (now timed where it runs: `_step_gap`, the server on less off in
  alternating blocks) was 3-3.7 ms here with nobody added and nothing awake. An empty world, or one with 50,000
  static boxes, steps in 0.003 ms; the body count, the broadphase tree's shape, the statics, the train and the
  rigid props were each ruled out (`--phys-probe`). It was the doctor's hand towel (`Building_doctor/Furnishings/
  HandTowel0`, a Jolt soft body of 96 points at precision 10): hung over its rail with its collisions on from the
  first tick, it settled against the washstand and the boards and never slept, solved against them every tick
  (2-3 ms here; which way it settled varied by run, so the step read 1.2 or 3.3 from one load to the next).
  **Fixed:** `ClothProp.hang_over` hangs it its first second touching nothing, then turns its collisions back on;
  its resting shape is the same (the same 96 points), the step ~0.5 ms with nobody added. What's left of the
  step grows with the men: **their ~17 standing hitboxes each (`AnimatableBody3D` parts) are moved every tick**
  (~1,000 kinematic bodies at +56: ~2-3 ms of the step here), and the scene tree sends each move to Jolt
  (the transform flush after the physics scripts, ~1.3 ms here at +25).
- **Else.** Six timers were in no row and six were counted twice: `saloon_room`, `band`, `garment`,
  `glove_handoff`, `hostage_brain`, `men_sounds` now go to people (`card_game` already did); `train_strike`,
  `train_carry`, `train_bridge`, `train_lookout`, `train_rails` (inside `train`) and `sight_sync` (inside whoever
  asks Sight first) are "inside". `FaceLife` (each man's face, run by PeopleTick outside his body's timer) was
  untimed: now `faces` (people). What's left in "else" at +25 by day, here: the timed rest ~2.0 ms (RoomLight
  0.7-1.1, the train 1.0 — a live train 100-175 m off, heard, not waste —, horses, sky, ground, lamps), untimed
  physics scripts ~2 ms (482 KitProps and 447 GlassProps each run `_physics_process` a tick, mostly an early
  return; TrackChunks, boardwalks), the process phase's untimed ~1.7 ms, the transform flush ~1.3 ms, the
  frame's tail ~1.2 ms. `--frame-parts` prints the frame cut at four marks, the scripts that run each tick by
  class, and what the untimed ones cost switched off (±0.5 ms noise a class).
- **People** at +56 by day (raw ms here): `people_body` 8.5, `senses` 5.0 (`lines_senses` 1.6 of it), the
  skeleton writes 2.9, the pool's prep 2.3 (6.5 summed on the workers), `civilian_brain` 1.4, `player` 0.7,
  the bands 0.6. 42 of 64 men ticked a tick; 24 in full near you, 5.5 at a chore, 4.8 seen.

## The steps (each a session, each its own issue; Opus medium unless said)

Savings are at Sean's, on the day +56 scene, from today's numbers (×0.65); each session measures its own before
and after on the same day, day and night at +25 and +56, and says what the player could notice.

1. **Senses shared** (`senses.gd:247-275`, `:375-380`): one list of the people a tick, not one built per look;
   a grid of where they are, so a man looks only at those within his reach; their lines batched through
   `Sight.lines` (one call a tick). Expected: senses 3.3 → ~1.0. **The player:** nothing (the same men are
   seen, by the same lines; a test holds a look's answer the same before and after).
   **Done (#1439):** `PeopleGrid`, one batch a look (WORLD|SIGHT_GLASS); raw here, before → after: day +56
   4.33/4.75 → 3.62/3.38, night +56 3.12 → 2.41, day +25 1.66 → 1.34 (−20-25%, not −70%). A look is one batch,
   not a tick's: a tick's would answer a frame late. Left: ~1/3 the rays (~4 us each in the plugin, ~230 a frame;
   a look's ~45 split across workers was slower here), ~2/3 script per man looked at (most are minded, so
   looked at). Goes with step 5 (the senses' maths on the pool, or native).
2. **Hitboxes moved only when they matter** (`human_body.gd` `_new_part`, the transform flush): a man's standing
   parts follow his pose in Jolt only while something may ask (a gun drawn within range, a ball or a ray on
   `BODY_PARTS` this tick, a hand or a cloth near): otherwise they're placed once he stops, or `Ballistics`
   places the parts of the men along a shot's line before it casts. Expected: physics 2.9 → ≤1.0 at +56,
   else −0.5. **The player:** nothing (every ball meets the pose drawn; a test fires through a walking man
   with his parts left behind and must hit where he's drawn).
   **Result (#1471, 2026-12-03):** `PartsSync` (LAYOUT "src/bodies"): standing parts parked, placed before every
   cast on BODY_PARTS near a man and as he moves (0.15 m, 0.25 rad, 30 ticks), live near a toucher or the player.
   `perf_bench --parts-ab` (parked against moved, alternating blocks in one game, ms here): the frame −1.35 and
   −0.85 by day at +56, −0.1 and −0.9 at night, −1.4 by day at +25 (the transform flush); **the step itself
   unchanged** (1.6-2.0 here at +56 either way). The parts were never most of the step today: the physics row
   at +56 by day was already 1.07-1.34 at Sean's before (the towel's fix), and stays there, under its 2.0 but
   not the 1.0 hoped. What's left grows with the men (+25: ~0.9, +56: ~1.8 here), not found: `--phys-probe`'s
   kinds read 1.3-2.8 for the same thing (too noisy to name it).
3. **A tier by sight, not distance alone** (`people_tick.gd:195-216`): a man you can't see (through a wall,
   behind you, in another building) ticks in the far band even when near; seen or heard by you, or woken
   (`HumanBody.wake`: a noise, a deed), he ticks full. Expected: people_body and brains −25-35% at +56.
   **The player:** nothing seen; a man out of sight answers a noise the next tick (`wake`), not later.
   **Result (#1482, 2026-12-03):** `PeopleTick._sight` (tuning `by_sight`, `heard_m` 6, `sight_every` 3,
   `seen_hold_s` 0.5, `sight_radius_m` 1, `shadow_max_m` 20): a calm man not woken, not near trouble, past
   `heard_m` and not seen for 0.5 s ticks far. Seen: his chest (1 m round), or his shadow from the sun or moon,
   in the camera's view, and a clear line on WORLD (glass passes) from the camera to his head or chest (the
   shadow's middle or tip), drawn on entering the view and every 3rd tick after, all in one `Sight.lines`.
   Aimed at, he's full through a wall too. `perf_bench --sight-ab` (on against off, alternating 30-frame blocks
   in one game, ms a frame here): **day +56** people 20.7 → 13.6 (people_body 7.7 → 4.9, brains 1.11 → 0.79,
   senses 4.7 → 2.6; men ticked a tick 44 → 26; 24 dropped unseen), frame −8.2; **night +56** people 19.3 →
   13.9 (body −31%, brains −28%), frame −7.2; **day +25** people 10.4 → 7.8. The sight itself 0.12-0.22.
   Not covered: a lamp's shadow (only the sun's and moon's are followed); a man heard past 6 m ticks far (his
   steps land up to 1/15 s late through a wall).
4. **Bodies at rest stop ticking** (`human_body.gd:504`: a limp or dead man ticks for good): a dead or
   knocked-out man lying still stops till touched (a hit, a hand, the ground under him gone); a man standing at
   a chore that has his hands (`civilian_brain.gd:878`) may tick in his band while his hands' work is
   unchanged. Expected: −0.5-1.5 at a fight's end, −0.3 at +56 calm. **The player:** nothing (a body moved,
   shot or dragged wakes first).
   **Result (#1486, 2026-12-03):** `HumanBody.can_rest`, `PeopleTick` rest (LAYOUT "src/people"): a man limp
   and still with every ragdoll piece asleep ticks every 30th tick with the time owed, his bones' `_process`
   off; touched (ball, push, blast, fire, hand, the floor gone: `PeopleTick.disturbed`) he ticks the next tick.
   `perf_bench --dead=10 --rest-ab --ab-blocks=16` by day, 10 shot dead and 30 s to settle (9 at rest; a
   ragdoll on the valley's ground takes 6-30 s for Jolt to sleep it), ms here: people −1.73 at +25, −1.58 at
   +56 (≈ −1.1 and −1.0 at Sean's), the frame −2.5 and −2.2; night +25 with 8 dead, people −0.97 (8 blocks).
   A spot chore holding its reaches still now slows (a reach lapses by his own ticks): the men ticking full
   for a chore went from ~3.4 a tick to 0.2 at +25 and +56; at +56 calm the frame's noise (±1 ms at 8
   blocks) hides what it saves. Found: Jolt leaves a sleeping ragdoll in the air when its floor is freed
   (now woken by `RubbleSleep.disturbed`).
5. **More of the tick on the pool** (`docs/briefs/more-cores.md`): the skeleton writes and the senses' pure maths.
   Expected: −1.5 on Sean's 16 cores (−0.5 on 4). **The player:** nothing.
   **Result (#1493, 2026-12-03): GDScript maths doesn't scale on the pool; made flat instead.** Built as planned
   first (each standing man's bones and each look left till after everyone's tick, their maths on the workers,
   the bones set and the lines cast on the main thread after): the skeleton's maths took 1.16 ms here on one thread
   and **3.2 on four**. A probe (16 jobs, 4 workers) found why: a script function called (0.2-0.8× one thread),
   another object's field read (0.2×: both by name, a shared count bumped on every worker), a static array read
   (0.3×: a copy) contend; locals, own members, constants and built-in maths scale (2-4×), a Transform3D or Basis
   made less (1.8-2×: the engine's allocator for them has a lock). Written flat (the rig as packed members, no
   call, no other object read) the maths halved on one thread (0.60) and still lost on four (0.74). The existing
   pool phase pays the same toll: `--threads-ab` at day +56, the first halves 1.94 → 1.15 ms wall on 4 workers, but
   their summed time 1.91 → 2.95. So the deferral was dropped (it reordered the tick for nothing) and the flat maths
   kept inline: `HumanBody._skel_rig_pose` (the deform rig's and shoulder helpers' poses from the 17 as set, no
   read-back) and the look's plainness inline over locals (`Senses._look`, two passes). `perf_bench --flat-ab`
   (on against off, alternating 30-frame blocks in one game; ms a frame here): **day +56** people −0.28
   (people_skeleton 1.52 → 1.31, senses −0.09), frame −0.40; **night +56** people −0.38 (skeleton −0.29, senses
   −0.09), frame −0.75; day +25 skeleton −0.16, night +25 −0.21 (the skeleton alone, 8 blocks). ≈ −0.2 at Sean's
   at +56, not −1.5. **Next:** the skeleton's maths and the look's native (`addons/saltcreek_native`, one call a
   tick for every man, wide on `pool.rs`): Rust has none of these tolls; then the prepare phase's physiology and
   pose maths the same way, or flat. **The player:** nothing (tests: the flat rig sets the bones the old one did
   within 1e-4, the look gives `_visibility`'s answers, the workers' game is the same with the men's senses on).
   **5b (#1496, 2026-12-03): the rig native.** `RigCore` (addons/saltcreek_native/src/rig.rs): each man's rig
   registered once, his tick only queues him (dt, the clavicles' drive), and PeopleTick's one call after
   everyone's tick reads the bones the rigs hang from, does the maths (Godot's Basis and Quaternion rules written
   out in f64) and sets the 12 bones on the main thread; the flat GDScript stays without the plugin. `perf_bench
   --rig-ab` (native against flat GDScript, one game each; ms a frame here): people_skeleton **day +25** 0.71 →
   0.51, **night +25** 1.21 → 0.87, **day +56** 1.50 → 0.96 (people −0.73, frame −0.66), **night +56** 1.86 → 1.25
   (people −0.56, frame −0.61); ≈ −0.35 to −0.4 at Sean's at +56. Wide on the pool (`--rig-wide-ab`, day +25)
   lost +0.18: the maths is a few µs a man in Rust, the pool's hand-off more; so one thread. What's left of
   people_skeleton is the engine's set_bone_pose and get_bone_pose, the 17's loop in GDScript (a Dictionary read
   and a Transform3D made a bone), the fingers and the culling box. **The look's plainness stays GDScript:** a few
   lines a point inside a loop of Dictionaries and lists (flat saved 0.09 ms at +56), so a native call a looking
   man would save hundredths. **Next:** the 17's loop native too (RigCore reading each part's place), then the
   prepare phase's physiology and pose maths.
   **5c (#1505, 2026-12-04): the 17 native.** Measured first (Prof in the day +25 scene, ms a frame here):
   people_skeleton 0.67 = his queue 0.39 (in Rust 0.23-0.28, the rest `_deform_drive`'s GDScript), the batch run
   0.15, the culling box 0.05, the fingers 0.03. Inside the queue: the 17 reads 0.035, the 17 `set_bone_pose`s
   0.065 (~0.5 µs a bone: the engine's, as costly from GDScript), and gdext's `try_from_instance_id` a node 0.08
   (its class check). So the loop moved as is saved nothing (`--bones-ab` 0.62 → 0.64); what saved: his nodes held
   as handles, the 17's poses kept for the run (no read-back), his pelvis handed back for the culling box (no
   `inv` worked out standing), the drive's arm names constant. `--bones-ab` (the 17 in Rust against the GDScript
   loop, the rig native both): people_skeleton **day +25** 0.60 → 0.55, **day +56** 1.21 → 1.02. `--rig-ab` (all
   native against flat GDScript, one game each): **day +25** 1.03 → 0.65, **night +25** 1.50 → 1.04, **day +56**
   1.48 → 0.89, **night +56** 2.48 → 1.73 (the workspace ran ~1.3× slower than 5b's day). The people and frame
   columns are within the noise. **The player:** nothing (the same bones within 1e-4). **Next:** the prepare
   phase's physiology and pose maths; people_skeleton's floor is the engine's bone sets.
   **5d (#1515, 2026-12-04): the prepare measured; the library men's writes flat.** Measured part by part
   first (Prof laps, day +25, one thread, ms a frame here): **people_body 2.65** = the pose's writes 1.64
   (the joints' loop 1.01, of which the engine's quaternion sets 0.40; the rig 0.28, reach 0.22),
   `_track_carry` 0.30, the stand/walk checks 0.25, `PartsSync` 0.18, signs 0.10, the rest under 0.05 each;
   **the prepare 1.11** = the pose's maths 1.01 (the library clip's `now` 0.36: choosing 0.07, sampling
   0.12, arm swing 0.11; the joints' loop 0.43), favouring 0.02, **physiology 0.07** (nothing to move). The
   men by day are on their library clips: about 13 a frame write ~200 joints. **Kept:** `_pose_writes_lib`
   (`HumanBody.flat_pose`), a man wholly on his clip has his joints set without asking each what can't
   apply (the clips' and wound's lists, a slerp at full weight). `--pose-ab` people_body: **day +25** 2.27 →
   2.02, **night +25** 3.04 → 3.05 (the bar room's men sit on played clips: not this path), **day +56**
   3.88 → 3.33, **night +56** 5.01 → 4.56 (16 blocks). **Tried and dropped:** the maths' joints the same
   way (−0.02, noise) and the clip sampled straight into his frame (no gain; on the pool worse). **Not
   native:** the sets are the floor from Rust too (5c), and the rest is a few µs a man spread over the
   pose's dictionaries (its offsets, flinches, wounds, tracks): porting them is a rewrite of the pose, not
   one call. **The player:** nothing (the same sets within 1e-5). **Next:** step 6 (art's).
6. **Props that wait** (art's and the prop lab's files: their session; Sonnet): 929 kit and glass props run a
   tick each to find nothing to do; each waits for its event (a blast near, a member under it broken, fire, a
   hand) instead. A cloth on a rail sleeps (`ClothProp._carry_pins` moves its pins every tick even when the rail
   is still, so Jolt can't let it sleep; `hang_over`'s first second without collisions is the stopgap).
   Expected: else −1.0. **The player:** nothing. **Done (#1535):** every KitProp may rest (`rest_all`; before,
   only the street's `rests`), hung ones too, and GlassProp rests the same way (one shared poll a class gives
   each its quarter-second look). Ticking after: 1-3 of ~650 kit props, 29 of ~450 glass (hook-hung lamps
   swing, loose ones roll). `perf_bench --props-ab` (+25, alternating blocks of 30 frames in one game, ms a
   frame here): day 22.17 → 20.06 (−2.1), night 25.25 → 25.01 (−0.24) and 23.72 → 22.86 (−0.86) in a second
   game; about −0.6 to −1.4 at Sean's. A cloth's pins are moved only when what holds them has (`_carry_pins`), so on a still rail Jolt may let it sleep (not measured alone). Test `tests/test_props_wait.gd`.
7. **The hard case: 60 in one room** (the Railroad Saloon, its README records 55 standing men at 9-10 ms): a
   bench scene `--scene=rr_crowd` with 60 in the room, measured after 1-4; a crowd all "near" is where a tier
   by sight (3) and the grid (1) earn least. Fix what it shows. **The player:** nothing.
   **Measured (#1538, 2026-12-04):** `perf_bench --world=valley --scene=rr_crowd` puts the Silver Spike on its pad
   (off its lot in the game, #1298) and 60 civilians in it, 45 in the dance hall and 15 below, you inside the
   upstairs back door (`--townsfolk=N` for another count). With steps 4, 5, 5b-5d and 6 merged in from their open
   PRs (#1492, #1497, #1504, #1516, #1534, #1537), at Sean's: **people 23.3, physics 1.83, structures 0.71, else 9.7**
   (the frame 54.7 ms here, p99 93, max 103). On main alone (1-3): people 29.0, physics 2.06, else 11.7, 67.7 ms here.
   50.8 of 60 tick full (9 below, unseen, go far; the band is heard). Laps, ms here: `people_body` 13.4 (the joints'
   sets 5.3: ~930 a frame, ~5.6 µs each with what they move; `_place_rig` 1.7; `_track_carry` 1.8; `PartsSync`
   0.7), the prepare 3.4 (9.8 summed on the workers), senses 5.5, skeleton 3.0, **player 2.8** (`move_and_slide`
   2.0 standing still upstairs: 98 member boxes within 1.5 m; the same with one man in the room), brains 2.3,
   faces 2.2, bands 1.4. Else: FaceLife off saves 6.9 here, most of it the heads its gaze turns (real motion).
   **Fixed:** `Physiology.quick_checks`: `leg_ok`/`muscle_strength` of an unhurt man answer without building
   names or a list (they were asked by every standing man's tick and his brain). `--checks-ab`, 16 blocks a way
   in one game: `people_body` 10.69 → 10.29 (−0.4 here, ≈ −0.26 at Sean's); people and the frame within the room's
   noise. Test `test_anatomy`'s `test_quick_checks_answer_as_before`. **It doesn't fit:** ~0.35 ms a full man at
   Sean's, so 60 seen men are ~5× people's 4.0. What's left is a man's tick itself, all seen: the joints' sets and
   what they move (step 5d's floor), the prepare, the senses. **Left:** the player's slide over a building's dense
   members (~1.3 at Sean's indoors upstairs, every scene); a cap on how many men tick full near you (a design call:
   ask Sean); FaceLife's cost outside its timer.
8. **Saloon B's fight with the room's ten** (C2's baseline, `results/2026-12-01_saloon_b_c2/`): C2's measure
   again after 1-4 (`--wallclock`, `--jobs=1`), its long frames and people's share against the baseline.
   **Measured and fixed (#1542, 2026-12-04;** `results/2026-12-04_saloon_b_step8/`**):** the 12 fights (seeds 1-4,
   three styles) on C2's commit and on main with step 7's #1543 (steps 4-7) merged in, alternating fight by fight. Ms here
   / at Sean's, C2 → steps 1-7: people (the lab's list) 9.10 → 8.22 / 5.92 → 5.34, physics 1.80 → 1.34, structures 1.42
   → 0.92, the frame 21.0 → 18.5 (p95 32.2 → 27.9), the worst frame of a fight 65.5 → 52.0 (median), the first-shot
   hitch 40.5 → 31.7, frames over 28 ms here 235 → 119 a fight, over 43 ms 15.2 → 11.6 (fights with none 0 → 2 of 12).
   The fight's men are near or in trouble, so the tier by sight and the rest earn little here; the long frames were
   spikes. **The biggest: Sight's tree.** `SightWorld` rebuilt its tree over the valley's ~122,000 prims on the spot
   once 256 sat beside it: 38-64 ms here, ~6 a fight, charged to whoever asked next (`sight_sync`, the senses, the
   tier's sight, the gang's cover); and the rebuild sized its list exactly, so the next body taken copied it all (12
   ms). **Fixed:** the tree is built on a thread of its own from the prims' boxes; the old tree and what's beside it
   answer till it's in (the same answers); on the spot under `--deterministic` or when a quarter is dead; the list
   keeps room. `perf_bench --scene=night --sight-tree-ab` (300 of saloon B's members moved 1 mm a block, 10 blocks a
   way in one game): the block's worst frame **76.4 → 19.9 ms** here, its frame 13.2 → 10.5. The fights again with it
   (run after, the machine ~25% faster by the calm second): over 43 ms here 0.8 a fight, **6 of 12 with none**; the
   long frames left are the gang's brains (`outlaw_brain`, 10-113 ms single frames). Test `test_sight_world`'s
   `test_a_tree_built_on_its_thread_agrees_while_building_and_after`. **The player:** nothing (the same lines seen).

9. **The gang's brain spikes in saloon B's fight** (#1554). **Measured and fixed (2026-12-06;**
   `results/2026-12-06_saloon_b_step9/`**):** Prof laps (renamed wrappers, not lambdas) round the brain's ways, Cover's
   pieces and Waypoints' routes named 23 of the gang's 32 long frames `_step_search`: each man's cover search step
   is bounded to 4 ms, but the three began together and each spent his own 4 in one frame (8-12.5 ms here).
   **Fixed:** `Cover.Search.step_shared`, every search under way shares STEP_MS / STEP_ASKS a tick (a round ends when
   the physics frame turns or a search steps twice; one piece a man a tick at least). A/B in the lab, the 12 fights
   alternating on and off fight by fight: fights with no frame over 43 ms here **8 of 12 against 4**, frames over 28
   ms 8.0 a fight against 30.2, the gang's brains' worst frame 9.7 against 12.5 (median). **The player:** a man's run
   for cover starts a few ticks later when the three start at once. Test `test_places`'
   `test_searches_under_way_share_one_budget_a_tick`. **Left:** the town's way-finding asked whole in one tick: a
   climb's `routes_from` (14-22 ms), townsfolk fleeing by `fire_route`'s `route_to_point` (10-12 ms, most fights),
   the hunt's `route_to_point` (18); `people_prep` 69-104 ms once in two fights (not found); the gate needs 9 of 12.
10. **The town's way-finding spread over ticks** (#1604). **Measured and fixed (2026-12-07;**
   `results/2026-12-07_saloon_b_step10/`**):** the ways asked whole in one tick: the townsfolk's walk back to their
   places (`_route_home`, 34-35 ms) and their run from the shots (`Reaction._go`, 4-24), the climb's `routes_from`
   (14-22), the hunt's `route_to_point` (18). **Fixed:** `Waypoints.WayAsk` (`route`/`route_to_point` a straight walk a
   step, the same questions in the same order; `step_shared` 2 ms a tick shared by every ask), stepped by those
   callers; the climb search's ways a stage of its own (`no_up` when it ends). A/B in the lab, alternating fight by
   fight: fights with no frame over 43 ms here **10 of 12 against 8** (the gate, 9 of 12, met), frames over 28 ms 3.9
   a fight against 6.0, the gang's brains' worst frame 9.3 against 15.6 (median). **The player:** a man may stand a
   tick or two before he runs or walks back; the same ways. Tests `test_places`' `test_a_stepped_way_is_the_whole_way`,
   `test_outlaw_climb`'s stepped two. **Left:** `civilian_brain` 41 ms once (a way not spread: chores, MannersAct, the
   fire's `way_out`), `people_body` 41 ms once (not found), `ballistics` in 7 of the frames over 28 ms.

11. **A nightly leg that holds saloon B's fight** (#1667). **Done (2026-12-07):** nightly.yml's `saloon_b` job runs the
   12 fights (`--wallclock`, `--jobs=1`, ~20 min on a runner, its own concurrency group) and
   `experiments/gunfight_lab/gate.py`: red under 9 of 12 fights with no frame over 43 ms x the machine's scale (the
   fights' median `people_calm_ms` / 3.85, `gate.json`; 28 ms at Sean's). **Judged on the game's part of a frame**
   (`perf.worst[].parts`: our ticks, the engine's step, its idle work): the first runner (EPYC 7763, scale 1.05) had
   70-88 ms frames whose heaviest timer was 2-5 ms, the machine stalling. Five runs of one build (main 0256af90), fights
   passing by the game's part (by the whole frame): the workspace, a slower box today (scale 1.79, 1.63): **8 (5), 10
   (8)**; GitHub (Xeon 6975P, 0.85, 0.94): **10 (9), 10 (10)**; the first runner 5 by the frame (its parts unlogged). A run moves ~3 fights.
   **Every run:** hold s2's `outlaw_brain` 59-220 ms (#1672; gone by 2026-12-17, #1796's spread rescue ways: ≤ 11 ms as the workspace's in hold s2, push s4, hold s1, cover s3, two runs each). Not seen over the gate: step 10's `civilian_brain` way,
   its `people_body`. By hand on a branch: dispatch with `legs=saloon_b`.

12. **The cap: at most ~12 men in full near you** (#1670; Sean's call A, #1668). **Done (2026-12-07):**
   `PeopleTick._cap` (`full_cap` 12, `cap_margin_m` 2 in config/people_tick.tres; 0 is off): of the men who'd
   tick full, those who can't slow (down, fighting, fleeing, on a clip) and the woken always do and count first;
   the rest are ranked (your sights on him; near trouble or hurt; in view or seen within `seen_hold_s`, nearest
   first; the rest by distance; full last tick ranks 2 m nearer) and past 12 drop to the middle band (every 2nd
   tick, with the time between), never to unseen. Under 12 nothing changes. `perf_bench --cap-ab`, 10 blocks a way
   in one game (ms here; ×0.63 at Sean's by the bench's budget line): **rr_crowd: people 29.6 → 22.5 (at Sean's
   18.7 → 14.2), the frame 45.8 → 37.4, p99 72.3 → 62.7, max 76.1 → 70.0**; 58.9 → 37.9 men ticked a tick, 42.7
   capped (full: 8.2 near you, 3.4 at a chore, the woken). Night +56: people 17.5 → 17.0, frame 33.5 → 33.0, p99
   52.0 → 57.9, max 71.4 → 60.4 (4 capped: noise). Saloon B's fight, 3 fights a way (`run.py --cap=off`, seed 1):
   the cap bites 0.35-0.65 men a frame (the onlookers and the band past 12); people 9.0-9.3 against 10.2-12.8 ms,
   2 of 3 under the gate each way (over: one frame of `senses` 45 + `people_body` 27 with the prepare's wall 6.8
   against its sum 1.6, a stall, with it; `outlaw_brain` 134, #1672, without). **Still doesn't fit:** 12 full and
   43 at every 2nd tick is ~33 men's ticks a tick. **The next cut** (Sean's call, #1687): the capped men past the nearest
   in view down a further band (every 4th, the far band's) or a smaller cap; or a full man's tick itself (the
   joints' sets, the prepare, the senses). Test `test_people_tick`'s `test_the_cap_keeps_twelve_full_the_aimed_and_the_hurt_among_them`.
13. **Past the cap, the men you'd notice least every 4th tick, staggered** (#1694; Sean's call A, #1687, and his
   stagger). **Done (2026-12-07):** in `PeopleTick._cap`, of the men past `full_cap`, the first `cap_middle` (12, new
   dial) of those in view, seen, aimed at, hurt or near trouble (nearest first; a man at every 2nd last tick ranks
   `cap_margin_m` nearer) stay every 2nd; the rest, and everyone out of view, every 4th with four ticks' time. Every
   capped man, and every man at every 4th (far, out of sight), gets a frame of his own (`HumanBody.tick_phase`: the
   frame of the two or four with the fewest men due, kept while he stays). Switches `cap_far_on`, `cap_stagger`;
   `perf_bench --cap-far-ab [--no-stagger]`, 10 blocks a way in one game, ms here, every 2nd → every 4th: **rr_crowd:
   people 21.1 → 18.6 (at Sean's ~13.3 → 11.7), the frame 36.6 → 33.7, p99 52.8 → 52.4, max 54.1 → 62.6** (one
   frame); 37.9 → 30.3 men ticked a tick (12 full, 12.0 every 2nd, 30.7 every 4th). **The stagger**, people ms
   and men ticked on each of the four frames: staggered 19.4/18.1/17.9/19.0, 30.1/30.0/30.2/30.7; on their index
   20.6/16.7/17.7/19.9, 34.1/27.9/29.0/31.0 (the 9 men out of sight all fell on one frame). Night +56: 2.3 men go
   to every 4th, people 14.1 → 14.9 (noise). Saloon B's fight, 3 a way (`run.py --cap=every2` for step 12's): 3 of
   3 under the gate (worst 35.7, 24.3, 22.5 ms as the workspace's) against 1 of 3 (34.7, 51.2, 46.5). **Still
   doesn't fit:** the Silver Spike's 60 ~11.7 ms people at Sean's against 4.0, 7.7 over; next C, a full man's tick
   made cheaper. Test `test_past_the_cap_the_nearest_in_view_tick_every_2nd_the_rest_every_4th_staggered`.
14. **A full man's tick made cheaper** (#1700; Sean's C, #1687). **Measured (2026-12-08):** laps on rr_crowd (ms
   here, 30.5 men ticked a tick, 29 wholly on library clips): `people_body` 4.6 = the joint writes 1.8 (465 sets, ~0.6
   µs each; the rest the script round them), the rig and hands 1.0 (`_place_rig` 0.6), `_track_carry` 0.6, PartsSync
   0.3; the prepare 1.4 wall / 4.0 summed (a man: the library clip's sample ~17 µs, the per-joint maths ~30); senses
   2.2, player 2.0, skeleton 1.1, bands 1.0. No big waste: a man's tick is spread thin over script. **Cut (exact):**
   `HumanBody.lean_pose`, the pose maths keeps each joint's flinch entry and changes it in place, a flinch at rest left
   alone (it made a list and wrote it back, every joint every tick); `quiet_fingers`, the 30 drawn fingers a skinned
   hand hides aren't told of his moves (`quiet_hidden_fingers`; shown when one flies). `perf_bench --lean-pose-ab`,
   `--quiet-fingers-ab` (16 blocks a way, now on-off-off-on: the crowd drifts), on → off, ms here: **rr_crowd**
   lean_pose people 15.53/15.50, the prepare 1.42/1.52 (summed 3.59/3.90), frame 27.6/27.1, p99 47.3/45.1, max
   65.8/54.4; quiet_fingers people 15.48/15.25, frame 27.3/26.6, p99 46.5/42.3, max 68.4/53.3 (both within the room's
   noise; the renderer's side of the fingers isn't in a headless bench). **Night +56** (on, off in pairs): lean_pose
   people 12.03/12.34, frame 23.2/23.6, p99 36.0/37.7, max 44.1/54.4; quiet_fingers people 13.01/13.40, frame
   25.0/25.7, p99 38.1/40.8, max 49.6/42.4. **Saloon B's fight**, 3 a way alternating (`run.py --tick=off`): 1 of 3
   under the gate each way (worst 44.4, 44.4, 23.3 as the workspace's against 36.8, 44.3, 46.3; calm people 4.75
   against 4.83 ms). Dropped: the rig and the blocker set only when changed (no difference). Test `test_people_tick`'s
   `test_a_cheaper_tick_is_the_same_man`, `test_hidden_fingers_are_quiet_till_one_flies`. **Still doesn't fit:** the
   Silver Spike's 60 ~10.6 ms people at Sean's (6.6 over), night +56 ~8.5. The choices (native pose, native senses, a
   smaller cap, a crowd budget): #1712.
15. **A man's pose native** (#1714; Sean's A on #1712, Rust OK'd on #1700). **Done (2026-12-08):** for a man wholly
   on his library clip, `PoseCore` (pose.rs) does his clip's frame (sample, arm swing, crossing, clavicles), the
   per-joint loop (goals, blends, flinch springs, breath) and the 17 sets, Godot's f32 quaternion rules written out;
   his choices stay script on the workers (`LibraryMotion.plan`), the maths in one call after them
   (`HumanBody.pose_batch_run`), his sets in his tick. `perf_bench --native-pose-ab` (16 blocks a way, on-off-off-on;
   on → off, ms a frame here): **rr_crowd** people 13.98/15.42, frame 24.27/26.16, p99 37.9/41.9, max 50.7/50.6; the
   prepare 0.93/1.51 wall, 2.15/3.81 summed; people_body 4.09/4.60; the native call 0.11. **Night +56** people
   11.24/11.81, frame 21.17/21.75, p99 34.5/35.8, max 51.8/40.0 (one frame). A man in place (rr_crowd, 30.5 a tick):
   his prepare ~125 → ~70 µs summed, his writes −17, the native +3.5: ~−50 µs. **Saloon B's fight** (`run.py
   --pose=off`, a style at a time alternating): 3 of 3 under the gate each way; worst game frames as the workspace's
   on 37.2, 25.5, 29.2 / off 28.6, 39.5, 34.0 (the fights end differently under `--wallclock`); calm people 4.82
   against 5.01 ms. Test `test_the_native_pose_is_the_scripts`: pose now, flinches, joints, frame, shares, bones,
   parts' places and senses 0.0 apart (exact). **Still doesn't fit:** the Silver Spike's 60 ~9.7 ms people at
   Sean's (5.7 over), night +56 ~8.1. **Next:** the senses native (B on #1712).
16. **A man's look native** (#1717; B on #1712). **Done (2026-12-08), small:** laps in `Senses` first (rr_crowd, ms a
   frame here; ~25 senses ticks and ~3.3 looks a frame, so a look ~800 µs): senses 2.6-2.7 = the engine's rays 0.6 (the
   look's lines 0.32-0.41, SightLight's sky and lamp lines 0.27-0.29), node reads 0.6 (PeopleGrid's gather 0.19-0.26,
   each man's points, pace and stance in `shown` ~0.40), `range_of`'s cache lookups ~0.28, the look's script maths
   ~0.75 (the candidate loop 0.30: node checks; each point's plainness 0.30-0.38; `_lines_for`'s picks 0.12-0.14),
   awareness 0.09-0.12, forget 0.05. So only ~0.45 was maths over arrays. `LookCore` (look.rs) does it: the plainness,
   the lines' picks, their answers taken and the last touches, one look a call on the main thread, Godot's f32 vector
   and f64 float rules written out; his choices, `known`, the lines and the glare stay script (`Senses._look_native`).
   With laps: the look's tail per look ~275 → ~230 µs (the native call 16, the rest his entries, the lines and
   awareness). `perf_bench --native-look-ab` (16 blocks a way, on-off-off-on; on → off, ms a frame here):
   **rr_crowd** senses 2.50/2.60, people 12.89/12.90, frame 29.4/29.1, p99 47.9/51.7, max 55.2/57.0; **night +56**
   senses 3.72/3.69 (noise), people 29.6/28.4, frame 54.0/51.9 (the workspace ran ~2.5× slower than step 15's).
   **Saloon B's fight** (`run.py --look=off`, a style at a time): 2 of 3 under the gate each way; worst game frames as the
   workspace's on 36.3, 28.3, 48.1 (the gang's brain, 72 ms) / off 52.0 (people_body), 35.2, 24.0; calm people 6.06-7.12
   against 6.04-7.23. Tests `test_senses::test_the_native_look_is_the_scripts` (you, a wall, a pane, off to the side,
   behind, out of reach; five looks, his pace changing) and `test_people_tick::test_the_native_look_is_the_scripts`
   (six wounded men 1.5 s): every answer, awareness, seen and count 0.0 apart. **Not native:** the candidate loop,
   `shown` and `range_of` are node and Dictionary reads (5c: gdext's node reads cost as much); the rays are the engine's.
   **Still doesn't fit:** the Silver Spike's 60 ~9.6 ms people at Sean's (5.6 over), night +56 ~8.1: C or D (#1712).
17. **The smaller cap** (#1735; Sean's C on #1731). **Done (2026-12-08), smaller than estimated:** `full_cap` 12 → 6,
   `cap_middle` 12 → 6 (PeopleTickTuning). The man in your sights is now marked aimed whatever his band (he was only
   when the band would have slowed him, so at 6 the cap dropped him to every 2nd when he wasn't among the nearest 6).
   `perf_bench --cap-size-ab=12` (16 blocks a way, on-off-off-on, 6/6 against 12/12, ms a frame here): **rr_crowd**
   people 14.59/16.13, frame 28.0/29.8, p99 47.0/48.3, max 54.6/57.3; men ticked a tick 22.6/27.8 (full near you
   2.1/7.1). **Night +56** people 14.35/16.40, frame 30.1/32.9, p99 43.8/53.8, max 57.1/66.3; 23.1/26.6 ticked. At
   Sean's (×0.63) about −1.0 ms people on the Silver Spike and −1.3 at night +56, against #1712's −2.5 to −3: the cap
   takes ~5 men's ticks a tick, not ~9 (those it drops go to every 2nd or 4th, still ticking). **Saloon B's fight**
   (`run.py --cap=12`, a style at a time, two rounds, the second in the other order): 6/6 2 of 6 under the gate (worst game
   frames as the workspace's 43.6, 47.0, 60.5; 35.7, 70.9, 34.3), 12/12 5 of 6 (35.7, 41.6, 28.0; 33.3, 57.4, 35.8). The
   frames over are single spikes (ballistics 26, the gang's brain 57, people_body 28 and 91 in one frame each); the cap
   changes a handful of men there, and the calm second is the same each way (5.0-7.2 ms). Not judged noise from 6: the
   nightly's `saloon_b` leg will say. Tests `test_people_tick`'s `test_the_cap_keeps_six_full_the_aimed_and_the_hurt_among_them`
   and the band past it (at a pinned cap of 12). **Still doesn't fit:** the Silver Spike's 60 ~8.6 ms people at Sean's
   (4.6 over), night +56 ~6.8. **Next (Sean's order, #1731):** the people's work across more cores (step 18); a crowd
   budget (D) only if that fails, and then ask him.

18. **The people's work across more cores** (#1762; Sean's order on #1731). **Measured (2026-12-09): the pool can't
   take what's left; a small exact cut.** Laps on rr_crowd (ms a frame here, 24.4 men ticked a tick): the main
   thread's people = the men's ticks 9.1 (people_body 4.3: the pose's sets and rig 2.7, `_track_carry` 0.65, PartsSync
   0.34; their tickers 4.0: senses 2.0, civilian brain 1.05, face 0.7), the player 2.3, the bands 1.3, the prepare's
   wall 0.9-1.1, the skeleton's batch and the native pose ~0.2. **The only wait is the prepare**, and its script
   barely scales: 1.25-1.28 on one thread, 1.09 wall on four (summed 2.4, step 5's toll). One thread it is physiology
   0.14, the pose's script choices ~0.55 (`LibraryMotion.plan` 0.28) and packing each native man's job 0.54, of which
   **his leans 0.31**: 5 Dictionary gets for each of 17 joints, when ~22 of 26 men lean one joint (the head); the same
   4×17 again on the main thread in his writes (`_pose_lean_now`). Everything else touches nodes or the engine (the
   sets, global transforms, rays, the brain's reads), which the workers can't; the maths over arrays left on the
   main thread (PoseCore 0.1, LookCore ~0.05, RigCore ~0.1) is too small to win on the pool (5b: the hand-off costs
   more). **Cut (exact):** `HumanBody.sparse_leans`, the leans summed from the keys the lists have (`_leans_packed`,
   bit for bit the joint-by-joint sums). `perf_bench --sparse-leans-ab` (16 blocks a way, on-off-off-on; on → off):
   **rr_crowd** people 13.27/13.28, frame 25.56/25.53, p99 43.3/40.1, max 50.4/51.4; people_body 3.69/3.84, the
   prepare 0.84/0.90 wall, 1.85/2.01 summed. **Night +56** people 11.67/11.30, frame 24.0/23.1, p99 36.4/34.6, max
   66.9/39.9 (one frame; noise: people_body 3.94/3.90, the prepare 0.82/0.82). **The pool itself**, `--threads-ab`
   (16 blocks): **rr_crowd** people 14.78 on / 14.46 off, frame 28.4/27.7, p99 44.3/47.5, max 53.3/51.4 (the prepare
   0.85 wall on against 0.93 off: −0.08, while the main thread's script after it runs slower, people_body +0.07,
   senses +0.07); **night +56** people 12.19/11.70, frame 24.8/24.0, p99 41.1/37.9, max 66.4/45.3. **Saloon B's
   fight** (`run.py --leans=off`, `--threads=off`, a style at a time, two rounds, the second in the other order, gate.py
   each): as it is 5 of 6 under the gate (worst game frames as the workspace's 33.1, 42.0, 41.6; 41.3, 43.8 over,
   35.3), leans off 6 of 6 (29.2, 39.5, 35.6; 31.7, 35.0, 37.9), threads off 2 of 6 (52.1, 45.8, 29.7; 57.2, 59.7,
   33.5: the fight's spikes, the hurt men's script prepare, are what the pool helps). So the pool stays on (calm it
   costs ~0.3-0.5 here, in the fight it holds the spikes; on Sean's 16 cores unmeasured). Test `test_people_tick`'s
   `test_the_sparse_leans_are_the_full_sums`. **Still doesn't fit:** the Silver Spike's 60 ~8.5 ms people at Sean's,
   night +56 ~6.8: more cores can't reach 4.0 while a man's tick is node and engine work on the main thread. D (a
   crowd budget) to Sean: #1773.

19. **The whole frame in a crowd** (#1781; Sean's D-else-F on #1773). **Measured (2026-12-09): neither fits on the main-thread
   renderer; F's caps proposed at the render thread's numbers, for Sean (#1783).** `perf_bench --heads-ab=K,...`: in one game,
   balanced blocks with K of the scene's added men out of the tree (as the roster's `_gone`/`_bring`), the frame, p99, max, the
   people, render CPU and draws at each count (run against run the workspace drifted 1.4×: the player standing still 2.07 vs
   2.37 ms; the probe 748 vs 1,120 us). Render CPU on a GPU pod (RTX 2000 Ada, EPYC 9354, probe scale 0.766; $0.10): the drawn
   valley doesn't fit the workspace's 15 GB under lavapipe (killed twice on load). **The Silver Spike** (headless sim, a game at
   ~1.4× the reference, ×0.88; the first game at the reference cross-checks at 40: 13.9/14.0), at Sean's: sim 9.2 empty, 10.8
   at 10, 11.8 at 20, 12.8 at 30, 14.0 at 40, 16.4 at 60; render CPU 6.9-7.5 from 20 to 60 (draws 8,700-9,500, ~flat); **the
   whole frame 15.8 empty, 20.0 at 30, 21.2 at 40, 23.4 at 60**. **Night +56** (the extras on Main Street): sim 11.8 at +0,
   13.3 +14, 15.0 +28, 17.5 +42, 18.0 +56; render CPU 4.4-5.0 (draws 6,100-6,700); **the whole frame 16.2 at +0, 23.0 at
   +56**. Headless runs alone (×0.63; p99/max here): rr_crowd 60 26.1 ms (p99 43.3, max 47.6), night +56 21.8 (38.0, 89.8).
   **Saloon B's fight** (headless, seeds 1-2, the gate): 4 of 6 under; the two over ran with the machine ~50% slow (their calm
   second 5.3 ms against 3.2-3.8) with single spikes (blood 89 ms, the prepare's summed 174); frame means 13.7-18.0 here, p95
   20-27. Its render CPU not taken. So **D is out** (nothing is left for the people) and **F can't fit by heads** with the
   renderer as the game has it: the empty saloon and the town's own 28 at night are over 14. With the renderer on its own
   thread (more-cores step 7; +1.6 ms here of queue cost headless, render off the main thread) the Silver Spike fits at ~30
   (~13.8) and the night at ~+11 (~14.0). In: `FrameBudget.room_caps` {railroad_saloon: 30} and `town_cap` 39, PROPOSED;
   `tests/test_crowd_frame.gd` holds the book to them (today saloon B holds 9 at most, the hotel 5); rr_crowd fills the room to
   the cap unless `--townsfolk=60`. **Next:** Sean's F3 in the Silver Spike with the render thread off and on (#1711, #1783);
   E (a man's tick native) after the slice, #1784.

20. **Saloon B at night, 12 more (#2145): out of sight costs less.** Same bench, main and this in turn, best of three windows at
   Sean's: people 4.62-5.17 -> 3.81-3.97, "else" 5.93-6.71 -> 3.07-3.36; with the brawl 4.96-5.11 -> 3.93-4.31, 5.75-6.20 -> 3.48-3.64. `idle_every` 8, `can_slow_unseen`
   (LAYOUT "src/people"); held by `perf_bench --gate` (GitHub's runner: people 3.13-3.15, "else" 2.16-2.43). "Else" stays over 1.0; since #2159 the engine's share is its own row, and most of "else" is ours.

**Done** when day and night at +56 and the Railroad Saloon's 60 fit people 4.0, physics 2.0, else 1.0 at Sean's,
and saloon B's fight has no frame over 28 ms at Sean's in 9 fights of 12; a nightly bench leg holds it there
(the review's finding 7).
