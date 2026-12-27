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
- **A light's look** (`Structure.look`, used by art's room light): reads the board's row, none made
  (since #2209's fifteenth piece; before it the member was made, kept out of the tree).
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

## Part 2, first piece (#2209): the floor, and a board's mesh by what it's made from

**The floor, measured first** (Sean's step; `tools/town_memory_run.gd -- --world=valley --stand-ins
--no-run --floor`, `tools/town_floor_lib.gd`): the planned town's 22 far resting buildings, 56,207
members with their furniture, each stripped to what it needs to be drawn and solid (its batches'
meshes, its cells, its rows, what its analysis found, the nodes that can't rest).

| | MB | KB a member |
|---|---|---|
| The far buildings held (before this piece) | 852 | 15.5 |
| Stripped to the floor | 425 | 7.7 |
| Given back | 427 | against about 600 the town was over |

**7.7, not 4: the far buildings alone are not enough** (about 170 MB short then). The floor's
largest parts: furniture members that can't rest (78 MB: every kit member is listened to and carries
its spec), what the analyses found (53), the batches' meshes (56), the cells (43), the rows' own
dictionaries (38: `rest_metas` of a board's seed and ground for 36,000 rows, mostly the
dictionary's own weight), lamps and dressing (33), the structures' lists (30), the support graphs
(26), the props themselves (24).

**What this piece does** (`MeshRecipe`, LAYOUT "Members only where they're needed"): a board drawn
as an instance in its batch holds what its mesh is made from, at rest and live; a batch keeps only
what its shadow reads of its arrays; the box meshes' cache holds weakly; a light's look reads a
resting board's material without making its nodes (two lines of art's `room_light.gd`).

| | After #2200 | Now |
|---|---|---|
| Today's valley, warmed at the crossroads: peak RSS | 4,050 MB (4,068 today, in turn) | 3,834 MB |
| The same after a run through town: peak RSS | 4,072 MB (4,124 today) | 3,859 MB |
| Every building whole (`--no-town-memory`): peak RSS | 4,135 MB | 3,971 MB |
| The planned town (16 stand-ins): peak RSS | 4,688 MB | 4,457 MB |
| The far buildings hold, KB a member | 15.5 | 13.1 |
| The hotel, KB a member (static) | 14.2 whole, 9.4 to 9.8 at rest | 11.7 whole, 7.4 at rest |

- **How many buildings fit:** today's ten are 259 MB under 4,096; a further building of the planned
  sixteen costs about 39 MB with its furniture. **Six more fit, not sixteen.** The planned town is
  361 MB over.
- **What still stands in the way** (the far buildings' 295 MB above their floor, by the tool's
  table): the furniture's own batch meshes kept under `PropBatch`, which draws it joined (127 MB);
  the batches' kept arrays for the shadow (63); the furniture's resting members' own meshes (43);
  stone flags' and posts' own meshes, a shape each (27: 3,712 of them); the furniture's members to
  rows and cells (18); the boards a light has looked at, held as nodes a day (12); the boards'
  shadow boxes (4). All of it comes to 295 MB against 361: **still 66 MB short with every far
  building at its floor**, so the floor has to come down too (the rows' dictionaries packed is
  the cheapest 35 MB) or the live members go packed.
- **The run into town**, before and after in turn today: 8 ticks over 1 ms either way (TownMemory's
  share 3.31 ms at worst before, 2.60 after); every member made on a tick 14.4 ms at worst before,
  9.8 after. The dear ticks are a light's first look into a room (about 250 members made on one
  tick) and single steps of resting (a cell put in whole). Boards' meshes made again in the run: 3,
  1 ms in all. **Still not "never over 1 ms"**: that is the light reading rows (art's file) and a
  cell's making split.
- **The load:** unchanged (the analyses: 2.7 s for today's six, 8.5 to 10.5 s with the stand-ins).
- A mesh made again costs about 0.3 ms a shape here; a hit, cut or burning board makes its own
  mesh as before (`PropKit.own_board`), so the shape's is asked for only by a reader of
  `drawn_mesh()` or `drawn_node()`.
- Guards lowered to what's reached: `kb_per_member_held` 15.2 (the hotel 14.7 in the suite),
  `kb_per_resting_member_held` 8.2, `town_peak_held_mb` 4,530.

What's left, in the order it would pay: kit props rest and `PropBatch` lets go of the furniture's
own batch meshes (188 MB of the far buildings'; `src/props/` is art's and the prop lab's); the
kept arrays made again when a shadow is wanted (63); the rows' dictionaries packed (35); stone's
meshes by recipe (27); then live members packed, the load's analyses, the light, the allocator.

## Part 2, second piece (#2209): a batch's arrays aren't kept beside its shadow

The master chat's order (its comment on #2209, ChatGPT's review of #2221): the duplicates first.

**Landed: the batches' kept arrays.** Each batch kept its vertices, normals and index for the
shadow's merge, which an untouched building never runs again. The built shadow now notes each
batch's stretch and the arrays go; a batch drawn again keeps its own, casts from a second merge of
the batches drawn again alone, and its stretch of the built shadow collapses in place.

| Measured in turn | Before (first piece) | Now |
|---|---|---|
| Planned town (16 stand-ins), warmed peak | 4,457 MB | 4,346 to 4,358 MB (Godot's own count 3,759) |
| Today's valley, warmed peak | 3,834 to 3,837 MB | 3,777 MB (own count 3,231) |
| Today's valley after the run through town | 3,855 to 3,859 MB | 3,796 MB |
| Today's valley, no TownMemory | | 3,874 MB (own count 3,297) |
| Far buildings (22, 56,207 members) | 718 MB, 13.1 KB a member | 655 MB, 11.9 KB (the floor 7.7) |
| The hotel in the suite: as built, whole, at rest | 14.7, 11.7, 7.4 KB | 14.5, 11.6, 7.3 KB |
| The run into town: ticks over 1 ms | 8 | 8 (TownMemory's share over 1 ms on 5) |

The town is 250 to 262 MB over 4,096. Guards: `kb_per_member_held` 15.0,
`kb_per_resting_member_held` 8.0, `town_peak_held_mb` 4,420.

**Not landed: far furniture's own batch meshes (127 MB).** Built and measured on
`claude/gameplay-town-memory-furniture-wip` (a kit prop past `release_m` lets go of the batches
hidden under its PropBatch cell and makes them again from its members when touched or as you come
near). Two things stand in its way:

- Making a prop's batches again costs 2 ms a prop at the median and up to 10 (a barber's 42 props:
  108 ms; batches 64, shadow 22, dress 22: its furniture is 14,000 to 28,000 vertices a prop).
  Taking them back as you came near put 239 ticks over 1 ms in the run into town; leaving it to
  the moment a prop is touched would put the same 2 to 10 ms on a shot and a second on a blast.
  It needs the remake on a worker thread, or the furniture's meshes shared by prop type (every
  crate's batch is the same mesh; the 16 stand-ins hold eight barbers' furniture, each its own).
- It gave back 116 to 128 MB of Godot's own count (3,759 to 3,631 to 3,643 MB) and none of the
  peak (4,346 to 4,359 either way): the cell's copy is made before the prop's can go, and glibc
  keeps the freed pages. With the allocator told to hand back blocks over 64 KB
  (`MALLOC_MMAP_THRESHOLD_=65536`, an experiment) the same run ended at RSS 4,213, peak 4,305.

The furniture census (`--floor`): of the far buildings' furniture, 2,833 members at rest hold a
mesh of their own (52 MB), 611 dressed members stay nodes with 1,240 meshes (76 MB; 1,100 vertices
a mesh), and 5,164 could be rows but for the `kit` meta and the per-member `damaged` connection.

**Third piece: a merge that comes in stale** (the second bug the review confirms,
`Structure._batch_done`). Read in the source it isn't a wrong mesh that stays: a batch is merged
by one job at a time and a batch changed meanwhile is merged again. What went wrong is the board
between the two: a board unbatched before the first job is hidden till "its batch is drawn
without it", the first job's mesh is exactly that, but the board was only shown if the batch
hadn't changed since; a second shot into the same batch left the first board drawn by nothing
till the second merge came in. Now a member is shown or hidden by whether the applied mesh draws
it (`_show_rebuilt(key, drawn)`). `tests/test_member_memory.gd`
(`test_a_second_shot_while_the_first_merge_is_out_leaves_no_board_undrawn`) fails on the old code.

What's left, in the master chat's order: one board out of a batch without waking its neighbours;
member and batch wakes counted in the tests; `MemberRows.can_sleep` refusing a fire slot and a
per-member connection (one damage signal a structure, with the member's id);
`FireSystem._rebuild_grid` reading rows, not `get_members()`; then the furniture above, live
members toward 11 to 13 KB, the load's analyses, the light, the allocator.


## Part 2, fourth piece (#2209): one board out of a batch, its neighbours left alone

A ball through one board of a far hotel wall made every member of that wall's batch (64 or 512 of
them) so the batch could be merged again. Now the struck board is made and nobody else.

- **Boards drawn as instances** (most of a building: one unit board, a transform each): the first
  board out after the build draws the batch again from its list, reading a resting row's place and
  look from the table (no member made). After that a board out is its instance swapped for the last
  and the count lowered: the far-lamp shadow's instances the same.
- **Merged batches** (a few shapes each drawn once): where some of the batch rests, the struck
  board's stretch of vertices collapses to a point where it is (as `_shadow_zero` and PropBatch do),
  its stretch of the building's shadow too. A batch whose members are all nodes is merged again on a
  worker as it always was: `tests/test_batch_rebuild.gd` and `test_member_memory.gd` pin that path.
- **Counted in the tests** (`Structure.batch_remakes`, `batch_edits`, members made, beside
  `StructureSleep.whole_wakes`): a ball into a resting hotel 120 m off makes 1 member of 15,697, draws
  no batch again and takes 1 out in place.

| Measured on the hotel (a piece of ~400 members), this workspace | |
|---|---|
| A piece woken for one board, as it was | 7.7 to 11.6 ms |
| One member made | 0.12 to 0.14 ms |
| Taken out in place | 0.035 to 0.06 ms |
| An instanced batch's first draw from its rows (once a batch) | 2.9 to 3.9 ms, in the drawn frame's batch budget |

Read back under Vulkan (lavapipe; the headless renderer keeps no vertex edit): 410 of the batch's
vertices at a point and 410 of the shadow's, the other 6,518 where they were.

**What a shot still makes.** A ball through a resting barber's wall makes 196 members where it made
345: the two struck boards, and 194 the settle's analysis asks for by the node
(`StructuralAnalysis.begin_update`). The analysis reading rows is the next saving for a shot.

| Measured in turn (main as merged, `tools/town_memory_run.gd`) | Before (65f9c955) | Now |
|---|---|---|
| Today's valley, warmed peak | 3,806 MB | 3,800 MB (own count 3,264) |
| Today's valley after the run through town | 3,823 MB | 3,814 MB |
| Today's valley, no TownMemory | | 3,901 MB (own count 3,330) |
| Planned town (16 stand-ins), warmed peak | | 4,390 MB (own count 3,792) |
| The run into town: ticks over 1 ms | 3 (1.72 at worst) | 4 (1.85 at worst), all TownMemory's own resting and waking |
| Every member made on a tick, at worst | 0.83 ms | 0.70 ms, no tick over 1 ms |

This piece holds no memory and gives none back: the numbers moved with main (25 to 40 MB since the
second piece's). The town is 294 MB over 4,096; the guards stay where they were
(`town_peak_held_mb` 4,420).

## Part 2, fifth piece (#2209): one damage signal a structure, and a cold fire lets go

Two things kept a member a node that `MemberRows.can_sleep` would otherwise let rest.

- **A listener on each member.** Kit props connected to every member's `damaged` (2 a member:
  `KitProp._check_split`, `PropContents._on_damaged`), and a member something is connected to can't
  rest. Now a structure sends one signal, `Structure.member_hurt(m)`, from `member_damaged`, and both
  listen to that. (It carries the member, which is what both read; its id is `m.member_id`.) Kit
  members still stay nodes for their `kit` meta: that is the furniture's piece.
- **A fire slot.** Every member the fire's grid placed got a slot in the core and kept it for good,
  so after one fire anywhere no member it had walked could rest again. Once nothing is hot, wet,
  smouldering or spilt, the fire now writes each member's char, burn time and wet back to it, takes
  its slot away and drops its core and grid (`FireSystem._go_cold`). The test lights a saloon,
  puts it out with water and waits for it to dry: of the 7,025 members the fire met, 6,331 rest as
  rows again, and what charred stays a node with its char.

| Measured in turn | Fourth piece | Now |
|---|---|---|
| Today's valley, warmed peak | 3,800 MB | 3,773 to 3,794 MB (own count 3,257) |
| Today's valley, no TownMemory | 3,901 MB | 3,864 to 3,900 MB (own count 3,323) |
| Planned town (16 stand-ins), warmed peak | 4,390 MB | 4,347 to 4,383 MB (own count 3,781) |
| The run in: ticks over 1 ms | 4, worst 1.85 ms | 3, worst 1.83 ms |

Two runs of each; they read 20 to 36 MB apart, and Godot's own count is the same as before to the
MB. So nothing measurable here: the connections were small, and the members they were on stay nodes
for the furniture's other reason. What this piece gives is that a building which has burnt can rest
again. The guards stay where they were.

## Part 2, sixth piece (#2209): the fire reads a resting building's rows

`FireSystem._rebuild_grid()` called `get_members()` on every structure in the world, so the first
lamp lit anywhere made every resting building whole on that tick, and the fire's grid then held a
slot for every member of the town.

Now it walks a whole structure as before, and one with members at rest only where something hot is
near it: a box round each structure's members on the fire's list, each spill of oil, and water as
it lands, each grown by two of the fire's reaches (2.6 m; heat crosses 1.3 m at most in a tick, and
the grid is looked at again every half second while a building is partly placed). The rows whose
own boxes touch are made members (`StructureSleep.wake_in`; `MemberRows.world_box` gives the box
the member would) and only those get a slot. A resting building's box, its smoke field's solid cells
and its burning door head are read from the rows without making anyone (`FireSystem._box_of`,
`SmokeField._list_rows`, `FireFX._middle`).

**The test** (`test_a_lamp_lit_in_a_resting_saloon_wakes_no_far_building`): a lamp smashed on saloon
B's floor with the saloon at rest and a barber 60 m off at rest.

| | Saloon at rest | Saloon whole (as before) |
|---|---|---|
| Members made on the lamp's tick | 262 of 7,025 | all 7,025 already nodes |
| The fire's first tick | 53 to 56 ms | 145 to 156 ms |
| Nodes after 30 s of fire | 2,493 | 7,025 |
| Alight, charred after 30 s | 24, 24: the same boards | 24, 24 |
| The barber's 2,315 rows, its nodes, its fire slots | untouched | (was made whole) |

A second test holds the smoke: a resting building's solid cells are the same cells as when it is
whole, and reading them makes no member.

**What's left, plainly.**
- The lamp's own tick still makes 262 members at once (53 ms): a third of the hitch the same lamp
  gives in a whole building, but a hitch. Spreading it over ticks means the fire waiting for its
  boards, which changes what catches when; not done here.
- A building's hot box is one box round all its burning members, so a fire at both ends makes the
  middle too. Thirty seconds of the lamp's fire had made 2,493 of the saloon's nodes for 24 boards
  alight.
- A burning building's check of its loads from the top (every so many settles) needs it whole: its
  keeper is asked to make it whole a slice a tick first; with no keeper it is made whole at once, as
  before.
- A partly placed building's members go into the grid's cells in the order they were made, not the
  order of a walk of the whole building. The twin run (the same lamp, the saloon whole) ends with the
  same boards alight and charred.

**The keeper's ticks over 1 ms, found and cut.** The run in still had two or three ticks over 1 ms,
none of them making members. Timed stage by stage, they were four things done at once:

| What | Was | Now |
|---|---|---|
| A resting pass's pins: every glass in the valley asked what it stands on | 1.4 to 2.1 ms | among the sliced nodes (`pins_some`) |
| The town's pins let go at the pass's end (1,332 of them) | 1.2 ms | only the building's own are kept (477 for saloon B) |
| A building's cells put in order by how near, each 3 m you walk | 1.0 to 1.3 ms (the hotel) | their middles read from one packed list: under 0.2 ms |
| A cell's 32 members looked at and its body made in one call | 0.75 to 1.1 ms | the making is a call of its own |

A test holds the pins: gathered in slices for one building, they are the town's pins of that
building, the same members (`test_the_keepers_pins_are_the_buildings_own_of_the_towns`).

| Measured in turn | Fifth piece | Now |
|---|---|---|
| Today's valley, warmed peak | 3,773 MB (own count 3,257) | 3,770 MB (own count 3,258) |
| after the run in | 3,782 MB | 3,784 MB |
| Today's valley, no TownMemory | 3,864 MB | 3,869 MB (own count 3,324) |
| Planned town (16 stand-ins), warmed peak | 4,347 MB (own count 3,781) | 4,346 MB (own count 3,783) |
| The run in: ticks over 1 ms | 3 of 3,600, worst 1.83 ms | none, worst 0.79 ms |
| every member made on a tick | 1.34 ms at worst, 1 over | 0.61 ms at worst, none over |
| Members still at rest within 10 m of you, at most | 29 | 0 |

Memory didn't move: nothing burns in these runs, and what this piece saves is in a fire (the town
no longer made whole, a slot a member, by the first lamp). The run into town now has no tick over
1 ms. A building left behind takes about half as long again to go back to rest (a cell every three
ticks, not two); the planned town's stand-ins settled in 1,775 ticks, from about 1,000.

The town is 250 MB over 4,096 (4,346), which is about eight of the sixteen planned buildings
fitting; the guards stay where they were (`town_peak_held_mb` 4,420: the reads are 4,346 to 4,390
from run to run).

## Part 2, seventh piece (#2209): the furniture's meshes, one for every prop that holds the same

The furniture piece that didn't land (far kit props letting their batch meshes go, above) cost 2 to
10 ms a prop to take back and gave nothing off the peak. Its other way was measured first: of the
planned town's 1,128 kit props' own meshes (3,714 batch, shadow and dress meshes, 321 MB as arrays),
96 MB are distinct. Every chair's batch is the same vertices as the next chair's; today's valley
holds 182 MB of them for 93 distinct, and the stand-ins hold eight barbers' furniture.

So a kit prop asks for its batch, dress and shadow meshes by what they hold (`Structure.shared_mesh`:
the arrays' MD5 and the format; held weakly, so the last prop to let go frees it), and a building's
stay its own. Nothing is made again and nothing waits on a worker: a prop touched is drawn again as
it always was, into a mesh of its own, and the two places that change a mesh where it is (a board's
stretch collapsed, the built shadow's) copy a shared one first, as it's stored (`_own_mesh`). Ten
kinds' meshes were compared before and after, each one's bytes and format: the same. The test: two
card tables draw one mesh each for their boards, their dress and their shadow, the chair its own; a
hole in one table leaves the other's meshes vertex for vertex.

| Measured in turn | Sixth piece | Now |
|---|---|---|
| Today's valley, warmed peak | 3,770 MB (own count 3,258) | 3,726 to 3,759 MB (own count 3,208) |
| after the run in | 3,784 MB | 3,737 to 3,774 MB |
| Today's valley, no TownMemory | 3,869 MB (3,324) | 3,816 MB (3,274) |
| Planned town (16 stand-ins), warmed peak | 4,346 MB (3,783) | 4,222 to 4,249 MB (3,656) |
| The run in: ticks over 1 ms | none, worst 0.79 ms | none on three runs of four (worst 0.68 to 0.90 ms) |

The peak now moves 30 MB between runs of the same code (the valley settled in 765 ticks on one and
1,240 on another), so each row is the range of three or four runs; Godot's own count is steady.
**One run of four had two ticks over 1 ms** (1.04 and 3.94 ms, three members made in a slice): nothing
of this piece ran on the run in on any of them (no mesh asked for by what it holds, none copied:
the tool now prints both), and the next run of the same code had none. Not chased.

**Measured again on main with saloon B's light in (5d1ed4df), this piece on it:** the valley 3,735
to 3,748 MB warmed (3,833 with no TownMemory), the planned town 4,236; the run in clean on three
runs of four (worst 0.62 to 0.91 ms), the fourth with one tick of 1.11 ms: the keeper's waking,
two members made in its slices (0.10 ms), the rest of that call not found. So the run in is not
yet clean every time: about one run in four has a tick or two over.

**The town is 126 to 153 MB over 4,096**, from 250: about eleven of the sixteen planned buildings
fit. `town_peak_held_mb` 4,420 to 4,300. (The stand-ins are today's buildings again, so they share
more than sixteen new buildings will; the valley's own 30 to 40 MB is the surer number.)

**What stands in the way now, in the order it would pay.**
1. Kit props' members as rows (5,164 could rest but for the `kit` meta; 2,833 at rest hold a mesh
   of their own, 52 MB).
2. The allocator: with `MALLOC_MMAP_THRESHOLD_=65536` the same town's peak read 4,320 where it
   read 4,346 (before this piece): 26 MB, for a line in the launcher, on Linux only (glibc's
   setting; Sean's Windows build has another allocator). `MALLOC_ARENA_MAX=2` gave nothing (4,213,
   inside the range above).
3. Live members toward 11 to 13 KB, the load's first analyses, the light reading rows.
4. One-off props' own meshes (a rifle on its pegs 9 MB, the shavings 5, a workbench 4): 40 MB the
   sharing can't reach, the prop lab's to slim.

## Part 2, eighth piece (#2209): the run in's slow tick is the machine's, not a call of the keeper's

The run in had a tick or two over 1 ms about one run in four (seventh piece), and on this session's
workspace most runs had (2, 5, 5, 0, 1, 1, 1 ticks over in seven runs of main as it was). Every
call inside the keeper's tick is now timed (`tools/town_memory_run.gd -- --stages`, below), and
the ticks over are not one call that runs past its share:

- **They land anywhere.** In turn: one row's member made in 2.0 to 5.8 ms (it takes 0.03), its
  node added in 1.8 (0.02), a cell's body made in 3.5 (0.3), one made member put in its lists in
  1.2, a look at 8 members in 1.3, and several times the bare loop over the ten buildings'
  distances (1.0 to 2.5 ms; 0.05 as a rule). Never the same call twice running, and nothing made
  in most.
- **Not the thread put off its core by another of ours, not new memory:** on every such tick the
  thread waited for no core and touched no page for the first time
  (`/proc/thread-self/schedstat`, `stat`). Memory left untouched read back at once (3,000 cold
  pages of 3 GB after 40 s, 0.05 ms at worst).
- **The host takes the processor.** A loop that does nothing but read the clock, held to one core
  (a measure, not in the repo), beside one run of the game for 170 s: 314 gaps over 0.2 ms, 99
  over 0.7, **66 over 1 ms**, 36 over 2, the worst 5.3 ms; the kernel counts 160 ms of that core
  as stolen by the host in that time (`/proc/stat`). With the machine idle, 60 s: 7 gaps over
  0.7 ms, 1 over 1, the worst 2.4. A workspace is a small virtual machine on shared hardware, and
  a working game beside it makes it worse: about one stall over 1 ms every 2.5 s for any thread
  that is busy, wherever it is.
- **The control stalls too.** A sum that asks for no memory and calls nothing of the engine's,
  timed every tick beside the keeper, ran over 1 ms late on 4 ticks in the eight runs below (the
  worst 2.9 ms) though it then ran a third as long as the keeper's share (0.10 to 0.15 ms).
  Made as long as the share (0.26 ms; one run): 2 ticks over 1 ms for the control (the worst
  3.0 ms), 2 for the keeper (1.09 and 1.67 ms).
- **Not the C allocator, which was first suspected.** Every `malloc`, `realloc` and `free` of a
  run was timed by a shim (`LD_PRELOAD`; a measure, not in the repo): 49 calls on the main
  thread over 0.2 ms in the 160 s of resting and running in (`malloc(80)` 1.4 to 2.4 ms). That is
  the same stall caught inside the allocator, where the thread spends a sixth of its time: the
  share fits (49 of some 300). Under jemalloc two runs had no tick over and the next two had
  (2.5 ms; 1.7 and 1.2): chance. A thread cache of 2,048 a size, no fast bins and a small block
  asked for and given back every tick changed nothing (one run each).

So there is no call to slice for these, and **eight clean runs in a row cannot be shown on this
machine by any change to the game**: at one stall over 1 ms every 2.5 s, a 31 s run in that spends
a fifth of its time in the keeper expects two or three.

**What was the keeper's own, and is cut:** its usual worst was 0.7 to 0.9 ms, a third of it steps
that ran on after the share was spent, which left a stall of 0.2 ms enough to cross 1 ms.

| What | Was | Now |
|---|---|---|
| The order's rows, 256 between looks at the clock | 0.55 to 0.70 ms a tick | 64: under 0.45 |
| A woken cell's body let go after its last member was made | 0.15 to 0.3 ms on top of the share | the next call's first work, once the share is spent |
| A resting look, 8 members between looks at the clock | 0.4 to 0.7 ms | 2 (the count's pace under `World.deterministic` unchanged) |
| The list of pin nodes and the first slice of pins on one tick | 0.6 to 0.7 ms | the list is a tick's work of its own |

`StructureSleep.whole()` now also means no cell left (a cell waiting to be let go keeps its
building in the keeper's hands one more tick).

**Eight runs in a row, one at a time (this piece):** ticks over 1 ms: 4, 1, 4, 0, 0, 2, 1, 0
(twelve in all, the worst 6.0 ms, one member's making; each with no wait for a core and no new
page). The three clean runs' worst ticks: 0.72, 0.94 and 0.76 ms. The control was over 1 ms late
in three of the five runs with ticks over and in none of the clean ones.

**The stage timers stay** (`StructureSleep.lap`, `stage_us`; `TownMemory.slow_ticks`; nothing is
kept unless `--stages` is given): each tick over the limit (`--stages=0.7` for the near misses)
prints its stages (`keeper.scan/wake/whole/rest/warm`, `wake.order/place/cell_freed/order_rows/
set_order/stop_rest`, `make.row/add/lists`, `rest.table/table_end/begin/look/cell/go/pins/
pin_nodes/pins_tail/quiet`), the thread's wait for a core, the pages it first touched, and the
control beside it (the same sum every tick, about as long as the keeper's share, with its own
ticks over 1 ms). A tick over with no stage of its own long, on a run whose control was late
too, is the machine's. **To hold the keeper to "no tick over 1 ms", measure where the control
has none**: a real PC, or a run whose control stayed under.

**What this means for the game.** Sean's PC is not a shared virtual machine: a stall like these
is not expected there, and the keeper's own steps now stay under their share. Whether the run in
has a tick over there is not known from here; a real play's log (#387) names `town_memory` if
it is ever the slow system. Memory, measured in turn: unchanged by this piece (it holds nothing
new; the warmed peak read 3,754 to 3,776 MB in the eight runs).


## Part 2, ninth piece (#2209): a kit member's own mesh, one for every member that holds the same

**The census first** (the valley as it loads, 757 kit props, 7,383 members): their members' own
drawn meshes and dress layers were 5,800 meshes, 114 MB as arrays, of which **62 MB distinct by
what they hold**. The largest: dress layers (1,650 meshes, 374 distinct: 38.6 MB to 24.8), a
model's parts on members at rest (1,007, 412 distinct: 31.2 to 9.6) and on members whose nodes
stay (222, 104: 24.1 to 17.3), turned and swept pieces (590 sweeps, 36 distinct). `PropKit.draw_mesh`
makes a new mesh every call; only the batch, dress-batch and shadow meshes were shared (seventh
piece). Not the members' specs: 3,127 dictionaries, 2 MB.

**What this piece does** (`Structure.shared_as_made`, two lines of `KitProp.build`, art's and the
prop lab's file): a drawn member's mesh and each dress layer, once made, is given up for the one
already made that holds the same (the arrays' MD5 and the format, held weakly, as
`shared_mesh`); the first of its kind is kept as it was made and marked shared. A `lib:` board is
left out (drawn from its member's seed: 771 of 771 distinct). Nothing changes a member's mesh in
place today (a hole, a tear, a carving and a fracture each put a new mesh on); anything that will
must call `_own_mesh` first, as for a batch's.

| Measured in turn, three runs each | Before (main, this workspace) | Now |
|---|---|---|
| Planned town (16 stand-ins), warmed peak | 4,222 to 4,249 MB (own count 3,656; the seventh piece's) | **4,173 to 4,181 MB** (3,585) |
| Today's valley, warmed peak | 3,754 to 3,776 MB (3,220) | 3,729 to 3,740 MB (3,189) |
| after the run in | 3,767 to 3,793 MB | 3,743 to 3,757 MB |
| Today's valley, no TownMemory | 3,833 MB (3,274; the seventh piece's) | 3,827 to 3,830 MB (3,255) |
| The hotel, KB a member (it has no furniture in its test) | 11.6 whole, 7.2 at rest | the same |

The run in: nothing of this piece runs on it (no mesh asked for, none copied); two ticks over
1 ms on the one timed run, the control two (eighth piece). `town_peak_held_mb` 4,300 to 4,240.

**The town is 77 to 85 MB over 4,096**, from 126 to 153: a further building of the planned sixteen
costs about 27 MB with its furniture now ((4,177 - 3,735) / 16), so **about thirteen of the
sixteen fit**. (The stand-ins are today's buildings again, eight of them the barber: sixteen new
buildings will share less than these do.)

**The floor again** (`--floor`, the 22 far buildings): they hold 493 MB (8.98 KB a member), the
floor is 383 (6.97), so 110 MB could go against the 80 the town is over:

| What could still go | MB | In whose way |
|---|---|---|
| The furniture's own batch meshes while `PropBatch` draws it joined | 33.6 | making them again costs 2 to 10 ms a prop (second piece): a worker thread's job |
| Stone pieces' own meshes (3,672 flags, piers and wall stones, a mesh each from its member's seed, `StoneFinish.piece_mesh`) | 28.8 | a recipe (size, faces, arris, seed, dressed) in the mesh's place, as a board's: gameplay's `MeshRecipe` and `spec_building.gd` (**no**: 0.47 ms a piece to make again, the tenth piece) |
| The furniture's resting members' own meshes (what's distinct, and `lib:` boards) | 17.8 | the `lib:` boards by recipe (5.4); the rest is one of each |
| The furniture's members to rows and cells (5,164 could but for their `kit` meta) | 12.4 | below |
| The boards a light has looked at, held as nodes | 11.5 | art's `room_light.gd`: Sean's yes first |
| The boards' shadow boxes | 3.5 | |

Without the first it comes to 74 MB: **not enough alone**; the floor itself (383 MB: what the
analyses found 53, the batches' meshes 51, the cells 38, the rows' rare values 38, the furniture's
nodes that stay 36, lamps and dressing 33) or the near buildings have to give the rest.

**Kit members as rows, what stands in the way** (surveyed, not built): 12.4 MB for a change that
touches every reader of a prop's members. A kit member is held by its node in a seat
(`_seat_member`), a hinge's ends (`_ends`), what's nailed (`_nailed`), a cloth's pins and the
fittings' items; `_kit_member`, `open_hinge`, the swinging ram and the coach read `members`
directly; mass, centre of weight, footprint and footing call `get_members()`, which makes it
whole; its spec (`kit`), `solid_share`, dress layers and glass are what a row can't hold; and
the keeper walks its buildings each tick, where 1,128 props would be too many, so props would
rest and wake with their building. Worth doing after the stone pieces, which give twice as
much for a tenth of the reach.

## Part 2, tenth piece (#2209): what the analysis keeps and what a row keeps, packed; the town at the line

**Counted first** (the valley as it loads, each table of a building's kept analysis copied and
weighed): the ten buildings' `last_analysis` held 46 MB, the hotel's 15.4 (about 1 KB a member),
and four fifths of it was one table, `_received`: what each member was handed from above last
time, kept so `begin_update` can leave most of a building alone. It was an Array a support of
`[id, where, N, ...]`, 72 bytes a load and an Array's own 40: the hotel's 160,000 loads in 12,121
lists, 13.7 MB. And the floor's "rows' rare values" (ninth piece: 38 MB in the 22 far buildings):
45,439 resting rows each held a dictionary of their own, about 830 bytes, and 44,961 of them for
nothing but a board's resting mesh's metas (`board`, a Vector4; `board_ground`, a float; a strips
member's `strips_rng`, an int), one row in five also for the strips member's own two (`strips`,
`strips_across`).

**What this piece does**, all in gameplay's files:

- **A load is 24 bytes** (`StructuralAnalysis._received`, a `PackedByteArray` a support): the
  contributor's number (int32), where (three float32, as a Vector3 holds them) and N (float64), so
  what's read back is what went in to the bit. An analysis from the top (`begin`) takes nothing
  back off a support (every member is worked out once: `_fresh`).
- **A contributor's number is its row in the support graph** (`LoadRecord.row`, from the member's
  `_links`; `_number_of`), so the analysis keeps no table of its own (id -> number was 104 bytes a
  member). One the graph doesn't hold (a cut's new end) gets the next number past the rows; one
  whose record has lost its row (links of its own since) is looked up by its id and keeps the
  number it had.
- **A resting board's values are columns of its table** (`MemberRows._board`, `_ground`, `_rng`,
  `_strip`, `_across`, 48 bytes a row, with a bit each in `_flags`): `rest_meta` and `make` give
  them back as they were, in the order they were in. The barber's: 2,522 rows, 2,490 boards
  packed, 45 rows still with a dictionary (586 before the strips members' two went in).

**The same loads to the last digit**, and no slower (each building's analysis from the top, best
of three, another game running beside both; the sum of every member's load and the ground's):

| | Before | Now | The loads' sum (N), before and now |
|---|---|---|---|
| Saloon (7,025 members) | 581 ms | 536 ms | 5405584.502776447 |
| Hotel (15,697) | 1,730 ms | 1,633 ms | 10842836.733784288 |
| Barber (2,554) | 377 ms | 245 ms | 1262333.052562666 |

| Measured in turn, three runs each | Before (ninth piece) | Loads packed | and a board's values | and the strips', loads by graph row: **now** |
|---|---|---|---|---|
| Planned town (16 stand-ins), warmed peak | 4,173 to 4,181 MB (own count 3,585) | 4,142 to 4,149 (3,550) | 4,102 to 4,109 (3,524) | **4,081 to 4,090 MB** (3,508) |
| Today's valley, warmed peak | 3,729 to 3,740 MB (3,189) | 3,705 to 3,714 (3,168) | 3,693 to 3,700 (3,159) | 3,689 to 3,692 MB (3,151) |
| after the run in | 3,743 to 3,757 MB | 3,714 to 3,734 | 3,711 to 3,718 | 3,701 to 3,707 MB |
| Today's valley, no TownMemory | 3,827 to 3,830 MB (3,255) | 3,804 to 3,808 (3,234) | 3,802 to 3,816 (3,233) | 3,805 to 3,807 MB (3,228) |
| The hotel, KB a member, in a run of its own | 11.6 whole, 7.2 at rest | | | 11.6 whole, **6.6 at rest** |

(The strips' two values alone, before the loads went by graph row: the town 4,094, 4,098 and
4,105, the valley not run.) **Three more of the town on the newest main** (the hotel's light,
#2263, merged meanwhile; Godot's own count the same 3,508): 4,089, 4,097 and 4,099, the last
beside a test run. Six runs of this code: 4,081 to 4,099, four of them under 4,096. The hotel's test measures before its first analysis is in, so the
loads don't show in its whole figure. `town_peak_held_mb` 4,240 to 4,150;
`kb_per_resting_member_held` 8.0 to 7.2; `kb_per_member_held` stays 15.0 (14.6 built alone).

**The planned town is at 4,096 MB, not clear of it: 4,081 to 4,099 over six runs, four under.**
A further building costs about 25 MB with its furniture ((4,087 - 3,691) / 16), so **the
sixteen fit with nothing to spare**. Two cautions: the peak has moved 30 MB between runs of the
same code on other machines (here the six are within 18), and the stand-ins are today's
buildings again, eight of them the barber, so sixteen new buildings will share less than these
do. The light's boards (11.5 MB, below) would put it clear.

**A correction to the ninth piece's table:** the stone pieces' own meshes (28.8 MB) can't go by
a recipe as a board's does. `StoneFinish.piece_mesh` (art's) takes 0.47 ms a piece (2,000 calls:
466.8 µs each), so a blast or a wake that made twenty stones again would be 9 ms on one
frame. What would work: a lighter piece (282 vertices each at
full exposure: art's file) or the making on a worker. They stay.

**Not done, in the order worth doing:** the settle's analysis reading rows (a ball through a
resting barber's wall still makes 194 members: `begin_update` asks for them by the node, and
`LoadRecord.take` reads the member; a row holds nearly all a record needs but its weight and
capacities, which come from the member's wood and holes); the light reading rows (11.5 MB;
art's `room_light.gd`: #2262 is with Sean, and the art lane's note there says how to judge it);
the furniture's batch meshes under `PropBatch` (33.6 MB: a worker's job); kit members as rows
(12.4 MB, every reader of a prop's members in the way). The analysis's other four tables
(`load`, `utilisation`, `mode`, `critical_t`: 1.7 MB of the hotel's, so some 11 MB in the
planned town) could go the same way as its loads, by graph row, but everything that draws or
asks for a member's load reads them by id.

## Part 2, eleventh piece (#2209): the settle's update reads rows, and makes only what breaks or falls

**Counted first** (`-- --trace-wakes`, which now tallies who asked for each member made one at a
time: `StructureSleep.wake_callers`): a ball through a resting barber's wall made 195 members, 2
the boards the ball struck (`Ballistics.step`) and **193 one line of
`StructuralAnalysis.begin_update`**: the walk down from the holed board through everything it
hands its load to, each asked for by its node (`Structure.get_member`) to read whether it's
broken and what it rests on. The records were then taken from those nodes; a rafter's record
(`geometry_of`) made every member it touches besides.

**What this piece does**, all in gameplay's files:

- **The update reads a member where it is** (`begin_update`): its node, or, at rest as a row, the
  row (`MemberRows.resting`, `grounded`, `stack_of`, `rests_on`, `touches`, `holds_up`: the
  member's own of the same name, from the row's columns and the support graph). What rests as a
  row has nothing done to it, so it's never the broken one. The members to work out are kept by
  id (`_sorted`), sorted by their rungs with the same comparisons in the same order as before,
  so two on one rung come out as they always did.
- **A record is taken from a row** (`Structure.record_of(id)`, `LoadRecord.take_row`,
  `StructuralAnalysis.geometry_of_row`): the weight and the capacities by the member's own sums
  from the row's wood and size (`StructureMember.weight_of`, `cross_section_of`, static, which the
  member's `weight` and `cross_section` now call; `LoadRecord._strengths`, shared by both), where
  it bears from the graph's boxes (`MemberRows.bearing_*`). A resting row has no hole, char or
  missing share (`can_sleep`), so its section is whole. A rafter's ridge partners are read from
  their rows too (`_ridge_partners`). A masonry structure's record still reads its wall by the
  member (`_records_from_rows` false: none rests in the valley).
- **Only what snaps or falls is made**, by `apply_round` as before.

**Held to the member, and to main** (`tools/loads_sum.gd`, new: each spec built in a game of its
own, analysed from the top, rested, every resting row's record against its member's, then a
member of each of nine kinds broken in it at rest, the settle's update after each; a line each
with the sum and a hash of `load`, `utilisation`, `critical_t`, `mode`, the ground's load and
what's falling):

| | |
|---|---|
| Rows' records against their members', fourteen buildings | 53,945 rows, 19 fields each: **none differs** |
| Main's lines against the branch's (from the top and after each of 121 breaks) | **150 of 150 the same, to the last digit and the hash** |
| Members the 121 breaks' settles made (beyond the one broken) | main 24,400; now **172** (what fell) |
| The breaks' time, whole on one call (no settle queue), all fourteen | main 16.6 s; now 14.0 s |
| The ball through the resting barber's wall | 195 members made; now **2** (the boards it struck), the update working 159 out again |

`tests/test_town_memory.gd`: `test_a_ball_into_a_resting_wall` now fails if the shot or its
settle makes a member the ball didn't hole and that didn't break; two new,
`test_a_resting_rows_record_is_its_members` (the barber's 2,500 rows, field for field) and
`test_a_break_in_a_resting_building_settles_as_in_a_whole_one` (six breaks in a barber whole and
in one at rest: the four tables, the ground's load and what's broken equal after each; 40 broken
or fallen, 36 made, none of them for nothing).

**The town's memory is as it was** (this piece changes what a shot or a break makes, not what
stands; three runs each, one at a time, this workspace):

| | Tenth piece | Now |
|---|---|---|
| Planned town (16 stand-ins), warmed peak | 4,081 to 4,099 MB over six (own count 3,508) | 4,086, 4,086, 4,090 MB (3,509 to 3,510) |
| Today's valley, warmed peak | 3,689 to 3,692 MB | 3,688, 3,696, 3,688 MB (3,153) |
| after the run in | 3,701 to 3,707 MB | 3,701, 3,705, 3,701 MB |
| Today's valley, no TownMemory | 3,805 to 3,807 MB | 3,796, 3,804, 3,805 MB (3,230) |

The run in: no tick over 1 ms on two runs, three on the third (worst 2.5 ms; the eighth piece's
host). The guards stay where they were (`town_peak_held_mb` 4,150, `kb_per_resting_member_held`
7.2, `kb_per_member_held` 15.0): nothing here lowers what's held.

**Still not done:** the light reading rows (11.5 MB; #2262 with Sean); the analysis's other four
tables by graph row; the furniture's batch meshes on a worker; kit members as rows.

## Part 2, twelfth piece (#2209): what the analysis found, kept packed by graph row

Sean hadn't answered #2262 (the light), so this is the handover's third item, all in gameplay's files.

**What was kept:** a structure keeps its last analysis, and the analysis kept what it found as four
dictionaries by id: `load` (83 bytes an entry measured in the hotel, 15,697 of them), `utilisation`,
`mode` and `critical_t` (64 bytes each, 4,527 of each): 2.2 MB in the hotel.

**Now** they're four packed arrays by the member's number (`_number_of`: its row in the support
graph, the number its loads already go by): `_load`, `_util`, `_crit` eight bytes each and `_mode` a
byte, 25 bytes a member, NaN (or mode 0) for one with none; a cut's new end, which has no row, takes
a number past the rows as before. The sums are the same sums in the same order (only where the
result is put changed). `overloaded()` gives the same members in the same order (the same
comparison, ties by id). A member is asked about by id: `load_of(id)`, `utilisation_of`, `mode_of`,
`critical_t_of` (`apply_round`'s snap, the breakage and trestle labs). `load`, `utilisation`, `mode`
and `critical_t` are still there as dictionaries by id for a test, a lab's table or a tool, **made
on each read**: the tests and labs that indexed one in a loop take it once now.

**Held to main** (`tools/loads_sum.gd`, a process a building, fourteen buildings, from the top and
after each of 121 breaks at rest): **135 of 135 lines the same as main's, to the last digit and the
hash**, `load`, `utilisation`, `critical_t`, `mode`, the ground's load and what's falling; 53,945
rows' records against their members', none differs.

**The town** (three runs each, one at a time, this workspace):

| | Eleventh piece | Now |
|---|---|---|
| Planned town (16 stand-ins), warmed peak | 4,086, 4,086, 4,090 MB (own count 3,509 to 3,510) | **4,071, 4,070, 4,061 MB** (3,497) |
| Today's valley, warmed peak | 3,688, 3,696, 3,688 MB (3,153) | 3,680, 3,679, 3,679 MB (3,146) |
| after the run in | 3,701, 3,705, 3,701 MB | 3,690, 3,691, 3,696 MB |
| Today's valley, no TownMemory | 3,796, 3,804, 3,805 MB (3,230) | 3,796, 3,797, 3,790 MB (3,223) |

Godot's own count is down 12.5 MB in the planned town and 7 MB in today's valley; the peak by 15 to
29 MB. **Every run of the planned town is under 4,096 MB, by 25 to 35 MB.** The run in: no tick over
1 ms on any of the three (worst 0.74 to 1.00 ms). `town_peak_held_mb` 4,150 -> 4,120 (the highest
run and 49 MB); `kb_per_member_held` (15.0; the hotel built alone 14.6) and
`kb_per_resting_member_held` (7.2; 6.6) stay: the hotel's readings didn't move a tenth.

**A red of the eleventh piece's, fixed in its PR (#2265):** `experiments/blast_freeze/bridge.gd`'s
per-member profile read `_sorted` as members, a parse error once the list held ids;
`test_dev_bridge`, `test_valley_town` and `test_valley_markers` report a lab that won't load, and
none of the three was in the files run here before the push. Run `test_dev_bridge` when an
analysis's insides change.

**Still not done:** the light reading rows (11.5 MB; #2262 with Sean); the loads handed down
(`_received`) as an array by number instead of a dictionary by id (114 bytes of dictionary a
support, 1.35 MB in the hotel, perhaps 6 MB in the planned town: a record would have to carry its
supports' rows, since the worker reads no member); the furniture's batch meshes on a worker (33.6 MB;
`src/props/prop_batch.gd` is the prop lab's); kit members as rows.

## Part 2, thirteenth piece (#2209): the handed-down loads by number, built, measured and taken out

Sean hadn't answered #2262 (the light), so this was the twelfth piece's next item: `_received`, the loads handed
down, as an array by the support's number where a dictionary by id is. The handover's rule: under 3 MB in the
planned town, stop and say so. **It came to about 1.8 MB there, so it isn't in.** The code is commit 21c3426d
(taken out in the same PR by a revert): a `LoadRecord` carried its supports' graph rows (`support_rows`, taken
on the main thread, from the graph's own list where the member reads its links there), each guarded as a
member's own row is.

**It was right, only small.** `tools/loads_sum.gd`, a process a building, all fifteen specs, from the top and
after each break at rest: every line of loads the same as main's, to the last digit and the hash.

| Planned town (16 stand-ins), this workspace | Main (d9d0afc9) | With it |
|---|---|---|
| Godot's own count, MB | 3,496.9, 3,495.6 | 3,494.6, 3,494.4, 3,494.3 |
| Warmed peak, MB | 4,075, 4,082 | 4,072, 4,080, 4,065 |

**Why so small:** the containers alone, measured in the warmed town (29 buildings analysed, 83,284 rows, 59,548
supports with loads): 5.2 MB as dictionaries, 2.0 as arrays (24 bytes a row, whether it holds anything or not),
3.2 between them. In the hotel 1.36 and 0.38: 0.99 less, not 1.35.

**Where the memory really is, measured the same way:** each support's list is an allocation of its own, and those
cost more than the containers. The loads' own data is 18.1 MB; as a list a support they take 25.9, and the
dictionary 5.2 more: **31.1 MB. As one packed list a building, with where each support's begins (an int a row),
18.5: 12.6 MB less than main,** more than the light's 11.5, and all in gameplay's files. The shape it would
take: an analysis finished from the top is packed (its lists are never touched again but by an update); an update
keeps the lists it changes beside it, by number, and reads those first. It needs the rows in the records that
21c3426d already has.

The guards stay where they were (`town_peak_held_mb` 4,120); the nightly's `town_peak` read 4,070 MB on a runner
on 26 Dec (own count 3,497), as a workspace does.

**Still not done:** the loads handed down as one packed list a building (12.6 MB); the light reading rows (11.5 MB;
#2262 with Sean); the furniture's batch meshes on a worker (33.6 MB; `src/props/prop_batch.gd` is the prop
lab's); kit members as rows.

## Part 2, fourteenth piece (#2209): the handed-down loads as one packed list a building

Sean hadn't answered #2262 (the light), so this is what the thirteenth piece's measuring pointed at.

**What was kept:** a dictionary by id with an allocation of its own for every support's loads: 6.27 MB in the
hotel for 3.83 of loads. **Now** one packed list a building (`StructuralAnalysis._packed`, a support's loads behind
their length) and an int a member for where they begin (`_at`): **3.76 MB in the hotel**.

**The shape is simpler than the thirteenth piece thought.**

- **From the top there's no packing step:** the analysis goes top-down, so when a member is worked out everything
  over it has been, and its list is final. It's packed there and then, on whatever thread is working, and only the
  lists still being handed to are on their own. The hotel from the top is as quick as main (1.26 to 1.32 s of
  `_advance` over four; main 1.15 to 2.13, the machine's spread).
- **An update takes out what it will change:** `begin_update`, on the main thread, already has every member it will
  work out and its number, so it lifts their lists out of the packed one into the table by id (`_unpack`), and the
  worker finds them as it always did. The records needn't carry their supports' rows (21c3426d's `support_rows`).
  A support handed to that the update doesn't work out (under a trestle's `stop`) is taken out as it's met
  (`_handed`), by its id alone.
- **Packed again** (`_repack`) once a quarter of the list is dead: 10 ms in the hotel, so only on the worker, at the
  end of the analysis that's there anyway. A settle done whole on its frame never packs; its few lists wait.

**Held to main** (`tools/loads_sum.gd`, a process a building, all fifteen specs, from the top and after each break
at rest; this time with a hash of every support's handed-down loads as well, and a `_repack` forced between
breaks): **165 of 165 lines the same as main's, to the last digit and the hash.**

**The town** (three runs each, this workspace, main 18b7499b; the memory readings two games at a time):

| | Main | Now |
|---|---|---|
| Planned town (16 stand-ins), Godot's own count, MB | 3,500.5, 3,500.1, 3,500.2 | **3,489.7, 3,489.8, 3,489.5** |
| Planned town, warmed peak, MB | 4,078, 4,080, 4,083 | 4,072, 4,078, 4,067 |
| Today's valley, no TownMemory, own count | 3,226, 3,225, 3,225 | 3,221, 3,221, 3,219 |
| Today's valley, no TownMemory, warmed peak | 3,822, 3,803, 3,802 | 3,823, 3,801, 3,800 |
| Today's valley, warmed peak | | 3,686, 3,688, 3,686 |
| after the run in | | 3,694, 3,705, 3,704 |

**About 10.6 MB of Godot's own count in the planned town** (12.6 was the sum of the containers alone). The process's
peak is about 8 MB lower on the average, inside its own spread. `town_peak_held_mb` 4,120 -> 4,110 (the highest run
and 32 MB); `kb_per_member_held` and `kb_per_resting_member_held` stay (the hotel reads
11.6 whole and 6.6 at rest, as before: its test runs no analysis). The run into town: making members 0.66 to
0.80 ms a tick at worst, none over 1 ms, no building made whole.

**Checked in play as well:** a throwaway copy kept main's table beside the packed list, every change made to both,
and compared them at every read: the valley's save test (a blast, a cut, a hole and a break in the general store,
then the load) 129,137 reads, none different, and every building's lists the same before and after; the loads,
settle and trestle tests, none different, 31 updates over an unfinished run among them.

**Still not done:** the light reading rows (11.5 MB; #2262 with Sean); the furniture's batch meshes on a worker
(33.6 MB; `src/props/prop_batch.gd` is the prop lab's); kit members as rows.

## Part 2, fifteenth piece (#2209, #2262 A): the light reads resting boards from their rows

Sean answered A (27 Dec). The code is art's `src/render/room_light.gd`.

**What was kept:** when a lamp's or a window's ray landed on a resting board, `Structure.look` made the board, out of
the tree, for the light to read its colour, wood and char, and kept it. **Now** `look` hands over the board's row,
`RoomLight` reads the material and the wood there (`hit_albedo`), and it remembers what it met by structure and id
(`_met`). No board is made for a look.

**Held to main** (`tools/light_sum.gd`, new: every room's lamps, their rays' hits, bounces, openings, sun patches and
fills written down in full, in the valley at 10:00 and 22:00, with the town as it loads, all of it at rest, and after
a visit). One machine, main fcab06cf against this:

| | Lines | Different |
|---|---|---|
| Main against itself | 3,659 | 0 |
| As the game plays | 10,980 | **0** |
| Nothing held, so the hotel and saloon B are read wholly off rows | 10,980 | **0** |

`tests/test_room_light.gd` is unchanged and passes; `test_town_memory` has a new test (saloon B's and the undertaker's
lamps read the same whole, at rest, and whole again, and no board is made).

**What it gave** (this workspace, warmed; the memory readings two games at a time):

| | Main | Now |
|---|---|---|
| Planned town (16 stand-ins), own count, MB | 3,491, 3,491, 3,490 | **3,488, 3,488, 3,488** |
| Planned town, warmed peak, MB | 4,082, 4,074, 4,072 | 4,060, 4,067, 4,068 |
| Today's valley, no TownMemory, own count | 3,223 | 3,222, 3,223, 3,222 |
| Today's valley, no TownMemory, warmed peak | 3,795 | 3,804, 3,810, 3,804 |
| Today's valley, own count | 3,145 | 3,145, 3,143, 3,143 |
| Today's valley, warmed peak | 3,680 | 3,697, 3,680, 3,680 |
| after the run in | 3,702 | 3,719, 3,692, 3,697 |

The run into town: none of its ticks has a light reading a resting board, on main or here, so nothing of this piece
runs on it. Ticks over 1 ms: 0, 4 and 1 over three runs (worst 0.88, 5.33 and 2.54 ms), main 1 in its one run (4.66).
Each comes with a handful of boards made in the slices, as many as on any quiet tick; no building made whole.

**3 MB, not the 11.5 #2262 promised.** `--floor` on both: what it called "the boards a light has looked at" is **12.0 MB
on main and 12.0 now**. The boards made for a look were 3 MB on top, and those are gone. What the 12 MB is: below.

**What the 12 MB is: the boards the furniture stands on, not the light's** (27 Dec, #2283; every wake and touch counted by
who asked, today's valley, warmed). A resting building's boards made again in the load: **760 by furniture finding its
feet** (612 floorboards by `KitProp._find_footing`, 97 wall boards by `_find_nails`, 51 by `GlassProp._find_footing`), 64 by a
window's ray that goes on past a board, 29 by the undertaker's stains: 853, against the 812 the far six buildings keep as
nodes. A prop looks at its boards by the node four times a second (`_has_footing`) and pins them (`pins_of`), so they
can't rest as things are. The tool let the furniture's pins go first and the day's hold (`touched_hold_s`) second, and
the second step got the name; it's renamed.

**Letting go of what the light holds was tried, and isn't worth it** (Sean's yes to it on #2283 was given on the wrong
figure): `Structure.look` holding nothing, but for the boards the sun's patches lie on. At the crossroads it frees no
board at all; after a visit 408 (44,341 resting to 44,749, about 2 MB). And 33 to 45 of the 46 to 66 lit sun patches
change, by up to 22%, for they land on cells and take the default colour (below). The code was taken out again.

**What would free it:** a prop keeping its footing by structure and id, as `RoomLight._met` does, so that its board may rest
(at rest it hasn't gone or moved). It's `src/props/kit_prop.gd` and `glass_prop.gd`, art's files, and wants the sun
patches' colour put right first, or more of them land on resting boards.

**Found, on main as here, and left** (mending either changes the light): a window's sun patch that lands on a resting
board takes the default colour, not the wood's (`_sun_patch` reads the ray's collider, which is the cell; the hotel's
opening 32 has a gain of 0.56, 0.47 with the board whole), and so does a sun shaft (`sun_shafts.gd`,
`RoomLight.drawn_albedo(hit.collider)`). `Structure.look` and `hit_albedo` would mend both. And a window's ray that
goes on past a board still makes that board (`_floor_under`: 61 near the start, 221 with the whole town at rest).

Guards: `town_peak_held_mb` 4,110 -> 4,100 (the highest run and 32 MB). `kb_per_member_held` and
`kb_per_resting_member_held` stay: the hotel reads 11.6 whole and 6.6 at rest, as before (no light in its test).

**Still not done:** the 12 MB of boards under the furniture (above, after the sun patches' colour); the furniture's
batch meshes on a worker (33.6 MB; `src/props/prop_batch.gd` is the prop lab's); kit members as rows.
