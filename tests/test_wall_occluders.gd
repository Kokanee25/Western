extends TestCase
## A building's walls hide what's behind them from the renderer, and never what shows (#2220, `WallOccluders`): a
## section is laid only where boards stand edge to edge, so no window, doorway or gap is covered; a board of it holed,
## broken or fallen and the section is gone before the next frame; a building resting as rows (#2200) keeps its
## sections and loses the one a far shot holes; what's in your hands is drawn through any wall.

const SpecBuilding := preload("res://src/structures/spec_building.gd")
const SPEC := "res://config/buildings/%s.json"

var world: Node3D
var occ: WallOccluders
var st: Structure


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	occ = WallOccluders.new()
	world.add_child(occ)
	st = _building("railroad_saloon")
	await physics_frames(2)
	occ.add(st)
	occ.wait()


func after_each() -> void:
	world.queue_free()
	await physics_frames(2)


func _building(spec: String) -> Structure:
	var b := SpecBuilding.new()
	b.spec_path = SPEC % spec
	b.structure_id = StringName(spec + "_occ")
	world.add_child(b)
	return b


func _sections() -> Array:
	return occ._of[st].sections


func _holds(id: StringName) -> Array:
	return _sections().filter(func(s: Variant) -> bool: return s != null and (s[1] as Array).has(id))


func _shoot(m: StructureMember) -> void:
	var through := m.global_basis[m.size.min_axis_index()].normalized() * m.size[m.size.min_axis_index()] * 0.5
	m.add_hole(m.global_position - through, m.global_position + through, 0.006)


func test_a_section_is_boards_edge_to_edge() -> void:
	# Every 2 cm of every section, a line straight through it meets a board within its layer and what's nailed on it.
	var n := 0
	var bare := 0
	var first := ""
	for s: Array in _sections():
		var c: PackedVector3Array = s[0]
		var x := c[1] - c[0]
		var y := c[3] - c[0]
		var z := x.cross(y).normalized()
		var boards: Array = (s[1] as Array).map(func(id: StringName) -> StructureMember: return st.get_member(id))
		for i in range(1, int(x.length() / 0.02), 5):
			for j in range(1, int(y.length() / 0.02), 7):
				var at := c[0] + x.normalized() * i * 0.02 + y.normalized() * j * 0.02
				n += 1
				var met := false
				for m: StructureMember in boards:
					var p := m.transform.affine_inverse() * at
					var d := (m.transform.basis.inverse() * z).abs()
					# (4 mm a joint is drawn shut: 2 mm of slack either side)
					var half := m.size * 0.5 + Vector3.ONE * 0.0021 + d * (WallOccluders.ON + 0.02)
					if absf(p.x) <= half.x and absf(p.y) <= half.y and absf(p.z) <= half.z:
						met = true
						break
				if not met:
					bare += 1
					if first == "":
						first = "%s by %s" % [at, s[1][0]]
	print("  %d sections, %d places looked through" % [_sections().size(), n])
	check(n > 5000, "the sections are there to look at (%d places)" % n)
	check(bare == 0, "no place in a section is open (%d are; the first at %s)" % [bare, first])


func test_no_window_or_doorway_is_covered() -> void:
	var open := 0
	for m in st.get_members():
		if m.kind != &"glass" and not m.has_meta(&"hinge"):
			continue
		var at := m.transform.origin
		for s: Variant in _sections():
			if s == null:
				continue
			var c: PackedVector3Array = s[0]
			var x := c[1] - c[0]
			var y := c[3] - c[0]
			var d := at - c[0]
			if absf(d.dot(x.cross(y).normalized())) < 0.3 and d.dot(x) > 0.0 and d.dot(x) < x.length_squared() \
					and d.dot(y) > 0.0 and d.dot(y) < y.length_squared():
				open += 1
				print("    %s covered" % m.member_id)
	check(open == 0, "no pane or leaf has a section across it (%d)" % open)


func test_a_hole_opens_its_section_before_the_next_frame() -> void:
	var s: Array = _sections().filter(func(e: Variant) -> bool: return e != null)[0]
	var id: StringName = s[1][s[1].size() / 2]
	var was := occ.count(st)
	var hit := _holds(id).size()
	check(hit > 0, "the board is in a section")
	var m := st.get_member(id)
	_shoot(m)
	check(_holds(id).is_empty(), "the board's sections are open the instant it's holed")
	check(occ.count(st).y == was.y - hit, "and only they are (%d of %d still shut)" % [occ.count(st).y, was.y])


func test_a_broken_board_opens_its_section() -> void:
	var s: Array = _sections().filter(func(e: Variant) -> bool: return e != null)[-1]
	var id: StringName = s[1][0]
	st.break_member(st.get_member(id))
	check(_holds(id).is_empty(), "a broken board's sections are open")


func test_a_resting_building_keeps_them_and_a_far_shot_opens_one() -> void:
	occ._process(0.0)
	var was := occ.count(st).y
	st.sleep = st.sleep if st.sleep != null else StructureSleep.new(st)
	st.sleep.sleep_now(StructureSleep.pins_of(st))
	check(st.sleep.asleep_n() > 500, "it rests (%d members are rows)" % st.sleep.asleep_n())
	for i in 200:
		occ._process(0.0)
	check(occ.count(st).y == was, "looked over at rest, no section is lost (%d of %d)" % [occ.count(st).y, was])
	check(st.sleep.asleep_n() > 500, "and looking made no member again")
	var id: StringName = &""
	for s: Variant in _sections():
		if s != null and id == &"":
			id = s[1][0]
	var m := st.get_member(id)  # (as Structure.resolve makes the one a ball meets)
	_shoot(m)
	check(_holds(id).is_empty(), "the board a far shot holes opens its section")


func test_your_gun_is_drawn_through_a_wall() -> void:
	var mi := MeshInstance3D.new()
	Layers.hold(mi)
	check(mi.ignore_occlusion_culling, "what's in your hands isn't hidden by a wall")
	mi.free()
