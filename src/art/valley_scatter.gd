class_name ValleyScatter
extends Node3D
## What grows and lies on the valley's land (#891): dry grass, stones, sagebrush, rocks and boulders,
## fallen logs, ponderosa pines up high and cottonwoods by the water, placed by rules (the slope, the
## water, the roads, the height, the distance from town: ValleyScatterTuning, config/valley_scatter.tres)
## over the ground map (ValleyGroundArt) and the bake (ValleyTerrain). Nothing on a road, a pad, a
## town lot, the rail bed or a ford.
##
## The land is cut into cells a species (its `cell`); a cell near enough the camera is made (seeded by
## where it is: the same stones every run) as one MultiMesh a piece, its near pieces to `near_m` and its
## far ones (fewer triangles) beyond, each to its range by Godot's visibility ranges; cells are made on a
## frame budget as the camera nears and freed as it goes. What you can stand behind or be stopped by
## (boulders, trunks) is one StaticBody3D a cell holding all its shapes (a few dozen bodies in all:
## the town is near Jolt's body limit, docs/reviews/2026-11-valley-bench.md). Prof `scatter` (else).

var terrain: ValleyTerrain
var art: ValleyGroundArt
var tuning: ValleyScatterTuning
## The ground (for its collision layers); none: the scatter's bodies on layer 1.
var ground: Node3D
## Where the cells are chosen from instead of the viewport's camera (a test's, a tool's).
var focus: Variant = null
## Instances placed all told, by species (the tests' and the bench's count), and cells made.
var placed := {}
var cells_made := 0

var occidental_verge := "--occidental-verge" in OS.get_cmdline_user_args()
var occidental_road := "--occidental-road" in OS.get_cmdline_user_args()
var occidental_landscape := "--occidental-landscape" in OS.get_cmdline_user_args()

var _species: Array = []
var _cells := {}  # Vector3i(species, cx, cz) -> Node3D
var _noise := FastNoiseLite.new()
var _frame := 0
var _last := Vector3.INF
var _queue: Array[Vector3i] = []
var _plant_mats := {}
var _day: DayCycle

const PLANT := "res://src/art/scatter_plant.gdshader"
## Metres over which a bush's scan hands over to its far blob (dithered, per pixel).
const BLEND_M := 8.0


class Species:
	var index := 0
	var d: Dictionary
	var near: Array[Mesh] = []
	var far: Array[Mesh] = []
	var piece_scale: Array = []
	## A tree species' shapes (ValleyTrees.VARIANTS), near and far.
	var trees: Array = []
	var trees_far: Array = []
	var tree: Dictionary = {}


func setup(t: ValleyTerrain, a: ValleyGroundArt, tn: ValleyScatterTuning) -> void:
	terrain = t
	art = a
	tuning = tn if tn else ValleyScatterTuning.new()
	_noise.seed = 891
	_noise.frequency = 1.0
	_noise.fractal_octaves = 3
	for i in tuning.species.size():
		var d: Dictionary = tuning.species[i]
		var s := Species.new()
		s.index = i
		s.d = d
		if d.has("tree"):
			for v in ValleyTrees.VARIANTS:
				s.trees.append(ValleyTrees.meshes(StringName(d.tree), true, v))
				s.trees_far.append(ValleyTrees.meshes(StringName(d.tree), false, v))
			s.tree = s.trees[0]
		else:
			var tint: Array = d.get("tint", [1.0, 1.0, 1.0])
			for piece: String in d.meshes:
				var nm: Mesh = load(String(d.dir) + piece + "_near.res")
				var fm: Mesh = load(String(d.dir) + piece + "_far.res")
				s.near.append(_tinted(nm, tint, d))
				s.far.append(_tinted(fm, tint, d, true))
			s.piece_scale = d.get("piece_scale", [])
			if d.has("far_blob"):
				var blob := _blob_mesh(d.far_blob, d)
				for k in s.far.size():
					s.far[k] = blob
		_species.append(s)
		placed[String(d.name)] = 0


## A bush far off as one noise-holed blob of foliage (ValleyTrees' crowns' shader): ~80 triangles.
func _blob_mesh(b: Dictionary, d: Dictionary) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 891
	var r := float(b.radius)
	ValleyTrees._blob(st, Vector3(0, r * 0.7, 0), Vector3(r * 1.15, r * 0.7, r), Vector3(0, -r, 0), 1, rng)
	ValleyTrees._blob(st, Vector3(r * 0.6, r * 0.5, r * 0.3), Vector3(r * 0.7, r * 0.5, r * 0.7), Vector3(0, -r, 0), 1, rng)
	var m := st.commit()
	var ca: Array = b.colour_a
	var cb: Array = b.colour_b
	var mat := ValleyTrees._foliage(Color(ca[0], ca[1], ca[2]), Color(cb[0], cb[1], cb[2]), float(d.range) - float(d.get("fade", 0.0)), float(d.range))
	mat.set_shader_parameter(&"leaf_scale", 9.0)
	mat.set_shader_parameter(&"hole", 0.62)
	# It takes over from the scanned bush per pixel at near_m (the cells are coarser than that).
	mat.set_shader_parameter(&"appear_from", float(d.near_m) - BLEND_M)
	mat.set_shader_parameter(&"appear_to", float(d.near_m))
	m.surface_set_material(0, mat)
	return m


## A copy of the scan's mesh with its material tinted and set to fade out by distance (dithered); a
## plant's (`plant` in its species: saturation, brightness, vary) drawn by scatter_plant.gdshader.
func _tinted(m: Mesh, tint: Array, d: Dictionary, far := false) -> Mesh:
	var out := m.duplicate() as Mesh
	var fade := float(d.get("fade", 0.0))
	for s in out.get_surface_count():
		var mat := out.surface_get_material(s)
		if not mat is StandardMaterial3D:
			continue
		var std := mat as StandardMaterial3D
		if d.has("plant"):
			var pl: Dictionary = d.plant
			var key := "%s_%d_%s" % [d.name, std.get_instance_id(), far]
			if not _plant_mats.has(key):
				var sm := ShaderMaterial.new()
				sm.shader = load(PLANT)
				var alb: Texture2D = load(String(pl.albedo)) if pl.has("albedo") and ResourceLoader.exists(String(pl.albedo)) else std.albedo_texture
				sm.set_shader_parameter(&"albedo_tex", alb)
				sm.set_shader_parameter(&"normal_tex", std.normal_texture)
				sm.set_shader_parameter(&"has_normal", std.normal_texture != null)
				sm.set_shader_parameter(&"arm_tex", std.roughness_texture)
				sm.set_shader_parameter(&"has_arm", std.roughness_texture != null)
				sm.set_shader_parameter(&"tint", Color(float(tint[0]), float(tint[1]), float(tint[2])))
				sm.set_shader_parameter(&"saturation", float(pl.get("saturation", 1.0)))
				sm.set_shader_parameter(&"brightness", float(pl.get("brightness", 1.0)))
				sm.set_shader_parameter(&"vary", float(pl.get("vary", 0.15)))
				sm.set_shader_parameter(&"translucency", float(pl.get("translucency", 0.25)))
				sm.set_shader_parameter(&"bend", float(pl.get("bend", 0.0)))
				sm.set_shader_parameter(&"foot_dark", float(pl.get("foot_dark", 0.0)))
				sm.set_shader_parameter(&"height_m", maxf(0.05, m.get_aabb().end.y))
				if pl.has("recolour"):
					var rc: Array = pl.recolour
					sm.set_shader_parameter(&"recolour", Color(float(rc[0]), float(rc[1]), float(rc[2])))
					sm.set_shader_parameter(&"recolour_mix", float(pl.get("recolour_mix", 0.7)))
				sm.set_shader_parameter(&"alpha_cut", std.alpha_scissor_threshold if std.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.4)
				if d.has("far_blob"):
					# Handing over to the far blob per pixel at near_m.
					sm.set_shader_parameter(&"fade_from", float(d.near_m) - BLEND_M)
					sm.set_shader_parameter(&"fade_to", float(d.near_m))
				elif d.get("blend", false) and not far:
					# The near pieces hand over to the far ones per pixel at near_m (#962: by the cell's
					# middle, a 32 m cell's near grass was mostly not drawn).
					sm.set_shader_parameter(&"fade_from", float(d.near_m) - BLEND_M * 0.5)
					sm.set_shader_parameter(&"fade_to", float(d.near_m))
				elif d.get("blend", false) and far:
					sm.set_shader_parameter(&"appear_from", float(d.near_m) - BLEND_M * 0.5)
					sm.set_shader_parameter(&"appear_to", float(d.near_m))
					sm.set_shader_parameter(&"fade_from", float(d.range) - fade)
					sm.set_shader_parameter(&"fade_to", float(d.range))
				elif fade > 0.0:
					sm.set_shader_parameter(&"fade_from", float(d.range) - fade)
					sm.set_shader_parameter(&"fade_to", float(d.range))
				if d.has("appear"):
					# A far layer only (near_m 0), dithered in as the near one goes.
					var ap: Array = d.appear
					sm.set_shader_parameter(&"appear_from", float(ap[0]))
					sm.set_shader_parameter(&"appear_to", float(ap[1]))
				_plant_mats[key] = sm
			out.surface_set_material(s, _plant_mats[key])
			continue
		var sm := std.duplicate() as StandardMaterial3D
		sm.albedo_color = sm.albedo_color * Color(float(tint[0]), float(tint[1]), float(tint[2]))
		if fade > 0.0:
			sm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
			sm.distance_fade_min_distance = float(d.range)
			sm.distance_fade_max_distance = float(d.range) - fade
		out.surface_set_material(s, sm)
	return out


func _process(_delta: float) -> void:
	if terrain == null or art == null or not art.ready:
		return
	var pt := Prof.start()
	_keep_sun()
	var cam := _eye()
	if cam != Vector3.INF:
		_frame += 1
		var jumped := _last == Vector3.INF or cam.distance_to(_last) > tuning.jump_m
		if jumped or (_frame % tuning.look_every == 0 and cam.distance_to(_last) > 2.0):
			_last = cam
			_choose(cam)
		if jumped:
			while not _queue.is_empty():
				_make(_queue.pop_back())
		else:
			var u := Time.get_ticks_usec()
			var n := 0
			while not _queue.is_empty():
				if World.deterministic:
					if n >= 2:
						break
				elif (Time.get_ticks_usec() - u) / 1000.0 > tuning.build_ms:
					break
				_make(_queue.pop_back())
				n += 1
	Prof.stop(&"scatter", pt)


## The ground's trenches' shadows follow the sun (#962): the DayCycle's direction into the ground's
## material every few frames.
func _keep_sun() -> void:
	if _frame % 10 != 0:
		return
	if _day == null or not is_instance_valid(_day):
		_day = null
		# Looked for rarely (the town is tens of thousands of nodes).
		if is_inside_tree() and _frame % 600 == 0:
			var found := get_tree().root.find_children("*", "DayCycle", true, false)
			if not found.is_empty():
				_day = found[0]
	if _day:
		art.set_sun(_day.get_sun_direction())


func _eye() -> Vector3:
	if focus != null:
		return focus
	var c := get_viewport().get_camera_3d() if is_inside_tree() else null
	return c.global_position if c else Vector3.INF


## Which cells should be made (queued, nearest last so they're made first) and which freed.
func _choose(cam: Vector3) -> void:
	_queue.clear()
	var want := {}
	for s: Species in _species:
		var cell := float(s.d.cell)
		var r := float(s.d.range) + cell * 0.71
		var c0 := Vector2i(floori((cam.x - r) / cell), floori((cam.z - r) / cell))
		var c1 := Vector2i(floori((cam.x + r) / cell), floori((cam.z + r) / cell))
		for cz in range(c0.y, c1.y + 1):
			for cx in range(c0.x, c1.x + 1):
				var mid := Vector2((cx + 0.5) * cell, (cz + 0.5) * cell)
				if mid.distance_to(Vector2(cam.x, cam.z)) <= r:
					var key := Vector3i(s.index, cx, cz)
					want[key] = true
					if not _cells.has(key):
						_queue.append(key)
	for key: Vector3i in _cells.keys():
		if want.has(key):
			continue
		var s: Species = _species[key.x]
		var cell := float(s.d.cell)
		var mid := Vector2((key.y + 0.5) * cell, (key.z + 0.5) * cell)
		if mid.distance_to(Vector2(cam.x, cam.z)) > float(s.d.range) + cell * 0.71 + tuning.evict_m:
			(_cells[key] as Node3D).queue_free()
			_cells.erase(key)
	_queue.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
		return _dist(a, cam) > _dist(b, cam))


func _dist(key: Vector3i, cam: Vector3) -> float:
	var cell := float((_species[key.x] as Species).d.cell)
	return Vector2((key.y + 0.5) * cell, (key.z + 0.5) * cell).distance_to(Vector2(cam.x, cam.z))


## Everything round `at` made now (a tool's or a test's: no frames to wait).
func make_all_round(at: Vector3) -> void:
	focus = at
	_last = at
	_choose(at)
	while not _queue.is_empty():
		_make(_queue.pop_back())


## How likely a candidate at (x, z) grows, by its species' rules (0 none).
func _chance(d: Dictionary, x: float, z: float, h: float, slope: float) -> float:
	if d.has("on_road"):
		return _road_chance(d, x, z)
	var sl: Array = d.slope
	if slope < float(sl[0]) or slope > float(sl[1]):
		return 0.0
	var hi: Array = d.high
	if h < float(hi[0]) - 10.0 or h > float(hi[1]) + 10.0:
		return 0.0
	if art.kept_clear(x, z, float(d.clear)):
		return 0.0
	var town := _from_town(x, z)
	if town < float(d.town):
		return 0.0
	var around := 1.0
	if d.has("place"):
		around = _place_factor(d.place, x, z)
		if around <= 0.0:
			return 0.0
	var water := art.water_at(x, z)
	if d.has("water_within") and water > float(d.water_within):
		return 0.0
	if water < 1.5:
		return 0.0
	var p := around
	# Its height band, eased at the ends.
	p *= smoothstep(float(hi[0]) - 10.0, float(hi[0]) + 10.0, h) * (1.0 - smoothstep(float(hi[1]) - 10.0, float(hi[1]) + 10.0, h))
	# The middle of its slope band.
	var mid := (float(sl[0]) + float(sl[1])) * 0.5
	var span := maxf(1.0, (float(sl[1]) - float(sl[0])) * 0.5)
	p *= 1.0 - 0.6 * clampf(absf(slope - mid) / span, 0.0, 1.0)
	var near_water := 1.0 - smoothstep(0.0, 40.0, water)
	p *= 1.0 + float(d.wet) * near_water
	p *= 1.0 - float(d.dry) * near_water * 0.9
	# Thinning near the town's edge.
	p *= smoothstep(float(d.town), float(d.town) + 40.0, town)
	# Clumps.
	var pm := float(d.patch_m)
	var pn := _noise.get_noise_2d(x / pm, z / pm) * 0.5 + 0.5
	var pt := float(d.patch)
	p *= lerpf(1.0, smoothstep(0.42, 0.62, pn) * 2.2, pt)
	return clampf(p, 0.0, 1.0)


## A place's surrounds (#1160, the tuning's `place`): 1 from `inner` m off its rect's edge, easing to 0 at `outer`;
## `side` favours the half of the ring toward that direction from the rect's middle (`side_min` opposite).
func _place_factor(pl: Dictionary, x: float, z: float) -> float:
	var r: Array = pl.rect
	var dx := maxf(maxf(float(r[0]) - x, x - float(r[2])), 0.0)
	var dz := maxf(maxf(float(r[1]) - z, z - float(r[3])), 0.0)
	var dist := Vector2(dx, dz).length()
	var inner := float(pl.get("inner", 0.0))
	if dist < inner:
		return 0.0
	var f := 1.0 - smoothstep(inner + (float(pl.outer) - inner) * 0.35, float(pl.outer), dist)
	if pl.has("side"):
		var mid := Vector2((float(r[0]) + float(r[2])) * 0.5, (float(r[1]) + float(r[3])) * 0.5)
		var v := Vector2(x, z) - mid
		var sd := Vector2(float(pl.side[0]), float(pl.side[1])).normalized()
		var towards := smoothstep(-0.3, 0.6, v.normalized().dot(sd)) if v.length() > 0.01 else 1.0
		f *= lerpf(float(pl.get("side_min", 0.0)), 1.0, towards)
	return f


## A species that lies only in the roads (`on_road` [class from, class to], ValleyGroundArt's classes;
## `inside` m within the road's edge): stones and clods in the street, more by the lanes' middles.
func _road_chance(d: Dictionary, x: float, z: float) -> float:
	var r := art.road_at(x, z)
	var cls := int(r["class"])
	var cl: Array = d.on_road
	if cls < int(cl[0]) or cls > int(cl[1]):
		return 0.0
	var a := absf(float(r.across))
	var half := float(r.half)
	var inside := float(d.get("inside", 0.5))
	if a > half - inside:
		return 0.0
	var f := art.flags_at(x, z)
	if f.pad or f.rail or f.ford:
		return 0.0
	var p := 0.6 + 0.4 * (1.0 - a / maxf(half, 0.5))
	var pm := float(d.get("patch_m", 6.0))
	var pn := _noise.get_noise_2d(x / pm + 51.0, z / pm) * 0.5 + 0.5
	p *= lerpf(1.0, smoothstep(0.35, 0.65, pn) * 2.0, float(d.get("patch", 0.0)))
	return clampf(p, 0.0, 1.0)


func _from_town(x: float, z: float) -> float:
	var r := tuning.town_rect
	var dx := maxf(maxf(r.position.x - x, x - r.end.x), 0.0)
	var dz := maxf(maxf(r.position.y - z, z - r.end.y), 0.0)
	return Vector2(dx, dz).length()


func _slope(x: float, z: float) -> float:
	var e := 1.0
	var gx := (terrain.height(x + e, z) - terrain.height(x - e, z)) / (2.0 * e)
	var gz := (terrain.height(x, z + e) - terrain.height(x, z - e)) / (2.0 * e)
	return rad_to_deg(atan(Vector2(gx, gz).length()))


func _normal(x: float, z: float) -> Vector3:
	var e := 1.0
	var gx := (terrain.height(x + e, z) - terrain.height(x - e, z)) / (2.0 * e)
	var gz := (terrain.height(x, z + e) - terrain.height(x, z - e)) / (2.0 * e)
	return Vector3(-gx, 1.0, -gz).normalized()


## A cell made: its instances by the rules, a MultiMesh a piece (near and far), its body.
func _make(key: Vector3i) -> void:
	var s: Species = _species[key.x]
	var d := s.d
	var cell := float(d.cell)
	var node := Node3D.new()
	node.name = "%s_%d_%d" % [d.name, key.y, key.z]
	add_child(node)
	_cells[key] = node
	cells_made += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var n := int(round(float(d.per_100m2) * cell * cell / 100.0))
	var pieces := maxi(1, s.near.size()) if s.tree.is_empty() else s.trees.size()
	var xfs: Array = []
	for k in pieces:
		xfs.append([])
	var shapes: Array = []
	var origin := Vector3((key.y + 0.5) * cell, 0.0, (key.z + 0.5) * cell)
	var points := PackedVector3Array()
	var sc: Array = d.scale
	for k in n:
		var x := (key.y + rng.randf()) * cell
		var z := (key.z + rng.randf()) * cell
		var roll := rng.randf()
		var piece := rng.randi() % pieces
		var size := rng.randf_range(float(sc[0]), float(sc[1]))
		var turn := rng.randf() * TAU
		if not terrain.rect().has_point(Vector2(x, z)):
			continue
		var h := terrain.height(x, z)
		var slope := _slope(x, z)
		if roll >= _chance(d, x, z, h, slope):
			continue
		var cl: Array = d.get("cluster", [1, 0.0])
		# [n, m] n plants within m; [n, m, least]: between least and n of them (clumps of trees).
		var count := int(cl[0]) if cl.size() < 3 else rng.randi_range(int(cl[2]), int(cl[0]))
		for c in count:
			var cx := x
			var cz := z
			if c > 0:
				var a := rng.randf() * TAU
				var rr := sqrt(rng.randf()) * float(cl[1])
				cx += cos(a) * rr
				cz += sin(a) * rr
				piece = rng.randi() % pieces
				size = rng.randf_range(float(sc[0]), float(sc[1])) * float(d.get("cluster_scale", 0.85))
				turn = rng.randf() * TAU
				if d.has("on_road"):
					if _road_chance(d, cx, cz) <= 0.0:
						continue
				elif art.kept_clear(cx, cz, float(d.clear)):
					continue
			_place(s, d, cx, cz, piece, size, turn, origin, xfs, points, shapes)
	if occidental_landscape:
		var bounds := Rect2(key.y * cell, key.z * cell, cell, cell)
		var scrub := preload("res://src/art/occidental_landscape.gd")
		for p in scrub.samples(d.name, bounds, art):
			_place(s, d, p.x, p.y, hash(Vector2(p.x, p.y)) % pieces, p.z, p.w, origin, xfs, points, shapes)
	_finish(node, s, d, origin, pieces, xfs, points, shapes)
	if occidental_verge or occidental_road:
		var bounds := Rect2(key.y * cell, key.z * cell, cell, cell)
		if occidental_verge:
			var extras := preload("res://src/art/occidental_verge.gd").samples(d.name, bounds)
			if not extras.is_empty():
				_add_verge(node, s, origin, extras, points)
		if occidental_road and d.name == "pebbles":
			add_road_gravel(node, s, origin, bounds, points)


func add_road_gravel(node: Node3D, s: Species, origin: Vector3, bounds: Rect2,
		points: PackedVector3Array) -> void:
	var extras := preload("res://src/art/occidental_verge.gd").road_samples(bounds)
	if not extras.is_empty():
		_add_verge(node, s, origin, extras, points, true)


func _add_verge(node: Node3D, s: Species, origin: Vector3, extras: Array[Vector4],
		points: PackedVector3Array, road := false) -> void:
	var draws: Array = []
	for k in s.near.size():
		draws.append([])
	for i in extras.size():
		var p := extras[i]
		# Road gravel is batched per cell in play and as one patch in the
		# fixed study. Pick its stone by position, independent of batch order.
		var piece := hash(Vector2(p.x, p.y)) % draws.size() if road else i % draws.size()
		_place(s, s.d, p.x, p.y, piece, p.z, p.w, origin, draws, points, [])
	for k in draws.size():
		if not draws[k].is_empty():
			var mesh := preload("res://src/art/occidental_verge.gd").verge_mesh(s.near[k], s.d.name, k)
			_multi(node, mesh, draws[k], 0.0, s.d.range, {"shadows": true})
	node.set_meta(&"points", points)


## One instance at (x, z): stood on the ground (sunk, leaning with the slope), its body's shape kept.
func _place(s: Species, d: Dictionary, x: float, z: float, piece: int, size: float, turn: float, origin: Vector3,
		xfs: Array, points: PackedVector3Array, shapes: Array) -> void:
	var h := terrain.height(x, z)
	var up := Vector3.UP.lerp(_normal(x, z), float(d.tilt)).normalized()
	var lean := float(d.get("lean", 0.0))
	if lean > 0.0:
		up = (up + Vector3(sin(turn * 3.1), 0.0, cos(turn * 2.3)) * lean * fposmod(turn * 7.7, 1.0)).normalized()
	var b := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, turn)
	var ps := float(s.piece_scale[piece]) if piece < s.piece_scale.size() else 1.0
	b = b.scaled(Vector3(1.0, float(d.get("squash", 1.0)), 1.0) * size * ps)
	var aabb: AABB = s.near[piece].get_aabb() if s.tree.is_empty() else AABB(Vector3(-1, 0, -1), Vector3(2, float(s.trees[piece].height), 2))
	var sink := float(d.sink) * aabb.size.y * size * ps * float(d.get("squash", 1.0))
	var p := Vector3(x, h - sink, z)
	(xfs[piece] as Array).append(Transform3D(b, p - origin))
	points.append(p)
	var coll := String(d.get("collide", ""))
	if coll == "sphere":
		var r := maxf(aabb.size.x, aabb.size.z) * 0.38 * size * ps
		if r > 0.3:
			shapes.append([coll, Transform3D(Basis(), p - origin + Vector3(0, aabb.size.y * size * ps * 0.25, 0)), r])
	elif coll == "trunk":
		shapes.append([coll, Transform3D(Basis(), p - origin + Vector3(0, 2.0 * size, 0)), float(s.tree.trunk_r) * size])
	placed[String(d.name)] += 1


## The cell's MultiMeshes and body, from what was placed.
func _finish(node: Node3D, s: Species, d: Dictionary, origin: Vector3, pieces: int, xfs: Array,
		points: PackedVector3Array, shapes: Array) -> void:
	var cell := float(d.cell)
	node.position = origin
	# Where each instance stands (world), for the tests and anyone asking (a MultiMesh's own
	# transforms can't be read back without a renderer).
	node.set_meta(&"points", points)
	var near_m := float(d.near_m)
	var range_m := float(d.range)
	for k in pieces:
		var list: Array = xfs[k]
		if list.is_empty():
			continue
		if s.tree.is_empty():
			if d.has("far_blob"):
				# Per pixel by distance (the materials' fades): each drawn wherever any of the cell may need it.
				var reach := cell * 0.71
				_multi(node, s.near[k], list, 0.0, near_m + reach, d)
				_multi(node, s.far[k], list, maxf(0.0, near_m - BLEND_M - reach), range_m, d)
				continue
			if d.get("blend", false):
				var reach := cell * 0.71
				_multi(node, s.near[k], list, 0.0, near_m + reach, d)
				_multi(node, s.far[k], list, maxf(0.0, near_m - BLEND_M - reach), range_m, d, false, false)
				continue
			if near_m > 0.0:
				_multi(node, s.near[k], list, 0.0, minf(near_m, range_m), d)
			if range_m > near_m:
				_multi(node, s.far[k], list, near_m, range_m, d, false, false)
		else:
			var tn: Dictionary = s.trees[k]
			var tf: Dictionary = s.trees_far[k]
			_multi(node, tn.trunk, list, 0.0, near_m, d)
			_multi(node, tn.crown, list, 0.0, near_m, d, true)
			_multi(node, tf.trunk, list, near_m, range_m, d)
			_multi(node, tf.crown, list, near_m, range_m, d, true)
	if not shapes.is_empty():
		var body := StaticBody3D.new()
		body.name = "Body"
		if ground:
			body.collision_layer = ground.get(&"collision_layer")
			body.collision_mask = ground.get(&"collision_mask")
		body.set_meta(&"surface", &"stone" if String(d.get("collide", "")) == "sphere" else &"wood")
		body.set_meta(&"scatter", true)
		for sh: Array in shapes:
			var shape: Shape3D
			if sh[0] == "sphere":
				var sp := SphereShape3D.new()
				sp.radius = sh[2]
				shape = sp
			else:
				var cy := CylinderShape3D.new()
				cy.radius = sh[2]
				cy.height = 4.0
				shape = cy
			var owner_id := body.create_shape_owner(body)
			body.shape_owner_add_shape(owner_id, shape)
			body.shape_owner_set_transform(owner_id, sh[1])
		node.add_child(body)


## One MultiMesh of `mesh` at `list` (cell-relative), drawn between `from` and `to` metres from the
## camera (the cell's middle: Godot's visibility range); a tree's crown gets its tint and seed.
func _multi(parent: Node3D, mesh: Mesh, list: Array, from: float, to: float, d: Dictionary, crown := false,
		shadows := true) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = crown
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i])
		if crown:
			var t: Transform3D = list[i]
			var v := absf(sin(t.origin.x * 12.9898 + t.origin.z * 78.233))
			mm.set_instance_custom_data(i, Color(0.85 + v * 0.3, 0.9 + v * 0.15, 0.85 + (1.0 - v) * 0.25, v))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows and bool(d.get("shadows", false)) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_begin = from
	mi.visibility_range_end = to
	parent.add_child(mi)


## The trees standing within `reach` of `at`: [[where (world), its height]] (the lightning's, #1825 `try weather`).
func trees_round(at: Vector2, reach: float) -> Array:
	var out := []
	for key: Vector3i in _cells:
		var s: Species = _species[key.x]
		if s.tree.is_empty() or not is_instance_valid(_cells[key]):
			continue
		for p: Vector3 in (_cells[key] as Node).get_meta(&"points", PackedVector3Array()):
			if Vector2(p.x, p.z).distance_to(at) <= reach:
				out.append([p, float(s.tree.height)])
	return out
