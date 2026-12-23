# Room for the whole town, part 1: members only where they're needed (#2200)

2026-12-23, gameplay. What was measured before, what was built, what it reached, and what it didn't.
The short of it: **a building's members at rest now cost about a third less, but the town does not fit
yet.** A member's own state turned out to be a quarter of what a building costs; the rest (meshes,
the batches' arrays, furniture) is still held at rest and is the next step's.

## Step 0: where the memory was (main 4d7ef1b3, `tools/valley_memory.gd`)

The valley warmed: 4,130 MB peak, 3,548 MB of it Godot's own.

| What | MB | Share |
|---|---|---|
| Structures (854 of them, 70,634 members) | 1,279 | 31% |
| People | 617 | 15% |
| Props drawn together, the ground, the scatter, the railway, the rest of the scene | 308 | 7% |
| Still held with the scene gone (textures, meshes, sounds, scripts) | 931 | 23% |
| The engine and the autoloads before the load | 411 | 10% |
| Outside Godot's count (Jolt, the plugin, the allocator's slack) | 581 | 14% |

The structures' 1,279 MB: members' nodes and script data 460 (6.7 KB a member), meshes 492 (7.1),
each structure's own lists and materials 148 (2.1), the support graph 82 (1.2), collision 53 (0.8),
lamps and dressing 44. By building: hotel 13.9 KB a member, saloon B 19.3, undertaker 28.1, store
21.7, church 19.2, doctor 17.8, barber 21.7, jail 17.6 (kit props' members counted in). The table in
full is on #2200.

## What was built

- **`MemberRows`** (`src/structures/member_rows.gd`): a structure's plain members as rows in packed
  arrays, about 0.15 KB a row, each made again as the member its build left (`make`).
- **`StructureCell`** (`structure_cell.gd`): one static body standing for up to 32 resting members of
  a batch piece, a shape each, on the members' layers. A ray, a ball, a foot or a blast's query meets
  the cell; `Structure.resolve(hit)` makes the one member it struck and hands the hit over to it.
- **`StructureSleep`** (`structure_sleep.gd`): a structure's resting and waking, a slice a call. The
  cell is put in whole before its members go, so the building is solid throughout. A member that can't
  be a row (broken, holed, burning, hinged, listened to, a door's) stays a node. `get_member(id)`
  makes one; `get_members()` makes them all (counted: `whole_wakes`); a blast makes what its breaking
  reach covers (`wake_within`); a settle by update makes the few it needs.
- **`TownMemory`** (`town_memory.gd`, numbers in `config/town_memory.json`): the valley's buildings
  rested past 60 m of you once quiet for 8 s, made again within 45 m, nearest cells first, 0.35 ms a
  tick of structures' 1.0. A building made far from the start has its first analysis in the load and
  rests there.
- **A light's look** (`Structure.look`, used by art's room light): the member is made but kept out
  of the tree, the row still resting; the same object goes in when the board is next made a node.
- Off with `-- --no-town-memory` (the before, for measuring).

Nothing a member does changed: the same code runs on the same `StructureMember` once it's made.

## The numbers (this workspace, headless, runs in turn; `tools/town_memory_run.gd`)

| | Before | After |
|---|---|---|
| Today's valley, warmed at the crossroads: peak RSS | 4,135 MB | 4,050 MB |
| The same after a run through town: peak RSS | 4,137 MB | 4,072 MB |
| Godot's own memory standing out of town | 3,557 MB | 3,361 MB |
| The planned town (16 stand-ins, 33,372 members more): peak RSS | 4,949 MB | 4,688 MB |
| The hotel, KB a member (static) | 14.2 whole | 9.4 to 9.8 at rest |

- **How many buildings fit:** today's ten are 46 MB under 4,096. A further building costs about
  19 KB a member at rest (24 whole), so a 2,100-member shop is about 40 MB: **one more fits, not
  sixteen.** The planned town is 590 MB over.
- Why so little: of a far building's ~24 KB a member, the member's own node and script data are 5 to
  6. Its meshes, the batches' kept arrays, the furniture (kit props are structures of their own and
  don't rest yet: 22,000 members) and lamps all stay.
- The allocator doesn't hand freed memory back: RSS stays where the load left it, so the saving is
  what the load never allocates (buildings rested as they're made), not what's freed in play.
- **The run into town** (360 m at 6 m/s, 3,600 ticks): TownMemory's share 0.24 ms a tick on average,
  1.64 at worst, 2 ticks over 1 ms; no building made whole, none made a member at a time. Every member
  made on a tick, whoever asked: 5.7 ms at worst, 3 ticks over 1 ms (a light's first look into a room).
  Before the look was made cheap this was 11.6 ms. **Not yet "never over 1 ms".**
- **The bench** (valley, night, 12 townsfolk, 5 s from the load, twice in turn): structures 0.37 and
  0.45 ms with town memory, 0.26 and 0.25 without (the manager's time is in the row: `town_memory`);
  physics 0.75 and 0.88 against 0.89 and 0.58; total 4.54 and 4.89 against 4.54 and 4.59.
- **The load:** the far buildings' first analyses are now in it: 2.7 s for today's six, 9.2 s with
  the stand-ins' sixteen more. Before, they ran on a worker in the first seconds of play.
- Guards: `kb_per_resting_member_held` 10.5 (the hotel, `tests/test_member_memory.gd`);
  `town_peak_held_mb` 4,760 (the nightly, with the stand-ins). `kb_per_member_held` (a live member,
  17.5) is unchanged: that is part 2.
- Determinism: no unseeded randomness found in the building pipeline (the barber built twice
  compares equal member for member). What does vary run to run, with or without resting: where
  rubble comes to lie. The tests compare which members broke and which lie as rubble.

## What's left, in the order it would pay

1. **A resting building lets go of its members' meshes and the batches' kept arrays** (7 KB a member
   in step 0), made again from the spec with the member.
2. **Kit props rest** (22,000 members of furniture and fittings, structures of their own).
3. **The load's analyses** spread or saved with the building, to take the seconds back.
4. **Room light reads rows** without making a member (art's file), for the last ticks over 1 ms.
5. **Members as packed data while live** (part 2 of #2200): the buildings you stand among.
6. The allocator: freed memory handed back, or the peak stays the load's.
