extends TestCase
## The New Occidental from the street (#2305): what its spec asks of the outside (the coat on the scan,
## the joinery, the glass and what it mirrors, the corner porch's light, the sign, the slate, the awnings)
## is there, hangs on what it should, and changes nothing a ball meets or a room is painted with.

const Lab := preload("res://experiments/building_lab/lab.gd")
const SPEC := "res://config/buildings/saloon_b.json"

var lab: Node3D
var b  # (the lab's building: a spec building, which has no class name)


func before_each() -> void:
	Lab.spec_path = SPEC
	lab = Lab.new()
	add_child(lab)
	Lab.spec_path = ""
	await physics_frames(3)
	b = lab.building


func after_each() -> void:
	lab.queue_free()
	await physics_frames(2)


func _id(m: StructureMember) -> String:
	return String(m.member_id).trim_prefix(String(b.structure_id) + "/")


func _named(id: String) -> StructureMember:
	return b.get_member(StringName("%s/%s" % [b.structure_id, id]))


func _material(m: StructureMember) -> ShaderMaterial:
	var mi := m.drawn_node()
	return mi.material_override as ShaderMaterial if mi else null


func test_the_coat_on_the_scan_is_the_outside_only() -> void:
	var sh: Shader = load("res://src/render/scan_wood.gdshader")
	check(sh.code.contains("uniform float paint_scan : hint_range(0.0, 1.0) = 0.0;") and sh.code.contains("uniform float paint_scan_rooms : hint_range(0.0, 1.0) = 0.0;"),
			"the coat on the scan is off unless a finish asks")
	check(MaterialLibrary.DIALS.has("paint_scan") and MaterialLibrary.DIALS.has("paint_scan_rooms"), "the library knows the two dials")
	for e: String in ["painted_oxblood_batten", "painted_buff_drop"]:
		check(not MaterialLibrary.resolved(MaterialLibrary.entry(e)).has("paint_scan"), "%s itself is as it was (the store, jail, barber and hotel wear it)" % e)
	var wall := 0
	var rooms := 0
	var walk := float(b._lv.get("ground", 0.0))
	for m: StructureMember in b.get_members():
		var f: String = b._finish_of(m)
		var mat := _material(m)
		if mat == null or f == "":
			continue
		var scan: Variant = mat.get_shader_parameter(&"paint_scan")
		if f == "exterior":
			wall += 1
			if not check(scan != null and float(scan) == 1.0, "%s: a siding board takes the coat on the scan" % _id(m)):
				break
			check_near(float(mat.get_shader_parameter(&"paint_walk")), walk, 0.001, "its wear is measured from the walk")
		elif f == "trim":
			if not check(scan != null and float(scan) == 1.0 and float(mat.get_shader_parameter(&"paint_scan_rooms")) == 1.0,
					"%s: trim takes it out of doors only (the trim's finish is the rooms' casings' too)" % _id(m)):
				break
		else:
			rooms += 1
			if not check(scan == null or float(scan) == 0.0, "%s (%s): a room's finish is as it was" % [_id(m), f]):
				break
	check(wall > 200 and rooms > 500, "siding and rooms were looked at (%d, %d)" % [wall, rooms])


func test_joinery_is_drawn_past_its_box_and_the_box_is_what_it_was() -> void:
	var marks := FrontEdges.marks(b, b.spec.materials.edges)
	var by := {}
	for m: StructureMember in marks:
		var d: Dictionary = marks[m]
		by[d.profile] = int(by.get(d.profile, 0)) + 1
		var mi := m.drawn_node()
		var drawn: AABB = mi.transform * mi.mesh.get_aabb()
		var box := AABB(-m.size * 0.5, m.size)
		if d.profile == "chamfered":
			check(box.grow(0.001).encloses(drawn), "%s: a post is drawn inside its box" % _id(m))
			continue
		# Out of the wall only: nothing drawn behind the member's back, something past its face.
		var thin := 0 if m.size.x < m.size.z else 2
		var out := 1.0 if m.position[thin] > (b.width if thin == 0 else b.depth) * 0.5 else -1.0
		var back: float = drawn.position[thin] if out > 0.0 else -drawn.end[thin]
		var face: float = drawn.end[thin] if out > 0.0 else -drawn.position[thin]
		if not check(back > -m.size[thin] * 0.5 - 0.001 and face > m.size[thin] * 0.5 + 0.004, "%s: drawn out past its face, never into the wall (%s)" % [_id(m), drawn]):
			break
		var cs: CollisionShape3D = null
		for c in m.get_children():
			if c is CollisionShape3D:
				cs = c
		if cs:
			check(((cs.shape as BoxShape3D).size - m.size).length() < 0.001, "%s: what a ball hits is its box" % _id(m))
	check_eq(int(by.get("chamfered", 0)), 0, "the walk's posts stay plain boards here (a drawn post is a caster in every lamp's pass)")
	# A sill has an apron under it, and the casing's legs end behind that: none shows below its sill.
	var stool := _named("front/trim_151_154/stool")
	var sill_mi := stool.drawn_node()
	var sill_box: AABB = sill_mi.transform * sill_mi.mesh.get_aabb()
	var leg := _named("front/trim_151_154/jamb0")
	var leg_foot := leg.position.y - leg.size.y * 0.5
	var sill_foot := stool.position.y + sill_box.position.y
	check(sill_foot < leg_foot - 0.01, "the sill's apron hangs below the casing's leg (%.3f under %.3f)" % [sill_foot, leg_foot])
	check(stool.position.z + sill_box.position.z < leg.position.z - leg.size.z * 0.5 - 0.006, "and stands proud of it")
	check(absf(stool.position.x - leg.position.x) + leg.size.x * 0.5 < sill_box.size.x * 0.5, "and runs past it")
	check(int(by.get("head_cap", 0)) >= 20 and int(by.get("sill", 0)) >= 15 and int(by.get("beaded", 0)) >= 40,
			"the outside casings: heads, sills and jambs (%s)" % by)
	check(not _named("street/post/0").has_meta(&"draw"), "nothing is kept on a member (it can still rest as a row)")
	# The casings' joinery casts no shadow of its own: its batches are the ones whose material says so.
	var quiet := 0
	for c in b.get_children(true):
		var batch := c as MeshInstance3D
		if batch != null and batch.material_override != null and batch.material_override.has_meta(&"no_shadow"):
			quiet += 1
			check_eq(batch.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "a batch of joinery casts none")
	check(quiet >= 1, "the joinery is drawn in its own batches (%d)" % quiet)
	for m: StructureMember in marks:
		check(m.drawn_node().material_override.has_meta(&"no_shadow"), "%s: its material is the joinery's" % _id(m))
		break
	check(not _named("front/trim_151_154/jamb0").drawn_node().material_override == _named("street/post/1").drawn_node().material_override,
			"a post's material is not the joinery's: it casts")


## FrontEdges' posts (not asked for on this front): a stopped chamfer, square at the foot and the head,
## eight-sided between.
func test_a_post_can_be_drawn_chamfered_between_stops() -> void:
	var marks := FrontEdges.marks(b, {"posts": {"prefix": "street/post/", "chamfer": 0.022, "foot": 1.85, "head": 0.42}})
	var posts := 0
	for m: StructureMember in marks:
		if marks[m].profile == "chamfered":
			posts += 1
	check_eq(posts, 10, "the walk's ten posts")
	var m := _named("street/post/1")
	var s := m.size
	var xf := Transform3D(Basis(Vector3.UP, Vector3.RIGHT, Vector3.UP.cross(Vector3.RIGHT)), -Vector3.UP * s.y * 0.5)
	var mesh: Mesh = PropKit.lib_profile_mesh(marks[m], s, xf, 0.5, Vector3(s.y, s.x, s.z), 0.0, 0.0, 0.0)
	var v: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var foot := 0.0
	var mid := 0.0
	for p in v:
		var q: Vector3 = xf * p
		var r := maxf(absf(q.x), absf(q.z)) + minf(absf(q.x), absf(q.z))
		if q.y < -2.0:
			foot = maxf(foot, r)
		elif q.y > -0.3 and q.y < 1.73:
			mid = maxf(mid, r)
	check(foot > 0.149 and mid < 0.135 and mid > 0.1, "its arrises are whole at the foot and cut between the stops (%.3f, %.3f)" % [foot, mid])


func test_the_glass_mirrors_the_street_not_the_room() -> void:
	var panes := 0
	for m: StructureMember in b.members_of_kind(&"glass"):
		var mi := m.drawn_node()
		if not check(mi.layers & Layers.VIS_GLASS != 0 and mi.layers & 1 == 0 and (mi.material_override as ShaderMaterial).shader.resource_path.ends_with("street_glass.gdshader"),
				"%s: a pane is the street's glass on its own layer" % _id(m)):
			break
		panes += 1
	check(panes > 60, "its panes (%d)" % panes)
	var mirrors := 0
	for c in b.get_children():
		if c is StreetMirror:
			mirrors += 1
			check_eq((c as ReflectionProbe).reflection_mask, Layers.VIS_GLASS, "a street mirror is the panes' alone")
			check_eq((c as ReflectionProbe).ambient_mode, ReflectionProbe.AMBIENT_DISABLED, "and lights nothing")
		elif c is ReflectionProbe and not c is PorchShade:
			check_eq((c as ReflectionProbe).reflection_mask & (Layers.VIS_GLASS | Layers.VIS_WALLS), 0, "%s: a room's probe leaves the panes' layers out" % c.name)
			check((c as ReflectionProbe).reflection_mask & 1 == 1, "and keeps the room's own")
	check_eq(mirrors, 2, "one mirror a street")
	# What blacked the mirror out: the screen's own full-frame passes drawn into its faces. They are off the
	# world's layer, and a mirror leaves that layer out; nor does it fade toward its box's edge, where the panes are.
	var mirror := b.get_node("StreetMirror0") as StreetMirror
	check_eq(mirror.cull_mask & (Layers.VIS_AIR | Layers.VIS_GLASS | Layers.VIS_BODY), 0, "a mirror takes neither the panes, the air's layer nor people")
	check(not mirror.enable_shadows, "a mirror draws no shadows of its own (a take would draw every lamp's in reach again)")
	# Taken from under the porch roof, where a man on the walk stands: the panes show the posts and the roof.
	var eye := mirror.position + mirror.origin_offset
	check(eye.z < -1.0 and eye.z > -2.3 and eye.y < float(b._lv.ground) + 2.0 + 1.0, "its eye is on the walk, inside the posts' line (%s)" % eye)
	check(mirror.cull_mask & 1 == 1, "and takes the world")
	for pass_script: String in ["light_finish", "depth_mosaic", "probe_mosaic"]:
		var quad: MeshInstance3D = load("res://src/render/%s.gd" % pass_script).new()
		check_eq(quad.layers, Layers.VIS_AIR, "%s (a full-frame pass) is on the air's layer alone" % pass_script)
		quad.free()
	check_eq(mirror.blend_distance, 0.0, "it doesn't fade toward its edge")
	# Taken again by a number moved (a face a frame), never by drawing it every frame.
	var reach := mirror.max_distance
	mirror.take()
	check(mirror.max_distance != reach and absf(mirror.max_distance - StreetMirror.REACH) < 0.02, "a take moves its reach a hair (%s)" % mirror.max_distance)
	check_eq(mirror.update_mode, ReflectionProbe.UPDATE_ONCE, "and it stays a probe taken once")
	var code: String = (load("res://src/render/street_glass.gdshader") as Shader).code
	check(code.contains("METALLIC = clamp(give") and code.contains("uniform float face = 0.1;"), "a pane gives back more of the street than its own 8%")
	# Each mirror's box holds its front's ground-floor panes.
	var front := b.get_node("StreetMirror0") as ReflectionProbe
	var held := 0
	for m: StructureMember in b.members_of_kind(&"glass"):
		if absf(m.position.z) < 0.3 and m.position.y < 4.2 and m.position.x < 10.2:
			held += 1
			check(AABB(front.position - front.size * 0.5, front.size).has_point(m.position), "%s is in Main Street's mirror" % _id(m))
	check(held >= 12, "Main Street's show windows' panes (%d)" % held)


func _in_fill(p: Vector3) -> bool:
	for c in b.get_children():
		if c is ReflectionProbe and not c is StreetMirror and (c.name == &"InteriorAmbient" or c is InteriorFillPart):
			var q: Vector3 = (c as Node3D).transform.affine_inverse() * p
			var h: Vector3 = (c as ReflectionProbe).size * 0.5
			if absf(q.x) <= h.x and absf(q.y) <= h.y and absf(q.z) <= h.z:
				return true
	return false


func test_the_corner_porch_is_out_of_doors() -> void:
	var c: Dictionary = b.spec.corner
	var a := Vector2(c.from[0], c.from[1])
	var e := Vector2(c.to[0], c.to[1])
	var mid := (a + e) * 0.5
	var out := Vector2(e.y - a.y, -(e.x - a.x)).normalized()  # toward the street corner
	var y := float(b._lv.ground) + 1.5
	for d: float in [0.35, 0.8, 1.2]:
		var p := mid + out * d
		check(not _in_fill(Vector3(p.x, y, p.y)), "%.2f m out from the corner's doors is under the sky's light, not the room's" % d)
	for d: float in [0.35, 1.0, 3.0]:
		var p := mid - out * d
		check(_in_fill(Vector3(p.x, y, p.y)), "%.2f m in from them is in the room's" % d)
	check(_in_fill(Vector3(3.0, y, 1.0)) and _in_fill(Vector3(6.0, y, 12.0)) and _in_fill(Vector3(11.8, float(b._lv.upper) + 1.0, 1.0)),
			"the bar room, the back and the office over the corner are the room's still")
	var parts := 0
	for n in b.get_children():
		if n is InteriorFillPart:
			parts += 1
			check((n as InteriorFillPart).of == b.get_node("InteriorAmbient"), "%s follows the house's fill" % n.name)
	check_eq(parts, 3, "the fill's three parts round the corner")


## How much of a porch's shade a point takes: the engine's blend toward a box's faces, the most of the boxes.
func _porch_weight(p: Vector3) -> float:
	var most := 0.0
	for c in b.get_children():
		var shade := c as PorchShade
		if shade == null:
			continue
		var q: Vector3 = shade.transform.affine_inverse() * p
		var h: Vector3 = shade.size * 0.5
		var w := 1.0
		for axis in 3:
			w *= clampf((h[axis] - absf(q[axis])) / shade.blend_distance, 0.0, 1.0)
		most = maxf(most, w * w)
	return most


func test_the_porch_has_its_own_shade() -> void:
	var shades: Array[PorchShade] = []
	for c in b.get_children():
		if c is PorchShade:
			shades.append(c as PorchShade)
	check_eq(shades.size(), 3, "a box of shade under each street's balcony and one in the corner's porch")
	var porch: Dictionary = b.spec.front.street.porch
	for shade in shades:
		check(not shade.interior and shade.ambient_mode == ReflectionProbe.AMBIENT_COLOR, "%s eases to the open fill at its faces" % shade.name)
		check(shade.intensity == 0.0 and shade.cull_mask == 0 and not shade.enable_shadows and shade.update_mode == ReflectionProbe.UPDATE_ONCE,
				"it mirrors nothing and draws nothing")
		check_eq(shade.reflection_mask & Layers.VIS_GLASS, 0, "and is never on the street's glass")
		check(not shade.is_in_group(&"interior_ambient") and not shade.is_in_group(InteriorFillPart.GROUP), "it is no room: the eye stays the street's")
		check_eq(shade.under, float(porch.under), "its share of the open fill is the spec's")
	var y := float(b._lv.ground)
	var top := float(b._lv.upper)
	# Whole at the wall and under the joists, along both streets and in the corner's porch.
	for p: Vector3 in [Vector3(6.0, y + 1.5, -0.03), Vector3(2.0, y + 0.02, -1.0), Vector3(9.0, top - 0.4, -1.2), Vector3(12.83, y + 1.5, 6.0), Vector3(14.0, y + 0.02, 11.0),
			Vector3(11.9, y + 1.5, 0.9)]:
		check(_porch_weight(p) > 0.99, "%s is in the porch's whole shade (%.2f)" % [p, _porch_weight(p)])
	# Gone by the posts' outer faces, over the balcony's deck and on the street.
	for p: Vector3 in [Vector3(6.0, y + 1.5, -2.45), Vector3(6.0, top + 0.15, -1.2), Vector3(6.0, 0.3, -3.5), Vector3(15.3, y + 1.5, 6.0), Vector3(6.0, top + 1.0, 0.0)]:
		check(_porch_weight(p) < 0.1, "%s is out of it (%.2f)" % [p, _porch_weight(p)])
	check(_porch_weight(Vector3(6.0, y + 0.02, -2.25)) > 0.2 and _porch_weight(Vector3(6.0, y + 0.02, -2.25)) < 0.8, "and the walk's edge is between the two")
	# The fill it takes: `under` of the open fill, the flat part by its energy and the sky's part as the low sky.
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.5, 0.25)
	env.ambient_light_energy = 2.0
	var flat := env.ambient_light_color.srgb_to_linear()
	check(PorchShade.open_fill(env).is_equal_approx(Vector3(flat.r, flat.g, flat.b) * 2.0), "a flat fill is its colour by its energy")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.8
	env.fog_light_color = Color(0.5, 0.75, 1.0)
	env.fog_light_energy = 0.9
	var low := env.fog_light_color.srgb_to_linear()
	var open := Vector3(flat.r, flat.g, flat.b) * 2.0 * 0.2 + Vector3(low.r, low.g, low.b) * 0.9 * 0.8
	check(PorchShade.open_fill(env).is_equal_approx(open), "the sky's share is the low sky's light, not scaled by the fill's energy")
	var shade := shades[0]
	shade.take(env)
	var got := shade.ambient_color.srgb_to_linear()
	check((Vector3(got.r, got.g, got.b) * shade.ambient_color_energy).distance_to(open * shade.under) < 0.005, "the box holds `under` of it (%s)" % [Vector3(got.r, got.g, got.b) * shade.ambient_color_energy])
	check(PorchShade.open_fill(null) == Vector3.ZERO, "and nothing with no environment")
	shade.take(null)


## The way in (#2313, Sean on #2311): the valley's flight of steps stands in the middle of a bay of the
## balcony's posts, not at one (the lot's `door_x`; the building's x 0 is the valley's x 20.4, its x running west).
func test_the_steps_stand_between_two_posts() -> void:
	var walk: Dictionary = ValleyLayout.main().lot("saloon").walk
	var door := float(walk.door_x)
	var half := float(walk.get("door_w", ValleyTown.FLIGHT_W)) * 0.5
	var posts: Array[float] = []
	for m: StructureMember in b.get_members():
		if m.size.y > 3.0 and m.size.x < 0.25 and m.size.z < 0.25 and m.position.z < -2.0:
			posts.append(20.4 - m.position.x)
	posts.sort()
	check(posts.size() >= 5, "the balcony's posts along Main Street (%d)" % posts.size())
	var west := -INF
	var east := INF
	for x: float in posts:
		if x < door:
			west = maxf(west, x)
		else:
			east = minf(east, x)
	check(door - half - west > 0.45 and east - door - half > 0.45,
			"the flight (x %.2f to %.2f) stands clear of the posts each side of it (%.2f and %.2f)" % [door - half, door + half, west, east])
	check(absf(door - (west + east) * 0.5) < 0.1, "in the middle of its bay (%.2f, the bay's %.2f)" % [door, (west + east) * 0.5])


## The cornice (#2313): a thin crown standing well out over a bed moulding, run past the corners and capped,
## sawn brackets under it down to the frieze band on the sign board's top; the side street's eave the same.
func test_the_cornice_is_deep_and_its_brackets_reach_the_band() -> void:
	var crown := _named("front/cornice")
	var bed := _named("front/cornice_bed")
	var band := _named("front/cornice_band")
	var cap := _named("front/cap")
	var sign := _named("front/sign")
	check(crown != null and bed != null and band != null and cap != null and sign != null, "the crown, its bed, the band, the cap and the sign board")
	if crown == null or bed == null or band == null or cap == null or sign == null:
		return
	check(crown.size.z > 0.38 and crown.size.y < 0.15, "a thin crown standing out (%.2f m out, %.2f thick)" % [crown.size.z, crown.size.y])
	check(crown.size.x > float(b.width) + 0.5, "run past both corners (%.2f m on a %.2f m front)" % [crown.size.x, float(b.width)])
	check(cap.position.z - cap.size.z * 0.5 < crown.position.z - crown.size.z * 0.5 and cap.size.x > crown.size.x, "the cap covers it")
	check(absf(bed.position.y + bed.size.y * 0.5 - (crown.position.y - crown.size.y * 0.5)) < 0.002 and bed.size.z < crown.size.z * 0.5, "its bed moulding under it")
	check(absf(band.position.y - band.size.y * 0.5 - (sign.position.y + sign.size.y * 0.5)) < 0.01, "the band sits on the sign board's top")
	var under := crown.position.y - crown.size.y * 0.5
	var n := 0
	for m: StructureMember in b.get_members():
		var id := _id(m)
		if not id.begins_with("front/cornice_bracket/"):
			continue
		if id.ends_with("_toe"):
			check(absf(m.position.y - m.size.y * 0.5 - (band.position.y + band.size.y * 0.5)) < 0.01, "%s stands on the band" % id)
		elif not id.ends_with("_foot"):
			n += 1
			check(absf(m.position.y + m.size.y * 0.5 - under) < 0.002, "%s is under the crown" % id)
			check(m.size.z > 0.3 and m.size.z < crown.size.z, "%s reaches out under it (%.2f of %.2f)" % [id, m.size.z, crown.size.z])
	check(n == roundi((float(b.width) - 0.4) / 0.76) + 1 and n >= 15, "a bracket every 0.76 m (%d on a %.2f m front)" % [n, float(b.width)])
	var side := _named("side/cornice/0")
	check(side != null and minf(side.size.x, side.size.z) > 0.28 and side.size.y < 0.15, "the side street's eave has its crown too")
	check(_named("side/cornice_bed/0") != null and _named("side/cornice_bracket/00_toe") != null, "its bed and its brackets' toes")


## The corner doors' casing (#2313): a lining on the reveal each side and under the header, a board each side
## and a head with its cap over them, in the trim's finish; the way through as wide as the leaves.
func test_the_corner_doors_are_cased() -> void:
	var bar := _named("corner/transom_bar")
	check(bar != null, "the corner's transom bar")
	var parts := {}
	for id: String in ["lining0", "lining1", "lining_head", "jamb0", "jamb1", "head", "cap"]:
		var m := _named("corner/casing/" + id)
		check(m != null and (bar == null or m.wood == bar.wood), "corner/casing/%s, in the trim's finish" % id)
		parts[id] = m
	if parts.values().has(null):
		return
	var clear: float = (parts.lining1.position - parts.lining0.position).length() - parts.lining0.size.x
	check(clear >= 1.78, "the way through is as wide as the leaves (%.3f m)" % clear)
	for id: String in ["jamb0", "jamb1"]:
		var j: StructureMember = parts[id]
		check(absf(j.position.y + j.size.y * 0.5 - (parts.head.position.y - parts.head.size.y * 0.5)) < 0.002, "%s runs up to the head" % id)
		check(j.size.z < 0.04, "%s is a board on the siding (%.3f thick)" % [id, j.size.z])
	check(parts.cap.size.x > parts.head.size.x and parts.cap.size.z > parts.head.size.z, "the cap stands over the head and past it")


func test_the_sign_and_the_slate_are_members_and_hang_on_what_holds_them() -> void:
	var sign := _named("street/sign")
	var beam := _named("street/beam/3")
	if not check(sign != null and beam != null, "the hanging sign is a member"):
		return
	check_eq(sign.rests_on(), [beam.member_id] as Array[StringName], "it rests on the beam over the steps and on nothing else")
	check(sign.get_node_or_null("HangingSign/Letters0") != null and sign.get_node_or_null("HangingSign/Letters1") != null, "lettered on both faces")
	check(float(b._lv.ground) + 2.3 < sign.position.y - sign.size.y * 0.5, "a tall man in a hat walks under it")
	var slate := _named("front/fare_slate")
	if check(slate != null, "the slate of fare is a member"):
		check(not slate.rests_on().is_empty(), "nailed to the wall (%s)" % [slate.rests_on().slice(0, 3)])
		check(slate.get_node_or_null("FareSlate/Words") != null, "its fare is chalked on it")
	check(b.members_without_load_path().is_empty(), "nothing new hangs in the air")
	# The beam gone, the sign has nothing to hang on.
	check(b.members_without_load_path({beam.member_id: true}).has(sign.member_id), "without its beam the sign comes down")


func test_the_awnings_hang_on_their_beams_alone() -> void:
	await physics_frames(8)  # (Fittings looks once the building has settled)
	var fit: Fittings = lab.fittings
	var seen := 0
	for it: Dictionary in fit.items:
		if not it.node is StreetAwning:
			continue
		seen += 1
		var aw := it.node as StreetAwning
		var held: Array = []
		for e: Array in it.members:
			held.append((e[0] as StructureMember).member_id)
		check_eq(held, [aw.beam], "%s is held by its beam and nothing else" % aw.name)
		check(aw.get_node_or_null("Canvas") != null and aw.get_node_or_null("Words") != null, "canvas and its words")
		# Its iron is in the cloth's mesh (one draw, one caster): the vertices whose colour's alpha is 0.
		var cols: PackedColorArray = (aw.get_node("Canvas") as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var iron := 0
		for c in cols:
			if c.a < 0.5:
				iron += 1
		check(iron >= 8 * 36 and iron < cols.size(), "its bars, arms and knees in the cloth's mesh (%d of %d vertices)" % [iron, cols.size()])
		check_eq(aw.get_child_count(), 2, "an awning is its cloth and its words")
		check_eq((aw.get_node("Canvas") as MeshInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "up, it casts with the others")
		var box: AABB = fit._box_of(aw)
		check(box.position.y > b.global_position.y + float(b._lv.ground) + 2.2, "%s clears a man on the walk (%.2f over it)" % [aw.name, box.position.y - b.global_position.y - float(b._lv.ground)])
	check_eq(seen, 3, "three bays of canvas")
	# The three cast as one: a shadow-only mesh of their cloths and iron.
	var shade := b.get_node_or_null("AwningShade") as MeshInstance3D
	if not check(shade != null and shade.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "the awnings' one shadow"):
		return
	var all_v: int = (shade.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var box0: AABB = (b.get_node("Awning0") as Node3D).transform * ((b.get_node("Awning0/Canvas") as MeshInstance3D).mesh.get_aabb())
	check(shade.mesh.get_aabb().grow(0.01).encloses(box0), "it holds the first bay's cloth where that hangs")
	check_eq((_named("street/sign").get_node("HangingSign/Board") as MeshInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "the sign's board casts none")
	check_eq((_named("front/fare_slate").get_node("FareSlate/Slate") as MeshInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "nor the slate")
	# A beam broken: its awning is no longer held (Fittings drops it as a light thing), the next bay's still is.
	var aw1 := b.get_node("Awning1") as StreetAwning
	b.break_member(b.get_member(aw1.beam))
	await physics_frames(40)
	var body := aw1.get_parent() as RigidBody3D
	if check(body != null, "its beam broken, the awning comes down with it"):
		check(body.mass < 40.0, "as canvas and a little iron, not a crate (%.0f kg)" % body.mass)
	var aw0: Node = b.get_node_or_null("Awning0")
	check(aw0 != null and aw0.get_parent() == b, "the next bay's hangs on")
	# Down, it casts its own shadow, and the two still up cast without it.
	check_eq((aw1.get_node("Canvas") as MeshInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "the fallen awning casts its own")
	var left := b.get_node_or_null("AwningShade") as MeshInstance3D
	if check(left != null, "the others' one shadow is still there"):
		var left_v: int = (left.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		check(left_v < all_v and left_v > all_v / 2, "without the fallen one's cloth (%d of %d vertices)" % [left_v, all_v])


func test_the_windows_words_go_with_their_panes() -> void:
	var words: Array = []
	for m: StructureMember in b.members_of_kind(&"glass"):
		var l := m.get_node_or_null("GlassWords") as Label3D
		if l:
			words.append([b.global_transform.basis.x.dot(m.position), l.text, m])
	words.sort_custom(func(a: Array, c: Array) -> bool: return a[0] > c[0])
	var read: Array = []
	for w: Array in words:
		read.append(w[1])
	check_eq(read, ["CARDS", "DANCING", "WINES", "LIQUORS", "LAGER", "BEER"], "the show windows read along the street")
	if words.is_empty():
		return
	var pane: StructureMember = words[0][2]
	var label := pane.get_node("GlassWords") as Label3D
	check(label.pixel_size * label.font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x < maxf(pane.size.x, pane.size.z) * 0.85, "a word fits its pane")
	b.break_member(pane)
	await physics_frames(5)
	check(not is_instance_valid(label) or not is_instance_valid(pane) or not label.is_visible_in_tree() or pane.broken, "a pane shot out takes its word with it")


func test_the_bills_are_tacked_to_the_walls_boards() -> void:
	var bills: Array = []
	for m: StructureMember in b.members_of_kind(&"board"):
		for c in m.get_children():
			if c.name == &"Bill":
				bills.append(c)
	if not check_eq(bills.size(), 2, "two printed bills, each on the board behind it"):
		return
	for bill: Node3D in bills:
		var on := bill.get_parent() as StructureMember
		var at: Vector3 = b.to_local(bill.global_position)
		check(AABB(on.position - on.size * 0.5, on.size).grow(0.03).has_point(at), "%s: on its board" % on.member_id)
		check(at.z < -0.03 and at.z > -0.06, "and on the wall's street face (%.3f)" % at.z)
		check((bill.get_node("Words") as Label3D).text.length() > 3 and bill.get_node_or_null("Body") != null, "with its head and its lines")
		check(bill.find_children("*", "CollisionObject3D", true, false).is_empty(), "paper: nothing to hit")


func test_a_rebuild_makes_it_once() -> void:
	b.rebuild()
	await physics_frames(3)
	var n := {"aw": 0, "mirror": 0, "part": 0}
	for c in b.get_children():
		if c is StreetAwning:
			n.aw += 1
		elif c is StreetMirror:
			n.mirror += 1
		elif c is InteriorFillPart:
			n.part += 1
	check_eq([n.aw, n.mirror, n.part], [3, 2, 3], "built again, there is one of each still")
	check(_named("street/sign") != null and _named("front/fare_slate") != null, "and its sign and slate")
