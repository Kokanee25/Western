class_name WearContext
extends RefCounted
## A building's wear context (docs/briefs/material-layers.md; #1631 M1): what the material layers
## (wear_layers.gdshaderinc) need to know about a building to put dirt, wear, damp, soot and dust where
## the years and the men put them. One a building, built with it (SpecBuilding._library_finishes, after
## BuildingAge's passes) from its spec and what its build placed, seeded by nothing that changes: every
## load builds the same one, so there's nothing to save.
##
## - **Age and use:** `wear` (BuildingAge.wear), `age` (that, else the spec's `use.years` over
##   SunShaftTuning.dust_full_years, else dust_unknown_age), the spec's `use` {years, clean, traffic,
##   smoking, damp, lean} with defaults, and `dust`, how dusty its air and ledges are (SunShafts reads it).
## - **The plan map** (`plan`): MaterialLibrary.traffic_image grown to RGBA8, 10 cm a texel over the
##   ground floor's rooms in the building's own x, z: R feet (Footfall's baked map where there is one, #1760:
##   the town lived headless, every step; else the ways guessed from its rooms) and G by a wall,
##   B damp (inside the outer doors and under the ground floor's windows), A spare.
##   **The floors' and furniture's wear reads only R and G** (#964 M3: wl_traffic, wl_floor, wl_furniture_dust): the
##   worn path and its margin dirt from R, the dust from G and from where R is 0. **Footfall's input (#1760):** R,
##   0-1 (1 the most walked), each texel `PLAN_PX` m over [0, plan_size] from the building's own origin, x along its x,
##   z along its z (the same frame and size as `traffic_ways().size`), the ground floor at `ground_y`; and G, dust where
##   no one walks by a wall, today `traffic_image`'s room edges times (1 - R): recompute it from the baked R. Fill
##   them in `_plan` in place of `traffic_image`'s; no shader or art change follows.
## - **Sources** (`sources`, building space, w how much): every stove the dressing places and every OilLamp,
##   a smoky one stronger; lamps within SOURCE_MERGE of one already held (a chandelier's rim) are one. Up to
##   MAX_SOURCES, stoves first, then smoky lamps, then the rest.
## - **Openings** (`openings`): each of `light_openings()`, its foot's middle, the wall's direction, half its
##   width, its height and kind. Up to MAX_OPENINGS, in that order.
## `apply` sets it on one of the building's own library material copies (in the world's space).
## The debug view: `wear_debug` (the include's note), from `--wear-debug=N` or the bridge (`set_debug`).

const MAX_SOURCES := 8
const MAX_OPENINGS := 16
const PLAN_PX := 0.1
## Lamps closer than this to a source already held are drawn as one (m).
const SOURCE_MERGE := 0.6
## How much a lamp smokes the wall over it: a smoky one (PastStains' `smoky`) and a stove 1, a clean one less.
const LAMP_SMOKE := 0.35
## Where the damp lies in the plan: inside an outer door (m), and under a window (how far out from the wall).
const DOOR_DAMP_M := 0.9
const SILL_DAMP_M := 0.35
## A building's use with no `materials.wear.use` (SpecBuilding.WEAR_DEFAULT's).
const WEAR_USE_DEFAULT := 0.5

static var debug_layer := _debug_arg()
## `-- --wear-walls=off` draws no layers 4-6 (the before of a before-and-after, #1556).
static var walls_off := OS.get_cmdline_user_args().has("--wear-walls=off")

var wear := 0.0
var age := 0.5
var use := {}
var dust := 0.0
var plan: Image
var plan_size := Vector2.ZERO
var has_ways := false
## Its plan's feet are Footfall's (#1760), not the guessed ways.
var footfall := false
## Vector4: building-space xyz, w how much.
var sources: Array[Vector4] = []
## {at: Vector3 (its foot's middle, building space), along: Vector3, half: float, height: float, kind: StringName}
var openings: Array[Dictionary] = []
var ground_y := 0.0
var cellar_y := -100000.0
var ceiling_y := 3.0
## Roof leaks (#1556 M2): building-space x, the top ceiling's y, z, w the stain's radius. Old buildings only,
## seeded by the structure's id (the same every load).
var leaks: Array[Vector4] = []
## The finishes inside take layers 4-6 (SpecBuilding keys their copies apart): the walls, the ceilings, and what's
## overhead or stands in the rooms (an upper floor's boards seen from below, the joists and posts, the oak wainscot and
## rails). The layers draw only on faces that look sideways or down: a floor's top is left to M3.
const INSIDE_FINISHES := ["inside", "ceiling", "joists", "floor", "timber", "oak"]
const DIALS_PATH := "res://config/wear_layers.json"
static var _dials: Dictionary = {}

var _plan_tex: ImageTexture


static func _debug_arg() -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wear-debug="):
			return int(a.get_slice("=", 1))
	return 0


## The building's context: the one its build made, else one made now (an older kind of building: its age
## and use only).
static func of(b: Node) -> WearContext:
	var c: Variant = b.get(&"wear_context") if b else null
	if c is WearContext:
		return c
	return build(b)


static func build(b: Node) -> WearContext:
	var c := WearContext.new()
	c._age_and_use(b)
	# (A spec building: SpecBuilding has no class_name, so by what it has.)
	if b is FalseFrontBuilding and b.has_method(&"traffic_ways") and b.has_method(&"light_openings"):
		var sb := b as FalseFrontBuilding
		c._levels(sb)
		c._sources(sb)
		c._openings(sb)
		c._plan(sb)
		c._leaks(sb)
	return c


func _age_and_use(b: Node) -> void:
	var tn := SunShafts.tune()
	wear = BuildingAge.wear(b as Structure) if b is Structure else 0.0
	var spec: Variant = b.get(&"spec") if b else null
	var sp: Dictionary = spec if spec is Dictionary else {}
	var u: Dictionary = sp.get("use", {})
	# (SunShafts.dust_of's formula, #1576, kept as it was: age from BuildingAge, else the spec's years.)
	age = -1.0
	if wear > 0.0:
		age = wear
	if age < 0.0 and u.has("years"):
		age = clampf(float(u.years) / tn.dust_full_years, 0.0, 1.0)
	if age < 0.0:
		age = tn.dust_unknown_age
	var mw: Dictionary = (sp.get("materials", {}) as Dictionary).get("wear", {})
	var has_cellar := (sp.get("levels", {}) as Dictionary).has("cellar")
	use = {
		"years": float(u.get("years", -1.0)),
		"clean": clampf(float(u.get("clean", 0.0)), 0.0, 1.0),
		"traffic": clampf(float(u.get("traffic", mw.get("use", WEAR_USE_DEFAULT))), 0.0, 1.0),
		"smoking": clampf(float(u.get("smoking", 0.0)), 0.0, 1.0),
		"damp": clampf(float(u.get("damp", 0.5 if has_cellar else 0.25)), 0.0, 1.0),
		"lean": clampf(float(u.get("lean", 0.0)), 0.0, 1.0),
	}
	dust = clampf(lerpf(tn.dust_floor, 1.0, age) * (1.0 - 0.85 * float(use.clean)), 0.0, 1.0)


func _levels(b: FalseFrontBuilding) -> void:
	ground_y = b.floor_top
	var sp: Dictionary = b.get(&"spec")
	var bl: Dictionary = b.get(&"_lv")
	var lv: Dictionary = sp.get("levels", {})
	if lv.has("cellar"):
		cellar_y = float(bl.get("cellar", b.floor_top - 2.4))
	ceiling_y = float(bl.get("upper_joist_bottom", b.wall_height)) if lv.has("upper") else b.wall_height


## A node's place in its building's space (it may hang under a prop or the furnishings).
static func _local(b: Node3D, n: Node3D) -> Vector3:
	var t := Transform3D.IDENTITY
	var at: Node = n
	while at != null and at != b:
		if at is Node3D:
			t = (at as Node3D).transform * t
		at = at.get_parent()
	return t.origin


func _sources(b: FalseFrontBuilding) -> void:
	var stoves: Array[Vector4] = []
	var bl: Dictionary = b.get(&"_lv")
	var dressing: Dictionary = (b.get(&"spec") as Dictionary).get("dressing", {})
	dressing = dressing.get("batches", dressing)
	for k: String in dressing:
		var batch: Variant = dressing[k]
		if not batch is Array:
			continue
		for e: Variant in batch:
			if not e is Dictionary or e.has("out") or not String(e.get("kit", "")).contains("stove") or not e.has("at"):
				continue
			var at: Array = e.at
			var fl := float(bl.get(String(e.get("level", "ground")), b.floor_top))
			stoves.append(Vector4(float(at[0]), fl + float(at[1]), float(at[2]), 1.0))
	var smoky: Array[Vector4] = []
	var plain: Array[Vector4] = []
	for lamp: Variant in b.get(&"lamps"):
		if not is_instance_valid(lamp) or not lamp is Node3D:
			continue
		var p := _local(b, lamp as Node3D)
		if (lamp as Node3D).has_meta(&"smoky"):
			smoky.append(Vector4(p.x, p.y, p.z, 1.0))
		else:
			plain.append(Vector4(p.x, p.y, p.z, LAMP_SMOKE))
	for s: Vector4 in stoves + smoky + plain:
		var held := false
		for i in sources.size():
			if Vector3(s.x, s.y, s.z).distance_to(Vector3(sources[i].x, sources[i].y, sources[i].z)) < SOURCE_MERGE:
				sources[i].w = maxf(sources[i].w, s.w)
				held = true
				break
		if not held and sources.size() < MAX_SOURCES:
			sources.append(s)


func _openings(b: FalseFrontBuilding) -> void:
	for o: Dictionary in b.call(&"light_openings"):
		if openings.size() >= MAX_OPENINGS:
			break
		var w: Dictionary = o.get("frame", {})
		if w.is_empty():
			w = RoomLight._wall_frame(b, StringName(o.wall))
		var r: Rect2 = o.rect
		var along: Vector3 = (w.along as Vector3).normalized()
		var foot: Vector3 = (w.origin as Vector3) + along * (r.position.x + r.size.x * 0.5) + Vector3.UP * r.position.y
		openings.append({"at": foot, "along": along, "inward": (w.inward as Vector3).normalized(), "half": r.size.x * 0.5,
				"height": r.size.y, "kind": StringName(o.kind)})


func _plan(b: FalseFrontBuilding) -> void:
	var tw: Dictionary = b.call(&"traffic_ways")
	plan_size = tw.size as Vector2
	has_ways = not (tw.ways as Array).is_empty()
	if plan_size.x <= 0.0 or plan_size.y <= 0.0:
		return
	# The ground floor's feet from the town lived (#1760, Footfall's bake), else the ways guessed from its
	# rooms, doors and use points.
	var feet := Footfall.feet_of(String(b.get(&"spec_path")))
	has_ways = has_ways or feet != null
	footfall = feet != null
	plan = MaterialLibrary.traffic_image(plan_size, tw.ways, tw.rooms, PLAN_PX, 0.75, 0.5, feet)
	plan.convert(Image.FORMAT_RGBA8)
	var w := plan.get_width()
	var h := plan.get_height()
	var damp := float(use.damp)
	for o: Dictionary in openings:
		var foot: Vector3 = o.at
		# Only the ground floor's: a door's sill at its floor, a window's under a man's chest.
		if foot.y < ground_y - 0.3 or foot.y > ground_y + 1.3:
			continue
		var along: Vector3 = o.along
		var inward: Vector3 = o.inward
		var door: bool = o.kind == &"door"
		var reach := DOOR_DAMP_M if door else SILL_DAMP_M
		var amount := damp * (1.0 if door else 0.8)
		var half: float = o.half
		var c2 := Vector2(foot.x, foot.z)
		var al := Vector2(along.x, along.z)
		var inn := Vector2(inward.x, inward.z)
		var lo := c2 - al.abs() * (half + reach) - inn.abs() * reach
		var hi := c2 + al.abs() * (half + reach) + inn.abs() * reach
		for j in range(clampi(floori(lo.y / PLAN_PX), 0, h - 1), clampi(ceili(hi.y / PLAN_PX), 0, h - 1) + 1):
			for i in range(clampi(floori(lo.x / PLAN_PX), 0, w - 1), clampi(ceili(hi.x / PLAN_PX), 0, w - 1) + 1):
				var p := Vector2((i + 0.5) * PLAN_PX, (j + 0.5) * PLAN_PX) - c2
				var into := p.dot(inn)
				var side := absf(p.dot(al)) - half
				if into < -0.05 or into > reach:
					continue
				var v := (1.0 - smoothstep(0.0, reach, into)) * (1.0 - smoothstep(0.0, 0.25, side)) * amount
				if v <= 0.0:
					continue
				var px := plan.get_pixel(i, j)
				px.b = maxf(px.b, v)
				plan.set_pixel(i, j, px)


## The dials (config/wear_layers.json), read once.
static func dials() -> Dictionary:
	if _dials.is_empty():
		var f := FileAccess.open(DIALS_PATH, FileAccess.READ)
		var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
		_dials = d if d is Dictionary else {"_none": true}
	return _dials


## Whether a finish (its name in the spec) is one of the rooms' walls or ceilings: layers 4-6 draw on it.
static func inside_finish(fname: String) -> bool:
	return INSIDE_FINISHES.has(fname) or fname.begins_with("inside_")


## Where the roof leaks: an old building's few, anywhere over its plan, seeded by its id.
func _leaks(b: FalseFrontBuilding) -> void:
	var d := dials()
	var from := float(d.get("leak_from_age", 0.4))
	if age < from or plan_size.x <= 0.0:
		return
	var n := mini(int(d.get("leak_max", 3)), int(ceil((age - from) / maxf(1.0 - from, 0.01) * float(d.get("leak_max", 3)))))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(b.structure_id) + "/leaks")
	var r := float(d.get("leak_radius", 0.45))
	for i in n:
		leaks.append(Vector4(rng.randf_range(0.6, plan_size.x - 0.6), b.wall_height, rng.randf_range(0.6, plan_size.y - 0.6), r * rng.randf_range(0.6, 1.4)))


## The plan map as a texture, made once and shared by the building's materials.
func plan_texture() -> ImageTexture:
	if _plan_tex == null and plan != null:
		_plan_tex = ImageTexture.create_from_image(plan)
	return _plan_tex


## Sets the context on one of the building's own scan_wood copies. `gt` the building's transform in the
## world; `with_plan` false keeps the plan off it (a traffic floor in a building with no ways keeps its
## patchy wear, as before).
func apply(m: ShaderMaterial, gt: Transform3D, with_plan := true, inside := false) -> void:
	if with_plan and plan_texture() != null:
		MaterialLibrary.set_traffic(m, plan, gt * Vector3.ZERO, gt.basis.x, gt.basis.z, plan_size, (gt * Vector3(0.0, ground_y, 0.0)).y, _plan_tex)
	m.set_shader_parameter(&"wear_dust", dust)
	var src := PackedVector4Array()
	for s: Vector4 in sources:
		var p := gt * Vector3(s.x, s.y, s.z)
		src.append(Vector4(p.x, p.y, p.z, s.w))
	m.set_shader_parameter(&"wear_source_count", src.size())
	if not src.is_empty():
		m.set_shader_parameter(&"wear_sources", src)
	var oa := PackedVector4Array()
	var od := PackedVector4Array()
	for o: Dictionary in openings:
		var p := gt * (o.at as Vector3)
		var al := (gt.basis * (o.along as Vector3)).normalized()
		oa.append(Vector4(p.x, p.y, p.z, o.half))
		od.append(Vector4(al.x, al.z, o.height, 1.0 if o.kind == &"window" else 0.0))
	m.set_shader_parameter(&"wear_opening_count", oa.size())
	if not oa.is_empty():
		m.set_shader_parameter(&"wear_open_at", oa)
		m.set_shader_parameter(&"wear_open_dir", od)
	m.set_shader_parameter(&"wear_ground_y", (gt * Vector3(0.0, ground_y, 0.0)).y)
	m.set_shader_parameter(&"wear_cellar_y", (gt * Vector3(0.0, cellar_y, 0.0)).y if cellar_y > -1000.0 else -100000.0)
	m.set_shader_parameter(&"wear_ceiling_y", (gt * Vector3(0.0, ceiling_y, 0.0)).y)
	m.set_shader_parameter(&"wear_debug", debug_layer)
	# Layers 4-6 (#1556 M2): only on the rooms' walls and ceilings.
	m.set_shader_parameter(&"wear_inside", 1.0 if inside and not walls_off else 0.0)
	m.set_shader_parameter(&"wear_age", age)
	m.set_shader_parameter(&"wear_use", Vector4(use.traffic, use.smoking, use.damp, use.lean))
	m.set_shader_parameter(&"wear_clean", use.clean)
	var lk := PackedVector4Array()
	for l: Vector4 in leaks:
		var p := gt * Vector3(l.x, l.y, l.z)
		lk.append(Vector4(p.x, p.y, p.z, l.w))
	m.set_shader_parameter(&"wear_leak_count", lk.size())
	if not lk.is_empty():
		m.set_shader_parameter(&"wear_leaks", lk)
	var d := dials()
	var g: Array = d.get("gain", [1.0, 1.0, 1.0])
	m.set_shader_parameter(&"wear_gain", Vector3(float(g[0]), float(g[1]), float(g[2])))
	for k: String in ["grease", "scuff", "wet", "tide", "soot", "tobacco"]:
		if d.has(k):
			var c: Array = d[k]
			m.set_shader_parameter(StringName("wear_" + k), Color(float(c[0]), float(c[1]), float(c[2])))


## The debug view on every building's materials in the tree (0 off; the include's note has the layers).
static func set_debug(tree: SceneTree, layer: int) -> int:
	debug_layer = layer
	var n := 0
	for b in _buildings(tree.root):
		for m: Variant in (b.get(&"_lib_mats") as Dictionary).values():
			(m as ShaderMaterial).set_shader_parameter(&"wear_debug", layer)
			n += 1
	return n


## Layers 4-6's strength on every building's materials in the tree (the bridge's `wear_gain`, for tuning).
static func set_gain(tree: SceneTree, g: Vector3) -> int:
	var n := 0
	for b in _buildings(tree.root):
		for m: Variant in (b.get(&"_lib_mats") as Dictionary).values():
			(m as ShaderMaterial).set_shader_parameter(&"wear_gain", g)
			n += 1
	return n


static func _buildings(at: Node) -> Array[Node]:
	var out: Array[Node] = []
	if at.get(&"wear_context") is WearContext:
		out.append(at)
		return out
	for c in at.get_children():
		out.append_array(_buildings(c))
	return out
