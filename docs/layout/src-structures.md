## src/structures

- Memory (#1259; `docs/reviews/2026-11-member-memory.md`): `tools/member_memory.gd -- --spec=...` builds one
  spec alone and takes it apart a part at a time (KB a member by part); `tests/test_member_memory.gd` holds
  the hotel to `FrameBudget.kb_per_member_held`; perf_bench `--world=valley --scene=load` prints the valley's
  `memory` line against `valley_peak_mb`. Strips share a mesh a shape (`PropKit.shared_strips`, as boards,
  #1246); a board batch's shadow is merged from its members' arrays and places (`Structure._shadow_source`).
- The support graph (#1239, #2121): `Structure.infer_from_geometry`, Structure's and SpecBuilding's both:
  the pairs from `near_lists` (a sweep over the boxes, native `BoxPairs` or the script's), each
  member's tier and kind worked out once; `tests/test_support_graph.gd` holds the old ways and
  checks the graph is identical, in order. It's kept packed (`support_graph.gd`, `SupportGraph`: shared int
  arrays, a row a member; ~0.35 KB a member, was 2.6). Read a member's links by `touches()`, `rests_on()`,
  `holds_up()`, `bearing_point/box(k)` (lists to read, never to change); change them only by `rest_on`,
  `note_touch`, `stop_resting_on`, `no_longer_holds`, `forget_link`, `clear_links`, which give that member lists of
  its own. A structure that frames its own links (trestle, track, wall) has its own lists.
- An analysis's working copies (#2121): a `LoadRecord` a member (~5 KB) and its geometry note (~2 KB) are let go
  when a whole-building analysis is done (`let_go_of_records`; `warm_analysis`, a slice a frame); its results stay and
  updates take again the few records they need.
- `doors.gd`, `door_leaf.gd` (#1883): the town's doors. `Doors` (one in the valley, `ValleyWorld.doors`; group `doors`) takes in every valley building's leaves (`add_buildings`), swings the moving ones (unbatched while they move, `_batch_new` at rest), opens a shut leaf a townsman comes within `folk.reach_m` of and shuts it once he's gone, stands each place's doors by the book's hours (`_stand_by_hours`), and is a save section (`doors`). `pose_built` runs in `Structure._before_batch` (SpecBuilding `doors_on`, set by the valley and Homestead). The player's side is `src/player/player_doors.gd` (PlayerKnock yields E to it at a leaf). Traps: a leaf's `posed_deg` meta is its angle now (DoorLeaf.of reads it as built); a mission's own doors (`_latched`, `_barred` walls) are left out. Iron leaves (#1995, the jail's gate and cells, `stone.gd` `_iron_leaf`): built shut (`posed_deg` 0), their own lock and key on the hinge member (`door_lock`, `door_key`), so `outside` is false and the hours leave them be; `locks_in` refuses without the key from both sides.
- `batten_door.gd`, `door_kick.gd` (#1882): a plank door's members (`BattenDoor.build`; `parts`, `hang`) and a leaf's kicks
  (`DoorKick.of(leaf)`, `take`; the mission's own door: `DoorKick.hung`). Nothing bends (#1914): each part cracks by
  `WoodFracture`, drawn on workers (`KickTicker` hands them over). Restraint (#1921): kick 1 rattles, then one crack on
  the plank under the boot grows (`crack_most`); the leaf loosens (`_give`); the burst breaks only the hold (`_burst`: the
  bar snapped or dropped off its torn bracket, `_tear_loose`; a latch's keeper) and the leaf swings in whole (`step`:
  hinge drag, the bang, `rebound`); the bar's pieces made ready on workers (`_prepare_pieces`); no settle on the burst.
  Sound in layers: `door_sounds.gd` (`DoorSounds`, Sean's recordings in `assets/audio/door/` when they land); chips:
  `wood_chips.gd` (`WoodChips`, pooled). Kicked parts stay out of the batch (meta `kicked`). Traps: a batten leaf is many members under its hinge
  plank's id (`leaf_parts`): remove or move them all (`BattenDoor.parts`); `DoorKick.play_seed` is the tests' grain only
  (the game's is `Doors.grain`, saved); pieces carry collision exceptions with the leaf they left.
- `wood_fracture.gd` (#1914): wood that cracks instead of bending, for any wooden member (`WoodFracture.hit(m, at, dir,
  worth)`; numbers `config/wood_fracture.json`): cracks along the grain in the member's meta `cracks`, saved by its
  structure (`cracks`), drawn rigid (`build` is pure: `redraw` runs it on a worker, `rebuild` now), torn faces in the
  member's fresh wood on a child `Fracture`; `pieces` breaks it along a crack and across through its fibres. Traps: a
  member carved by shots keeps its carve (its cracks wait); worker tasks must be high priority (the low ones queue behind
  the sound synth's warm-up for seconds).
- `church_tower.gd` (#1142): the church's bell tower, belfry, louvres, spire and pointed window heads, called from `SpecBuilding.build` when the spec has a `tower`; the cemetery is `src/world/cemetery.gd` (`config/cemetery.json`), placed by `ValleyWorld._make_church` and `_make_cemetery`.
- `src/structures/` — `Structure` + `StructureMember` (members with IDs, kinds, support tiers and an
  inferred support graph; `settle()` breaks/drops what can't stand, rubble), `StructuralAnalysis`
  (loads down the graph, compression/buckling/bending/joint checks; `config/timber.tres` via
  `TimberTuning`), `FalseFrontBuilding` (shape options: two-storey fronts with `sign_from`, a barn's
  `gable_front` + `loft_door` + `gable_sign`, `batwings`, `window_bars`, `porch`, `furnished`,
  `interior`: store, telegraph, doctor, bank: each furnished in members, with its lamps),
  `SashWindow` (#826: a lined double-hung sash, a glass member a light, dusty glass in
  `window_glass.gdshader`; the spec builder makes one for a window with `lights`),
  `Storefront` (#1053: a window's `show` is plate glass with a transom row over a panelled bulkhead; an
  opening of type `recess` a recessed entry, its door set back with angled glass and a ceiling; an
  opening's `header` its header's depth),
  **`SpecBuilding`** (`spec_building.gd`, with `stair.gd`, `marks.gd`, `stone.gd`; R1, #975: the one
  builder of every spec building, in the game, not a lab's; its specs are `config/buildings/*.json`,
  which the export ships by `*.json` and which must never sit under a `.gdignore`, #1003; the
  gunfight lab's `extra_furniture` is a var on the one building, set before it enters the tree;
  a common-rafter roof (`frame.rafters`) is tied by a loft's ceiling joists, or with `frame.trusses`
  by queen-post trusses on the plates with purlins under the commons and the room open to them, #1203;
  #1379 split its code, the state and the public calls staying on the builder: `building_openings.gd`
  (`BuildingOpenings`, `doorways`: a wall's openings, door leaves, the corner entrance (its leaves laid back by the inside
  wall, `CORNER_OPEN` 160 degrees, #1528; `Checks.door_swings` sweeps to a leaf's `open_deg`), the line shack's barred and latched doors),
  `building_stairs.gd` (`BuildingStairs`, `stairwork`: stairs, landings, balconies, gallery rails, a side ramp, ladders),
  `building_furnishing.gd` (`BuildingFurnishing`, `furnisher`: hung things and repair jobs, the chandelier, furniture, lamps, kit, dressing, the stage),
  `building_use_points.gd` (`BuildingUsePoints`, `usepoints`: use points, `traffic_ways`); each holds `bu`, the builder),
  `Boardwalk` (#1459: stands as built, `test_valley_town`; joists butted over posts, a member grounded by
  `ground_at` under it, its awning's posts to the ground, its ledger `held` meta: grounded, by the building;
  `StructuralAnalysis.ONE_BEARING`: a post's two edges are one support for tipping), `HitchingRail`, `WaterTrough`, `Well` and the windpump's tank (group
  `water_source`, as the trough: a bucket fills there), `Windpump` (its wheel turns; drawn, not
  members), `Corral`. Wood `iron` (the bank's safe, the windpump's rod and pump): a ball stops on
  it and glances off as metal, it doesn't burn, it isn't carved. A structure draws its untouched members as one mesh
  per material (`batch_meshes`); `unbatch(m)` (a hole, a cut, breaking, burning away) shows the member's own.
  **Fire in the batch** (#434): heat no longer unbatches. `show_fire(m, char, glow)` (FireSystem)
  keeps each member's look; a batch with any (rebuilt once with them) carries each vertex's
  member's place in CUSTOM2 and draws `char_batch.gdshader` over itself (`looks[64]`, a piece's
  members); a member drawn on its own has the shared `char_overlay.gdshader` with its look as
  instance uniforms, carried over when it's unbatched or snaps (`_own_fire_look`); both share
  `char.gdshaderinc`. A KitProp leaves its PropBatch when it heats.
  **Library boards** (#765): a member drawn by the material library's `scan_wood.gdshader` (its mesh's
  meta `board_frame`, made by `src/structures/spec_building.gd`) batches only with its material's
  boards facing the same way, merged and drawn in that frame (`_batch_axes`) with their CUSTOM0-2
  channels (the shader reads a board's axes from its node); no fire places on those batches.
  **The wood batches' shadows joined** (#2118, `wood_shadows`; `-- --no-wood-shadows` off): instanced batches of
  one board shape whose materials agree on what scan_wood's vertex stage reads (`warp_gain`, `joint_close`,
  `raw_cut`) cast as one shadow-only MultiMesh (`_wood_shadows`, "WoodShadow") of their instances, drawn by
  one of their materials; the batches cast nothing. A member out of its batch has its rows zeroed
  (`_wood_zero`: at once, or when shown for `unbatch(m, true)`), sent before the frame's drawn; a batch
  taking a board the copy never had casts its own again (`_wood_leave`). `join_wood_shadows(on)`: the A/B.
  **Members at rest** (`rest_batched`, on; `-- --no-member-rest` off; docs/briefs/props-scale.md): a
  batched member is its body alone (`StructureMember.rest`: its mesh and shape nodes out of the tree,
  kept, the shape held on the body as a shape owner, so it's still the collider); `realise()` puts
  them back as child 0 and 1 before anything reads them (`unbatch`, `add_hole`, `carve_hit`,
  `shatter`, the voxel mesh). Read a member's mesh with `drawn_node()`, never `get_child(0)`,
  unless it's been unbatched. The street went ~31,700 -> ~16,000 nodes. Falling (`_drop`), a
  member's nodes go straight into its new body (`unbatch(m, false, true)` leaves them aside,
  `take_parts()` hands them over), and the body is made up whole before it enters the world
  (`_new_rubble(ids, false)`, `_enter_rubble`; its members' `member_broken` after): a kit prop's
  ~20 members each put back, moved and registered with a body already there was ~1 ms a prop (#538).
  A building's timber cracks and panes sound at most `breaking_limit` (GameAudio's voice limit) a
  tick each (`under_this_tick`; what's heard, `Events.noise`, once a tick as before).
  **A member's `look`** (art, 2026-10-26, #405): the wood its mesh is drawn in when not its own
  (`drawn_wood()`); `wood` still decides the timber, ballistics and voxel tunings. A building's
  inside floor and framing (`FalseFrontBuilding.INSIDE_LOOK`/`INSIDE_KINDS`, not the porch; the
  saloon's balcony and stair) are drawn in `int_r1_floor`/`int_r1_framing`, Sean's A; a cut
  piece keeps its member's look, and the kit's inside fixtures (counter, shelves, table) take
  `wood:int_r1_*` looks.
  **Fittings** (`Fittings`, a node at the end of the test street): four physics frames after load
  it finds every prop, lamp and drawn thing in a structure or the street's dressing whose bottom
  is off the ground, and the members its box touches (a shape query on WORLD, 4 cm round it) and
  the fittings it rests on; a quarter second at a time it looks, and when every member is gone
  (broken, consumed, moved) and everything it rests on has fallen, it becomes a RigidBody3D in
  group `fallen` (DEBRIS under 0.6 m, else WORLD) and falls; a lamp in it landing at 1.5 m/s or
  more `smash`es (burning oil). Painted signs are the sign member's children and go with it;
  loose bodies and invisible things (a stair's ramp) aren't fittings. Not saved yet.
  **The analysis carried over** (issue #374, 2026-10-25: a stick in the spec saloon froze the game
  11.6 s here, the settle's 64 rounds each a fresh analysis of 5,150 members): a structure keeps
  `last_analysis` and `start_analysis()` brings it up to date (`StructuralAnalysis.begin_update`)
  for the members marked changed since (`mark_dirty(id)`: broken, holed, charred, a man seated on
  it, a cut's new ends, the ground dug from under it; every path that sets `broken` marks, the
  fire marks its burning members each `settle_every`), working out again only what the change
  reaches: the broken member's `touching`, everything they hand load down through
  (`supported_by`), what lost its last support (`falling`, up through `StructureMember.dependents`)
  and its neighbours; the rest keep last time's loads (by contributor: 24 bytes a load,
  the contributor numbered by its row in the support graph, `LoadRecord.row`, #2209; ask `received_by(id)`).
  **They're one packed list a building** (#2209: `_packed`, `_at[number]` where a support's begin): from the top
  a member's list is packed as it's worked out, on whatever thread; an update's `begin_update` takes the lists
  it will change out into `_received` (by id), and the worker packs them back (`_repack`, 10 ms in the hotel)
  once a quarter of the packed list is dead. A support's loads are in one place or the other, never both, once an
  update has begun. Never hold a second reference to `_packed` while it's added to: the next write copies it all. **What it
  found is kept packed by that number too** (#2209: `_load`, `_util`, `_crit` 8 bytes each and `_mode` a
  byte a member, NaN or 0 for none; as four dictionaries by id they were 83 bytes a load and 64 each of
  the rest): ask by id, `load_of(id)`, `utilisation_of`, `mode_of`, `critical_t_of`; `load`,
  `utilisation`, `mode` and `critical_t` are still there as dictionaries by id, **made on each read**
  (take one once, never index it in a loop). Full from the
  top when the graph is new (`infer_supports` → `invalidate_analysis()`), a third of the members
  changed, every 30th routine check (FireSystem `FULL_CHECK_EVERY`), or `-- --full-analysis`
  (`Structure.incremental` off: the before). `overloaded()` breaks ties by id. `settle(budget_ms)`:
  rounds while the frame has budget (`SETTLE_FRAME_MS` 6, the blast's and a body impact's), then
  the FireSystem's (its queue: below); a settle with many changes waiting (`SETTLE_DIRTY_NOW`), an analysis far from done
  (`SLICE_LEFT`), one the FireSystem is already settling (`FireSystem.settling`: a piece of a
  blast's collapse landing on a joist was a whole round, ~15 ms, on the stick's next frame, #538)
  or a big building's first (`SLICED_ABOVE`; also queued when built,
  `queue_check`; a blast's settle, `first_sliced`, any first bigger than the frame's share or than
  `BLAST_FIRST_WHOLE` (24), #538: Main Street's store's was ~100 ms on a stick's frame, a boardwalk's
  ~10) goes straight to the FireSystem (which sits out the tick a stick goes off on,
  `FireSystem.sit_out`: a lit stick asks a tick ahead); a round drops at most `DROP_PER_ROUND` members (whole
  clumps). `tests/test_settle_incremental.gd` holds it to the full analysis member by member.
  **The analysis on a worker** (more-cores step 8): `StructuralAnalysis.advance` reads no member,
  only its `LoadRecord` (weight, capacities, weakest point, supports, geometry: the member's own
  methods, worked out on the main thread). A structure keeps one a member (`load_record`; `record_of(id)`
  for the analysis, from the row of one at rest as a row), taken
  again when it's been `mark_dirty`'d since or for an analysis from the top (`records_all_stale`).
  **The sums in the native plugin** (#2324): where the plugin is, a `Structure`'s analysis hands each member to
  a `LoadCore` (`_hand`: a member or row whose links are the graph's own goes as its row and its state,
  `LoadCore.take_row`, the core reading its supports, their places and the taps from the packed `SupportGraph`
  it was given; a cut's ends and anything with links of its own as its whole `LoadRecord`, `_hand_record`), and
  the core does `_advance`'s work: the same sums in the same order, so every load, utilisation, weakest point
  and mode is the script's to the bit (`tools/loads_sum.gd` on every building; `tests/test_native_loads.gd`
  holds the two to each other on the store and through saloon B's collapses). The core keeps a member's
  record between rounds (`Structure.record_held`/`record_read`, the rule `record_of` keeps), runs a round on
  the plugin's own pool (`start`/`wait`; gdext objects can't be called from Godot's workers) and lands it on
  the tick the script's would. `begin`/`begin_update` (what's gone, what falls, what to work out again),
  masonry's analysis, the trestle's and kit props' rules, the settle queue, `_snap` and `_drop` are GDScript's
  still. `StructuralAnalysis.native` (off with `-- --analysis=script`, or with no plugin) switches back to the
  script's sums; `tools/loads_time.gd` times the two from the top.
  **A collapse runs on to its end** (#2326, Sean's B on #2323; it stopped after 64 rounds, a floor left hanging):
  round after round until nothing is over its limit and nothing hangs (`Structure.apply_round`: the worst
  overloaded member snaps, and what has nothing under it falls in the same round; it's out of the sums
  already, so when it falls changes nothing that snaps). In the queue what hangs is taken loose first, each
  member drawn on its own from now (`loosen`, `LOOSEN_A_TICK` 12 a tick, a big clump within `LOOSEN_WITHIN`
  40 ticks), then goes as one clump (`_drop_clump`); a round and the next one's analysis are on ticks of their
  own, so a fall is about two and a half ticks a round and ~1.1-1.4 ms a tick here (saloon B's corner: 768 members
  over 350 ticks; its far corner 2,060 over 760). Past `TURN_ROUNDS` 64 rounds a building gives way to another
  that's been asked to settle, and takes its turn after. `tools/loads_time.gd -- --fall [--far]` times one and
  says what it left; `tests/test_collapse_runs_on.gd`. Trap: two falls in one game can differ by a board or two,
  by where the rubble lands (#1357); a test that holds one to another turns strikes off (`impact_toughness` INF).
  Trap: whatever changes what a member rests on marks it dirty (`_relink`: a cut's stub): its record's kept otherwise.
  The settle queue (`SettleQueue`, src/structures/settle_queue.gd, group `settle_queue`; a FireSystem's child,
  run from its tick, or the valley's own, on its physics frame, #1128; `Structure.settle` hands an over-budget
  settle to `SettleQueue.find`, none = whole on its frame): `start_analysis` (main), the records copied a slice a frame (`prepare`,
  `CHECK_MEMBERS` 120 for a routine look, `SETTLE_MEMBERS` 150 a slice while it's coming down,
  `SETTLE_FRAME_MS` 2), the rest on a worker (`run_async`, the pool, high priority), applied
  (`apply_round`) on a tick fixed by its size (1 + members / `WORKER_MEMBERS_A_TICK` 200), never
  when it's done, so a run is the same with and without it (`-- --analysis-worker=off`: the same work on the
  main thread on the same ticks). Anything that touches an analysis or its records
  (`start_analysis`, `settle`, `apply_round`, `begin`, `prepare`, freeing the structure) waits
  for the job first (`wait_analysis`); another analysis begun meanwhile (`analysis_epoch`) or a
  `queue_settle` throws the worker's results away and begins again (#454). Under
  `World.deterministic` the budget counts members (`MEMBERS_A_MS` 15; a record is a sixth of one).
  **Batches**: a material's batch rebuilds from its own members (`_batch_members`) within
  `BATCH_FRAME_MS` (3) of a *drawn* frame for every structure together (`_batch_frame*`, static;
  was each structure's 6 ms on each physics tick, 90-163 ms a frame under the catch-up, #459), the
  rest on the next `process_frame`. Each piece's members are gathered on the main thread (their
  mesh arrays read once a mesh, `_mesh_arrays`) and merged on a worker (`_merge_members`: what
  SurfaceTool.append_from makes, held to it by `test_batch_rebuild`); only the ArrayMesh is made
  here (`_batch_done` → `_apply_batch`); a batch changed meanwhile (`_batch_gen`) stays dirty.
  Under `World.deterministic` (and quitting) the merge runs in place. A cut's ends join a batch of
  their material (`_batch_new`; drawn on their own till it's built: `_hide_after`). The
  shadow-only merge of every batch is plain arrays merged on a worker thread (`_shadow_soon`, at
  most every `SHADOW_REBUILD_GAP`; no rendering calls off the main thread: they deadlock against
  a main thread that waits, and a mesh made on a worker was used before the server had it, #538).
  Its ArrayMesh on the main thread is `shadow_set` (~30 ms for the spec saloon, a second apart while
  it changes), never sooner than `SHADOW_FIRST_WAIT` (0.3 s) after the change that asks for it (it
  landed on a blast's next frame). GameQuit waits for both (`batches_running`, `shadow_running`).
  **SpawnQueue** (`src/structures/spawn_queue.gd`, #538; one per tree, group `spawn_queue`): the
  loose bodies a break makes, `PER_TICK` (120) bodies a physics tick at most, in the order asked,
  `SOON` (a cut's flying pieces, `Structure._make_chunks`) before `LATER` (glass shards,
  `StructureMember._make_shards`). A kit prop blown loose counts its members against the tick
  (`SpawnQueue.spent`: each a mesh and a shape moved into its body, as a shard is a body; the
  saloon's 27 props are 488 members, so the shards wait a tick). A kit prop's blast push and tipping over stay on their tick
  (queued, three sticks brought the spec saloon down to 450 members, not 240).
  A job that fits the tick's room with nothing ahead of it runs at once (a ball's pane shatters on
  its tick, as before). Counted in bodies, never time (World.deterministic); after every system's
  tick (`TICK_PRIORITY`). (Holding all of a blast's bodies to the next tick saved ~30 ms of its
  frame but made `test_settle_incremental`'s worker/main-thread pair break different ground
  boards run to run: not done.)
  What breaks is decided and shown on its tick (the pane hidden, the board's ends, the settle);
  a cut's pieces' velocities are drawn then too, so they fly as before, a tick or few later.
  **Rubble at rest** (`RubbleRest`, `src/structures/rubble_rest.gd`, #459; `-- --no-rubble-rest`
  off): one per world (a child of the street, made by `for_node`; not under Compatibility, as
  PropBatch). Rubble (`Structure._new_rubble`) and shards (`StructureMember.shatter`, GlassProp)
  are `watch`ed; a piece that hasn't moved (`MOVED` 1.5 cm at its far end) for `REST_AFTER`
  (1.5 s), asleep, frozen or awake, joins its 20 m cell: its mesh arrays (in the cell's space,
  non-indexed) are drawn as a new **chunk** of the cell (per material and char overlay; joined
  on a worker, its meshes made `MESH_MS` a frame, shown when all are), at most every `BUILD_GAP`;
  past `MAX_CHUNKS` the cell's chunks are made one. Its own mesh nodes leave the tree once its
  chunk shows (`_tidy`, a share a frame); its shape nodes only while it's frozen (`_shapes_aside`:
  held on the body as shape owners). A body's shapes changed wakes it: done to awake piles it was
  1.4x the physics step; done as a pile fell asleep, it woke the whole pile on the next tick, every
  time it slept (#584: ~900 pieces awake most of a minute; `-- --rr-shapes-asleep` the before, a
  lab switch). Its sleep is never forced. Let go (nodes back, its stretch of
  the chunk zeroed in place, `_zero`): moving or moved (`_look_at_stirring`, woken pieces every
  `STIR_TICKS`), shot/blasted/shoved (`let_go`: Ballistics, Blast, PlayerShove), the fire or a
  break touching its member (`touch`: `Structure.unbatch`, `_own_fire_look`; then held `HOLD`),
  broken up, or its body leaving the tree (its kept nodes freed with it). A kept node carries
  `rest_body` (its body: `StructureMember.world_aabb`, FireSystem's `_lying_still` read it);
  a resting body carries `resting_in`. Glowing pieces don't join. `counts`/`refused` for the
  bench (`perf_bench --census-by`: `rubble_rest`, and what's on loose bodies by state).
  **Restless rubble held still** (`RubbleSleep`, `src/structures/rubble_sleep.gd`, #585;
  `-- --no-rubble-sleep` off): Jolt sleeps a pile (an island) only when every body in it is
  still, and after dynamite one restless piece (wedged and spinning, a jittering fitting or
  glass prop, a bone fragment twirling) kept hundreds awake for minutes. One per world (made by
  `for_node` from `Structure._enter_rubble`). Every `EVERY` (0.5 s, the look spread over the
  ticks between) it looks at the awake bodies in `GROUPS` (rubble, fallen fittings, bone
  fragments, shards, chips, spent cases) and loose glass props' bodies: one whose middle has
  stayed within `STILL_M` for `STILL_S`, with no break within `QUIET_M` of it for `QUIET_S`
  (`disturbed`, from Structure's `_wake_near`/`_wake_near_all`), still moving faster than
  `RESTLESS` at some point (turning in place), is frozen static (`held_still` meta); so is a quiet
  one still awake `QUIET_AWAKE_S` past its spell (#647: kept awake by a ragdoll or bone chips in
  its pile, which aren't looked at). Held pieces are kept by 1 m cell (`_held_within`). Let go
  (unfrozen, awake): `RubbleRest.let_go` (ball, blast, shove), `RubbleRest.touch`, a break near
  it (`disturbed`), rubble landing on it (`_on_rubble_hit`), Ground's dig; one let go so lets go
  what's held lying on it (`_lying_on`, a shape query, three deep), and its still spell begins again
  (#1595). A heavy body at speed lets go what's held in its way before it touches (`clear_way`:
  TrainWreck's cars, faster than `WAY_SPEED`, within `WAY_TICKS`): held is static, and a let-go on
  the contact report came a tick late (the trestle's engine stopped dead on a held guard timber). Putting whole piles to
  sleep from here doesn't hold (the contact monitor's 4 contacts a body don't show Jolt's
  islands), nor damping the restless one to a stop; freezing one wakes the sleeping pile it
  touches once. `counts` for the lab (`bf_blast`'s `rubble_sleep`).
  **What rubble reports** (#626): a piece reports its contacts (`max_contacts_reported`
  `REPORTED`, its `body_entered` to `_on_rubble_hit`) only while it's faster than `REPORT_ON` x
  the harmless speed (off under `REPORT_OFF` x; `Structure._report`, from `_physics_step`), or
  over a dug tile (`Ground.rescue` reads its contacts). Godot's JoltBody3D turns Jolt's manifold
  reduction off for any body that reports, and changing it wakes the body (so only awake pieces
  are changed); turned on, its first reports are what it already touched (`reports_from`).
  **What a hit gives** (#1357): a piece breaks a member it strikes by `Structure.struck_energy`, ½·m_eff·vₙ²
  at its contacts' centre with that member (m_eff from its inertia, vₙ along the normal; `v`/`w` meta its
  velocity before the step), not all its ½mv²: a flat landing gives nearly all, a timber's end a quarter, a
  graze nothing. A blow to a man goes the same way (#1364, `Structure.strike`: the energy, m_eff and the contact
  point for `take_blow`; the speed taken against his animated limb's own, never more than ½mv²), so a board swept
  past his legs isn't all of its ½mv² on the nearest segment. Sounds and breaking up still go by its whole speed.
  `tests/test_collapse_steady.gd` runs the sawn girder after churns of 0-5,000 bodies and wants the same.
  `-- --rubble-contacts=always|off` the lab's before and none. **No read back**: a mesh's arrays
  come from `MemberMesh.arrays_of` (kept on the meshes `MemberMesh.made` makes, a primitive's made
  again, any other read once and kept) and `MemberMesh.placed` (append_from + deindex without the
  renderer): `surface_get_arrays` on Vulkan stalls for every frame in flight
  (`tools/readback_cost.gd`); RubbleRest's `_part` and `Structure._member_inputs` use them.
  **Particles**: a new GPUParticles3D starts emitting, so setting `emitting = true` on it again
  cancelled `finished` and one-shot bursts never freed (225 alive in a blaze, #459): every
  one-shot sets `emitting = false` first (ImpactEffects, Blood, BlastCloud, FireFX.steam, the
  bucket's spray).
  **Cut** (`Structure.cut_member(m, t0, t1, push)`, docs/briefs/blast-surfaces.md step 2): the stretch
  t0..t1 of a member flies as ~0.3 m pieces of rubble (DEBRIS when small); what's left either side
  stays as members `<id>/a`, `<id>/b` relinked to the old one's neighbours (`_relink`, the rules of
  `infer_supports` for those alone); the member is broken with `cut`/`cut_pieces` meta, saved in
  `to_dict().cuts`; `Events.member_cut` tells Fittings (what stood on a piece stays; Fittings
  keeps each member's items, `items_on`, #538). In `break_members` the cuts' wakes are one pass
  (`_wake_near_all`); a building's breaking noise is heard once a tick (`first_this_tick`).
  **Voxel damage** (docs/DESTRUCTION_BRIEF.md step 2; `config/voxel_damage.tres` via
  `VoxelDamageTuning`): a member hit for the first time gets `voxels`, the native plugin's
  `VoxelMember` (64 cells a metre, a whole number per side so the uncarved member is its box);
  `Ballistics` walks the solid runs a projectile meets (`solid_runs`) and each is carved
  (`carve_hit`: the channel at the projectile's size, plus spall from the energy spent and the
  muzzle blast, split along the grain, ragged, the wood round it torn: fresh-cut faces), chips
  thrown (DEBRIS, frozen after 2.5 s), meshed on the plugin's workers and swapped in by
  `VoxelWorks` (one per structure; collision a ConcavePolygonShape3D). Drawn (#2020, `CarvedSkin`):
  the outside is the member's own mesh as built (kept on its node, meta `carve_src`), every channel
  carried, split along the voxel grid's planes through each hole and the pieces over carved cells
  dropped (on the box's faces by the carver's outside quads, off it by `runs`); its material, frame
  and texels unchanged; its dress layers (baize) cut the same way, kept where wood is under them
  (`layer`). The hole's faces (`Carved`, the carver's inner surface) are a board in the
  member's frame (a library board's own seed and warp, so they bend with it), drawn in raw wood:
  `scan_wood.gdshader`'s `raw_cut` from its own library material or its wood's (`_fresh_material`,
  `CarvedSkin.raw_material`; WoodFracture's torn faces and the chips too; stone keeps its tile; open: a turned member's hole walls are its box's); `section_left`/`weakest_t`/`weight` read the
  voxels (holes within the member's depth along the grain count together). No plugin (web) or
  `enabled` off: holes drawn by `member_holes.gdshader` as before.
  **A body thrown into timber** (`BodyImpacts`, one per limp man, since 2026-10-21): near any
  member (a 1.6 m probe round his pelvis every 10 ticks) his parts' contacts are reported; a
  member breaks (`break_member`) when the level work of stopping him on it passes
  `impact_toughness` × its volume (as rubble's), and an upright one whose top nothing holds
  (its cap broken) tears off its nails when his bearing on it, times the height, passes
  `nailed_moment` (`joint_moment` scaled by its section). From above (#759): only boards
  (`ABOVE_KINDS`: roof and floor boards, never judged from the side) and a railing's members, only
  while his middle comes down past `body_above_speed`, each push at that speed (a foot or shin
  under him carries `body_feet_share` of his weight), against `capacity_above` (its breaking load
  where he lands, over the span between the supports either side, × `body_stop`); the span drops out
  (`cut_member`), the rest stays nailed; a board on no timber never breaks. Roof boards from
  ~3-3.5 m, a porch roof's ~2.5-3, floors ~6 feet first (`experiments/falls_lab/`). A post set in
  the ground isn't nailed. A man coming down on top of a kit prop (a chair, a card table; #1962) is a
  landing (`_kit_land`): the work of stopping him on it, every part on it summed over the stop (Jolt's
  contact impulses scaled to his real momentum change, `_land_scale`), goes to `KitProp.take_landing`
  each tick; sideways rub as he lands isn't #446's shove. **Railings** (`Railing.build(s, id, from, to, spec)`):
  balusters (kind `baluster`, tier 5) on the floor under each or on given `posts` (a stair's
  treads), the rail on them in spans of up to 1.2 m (trim), level or sloped; the saloon's balcony
  and stair rails and the lab's 1 m railing (group Q) are built of it.
  **Old buildings** (`BuildingAge`, dials `config/building_age.tres`; issue #326): `age_years` on a
  `FalseFrontBuilding` or `Boardwalk` (town.json's `set`, or `age` on a StreetDressing entry) wears it,
  seeded by its id and build seed (nothing saved). `alter` (before `infer_supports`): rough boards
  gone or rotted short (never one a trim hangs on, never left on nothing: `remove_built`), a stretch
  of one wall in newer boards (`WoodMaterials.newer`), shutters on side and back windows (members
  resting on the siding), porch boards gone, a plank replaced, a step cracked in two (`.../a`,
  `/b`). `settle_in` (after): fields move members (`reshape`: whole onto the chord of where its
  ends go, body and collision with it, drawn bent by `MemberMesh.warped` where it bends): the porch
  sags span by span and racks, the ridge sways, the false front leans out above the roofline; then
  `pivot`s: a post kicked out at the foot, boards pulled off their nails, a lap board drooped, the
  framed or gable sign tilted, planks rocked, treads dished. The graph is the as-built one. Interiors
  untouched. `-- --young-town` builds the town new (the before shots: `experiments/old_buildings/`).
  **Masonry** (the masonry lab, step 2; `docs/briefs/masonry-lab.md`, `experiments/masonry_lab/`):
  `MasonryStructure` (a Structure) builds a structure file's expanded elements
  (`config/destruction/structures/*.json`, laid by `MasonryExpander`/`tools/masonry_expand.gd`) as
  members (`wood` the material id, drawn in `stone`, `stone_mesh` chamfered); supports from
  `rests_on`, `touching` from the joints (`MasonryWall`: arrays, each joint bonded or broken).
  `Blast.detonate` hands a masonry structure in reach to `take_blast` (its members skip
  `_member_response`): `MasonryBlast.strike` (spec section 5) breaks joints, frees and cracks stones,
  `_fling` throws them (far leaf first, through the standing stones near it till it's clear), then
  the settle `free_before_settle_s` later. A loose stone's box sheds its mortar (`_loose_shape`, a
  hook in `Structure._drop`); rubble falls a stone at a time (`falls_as` `units`). The analysis checks masonry by `_masonry` (S1 bearing, S2
  bond; never the timber checks); overloaded masonry falls whole (`Structure._gives_way`), with
  what it's still mortared to (`_clump_with`). Numbers only from `config/destruction/materials.json`
  (`MasonryMaterials`); `StructureMember.is_masonry()` is the one "is it stone?" test.
  **Members only where they're needed** (#2200, part 1; `tests/test_town_memory.gd`, `tools/town_memory_run.gd`,
  `tools/valley_memory.gd`; the numbers and what's left: `docs/reviews/2026-12-town-memory.md`): a valley
  building nobody is near keeps its plain members as rows, not nodes. `MemberRows` is the table (a row a
  member, its number its place in the build order; ~0.2 KB; a resting board's values, `board`,
  `board_ground`, `strips_rng` and a strips member's own `strips` and `strips_across`, are columns of it,
  what else few rows have a dictionary of the row's own, `_rare`: #2209); `StructureCell` is one static body standing
  for up to 32 resting members of a batch piece (shape index -> row; 32 because turning one shape of a body
  off has Jolt build the whole shape again), so it's solid where it was; the batches go on drawing it.
  `StructureSleep` (`Structure.sleep`) moves members both ways: `sleep_some`/`sleep_now` (a cell put in
  whole, then its members freed on a later tick), `wake_row`/`wake_id` (one, now), `wake_key` (a batch
  piece's, before its batch is drawn again: `_dirty_batch`), `wake_some` (a slice a tick, the cells nearest
  you first), `wake_within` (the cells a blast's breaking reach covers: `Blast.gather`), `wake_all` (now,
  counted in `whole_wakes`; `-- --trace-wakes` prints who asked). Only `MemberRows.can_sleep` members go
  (`why_not` names the reason); panes, door boards, a door's bar and brackets, anything hit, cut, charred or
  moving, what something holds by the node (`pins_of`: kit props' feet and what they stand on, glass props'
  footing, stair ramps' stringers, dynamite's board) and what was touched in the last day
  (`touched_hold_s`) stay nodes, so damage is never lost and the save's difference reads the nodes alone.
  Whoever wants to hear of a structure's members being hurt connects once to `Structure.member_hurt(m)`
  (sent from `member_damaged`; kit props and what a prop holds, #2209), never to each member's `damaged`:
  a member something is connected to can't rest (`why_not`: "listened to").
  While some rest, `members` holds the nodes, `_order` the nodes in build order (put right when read),
  `member_count` counts both, and a batch's list holds a row's number where its member was. **Whatever
  needs a member gets it made:** `get_member(id)`; `Structure.member_at(collider, shape)` / `resolve(hit)`
  at every query that reads a collider as a member (a ball, a body's contact, a footing, a floor mark, a
  kick, a stain); `member_near` for a contact with no shape; `surface_at` and `boxes_with` read a row
  without making it (a footstep, the sun's shafts); `Structure.look(hit)` hands a light's ray the row
  (`rows`, `row`, `structure`), none made (#2262): RoomLight reads its wood and material there
  (`hit_albedo`) and keeps what it saw by structure and id (`_met`); what it met as a node stays one a day, for a
  ray's hit on a cell isn't its hit on the board to the last digit (every room's light held to main's by
  `tools/light_sum.gd`);
  `get_members()`, `by_stack` and a rebatch make it whole. A settle with an analysis is an update that
  reads a member where it is, its node or its row, and makes none (`StructuralAnalysis.begin_update`; a
  record from a row: `Structure.record_of(id)`, `LoadRecord.take_row`, `StructuralAnalysis.geometry_of_row`,
  the row's own `rests_on`, `touches`, `holds_up`, `bearing_*`, `grounded`, `stack_of`; held to the member's
  field for field by `tests/test_town_memory.gd`, every building's loads to main's by `tools/loads_sum.gd`):
  only what snaps or falls is made (#2209: a ball through a resting barber's wall made 193 for the reading; `--
  --trace-wakes` tallies who asked in `StructureSleep.wake_callers`); with none, `_wake_to_settle` asks TownMemory for the whole a slice a tick,
  then settles. `TownMemory` (the valley's, `config/town_memory.json`; off with `-- --no-town-memory`)
  rests a building past `release_m` once quiet for `hold_s`, makes it again inside `wake_m` (cells within
  `near_m` of you first, in every building), within `wake_ms`/`rest_ms` of structures' budget (timed as
  `town_memory` in its row); a building made far from the start has its first analysis in the load
  (`Structure.warm_now`) and rests there. **No step of it is done at once in play** (#2209: the run in has
  no tick over 1 ms): a pass's pins come a slice a tick (`pins_some` over `pin_nodes`: the structures and
  the glass; only the resting building's own are kept, then `pins_tail`), its table's end and each cell's
  making are calls of their own, and the cells' order by how near reads `_cell_mid` (their middles, packed);
  the list of pin nodes is a tick's work of its own, a woken cell's body is let go on the next call once the
  share is spent, the order's rows come 64 a look at the clock and a resting look 2. **Where a tick's share
  went** (`tools/town_memory_run.gd -- --stages[=ms]`; `StructureSleep.lap`, `stage_us`, `TownMemory.slow_ticks`):
  each tick over the limit by stage (`keeper.*`, `wake.*`, `make.*`, `rest.*`), with the thread's wait for a
  core, the pages it first touched and a control (the same sum every tick, as long as the keeper's share).
  A tick over with no stage long, on a run whose control was late too, is the machine's (a workspace's host
  takes its processor about once every 2.5 s for over 1 ms: the review's eighth piece); hold the keeper to
  1 ms only where the control has no tick over.
  Guards: `kb_per_resting_member_held`, `town_peak_held_mb` (the
  nightly). Traps: a new query that reads `hit.collider as StructureMember` must go through
  `Structure.resolve`; a new reader of every member through `get_members()` makes the building whole.
  **A kit prop's batch, dress and shadow meshes are shared by what they hold** (#2209; `shares_meshes()`,
  `Structure.shared_mesh`: the arrays' MD5 and the format, held weakly): every chair draws the one mesh.
  Never change a batch's or a shadow's mesh in place without `_own_mesh(node)` first (it copies a shared
  one as it's stored); `shared_made`/`shared_found`/`shared_copied` count them, the run tool prints them.
  **So are a kit member's own drawn mesh and its dress layers** (`Structure.shared_as_made`, called in
  `KitProp.build`: the mesh as it was made, or the one already made that holds the same; a `lib:` board,
  drawn from its member's seed, is its member's alone): never change a member's mesh in place either.
  **A board's mesh by what it's made from** (#2209, part 2's first piece; `MeshRecipe`,
  `src/structures/mesh_recipe.gd`): PropKit makes one mesh a board shape, the same every time, and a
  board drawn as an instance of the unit board (`_batch_inst`) is read only by its shape. So at rest in
  such a batch (a node's `_rest_data`, a row's objects table) it holds the shape's recipe in the mesh's
  place: `StructureMember.drawn_recipe()` reads the shape without the mesh (`_inst_group`,
  `_board_rows`, `world_aabb`), `drawn_mesh()` and `drawn_node()` make the mesh again (~0.3 ms a shape
  here, counted in `MeshRecipe.made`/`made_us`; the last 64 made are held a while, for a blast's boards).
  One recipe a shape for the whole run, the mesh held weakly by it and by PropKit: it lives while
  something draws with it. `MemberMesh.box`'s cache holds weakly too (it kept 8,192 boxes for good), and
  a batch keeps only what its shadow reads of its arrays (`_shadow_part`: vertices, normals, index).
  Traps: reading `drawn_mesh()` or `drawn_node()` of a resting board makes its mesh, so read
  `drawn_recipe()`, `drawn_material()`, `drawn_meta()` or `drawn_transform()` where they'll do (a room
  light's look reads the material); only shared boards have a recipe (a stone's or a post's own mesh is
  kept). `tools/town_memory_run.gd -- --stand-ins --no-run --floor` (`tools/town_floor_lib.gd`) reads
  what the far buildings hold and strips them to what drawing and standing need: the floor.
  **A batch's arrays aren't kept beside its shadow** (#2209, part 2's second piece): they were held
  for the shadow's merge, which an untouched building never runs again. `_build_shadow` notes each
  batch's stretch of the built shadow (`_shadow_ranges`) and clears `_batch_arrays`. A batch drawn
  again keeps its own arrays; the next shadow merge is of those batches alone (`_shadow_new`, a second
  shadow-only mesh, in a kit prop's `batch_nodes()` too) and their stretches of the built one collapse
  in place when it's in (`_shadow_zero`, as PropBatch and RubbleRest zero theirs). Trap:
  `_batch_arrays` is empty for a batch not drawn again since the build; read the batch's mesh.
  A merge applied after its batch changed again (`_batch_done`): members are shown or hidden by
  whether that mesh draws them (`_show_rebuilt(key, drawn)`), not by the batch being current.
  **One board out of a batch, its neighbours left alone** (#2209, part 2's fourth piece): a ball into a
  resting wall made its batch piece's members again (up to 512) to draw the piece without one board.
  `unbatch` now only notes the member gone (`_batch_less`, `_batch_gone`); the rebuild takes it out of
  what draws the batch in place (`_batch_take_out`) and nobody is woken. An instanced batch moves its
  last instances into the board's place and brings the count down (`_inst_less`), the far lamps' boxes
  the same; it needs its own copy of its instances (`_inst_live`: [the buffer, each instance's member's
  id]), which it has from the first time it's drawn again from its list after the build, and that first
  time reads its resting members where they're written down (`_board_rows` takes a row:
  `MemberRows.recipe_of`, `mesh_place`, `rest_meta`). A merged batch with members at rest collapses the
  board's stretch of vertices where it is (`_merged_less`; where each member's vertices are is read from
  the list the first time, `_merged_note`), in the built shadow too (`_shadow_collapse`) or out of the
  arrays the next shadow's merged from (`_shadow_less`); a merged piece that's all nodes is merged again
  on a worker as before. `_dirty_batch` (a member added, a look that wants places) still draws the batch
  again whole (`_batch_whole`): an instanced one from rows, a merged one with its piece made. Counted:
  `Structure.batch_remakes`, `batch_edits`, beside `StructureSleep.single_wakes`, `piece_wakes`,
  `whole_wakes`. Traps: the headless renderer doesn't keep a changed stretch of vertices, so the collapse
  is read back only under a real one (`tests/test_town_memory.gd` says so and checks it there); a batch's
  list holds a row's number where its member rests, so a new reader of a list takes an `int` or a member.
  Not landed (branch `claude/gameplay-town-memory-furniture-wip`): far furniture letting go of its own
  batches under its PropBatch cell; making them again costs ~2 ms a prop, which has to come off the
  main thread first.
- **The Rust core beside Godot** (#2321, a study; `tools/structure_core/`, its README; the findings:
  `docs/reviews/2026-12-rust-structure-core.md`): `run.sh [specs]` builds a small Rust host (`host/`, the
  core as a git dependency of `Kokanee25/SaltCreekEngine` at a fixed commit; it builds under
  `build/structure_core_host`), captures each building from Godot (`capture.gd` loads `capture_lib.gd`:
  the export the core reads, then the loads, six balls, a corner released, a far corner, a forced break
  and the only support broken, each on a fresh build) and prints the table (`table.py`). Nothing in the
  game reads it. Traps: one godot at a time; a capture waits for the settle queue to be idle before
  `warm_now()`, else the loads it exports are zero.
