# Gameplay lane: current state

Branch `claude/gameplay-…`. Everything that isn't art, characters or props. Replace your lines at the end of a
session; no history (`docs/status/`, the PR). Keep under 10 KB (a test fails the build over 12).

## The slice's missions (LAYOUT "src/missions", "src/moments")
- **The Missions table** (#1329; `config/missions.json`, `Missions`): each act's facts in and out, asked at a plain
  start, each dawn and after a load (`--missions`; tests `Missions.forced`); a `chain` act's `near` place starts it again
  as you come back (#1621: the hideout). Played whole (#1390): `test_slice_whole*.gd`. Open: `Missions.now` says
  `evening` on the camp's day till you meet Joe.
- **No Law** steps 1-5 done (`ValleyFolk`, `PlayerSeat`, `CardGame`, `NoLawMurder`, `SheriffDies`, `Funeral`).
  Cody isn't the red shirt (Kett); the stranger shot the sheriff (#905). **The carry (#1057):** Cody's ball through
  Earl's collarbone; `PlayerCarry`, `PlayerKnock`, `NoLawCarry`. Day 2's way in (#1525): E at a door is the man's only
  under the crosshair; the doctor leads at your pace. Open: Earl laid on the floor, not "on the table"; carry.street,
  morning.coat and the undertaker's lines unwired; the bridge's `walk` can't route into a building's rooms.
  **The night answers you (#1284):** G warns Earl, E gets you up, a thrown glass, sat still. Open: no chair to throw.
  **The night after (#1527, #1528):** `NoLawMurder.night_over` at dawn or a sleep lets the table and its men go.
- **The scripts' lines (#1060):** the OK'd scripts' words, callbacks gated on facts. Left: `docs/scripts/CHANGES.md`
  (scenes not built; parts 8-9 wait on Script OK, #1385).
  Traps: `sheriff.care` test `begins_with("left")`; `nolaw.carried_earl` is "yes"/"no".
- **No Justice: steps 1-4 done** (#843's plan; LAYOUT "src/missions"; `-- --world=valley --mission=<m>`, bridge
  `moment <m> set_up=1`): camp, hideout, cabin (arrest / revenge / murder; facts `nojustice.*`); Joe is `CompanionBrain`.
  Played whole (#979, `test_no_justice_whole.gd`). Joe turns only on balls fired at him (#1524). The hideout's retry keeps the world as you came in (#1530,
  `GameReset.keep_for_retry`). Open: the hideout fight's hard (C8); Joe has no scripted word at the jail.
- **Townsfolk** (#850; `docs/briefs/townsfolk.md`): steps 2-10 done; step 11's gate (#1162) Sean plays (#1208). Open:
  react.fight*, body_child, kett.meal untriggered; nobody carries the body.
- **The slice's cues** (#1630, `Cues`, `config/cues.json`, PROPOSED): five, once a game (LAYOUT src/player). Unjudged.
- **The law's verbs** (#1433, `TownLaw`, done): lines PROPOSED; unjudged on screen; no townsman starts a fight in the
  game yet. Next: Sean's call.
- **The manners list** (#1274; `config/manners.json`, `TownManners`, `MannersAct`; LAYOUT "src/people"): each sensed,
  answered by temper or regard (`rude` capped at wary), saved. Open: mud dormant in saloon B; row 10 not built.
  Played blind (#1499): misfit answers #1677. Seat refusals named (`PlayerSeat.why_not`, #1678); bridge
  `cards accuse [MAN]`. The next evening (#1679, done): the
  hole told across the room; cold/afraid shown again each day and every `again_s` (TownRegard). Bench `ans_trace`.
- **The social lab** (#1423; `experiments/social_lab/` README): the town's minds on tokens, no scene; `run.py`, `--proposed`.
- **The town's cards** (#1434, #1508): docs/story/people.json, 60 people with `ties`, checked against
  `docs/story/CANON.md`. Waits on Sean's Person OK (#1438).
- **Lines with the face and body** (#1316, LineGesture): mission lines untagged; recorded gestures wait on Sean (#1333).
- **The real card game** (#1294, #1483 `TableCheat`; LAYOUT CardGame): unjudged on a real screen. Open: no tells read;
  nobody draws over a hand.
- **A hole you shot in the saloon** (#1495, `ShotHoles`): told the next evening. Open: only saloon B's room.
- **The drink** (#1292, PlayerDrink): unjudged; only the valley's bar serves. Read its kept refs loose (`_alive`, #1532).
- **The town drunk** (#1312, `TownDrunk`, `config/drunk_notes.json`): Script OK #1150. Open: no privy in the valley.
- **Combat** (C1-C9): C1-C4 done (faults #1459); Sean's card waits (#1460). Bridge `gf_play saloon_b seed=N` with
  `--game-args=--world=valley`. Traps: `--jobs=3`; frames need `--wallclock`; llvmpipe crashes drawing saloon B.
- **Sixty people** (#1323, `docs/briefs/sixty-people.md`; steps 1-19 done): the nightly's `saloon_b` leg holds the fight
  (`gate.py`). A/Bs in perf_bench (`--heads-ab=K,..`, `--cap-size-ab=N`, `--threads-ab`, ...) and the lab. Step 19:
  the frame doesn't fit 14 at Sean's even empty on the main-thread renderer (render CPU ~7 in the Silver Spike); caps
  `FrameBudget.room_caps`/`town_cap` PROPOSED at the render thread's numbers, waiting on #1783; E after the slice
  (#1784). Traps: the workspace drifts 1.4× game to game (A/B in one game); the drawn valley won't load under lavapipe
  here: render CPU on the GPU pod (`gpu_render.py run`); rr_crowd's crowd leaves over time.

## Systems the slice leans on
- **Stairs** (#1733, `test_stairs_walk.gd`): the ramp clears the nosings; `_step_up` for steps only; `_stoop` under
  low beams. Boxed-in stairs (stage steps at the gallery rail, the hotel's back stair, roof/tie over two heads): #1752.
- **Ride there** (#1120, `RideThere`): bridge `ride [PLACE]`. Who follows you rides with you, or it waits for him (#1530).
- **Saving by sleeping** (#1154; `docs/briefs/saving.md`, LAYOUT "src/save"): `SaveGame`;
  E at a bed (group `beds`: spec `use: sleep` points) sleeps to 06:00 and saves (`PlayerSleep`); `ContinueCard` at a
  plain start; `load_slot` reloads with it. A hurt man indoors stays hurt (`ValleyFolk.kept`, run on by the clock;
  can't stand: laid up; dead in there: `died_indoors`). A kit prop's contents are kept (`contents`: level, let go;
  a barrel knocked over whole loads shut, #1315). Open: the doctor doesn't tend a laid-up man; Harlan's bed (#1126).
- **The valley** (#467, `config/valley.json`, `tools/valley/`; LAYOUT "src/world/town_layout.gd"): a plain start is
  the valley (`Settings.world_for`, #1098); script runs and the bridge keep the town.
  No Law's night is in saloon B's bar room (#1230; `ValleyFolk.floor_under` for its floor). Payday Night: `SpecBuilding.saw_girder()` with the dancers' weight on the dance floor's boards.
- **Scenes that hold their cast** (#1050, #1069, `SceneHold`; LAYOUT "src/people"): No Law's murder, the cabin, a card
  hand's chairs, the camp, the road's doctor's, the deathbed. Not the hideout or the funeral (why: LAYOUT).
- **One cast between the acts** (#1526, `test_cast_holds.gd`): the road's sheriff is got in before "The doctor takes
  him in" and handed to the town as `dying_sheriff`; Earl (by morning) and the dead sheriff to the undertaker's out of
  your view; the funeral gathers from 08:00 on foot. Open: the dead aren't in the undertaker's (out of the world); a
  save between days 1 and 2 loads the folk's own sheriff (same man, shaped by care); the doctor doesn't tend him.
- **Bodies and memory** (#1327, `docs/reviews/2026-11-member-memory.md`): `test_valley` fails past 80% of `max_bodies`.
- **Leak check** (#1326, LAYOUT "tests"): leaks fail by name; dials back in `after_all()`. A new static holding nodes or
  world state is cleared in `GameReset.clear_world` (#1584). Left: #1332. Since #1412 public static arrays and dictionaries
  are compared too, and the valley's tests run each in their own process (`tools/run_shard.py`, CI's shards).
- **Lines by their facts** (#1529, `test_wrong_lines.gd`; LAYOUT "src/people"): a wording's `need`, `{Whom}`,
  `TownNews.not_down`, ctx `grim`, `FetchHelp.road_name`, `covered`. Missing: a plain pot wording (#1385).
- **A render's region** (#1615, `ValleyRegion`, LAYOUT "the render tools"): `--region=<place>[,r]` builds only
  what's near; the labs' renders default to it. Open: the cellar at noon differs by mean ~6 from the whole valley (a 400 m region matches).
- **Balls into walks and men** (#1459, `test_boardwalk_shot.gd`, `test_ball_through_men.gd`): items 3-10 of #1459 open
  (after the slice). Cody holds fire while a living man's in his line, "Out of the way." (#1775, `NoLawMurder._held_by_line`).

## Open problems
- **The valley's people tests** (#925): sample odds by starts shifted a few frames (#1248).
  Traps: `intersect_shape(q, N)` on `Layers.WORLD` counts standing members; CI draws differently (#1094).
- **The nightly** (#863, `nightly.yml`): soaks, smoke legs, the suite shuffled, saloon B's gate (#1667); red opens
  `nightly red`. The town soak's node rule leaves the rubble out (#1366). Trap: a `.gdignore` drops its folder from the pack.
  Saloon B's gate is noisy (7/12 then 12/12 on one code); its spikes were whole way asks in a tick (#924). Trap: a
  `route_to_point` in a tick goes through `WayAsk.step_shared`; to find a spike, wrap the brain's funcs in `Prof` names.
- **CI security** (#1583, LAYOUT "CI"). PR bot (#1592): pr_current on a schedule, pushes only with `PR_BOT_TOKEN`
  (else asks the session); pr_red sweeps held/green-unmerged PRs.
- **Where the plugin's .so goes elsewhere** (#1732): the GPU pod (glibc 2.35) and the release are built in `ubuntu:22.04`
  (native-build's `container`, `max-glibc` fails a .so needing more); the runner's own build is ubuntu-latest's 2.43.

## Traps
- A collapse that changes with test order: Jolt solves in body-id order and reuses freed ids, so bodies made and freed
  before shift it (#1357's `_churn`; #1755: 200 freed flipped the hotel's gallery). Look for a knife edge in the setup.
- A man down for no reason: log his `take_blow`s. "Blocker" is his body's capsule, not a limb (#1364).
- A red only CI shows: `python3 tools/run_shard.py --replay-shard=K --run=<id>` (#1412: its order, processes, one thread;
  `--repeat=N`); fails alike to the digit: the test's own walker loops, or a wall clock (#1568). Red there, green here every
  time: CI's glibc 2.43 sends a chaotic fall elsewhere; sample the tail locally or use a temporary workflow (#1676).
- A dead man takes ~5 s to rest, up to ~15 s (a kneeling heap sagging); `HumanBody._lie_still` sleeps a heap creeping
  < 3 cm/s for 1 s when Jolt won't (#1676).
- A test placing you: mind E's reach (carry 1.4 m, knock 1.8 m); indoors use `floor_under`, never `ground` (the land under the floor, #1726).
- Native plugin (#1585): lock with `sync::lock` (recovers poison), never `.lock().unwrap()`; `sort_by` floats with
  `total_cmp`; borrowed work across threads is `pool::each`, never threads spawned per call.
- A `-s` script can't build a structure (autoloads): probe through a test or the bridge; it must `load()` GameQuit.
- Never measure two games at once. `--deterministic` keeps the workers' merges off: threaded crashes need runs without it.
- After merging main: `godot --headless --import` (a new class_name breaks every script). A `.gd` copy under `build/`
  takes over its `class_name`: keep backups outside the project.
- Valley tests at night: `-- --no-murder`; a rifle drawn on Main Street sets the gang off (use the rope range).
- `bridge.py start` is the old town unless `--game-args=--world=valley` or a `--mission=`; clock held (`clock on`).
- **The Colt in first person** (#1455, `docs/briefs/fp-view.md`): dials in `RevolverViewmodel`, `HandModel`; #1570 waits on Sean.
