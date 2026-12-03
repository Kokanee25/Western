# Gameplay lane: current state

Branch `claude/gameplay-…`. Everything that isn't art, characters or props: missions, people, weapons,
structures, blast, the valley, performance, CI. Replace your lines here at the end of a session; no history
(that goes in `docs/status/` and the PR). Keep under 10 KB (a test fails the build over it). History: `docs/status/`.

## The slice's missions (LAYOUT "src/missions", "src/moments")
- **The Missions table** (#1329; `config/missions.json`, `Missions`): each act's starting facts and the facts it sets;
  the valley asks it at a plain start (the road), each dawn and after a load (the camp at 10:30 the day after the
  funeral); flags and retries go through it; on in a plain windowed start (`--missions`; tests `Missions.forced`).
  **Played whole (#1390):** `test_slice_whole.gd` (road to the sleep), `test_slice_whole_load.gd` (load, No Justice),
  steps in `tests/slice_whole.gd`; nightly smoke: every act's flag, `--missions`. Open: a hideout ridden off from
  comes back only on a load; `Missions.now` says `evening` on the camp's day till you meet Joe.
- **The sheriff on the road** (#746, `--mission=sheriff`): waiting on Sean, #755.
- **No Law** steps 1-5 done (`ValleyFolk`, `PlayerSeat`, `CardGame`, `NoLawMurder`, `SheriffDies`, `Funeral`).
  Cody isn't the red shirt (Kett); the stranger shot the sheriff (#905). **The carry (#1057):** Cody's ball through
  Earl's collarbone; `PlayerCarry`, `PlayerKnock`, `NoLawCarry`. Open: the doctor in the doorway can block the drag;
  Earl laid on the floor, not "on the table"; carry.street, morning.coat and the undertaker's lines unwired.
  **The night answers you (#1284; unarmed, Sean 2026-11-30):** G warns Earl, E gets you up (at Cody if in reach),
  a thrown glass, sat still: each answered, regard, news; bench `experiments/answers/` "Step 4". Open: no chair to
  throw; 17 new lines wait on #1150.
- **The scripts' lines (#1060):** the OK'd scripts' words; callbacks gated on facts (`sheriff.shook`,
  `nolaw.seen_from`, `sheriff.care`, `nolaw.accepted`, `nojustice.answer`; `nojustice.kett_saw_joe` with Joe's hat off
  at the knife). Left: `docs/scripts/CHANGES.md` (scenes not built, `nolaw.carried_earl`, `told_stranger`;
  parts 8-9 wait on Script OK, #1385).
  Traps: `sheriff.care` test `begins_with("left")`; `nolaw.carried_earl` is "yes"/"no".
- **No Justice: steps 1-4 done** (#843's plan; LAYOUT "src/missions"; `-- --world=valley --mission=<m>`, bridge
  `moment <m> set_up=1`): camp, hideout, cabin (arrest / revenge / murder; facts `nojustice.*`); Joe is `CompanionBrain`.
  Played whole (#979, `test_no_justice_whole.gd`). Open: the hideout fight's hard (C8); the jail and rides are cards;
  no line when Kett's jailed. A limp man goes through the player (#1092: the carry lays him clear, `LAY_CLEAR_M`).
- **Townsfolk** (#850; `docs/briefs/townsfolk.md`; LAYOUT "src/people"): steps 2-10 done (book, roster, spots,
  `Reaction`, `FetchHelp`, `TownNews`, `TownScript` (Script OK waiting on Sean, #1150), `TownRegard`, `TownBarks`,
  `SaloonRoom`). Step 11's gate (#1162) not passed blind; Sean plays it himself (#1208). **The evening is in saloon B**
  (#1230: `set.hall`, `_bind_hall_set`, ways `saloonb_*`). Facts still say "yard" (`nolaw.seen_from`,
  `nolaw.earl_died`). Open: the room's sounds are synth stand-ins (#807); react.fight*, body_child, kett.meal
  untriggered; nobody carries the body.
- **Things to listen to** (#1293, #1325; LAYOUT "src/people" Overheard; `experiments/overheard/`): the script's `heard.*`
  exchanges by distance and walls, the company gathered by day. 20 `story` ones wait on Sean's OK; more lines after the
  slice (#1338 C). Open: no Sunday at the church; the editor and Caleb have no day; unjudged on screen.
- **The law's verbs** (#1433, `docs/briefs/law-verbs.md`, done; `TownLaw`): arrest, jail, let go, drunk tank and look
  away answered (lab 20 x 1000 and the bench); lines PROPOSED; unjudged on screen. No townsman starts a fight in the game
  yet (the lab's incident and the bench's `ans_fight` do). Next: Sean's call.
- **The social lab** (#1423; `experiments/social_lab/` README): the town's minds on tokens, no scene; `run.py` (20 seeds
  x 1000 days); `--proposed` (#1434) adds the people with a card and no body.
- **The town's cards** (#1434): docs/story/people.json has 60 people, each with `ties` (true both ways; the board's
  `--check` holds it); the 31 new wait on Sean's Person OK (#1438). The writing step (#1423 step 2) opens after it.
- **Lines with the face and body** (#1316; LAYOUT "src/bodies" LineGesture; `config/delivery.json`; `test_line_gesture`;
  `experiments/line_gestures/`): a tag a line (town.json `tag`, `*` beat), his face and a gesture on the beat over his
  chore (`gesture_offsets`, `hand_busy`), listeners answer, Sarge steady. Open: mission lines (`config/moments/`)
  untagged; recorded gestures wait on Sean (#1333); MetaHuman shapes (#692); unjudged in the game's look.
- **The real card game** (#1294; LAYOUT CardGame "The real game", PlayerCards): unjudged on a real screen. From No
  Law's next night the miner and loudmouth sit with the drifter, north free for you (#1427, block `if`). Open: no
  cheating by you; no tells read.

- **The drink** (#1292; LAYOUT "src/player" PlayerDrink, "src/people" the bar): a purse, the bar, a real glass (E held
  throws it, #1284), the dial; answers, news `bar`. Unjudged on screen. Open: only the valley's bar has a BarService.
- **The town drunk** (#1312; LAYOUT "src/people" The town drunk; `TownDrunk`, `DrunkNotes`, `config/drunk_notes.json`):
  Sarge in the valley (`town_drunk`), a jibe a meeting from 124 (TownBarks `you`/`sober`), answers (nod, shake, shove, a
  glass given, G walks him to the jail; nerves of steel, `steady`), the street's word, regard, news; eleven notes by data. Script OK #1150. Open: no privy in the valley (the picture's on the livery); no mud or water on Harlan (no tags).

- **Combat** (audit plan C1-C9): C1 (#1349) the lab's `saloon_b` arena, C2 (#1374) its frame, C3/C3b (#1443) the
  trigger, no cone, options (Esc). **C4 (#1457):** the blind playtest (`docs/playtests/2026-12-02-saloon-b-combat.md`,
  won 1 of 8; its faults in #1459: one ball breaks a boardwalk, one hits four men); Sean's card waits (#1460).
  C5-C8's order follows his two lowest. Bridge: `gf_play saloon_b seed=N at=door|table hour=night variant=D
  fixes=all[+pain_fight+floor_fight+odds+flinch]` with `--game-args=--world=valley`. Open (#633): side-less
  `why_cant_hold`, black-out warning, "bone broken" early, the bridge's `look`, the gang's lines. Traps: `--jobs=3`;
  frames need `--wallclock`; llvmpipe crashes drawing saloon B; the 0.9° climb stays at view kick off (it's aim).
- **Sixty people** (#1323; `docs/briefs/sixty-people.md`): step 1 (#1439) shared the senses (`PeopleGrid`, one
  batch a look): senses 2.95 → 2.28 at Sean's, day +56; left ~1/3 rays (native), ~2/3 script. Step 2 (#1471) parked
  hitboxes (`PartsSync`: a new BODY_PARTS cast calls `along` first); physics 1.1-1.3 at +56, the step unexplained.
  `perf_bench --frame-parts`, `--phys-probe` (noisy), `--parts-ab`. Trap: this workspace drifts ~1.4× day to day.
- **Sixty people** (#1323; `docs/briefs/sixty-people.md`; steps 1-3 done): hitboxes parked (`PartsSync`: a new
  BODY_PARTS cast calls `along` first); an unseen calm man ticks far (`PeopleTick._sight`; −25-34% people). Physics
  1.1-1.3 at +56, unexplained. Bench `--frame-parts`, `--parts-ab`, `--sight-ab`. Trap: a static moved once in the
  tree isn't in Sight's copy.
- **Sixty people** (#1323, `docs/briefs/sixty-people.md`; steps 1, 2, 4 done): hitboxes parked (`PartsSync`); bodies
  at rest tick every 30th (`can_rest`: what moves a body must `wake()` it). Physics 1.1-1.3 (Sean's) at +56, unexplained.
  Bench: `--frame-parts`, `--phys-probe` (noisy), `--parts-ab`, `--dead=N --rest-ab` (+56: `--ab-blocks=16`+).
  Trap: this workspace drifts ~1.4× day to day.

## Systems the slice leans on
- **Ride there** (#1120, `RideThere`): E at a tied horse, a fade, you at the place's rail; bridge `ride [PLACE]`.
- **Saving by sleeping** (#1154; `docs/briefs/saving.md`, LAYOUT "src/save"): `SaveGame`;
  E at a bed (group `beds`: spec `use: sleep` points) sleeps to 06:00 and saves (`PlayerSleep`); `ContinueCard` at a
  plain start; `load_slot` reloads with it. A hurt man indoors stays hurt (`ValleyFolk.kept`, run on by the clock;
  can't stand: laid up; dead in there: `died_indoors`). A kit prop's contents are kept (`contents`: level, let go;
  a barrel knocked over whole loads shut, #1315). Open: the doctor doesn't tend a laid-up man; the brief's
  "Not yet"; Harlan's bed once #1126's spec has a `sleep` point.
- **The valley** (#467, `config/valley.json`, `tools/valley/`; LAYOUT "src/world/town_layout.gd"): a plain start is
  the valley (`Settings.world_for`, #1098); script runs and the bridge keep the town.
  No Law's night is in saloon B's bar room (#1230; `ValleyFolk.floor_under` for its floor). Payday Night: `SpecBuilding.saw_girder()` with the dancers' weight on the dance floor's boards.
- **Scenes that hold their cast** (#1050, `SceneHold`): No Law's murder, the cabin, a card hand's chairs; not yet the
  camp, hideout, sheriff's scenes, funeral.
- **Bodies and memory** (#1327): `test_valley` fails past 80% of `max_bodies`.
- **Leak check** (#1326, LAYOUT "tests"): leaks fail by name; dials back in `after_all()`. Shard-order red: the file
  alone, then `--files=`. A red PR with auto-merge set: `pr_red.yml` tells the PR, its issue and the log. Left: #1332.
- **Scenes that hold their cast** (#1050, `SceneHold`; LAYOUT "src/people"): on No Law's murder, the cabin, a card
  hand's chairs. Not yet: No Justice's camp and hideout, the sheriff's scenes, the funeral (#1050's handover).
- **Bodies and memory** (#1327, `docs/reviews/2026-11-member-memory.md`): `test_valley` fails past 80% of `max_bodies`.
- **Leak check** (#1326, LAYOUT "tests"): leaks fail by name; dials back in `after_all()`. Left: #1332.
- **Bodies and memory** (#1327): `test_valley` fails past 80% of `max_bodies`. **Leaks** (#1326, LAYOUT "tests") fail
  by name; dials back in `after_all()`. Shard-order red: the file alone first, then `--files=`.

- **The Bridge Is Out, stretch** (#1383, #1395, #1399 landings 1-3): couplers hold in the air (A); iron cars dig in
  (`_soil`, pushes only going in); cars telescope then weld; parts break by their own blows (`WreckBreaks`: sills, king
  bolts, wheels, stack/dome/cab/boiler; `results/2026-12-01_landing3/`). RubbleSleep skips wreck bodies. Next: the timbers and the creek.

- **Balls into walks and men** (#1459, `tests/test_boardwalk_shot.gd`, `test_ball_through_men.gd`): every walk stands as
  built (`test_valley_town`); a ball pays a man's skin in and out (`Anatomy.SKIN_J_PER_CM2`). Lab records
  `walk_members_broken`, `most_people_one_ball`. Items 3-10 of #1459 open.

## Open problems
- **The valley's people tests** (#925): sample a people test's odds by running its scene many times in one
  process, each start shifted a few frames (#1248: a run here is deterministic; CI's shard order isn't).
  Traps: `intersect_shape(q, N)` on `Layers.WORLD` counts standing members toward N; CI draws differently (#1094);
  a kit chair's pieces keep exceptions to freed bodies. `--only=a,b,c` takes a list; `-- --no-buildings`.
- **The nightly** (#863, `nightly.yml`): soaks, smoke legs (valley, sheriff, `sheriff_dies`, coach), the suite shuffled
  (#1326); red opens `nightly red`. The town soak's node rule leaves the rubble out (#1366). Trap: a `.gdignore` drops its folder from the pack.
- **Pages** (#1458): over 900 MB fails `tools/pages_size.py` (LAYOUT "CI"); next cut: superseded men in `assets/people`.

## Traps
- A collapse that changes with test order follows the physics state: run it after churns
  (`test_collapse_steady`'s `_churn`), find the hit that differs (#1357).
- A man down for no reason: log his `take_blow`s. "Blocker" is his body's capsule, not a limb (#1364).
- A red only CI shows: replay its shard's earlier files from a temporary test that runs first in its shard (#1284).
- A test that places you by a body: measure the margin to E's reach (carry 1.4 m, knock 1.8 m); 0.1 m flaked on main (5998).
- A `-s` script can't build a structure (autoloads): probe through a test or the bridge; it must `load()` GameQuit.
- Never measure two games at once; compare alternately. `--deterministic` keeps the workers' merges off:
  crashes in threaded paths need runs without it.
- After merging main: `godot --headless --import` before the next run (a new class_name breaks every script). A
  `.gd` copy under `build/` takes over its `class_name`: keep backups outside the project.
- Tests at night in the valley turn the murder off (`-- --no-murder`); a drawn rifle on Main Street sets the
  gang off (use the rope range).
- `bridge.py start` is the old town unless `--game-args=--world=valley` or a `--mission=`; clock held (`clock on`).
- **The Colt in first person** (#1455): `docs/briefs/fp-view.md`; lines in `docs/lanes/characters.md`.
