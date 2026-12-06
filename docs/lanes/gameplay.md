# Gameplay lane: current state

Branch `claude/gameplay-…`. Everything that isn't art, characters or props. Replace your lines at the end of a
session; no history (`docs/status/`, the PR). Keep under 10 KB (a test fails the build over 12).

## The slice's missions (LAYOUT "src/missions", "src/moments")
- **The Missions table** (#1329; `config/missions.json`, `Missions`): each act's facts in and out, asked at a plain
  start, each dawn and after a load (`--missions`; tests `Missions.forced`). Played whole (#1390): `test_slice_whole*.gd`. Open: a hideout ridden off from
  comes back only on a load; `Missions.now` says `evening` on the camp's day till you meet Joe.
- **No Law** steps 1-5 done (`ValleyFolk`, `PlayerSeat`, `CardGame`, `NoLawMurder`, `SheriffDies`, `Funeral`).
  Cody isn't the red shirt (Kett); the stranger shot the sheriff (#905). **The carry (#1057):** Cody's ball through
  Earl's collarbone; `PlayerCarry`, `PlayerKnock`, `NoLawCarry`. Day 2's way in (#1525): E at a door is the man's only
  under the crosshair; the doctor leads at your pace. Open: Earl laid on the floor, not "on the table"; carry.street,
  morning.coat and the undertaker's lines unwired; the bridge's `walk` can't route into a building's rooms.
  **The night answers you (#1284):** G warns Earl, E gets you up, a thrown glass, sat still. Open: no chair to throw.
- **The scripts' lines (#1060):** the OK'd scripts' words, callbacks gated on facts. Left: `docs/scripts/CHANGES.md`
  (scenes not built; parts 8-9 wait on Script OK, #1385).
  Traps: `sheriff.care` test `begins_with("left")`; `nolaw.carried_earl` is "yes"/"no".
- **No Justice: steps 1-4 done** (#843's plan; LAYOUT "src/missions"; `-- --world=valley --mission=<m>`, bridge
  `moment <m> set_up=1`): camp, hideout, cabin (arrest / revenge / murder; facts `nojustice.*`); Joe is `CompanionBrain`.
  Played whole (#979, `test_no_justice_whole.gd`). Joe turns only on balls fired at him (#1524: a stray in a fight is a
  word, his line 1.8 m wide then; never fires into a man down). The murder is any ball in Kett after he gave up, whatever
  was answered (#1531: lands after Joe's line, alive or dead). Open: the hideout fight's hard (C8); the jail and rides are
  cards; Joe has no scripted word at the jail (Kett's jail.kett only). A limp man goes through the player (#1092: the carry lays him clear, `LAY_CLEAR_M`).
- **Townsfolk** (#850; `docs/briefs/townsfolk.md`): steps 2-10 done; step 11's gate (#1162) Sean plays (#1208). Open:
  react.fight*, body_child, kett.meal untriggered; nobody carries the body.
- **Things to listen to** (#1293, #1325; `experiments/overheard/`): `heard.*` by distance and walls; 20 `story` ones
  wait on Sean's OK. Open: no Sunday at the church; the editor and Caleb have no day; unjudged on screen.
- **The law's verbs** (#1433, `TownLaw`, done): lines PROPOSED; unjudged on screen; no townsman starts a fight in the
  game yet. Next: Sean's call.
- **The manners list** (#1274; `config/manners.json`, `TownManners`, `MannersAct`; LAYOUT "src/people"): each sensed,
  answered by temper or regard (`rude` capped at wary), saved. Open: mud dormant in saloon B; row 10 not built.
- **The social lab** (#1423; `experiments/social_lab/` README): the town's minds on tokens, no scene; `run.py` (20 seeds
  x 1000 days); `--proposed` (#1434) adds the people with a card and no body.
- **The town's cards** (#1434, #1508): docs/story/people.json, 60 people with `ties`, checked against
  `docs/story/CANON.md`. Waits on Sean's Person OK (#1438).
- **Lines with the face and body** (#1316; LAYOUT "src/bodies" LineGesture; `config/delivery.json`): a tag a line, a
  gesture on the beat. Open: mission lines untagged; recorded gestures wait on Sean (#1333).
- **The real card game** (#1294; LAYOUT CardGame "The real game", "Your cheat", PlayerCards): unjudged on a real screen.
  **Your cheat** (#1483, `TableCheat`): R held through your deal or draw; seen only by eyes on your hands in the light;
  answered look..gun; refused a seat `refuse_days`. Open: no tells read; nobody draws over a hand.
- **A hole you shot in the saloon** (#1495, `ShotHoles`): a regular tells it the next evening. Open: only saloon B's room.
- **The drink** (#1292, PlayerDrink): unjudged on screen; only the valley's bar has a BarService. Its kept refs may be freed under it: read them loose (`_alive`, #1532).
- **The town drunk** (#1312, `TownDrunk`, `config/drunk_notes.json`): Script OK #1150. Open: no privy in the valley.
- **Combat** (audit plan C1-C9): C1-C4 done (C4's playtest `docs/playtests/2026-12-02-saloon-b-combat.md`, faults
  #1459); Sean's card waits (#1460). Bridge: `gf_play saloon_b seed=N ...` with `--game-args=--world=valley`. Open
  (#633). Traps: `--jobs=3`; frames need `--wallclock`; llvmpipe crashes drawing saloon B.
- **Sixty people** (#1323, `docs/briefs/sixty-people.md`; steps 1-8 done): what moves a body must `wake()` it; the rig
  native (`RigCore`); Sight's tree built on its own thread. Bench `--*-ab` switches; `--scene=rr_crowd` (60 don't fit
  yet). **Traps:** GDScript doesn't scale on the pool; the engine's
  sets are the floor; a lap that wraps a call in a lambda inflates it (measure by A/B). Next: #1554. Drift ~1.4×.
- **Combat** (audit plan C1-C9): C1-C3b done (arena `saloon_b`, frame, trigger, options). **C4 (#1457):** the blind
  playtest (`docs/playtests/2026-12-02-saloon-b-combat.md`, won 1 of 8; faults in #1459); Sean's card waits (#1460).
  C5-C8's order follows his two lowest. Bridge: `gf_play saloon_b seed=N at=door|table hour=night variant=D
  fixes=all[+pain_fight+floor_fight+odds+flinch]` with `--game-args=--world=valley`. Open (#633): side-less
  `why_cant_hold`, black-out warning, "bone broken" early, the bridge's `look`, the gang's lines. Traps: `--jobs=3`;
  frames need `--wallclock`; llvmpipe crashes drawing saloon B; the 0.9° climb stays at view kick off (it's aim).
- **Sixty people** (#1323, `docs/briefs/sixty-people.md`; steps 1-9 done): what moves a body must `wake()` it; the rig
  native; Sight's tree threaded; cover searches share a budget (`step_shared`). Saloon B 8/12 clean (gate 9); next:
  way-finding whole in a tick (climb, hunt, `fire_route`). **Traps:** GDScript doesn't scale on the pool; bone sets are
  the floor; lap by renamed wrappers, not lambdas; A/B fight by fight. Drift ~1.4×.

## Systems the slice leans on
- **Ride there** (#1120, `RideThere`): bridge `ride [PLACE]`.
- **Saving by sleeping** (#1154; `docs/briefs/saving.md`, LAYOUT "src/save"): `SaveGame`;
  E at a bed (group `beds`: spec `use: sleep` points) sleeps to 06:00 and saves (`PlayerSleep`); `ContinueCard` at a
  plain start; `load_slot` reloads with it. A hurt man indoors stays hurt (`ValleyFolk.kept`, run on by the clock;
  can't stand: laid up; dead in there: `died_indoors`). A kit prop's contents are kept (`contents`: level, let go;
  a barrel knocked over whole loads shut, #1315). The gun in hand loads back (#1584). Open: the doctor doesn't tend a
  laid-up man; Harlan's bed once #1126's spec has a `sleep` point.
  a barrel knocked over whole loads shut, #1315). The gun in hand loads back (#1584). Open: the doctor doesn't tend a laid-up man; the brief's
  "Not yet"; Harlan's bed once #1126's spec has a `sleep` point.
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
- **Leak check** (#1326, LAYOUT "tests"): leaks fail by name; dials back in `after_all()`. Shard-order red: the file
  alone, then `--files=`. A new static holding nodes or world state is cleared in
  `GameReset.clear_world` (#1584). A red PR with auto-merge set: `pr_red.yml` tells the PR, its issue and the log. A conflicted one: `pr_current.yml` too (#1550). Left: #1332.

- **The Bridge Is Out, stretch** (#1383-#1399, landings 1-3, `WreckBreaks`). Next: the timbers and the creek.
- **Lines by their facts** (#1529, `tests/test_wrong_lines.gd`): a script wording may `need` facts of the teller's
  version (`TownScript.pick`'s `facts`, `TownNews.facts_of`: a pot's `cleaned`, `off_<id>`, `off_me`); `{Whom}` the subject
  ("I"). A man awake on the floor isn't news (`TownNews.not_down`); ctx `grim` (`grim_near`, 600 s / 40 m) holds idle
  barks; `FetchHelp.road_name` out of town; a covered man's `covered` lines. Missing: a plain pot wording (#1385).
- **Balls into walks and men** (#1459, `test_boardwalk_shot.gd`, `test_ball_through_men.gd`): items 3-10 of #1459 open.

## Open problems
- **The valley's people tests** (#925): sample a people test's odds by running its scene many times in one
  process, each start shifted a few frames (#1248: a run here is deterministic; CI's shard order isn't).
  Traps: `intersect_shape(q, N)` on `Layers.WORLD` counts standing members toward N; CI draws differently (#1094);
  a kit chair's pieces keep exceptions to freed bodies. `--only=a,b,c` takes a list; `-- --no-buildings`.
- **The nightly** (#863, `nightly.yml`): soaks, smoke legs (valley, sheriff, `sheriff_dies`, coach), the suite shuffled
  (#1326); red opens `nightly red`. The town soak's node rule leaves the rubble out (#1366). Trap: a `.gdignore` drops its folder from the pack.
- **Pages** (#1458, #1519): over 900 MB fails `tools/pages_size.py` (LAYOUT "CI"); ~870 after #1519; next cut: superseded men (s1 beside s2).
- **CI security** (#1583, LAYOUT "CI"): GPU results on `gpu-renders`; PR dry-runs read-only. Left: #1582 item 9's minutes. PR bot (#1592): pr_current on a schedule (pull_request_target blocked), pushes only with `PR_BOT_TOKEN` (a GITHUB_TOKEN push's build is held and blocks auto-merge), else asks the session; pr_red sweeps held/green-unmerged PRs.
- **Exports** (#1586): desktop presets exclude `experiments/` whole (Linux 1.41 GB -> 0.92 GB); a lab's hook in the
  game checks `ResourceLoader.exists`. main.tscn has no street: `main.gd` adds `TestStreet` on instantiation (town only).

## Traps
- A collapse that changes with test order: run it after `test_collapse_steady`'s `_churn` (#1357).
- A man down for no reason: log his `take_blow`s. "Blocker" is his body's capsule, not a limb (#1364).
- A red only CI shows: replay its shard's earlier files (#1284) on one worker thread as CI (an override.cfg, #1595; `--repeat=N` for odds). Two CI fails alike to the digit while local passes: look for a loop in the test's own walker or a wall-clock check (#1568).
- A red only CI shows: replay its shard's earlier files (#1284) on one worker thread, as CI (#1595; `--repeat=N`); fails alike
  to the digit: the test's own walker loops, or a wall clock (#1568).
- A test that places you by a body: measure the margin to E's reach (carry 1.4 m, knock 1.8 m); 0.1 m flaked on main (5998).
- Native plugin (#1585): lock with `sync::lock` (recovers poison), never `.lock().unwrap()`; `sort_by` floats with
  `total_cmp`; borrowed work across threads is `pool::each`, never threads spawned per call.
- A `-s` script can't build a structure (autoloads): probe through a test or the bridge; it must `load()` GameQuit.
- Never measure two games at once. `--deterministic` keeps the workers' merges off: threaded crashes need runs without it.
- After merging main: `godot --headless --import` (a new class_name breaks every script). A `.gd` copy under `build/`
  takes over its `class_name`: keep backups outside the project.
- Valley tests at night: `-- --no-murder`; a rifle drawn on Main Street sets the gang off (use the rope range).
- `bridge.py start` is the old town unless `--game-args=--world=valley` or a `--mission=`; clock held (`clock on`).
- **The Colt in first person** (#1455): `docs/briefs/fp-view.md`; lines in `docs/lanes/characters.md`.
  Motion (#1566, calls #1570) and reload hands (#1572): dials in `RevolverViewmodel` (`LOAD_TIP`, `CASE_W`, `ROD_INDEX` 30,
  `L_WRAP_MIN`, `BOW_OPENING`) and `HandModel.FINGERS_LEAD`; pads by `HeldHand.pad_in`; the left index's wrap waits on Sean (#1570).
