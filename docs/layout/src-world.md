## src/world

- `WorldPlaces` (`world_places.gd`, #864): where things are in whichever world is loaded. `wake_spots`
  (knocked out: the valley's doctor's `bedside`, else the general store's walk, ValleyWorld.wake_spots;
  the old town's `DoctorInside`/`StoreInside`; none: where you fell) and `street_spot` (the outlaws'
  call-out spot on the loaded Main Street). ValleyWorld is in group `valley_world`; a Moment's
  `places()` in the valley are the valley's. `ValleyLayout.place` errors on an unknown id (`has_place`
  to ask). `tests/test_world_places.gd`.
- `World` (`src/world/world.gd`): the determinism rules (docs/briefs/more-cores.md "The design" F).
  `World.space(node)` is the only way to the physics space; a debug build errors once a site when
  it's asked outside the physics frame (the test runner fails on it: fire a shot or a query from
  `_process` through `WeaponViewmodel._in_tick`, or `await get_tree().physics_frame` first).
  `World.deterministic` (the tests; the labs' `-- --deterministic`; `application/run/deterministic`
  in an override.cfg): work spread over frames budgets by count (`WorkBudget`), gaps by physics
  frames (`World.now()`), the plugin's voxel meshes swap in `VoxelWorks.DUE_FRAMES` after a carve,
  the smoke steps on the main thread. No global `randf`/`randi` in src/: every die is a person's or a
  thing's. Counters: `Prof.count` (`q_senses`, `q_cover`, `q_brain`, `q_walk`, `q_balls`, `q_lamps`,
  `q_signs`, `q_body`, `q_writes`: a count a frame, read like ms) and `PhysicsWindow` (`window`,
  `step`, `rest`; the gunfight lab adds it).
- `src/world/` — `DayCycle` (clock + sky; `config/day_cycle.tres`), sky and ground shaders, oil lamps,
  placeholder scenery. The day starts at noon with the clock **held** (`hold_clock`, Sean 2026-10-23:
  "daytime stays daytime"; `DayCycle.held`: `advance` doesn't move it, `time_scale` stays, since
  bleeding runs on it); T: held -> x1 -> x30 -> x180 -> held; `set_time_scale` (soak, labs, bridge)
  lets it run; 7 jumps through `hour_stops` (noon, 15:30, 17:36, 21:30). The high sun's dials
  ("High sun" in the config: `exposure_day`, `ambient_sky_day`, `sky_high_*`, `fog_high_sun`) scale
  by `get_high_sun()`; at their defaults the light is as it was.
  The night's faint sky light (#2132, the bible's rule 8): `ambient_sky_night` (the sky's share of the ambient at
  night) and `ambient_night_cool` (the rest toward `ambient_night_colour`, a soft blue-grey); 1 and 0 as before.
- **The calendar** (#1832; `Calendar`, `config/calendar.json`, `docs/story/CALENDAR.md` plan B): day 1 is
  Saturday 24 June 1882; `date_of`, `weekday` (0 Sunday), `date_text` ("Saturday, the 24th of June": the
  notebook's head, the watch, waking, loading), `fixed_day` (`days`: the Fourth day 11, Payday Night day
  20), `is_payday`. A time is hours from day 1's midnight (`Calendar.at(day, hour)`). `sky` is the real
  1882 sun and moon for 37.3 N 107.9 W in local mean time (W6), made by `tools/calendar_sky.py`
  (`pip install ephem`; the game never runs it): risings, settings, quarters. **DayCycle** keeps its fixed
  arc's shape and moves its hours (`sun_hour`: the real sunrise and sunset on the arc's own, noon in step);
  the moon on its own arc by its real rising and setting (`moon_direction`), its phase (`moon_phase`) and
  light (`moon_share`) the real ones; RealSky draws them; `SightLight.moon_share` makes the night's sky
  the stars' plus that much full moon (`SightTuning.star_lux`, `full_moon_lux`). `calendar_sky` false
  (DayCycleConfig; tools/screenshots.gd sets it): the fixed arc and the always-full moon the goldens were
  made under. Lit windows follow the real sunset (`valley_folk.json` `book.dark_by_sun`). Saves keep
  the day number (and write its `date`); a save from before #1832 keeps its day, dated by B.
- `Ground` (`src/world/ground.gd`, `config/ground.tres`; brief `docs/briefs/dig-ground.md`): the street's
  ground (the scene's `Ground` node). Undug it's flat at y 0: deep box slabs (out to `reach_half`) and
  one mesh (to `drawn_half`, the old plane's 600 m), the ground less its dug tiles cut into rectangles
  (`flat_rects`); west of the store it slopes (the town's `ground`, `TownLayout.ground_height`: height
  fields by the chunk, the town layout's section "The street's shape"). A dug tile is a `GroundTile`: its own StaticBody3D with a 65x65 `HeightMapShape3D`
  (5 cm cells, scaled), the hardpan box 2 m down, and a grid mesh in the ground's material.
  `height_at(x, z)`, `dug_tile(key)`; `Ground.is_ground(collider)` and every part carries `surface`
  &"ground" (`Ballistics.surface_of`).
  Digging (step 2): `take(at, radius, depth)` lowers a bowl (loose earth first, never past the
  hardpan) and returns the packed m³; `put(at, m3, radius[, ring_from, ring_peak])` lays it loose
  (×`swell`) as a heap or a ring; loose earth then slides to `repose_degrees` (`_slump`, only points
  still moving), packed earth stands as cut. Each tile keeps `heights` (the surface) and `loose`
  (its loose depth); an edit reads a `Patch` of points, works on it, writes it back into the tiles
  it touches (made where the ground changes), rebuilds each once, wakes what slept there
  (`_wake`, the ground left out of the query: a height field answers once a triangle), hands back
  what's `bury`'d and now uncovered (`Events.ground_uncovered`) and emits
  `Events.ground_changed(rect)`. `to_dict`/`from_dict`: the heights and loose depths in mm
  (16-bit, deflated, base64) and what's buried. Tile meshes carry COLOR for art: r loose depth,
  b depth below the authored ground.
  Under a dug tile the earth is solid: boxes a column of 8 cells (`GroundTile.COLUMN`), each topped
  1 cm under the lowest surface over it, down through the hardpan (a height field has no
  thickness: a 2 cm bone fragment at 6 m/s went through it). A piece pressed through the field is
  held between it and a column, spins there or is thrown out at 100+ m/s, and its pile never
  sleeps (#584). So an edit sets any loose body the earth has come up through back on top
  (`_lift_out`, from `_wake`; people's parts left), and a `Structure` looks at its awake rubble
  every `RESCUE_TICKS` (a share each tick) for one touching a field from below or with its middle
  under the surface (`Ground.rescue`). Not by touching a column: a piece resting on a slope sinks
  2 cm into the field (the physics' slop) and can touch it legitimately. `-- --no-ground-lift`:
  neither (the lab's before). What stands and walks there (step 4),
  on `Events.ground_changed`: a `Structure`'s grounded member whose bottom has lost the earth by
  `undercut` (5 cm) at its corners and middle is grounded no more and the structure settles;
  a `KitProp` looks for its feet again (its own `_on_ground_changed`); `Fittings` drops a prop
  standing in the street (`on_ground`, under 2 m) whose middle has lost the ground; a `HumanBody`
  that has stood (`_stood`) snaps again, and goes limp when the ground under him drops more than
  `DROP_FALLS` (1 m) or he walks on down ground steeper than ~50 deg (`STEEP_UP`) more than 0.5 m
  below where he last stood level (a stick's crater doesn't trip him; a dug hole does). Not yet:
  a man who has never walked (placed) floats over a hole dug under him; feet on slopes (one floats).
- `FloorMarks` (`src/world/floor_marks.gd`, dials `FloorMarksTuning` in `config/floor_marks.tres`; brief
  `docs/briefs/mopping.md`): what's on the boards. Made by TownLife (deferred) or `ensure`; group
  `floor_marks`. A sparse grid of 0.125 m cells keyed `Vector3i(x, band, z)` (band: 5 cm of height) over
  wooden surfaces facing up, found by a ray onto a structure member (`surface_at`, retried a few mm
  off on a seam or gap); a cell holds `dirt` (g), `liquid` (ml by kind) and `stain` (ml soaked in, by
  kind). Walkers' boots (`HumanBody`s and the player, each tick) pick dirt up on the street and shed
  it on the boards; `Events.liquid_spilled` lays a film; `age(hours)` (from `DayCycle.pass_hours`, or
  real time in a lab) dries it and soaks part in. `add_dirt`, `add_liquid`, `take(at, radius, share)`
  (what a mop lifts, with Blood's marks: `Blood.take`), `mess(at, radius)`, `dirty_cells`. Drawn as a
  Decal a 4 m chunk (32 px, scaled up bilinear x4), redrawn when its cells change (what the clock
  dries, at most once a second: `AGE_REDRAW`; a dry cell or a jump of hours at once). Prof
  `floor_marks` (Structures). The water lab's spills will move its liquid cell to cell.
