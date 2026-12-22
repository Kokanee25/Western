extends TestCase
## A burning member's fire, as FireFX hands it to FireLook to draw (docs/briefs/flames.md): it grows as it
## burns and dies when it's out; partway up a standing member's face and over its top, from a sloped rafter's
## middle, along a flat one's top; out of the top of a burning opening, the way out; painted wood smokes black.
## FireSystem shows the roof's and the openings' first. A spill's flames go where it's put, and with it.

var world: Node3D
var fire: FireSystem
var building: Structure


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	fire = FireSystem.new()
	world.add_child(fire)
	fire.set_physics_process(false)
	building = Structure.new()
	building.structure_id = &"shed"
	building.collapses = false
	world.add_child(building)
	await physics_frames(1)


func after_each() -> void:
	world.queue_free()
	await physics_frames(2)


## The member's fires with FireLook, once it's alight: [own, opening's or null].
func _fx(m: StructureMember) -> FireFX:
	fire.ignite(m)
	var fx := FireFX.new()
	fx.member = m
	fire.add_child(fx)
	fx.refresh(true, fire.tuning, true)
	return fx


func _of(fx: FireFX, which := &"own") -> FireLook.Fire:
	return fx.look.fire([fx.get_instance_id(), which])


func test_it_grows_as_it_burns_and_dies_down_when_its_out() -> void:
	var wall := building.add_member("wall", &"board", &"weathered_pine", Vector3(3.0, 2.4, 0.025), Vector3(0, 1.2, 0))
	building.infer_supports()
	var fx := _fx(wall)
	wall.burn_time = 0.0
	fx.refresh(true, fire.tuning, true)
	var f := _of(fx)
	check(is_equal_approx(f.heat, fire.tuning.flame_size_catching.y / fire.tuning.flame_size_alight.y), "a low fire when it catches (%.2f)" % f.heat)
	check(f.along.length() > 1.4, "along all of it (%.2f m either way)" % f.along.length())
	check(f.at.y + f.height > 2.4 + 0.5, "reaching over its top (%.2f m)" % (f.at.y + f.height))
	wall.burn_time = fire.tuning.growth_seconds * 2.0
	fx.refresh(true, fire.tuning, true)
	check(is_equal_approx(_of(fx).heat, 1.0), "all of it once it's fully alight")
	fx.refresh(false, fire.tuning, true)
	check(f.dying, "dying down once it's out")


func test_a_rafters_rises_from_its_middle_and_a_walls_from_partway_up() -> void:
	# A rafter pitched 30 degrees, from 2.6 m up to 4.6 m: its box is two metres tall, but it isn't standing.
	var rafter := building.add_member("roof/rafter/00", &"rafter", &"framing", Vector3(4.0, 0.15, 0.05), Vector3(0, 3.6, 0), Basis(Vector3.BACK, deg_to_rad(30.0)))
	var board := building.add_member("wall/board", &"board", &"weathered_pine", Vector3(0.24, 3.0, 0.025), Vector3(3, 1.5, 0))
	building.infer_supports()
	var r := _of(_fx(rafter))
	check(absf(r.at.y - 3.6) < 0.2, "the rafter's from its middle (%.2f m, its middle 3.6)" % r.at.y)
	check(r.kind == FireLook.Kind.ROOF, "as a roof burns")
	var b := _of(_fx(board))
	check(absf(b.at.y - 3.0 * FireFX.WALL_FOOT) < 0.05, "the board's from partway up its face (%.2f m)" % b.at.y)


func test_flames_pour_out_of_the_top_of_an_opening() -> void:
	building.add_member("back", &"board", &"weathered_pine", Vector3(3.0, 2.4, 0.025), Vector3(0, 1.2, -4.0))
	var head := building.add_member("front/door/head", &"trim", &"dark_trim", Vector3(1.2, 0.1, 0.05), Vector3(0, 2.1, 0))
	building.infer_supports()
	var o := _of(_fx(head), &"opening")
	check(o != null, "a fire in the opening")
	if o == null:
		return
	check(o.kind == FireLook.Kind.WINDOW and o.at.y < 2.1, "from under the head (%.2f m)" % o.at.y)
	check(o.facing.z > 0.9 and o.at.z > 0.0, "out of the building, not into it (%s)" % o.facing)


func test_painted_wood_smokes_black_and_bare_pine_grey() -> void:
	var sign_ := building.add_member("sign", &"trim", &"dark_trim", Vector3(1.2, 0.3, 0.05), Vector3(0, 3, 0))
	var post := building.add_member("post", &"post", &"framing", Vector3(0.15, 2.4, 0.15), Vector3(0, 1.2, 0))
	building.infer_supports()
	check(FireFX.fuel_of(sign_) == FireLook.Fuel.PAINT, "painted trim")
	check(FireFX.fuel_of(post) == FireLook.Fuel.PINE, "a bare stud")
	var t: FireLookTuning = load(FireLook.TUNING)
	check(t.smoke_colours[FireLook.Fuel.PAINT].get_luminance() < t.smoke_colours[FireLook.Fuel.PINE].get_luminance(), "darker smoke off paint")
	check(t.smoke_colours[FireLook.Fuel.OIL].get_luminance() < t.smoke_colours[FireLook.Fuel.PAINT].get_luminance(), "and blackest off kerosene")


func test_the_roof_and_the_openings_show_flames_before_a_nearer_wall() -> void:
	# More burning boards near the camera than there are flames to show, and a rafter further off:
	# the rafter shows flames all the same (fire through the roof, not one more board).
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.global_position = Vector3(0, 1.6, 6)
	cam.make_current()
	var boards: Array[StructureMember] = []
	for i in fire.tuning.max_flames + 5:
		boards.append(building.add_member("wall/b%d" % i, &"board", &"weathered_pine", Vector3(0.24, 2.4, 0.025), Vector3(-6.0 + i * 0.25, 1.2, 0)))
	var rafter := building.add_member("roof/rafter/00", &"rafter", &"framing", Vector3(4.0, 0.15, 0.05), Vector3(0, 3.6, -3.0), Basis(Vector3.BACK, deg_to_rad(30.0)))
	building.infer_supports()
	for m in boards:
		fire.ignite(m)
	fire.ignite(rafter)
	fire._update_fx()
	check(fire._flaming.has(rafter), "the rafter shows flames though %d boards are nearer" % boards.size())
	check(fire._flaming.size() <= fire.tuning.max_flames, "still no more than %d" % fire.tuning.max_flames)


func test_a_spills_flames_go_with_it() -> void:
	var s := FireFX.spill_flames(world, Vector3(1, 0, 2), 0.9)
	var look := FireLook.of(world)
	var f := look.fire(s.get_instance_id())
	check(f != null and f.kind == FireLook.Kind.SPILL and f.fuel == FireLook.Fuel.OIL, "burning oil")
	check(f.at.is_equal_approx(Vector3(1, 0, 2)), "where it spilt")
	s.global_position = Vector3(4, 0, 2)
	look._step(0.1)
	check(f.at.is_equal_approx(Vector3(4, 0, 2)), "moved with it")
	var rag := FireFX.spill_flames(world, Vector3.ZERO, 0.15, true)
	check(look.fire(rag.get_instance_id()).height < 0.4, "a rag's is a hand or two high")
	s.free()
	check(f.dying, "dying down once it's freed")
