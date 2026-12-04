extends TestCase
## Props that wait for their event (#1535, docs/briefs/sixty-people.md step 6): a kit prop (KitProp) and a
## glass one (GlassProp) standing still stop their own tick, and whatever reaches them wakes them first:
## a blast near, the board under them broken, fire, a ball, a man thrown into them. Each case is played at
## rest and again with every prop ticking (`set_rest_all(false)`, the old way), and comes out the same.

var world: Node3D
var floor_s: Structure


func before_each() -> void:
	FireSystem.in_play = true
	world = Node3D.new()
	add_child(world)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	world.add_child(ground)
	floor_s = Structure.new()
	floor_s.structure_id = &"wait_floor"
	world.add_child(floor_s)
	for x in [-1.0, 1.0]:
		floor_s.add_member("joist%d" % int(x), &"joist", &"framing", Vector3(0.05, 0.25, 3.0), Vector3(x, 0.125, 0))
	for i in 12:
		floor_s.add_member("board%d" % i, &"floor_board", &"floor", Vector3(2.4, 0.05, 0.25), Vector3(0, 0.275, -1.375 + 0.25 * i))
	floor_s.infer_supports()


func after_each() -> void:
	FireSystem.in_play = "--fire" in OS.get_cmdline_user_args()
	KitProp.set_rest_all(true)
	GlassProp.set_rest_all(true)
	world.queue_free()
	await physics_frames(2)


func _rest(on: bool) -> void:
	KitProp.set_rest_all(on)
	GlassProp.set_rest_all(on)


func _table(at := Vector3(0, 0.3, 0)) -> KitProp:
	var t := PropKit.spawn(&"card_table")
	t.position = at
	world.add_child(t)
	return t


func _glass(id: StringName, at: Vector3) -> GlassProp:
	var g := PropKit.make(id) as GlassProp
	g.position = at
	world.add_child(g)
	return g


## Long enough for a prop to have found its footing and had its first quarter-second look.
func _settle() -> void:
	await physics_frames(KitProp.SETTLE_FRAMES + int(KitProp.CHECK_EVERY * 60.0) + 6)


func _at_rest(props: Array) -> bool:
	return props.all(func(p: Node) -> bool: return bool(p.get(&"resting")) and not p.is_physics_processing())


func test_props_standing_still_rest_and_ticking_off_is_the_old_way() -> void:
	var table := _table()
	var bottle := _glass(&"whiskey_bottle", Vector3(-0.2, 0.3 + 0.761, 0.1))
	var lamp := _glass(&"oil_lamp", Vector3(0.6, 0.3, 0.6))
	await _settle()
	check(_at_rest([table, bottle, lamp]), "the table and the glass on it and on the floor rest (table %s, bottle %s, lamp %s)" % [table.resting, bottle.resting, lamp.resting])
	_rest(false)
	check(not table.resting and table.is_physics_processing() and bottle.is_physics_processing(), "switched off, each ticks again")
	await _settle()
	check(not table.resting and not bottle.resting, "and stays ticking")


## A stick 0.7 m off: the bottle on the table breaks or is thrown, the table goes over.
func _blast_case(rest: bool) -> Dictionary:
	_rest(rest)
	var table := _table()
	var bottle := _glass(&"whiskey_bottle", Vector3(-0.2, 0.3 + 0.761, 0.1))
	var far := _glass(&"whiskey_bottle", Vector3(0.0, 0.3, 1.2))
	await _settle()
	var was := _at_rest([table, bottle, far])
	Events.exploded.emit(Vector3(-0.9, 0.32, 0.0), Blast.t().tnt_per_stick)
	await physics_frames(30)
	var out := {"was_resting": was, "table": table.loose, "bottle": bottle.loose or bottle.broken, "far": far.loose or far.broken}
	for p in [table, bottle, far]:
		p.queue_free()
	await physics_frames(2)
	return out


func test_a_blast_near_wakes_them_and_they_go_as_before() -> void:
	var at_rest := await _blast_case(true)
	var ticking := await _blast_case(false)
	check(at_rest.was_resting, "all three at rest before the stick")
	check(at_rest.table and at_rest.bottle and at_rest.far, "the table goes over, the bottle on it and the one 1.3 m off are thrown or break (%s)" % at_rest)
	check(at_rest.table == ticking.table and at_rest.bottle == ticking.bottle and at_rest.far == ticking.far, "as when they ticked (%s, %s)" % [at_rest, ticking])


## The boards under the table and under a bottle on the floor broken: both fall.
func _shelf_case(rest: bool) -> Dictionary:
	_rest(rest)
	var table := _table()
	var bottle := _glass(&"whiskey_bottle", Vector3(0.6, 0.3, 0.875))
	await _settle()
	var was := _at_rest([table, bottle])
	for m in floor_s.get_members():
		if m.kind == &"floor_board" and not m.broken and (absf(m.position.z) < 0.6 or absf(m.position.z - 0.875) < 0.13):
			floor_s.break_member(m)
	var t := 0
	while t < 60 and not (table.loose and bottle.loose):
		await physics_frames(1)
		t += 1
	var out := {"was_resting": was, "table": table.loose, "bottle": bottle.loose, "frames": t}
	table.queue_free()
	bottle.queue_free()
	await physics_frames(2)
	return out


func test_the_board_under_them_broken_they_fall_as_before() -> void:
	var at_rest := await _shelf_case(true)
	check(at_rest.was_resting, "both at rest before the boards go")
	check(at_rest.table and at_rest.bottle, "the table and the bottle fall (%s)" % at_rest)
	# (A look every quarter second either way: within one look of each other.)
	var ticking := await _shelf_case(false)
	check(ticking.table and ticking.bottle and absi(int(at_rest.frames) - int(ticking.frames)) <= int(KitProp.CHECK_EVERY * 60.0) + 1,
			"as when they ticked (%s, %s)" % [at_rest, ticking])


func test_fire_wakes_a_resting_table_and_cracks_a_resting_bottle() -> void:
	var fire := FireSystem.new()
	world.add_child(fire)
	var table := _table()
	var bottle := _glass(&"whiskey_bottle", Vector3(0.7, 0.3, 0.7))
	bottle.definition = bottle.definition.duplicate()
	bottle.definition["heat_seconds"] = 1.0
	await _settle()
	check(_at_rest([table, bottle]), "both at rest before the fire")
	var top := table.get_members().filter(func(m: StructureMember) -> bool: return String(m.member_id).contains("top"))
	fire.ignite(top[0] if not top.is_empty() else table.get_members()[0])
	fire.spill(bottle.global_position + Vector3(0.1, 0.0, 0.0))
	await wait_until(func() -> bool: return not table.resting and bottle.broken, 60 * 8)
	check(not table.resting, "the table alight is awake (its char drawn, its members watched)")
	check(bottle.broken, "the bottle in the flames for its heat_seconds cracks, as its own tick had it")


func test_a_ball_breaks_a_resting_bottle_and_splits_a_resting_chair_leg() -> void:
	_table()
	var bottle := _glass(&"whiskey_bottle", Vector3(-0.2, 0.3 + 0.761, 0.1))
	var chair := PropLibrary.spawn(&"chair") as KitProp
	world.add_child(chair)
	chair.global_position = Vector3(0, 0.3, -1.0)
	await _settle()
	check(_at_rest([bottle, chair]), "both at rest before the shots")
	var ballistics := Ballistics.new()
	world.add_child(ballistics)
	var t: RevolverTuning = load("res://config/revolver.tres")
	var aim := bottle.global_position + Vector3.UP * 0.12
	ballistics.fire(aim + Vector3(-5, 0, 0), Vector3.RIGHT, t.muzzle_velocity, t.bullet_mass, t.bullet_diameter)
	await physics_frames(3)
	check(bottle.broken, "the ball breaks the bottle")
	var leg := chair.get_member(StringName("%s/leg_front_l" % chair.structure_id))
	var b := ballistics.fire(leg.global_position + Vector3(-5, 0, 0), Vector3.RIGHT, t.muzzle_velocity, t.bullet_mass, t.bullet_diameter)
	await wait_until(func() -> bool: return not b.alive, 60)
	await physics_frames(3)
	check(leg.broken, "a ball through its leg splits it, as at test_prop_kit's")
	check(not chair.resting, "and the chair's awake")


## A limp man thrown into a resting chair and a resting bottle at 3 m/s.
func _man_case(rest: bool) -> Dictionary:
	_rest(rest)
	var chair := PropLibrary.spawn(&"chair") as KitProp
	world.add_child(chair)
	chair.global_position = Vector3(0, 0.3, -0.6)
	var bottle := _glass(&"whiskey_bottle", Vector3(0.35, 0.3, -0.5))
	await _settle()
	var was := _at_rest([chair, bottle])
	var man := HumanBody.new()
	world.add_child(man)
	man.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.1, 0.35, 0.4))
	await physics_frames(2)
	man.go_limp()
	for rb: Variant in man.parts.values():
		(rb as RigidBody3D).linear_velocity = Vector3(0, 0, -3.0)
	await physics_frames(90)
	var out := {"was_resting": was, "chair": chair.loose, "bottle": bottle.loose or bottle.broken}
	for n in [chair, bottle, man]:
		n.queue_free()
	await physics_frames(2)
	return out


func test_a_man_thrown_into_them_knocks_them_as_before() -> void:
	var at_rest := await _man_case(true)
	var ticking := await _man_case(false)
	check(at_rest.was_resting, "chair and bottle at rest before he comes")
	check(at_rest.chair, "the chair goes over or skids away under him (%s)" % at_rest)
	check(at_rest.chair == ticking.chair and at_rest.bottle == ticking.bottle, "as when they ticked (%s, %s)" % [at_rest, ticking])
