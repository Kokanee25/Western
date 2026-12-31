## src/world/town_layout.gd + config/town.json (the town's layout)

- `config/valley.json` + `tools/valley/valley_plan.py` — **the valley master plan** (#467, Phase 1, planning):
  the whole valley as data (places, roads, bridges, creek/canyon/arroyo, the main line in `TrainRoute`'s
  format, the new town's lots, terrain control points). The tool draws `docs/concept/valley-*.png` and
  writes `docs/briefs/valley-tables.md` from it and checks it (`--check`). Reasons and migration:
  `docs/briefs/valley-plan.md`.
- **The world switch** (G1, #702): `Settings.world`, `town` (the default: everything as before) or
  `valley`, for one run `-- --world=valley` (read as Settings is made: main.tscn enters the tree before
  the autoloads' `_ready`), not saved; the bridge's `world [town|valley]` switches and reloads.
  `main.gd._enter_tree` frees main.tscn's `TestStreet` before it enters the tree and puts
  `scenes/valley.tscn` in its place, so the two never load together; `World.root(main)` is whichever
  is there (the bridge, the smoke test, F12). `ValleyLayout` (`src/world/valley_layout.gd`) is the
  file's pure reader (`ValleyLayout.main()`; places, roads, bridges, water, lots, `route()` a
  `TrainRoute`); `ValleyWorld` (the valley scene, empty for now): the town's sky and day, the
  valley's ground (G2, below; G1's flat `FlatGround` slab is gone), the shot's systems,
  the player at the crossroads facing west down Main Street. No TownLife, gang, farmhouse, moments or
  the labs' keys. `tests/test_valley.gd`.
- **The valley's ground** (G2, #709): `python3 tools/valley/valley_plan.py --bake` samples the plan's
  terrain function (the same, point by point, as its 10 m maps) every 2 m over the envelope rounded up
  to 128 m chunks into `config/valley_ground/heights.r16.gz` (gzip of uint16, 2241 x 1857) and
  `heights.json` (grid, `offset + scale x value`, the valley.json it came from: `test_valley_ground`
  fails when they differ; re-bake). Not imported (`*.r16.gz` in the export filter). `ValleyTerrain`
  reads it once (~0.3 s) and answers `height(x, z)` as Jolt's height field has it (quads split
  (i+1, j) to (i, j+1): measured; the town's `Ground.height_at`/tiles assume the other diagonal).
  The valley's `Ground` has `terrain` set: `authored_height` is the bake's everywhere and its own
  slabs/slope/hills give way to `ValleyGround` (child `Chunks`): each 128 m chunk a StaticBody3D with
  one 65x65 height field and 16 m boxes under it (`column_cells`); a chunk with dug tiles is made
  again as 16 m squares, 9x9 fields and, where a tile is, a mesh less its quads (a NaN point holes a
  Jolt field by triangles, not quads). Tiles are 4 m in the valley (`config/ground_valley.tres`,
  `tile_cells` 80: two bake cells). Drawn as a quadtree (`config/valley_terrain.tres`): level 0 a
  chunk at 2 m, each level twice the side at half the points, 5 levels; a block's children replace it
  nearer than `split` (1.5) x its side by Godot's visibility ranges (`visibility_parent`), built on a
  budget within (split + prepare) and freed past (split + evict); skirts hide the level seams; a dug
  tile's mesh shows exactly with its chunk's level 0 (whose mesh leaves the tile out). Greybox colours
  by slope and height (vertex colours). Prof `valley_ground` (else). `tools/valley/valley_bench.gd`
  (render CPU at the crossroads, corners, overlook; `--ride`: the streaming at a gallop); the soak's
  `--world=valley` tours it with sticks and digs.
- **The valley's ground drawn real and its scatter** (#891, art's; `-- --greybox-ground` and `-- --no-scatter`
  give the old): `ValleyGroundArt` (`src/art/valley_ground_art.gd`) makes the material ValleyGround's
  blocks and the dug tiles wear (`src/art/valley_ground.gdshader`: six CC0 scans, `config/valley_ground_art.tres`)
  (#1266: the scans' imports keep mipmaps or the far ground swims; `scan_soft` 0.7 their lookup's reach, the
  fine marks fade by a pixel's footprint)
  and answers the ground map (`assets/textures/valley/ground_map_a.res`, `_b.res`, baked from valley.json by
  `godot --headless -s res://tools/textures/valley_ground_map.gd`; re-bake when valley.json changes:
  `tests/test_valley_ground_art.gd` fails until it is): `road_at`, `off_road`, `water_at`, `flags_at`,
  `kept_clear`. `ValleyScatter` (ValleyWorld's `Scatter`; `config/valley_scatter.tres`, a species a dict):
  cells a species round the camera, a MultiMesh a piece (near, far by visibility range; sage hands over
  per pixel), seeded by cell; boulders and trunks one StaticBody3D a cell; Prof `scatter`.
  `make_all_round(at)` builds at once (tools, tests). Meshes: `tools/textures/scatter_meshes.gd` cuts the
  Poly Haven scans (`assets/props/scans/`, fetched by `scans.yml` from `tools/textures/scans/model_picks.json`)
  to `<piece>_near.res`/`_far.res`; the trees are `ValleyTrees` (code). Views:
  `tools/textures/valley_ground_shots.sh OUT [game args] [only]` (`valley_ground_views.txt`).
  Second pass (#962): the ruts are a `road_profile(xz, across)` the shader steps the eye's ray into
  (parallax along the road's across, two steps) and shades by the sun along it (`sun_dir`, kept the
  DayCycle's by ValleyScatter; dials `rut_depth`, `berm_h`, `berm_light`, `rut_shadow`); the open land a
  tufted grassland tint (`grassland_*`, `grass_cover`). Scatter species may take `blend` (near and far
  pieces handed over per pixel), `appear` (a far-only layer: `grassfar`), `on_road` (`pebbles`, `clods`
  in the streets), `squash`, `cluster` [n, m, least], `cluster_scale`; a plant's `albedo` (the scans'
  `dry_diff`, fetched as `extra` in model_picks.json), `translucency`, `bend`, `foot_dark`. Trees: five
  shapes a kind and a `snag`; `scatter_meshes.gd -- --trees-only` / `--only=ID` re-bake part.
  Realism pass (#2301): crowns are sprays on cards (`leaf_cards.gdshader`; the sheets drawn by
  `tools/textures/leaf_sprays.py`); ValleyTown gives the ground its walks (`ValleyGroundArt.set_walks`: `verge_*`,
  `path_m`), and a species' `walks {per_m, out, door}` puts it at their feet, off the doors; a `tree` entry in
  `config/valley_street.json` plants one on Main Street; `WalkWood` (`src/art/walk_wood.gd`, `config/walk_wood.json`)
  draws every Boardwalk's planks and steps in the library's pine before it batches (the members unchanged).
- **The valley's railway** (G3, #716; train step 6, #542): `ValleyRailway` (`src/world/valley_railway.gd`,
  ValleyWorld's child `Railway`; `-- --no-railway` leaves it out) lays `railway.route` with the train's
  own code: `make_line` gives the route `"height": 0` (its origin is the rail top, as valley_plan.py
  lays it) and the bake as `ground_y`; the line sits on the bake's formation within 4 mm
  (`ground_check`). The great trestle is the route's crossing, its bents footed on the bake's canyon.
  Bridge B is a `RoadBridge` (`src/structures/road_bridge.gd`: deck line, bents parallel to the
  track, stringers, planks, guards) over the overpass cutting; the west portal a `TunnelPortal`
  (`src/structures/tunnel_portal.gd`, a dark `Mouth` behind it: the height field can't hold a hole).
  Both are `FramedStructure`s (`src/structures/framed_structure.gd`: links as framed, grounded by
  kind). The daily train: `config/valley_timetable.json` (east_start, the depot, the Ore Works, the
  tunnel; `start_hour` 8, the depot ~12:30), its times worked out on a worker after load (`timed`;
  ~4-7 s, the train standing at east_start till then), `start_run(elapsed)` puts it where the
  timetable has it by the clock, standing at a stop or running mid-leg (`sync_to_clock` once timed;
  each day as the clock passes `start_hour`), the engineer's body in the cab; `driving` false while
  a lab drives it (the trestle lab's `ensure_built` takes the valley's line and train in the valley
  world). Past `far_m` (800 m) from the camera `Train.far`: no cars drawn or sound ticked, solids,
  lookout and bridge loads every 10 ticks, the engineer's body disabled. A `TrackChunk` at rest skips
  its tick. `-- --no-valley-train`: the line alone (the bench). Valley lab bridge (`experiments/valley/bridge.gd`):
  `valley_train [run [S] | at MARK [KMH] | sync]`, `valley_view VP|MARK [LOOK]`.
  `TrainEngineer.run(tt, late, from_stop)`; his creep up a climb steams up against the brake first.
- **The valley's greybox markers** (G4, #720): the plan's places on the ground, from valley.json alone.
  **The roads graded** (`valley_plan.py`'s `Terrain._roads`, in the bake): each road's profile (the
  ground averaged over its class's run, bridge decks over their approaches, the mine road's crib fill,
  a ford's banks cut to 8 % (12 % a track)) laid across its width and a 1 m shoulder, eased out at
  1:1.5; a town street keeps the plane's fall across it; never on a pad, within 5-10 m of the rail's
  bed or under a bridge's span; profiles from the ground at their own points, so the 10 m map and the
  2 m bake still agree to 1.6 mm. **`ValleyMarks`** (`src/world/valley_marks.gd`): a byte a bake point
  (pad, water, street, wagon, lane, track, path, ford, outline), painted at load (~0.3 s), tinting
  ValleyGround's vertex colours (`valley_terrain.tres` "Marks"; `Ground.valley_marks`): no meshes of
  its own. **`ValleyMarkers`** (`valley_markers.gd`, ValleyWorld's child `Markers`; `-- --no-markers`
  leaves it and the marks out): a solid block for each building volume (lots of kind `building` from
  the fronts back by their `depth`, extras with a size, places with a `block`; LOT_H 6 m), a post and
  a Label3D name for every place, ford and bridge (one MultiMesh; the grey box's marks, up by default, `--no-posts` takes them down),
  `ford_water` (`ValleyFordWater`: shallow water in Salt Creek's bed 45 m each side of its fords), Bridge A (`RoadBridge.spanning`,
  two spans on a log crib: `cribs_at`) and the town bridge; `places` (Waypoints: every place, bridge,
  viewpoint and town lot by id, stepped out of any block) is what the dev bridge's `goto`/`look`/`read
  places` use in the valley (`ValleyWorld.places()`); `road_grades()` each road over the ground and
  decks against the plan's limits. **`ValleyRoads`** (`valley_roads.gd`): the plan's road network
  (valley.json's roads and the town's streets, a node every 5 m, junctions within 6 m), `journey(a, b)`
  the shortest way. Valley lab: `valley_walk PLACE [run]` walks it and times it.
- **The valley's town greybox** (G5, #724): **`ValleyTown`** (`src/world/valley_town.gd`, the
  Markers' child `Town`; `-- --no-town` leaves it out): a `Boardwalk` along every building lot's
  front (17; `main_street.boardwalk_depth`, 0.38 m up from the ground at its street edge's middle,
  so they step with the street), joined over shoulder-to-shoulder gaps (< 1 m), end steps down to
  every lane, alley, yard and street, a flight before each door; the passages (`passages`: the
  lanes, the 1.2 m alleys, yards, the vacant lot, house lots, unnamed gaps `gap_<side>@x`) open to
  Back Street and the rear lane; a lot's `junk` piled across it (the undertaker's alley: tiers of
  0.5 m, jumped, not walked). `add_ways` puts the town's places and links in the Markers' `places`:
  `main@x`, each door (the lot's id) and `<id>_steps`, each passage's mouth (its id) and
  `<id>_back`, `back@x`, `rear@x`, `ns@z`, `creek@x`, split where long or the ground rises over
  0.3 m (`a>b~k`); a viewpoint on a walk is linked to its door. `ValleyMarkers.surface(x, z)`: a
  walk's planks or the ground. `tests/test_valley_town.gd` walks every door and passage. A walled yard's gates (a spec's `yard_walls`, the jail's, #1957): `ValleyWorld._add_yard_ways` adds `<lot>_gate<k>_out`/`_in` and `<lot>_yard`, the out joined to the nearest place within 16 m.
- **Main Street dressed** (#1304, art's): `ValleyStreetDressing` (`src/art/valley_street_dressing.gd`,
  ValleyWorld's `MainStreetDressing`, made after RideThere; `-- --no-street-dress` leaves it out) from
  `config/valley_street.json` (its own file: an edit to valley.json means re-baking the heights and ground
  map): `lots` by lot id (`along` from x0, `out` off the front, minus into the street) and `street` (`x`, `z`).
  Kinds `kit`, `rail` (with `horses`), `trough`, `wagon` (with `team`), `horse`. Nothing within `clear_m`
  of a town link (the door flights' and passages' crossings at each door x, the walks' door-to-door line
  0.6 m off the fronts, the spine) or on another thing: `skipped` says what and where. Wagons stand tilted
  to the ground's slope (`_on_ground`). Unseen horses (off screen or past 60 m) hold their pose (`_wake`).
- **Buildings from their specs** (#765): a town lot's `spec` (the building lab's format, the doctor's
  first) is built on it by `ValleyWorld._make_buildings` in place of its block (ValleyMarkers skips it),
  its floor at its walk's top; a lot's `pad` {y, x, z, blend} is dug level into the bake
  (`valley_plan.py`); a walk's `span` keeps it to the building, `door_x` puts its steps at the door.
  **Saloon B** (#848, `experiments/building_lab/saloon_b/`) stands on the corner lot: its walk's `span`
  runs on west past the corner, and its spec's `lot.side_walk` is a Boardwalk down the North-South
  Street under its balcony (`ValleyWorld._side_walk`). Its cellar isn't dug in the valley yet (#695).
  Its way in (#2313, Sean): the steps in the middle of the bay under the hanging sign (`door_x` 9.76, between the
  balcony's posts), the hitching rail and the strangers' horses (`config/strangers.json`) moved east with them; a kerosene lamp hung over
  the corner doors, two under each street's balcony (the spec's `dressing.batches.walks`; no wall lamps outside);
  the corner doors cased (`corner/casing/*`, `BuildingOpenings._corner_entrance`); a deep cornice
  (`front.cornice_set`: the crown's `out`, `thick`, `ends`, a `bed` moulding, the `band`, and `side` for the eave;
  `front.brackets` with a `toe`, `side_drop`, `side_reach`; left out, the plain board every other front has).
  Its look (#867): finishes by name, a wainscoted bar room, brackets under both streets' cornices, and
  `FloorDust` (`src/art/floor_dust.gd`): dust in the air under the dance floor, a fall under anyone moving
  on it (`stir(at)` for a saw or a dropped keg); the spec's `dust` names the floor. Its stage (#902, the
  spec's `stage`, `SpecBuilding._stage`): a platform of members in the dance hall, the wing, the
  `DrawCurtain` (`src/art/draw_curtain.gd`: `building.open_curtain()` / `close_curtain()`, `to_dict`)
  and the `PaintedDrop` (`src/art/painted_drop.gd`, the backdrop; `art` its painting).
  **The undertaker's** (#1174, `experiments/building_lab/undertaker/`) has the first cellar a man walks down
  into: `CellarDig` (`src/structures/cellar_dig.gd`, called from `_make_buildings` for a spec's `cellar.dig`) lowers
  the valley's ground (Ground's dug tiles) under the cellar and its `Bulkhead`'s areaway to its floor.
  **The hotel** (#1220, `experiments/building_lab/hotel/`, `config/buildings/hotel.json` by its `make_spec.py`): a flat
  roof (`frame.flat_roof`), the gallery a beam and a deck a bay, and the drift (`Drift`, `src/structures/drift.gd`) to
  saloon B's cellar; CellarDig digs a drift's trench and covers it (`DriftCover_<building>` under the Ground). Not on its valley
  lot until #1227 (its bodies slowed every valley frame); its cellar not dug there either: a dug tile re-cuts ValleyGround's
  whole 128 m chunk, and the first one holds the saloon's card set (`cellar._dig`).
- **The walks at each owner's height** (G7 walks, #737): each building lot's `walk` in valley.json
  (`h` over the ground at its street edge, `door` steps|ramp, `w`/`e` steps|ramp|drop, `awning`,
  `door_w`, `none`; the rules in `town.walks`: `riser_max` 0.2, `ramp_slope` 8, `posts_at` 0.8,
  `rail_at` 1.0) and its `cellar` (marked only: dug when the building moves onto its lot, #695).
  `tools/valley/town_walks.py` draws `docs/concept/valley-walks.png` and writes
  `docs/briefs/valley-walks.md` from the same numbers (its layout mirrors ValleyTown's: change both).
  ValleyTown: joined walks' higher one carries a flight or ramp down; the ends' flights are places
  (`<id>_w_top`/`_w_foot`, `_e_...`, the feet linked to Main Street and the passage), a drop has none;
  `surface()` slopes over flights and ramps so `_line` splits the links on them. Boardwalk's options
  (`on_posts`, `rail`, `awning` by `PorchRoof`, `ramps`, `end_ramps`, `street_below`, `max_riser`)
  are off by default. A lot's block rises with its floor. The player crawls (hold C/B; bridge
  `crawl`) under walks on posts. `Waypoints._no_step_up` counts a look that finds nothing within
  0.5 m as a drop (a way straight across an alley between two high walks read as walkable).
- **The farmhouse on the widow's pad** (G6, #731; `tests/test_valley_farmhouse.gd`): ValleyWorld
  builds the old town's `Farmhouse` (spec unchanged) with `layout` given (`-- --no-farmhouse` leaves it
  out): its middle (own x 4.5, z 3.8) on `widow_homestead`'s `at`, `farmhouse.facing` 180, on the
  ground under its low corner (`Farmhouse.valley_site`); the mission's hills are the place's `hills`
  in valley.json (town.json's bumps about the old house, baked over the pad by `valley_plan.py`), so
  within 15 m the ground relative to the house is the old town's to ~0.1 m. While it's in the tree
  `Farmhouse`'s statics answer for it (`in_valley`, `origin`, `ground_at`, `carried(x, z)`: an old
  town point round the house where it is now; `start_place`/`below_place`: `farm_start`, `farm_road`).
  A `Fittings` scoped to it (`only`, `ground_relative`). **The roads as ways**
  (`ValleyMarkers.WAY_ROADS`: the East Road and the widow's lane, `<road>@<m>`, links within 12 m and
  0.3 m of rise, a place at every bend, `ways`, `way_end(id)`, `join(a, b)`), so `walk farm_porch` from
  the crossroads goes by Main Street, the East Road and the lane; `Farmhouse.add_valley_places` joins
  the house's places to the lane's end. `FarmhouseMission` there: no TownLife; it starts when you come
  within `VALLEY_REACH` (300 m) of the house, by `farm_start`, `--mission=farmhouse` or Enter after a
  loss (you at `farm_start`); its men made as the riders (`TownLife.make_rider`), routed by the farm's
  own places (`FarmhouseMission.places()`, not the valley's thousand).
- **The valley's townsfolk** (#756, No Law step 1; BUILD_ORDER 0.3): see "src/people" (`ValleyFolk`):
  ValleyWorld's `Folk`, from `config/valley_folk.json` (`-- --no-folk` leaves them out). The night's set
  is saloon B's own (#1230, Sean on #755; `set.hall`, `ValleyFolk._bind_hall_set`): its bar, No Law's card
  table (`no_law_table`) and its four chairs by compass (meta `compass`), the bar room's upright and stool;
  the folk's tin cups on the table. The yard's stand-in set is gone.
- **The places with height** (#736 A+B, #752; `heights` in valley.json, `docs/briefs/valley-heights.md`,
  `docs/concept/valley-heights.png`; `tests/test_valley_heights.gd`): each a `landform` that
  `valley_plan.py` adds to the natural ground before the pads (`landforms_height`: knoll, ridge,
  bluff, butte, rim with a `notch`, a talus `ramp`; `face` the steep side's run, `profile` cliff or
  round) or sets after the channels (`ledge` up, `undercut` down: the Jump-off), a `road_cut` held
  through a road (the coach cut), `blocks` (ValleyMarkers: kind `height`; the `ladder` one gets a
  `Ladder` on its side toward the crossroads, `ladders`; `ladder_on` a place's own block; `stand` a
  place on a block's top), places `<id>` (the ladder's foot, or the high spot) and `<id>_top`,
  `high_spot(id)`, `block_at(c)`. The plan measures each high spot's lines over the ground
  (`heights_measure`, its checks); the valley lab's `valley_sight HEIGHT` measures them in the game
  (blocks and buildings too: a man on a roof steps to its edge, a target in a building is beside
  it), `valley_climb HEIGHT` climbs its ladder.
- **The overview** (`tools/valley/valley_overview.gd` + `.py`): the greybox from overhead, north up,
  plain and with the plan over it, and close views of the town, canyon and west; run after each G
  step (experiments/valley/README.md).
- `src/world/town_layout.gd` + `config/town.json` — **the town's layout** (docs/briefs/main-street.md):
  `TownLayout`, the street's first child, places the nodes the file names (by path: the store,
  saloon, boardwalks, rail, trough, markers) before anything builds; an entry `in` a building is
  in its space and moves with it. `TownLayout.transform_of(path)` / `point(building, local)` give
  the same places to code with no scene (`Waypoints.test_street()` puts the store's and saloon's
  insides through it). Move a building: change its entry. Since Main Street step 2 the file is
  Sean's map (`docs/concept/town-map.png`): Main Street along X, west −X toward the sunset; the
  south side (fronts on z 0) from the east the saloon, the store, the barber, Market Street, the
  hotel; the north side (fronts on z −16.8) the livery, the jail, the water tower's yard, the
  assay office; Freight Street crossing at the east end, the range 30 m beyond. Since step 3 also
  the telegraph (between the store and the barber), the doctor's (past the barber), the bank
  (across Market Street from the hotel), the well and windpump with its stock tank behind the jail
  and the corral behind the livery. A building's
  boardwalk is up on steps (`Boardwalk.steps`: people and the player come and go by them, the
  edge elsewhere a step too high). `StreetDressing/<name>` entries are the dressing's façades
  (it builds them where the layout says, each with its walk). A building's `was` is where it
  stood on the old street: `TownLayout.carry()` moves what was laid out round it there (the
  dressing's tables are still in old coordinates) to where it stands now, and the dressing leaves
  out whatever would stand on steps and moves people out of doorways
  (`StreetDressing.on_steps`/`out_of_doorway`); `tools/screenshots.gd` moves its store, saloon
  and range views the same way (`_view_move`).
- **The street's shape** (2026-10-23, issue #325; Sean: "just too perfect"): `streets.main.line` is
  Main Street's middle, a smooth curve (`TownLayout.street_z(x)`, cubic Hermite in x; `street_point(x,
  across)`, `street_dir(x)`; `tools/textures/draw_street.py` draws the ruts along the same curve):
  straight past the saloon and store, a jog north across Market Street (a survey's correction line),
  then bending gently west, so the far end is out of line with the near. The fronts are set back or
  forward and turned a degree or two off it (the saloon and store stay as they were); a
  `StreetDressing/*` entry's `set` overrides the dressing's own settings (each front its height);
  `StreetDressing/VacantLot` is the empty lot's junk and its board. What follows the street: the
  waypoints' spine (`street_market` new), the outlaw's `_street_spot`, the ground shader's road
  (`road_line`, set by `Ground`), stones, grass, sagebrush, prints, the poles and the far wagon, and
  a point `carry()` finds no lot for (moved across with the street). **The grade** (Sean, 2026-10-23):
  `ground` in town.json, the same at every z (`TownLayout.ground_height(x)`): flat from the east
  through the saloon and the store (x -5 on), `fall` 1 m up westward to x -45 (Market Street ~0.75),
  level by the hotel and bank, `rise` 3 m more out of town (x -51.2 to -153.6). Each building's `at`
  y is `TownLayout.footing` (the ground under its low corner, its walk included; the uphill side set
  in by less than its floor: `test_every_building_stands_on_the_ground`); street-level dressing,
  the lot's junk, the waypoints, the outlaw's spot, the screenshot views, fire flight and the bucket
  line go by the ground; the building lab's saloon (`Play.ORIGIN`) on its footing. `Ground` makes
  everything west of x 0 solid slabs a tile wide tilted to the ground, a chunk of 8 tiles at a time, each chunk's
  slabs shape owners on its column of chunks' body (`_column`), cut round dug tiles (`_rise_area`, `_make_chunk`, one `RiseMesh`); a dug tile's `base`
  holds the authored height (its `heights` stay above it). `tools/tour.gd`'s store and saloon stops move
  with them (`laid_out`).
