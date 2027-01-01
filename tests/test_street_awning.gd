extends TestCase
## The New Occidental's awnings (#2312): canvas that keeps every ball's hole, tears under what's too heavy for it,
## burns and lights what it hangs on, comes down with its beam and is in its building's save; and what each costs.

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


func _aw(k := 0) -> StreetAwning:
	return ThinCloth.of(b)[k] as StreetAwning


## A place on an awning as it hangs made, in the world.
func _at(aw: StreetAwning, x: float, v: float) -> Vector3:
	return aw.global_transform * aw.surface(x, v)


func _box(mass: float, size: float, at: Vector3) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.mass = mass
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3.ONE * size
	cs.shape = s
	rb.add_child(cs)
	lab.add_child(rb)
	rb.global_position = at
	return rb


## Shot down through the canvas at `at`, from a yard over it.
func _shoot(aw: StreetAwning, at: Vector2) -> float:
	var p := _at(aw, at.x, at.y)
	var n := (aw.global_basis * aw._slope_basis().y).normalized()
	return ThinCloth.ball(p + n * 0.9, p - n * 0.9, 0.0114)


func test_every_ball_leaves_its_hole_for_good() -> void:
	var aw := _aw()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var shots: Array[Vector2] = []
	var worst := 0
	for k in 120:
		var at := Vector2(rng.randf_range(0.2, aw.length - 0.2), rng.randf_range(0.15, aw.slope - 0.1))
		if k >= 90:
			at = Vector2(1.0, 0.6) + Vector2(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05))  # (thirty in one hand's breadth)
		var open := not aw.there(at)
		var u := Time.get_ticks_usec()
		var cost := _shoot(aw, at)
		if k > 0:
			worst = maxi(worst, Time.get_ticks_usec() - u)
		if k == 0:
			check(cost > 0.0 and cost < 10.0, "canvas costs a ball next to nothing (%.1f J)" % cost)
		if not open:
			shots.append(at)
	check(aw.holes.list.size() >= shots.size() and shots.size() > 85, "a hole a ball (%d of %d)" % [aw.holes.list.size(), shots.size()])
	var closed := 0
	for at in shots:
		closed += 1 if aw.there(at) else 0
	check_eq(closed, 0, "not one of them healed")
	check(worst < 400, "the slowest shot took %d µs" % worst)
	print("  canvas: a ball %d µs at worst" % worst)
	check(not aw.awake and aw.loose == null, "a ball wakes nothing: it's its one still mesh yet")
	await process_frames(2)
	check(aw.material.get_shader_parameter(&"holes") is Texture2D, "the holes are drawn")
	check_eq(_shoot(aw, shots[0]), 0.0, "a ball down the same hole meets nothing")


## The game's own gun: a ball fired down through the slope and one level through the valance.
func test_a_fired_ball_goes_through_and_on() -> void:
	var aw := _aw(1)
	var out := (aw.global_basis.z).normalized()
	var val := _at(aw, aw.length * 0.5, aw.slope + aw.valance * 0.4)
	lab.ballistics.fire(val + out * 6.0, -out, 250.0, 0.0165, 0.0114)
	await physics_frames(12)
	check_eq(aw.holes.list.size(), 1, "a hole in the valance")
	var mid := _at(aw, aw.length * 0.3, aw.slope * 0.5)
	lab.ballistics.fire(mid + Vector3(0, -1.2, 0) + out * 0.0, Vector3.UP, 250.0, 0.0165, 0.0114)
	await physics_frames(6)
	check_eq(aw.holes.list.size(), 2, "and one up through the slope")


func test_it_holds_what_is_light_and_tears_under_what_is_not() -> void:
	var aw := _aw()
	await physics_frames(30)
	var light := _box(2.0, 0.2, _at(aw, aw.length * 0.25, aw.slope * 0.35) + Vector3.UP * 0.5)
	await physics_frames(50)
	check(light.global_position.y > _at(aw, 0.0, aw.slope).y - 0.4 or light.global_position.z * aw.global_basis.z.z > _at(aw, 0.0, aw.slope).z * aw.global_basis.z.z,
			"two kilos lies on it, or slides off its front (%s)" % light.global_position)
	check(aw.sheet.cuts.is_empty(), "and tears nothing")
	light.queue_free()
	await physics_frames(200)
	check(not aw.awake and aw.cloth.visible and aw.loose == null, "left alone, it's its one still mesh again")
	# Forty kilos from a yard and a half over it.
	var from := _at(aw, aw.length * 0.5, aw.slope * 0.5) + Vector3.UP * 1.6
	var heavy := _box(40.0, 0.35, from)
	var under := _at(aw, aw.length * 0.5, aw.slope * 0.5).y - 0.75
	var speed := 0.0
	for k in 120:
		await physics_frames(1)
		if heavy.global_position.y < under:
			speed = -heavy.linear_velocity.y
			break
	var free := sqrt(2.0 * 9.8 * (from.y - heavy.global_position.y))
	check(speed > 1.0 and speed < free * 0.93, "forty kilos goes through it, slowed (%.1f m/s, %.1f in the air)" % [speed, free])
	check(not aw.sheet.cuts.is_empty() and aw.rips.size() >= 3, "it's torn (%d threads of the grid)" % aw.sheet.cuts.size())
	heavy.queue_free()
	await wait_until(func() -> bool: return not aw.awake, 900)
	check(not aw.awake, "its flaps hang still")
	var hang := 0
	for p in aw.sheet.points.size():
		if aw.sheet.points[p].distance_to(aw.global_transform * aw.sheet.rest[aw.sheet.grid_of[p]]) > 0.1:
			hang += 1
	check(hang > 8, "they hang open (%d points a hand's breadth down)" % hang)
	check(aw.held() and not aw.down, "and the rest hangs on")
	var mid := aw.bar + Vector3.RIGHT * aw.bends[0].x if aw.bends.size() > 0 else aw.bar
	check(aw.bar.y - aw.bent(mid).y > 0.08, "its front bar's bowed where it went through (%.2f m)" % (aw.bar.y - aw.bent(mid).y))
	check(aw.bent(aw.head) == aw.head, "its head on the beam as it was")
	check(not aw.sheet.unlaced.is_empty() and aw.sheet.unlaced.size() < aw.sheet.cols / 2, "its lacing pulled out by the tear (%d of %d)" % [aw.sheet.unlaced.size(), aw.sheet.cols])
	var seam := INF  # (the cloth still sewn to the bar is where the bar is)
	for p: int in aw.sheet.pins:
		if aw.sheet.grid_of[p] / aw.sheet.cols == aw.sheet.bar and not aw.sheet._spare.has(p):
			seam = minf(seam, -aw.sheet.points[p].distance_to(aw.global_transform * aw.bent(aw.sheet.rest[aw.sheet.grid_of[p]])))
	check(seam > -0.01, "and the cloth goes with the bar (%.3f m off at most)" % -seam)
	var hole := aw.meets(from, from + Vector3.DOWN * 2.2)
	print("  canvas: torn, %d points hanging; straight down through the tear it meets %s; cost %s" % [hang, hole, aw.cost])
	check_eq(aw.loose.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "still, it casts with the others")
	var shade := b.get_node("AwningShade") as MeshInstance3D
	check(shade.visible and shade.mesh.get_surface_count() == 1, "one caster for the three yet")


func test_a_man_falling_goes_through() -> void:
	var aw := _aw()
	await physics_frames(20)
	var at := _at(aw, aw.length * 0.5, aw.slope * 0.55)
	var man := HumanBody.new()
	man.rng_seed = 7
	lab.add_child(man)
	man.global_position = at + Vector3.UP * 1.2
	await physics_frames(2)
	man.go_limp(Vector3.ZERO)
	await physics_frames(150)
	var y := 0.0
	for rb: Variant in man.parts.values():
		y = maxf(y, (rb as RigidBody3D).global_position.y)
	check(y < at.y, "he's through it and down (his highest part %.1f under it)" % (at.y - y))
	check(not aw.sheet.cuts.is_empty(), "and it's torn where he went")
	print("  canvas: a man through it, cost %s" % aw.cost)


func test_burning_it_lights_its_beam_and_the_next() -> void:
	var fire: FireSystem = lab.fire
	var aw := _aw(0)
	var next := _aw(1)
	await physics_frames(10)
	aw.ignite(Vector2(aw.length * 0.7, aw.slope * 0.8))
	check(aw.alight(), "alight")
	var beam := b.get_member(aw.beam) as StructureMember
	var beam_at := -1
	var next_at := -1
	for k in 90 * 6:
		await physics_frames(10)
		if beam_at < 0 and (beam.burning or beam.consumed):
			beam_at = k * 10
		if next_at < 0 and (next.alight() or not next.burns.is_empty()):
			next_at = k * 10
		if beam_at >= 0 and next_at >= 0 and not aw.alight():
			break
	print("  canvas: beam alight at %.0f s, the next at %.0f s, out %s spent %s, cost %s; next %s" % [beam_at / 60.0, next_at / 60.0, not aw.alight(), aw.spent, aw.cost, next.cost])
	check(beam_at >= 0, "the beam it's laced to has caught")
	check(next_at >= 0, "and the next awning")
	check(aw.spent or aw.sheet.gone.count(1) > 30, "its cloth is burnt away (%d squares of %d)" % [aw.sheet.gone.count(1), aw.sheet.gone.size()])
	check(aw.iron.visible, "its iron stands, or lies")


func test_water_stops_it() -> void:
	var aw := _aw(2)
	await physics_frames(5)
	aw.ignite(Vector2(aw.length * 0.5, aw.slope * 0.5))
	await physics_frames(60 * 4)
	check(aw.alight(), "burning")
	var at := _at(aw, aw.length * 0.5, aw.slope * 0.5)
	check(ThinCloth.met(at + Vector3(0, -1.0, 0) + aw.global_basis.z * 0.5, at + Vector3(0, 1.0, 0) + aw.global_basis.z * 0.5) != Vector3.INF, "a splash stops at the canvas")
	for k in 3:
		Events.doused.emit(at, 8.0, 0)
		await physics_frames(5)
	check(not aw.alight(), "three buckets on it and it's out")
	await wait_until(func() -> bool: return not aw.awake, 1200)
	check(not aw.awake and not aw.spent, "what's left hangs there")
	check(aw.burnt(Vector2(aw.length * 0.5, aw.slope * 0.5)) < 0.0, "with its hole burnt in it")


func test_flame_near_lights_it() -> void:
	var aw := _aw(0)
	await physics_frames(5)
	lab.fire.small_fire(_at(aw, aw.length * 0.5, aw.slope) + Vector3.DOWN * 0.4, 0.3, 20.0)
	await wait_until(aw.alight, 60 * 8)
	check(aw.alight(), "flame under its edge lights it")


## In the valley Fittings looks after the farmhouse only: an awning watches its own beam.
func test_its_beam_gone_it_comes_down_by_itself() -> void:
	var aw := _aw(1)
	await physics_frames(10)
	lab.fittings.queue_free()
	var y := aw.global_position.y
	b.break_member(b.get_member(aw.beam))
	await physics_frames(200)
	if not check(aw.down and is_instance_valid(aw.body), "down with its beam"):
		return
	check(aw.global_position.y < y - 1.0, "it lies lower (%.1f m)" % (y - aw.global_position.y))
	check(aw.iron.visible and aw.loose != null and aw.loose.visible, "its iron and its cloth there yet")
	var box := aw.loose.mesh.get_aabb()
	check(box.grow(0.3).has_point(aw.global_transform * ((aw.head + aw.bar) * 0.5)), "the cloth lies with its iron (%s)" % box)
	await wait_until(func() -> bool: return not aw.awake, 1800)
	check(not aw.awake, "and lies still")
	check(aw.bends.size() >= 2 and aw.sheet.unlaced.size() > aw.sheet.cols / 2, "bent where it hit, most of its lacing gone (%d bends, %d off)" % [aw.bends.size(), aw.sheet.unlaced.size()])
	var low := INF
	var high := -INF
	for p in aw.sheet.points:
		low = minf(low, p.y)
		high = maxf(high, p.y)
	check(low > -0.05, "nothing of it under the ground (%.2f m)" % low)
	print("  canvas: fallen, cost %s" % aw.cost)


func test_a_blast_tears_it() -> void:
	var aw := _aw(0)
	await physics_frames(5)
	Events.exploded.emit(_at(aw, aw.length * 0.5, aw.slope) + aw.global_basis.z * 2.0 + Vector3.DOWN, 0.4)
	await physics_frames(30)
	check(aw.awake, "it's blown about")
	check(not aw.sheet.cuts.is_empty(), "and torn")


func test_all_of_it_is_saved() -> void:
	check((b.to_dict().cloths as Dictionary).is_empty(), "nothing of the awnings to save, untouched")
	check(not ThinCloth.changed(b), "nor to ask about")
	await physics_frames(5)
	var a0 := _aw(0)
	var a1 := _aw(1)
	var a2 := _aw(2)
	_shoot(a0, Vector2(1.0, 0.5))
	a0.tear(Vector2(a0.length * 0.5, a0.slope * 0.5), 2000.0)
	a2.ignite(Vector2(a2.length * 0.4, a2.slope * 0.5))
	await physics_frames(60 * 5)
	for k in 4:
		Events.doused.emit(_at(a2, a2.length * 0.4, a2.slope * 0.5), 10.0, 0)
		await physics_frames(3)
	check(not a2.alight(), "put out")
	b.break_member(b.get_member(a1.beam))
	await wait_until(func() -> bool: return a1.down and not a1.awake and not a0.awake and not a2.awake, 2400)
	check(a1.down and not a1.awake and not a0.awake and not a2.awake, "all still")
	check(b.maybe_changed() and not Structure.untouched(b.to_dict()), "something for a save to keep")
	var saved: Dictionary = bytes_to_var(var_to_bytes(b.to_dict()))
	var bends := [a0.bends.duplicate(), a1.bends.duplicate()]
	var was := {"cuts": a0.sheet.cuts.size(), "points": a0.sheet.points.duplicate(), "gone": a2.sheet.gone.duplicate(), "lies": a1.global_position}
	await after_each()
	await before_each()
	check(not ThinCloth.changed(b) and ThinCloth.of(b).size() == 3, "a fresh one's are as made")
	b.from_dict(saved)
	await physics_frames(30)
	a0 = _aw(0)
	a1 = _aw(1)
	a2 = _aw(2)
	check(not a0.there(Vector2(1.0, 0.5)), "the ball's hole is there")
	check_eq(a0.sheet.cuts.size(), was.cuts, "the tear's there")
	check_eq([a0.bends, a1.bends], bends, "their iron as bent as it was")
	var off := 0.0
	for p in mini(a0.sheet.points.size(), (was.points as PackedVector3Array).size()):
		off = maxf(off, a0.sheet.points[p].distance_to(was.points[p]))
	check(a0.sheet.points.size() == was.points.size() and off < 0.02, "its flaps hang where they hung (%.3f m off at most)" % off)
	check_eq(a2.sheet.gone, was.gone, "what burnt is burnt")
	check(not a2.alight() and a2.burns.size() == 1, "and out")
	check(a1.down and a1.global_position.distance_to(was.lies) < 0.3, "the fallen one lies where it lay (%.2f m off)" % a1.global_position.distance_to(was.lies))
