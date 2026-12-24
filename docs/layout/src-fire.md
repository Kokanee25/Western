## src/fire

- **Fire out of play** (Sean, 2026-10-31, #458: the explosions first, the fire later):
  `FireSystem.in_play` (off; `-- --fire` on) gates the one thing in play that starts a fire, a lit
  lamp smashed (`OilLamp.smash`'s burning oil). The fire itself is unchanged and lit directly by
  the debug key, the bridge's `ignite`, the screenshot views, the benches and the tests (those
  about a lamp's oil set `in_play` themselves).
- `src/fire/` — `FireSystem` (member temperatures, heating by contact/radiant/flame plume, ignition,
  char, ash, spilt lamp oil, scorching people, water: `douse()` puts out and wets members, a wet one
  dries before it heats (`StructureMember.wet`); `fire_near()`/`burning_map()` for people getting
  clear; `config/fire.tres` via `FireTuning`; `_check_loads`: the burning buildings' loads a
  slice a frame, each building's analysis carried over and worked out on a worker, see "src/structures"), `FireFX` (flames, smoke, steam,
  char drawn by the structure, see "src/structures"). `tools/fire_timeline.gd` measures how fast a fire grows.
  **The core** (more-cores step 8, `experiments/blast_freeze/results/2026-10-28_step8/`): every
  member the fire meets gets a slot in the native `FireCore` (`addons/saltcreek_native/src/fire.rs`;
  `FireCoreScript` is the same rules in GDScript, for the web and `-- --fire-core=script`;
  `tests/test_fire_core.gd` holds the two the same to the bit). Its temperature, wet, char and
  burn time live there (StructureMember's properties read and write them through; `burning`,
  `consumed`, `broken` stay on the member and tell the core), with its size, what it heats and how
  hard, and its box. The tick's `_visit` maps a slice of `active` to slots, makes the lists due
  (`near_due`, `_neighbours`: the grid's query stays GDScript), runs `visit` natively and does its
  events in order (burnt away, caught, a pane cracked, done with, newly hot). `fire_near` asks the
  core (`burning_near`: each burning member's box, a standing one's from when it was placed,
  rubble's from the grid's last rebuild, ≤ 2 s); `burning_now()` is the smoke fields' list.
  **A cold fire lets go** (#2209, `_go_cold`): once nothing is hot, wet, smouldering or spilt, each
  member's char, burn time and wet are written back to it, its slot goes, and the core and the grid
  are dropped: a member the fire only met can rest as a row again (`MemberRows.can_sleep` refuses one
  with a slot), and the next fire places what it meets afresh.
  **A building at rest is read, not made whole** (#2209): `_rebuild_grid` walks a whole structure as it
  always did; one with members at rest as rows (`Structure.sleep`) only where something hot is near
  (`_hot_boxes`: a box a structure round its members on the fire's list, each spill, water being thrown;
  `PLACE_AHEAD` reaches, 2.6 m): `_place_resting` makes the rows whose own boxes touch
  (`StructureSleep.wake_in`, `MemberRows.world_box`: the box its member would give) and places those,
  looking again every half second while there's one (`_partly`). A lamp smashed in a resting saloon made
  262 of its 7,025 members on that tick and none of any other building; the same boards catch and char
  as in the saloon whole (`tests/test_town_memory.gd`). `_box_of` reads a resting building's box from
  its rows; `douse` places what the water lands on; a smoke field lists a resting building's members by
  the row and draws a resting row from the table (`SmokeField._list_rows`, `_draw_box`: the same cells
  solid, nobody made); `FireFX._middle` reads its bounds. A burning building's look at its loads from the
  top (`SettleQueue.FULL_CHECK_EVERY`) asks its keeper to make it whole a slice a tick first.
  **What it costs** (more-cores step 5, `experiments/blast_freeze/results/2026-10-27_step5/`):
  the grid (2 m cells, for neighbours, spills,
  scorching) is kept up by what changed: a structure's members are only added at its end
  (`_walked`), what breaks or burns away says so (`Events.member_broken`), and what's placed goes
  in the full walk's order. **Bands** (`FireSystem.bands`, `FireTuning.near_m`/`far_m`, `--fire-bands=off`):
  a structure past 30 m from the player ticks every 2nd tick, past 60 m every 4th, each member on
  its own phase and given the time since its last visit; a far burning building checks its loads
  as seldom; no player or `step()` (tests): every tick. Neighbour lists refresh every 30 s (rubble
  2 s) plus up to 4 s by the member's id.
  **Smoke that knows the buildings** (`SmokeField`, docs/briefs/smoke.md): FireSystem puts a box
  of half-metre cells round each burning building (up to `smoke_fields`), from the ground to 9 m
  over its top and 3 m past it, square to the world and offset 0.13 m off round numbers (a wall on
  a round coordinate falls inside one layer of cells, not two); its members are drawn into the
  cells (a member blocks smoke; burnt away, broken or shattered, it doesn't) a slice a frame, again
  every 2 s (the members listed from the grid once, then only what the structures gained); each
  burning member puts `smoke_per_m2` of its broadest face a second into the open cells round it
  (both faces of a wall; worked out when it first smokes after the cells are drawn). The native `SmokeGrid` (`smoke.rs`) steps it 15 times a
  second on a worker thread (`step_async`): hot smoke rises into the cell above while there's
  room (a cell holds 1), so a room fills from the ceiling down; smoke that can't rise runs toward
  the nearest way up (each cell's distance to open sky or the box's edge, a search made when the
  solids are set: the ceiling jet), so it runs along under a porch roof to its edge and climbs, and
  in a room gathers by the wall with the door till it's down to the lintel and spills out; it
  spreads faster under a ceiling; cells open to the sky drift with the wind (`SmokeTuning.wind`,
  the gun smoke's); it thins, faster in the open. Drawn as one `FogVolume` per field with the
  smoke as a 3D density texture (`smoke_draw_density` at a full cell, `smoke_colour`), so the
  volumetric fog lights it (the art session's to judge). `FireSystem.smoke_at(p)`, `smoked(m)`;
  members in a field have no particle smoke (`FireFX.refresh(..., smoke)`). No plugin (web) or
  the Compatibility renderer: the old particles.
- **How fire looks** (art's, #2166; docs/briefs/flames.md): `FireLook`, one a scene (`FireLook.of(node)`), draws
  everything alight in three batches: flames and smoke as cards sorted far to near (`fire_cards.gdshader`), embers
  (`embers.gdshader`), the shaking air over the nearest four fires (`shimmer.gdshader`). It's told what burns:
  `set_fire(key, {kind, at, along, height, heat, fuel, facing, smoke, smoke_top, merge, follow, flames})`, again as it
  grows, and `drop_fire(key)`. `Kind` SPILL, BOARD, WINDOW, ROOF, FIGURE; `Fuel` PINE, PAINT, OIL, CLOTH (the smoke's
  colour and thickness). `merge` fires (burning members) near each other burn as one, in bigger lumps the further off,
  and send up one column a building's reach (`smoke_cell`). Taking stock is shared over seven frames, ten (a street alight, four) times a
  second; between, the shaders move it all from `now`, its clock. `settle()` puts it all as it is now (tests, stills).
  Dials: `config/fire_look.tres` (`FireLookTuning`). A card's numbers ride in its MultiMesh transform: no instance
  uniforms.
  - **Its light:** `level_of(fire)`, the sheet's own brightness at the frame it's on; FireSystem's lights flicker by
    `level_at(position)`. `lights` true (a fire FireSystem didn't light): up to six real lights, two shadowed, shared
    out to the biggest fires.
  - **Who tells it:** `FireFX` (a burning member: `fire_of`, `opening_fire`), `FireFX.spill_flames` (a lamp's oil, a rag),
    `SmokeColumn` (a building's column over its roofline).
  - **The sheets** (`assets/textures/fire/`): `fire_sheets.png` (a texture array: five flames, then the smoke lit from
    six sides, two layers; 8 x 8 frames of 256 each; R how hot, G cover, B the fire's light on its smoke, A bright),
    `fire_motion.png` (each pixel's way to the next frame), `puff.png` (steam, the train's stack),
    `fire_sheets.json`. Made by `tools/blender/fire/`: `bake_sims.py` (our own Mantaflow fires by `sims.json`, in the pip
    bpy through `manta_relink.py`; 8 to 16 min each at 2 cores, two at a time), then `render_sheets.py --pack` (seconds),
    then `godot --headless --import`. A quick shape: `--res=56 --frames=24`.
  - **Looking:** `tools/fire_stage.gd` (a plain stage, 20 s a picture: working rounds), `tools/fire_views.gd` (on real
    buildings in the valley, `fire_sites.gd`: a spill in saloon B, the barber's windows, the store's roof, the street's
    west side), `perf_bench --world=valley --scene=west_fire`.
  - **Char** (`char.gdshaderinc`, `char_map.png` from `tools/textures/char_map.py`): the wood blackens and cracks in
    blocks, its cracks glowing where it's hot, over the member's own look (`Structure.show_fire`). RoomLight's
    `charred_albedo` is the same colours on the CPU: change both. It's drawn 1.4 cm nearer the eye (`char_position`): a
    scanned board's warp is in its own vertex shader, and the char fell behind it in stripes. A board batch (`_batch_axes`)
    draws no char: a member shows it once it's unbatched, as FireSystem does with what burns.
  - In a room (a roof within 6 m overhead, looked up in the physics step: `Fire.windy`) a fire of its own gets SmokeTuning's
    `indoor_wind`, and its smoke hangs in the firelight off the walls (`smoke_room_glow`).
  - Traps: the tone curve and the period grade turn an orange with blue in it salmon, a bright one straw and a dim one
    brown, so a flame's three colours (`FireLookTuning.flame_colours`) sit in a narrow band and its edges fade by cover, and
    the grade leaves flame's own oranges alone (`grade.orange_keep`); judge on `tools/fire_stage.gd`, which has both; a
    `Texture2DArray` loads as `CompressedTexture2DArray` (type it `TextureLayered`).
- **Where the flames stand** (`FireFX.fire_of`, art with Sean's OK 2026-10-22): a standing member's from
  `WALL_FOOT` (0.3) up its face; a sloped one's (long axis 0.2-0.7 off level: rafters) from along its middle; a flat
  one's on top; a door or window head's in the opening under it too, the way out. FireSystem's `max_flames` (40) go to
  the nearest burning members, the roof's and the heads' `FLAME_FIRST` (6 m) nearer than they are. Only those have a
  FireFX (#434; the rest's go each half second): on the member while it's at rest in its batch, on its biggest piece
  once it's broken.

- **Dents** (#770; `Dents`, `DentWatch`, `DentTuning` in `config/dents.tres`): a member marked to dent
  (kit `"plate": true`, or `Dents.mark(m)`) is pushed in by `Dents.dent(m, at, joules, push, radius,
  along, length)`: depth sqrt(E / (pi yield t)), merged with a dent near it on the same side (energies
  add), past `tear_depth` torn off (`tear`: broken out standing, its parts a body of their own loose);
  its mesh rebuilt from its box in `cell` squares (`dented_mesh`), found standing or in its rubble
  body (`mesh_of`: `Structure._drop` tags each part with meta `member`); `state`/`restore`.
  `DentWatch` (one a scene, `DentWatch.of`): `watch(rb, structure)` reads a body's contacts each tick
  (128 reported, meta `dent_watch` keeps `_report` off it), each contact on a plate doing 1/2 J v
  (v the closing speed last tick, `striker(rb)` keeps a striker's), a plate's blow closed after
  `contact_gap_s` and `share` of it dented in; a ball on a plate dents by `ball_share` of its spent
  energy (`Events.bullet_hit`). What strikes may carry `dent_radius`/`dent_length` metas and `dent_axis()`.
  A striker's blows are read from its own contacts (#794: the coach's 128 fill with its riders' parts);
  the dented meshes are rebuilt `MESH_BUDGET_MS` a tick (`Dents.dent(..., mesh=false)`, `meshes_waiting()`).
- **A log** (`RollingLog`): a cylinder along its x, mass from `wood` (`green_pine`), `hold_by(structure,
  ids)` keeps it frozen until all have broken (`released`), `rolling_speed(h)`.
- **The swinging ram** (`SwingingRam`, #794, Sean's #791): its space's origin on the ground under the
  log at the bottom of its swing, road along x, held back toward -z. `build()` makes the gallows frame
  (a kit prop `ram_frame_N` built in code: legs, caps `cap_0|1`, knees, ties; `leg_back|fore`,
  `foot_back|fore` for banks), the log (RollingLog, CCD off: Jolt's cast collision reports no contact
  impulses) held at `held_at()` (`pull_up` over `bottom_y` on its arc) and the trip (`ram_trip`: stake
  and `pin` at `trip_at`). Two ropes, fixed length, as impulses in `_physics_process` (pull only,
  Baumgarte `rope_bias`; `tension`, `most_tension` over `SNATCH_TICKS`: a fixed rope takes a snatch in a
  tick, a manila one over ~0.1 s); a rope whose cap breaks or frame goes loose is cut
  (`ropes_on`). `release()`, `pin_position()`, `state()`.
- **Loose by members** (#770): `Structure.mass_by_members` gives a dropped body its centre of weight
  and inertia from its members (`_weigh_by_members`); `breaks_up` false keeps a body of several
  members whole when it lands hard. `CoachDrive` (src/missions) sets both on its coach.
