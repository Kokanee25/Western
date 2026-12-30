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
	check_eq(int(by.get("chamfered", 0)), 10, "the walk's ten posts are chamfered")
	check(int(by.get("head_cap", 0)) >= 20 and int(by.get("sill", 0)) >= 15 and int(by.get("beaded", 0)) >= 40,
			"the outside casings: heads, sills and jambs (%s)" % by)
	check(not _named("street/post/0").has_meta(&"draw"), "nothing is kept on a member (it can still rest as a row)")
	# A stopped chamfer: square at the foot and the head, eight-sided between.
	var post := _named("street/post/1").drawn_node()
	var v: PackedVector3Array = post.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var foot := 0.0
	var mid := 0.0
	for p in v:
		var q: Vector3 = post.transform * p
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
		elif c is ReflectionProbe:
			check_eq((c as ReflectionProbe).reflection_mask & (Layers.VIS_GLASS | Layers.VIS_WALLS), 0, "%s: a room's probe leaves the panes' layers out" % c.name)
			check((c as ReflectionProbe).reflection_mask & 1 == 1, "and keeps the room's own")
	check_eq(mirrors, 2, "one mirror a street")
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
		check(aw.get_node_or_null("Canvas") != null and aw.get_node_or_null("Frame") != null and aw.get_node_or_null("Words") != null, "canvas, iron and its words")
		var box: AABB = fit._box_of(aw)
		check(box.position.y > b.global_position.y + float(b._lv.ground) + 2.2, "%s clears a man on the walk (%.2f over it)" % [aw.name, box.position.y - b.global_position.y - float(b._lv.ground)])
	check_eq(seen, 3, "three bays of canvas")
	# A beam broken: its awning is no longer held (Fittings drops it as a light thing), the next bay's still is.
	var aw1 := b.get_node("Awning1") as StreetAwning
	b.break_member(b.get_member(aw1.beam))
	await physics_frames(40)
	var body := aw1.get_parent() as RigidBody3D
	if check(body != null, "its beam broken, the awning comes down with it"):
		check(body.mass < 40.0, "as canvas and a little iron, not a crate (%.0f kg)" % body.mass)
	var aw0: Node = b.get_node_or_null("Awning0")
	check(aw0 != null and aw0.get_parent() == b, "the next bay's hangs on")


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
