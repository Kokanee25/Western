extends TestCase
## How fire looks (FireLook, docs/briefs/flames.md, #2166): the sheets baked off our own fires are whole, loop
## and carry their motion; everything alight is three batches however much burns; burning members near each
## other are one fire, in fewer cards the further off; its light keeps step with the flames drawn; a fire dies
## down, it isn't switched off; and the shaking air and the embers are only near you.

var world: Node3D
var look: FireLook
var cam: Camera3D


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	cam = Camera3D.new()
	world.add_child(cam)
	cam.global_position = Vector3(0, 1.7, 6)
	cam.make_current()
	look = FireLook.new()
	world.add_child(look)
	look.set_process(false)
	await physics_frames(1)


func after_each() -> void:
	world.queue_free()
	await physics_frames(2)


func _boards(n: int, at := Vector3.ZERO, apart := 0.25) -> void:
	for i in n:
		look.set_fire("b%d" % look._fires.size(), {"kind": FireLook.Kind.BOARD, "at": at + Vector3(i * apart, 0.6, 0.0), "height": 1.2, "heat": 1.0, "smoke": 0.35, "merge": true})


func test_every_kind_has_its_sheet_and_moves() -> void:
	var meta := FireLook.meta()
	var sheets: TextureLayered = load(FireLook.SHEETS + "fire_sheets.png")
	var motion: TextureLayered = load(FireLook.SHEETS + "fire_motion.png")
	check(meta.order.size() == FireLook.Kind.size(), "a sheet a kind (%s)" % [meta.order])
	check(sheets.get_layers() == FireLook.Kind.size() + 2, "the flames' layers and the smoke's two (%d)" % sheets.get_layers())
	check(motion.get_layers() == FireLook.Kind.size(), "a motion layer a flame (%d)" % motion.get_layers())
	check(sheets.get_width() == 2048 and sheets.get_height() == 2048, "64 frames of 256 (%d)" % sheets.get_width())
	for kind: String in meta.order:
		var t: Dictionary = meta.types[kind]
		check(float(t.mv_range) > 0.0, "%s moves" % kind)
		check(float(t.blend_error) < 1.05, "%s: frames pushed along their motion meet as well as faded or better, two frames apart (%.2f)" % [kind, t.blend_error])
		check(t.light.size() == 64, "%s: a brightness a frame, for its light" % kind)


func test_the_sheets_loop() -> void:
	# Frame 63 to frame 0 changes about as much as frames do on the way: the loop doesn't jump.
	var meta := FireLook.meta()
	for kind: String in meta.order:
		var t: Dictionary = meta.types[kind]
		check(float(t.seam) < float(t.step) * 1.6, "%s: the seam (%.4f) is like a step (%.4f)" % [kind, t.seam, t.step])


func test_a_street_alight_is_three_batches() -> void:
	for b in 9:
		_boards(60, Vector3(-12.0 * b, 0, -10.0 if b % 2 else 10.0), 0.18)
	look.settle()
	var c := look.census()
	check(c.fires == 540, "all of it burning (%d)" % c.fires)
	var drawn := look.find_children("*", "GeometryInstance3D", true, false)
	check(drawn.size() == 3, "drawn in three batches: cards, embers, shimmer (%d)" % drawn.size())
	check(int(c.cards) < 700, "in few cards (%d)" % c.cards)
	check(int(c.embers) <= look.tuning.embers_most and int(c.shimmers) <= look.tuning.shimmers, "embers and shimmer capped (%s)" % c)


func test_members_near_each_other_burn_as_one_and_fewer_cards_far_off() -> void:
	_boards(12)
	look.settle()
	var near := look.census()
	check(int(near.lumps) < 5 and int(near.lumps) > 0, "12 boards, a few fires (%d)" % near.lumps)
	check(int(near.shimmers) > 0, "the air shakes over it")
	cam.global_position = Vector3(0, 1.7, 120)
	look.settle()
	look.settle()
	var far := look.census()
	check(int(far.cards) < int(near.cards), "fewer cards from 120 m (%d, %d near)" % [far.cards, near.cards])
	check(int(far.shimmers) == 0 and int(far.embers) == 0, "no shimmer or embers that far (%s)" % far)


func test_more_alight_together_stands_higher_and_smokes_more() -> void:
	_boards(1)
	look.settle()
	var one: float = (look._lumps.values()[0] as FireLook.Fire).height
	var thin: float = (look._columns.values()[0] as FireLook.Fire).smoke_top
	_boards(5, Vector3(0.2, 0, 0), 0.1)
	look.settle()
	var tallest := 0.0
	for l: FireLook.Fire in look._lumps.values():
		tallest = maxf(tallest, l.height)
	check(tallest > one, "taller together (%.2f to %.2f m)" % [one, tallest])
	check(look._columns.size() == 1, "one column between them (%d)" % look._columns.size())
	check((look._columns.values()[0] as FireLook.Fire).smoke_top > thin, "and it goes higher")


func test_the_light_keeps_step_with_the_flames() -> void:
	look.lights = true
	look.set_fire("a", {"kind": FireLook.Kind.ROOF, "at": Vector3.ZERO, "height": 3.0, "heat": 1.0})
	look.settle()
	var f := look.fire("a")
	var lamp := look._lights[0]
	var lit: Array[float] = []
	for i in 64:
		look.now = i / FireLook.FPS
		look._flicker()
		lit.append(lamp.light_energy / float(lamp.get_meta(&"energy")))
		check(absf(lit[i] - look.level_of(f)) < 0.001, "frame %d: the light is the frame's own brightness" % i)
	check(lit.max() - lit.min() > 0.05, "it flickers (%.2f to %.2f)" % [lit.min(), lit.max()])
	check(lit.min() > 0.3 and lit.max() < 2.0, "but never goes out or flares")
	check(is_equal_approx(look.level_at(Vector3(0, 1, 0)), look.level_of(f)), "FireSystem's lights by it get the same")
	check(look.level_at(Vector3(50, 0, 0)) == 1.0, "a light with no fire near is steady")


func test_few_real_lights_however_many_fires() -> void:
	look.lights = true
	for b in 6:
		_boards(20, Vector3(-14.0 * b, 0, 0))
	look.settle()
	check(look.census().lights <= look.tuning.lights_most and look.census().lights > 0, "lights %d" % look.census().lights)


func test_a_fire_dies_down_and_is_gone() -> void:
	look.set_fire("a", {"kind": FireLook.Kind.SPILL, "at": Vector3.ZERO, "height": 1.2, "heat": 1.0})
	look.settle()
	look.drop_fire("a")
	look._step(0.1)
	check(look.fire("a") != null and look.fire("a").shown > 0.5, "still dying down a moment on")
	for i in 60:
		look._step(0.1)
	check(look.fire("a") == null, "gone after")
	look._process(0.016)
	check(look.census().cards == 0, "nothing drawn")


func test_it_goes_with_what_it_follows() -> void:
	var man := Node3D.new()
	world.add_child(man)
	look.set_fire("m", {"kind": FireLook.Kind.FIGURE, "height": 2.2, "heat": 1.0, "follow": man})
	man.global_position = Vector3(3, 0, 1)
	look.settle()
	check(look.fire("m").at.is_equal_approx(Vector3(3, 0, 1)), "on the man")
	man.free()
	for i in 60:
		look._step(0.1)
	check(look.fire("m") == null, "gone with him")


func test_fires_dont_burn_in_step() -> void:
	look.set_fire("a", {"kind": FireLook.Kind.BOARD, "height": 1.0, "heat": 1.0})
	look.set_fire("b", {"kind": FireLook.Kind.BOARD, "at": Vector3(3, 0, 0), "height": 1.0, "heat": 1.0})
	check(look.fire("a").seed_ != look.fire("b").seed_, "each starts its sheet somewhere else")


func test_smoke_in_a_room_isnt_blown_about() -> void:
	var roof := StaticBody3D.new()
	roof.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(4, 0.2, 4)
	roof.add_child(shape)
	world.add_child(roof)
	roof.global_position = Vector3(0, 3, 0)
	await physics_frames(2)
	var spill := {"kind": FireLook.Kind.SPILL, "height": 1.0, "smoke": 0.8, "smoke_top": 3.0}
	look.set_fire("in", spill.merged({"at": Vector3.ZERO}))
	look.set_fire("out", spill.merged({"at": Vector3(9, 0, 0)}))
	look.set_fire("window", spill.merged({"at": Vector3(1, 0, 0), "facing": Vector3.BACK}))
	look.settle()
	await physics_frames(2)
	check(look.fire("in").windy < 0.2, "under a roof it goes straight up (%.2f)" % look.fire("in").windy)
	check(look.fire("out").windy == 1.0 and look.fire("window").windy == 1.0, "in the open, or out of a window, the wind has it")
	look.set_fire("in", {"at": Vector3(-9, 0, 0)})
	look.settle()
	await physics_frames(2)
	check(look.fire("in").windy == 1.0, "carried outside, the wind has it")
