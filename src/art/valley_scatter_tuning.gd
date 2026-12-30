class_name ValleyScatterTuning
extends Resource
## What grows and lies on the valley's land, and how far it's drawn (#891; ValleyScatter). Edit
## config/valley_scatter.tres, not code.
##
## Each species: `meshes` (near pieces: a scan's `<dir><piece>_near.res`, its `_far.res` beyond
## `near_m`; or `tree` a ValleyTrees kind), `cell` (m: a cell's side, one MultiMesh a piece a cell),
## `per_100m2` (candidates a hundred square metres, before the rules), `range` (m: drawn to),
## `near_m` (m: the near pieces to), `scale` [min, max], `sink` (share of its height in the ground),
## `plant` (a scanned plant drawn by src/art/scatter_plant.gdshader: {saturation, brightness, vary,
## recolour, recolour_mix}),
## `tilt` (how far it leans with the slope, 0..1), `lean` (a tree's own lean, at most), `shadows`, `collide` (a body: "sphere", "trunk" or
## none), `fade` (m: dithered out over the last metres; StandardMaterial3D's distance fade), `tint`
## (multiplied into the scan's albedo), and its rule's numbers (ValleyScatter._chance says how they
## are used): `slope` [from, to] degrees it grows on, `wet` (more near water: 1 doubles at the bank),
## `dry` (fewer near water), `high` [from, to] metres over the crossroads it favours, `clear` (m off a
## road's edge), `town` (m from the town's lots and streets it starts), `patch` (0 even .. 1 in
## clumps), `patch_m` (the clumps' size, m), `cluster` [n, m] (each candidate that grows is n plants
## within m of it: bunch grass), `far_blob` (its far pieces a noise-holed blob of foliage instead:
## {radius, colour_a, colour_b}, at scale 1; far pieces never cast shadows).
## #962 added: `cluster` [n, m, least] (between least and n), `cluster_scale` (the cluster's others' size,
## a share), `on_road` [class from, class to] (lies only inside those roads, `inside` m within the edge:
## the street's stones and clods), `squash` (its height, a share: a clod), `appear` [from, to] (a far
## layer only, near_m 0, dithered in), and in `plant`: `albedo` (another map of the scan's, its dry
## one), `translucency`, `bend` (normals toward a dome), `foot_dark`.
## #1160 added `place` {rect: [x0, z0, x1, z1], inner, outer, side: [x, z], side_min}: a place's surrounds (Harlan's
## pad): grows only from `inner` m off the rect's edge, thinning to nothing at `outer`; `side` (a direction from the
## rect's middle) favours that half, down to `side_min` (0..1) opposite. The pad itself stays clear (kept_clear).

## #2301 added `walks` {per_m, out: [from, to], door}: at Main Street's boardwalks' feet only, so many a metre of walk,
## from..to m out from its street edge, none within `door` m of its door's flight; `patch` as elsewhere.

## The dry grasses are straw (#2301; they stood orange under true daylight): tint [0.94, 0.9, 0.76], saturation 0.5.
@export var species: Array[Dictionary] = [
	{"name": "grass", "dir": "res://assets/props/scans/grass_medium_02/",
	 "meshes": ["grass_medium_02_a", "grass_medium_02_c", "grass_medium_02_e"],
	 "cell": 24.0, "per_100m2": 55.0, "range": 40.0, "near_m": 16.0, "fade": 10.0, "scale": [1.8, 3.2], "blend": true,
	 "cluster": [7, 0.35, 3], "cluster_scale": 0.9,
	 "sink": 0.06, "tilt": 0.6, "shadows": false, "tint": [0.94, 0.9, 0.76],
	 "plant": {"saturation": 0.5, "brightness": 0.92, "vary": 0.25, "translucency": 0.45, "bend": 0.35, "foot_dark": 0.35,
		"albedo": "res://assets/props/scans/grass_medium_02/textures/grass_medium_02_dry_diff_1k_alpha.png"},
	 "slope": [0.0, 32.0], "wet": 0.8, "dry": 0.0, "high": [-40.0, 80.0], "clear": 0.3, "town": 4.0,
	 "patch": 0.25, "patch_m": 9.0},
	# A second bunch grass, shorter and finer, between the first's clumps (#962: one grass read cloned).
	{"name": "grasstwo", "dir": "res://assets/props/scans/grass_medium_01/",
	 "meshes": ["grass_medium_01_mid_a_lod0", "grass_medium_01_mid_b_lod0", "grass_medium_01_mid_c_lod0",
		"grass_medium_01_small_a_lod0", "grass_medium_01_large_b_lod0"],
	 "cell": 24.0, "per_100m2": 30.0, "range": 34.0, "near_m": 34.0, "fade": 8.0, "scale": [1.6, 2.8],
	 "cluster": [5, 0.4, 2],
	 "sink": 0.08, "tilt": 0.6, "shadows": false, "tint": [0.94, 0.9, 0.76],
	 "plant": {"saturation": 0.5, "brightness": 1.0, "vary": 0.3, "translucency": 0.45, "bend": 0.35, "foot_dark": 0.35,
		"albedo": "res://assets/props/scans/grass_medium_01/textures/grass_medium_01_dry_diff_1k_alpha.png"},
	 "slope": [0.0, 32.0], "wet": 0.5, "dry": 0.0, "high": [-40.0, 80.0], "clear": 0.3, "town": 4.0,
	 "patch": 0.7, "patch_m": 6.0},
	# The same grass farther off (#962): its far cut only, fewer and bigger, dithered in as the near goes.
	{"name": "grassfar", "dir": "res://assets/props/scans/grass_medium_01/",
	 "meshes": ["grass_medium_01_tall_a_lod0", "grass_medium_01_tall_b_lod0", "grass_medium_01_tall_c_lod0"],
	 "cell": 64.0, "per_100m2": 9.0, "range": 105.0, "near_m": 0.0, "fade": 25.0, "appear": [30.0, 40.0],
	 "scale": [1.6, 2.6], "cluster": [4, 0.5, 2],
	 "sink": 0.06, "tilt": 0.6, "shadows": false, "tint": [0.94, 0.9, 0.76],
	 "plant": {"saturation": 0.5, "brightness": 0.95, "vary": 0.25, "translucency": 0.45, "bend": 0.6, "foot_dark": 0.3,
		"albedo": "res://assets/props/scans/grass_medium_01/textures/grass_medium_01_dry_diff_1k_alpha.png"},
	 "slope": [0.0, 32.0], "wet": 0.8, "dry": 0.0, "high": [-40.0, 80.0], "clear": 0.6, "town": 10.0,
	 "patch": 0.5, "patch_m": 12.0},
	{"name": "stones", "dir": "res://assets/props/scans/namaqualand_stones_01/",
	 "meshes": ["namaqualand_stones_01_b", "namaqualand_stones_01_c", "namaqualand_stones_01_e"],
	 "cell": 32.0, "per_100m2": 4.0, "range": 55.0, "near_m": 55.0, "fade": 10.0, "scale": [1.5, 4.0],
	 "sink": 0.35, "tilt": 1.0, "shadows": false, "tint": [1.0, 0.92, 0.82],
	 "slope": [2.0, 45.0], "wet": 0.0, "dry": 0.0, "high": [-40.0, 200.0], "clear": 0.0, "town": 0.0,
	 "patch": 0.7, "patch_m": 14.0},
	{"name": "sage", "dir": "res://assets/props/scans/wild_rooibos_bush/",
	 "meshes": ["wild_rooibos_bush_c", "wild_rooibos_bush_d", "wild_rooibos_bush_e"],
	 "cell": 96.0, "per_100m2": 8.0, "range": 240.0, "near_m": 45.0, "fade": 30.0, "scale": [1.4, 2.6],
	 "far_blob": {"radius": 0.2, "colour_a": [0.44, 0.44, 0.35], "colour_b": [0.64, 0.63, 0.51]},
	 "sink": 0.08, "tilt": 0.3, "shadows": true, "tint": [0.97, 1.0, 0.9],
	 "plant": {"saturation": 0.3, "brightness": 1.6, "vary": 0.12, "recolour": [0.6, 0.62, 0.52], "recolour_mix": 0.75,
		"translucency": 0.7, "bend": 0.65, "foot_dark": 0.4},
	 "slope": [0.0, 24.0], "wet": 0.0, "dry": 1.0, "high": [-20.0, 70.0], "clear": 1.5, "town": 25.0,
	 "patch": 0.97, "patch_m": 28.0},
	# Stones and clods in the streets and roads (#962): `on_road` the classes they lie in.
	{"name": "pebbles", "dir": "res://assets/props/scans/namaqualand_stones_01/",
	 "meshes": ["namaqualand_stones_01_b", "namaqualand_stones_01_c", "namaqualand_stones_01_e"],
	 "on_road": [1, 4], "inside": 0.4,
	 "cell": 32.0, "per_100m2": 2.5, "range": 35.0, "near_m": 35.0, "fade": 8.0, "scale": [1.0, 2.6],
	 "sink": 0.5, "tilt": 1.0, "shadows": false, "tint": [1.05, 0.96, 0.84], "patch": 0.6, "patch_m": 5.0},
	{"name": "clods", "dir": "res://assets/props/scans/namaqualand_stones_01/",
	 "meshes": ["namaqualand_stones_01_b", "namaqualand_stones_01_c", "namaqualand_stones_01_e"],
	 "on_road": [1, 2], "inside": 0.8, "squash": 0.55, "cluster": [3, 0.35, 1],
	 "cell": 32.0, "per_100m2": 2.0, "range": 30.0, "near_m": 30.0, "fade": 8.0, "scale": [1.6, 3.2],
	 "sink": 0.35, "tilt": 1.0, "shadows": false, "tint": [0.6, 0.5, 0.4], "patch": 0.7, "patch_m": 7.0},
	# At the walks' feet (#2301): dry weeds and stones along the drip line, broken by every door's worn path.
	{"name": "walk_weeds", "dir": "res://assets/props/scans/grass_medium_01/",
	 "meshes": ["grass_medium_01_small_a_lod0", "grass_medium_01_mid_a_lod0", "grass_medium_01_mid_c_lod0"],
	 "walks": {"per_m": 7.0, "out": [0.02, 0.42], "door": 0.5},
	 "cell": 24.0, "per_100m2": 0.0, "range": 36.0, "near_m": 36.0, "fade": 8.0, "scale": [0.7, 1.7],
	 "sink": 0.08, "tilt": 0.6, "shadows": true, "tint": [0.94, 0.9, 0.76],
	 "plant": {"saturation": 0.5, "brightness": 0.9, "vary": 0.35, "translucency": 0.45, "bend": 0.35, "foot_dark": 0.4,
		"albedo": "res://assets/props/scans/grass_medium_01/textures/grass_medium_01_dry_diff_1k_alpha.png"},
	 "patch": 0.95, "patch_m": 2.2},
	{"name": "walk_stones", "dir": "res://assets/props/scans/namaqualand_stones_01/",
	 "meshes": ["namaqualand_stones_01_b", "namaqualand_stones_01_c", "namaqualand_stones_01_e"],
	 "walks": {"per_m": 5.0, "out": [0.03, 1.0], "door": 0.2},
	 "cell": 24.0, "per_100m2": 0.0, "range": 32.0, "near_m": 32.0, "fade": 8.0, "scale": [0.25, 1.1],
	 "sink": 0.45, "tilt": 1.0, "shadows": true, "tint": [0.72, 0.62, 0.5], "patch": 0.5, "patch_m": 1.8},
	{"name": "rocks", "dir": "res://assets/props/scans/namaqualand_rocks_01/",
	 "meshes": ["namaqualand_rocks_02_a", "namaqualand_rocks_02_c", "namaqualand_rocks_02_d"],
	 "cell": 64.0, "per_100m2": 0.8, "range": 160.0, "near_m": 45.0, "fade": 25.0, "scale": [2.5, 6.0],
	 "sink": 0.3, "tilt": 1.0, "shadows": true, "tint": [1.0, 0.94, 0.86],
	 "slope": [6.0, 50.0], "wet": 0.0, "dry": 0.0, "high": [-40.0, 200.0], "clear": 1.0, "town": 12.0,
	 "patch": 0.8, "patch_m": 30.0},
	{"name": "boulders", "dir": "res://assets/props/scans/",
	 "meshes": ["namaqualand_boulder_03/boulder_03_lod0", "namaqualand_boulder_05/namaqualand_boulder_05", "rock_07/rock_07"],
	 "piece_scale": [1.0, 2.2, 9.0],
	 "cell": 128.0, "per_100m2": 0.06, "range": 600.0, "near_m": 90.0, "fade": 60.0, "scale": [0.6, 1.6],
	 "sink": 0.3, "tilt": 0.8, "shadows": true, "collide": "sphere", "tint": [1.0, 0.95, 0.88],
	 "slope": [10.0, 55.0], "wet": 0.0, "dry": 0.0, "high": [-40.0, 200.0], "clear": 3.0, "town": 40.0,
	 "patch": 0.85, "patch_m": 60.0},
	{"name": "logs", "dir": "res://assets/props/scans/dead_tree_trunk_02/", "meshes": ["dead_tree_trunk_02"],
	 "cell": 128.0, "per_100m2": 0.01, "range": 200.0, "near_m": 60.0, "fade": 30.0, "scale": [0.8, 1.3],
	 "sink": 0.15, "tilt": 1.0, "shadows": true, "collide": "", "tint": [0.9, 0.88, 0.85],
	 "slope": [0.0, 25.0], "wet": 0.6, "dry": 0.0, "high": [20.0, 200.0], "clear": 3.0, "town": 60.0,
	 "patch": 0.9, "patch_m": 80.0},
	{"name": "pines", "tree": "pine",
	 "cell": 192.0, "per_100m2": 0.06, "range": 1400.0, "near_m": 140.0, "fade": 0.0, "scale": [0.5, 1.25],
	 "cluster": [5, 16.0, 1], "cluster_scale": 0.75,
	 "sink": 0.0, "tilt": 0.0, "lean": 0.08, "shadows": true, "collide": "trunk",
	 "slope": [0.0, 40.0], "wet": 0.0, "dry": 0.0, "high": [28.0, 200.0], "clear": 4.0, "town": 120.0,
	 "patch": 0.85, "patch_m": 70.0},
	# (A big cell: their trunks are one body a cell, and the town is near Jolt's body limit.)
	# Harlan's homestead (#1160, `place`): ponderosas close behind the buildings (south, thinning round the flanks) and
	# tall dry grass up to the pad's edges. The rect is valley.json's harlan_homestead pad.
	{"name": "homestead_pines", "tree": "pine",
	 "place": {"rect": [417.0, 458.0, 447.0, 482.0], "inner": 5.0, "outer": 70.0, "side": [0.0, 1.0], "side_min": 0.15},
	 "cell": 64.0, "per_100m2": 0.9, "range": 900.0, "near_m": 140.0, "fade": 0.0, "scale": [0.7, 1.3],
	 "cluster": [3, 9.0, 1], "cluster_scale": 0.8,
	 "sink": 0.0, "tilt": 0.0, "lean": 0.06, "shadows": true, "collide": "trunk",
	 "slope": [0.0, 40.0], "wet": 0.0, "dry": 0.0, "high": [-40.0, 200.0], "clear": 3.0, "town": 0.0,
	 "patch": 0.5, "patch_m": 18.0},
	{"name": "homestead_grass", "dir": "res://assets/props/scans/grass_medium_01/",
	 "place": {"rect": [417.0, 458.0, 447.0, 482.0], "inner": 0.0, "outer": 26.0},
	 "meshes": ["grass_medium_01_tall_a_lod0", "grass_medium_01_tall_b_lod0", "grass_medium_01_tall_c_lod0"],
	 "cell": 32.0, "per_100m2": 42.0, "range": 90.0, "near_m": 90.0, "fade": 20.0, "scale": [2.4, 3.6],
	 "cluster": [5, 0.45, 2], "cluster_scale": 0.9,
	 "sink": 0.06, "tilt": 0.6, "shadows": false, "tint": [0.94, 0.9, 0.76],
	 "plant": {"saturation": 0.5, "brightness": 1.0, "vary": 0.28, "translucency": 0.5, "bend": 0.5, "foot_dark": 0.3,
		"albedo": "res://assets/props/scans/grass_medium_01/textures/grass_medium_01_dry_diff_1k_alpha.png"},
	 "slope": [0.0, 35.0], "wet": 0.0, "dry": 0.0, "high": [-40.0, 200.0], "clear": 0.4, "town": 0.0,
	 "patch": 0.3, "patch_m": 7.0},
	{"name": "snags", "tree": "snag",
	 "cell": 384.0, "per_100m2": 0.008, "range": 1400.0, "near_m": 140.0, "fade": 0.0, "scale": [0.7, 1.2],
	 "sink": 0.0, "tilt": 0.0, "lean": 0.1, "shadows": true, "collide": "trunk",
	 "slope": [0.0, 40.0], "wet": 0.0, "dry": 0.0, "high": [20.0, 200.0], "clear": 4.0, "town": 100.0,
	 "patch": 0.5, "patch_m": 90.0},
	{"name": "cottonwoods", "tree": "cottonwood",
	 "cell": 192.0, "per_100m2": 0.2, "range": 1400.0, "near_m": 140.0, "fade": 0.0, "scale": [0.6, 1.3],
	 "cluster": [4, 11.0, 1], "cluster_scale": 0.8,
	 "sink": 0.0, "tilt": 0.0, "lean": 0.12, "shadows": true, "collide": "trunk", "water_within": 14.0,
	 "slope": [0.0, 20.0], "wet": 3.0, "dry": 0.0, "high": [-40.0, 40.0], "clear": 4.0, "town": 15.0,
	 "patch": 0.6, "patch_m": 50.0},
]

## The town's lots and streets (x0, z0, x1, z1 in the valley's metres): `town` counts from its edge.
@export var town_rect := Rect2(-175.0, -125.0, 365.0, 275.0)
## Cells built a frame at most (ms; the first build round the camera, and after a jump of more than
## `jump_m`, is done at once).
@export var build_ms := 2.0
@export var jump_m := 80.0
## Frames between looking at which cells should be built or freed.
@export var look_every := 6
## Cells are freed this far (m) past their species' range.
@export var evict_m := 60.0
