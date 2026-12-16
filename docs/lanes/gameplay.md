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
- **The undertaker's** (#1744 `CoffinStock`, `CoffinCarry`; #1984 `BodyStages`, `config/body_stages.json`): coffins are stock; Earl's
  body kept and staged (trap, ice, shroud, pine box, the window to the funeral's morning, buried), saved facts `body.<dead>`;
  passers-by remark; "no place for you" by respect. Open: #1747 (every body); lines PROPOSED.
- **The first night** (#810; `RoomMurmur`, `LoudmouthBit`): the room's talk at its men; 20:30 the Loudmouth's bit at
  the piano corner; the murder waits for you sat with a hand dealt (fallback 22:00); the bar serves till it runs (#1841). Lines PROPOSED. Open: the dancer
  (stretch).
- **The scripts' lines (#1060):** callbacks gated on facts. Left: `docs/scripts/CHANGES.md` (parts 8-9 wait on #1385).
- **The direction pass** (#1874, `docs/scripts/direction.md`, Script OK #1915): every beat's line in its owner, said
  again on a stall (`Stalls`, `Act.again`); the town's word (`TownDirection`: the foreman's man at dusk, the doctor at
  sundown, the barkeep closing). Open: the stand-off (#1887). Traps: an again-line is `lines.<beat>_again`; R11 (no townsman says Harlan's name).
- **No Justice: steps 1-4 done** (#843; LAYOUT "src/missions"; bridge `moment <m> set_up=1`): camp, hideout, cabin;
  Joe is `CompanionBrain`; whole: `test_no_justice_whole.gd`. Every ending closes (#1848, `endings`). **The arrest**
  (#1876): bound in the storeroom, led out, walked to the gang's horses, the ride's card. Kett's and Joe's wounds
  (#1957-#1980, `test_no_justice_{leftovers,loose_ends,fight_leftovers,kett_faults}.gd`): wounds run on over the ride;
  your hands on Kett or Joe (`WoundAid`) bind them, said; never through a wall (`PlayerCarry.reach_clear`); Kett's
  death said at once, and once he's dead only a man still fighting holds the fight's end. Open (the #1980 playtest): "E: take
  him up" hard to find over Kett legs shot; stuck in the shack's doorway; Kett still carried after the ride; C8; words PROPOSED.
  Joe is `CompanionBrain`; whole: `test_no_justice_whole.gd`; every ending closes (#1848). The arrest and after (#1876,
  #1953, #1957, #1966, #1975; tests `test_no_justice_{arrest,after,leftovers,fight_leftovers}.gd`): the storeroom, the
  walk to the picket line, the ride's card; "quiet" held by any man still up (`still_up_in_it`). Open: C8 (fight hard);
  Kett on a horse and in a cell are cards; words PROPOSED.
  Joe is `CompanionBrain`; whole: `test_no_justice_whole.gd`. Every ending closes (#1848, `endings`); a quit man's
  death is kept (#1865). **The arrest** (#1876, `test_no_justice_arrest.gd`): bound in the storeroom Kett's led out
  (`store_way`, `OutlawBrain.lead_through`); taken, the walk to the gang's picket line (`horses`), then the ride's card;
  Joe dressed gets up `joe_up_s` on (`Physiology.brace`). Leftovers fixed: #1953, #1957/#1966, #1975 (`test_no_justice_*`:
  `still_up_in_it`). Open: C8 (fight hard); Kett on a horse and in a cell are cards; words PROPOSED.
- **Townsfolk** (#850; `docs/briefs/townsfolk.md`): steps 2-10 done; step 11's gate (#1162) Sean plays (#1208). Open:
  react.fight*, body_child, kett.meal untriggered; nobody carries the body.
- **The law's verbs** (#1433, `TownLaw`): letting a bound man go is a held E with its prompt (#1876), never an act's
  prisoner (meta `no_let_go`). Lines PROPOSED.
- **Small happenings** (#993, `TownHappenings`; LAYOUT "src/people"): a dispute and a minor theft, at most two an
  evening; lines PROPOSED. Open: `goods` only by day, untried in the valley; no townsman resists the deputy.
- **The manners list** (#1274; `TownManners`): open: mud dormant in saloon B; row 10; a wreck counts only if the barkeep
  sees it. Answers fit the deed (#1677, `test_answers_fit.gd`).
- **The real card game** (#1294, #1483 `TableCheat`): open: no tells; nobody draws over a hand.
- **A hole you shot in the saloon** (#1495, `ShotHoles`): told the next evening. Open: only saloon B's room.
- **The opening** (#1845, #1869; `SheriffOnRoad`): 10:00 at his porch basin, jobs at the cabin's use points (state
  `home`), the shot as he sets out (`_fire_shot`, a real report; `shot_now` skips it); one road (`harlan_lane` gone:
  re-bake both valley bakes after any valley.json edit); town ~noon (`straight_run_hours`). The wound pressed kneeling
  (`_looks_at_wound`); the doctor follows and holds his door; the cot (#1872, `SheriffDies.lay_on`). His hail and every
  call shown as heard give Tab his place (#1873, `PlayerNoiseLook.hear`). Open: the doctor's on his round till noon; no
  horse rearing at the shot.
- **Day 1's supply run** (#1850, #1944, #1970; `DayOne`, `config/day_one.json`, lines `docs/scripts/day_one.md`): the
  sheriff's ask, the foreman's man and the editor come up to you; Hollis, Hiram, the barber's bath; Z sat to 19:30; the
  notebook's list struck by `run.*`. Lines PROPOSED. Open: no pad button for Z; stand-in men.
- **Combat** (C1-C9): C1-C4 done (faults #1459); Sean's card waits (#1460). Traps: `--jobs=3`; frames need `--wallclock`.
- **Sixty people** (#1323): render CPU ~7 at Sean's; caps wait on #1783.

## Systems the slice leans on
- **Controls** (#1868; `Controls`, `tests/test_controls.gd`; LAYOUT "src/player"): E only interacts, F kicks, V shoves,
  held Tab looks toward an unseen loud sound (`PlayerNoiseLook`); test keys Ctrl + a letter, only in a debug build or
  with Esc's "Test keys" box (#1873, `Controls.debug_keys`). A line's floor: `PlayerWounds.floor_s`. Open: pad layout.
- **Guns carried on the move** (#1885; `GunCarry`, `config/gun_carry.json`). **Locomotion** (#1911-#1961;
  `docs/briefs/locomotion.md`, `config/locomotion.tres`): seven layers, 1-5 first pass; round 4's blind A-D presets
  (`experiments/locomotion/presets/`, Ctrl+6 cycles them). Open: Sean picks (`round4_key.json`), film 1, a jog key.
  Trap: two GPU films a run (the 130 min limit).
- **Never stuck behind a man** (#1939; `PlayerGiveWay`, `config/give_way.json`; LAYOUT "src/player"): men stood in your
  path step aside (a doorway: back out), you squeeze round a man at 0.6 pace, a held-forward nudge (no `shove` deed;
  the third in 90 s `rude`). Open: a walking man isn't stopped for you; numbers and grumbles PROPOSED.
- **Doors** (#1883; `Doors`, `DoorLeaf`, `PlayerDoors`, `config/doors.json`; LAYOUT "src/structures"): every valley
  leaf swings, latched or locked by hours, saved; E opens/shuts. Open: the jail's cage doors; keys can't be taken.
- **Kicking doors in** (#1882-#1954; `DoorKick`, `WoodFracture`, `DressTear`; `doors.json` "kick"): a slow, heavy beat;
  one crack that grows; only the hold breaks; any wood cracks; a dressed board split through tears its baize. Open: the
  recordings. Trap: `wait` counts frames.
- **Falling on furniture** (#1962; `KitProp.take_landing`, `test_fall_on_furniture`): by how hard he lands (chair breaks
  by ~4 m/s; card table cracks, splits and tears ~3, smashes 4.5+). Trap: Jolt's contact impulses read ~2x.
- **Harlan's notebook** (#1847, #1886; `Notebook`, `NotebookPage`, `config/notebook.json`; LAYOUT "src/player"): entries
  written when facts hold, cued till read; J brings up the 1881-diary book (#1903: N.B., pencilled time); lines PROPOSED.
  #1944: `next_by`; the rescue held by `nolaw.carry`/`nolaw.up`; nothing written while `SaveGame.load_waits()`.
  #1970: Earl dead while the carry's on is `earl_died_carrying`/`earl_dead_door` (no sleep till laid or left).
  Open: the blind run to the funeral (stalls on the T clock at x180, #1873); no entry for the sheriff's clue.
- **Saving by sleeping** (#1154; LAYOUT "src/save"): `SaveGame`, `PlayerSleep`, `ContinueCard`. Open: Harlan's bed (#1126).
- **The valley** (#467, `config/valley.json`, `tools/valley/`; LAYOUT "src/world/town_layout.gd"): a plain start is
  the valley (`Settings.world_for`, #1098); script runs and the bridge keep the town.
  No Law's night is in saloon B's bar room (#1230; `ValleyFolk.floor_under` for its floor).
- **Scenes that hold their cast** (#1050, `SceneHold`; LAYOUT "src/people"): not the hideout or the funeral.
- **One cast between the acts** (#1526, `test_cast_holds.gd`): open: a save between days 1 and 2 loads the folk's own sheriff.
- **One cast between the acts** (#1526, `test_cast_holds.gd`): open: the dead aren't in the undertaker's; a save between
  days 1 and 2 loads the folk's own sheriff.
- **The room walker** (#1849; `docs/walks/README.md`): CI `test_walk_rooms.gd` vs `config/walk_rooms.json` (remake it when a room is meant to change).
- **Bodies and memory** (#1327): `test_valley` fails past 80% of `max_bodies`.
- **Leak check** (#1326): a new world static is cleared in `GameReset.clear_world`. Stairs: #1733; warm-up: #1624.
- **No stutter** (#1624, `ShaderWarmup`): `world` 19 s cold; `-- --no-warmup` for bridge runs here.
- **Lines by their facts** (#1529, `test_wrong_lines.gd`): a wording's `need`.
- **Footfall** (#1760): `tools/footfall.sh --days=100` re-bakes every floor after rooms, furniture or routines change.

## Open problems
- **The mission critic** (#1853, #1860; `tools/playtest.md`, `tools/pod_play.py`): a blind agent plays an act live on
  the GPU pod, ~$0.10 a run; Sean wants a few acts a night, not set up. Trap: GPU renders queue behind main's builds.
- **The valley's people tests** (#925): odds by starts shifted a few frames (#1248); CI draws differently (#1094).
- **The nightly** (#863, `nightly.yml`): soaks, smoke legs, shuffled suite, saloon B's gate (#1667, #1867: `yardstick.gd`);
  red opens `nightly red`. Traps: a `.gdignore` drops its folder from the pack; a tick's `route_to_point` goes stepped
  (`step_shared`); the Windows smoke unpacks with `7z` (#1815); soak "held" is `StructureMember.held_nodes()` (#924);
  a man who can't leave tries another way, then sits 90 s (`_leave_failed`, #924); a stuck line names what blocks him.
- **CI security** (#1583, LAYOUT "CI"); the PR bot (#1592) pushes only with `PR_BOT_TOKEN`.

## Traps
- A collapse that changes with test order: Jolt solves in body-id order and reuses freed ids (#1357, #1755).
- A man down for no reason: log his `take_blow`s (#1364).
- A red only CI shows: `python3 tools/run_shard.py --replay-shard=K --run=<id>` (#1412, `--repeat=N`); #1568, #1676.
- A test placing you: mind E's reach (carry 1.4 m, knock 1.8 m); indoors use `floor_under`, never `ground` (the land under the floor, #1726).
- A `-s` script `load()`s the game's classes when it runs, never names them (autoloads; tools/walk_rooms.gd), GameQuit too.
- E is `interact`, never `shove` (V, #1868), in tests and playthrough scripts (`key E`, #1970). Mind E's reach (carry 1.4 m, knock 1.8 m); indoors `floor_under`, never `ground` (#1726).
- A `-s` script can't build a structure (autoloads): probe through a test or the bridge; it must `load()` GameQuit.
- Never measure two games at once. `--deterministic` keeps the workers' merges off: threaded crashes need runs without it.
- After merging main: `godot --headless --import` (a new class_name breaks every script). A `.gd` copy under `build/`
  takes over its `class_name`: keep backups outside the project.
- Valley tests at night: `-- --no-murder`; a rifle drawn on Main Street sets the gang off (use the rope range).
- `bridge.py start` is the old town unless `--game-args=--world=valley` or a `--mission=`; clock held (`clock on`).
  Drawn valley: not here (lavapipe dies); on the GPU pod, `tools/pod_play.py` (#1853, the-dev-bridge.md).
- **The Colt in first person** (#1455, `docs/briefs/fp-view.md`): #1570 waits on Sean.
