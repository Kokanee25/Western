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
- **The first night** (#810; `RoomMurmur`, `LoudmouthBit`; tests `test_first_night_arrival.gd`, `test_loudmouth_bit.gd`;
  walks `experiments/first_night/`): the room's talk placed at its men, through the boards; at 20:30 the Loudmouth's
  bit at the piano corner (not #902's stage: upstairs, unseen), the room answering by sight; the murder waits for you
  sat with a hand dealt (fallback 22:00). Lines PROPOSED (scene `bit`). Open: who Harlan meets (story s26); the trio's
  banjo has no man; the dancer (stretch).
- **The scripts' lines (#1060):** the OK'd scripts' words, callbacks gated on facts. Left: `docs/scripts/CHANGES.md`
  (scenes not built; parts 8-9 wait on Script OK, #1385).
- **No Justice: steps 1-4 done** (#843; LAYOUT "src/missions"; `-- --world=valley --mission=<m>`, bridge `moment <m>
  set_up=1`): camp, hideout, cabin; Joe is `CompanionBrain`. Whole: `test_no_justice_whole.gd`. #1848: the camp never
  waits silently, Joe faces you (`turn_toward`) and gives way (`_give_way_step`), a gun answers only after his ask,
  every ending closes (`endings`: lines, ride home, `next`, `nojustice.over`). #1865: Joe never fired on a man who'd quit
  (they bled out); a quit man's death is said and kept (`nojustice.quit_dead`/`quit_shot`, town line `kett.quit_shot`
  PROPOSED); the shack's door prompt says where (`door_where`, again while lost, Joe says it). Open: the hideout fight's
  hard (C8); the ride cards' 5 s under #1845's rule; HUD prompts ("E: sit down") write over story prompts; words PROPOSED.
- **Townsfolk** (#850; `docs/briefs/townsfolk.md`): steps 2-10 done; step 11's gate (#1162) Sean plays (#1208). Open:
  react.fight*, body_child, kett.meal untriggered; nobody carries the body.
- **The law's verbs** (#1433, `TownLaw`): lines PROPOSED; unjudged on screen.
- **Small happenings** (#993, `TownHappenings`; LAYOUT "src/people"): a dispute and a minor theft, at most two an
  evening; lines PROPOSED. Open: `goods` only by day, untried in the valley; no townsman resists the deputy.
- **The manners list** (#1274; `config/manners.json`, `TownManners`, `MannersAct`; LAYOUT "src/people"): each sensed,
  answered by temper or regard (`rude` capped at wary), saved. Open: mud dormant in saloon B; row 10 not built.
  Seat refusals: `PlayerSeat.why_not`; bridge `cards accuse [MAN]`; bench `ans_trace`.
- **The real card game** (#1294, #1483 `TableCheat`): unjudged on a real screen. Open: no tells; nobody draws over a hand.
- **A hole you shot in the saloon** (#1495, `ShotHoles`): told the next evening. Open: only saloon B's room.
- **The opening** (#1845; `SheriffOnRoad`): pressed kneeling at the wound (`_looks_at_wound`, `claim_e`); the doctor
  follows him (`_doctor_follow`), holds his door (`PlayerCarry.door_open_for`); end card waits (`Act.card(wait)`; the
  read floor opt-in, `read_pace`); lines stack till read (`PlayerWounds._show`). Open: the cot, the knot (#1872).
- **Combat** (C1-C9): C1-C4 done (faults #1459); Sean's card waits (#1460). Traps: `--jobs=3`; frames need `--wallclock`.
- **Sixty people** (#1323, `docs/briefs/sixty-people.md`; steps 1-19 done): the frame doesn't fit 14 at Sean's even
  empty (render CPU ~7); caps wait on #1783; E after the slice (#1784). Trap: A/B in one game (1.4× drift).

## Systems the slice leans on
- **Harlan's notebook and watch** (#1847, `Notebook`, `config/notebook.json`; LAYOUT "src/player"): an entry a beat,
  written when the facts hold, cued on top held till read (`Cues.read_s`), J opens it; lines PROPOSED. Open: the blind
  run to the funeral (two runs stalled on the T clock left at x180, #1873's door and prompts); no entry for the
  sheriff's clue; `cards_again` told once only.
- **Stairs** (#1733, `test_stairs_walk.gd`): the ramp clears the nosings; `_step_up` for steps only; `_stoop` under
  low beams. Boxed-in stairs (stage steps at the gallery rail, the hotel's back stair, roof/tie over two heads): #1752.
- **Saving by sleeping** (#1154; LAYOUT "src/save"): `SaveGame`, `PlayerSleep` (E at a bed: 06:00, saved), `ContinueCard`;
  a hurt man indoors stays hurt (`ValleyFolk.kept`); kit props' contents kept (#1315). Open: the doctor doesn't tend a
  laid-up man; Harlan's bed (#1126).
- **Saving by sleeping** (#1154; `docs/briefs/saving.md`, LAYOUT "src/save"): `SaveGame`;
  E at a bed sleeps to 06:00 and saves (`PlayerSleep`); `ContinueCard` at a plain start. A hurt man indoors stays
  hurt (`ValleyFolk.kept`); a kit prop's contents are kept (#1315); a load goes on as carried on (#1430). Open: the doctor doesn't tend a laid-up man; Harlan's bed (#1126).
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
- **No stutter** (#1624, #1812, `ShaderWarmup`; `experiments/stutter_lab/`): no surface compile in play for the first shot,
  fire, glass, blast; the guard boxes what nothing else drew (`last.guard`). Left: `world` 19 s cold.
- **Leak check** (#1326, LAYOUT "tests"): leaks fail by name; dials back in `after_all()`; a new static holding world
  state is cleared in `GameReset.clear_world` (#1584). Left: #1332.
- **Lines by their facts** (#1529, `test_wrong_lines.gd`; LAYOUT "src/people"): a wording's `need`, `{Whom}`,
  `TownNews.not_down`, ctx `grim`, `FetchHelp.road_name`, `covered`. Missing: a plain pot wording (#1385).
- **The old street** (#1753): `config/old_street_callers.json` may only shrink.
- **A render's region** (#1615, `ValleyRegion`): `--region=<place>[,r]` builds only what's near.
- **Balls into walks and men** (#1459): items 3-10 open (after the slice). Cody holds fire with a man in his line (#1775).
- **Footfall** (#1760, #1789; LAYOUT "src/render" Footfall): `tools/footfall.sh --days=100` (~2 min) re-bakes every
  floor; re-run after rooms, furniture or routines change. Open: grainy where few walk.

## Open problems
- **The mission critic** (#1853, #1860; `tools/playtest.md`, `tools/pod_play.py`, starts `tools/play_starts/`): a blind
  agent plays an act live on the GPU pod, every choice replayed, 30 min, `--max=40`, ~$0.10 a run. Sean (#1858, #1860):
  a few acts a night in turn, not yet set up. Trap: GPU render queues behind main's builds for runners.
- **The valley's people tests** (#925): sample odds by starts shifted a few frames (#1248).
  Traps: `intersect_shape(q, N)` on `Layers.WORLD` counts standing members; CI draws differently (#1094).
- **The nightly** (#863, `nightly.yml`): soaks, smoke legs, the suite shuffled, saloon B's gate (#1667, noisy: #924,
  #1815); red opens `nightly red`. Traps: a `.gdignore` drops its folder from the pack; a `route_to_point` or `Cover.find`
  in a tick goes stepped (`step_shared`); the soak's "stuck" reads `tactic == MOVING`; the Windows smoke uses `7z`.
- **The nightly** (#863, `nightly.yml`): soaks, smoke legs, the suite shuffled, saloon B's gate (#1667); red opens
  `nightly red`. The town soak's node rule leaves the rubble out (#1366). Trap: a `.gdignore` drops its folder from the pack.
  Saloon B's gate (#1867): its scale is `yardstick.gd` (fixed work, not the game's people). A spike: the gate names
  the slowest outlaw tick and his decision; `test_brain_tick_work` caps a tick's asks. Soak "stuck" = `tactic == MOVING`.
  The Windows smoke unpacks with `7z` (the runner image has no `unzip`, #1815).
- **CI security** (#1583, LAYOUT "CI"). PR bot (#1592): pr_current on a schedule, pushes only with `PR_BOT_TOKEN`
  (else asks the session); pr_red sweeps held/green-unmerged PRs.
- **The plugin's .so** (#1732): the GPU pod and release are built in `ubuntu:22.04` (`max-glibc`).

## Traps
- A collapse that changes with test order: Jolt solves in body-id order and reuses freed ids, so bodies made and freed
  before shift it (#1357's `_churn`; #1755: 200 freed flipped the hotel's gallery). Look for a knife edge in the setup.
- A man down for no reason: log his `take_blow`s. "Blocker" is his body's capsule, not a limb (#1364).
- A red only CI shows: `python3 tools/run_shard.py --replay-shard=K --run=<id>` (#1412, `--repeat=N`); alike to the
  digit: a walker loop or a wall clock (#1568); green here every time: CI's glibc sends a chaotic fall elsewhere (#1676).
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
  Drawn valley: not here (lavapipe dies); on the GPU pod, `tools/pod_play.py` (#1853, the-dev-bridge.md).
- **The Colt in first person** (#1455, `docs/briefs/fp-view.md`): dials in `RevolverViewmodel`, `HandModel`; #1570 waits on Sean.
