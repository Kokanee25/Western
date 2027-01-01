# The Rust structure core against today's main (#2321, step 1: the study)

2026-12-31, gameplay. Nothing in `src/` changed. The short of it: **the core's load sums are Western's
analysis to the last digits and about 65 to 100 times as fast; its failures and fragments match ours for
a released corner. It is not a memory saving as written, and it is a part of the simulation, not the
whole of it**: no member ever falls for want of support, nothing falling breaks anything, and its shots
know three woods. So step 2 as the issue words it ("the core becomes the plugin's structure simulation")
can't be done by dropping it in; the plan at the end brings in the part that matches and is worth having.

## What was read and run

- **The core:** `Kokanee25/SaltCreekEngine` at `5fb49e97` (PR #29, merged): `simulation/src/western/`
  `import.rs`, `load.rs`, `shots.rs`, `debris.rs`, `mod.rs`, `tests.rs` (about 1,050 lines),
  `examples/western_scale.rs`, `docs/WESTERN-SCALE.md`, `docs/OCCIDENTAL-EXPORT.md`. Built here; its own
  tests: **4 passed, 0 failed** (`cargo test --release --locked -p saltcreek-sim --lib`).
- **The private export isn't in either repository** (only its format is described), so the comparison
  was written again here from the format: **`tools/structure_core/`** (`run.sh`; README there). A capture
  (`capture.gd`, `capture_lib.gd`) builds one building from today's main as the valley does (the settle
  queue, deterministic), writes the export and then runs each scenario in Godot on a fresh build; a small
  Rust host (`host/`, the core as a git dependency at that commit, none of its code copied in) reads the
  export, runs the same scenario in the core and compares. The tables are built from those reports.
- **Buildings:** saloon B (the Occidental), the hotel and the barber's.
- **Scenarios:** the loads at rest; six balls (the core's one ball: 14.6 g, 260 m/s) at one member of each
  of six kinds; **a corner released** (the 25 grounded members nearest one corner lose the ground); **a
  far corner** (60 at the opposite corner); **a forced break** (`break_member` on a member a ball met);
  **the only support broken** (the member that is the one support of the most others).

## The table (`tools/structure_core/run.sh saloon_b hotel barber`, main 6213905a, no errors in a log)

| | Saloon B | Hotel | Barber's |
|---|---|---|---|
| Members, bearings | 7,027, 43,867 | 15,697, 122,294 | 2,554, 22,705 |
| **Loads at rest:** members off by 0.0001 N or more | 0 | 0 | 0 |
| worst difference in a load (N) | 0.0000032 | 0.000073 | 0.00000000002 |
| members whose use differs by 0.000001 or more | 0 | 0 | 0 |
| the ground's load (N), the same in both | 2,350,026.91 | 3,769,692.68 | 604,380.58 |
| **Corner (25 released):** failures, Godot / core | 90 / 90 | 90 / 90 | 90 / 90 |
| in the same order | 90 | 90 | 90 |
| on the same tick (worst gap, ticks) | 49 (2) | 26 (44) | 26 (43) |
| bearings lost, Godot / core (differing) | 2,181 / 2,181 (0) | 2,598 / 2,598 (0) | 2,505 / 2,505 (0) |
| fragments, Godot / core (matched) | 145 / 145 (145) | 127 / 127 (127) | 132 / 132 (132) |
| still standing wrongly when Godot stops: over their limit, with nothing under them | 67, 549 | 96, 549 | 50, 478 |
| **Forced break:** failures, bearings lost, fragments | the same (1, 14, 2) | the same (1, 5, 2) | the same (1, 2, 2) |
| **Shots:** balls the same from end to end | 3 of 6 | 1 of 5 | 2 of 6 |
| hits matched / differing | 9 / 1 | 2 / 2 | 4 / 3 |
| balls that met what the core hasn't | a glance, glass | the ground, glass | glass |
| **Far corner:** released | 60 | 60 | 36 |
| failures, Godot / core | 126 / 125 | 430 / 63 | 2,398 / 38 |
| in the same order from the start | 107 | 63 | 38 |
| fragments, Godot / core | 182 / 179 | 129 / 124 | 76 / 74 |
| **Only support broken:** failures, Godot / core | 37 / 1 | 60 / 3 | 39 / 2 |
| fragments, Godot / core | 13 / 2 | 5 / 4 | 9 / 3 |
| **The core's bytes a member** (building and state) | 824 | 948 | 1,035 |
| **The loads from the top**, core / Godot (ms, here) | 4.7 / 453 | 19.4 / 1,289 | 2.3 / 228 |
| The core's worst tick in the corner's fall (ms, here) | 0.54 | 6.96 | 0.95 |

Matched fragments agree in size to 0.0012 mm, place to 0.0005 mm, mass exactly, turn to 6e-8, speed to
8.4e-8 m/s and spin to 1.8e-7 rad/s. The full table (every row, the first differences by name) is what
`run.sh` prints; it is posted on #2321.

**Against ChatGPT's figures** (build 9079: 7,025 members, 43,864 bearings, 90 failures, 2,038 lost
supports, 159 fragments): main has two more members and three more bearings since; the corner it
released isn't known here, so the lost supports and fragments are another corner's. The 90 is not a
coincidence, see "A finding about Western" below.

## What matches

- **The load solve is Western's `StructuralAnalysis`** for timber: 25,278 members in three buildings, no
  member's load off by a ten-thousandth of a newton, no member's use off by a millionth, the same ground
  load. The beam, the groups a member's load is shared among, the compression and bending checks and the
  order of the overloaded (ties to 1e-9, then by id) are the same sums.
- **A released corner and a forced break:** the same members fail in the same order, the same bearings
  are lost, and each snapped member's pieces leave with the same size, mass, place and motion: the core
  resumes Western's random stream from where the build left it and draws in the same order.
- **A ball through framing or weathered pine** (the two woods the core has numbers for): the same entry,
  exit and energy to 0.01 J.

## What doesn't

1. **Members with nothing under them never fall.** Western drops what has lost its load path (`_drop`,
   up to 40 a round, those that touch as one body). The core has no such rule: with the only support
   broken it stops at 1 to 3 failures where Godot has 37 to 60, and at the far corner of the barber's it
   has 38 where Godot has 2,398 (the building comes down). The corner and forced-break cases match only
   because nothing in them is dropped before the stop.
2. **Nothing falling breaks anything.** In Western a falling piece that strikes a member hard enough
   breaks it (`_on_rubble_hit`), and bodies, kicks and blasts do the same; these call back into the
   structure between rounds. The core ends at the launch, so any fall long enough to land on something
   parts from it. Saloon B's far corner parts at failure 107 (a stone flag of the cellar goes in Godot;
   the core has no masonry rule and no contact, and the capture doesn't say which of the two it was).
3. **When a round lands.** The order matches; the tick doesn't once more than a few members are dirty
   (the hotel's corner: 26 of 90 on the same tick, the worst 44 ticks apart). The core's rule (the next
   round `1 + members/200` ticks on) is the small case of Western's queue, which spreads the analysis
   over frames by member count and, outside the deterministic mode, by the clock. The core also takes
   one round at once on the tick of a break; Western does that only with its analysis finished and few
   members dirty.
4. **Shots.** The core knows framing (55 J/cm), weathered pine (42) and "anything else" (120). Western's
   table has twelve woods: the saloon's cornice (`dark_trim`, 70) takes 291 J from a ball in Godot and
   all 387 J in the core; the hotel's and barber's painted siding (42) differs on every hit. The core
   has one ball, no glance off a face, no glass, nothing that isn't this building's member (props, the
   ground, people, another building), and its hole is a round bore: a holed member's use after the shots
   is 5 to 40% off Western's, which reads the carved voxels (and takes the lost wood off the weight).
   The core also runs a round on the shot's tick; Western marks the member and waits its turn.

## Everything Western does that the core doesn't

| What | In Western | In the core |
|---|---|---|
| Fire's char | Char thins the section (twice the depth) and the weight; a member burnt through weighs nothing and never snaps; burning members are checked again every `settle_every` (`fire_system.gd`, `StructureMember`) | Nothing: the importer refuses a damaged member |
| Glass | Each pane a member; a ball, blast, fire or break shatters it; its weight and bearings count | A box like any other; a ball is stopped by it as by wood |
| Hinged members | A kit prop's lid changes its bearings as it opens (`rest_on`, `stop_resting_on`) | The bearings are fixed at import |
| Doors | Leaves are members that are posed without re-solving; a kick has its own hold and hinge model and makes its own pieces | Nothing |
| Props | Each kit prop is a structure of its own (balance, tipping, joints, contents); a man sitting is an extra load on the seat | The importer refuses any extra load |
| Trains and bridges | Axles as point loads; the trestle's own clumps, drops, spikes and save | Nothing |
| Masonry | Its own check (bearing and bond), whole stones dropped several a round | Timber's rules only (34 to 346 masonry members in each building were read as timber for the study) |
| Blast cuts | A cut makes two new members and re-links them in the graph | The members are fixed at import |
| Bodies and falling timber | Break a member by energy, outside the load solve | Nothing |
| Dug ground, ageing | A member loses the ground; sag moves members after the bearings were found | Nothing |
| Bullets | Twelve woods, each gun's ball, glances, pellets, carved voxels, a concave collider after | Three resistances, one ball, a bore |
| Save diffs | Broken, cuts, holes, char, dents, cracks, rubble's poses; a load starts the settle again from the top | No state can be written or read (holes, broken, the random stream's place, rounds waiting) |
| The light's look-ups | The room light, the sun's shafts, sight, cover and smoke read members' material, kind, shape and holes, and listen for `member_broken` | Nothing of a member's look; only its box |
| Members at rest as rows | `MemberRows`, `StructureCell`, `StructureSleep`, `TownMemory`: the analysis already reads rows | Its own copy of every member |
| The drawing | Batches, shadows, `unbatch` on a break | Nothing |

None of these is a fault in the core: it was written to match one export of one building at rest, and
it does. They are the size of the job if it were to be the whole simulation.

## Memory and speed

- **Speed is real.** The loads from the top, 65 to 100 times as fast as the GDScript analysis (the
  hotel 19 ms against 1.29 s; in the game that 1.29 s is spread over frames or a worker, which is why a
  big building's rounds land many ticks apart). A round after a break is under a millisecond in saloon
  B and the barber's; the hotel's worst tick was 7 ms, so it would still be spread or run off the main
  thread (structures have 1.0 ms a frame).
- **Memory is not.** The core keeps 0.8 to 1.0 KB a member. For the same facts Western, since #2209,
  keeps about 0.15 KB of packed graph, about 0.15 KB of row at rest, the loads handed down (about
  0.24 KB in the hotel) and 25 bytes of results. What a member costs in Western (the hotel: 6.6 KB at
  rest, 11.6 KB whole) is nodes, meshes and collision, which the core doesn't touch. "830 bytes a
  member, 50 Occidentals in 278 MB" is the core alone with nothing drawn, collided with, shot through
  by the game's guns, burnt or saved. **Bringing the core in gives back no memory by itself;** the
  issue's 2 to 4 KB live comes from near buildings resting as rows with nodes only for what moves,
  which is town memory's own next piece and needs no new solver (it would make that piece cheaper to
  run, because waking a building re-solves it).

## A finding about Western

**The settle queue stops after 64 rounds, and one member snaps a round.** A corner of 25 gives 25 + 1
+ 64 = 90 failures in every building, which is why the saloon, the hotel and the barber's all read 90,
and why ChatGPT's figure was 90. When the queue goes idle the saloon still has 67 members over their
limit and 549 with no load path, standing; saloon B's far corner leaves 117 and 1,157. In the capture they were still there at its
end (tick 660, the queue idle): nothing looks at the building again until something marks it. The
core copies the stop. Whether a collapse should run on until
nothing is over is Sean's call (asked with the plan); it is the first thing a faster solver would pay
for, since each round's cost is what the 64 guards. (Sean's answer: it should; #2326 took the stop out.)

## The core's code, judged

Sound and small. The solve is a clean top-down pass over members sorted by stack and id, with the same
incremental update Western has. Three things stand between it and the game: it reads only its own JSON
and stops the program on a row it doesn't expect (extra load, damage, two colliders, a support that
isn't lower); it keeps a list or two a member, which is where its 0.8 to 1.0 KB goes; and nothing of its
state can be saved. The shots and debris modules are fitted to the one export and shouldn't come in.

## The plan

**Step 2, bring in the solver (after #2209 lets go of `src/structures/`):**
1. The core's load solve (`load.rs`: the beam, the groups, the solve, mark and update) goes into
   `addons/saltcreek_native/` as the analysis behind `StructuralAnalysis`'s present calls (`analyse`,
   `begin_update`, `advance`, `load_of`, `utilisation_of`, `mode_of`, `critical_t_of`, `overloaded`,
   `falling`, `ground_load`). It reads Western's packed `SupportGraph` and rows, not a JSON export and
   not its own lists, so it adds no second copy of a building.
2. What changes a member stays Western's and is handed in a member at a time: weight (char, carved
   wood), section left, the weak point, extra loads, grounded, broken. So fire, voxels, cuts, props,
   doors and dug ground go on working unchanged.
3. Masonry, the trestle's and kit props' own rules stay in GDScript and take the native result where
   they use timber's sums.
4. The settle queue, `_snap`, `_drop`, the random stream, ballistics, saves and Jolt stay as they are.
   The core's shots, debris, importer and round rule are not brought in.
5. The gate: `tools/loads_sum.gd` (15 buildings, from the top and after each break at rest) the same
   as main's to the stated tolerances (loads 0.0001 N, use 0.000001, the overloaded in the same order);
   then, in our own suite, on saloon B: a shot, a corner released, a forced break and a save and load
   mid-collapse give the same failures in the same order, the same lost bearings and the same pieces as
   the GDScript analysis, which is kept beside it until they do. `CREDITS.md` gains the core as Sean's
   in that PR, when its code first enters this repository.

**Step 3, numbers:** structures' ms in saloon B and in a corner's fall, the valley's load time and
peak, before and after, best-of, one game at a time. The memory guards move only if memory does.

**Two things for Sean** (#2321's `waiting on Sean` issue): whether to go on to near buildings as rows
after the solver (that is where the memory is), and whether a collapse runs on past 64 rounds.

## Not done

- Not compared: a save and load mid-collapse (the core has no state to save), fire, blast, a kick.
- The first ms column compares the core's first solve with Godot's analysis from the top, in this
  container, best of three; no frame was measured in the game.
- One run a building; the scenarios are deterministic, and were not repeated on another machine.
