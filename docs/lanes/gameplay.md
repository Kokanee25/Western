# Gameplay lane: current state

Branch `claude/gameplay-…`. Everything that isn't art, characters or props. Replace your lines at the end of a
session; no history (`docs/status/`, the PR). Keep under 10 KB (a test fails the build over 12).

## The slice's missions (LAYOUT "src/missions", "src/moments")
- **The Missions table** (#1329; `config/missions.json`, `Missions`): each act's facts in and out, asked at a plain
  start, each dawn and after a load (`--missions`; tests `Missions.forced`); a `chain` act's `near` place starts it again
  as you come back (#1621: the hideout). Played whole (#1390): `test_slice_whole*.gd`.
- **No Law** steps 1-5 done (`ValleyFolk`, `PlayerSeat`, `CardGame`, `NoLawMurder`, `SheriffDies`, `Funeral`).
  Cody isn't the red shirt (Kett); the stranger shot the sheriff (#905). **The carry (#1057):** Cody's ball through
  Earl's collarbone; `PlayerCarry`, `PlayerKnock`, `NoLawCarry`. Day 2's way in (#1525): E at a door is the man's only
  under the crosshair; the doctor leads at your pace. Open: Earl laid on the floor, not "on the table"; carry.street,
  morning.coat and the undertaker's lines unwired; the bridge's `walk` can't route into a building's rooms.
  **The night answers you (#1284):** G warns Earl, E gets you up, a thrown glass, sat still. Open: no chair to throw.
  **The night after (#1527, #1528):** `NoLawMurder.night_over` at dawn or a sleep lets the table and its men go.
- **The first night** (#810; `RoomMurmur`, `LoudmouthBit`): the room's talk at its men; 20:30 the Loudmouth's bit at
  the piano corner; the murder waits for you sat with a hand dealt (fallback 22:00). Lines PROPOSED. Open: the trio's
  banjo has no man; the dancer (stretch).
- **The scripts' lines (#1060):** callbacks gated on facts. Left: `docs/scripts/CHANGES.md` (parts 8-9 wait on #1385).
- **The direction pass** (#1874, `docs/scripts/direction.md`): a beat sheet per act, a person saying each step and
  again on a stall; PROPOSED, waiting on Sean (#1915). Then the wiring; the stand-off at Kett's camp (#1887) is its own step.
- **No Justice: steps 1-4 done** (#843; LAYOUT "src/missions"; bridge `moment <m> set_up=1`): camp, hideout, cabin;
  Joe is `CompanionBrain`; whole: `test_no_justice_whole.gd`. Every ending closes (#1848, `endings`); a quit man's
  death is kept (#1865); the shack's door prompt says where (`door_where`). Open: the hideout fight's hard (C8); the
  ride cards' 5 s under #1845's rule; HUD prompts ("E: sit down") write over story prompts; words PROPOSED.
- **Townsfolk** (#850; `docs/briefs/townsfolk.md`): steps 2-10 done; step 11's gate (#1162) Sean plays (#1208). Open:
  react.fight*, body_child, kett.meal untriggered; nobody carries the body.
- **The law's verbs** (#1433, `TownLaw`): lines PROPOSED; unjudged on screen.
- **Small happenings** (#993, `TownHappenings`; LAYOUT "src/people"): a dispute and a minor theft, at most two an
  evening; lines PROPOSED. Open: `goods` only by day, untried in the valley; no townsman resists the deputy.
- **The manners list** (#1274; `TownManners`, `MannersAct`): each sensed, answered by temper or regard, saved. Open:
  mud dormant in saloon B; row 10 not built.
- **The real card game** (#1294, #1483 `TableCheat`): unjudged on a real screen. Open: no tells; nobody draws over a hand.
- **A hole you shot in the saloon** (#1495, `ShotHoles`): told the next evening. Open: only saloon B's room.
- **The opening** (#1845, #1869; `SheriffOnRoad`): 10:00 at his porch basin, jobs at the cabin's use points (state
  `home`), the shot as he sets out (`_fire_shot`, a real report; `shot_now` skips it); one road (`harlan_lane` gone:
  re-bake both valley bakes after any valley.json edit); town ~noon (`straight_run_hours`). The wound pressed kneeling
  (`_looks_at_wound`); the doctor follows and holds his door; the cot (#1872, `SheriffDies.lay_on`). Open: the doctor's
  on his round till noon (a knock before can find him out); no horse rearing at the shot.
- **Combat** (C1-C9): C1-C4 done (faults #1459); Sean's card waits (#1460). Traps: `--jobs=3`; frames need `--wallclock`.
- **Sixty people** (#1323; steps 1-19 done): the frame doesn't fit 14 at Sean's (render CPU ~7); caps wait on #1783.

## Systems the slice leans on
- **Controls** (#1868; `Controls`, `tests/test_controls.gd`; LAYOUT "src/player"): E only interacts, F kicks, V shoves,
  held Tab looks toward an unseen loud sound (`PlayerNoiseLook`); test keys are Ctrl + a letter. Tests press `interact`
  for E. Open: Sean confirms the pad layout (PR's sheet); no rebinding screen.
- **Guns carried on the move** (#1885; `GunCarry`, `config/gun_carry.json`; LAYOUT "src/weapons"): walk/run/kick carries
  per gun, a squeeze waits for the gun to come up. **Locomotion 1** (#1911, `PlayerTorso`, `config/locomotion.tres`): a
  torso under a steady head moves the fists and gun. Open: Sean's review; phases 2-3 (audio, braking) wait on him.
- **Doors** (#1883; `Doors`, `DoorLeaf`, `PlayerDoors`, `config/doors.json`; LAYOUT "src/structures"): every valley
  leaf swings; ways in shut on the latch, rooms' open; the store open in its hours, others locked at night (owners
  unlock); E opens/shuts, "Locked." bangs; townsfolk open and pull to; saved. Open: the jail's cage doors are lattice;
  keys can't be taken from a man yet; batwings untouched (none in the valley).
- **Kicking doors in** (#1882; `BattenDoor`, `DoorKick`, `doors.json` "kick" and "plank_doors"): plank doors (Kett's,
  the jail's, back doors) are planks, battens, a Z brace and straps; each kick bows and dents them, splits planks, bends
  the bar; it bursts into its planks (or tears off a hinge). Kett's is mission-hung (`DoorKick.hung`), not in `Doors`.
  One field bends every part (`DoorKick.field`): planks stepped and twisted, battens/brace/bar carried, never through;
  rays behind stop it (`_cast_room`). Your legs are the Studio man's (`PlayerLegs`); the boot shows at the kick's peak.
  Open: Sean judges the film (#1909).
- **Harlan's notebook** (#1847, #1886; `Notebook`, `NotebookPage`, `config/notebook.json`; LAYOUT "src/player"): entries
  written when facts hold, cued till read; J brings up the 1881-diary book (#1903: N.B., pencilled time); lines PROPOSED.
  Open: the blind run to the funeral (stalls on the T clock at x180, #1873); no entry for the sheriff's clue.
- **Stairs** (#1733, `test_stairs_walk.gd`): the ramp clears the nosings; `_step_up` for steps only; `_stoop` under
  low beams. Boxed-in stairs (stage steps at the gallery rail, the hotel's back stair, roof/tie over two heads): #1752.
- **Saving by sleeping** (#1154; LAYOUT "src/save"): `SaveGame`, `PlayerSleep` (E at a bed), `ContinueCard`; hurt men
  and props' contents kept. Open: the doctor doesn't tend a laid-up man; Harlan's bed (#1126).
- **The valley** (#467, `config/valley.json`, `tools/valley/`; LAYOUT "src/world/town_layout.gd"): a plain start is
  the valley (`Settings.world_for`, #1098); script runs and the bridge keep the town.
  No Law's night is in saloon B's bar room (#1230; `ValleyFolk.floor_under` for its floor). Payday Night: `SpecBuilding.saw_girder()` with the dancers' weight on the dance floor's boards.
- **Scenes that hold their cast** (#1050, #1069, `SceneHold`; LAYOUT "src/people"): No Law's murder, the cabin, a card
  hand's chairs, the camp, the road's doctor's, the deathbed. Not the hideout or the funeral (why: LAYOUT).
- **One cast between the acts** (#1526, `test_cast_holds.gd`): the road's sheriff becomes the town's `dying_sheriff`;
  the dead go to the undertaker's out of view; the funeral gathers from 08:00. Open: the dead aren't in the
  undertaker's; a save between days 1 and 2 loads the folk's own sheriff; the doctor doesn't tend him.
- **Bodies and memory** (#1327, `docs/reviews/2026-11-member-memory.md`): `test_valley` fails past 80% of `max_bodies`.
- **No stutter** (#1624, #1812, `ShaderWarmup`): no compile in play. Left: `world` 19 s cold.
- **Leak check** (#1326, LAYOUT "tests"): leaks fail by name; a new world static is cleared in `GameReset.clear_world`.
- **Lines by their facts** (#1529, `test_wrong_lines.gd`): a wording's `need`. Missing: a plain pot wording (#1385).
- **The old street** (#1753): `config/old_street_callers.json` may only shrink.
- **Balls into walks and men** (#1459): items 3-10 open (after the slice). Cody holds fire with a man in his line (#1775).
- **Footfall** (#1760): `tools/footfall.sh --days=100` re-bakes every floor after rooms, furniture or routines change.

## Open problems
- **The mission critic** (#1853, #1860; `tools/playtest.md`, `tools/pod_play.py`): a blind agent plays an act live on
  the GPU pod, ~$0.10 a run; Sean wants a few acts a night, not set up. Trap: GPU renders queue behind main's builds.
- **Playthrough videos** (#1855; `tools/playthrough.py`, `playthrough.yml`): on demand, 1-3 filmed runs of a chunk on
  one pod; only the opening scripted. `press shove 0.1` is E.
- **The valley's people tests** (#925): odds by starts shifted a few frames (#1248).
  Traps: `intersect_shape(q, N)` on `Layers.WORLD` counts standing members; CI draws differently (#1094).
- **The nightly** (#863, `nightly.yml`): soaks, smoke legs, the suite shuffled, saloon B's gate (#1667); red opens
  `nightly red`. The town soak's node rule leaves the rubble out (#1366). Trap: a `.gdignore` drops its folder from the
  pack; a `route_to_point` or `Cover.find` in a tick goes stepped (`step_shared`).
  Saloon B's gate (#1867): its scale is `yardstick.gd` (fixed work, not the game's people). A spike: the gate names
  the slowest outlaw tick and his decision; `test_brain_tick_work` caps a tick's asks. Soak "stuck" = `tactic == MOVING`.
  The Windows smoke unpacks with `7z` (no `unzip`, #1815).
- **CI security** (#1583, LAYOUT "CI"). PR bot (#1592): pr_current on a schedule, pushes only with `PR_BOT_TOKEN`
  (else asks the session); pr_red sweeps held/green-unmerged PRs.
- **The plugin's .so** (#1732): the GPU pod and release are built in `ubuntu:22.04` (`max-glibc`).

## Traps
- A collapse that changes with test order: Jolt solves in body-id order and reuses freed ids, so bodies made and freed
  before shift it (#1357's `_churn`; #1755: 200 freed flipped the hotel's gallery). Look for a knife edge in the setup.
- A man down for no reason: log his `take_blow`s. "Blocker" is his body's capsule, not a limb (#1364).
- A red only CI shows: `python3 tools/run_shard.py --replay-shard=K --run=<id>` (#1412, `--repeat=N`); #1568, #1676.
- A dead man rests in ~5-15 s (`HumanBody._lie_still`, #1676).
- A test pressing E presses `interact`, never `shove` (V since #1868). A test placing you: mind E's reach (carry 1.4 m, knock 1.8 m); indoors use `floor_under`, never `ground` (the land under the floor, #1726).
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
