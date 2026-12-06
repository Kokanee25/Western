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
  was answered (#1531). Joins (#1530): "Ride there" from the trail takes Joe and starts the hideout; its retry is the
  world kept as you came in (`GameReset.keep_for_retry`; other acts' retries still start a fresh valley); Joe paced by
  your distance. Open: the hideout fight's hard (C8); Joe has no scripted word at the jail. A limp man goes through the player (#1092: the carry lays him clear, `LAY_CLEAR_M`).
- **Townsfolk** (#850; `docs/briefs/townsfolk.md`): steps 2-10 done; step 11's gate (#1162) Sean plays (#1208). Open:
  react.fight*, body_child, kett.meal untriggered; nobody carries the body.
- **Things to listen to** (#1293): 20 `story` ones wait on Sean's OK.
- **The law's verbs** (#1433, `TownLaw`, done): lines PROPOSED; unjudged on screen; no townsman starts a fight in the
  game yet. Next: Sean's call.
- **The manners list** (#1274; `config/manners.json`, `TownManners`, `MannersAct`; LAYOUT "src/people"): each sensed,
  answered by temper or regard (`rude` capped at wary), saved. Open: mud dormant in saloon B; row 10 not built.
- **The social lab** (#1423; `experiments/social_lab/` README): the town's minds on tokens, no scene; `run.py` (20 seeds
  x 1000 days); `--proposed` (#1434) adds the people with a card and no body. Heard twice (#1426, done): the hearer
  remembers (`TownBarks.heard`); left: `verb_unanswered` carried_earl (kindness says nothing), `sensed_unseen` ~160.
- **The social lab** (#1423; `experiments/social_lab/` README): the town's minds on tokens; `run.py`, `--proposed`.
- **The town's cards** (#1434, #1508): docs/story/people.json, 60 people with `ties`, checked against
  `docs/story/CANON.md`. Waits on Sean's Person OK (#1438).
- **Lines with the face and body** (#1316; LAYOUT "src/bodies" LineGesture; `config/delivery.json`): a tag a line, a
  gesture on the beat. Open: mission lines untagged; recorded gestures wait on Sean (#1333).
- **The real card game** (#1294; LAYOUT CardGame "The real game", "Your cheat", PlayerCards): unjudged on a real screen.
  **Your cheat** (#1483, `TableCheat`): R held through your deal or draw; seen only by eyes on your hands in the light;
  answered look..gun; refused a seat `refuse_days`. Open: no tells read; nobody draws over a hand.
- **A hole you shot in the saloon** (#1495, `ShotHoles`): a regular tells it the next evening. Open: only saloon B's room.
- **The drink** (#1292, PlayerDrink): unjudged; only the valley's bar serves. Read its kept refs loose (`_alive`, #1532).
- **The town drunk** (#1312, `TownDrunk`, `config/drunk_notes.json`): Script OK #1150. Open: no privy in the valley.
- **Combat** (C1-C9): C1-C4 done (faults #1459); Sean's card waits (#1460). Bridge `gf_play saloon_b seed=N` with
  `--game-args=--world=valley`. Traps: `--jobs=3`; frames need `--wallclock`; llvmpipe crashes drawing saloon B.
- **Sixty people** (#1323, `docs/briefs/sixty-people.md`; steps 1-9 done): what moves a body must `wake()` it. Next:
  way-finding whole in a tick. Traps: GDScript doesn't scale on the pool; lap by renamed wrappers; A/B fight by fight.
- **Combat** (audit plan C1-C9): C1-C4 done (C4's playtest `docs/playtests/2026-12-02-saloon-b-combat.md`, faults
  #1459); Sean's card waits (#1460). Bridge: `gf_play saloon_b seed=N ...` with `--game-args=--world=valley`. Open
  (#633). Traps: `--jobs=3`; frames need `--wallclock`; llvmpipe crashes drawing saloon B.
- **Sixty people** (#1323, `docs/briefs/sixty-people.md`; steps 1-9 done): what moves a body must `wake()` it. Saloon B
  8/12 clean (gate 9); next: way-finding in a tick. **Traps:** GDScript doesn't scale on the pool; A/B fight by fight.

## Systems the slice leans on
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
  world state is cleared in `GameReset.clear_world` (#1584). Left: #1332.
- **Lines by their facts** (#1529, `test_wrong_lines.gd`; LAYOUT "src/people"): a wording's `need`, `{Whom}`,
  `TownNews.not_down`, ctx `grim`, `FetchHelp.road_name`, `covered`. Missing: a plain pot wording (#1385).
- **Balls into walks and men** (#1459, `test_boardwalk_shot.gd`, `test_ball_through_men.gd`): items 3-10 of #1459 open.

## Open problems
- **The valley's people tests** (#925): sample a people test's odds by running its scene many times in one
  process, each start shifted a few frames (#1248: a run here is deterministic; CI's shard order isn't).
  Traps: `intersect_shape(q, N)` on `Layers.WORLD` counts standing members toward N; CI draws differently (#1094);
  a kit chair's pieces keep exceptions to freed bodies. `--only=a,b,c` takes a list; `-- --no-buildings`.
- **The nightly** (#863, `nightly.yml`): soaks, smoke legs (valley, sheriff, `sheriff_dies`, coach), the suite shuffled
  (#1326); red opens `nightly red`. The town soak's node rule leaves the rubble out (#1366). Trap: a `.gdignore` drops its folder from the pack.
- **Pages** (#1458, #1519): over 900 MB fails `tools/pages_size.py` (LAYOUT "CI"); ~870 after #1519; next cut: superseded men (s1 beside s2).
- **CI security** (#1583, LAYOUT "CI"). PR bot (#1592): pr_current on a schedule; pushes only with `PR_BOT_TOKEN`, else
  asks the session to merge main in; pr_red sweeps held/green-unmerged PRs.
- **Exports** (#1586): `experiments/` excluded; a lab's hook in the game checks `ResourceLoader.exists`.
- **The valley's people tests** (#925): sample a test's odds by many starts each shifted a few frames (#1248).
  Traps: `intersect_shape(q, N)` on `Layers.WORLD` counts standing members toward N; CI draws differently (#1094). `--only=a,b,c` takes a list; `-- --no-buildings`.
- **The nightly** (#863, `nightly.yml`): soaks, smoke legs, the suite shuffled; red opens `nightly red`. Trap: a
  `.gdignore` drops its folder from the pack.
- **Pages** (#1458, #1519): over 900 MB fails `tools/pages_size.py`; ~870; next cut: superseded men.
- **CI security** (#1583, LAYOUT "CI"). PR bot (#1592): pr_current on a schedule, pushes only with `PR_BOT_TOKEN`
  (else asks the session); pr_red sweeps held/green-unmerged PRs. A run left at "action_required": push an empty commit.
- **Exports** (#1586): presets exclude `experiments/`; a lab's hook checks `ResourceLoader.exists`.

## Traps
- A collapse that changes with test order: run it after `test_collapse_steady`'s `_churn` (#1357).
- A man down for no reason: log his `take_blow`s. "Blocker" is his body's capsule, not a limb (#1364).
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
- **The Colt in first person** (#1455, `docs/briefs/fp-view.md`): dials in `RevolverViewmodel`, `HandModel`; #1570 waits on Sean.
