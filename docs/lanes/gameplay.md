# Gameplay lane: current state

Branch `claude/gameplay-…`. Everything that isn't art, characters or props. Replace your lines at the end of a
session; no history (`docs/status/`). Under 10 KB (a test fails over 12).

## The slice's missions (LAYOUT "src/missions", "src/moments")
- **The Missions table** (#1329; `config/missions.json`, `Missions`): each act's facts in and out, asked at a plain
  start, each dawn and after a load (`--missions`; tests `Missions.forced`); a `chain` act's `near` place starts it again
  as you come back (#1621: the hideout). Played whole (#1390): `test_slice_whole*.gd`.
- **No Law** steps 1-5 done (`ValleyFolk`, `PlayerSeat`, `CardGame`, `NoLawMurder`, `SheriffDies`, `Funeral`).
  Cody isn't the red shirt (Kett); the stranger shot the sheriff (#905). **The carry (#1057):** Cody's ball through
  Earl's collarbone; `PlayerCarry`, `PlayerKnock`, `NoLawCarry`. Day 2's way in (#1525): E at a door is the man's only
  under the crosshair. Open: Earl on the floor, not the table; carry.street, morning.coat unwired.
  **The night answers you (#1284):** G warns Earl, E gets you up, a thrown glass, sat still. Open: no chair to throw.
- **The calendar** (#1943, `docs/story/CALENDAR.md`, PROPOSED): build nothing till Sean picks.
- **The dead** (#1744 `CoffinStock`, `CoffinCarry`; #1984/#1747 `BodyStages`, `Burial`; `config/body_stages.json`,
  `config/moments/burial.json`): every body the undertaker takes is kept and staged (trap, ice, shroud, coffin, the
  window one at a time); Earl buried by the funeral's clock, the rest 2 days on; `grave.<dead>` saved; told 3 days (#2003); mourners and mentions only men who know (`BodyStages.knows`, #1991; #2078 makes it the gate's `knows`). Open: lines PROPOSED. Trap:
  a burial waits for its hour (tests set the clock). **From a save** (#2016, `test_funeral_from_save.gd`): men indoors walk out by
  `ways_out` (funeral.json); with you there it waits for the widow (`widow_wait_s`); her lines and the Baron's walk
  only with her there.
- **The first night** (#810; `RoomMurmur`, `LoudmouthBit`): the room's talk at its men; 20:30 the Loudmouth's bit at
  the piano corner; the murder waits till you sit with a hand dealt (fallback 22:00); the bar serves (#1841). Open: the
  dancer (stretch).
- **The scripts' lines (#1060):** callbacks gated on facts. Left: `docs/scripts/CHANGES.md` (parts 8-9 wait on #1385).
- **The direction pass** (#1874, `docs/scripts/direction.md`, Script OK #1915): every beat's line in its owner, said
  again on a stall (`Stalls`, `Act.again`); the town's word (`TownDirection`: the foreman's man at dusk, the doctor at
  sundown, the barkeep closing). Traps: an again-line is `lines.<beat>_again`; R11 (no townsman says Harlan's name).
- **No Justice: steps 1-4 done** (#843; LAYOUT "src/missions"; bridge `moment <m> set_up=1`): camp, hideout, cabin;
  Joe is `CompanionBrain`; whole: `test_no_justice_whole.gd`. The arrest (#1876), wounds (`WoundAid`), walk and carry.
  The screen against what's so (#2010-#2113: `test_no_justice_{screen_truth,screen_says,down_truth,out_cold,joe_door,nj_fixes}.gd`).
  Way lines are live (`Act.prompt_live`, `PlayerWounds.retext`); Joe walked out (`joe_out_step`), the ride waits `joe_wait_s`.
  Playtest 6's fixes in (#2113): Joe out cold said, G waits a bound man behind you (`BOUND_REACH`), `fighting` need,
  the jail lock on E (`jail.lock_needs_e`; tests set it false), a ride-in card (`doctor_sees_you`), faints 2 h (`FAINT_HOURS`).
  **The stand-off** (#1887, `standoff` data): with the badge Joe walks you in and calls Kett out; held (T's "Easy.", E by
  him, between them) the crew break it; let go, one shot at Kett (`CompanionBrain.fury`); no badge, "Creep in". PROPOSED.
  Open: the doorway W-stick (not reproduced), Joe shot by you, a Kett leg ball's "down"; C8; words PROPOSED. After slice: Kett's
  "they're dead, ain't they" (#2075), the brow line, kick flicker, wall kicks, stacked lines, Joe shooting downed men.
- **Townsfolk** (#850; `docs/briefs/townsfolk.md`): steps 2-10 done; step 11's gate (#1162) Sean plays (#1208). Open:
  react.fight*, body_child, kett.meal untriggered.
- **The law's verbs** (#1433, `TownLaw`): letting a bound man go is a held E with its prompt (#1876), never an act's
  prisoner (meta `no_let_go`). Lines PROPOSED.
- **Speech** (#2056; `Speech`, `SpeechWatch`, `config/speech.json`; LAYOUT "src/people"): every line goes through
  `Speech.say` (the gate: there, alive, awake, the line's `needs`; the director: scene > violence > your word >
  happenings > ambient, a scene's cast the scene's). Needs in on every speaking path (data: `config/*_lines.json`,
  `speech.json`; a wording's own: `Speech.true_wordings`); day one and direction are checked by their callers. The hideout's and funeral's cast: `Act.claim_cast`; Harlan's shouts: `PlayerWounds.own_say`.
  **`knows`** (#2078, `test_speech_knows.gd`): a man says only what he saw, heard or was told (`TownNews.knows`,
  `Speech.tell`, an Act's `scene_knows`); SpeechWatch's `unknowing`. Left: fire, `react.looked_away.theft`,
  `room.sheriff_dead`, the sheriff's funeral. Traps: a new speaking path calls `Speech.say`
  with a tier and a key; refused lines are in `Speech.refused`; two lines from one man in a few frames lose the second
  (`Speech.settle()`).
- **Small happenings** (#993, #2038; `TownHappenings`, `TownTrouble`, `QuickWord`; LAYOUT "src/people"): a dispute, a
  theft, pestering at the bar, a fist fight (at most two an evening); T the quick word, the man's answer from his mind.
  Trap: they stand aside for a scene with a cast (not the card table's chairs alone, #2078), No Law's first
  night and a sleep; G sat at cards is the table's. Spots under 0.56 m apart can't be walked
  back into once left (no man gives way to another, #2078). Lines PROPOSED. Open: no pad button of its own; `goods` untried in the valley; #2038's part 2 after the slice.
- **The manners list** (#1274; `TownManners`): open: mud dormant in saloon B; row 10; a wreck counts only if the barkeep
  sees it. Answers fit the deed (#1677, `test_answers_fit.gd`).
- **Cards** (#1294, #1483): open: no tells, no draws.
- **The opening** (#1845, #1869; `SheriffOnRoad`): re-bake both valley bakes after any valley.json edit. Open: the
  doctor's on his round till noon; no horse rearing at the shot.
- **Day 1's supply run** (#1850, #1944, #1970; `DayOne`, `config/day_one.json`, lines `docs/scripts/day_one.md`): the
  sheriff's ask, the foreman's man and the editor come up to you; Hollis, Hiram, the barber's bath; Z sat to 19:30.
  Lines PROPOSED. Open: no pad button for Z; stand-in men.
- **Combat** (C1-C9): C1-C4 done; card #1460. Traps: `--jobs=3`; frames `--wallclock`. **Sixty people**: caps #1783.
  **Saloon B at night** (#2145): people ~3.1-4.6 of 4.0, "else" ~3-4 of 1.0 (#2159); `perf_bench --gate`, nightly.

## Systems the slice leans on
- **Controls** (#1868; `Controls`; LAYOUT "src/player"): E only interacts, F kicks, V shoves,
  held Tab looks toward an unseen loud sound (`PlayerNoiseLook`); test keys Ctrl + a letter, only in a debug build or
  with Esc's "Test keys" box (#1873, `Controls.debug_keys`). A line's floor: `PlayerWounds.floor_s`. Open: pad layout.
  A key's hint: its own line under the talk (#1985). Ctrl+T's fast clock stops at a story's start (#1985).
- **Guns carried on the move** (#1885; `GunCarry`, `config/gun_carry.json`). **Locomotion** (#1911-#1961;
  `docs/briefs/locomotion.md`): round 4's blind A-D presets (Ctrl+6). Open: Sean picks (`round4_key.json`), film 1, a jog key.
- **Never stuck behind a man** (#1939; `PlayerGiveWay`, `config/give_way.json`; LAYOUT "src/player"): men stood in your
  path step aside, you squeeze round, a held-forward nudge. Open: a walking man isn't stopped for you; numbers PROPOSED.
- **Doors** (#1883, #1995; `Doors`, `DoorLeaf`, `config/doors.json`): leaves swing, lock by hours, save; a leaf under
  45° is ajar (`Doors.ajar`). Open: keys can't be taken; saloon B's corner pair isn't a leaf.
- **Try** (#2091, a README a folder): `fps` (`--fps-rig`), `doorkick`, `walks`, `gore`, `brawl` (#2141: holstered,
  fire/aim punch, both grab, feet drive, Space throws; the place decides). Open: Sean's word (#2101).
- **Kicking doors in** (#1882-#1954; `DoorKick`, `WoodFracture`, `DressTear`). Open: recordings. Trap: `wait` counts frames.
- **A shot board's look** (#2020, `CarvedSkin`). Open: a turned member's hole walls are its box's.
- **Harlan's notebook** (#1847, #1886; `Notebook`, `NotebookPage`, `config/notebook.json`; LAYOUT "src/player"): entries
  written when facts hold, cued till read; J brings up the 1881-diary book (#1903: N.B., pencilled time); lines PROPOSED.
  Open: the blind run to the funeral (#1873); no sheriff's-clue entry.
- **A load** (#2001, #2016): nothing while `SaveGame.load_waits()`; a scene takes the living actor
  (`FolkRoster._take_live`); a scene's E isn't the bed's (`PlayerSleep.scene_has_e`). Saves: `tests/saves/`.
- **Saving by sleeping** (#1154; LAYOUT "src/save"): `SaveGame`, `PlayerSleep`, `ContinueCard`. Open: Harlan's bed (#1126).
  Trap: the valley's `apply` under 1.5 s (`test_save_game`; #2081: 0.84 s, mostly a blast's ground tiles and carved skins).
- **The valley** (#467, `config/valley.json`, `tools/valley/`; LAYOUT "src/world/town_layout.gd"): a plain start is
  the valley (`Settings.world_for`, #1098); script runs and the bridge keep the town.
  No Law's night is in saloon B's bar room (#1230; `ValleyFolk.floor_under` for its floor).
- **Scenes that hold their cast** (#1050, `SceneHold`; LAYOUT "src/people"): not the hideout or the funeral.
- **One cast between the acts** (#1526, `test_cast_holds.gd`): open: the dead aren't in the undertaker's; a save between
  days 1 and 2 loads the folk's own sheriff.
- **The room walker** (#1849; `docs/walks/README.md`): `test_walk_rooms.gd` vs `config/walk_rooms.json` (remake with a room).
- `test_valley` fails past 80% of `max_bodies` (#1327); a new world static is cleared in `GameReset.clear_world`.
- **Footfall** (#1760): `tools/footfall.sh --days=100` re-bakes floors after rooms, furniture or routines change.

## Open problems
- **The mission critic** (#1853; `tools/pod_play.py`): ~$0.10 a run. Open: step 3's blind run (#1863); SECURE pods' uploads stall.
- **The valley's people tests** (#925): odds by shifted starts (#1248); CI differs (#1094).
- **The nightly** (#863): soaks, the continuity soak (#2078: no fire in the valley;
  tooth and nose wait on #2028), smoke legs, shuffled suite, saloon B's gates (#1667, #2145); red opens `nightly red`. Traps: `.gdignore` drops its folder from the pack; a tick's `route_to_point` goes stepped
- **The mission critic** (#1853; `tools/pod_play.py`): ~$0.10 a run. Open: step 3's blind run (#1863; `opening-6` died loading, cause unknown).
- **The valley's people tests** (#925): odds by shifted starts (#1248); CI draws differently (#1094).
- **The nightly** (#863, `nightly.yml`): soaks, the continuity soak (#2078: no fire in the valley;
  tooth and nose wait on #2028), smoke legs, shuffled suite, saloon B's gate (#1667); red opens `nightly red`. Traps: a `.gdignore` drops its folder from the pack; a tick's `route_to_point` goes stepped
  (`step_shared`); Windows smoke unpacks with `7z` (#1815); soak "held" is `StructureMember.held_nodes()` (#924);
  a man who can't leave tries another way, then sits 90 s (`_leave_failed`, #924); a stuck line names what blocks him.
- **CI security** (#1583, LAYOUT "CI"); the PR bot (#1592) needs `PR_BOT_TOKEN`, not set (#2014).

## Traps
- A fall that changes with test order: Jolt's history (#1357, #1755); a test puts you in it held (#2146).
  A man down: log `take_blow` (#1364).
- A red only CI shows: `tools/run_shard.py --replay-shard=K --run=<id>` (#1412); never `--help` (it runs all).
- E is `interact`, never `shove` (V, #1868), in tests and scripts (`key E`, #1970). E's reach: carry 1.4 m, knock 1.8 m; indoors `floor_under`, not `ground` (#1726).
- A `-s` script can't build a structure (autoloads): probe through a test or the bridge; it must `load()` GameQuit.
- Never measure two games at once. `--deterministic` keeps the workers' merges off: threaded crashes need runs without it.
- After merging main: `godot --headless --import` (a new class_name breaks every script). A `.gd` copy under `build/`
  takes over its `class_name`: keep backups outside the project.
- Valley tests at night: `-- --no-murder`; a rifle drawn on Main Street sets the gang off (use the rope range).
- `bridge.py start` is the old town unless `--game-args=--world=valley` or a `--mission=`; clock held (`clock on`).
  Drawn valley: not here (lavapipe dies); on the GPU pod, `tools/pod_play.py` (#1853, the-dev-bridge.md).
- **The Colt in first person** (#1455, `docs/briefs/fp-view.md`; #1570).
