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
- **The sheriff on the road** (#746): a new game's first act (`--mission=sheriff`); carried in or led (#1081).
  Waiting on Sean: #755. The carry's pose is unjudged on a real screen.
- **No Law** steps 1-5 done (`ValleyFolk`, `PlayerSeat`, `CardGame`, `NoLawMurder`, `SheriffDies`, `Funeral`;
  `experiments/valley_folk/README.md`). Cody isn't the red shirt (Kett); the stranger shot the sheriff (#905).
  **The night's carry (#1057):** Cody's ball through Earl's collarbone; the barkeep sends you to Doc's; `PlayerCarry`,
  `PlayerKnock`, `NoLawCarry` (Earl laid in the front room), `tests/test_no_law_carry.gd`. Open: the doctor in the
  doorway can block dragging him in; he's laid on the floor, not "on the table"; carry.street, morning.coat and the
  undertaker's lines aren't wired; the coat isn't drawn bloody. Played whole by `test_slice_whole` (#1390).
- **The scripts' lines (#1060):** the OK'd scripts' words; callbacks gated on facts (`sheriff.shook`,
  `nolaw.seen_from`, `sheriff.care`, `nolaw.accepted`, `nojustice.answer`; `nojustice.kett_saw_joe` with Joe's hat off
  at the knife). Left: `docs/scripts/CHANGES.md` (scenes not built, `nolaw.carried_earl`, `told_stranger`;
  parts 8-9 wait on Script OK, #1385).
  Trap: `sheriff.care` "left him"/"left": test `begins_with("left")`; `nolaw.carried_earl` is "yes"/"no", not a bool.
- **No Justice: steps 1-4 done** (#843's plan; each `-- --world=valley --mission=<m>`, bridge `moment <m> set_up=1`).
  Joe is `CompanionBrain` (`held` while a scene walks him). 2: `NoJusticeCamp` (`no_justice`). 3: `NoJusticeHideout` (`no_justice_hideout [--arrive]`), ends
  `nojustice.kett` = holed_up / dead_outside / down_outside / dead_inside, then starts 4: `NoJusticeCabin` (#966,
  `no_justice_cabin [--down]`): kicks add up against the bar; Kett gives up (an OutlawBrain, silent) in the corner;
  Joe's knife and ask; nod / between / gun on either / a shove at Joe / binding Kett = arrest (a card, then Kett bound
  to the jail's door); shake / walking out / silence = revenge (`take_knife`); your ball in him = murder. Facts
  nojustice.ending, answer, joe_trust, camp_trust, joe_saw, bodies, jail.
  **Played whole (#979):** `tests/test_no_justice_whole.gd`; down in the fight, Enter retries it (`Missions.again`).
  Open: the hideout fight's hard (combat plan C8); the jail and rides are cards; no line when Kett's jailed; Joe out
  cold in the cabin it waits for him. A limp man goes through the player (`HumanBody._through_the_player`, #1092); so the carry lays him with all of him clear of you (`PlayerCarry.LAY_CLEAR_M`).
- **Townsfolk** (#850; `docs/briefs/townsfolk.md`; LAYOUT "src/people"): steps 2-10 done (book, roster, spots,
  `Reaction`, `FetchHelp`, `TownNews`, `TownScript` (Script OK waiting on Sean, #1150), `TownRegard`, `TownBarks`,
  `SaloonRoom`). Step 11's gate (#1162) not passed blind; Sean plays it himself (#1208). **The evening is in saloon B**
  (#1230: `set.hall`, `_bind_hall_set`, ways `saloonb_*`). Facts still say "yard" (`nolaw.seen_from`,
  `nolaw.earl_died`). Open: the room's sounds are synth stand-ins (#807); react.fight*, body_child, kett.meal
  untriggered; nobody carries the body. A spot's `hall` is its building for the barks (#1240).
- **Things to listen to** (#1293; LAYOUT "src/people" Overheard; `test_overheard`; `experiments/overheard/`): exchanges of
  the town's script (`heard.*`; 20 `story` ones wait on Sean's OK), heard by distance and walls, one begun not again that
  day. By day (#1325) the company gather (store mornings, livery 13-15, hotel porch from 3, saloon walk at 5): four hours
  hear store 9, livery 5, hotel 6, walking 2 (README). Near the script's cap: more lines after the slice (Sean, #1338 C).
  Open: no Sunday at the church; the editor and Caleb have exchanges but no day; unjudged on screen.
- **Lines with the face and body** (#1316; LAYOUT "src/bodies" LineGesture; `config/delivery.json`; `test_line_gesture`;
  `experiments/line_gestures/`): a tag a line (town.json `tag`, `*` beat), his face and a gesture on the beat over his
  chore (`gesture_offsets`, `hand_busy`), listeners answer, Sarge steady. Open: mission lines (`config/moments/`)
  untagged; recorded gestures wait on Sean (#1333); MetaHuman shapes (#692); unjudged in the game's look.
- **The real card game** (#1294; LAYOUT CardGame "The real game", PlayerCards; `tests/test_card_play.gd`): an 1880s
  deck (`PlayingCards`, `draw_cards.py`), your cards face down till lifted (aim or look down), your bets (Space call,
  C fold, click raise by W/S's amount within `limit`) and draw (A/D, Space mark, click; 4 keeping an ace), men by
  honest odds (`Poker.equity`, spread over frames) and natures (Earl bluffer/stare, drifter reckless/chips). Unjudged
  on a real screen: the hand's pose round the fan. Open: no cheating by you; the men read nothing of your tells.

- **The drink** (#1292; LAYOUT "src/player" PlayerPurse/PlayerDrink, "src/people" the bar; `config/drink.json`):
  a purse (saved), E at saloon B's bar (tap whiskey, hold beer/the bottle, G a round), a real bottle and glass, the dial
  (sway, nerve, the walk weaves). Answers: round, deputy, drunk, alone; news `bar`. Unjudged on screen. 18 lines for
  Sean's script OK (#1150). Open: only the valley's bar has a BarService (no old town, no hotel).
- **The town drunk** (#1312; LAYOUT "src/people" The town drunk; `TownDrunk`, `DrunkNotes`, `config/drunk_notes.json`):
  Sarge in the valley (`town_drunk`), a jibe a meeting from 124 (TownBarks `you`/`sober`), answers (nod, shake, shove, a
  glass given, G walks him to the jail; nerves of steel, `steady`), the street's word, regard, news; eleven notes by data. Read blind twice; Sean's
  script OK (#1150). Open: no privy in the valley (the picture's on the livery); no mud or water on Harlan (no tags).

- **Combat** (the audit's plan C1-C9): C1 (#1349) the lab's `saloon_b` arena, Y/X/Z play it, baseline `results/2026-11-28_saloon_b/`;
  C2 (#1374) cut the ways, the bug recorder's look, the cover step's pieces (`results/2026-12-01_saloon_b_c2/`); the long
  frames are the people's base cost with the room in (#1321 waits on Sean). Traps: `--jobs=3` at most (OOM); "unfair"
  counts glass as solid; llvmpipe crashes filming saloon B; frames need `--wallclock`; a `.gd` under `build/` takes its `class_name`.

## Systems the slice leans on
- **Ride there** (#1120, `RideThere`; LAYOUT "src/creatures"): E at a tied horse, a fade, the clock on, you at the place's
  rail; bridge `ride [PLACE]`; saved where he's tied (#1154). Open: unjudged on screen.
- **Saving by sleeping** (#1138, #1148, #1154 steps 1-3 done; `docs/briefs/saving.md`, LAYOUT "src/save"): `SaveGame`;
  E at a bed (group `beds`: spec `use: sleep` points) sleeps to 06:00 and saves (`PlayerSleep`); `ContinueCard` at a
  plain start; `load_slot` reloads with it. A hurt man indoors stays hurt (`ValleyFolk.kept`, run on by the clock;
  can't stand: laid up; dead in there: `died_indoors`). A kit prop's contents are kept (`contents`: level, let go;
  a barrel knocked over whole loads shut, #1315). Open: the doctor doesn't tend a laid-up man; the brief's
  "Not yet"; Harlan's bed once #1126's spec has a `sleep` point.
- **The valley** (#467, `config/valley.json`, `tools/valley/`; LAYOUT "src/world/town_layout.gd"): G1-G7 done;
  G8 step 1 (#1098): a plain start is the valley (`Settings.world_for`); script runs and the bridge keep the town.
  **Saloon B's frame is on its lot** (art, #848: `experiments/building_lab/saloon_b/` README).
  No Law's night is in saloon B's bar room (#1230; `ValleyFolk.floor_under` for its floor). Payday Night: `SpecBuilding.saw_girder()` with the dancers' weight on the dance floor's boards.
- **Scenes that hold their cast** (#1050, `SceneHold`; LAYOUT "src/people"): an act claims its men, marks, chairs and
  a quiet zone; your shot, drawn gun, hit or step onto a mark lets go on that frame. On it: No Law's murder (the
  stranger, Cody), the cabin (Joe, no breaks), a card hand's chairs. Not yet: No Justice's camp and hideout (Joe's
  `held` set by hand), the sheriff's scenes, the funeral (#1050's handover).
- **Bodies and memory** (#1327, `docs/reviews/2026-11-member-memory.md`): `max_bodies` 262,144 (`test_valley` fails
  past 80%); valley 53k, town ~155k est. Hotel 18.6 KB a member (held to 20; 15 KB: #1275).
- **Leak check** (#1326, LAYOUT "tests"): leaks fail by name; dials back in `after_all()`. Shard-order red: the file
  alone first, then `--files=`. Left: #1332.
- **Splits** (state and API stay on the node; new code in its helper): `valley_folk.gd` (#1365) into `folk_roster`,
  `folk_day_book`, `folk_indoors`, `folk_save` (via `vf.`); `spec_building.gd` (#1379) into `building_openings`,
  `building_stairs`, `building_furnishing`, `building_use_points` (via `bu.`).

- **The Bridge Is Out, stretch** (#1383, #1395 landings 1-2): couplers hold in the air (A, #1377); iron cars dig in where
  Ground reaches (`TrainWreck._soil`), not the lab's gorge; a broken car keeps its couplers on its sections; cars telescope
  end on (`_telescopes`, `telescope_crush_kn`), then welded (`results/2026-12-01_landing2/`). Next: what breaks.

## Open problems
- **The valley's people tests** (#925): sample a people test's odds by running its scene many times in one
  process, each start shifted a few frames (#1248: a run here is deterministic; CI's shard order isn't).
  Traps: `intersect_shape(q, N)` on `Layers.WORLD` counts standing members toward N; CI draws differently (#1094);
  a kit chair's pieces keep exceptions to freed bodies. `--only=a,b,c` takes a list; `-- --no-buildings`.
- **The nightly** (#863, `nightly.yml`): soaks, smoke legs (valley, sheriff, `sheriff_dies`, coach), the suite shuffled
  (#1326); red opens `nightly red`. The town soak's node rule leaves the rubble out (#1366). Trap: a `.gdignore` drops its folder from the pack. Not in the valley: goldens, tour.

## Traps
- A collapse that changes with test order follows the physics state: run it after churns
  (`test_collapse_steady`'s `_churn`), find the hit that differs (#1357).
- A man down for no reason: log his `take_blow`s. "Blocker" is his body's capsule, not a limb (#1364).
- A `-s` script can't build a structure (autoloads); probe through a test or the bridge. A `-s` tool must
  `load()` GameQuit, not name it.
- Harlan's private hands' holds (`config/fp_holds.json`) show only in Sean's builds: `HeldHand.metahuman_holds`.
- Never measure two games at once; compare alternately. The lab's `--deterministic` keeps the workers'
  merges off: crashes in threaded paths need runs without it.
- After merging main: `godot --headless --import` before the next run (a new class_name breaks every script).
- Tests at night in the valley turn the murder off (`-- --no-murder`); a drawn rifle on Main Street sets the
  gang off (use the rope range).
- A fresh container: run `tools/setup.sh` (Godot 4.7.2, the plugin built into `bin/`, the import; ~10 min the first time). Without the plugin the valley refuses to start. project.godot changes select all tests.
- Bridge commands: LAYOUT "The dev bridge". `bridge.py start` is the old town (the gang, the store, the widow) unless
  `--game-args=--world=valley` or a story `--mission=`; clock held (`clock on`).
