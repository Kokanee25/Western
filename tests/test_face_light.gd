extends TestCase
## The light a MetaHuman's face gets back (FaceLight, #2127 step 3): a fill off the bar, the floor and you,
## and a rim off a lamp behind him. Never a light with
## no source: every lamp out, or a wall between, and there's none.

const EYES := Vector3(0.0, 1.65, 0.0)
const FRONT := Vector3.FORWARD
const YOU := Vector3(0.0, 1.65, -1.2)

var world: Node3D
var man: HumanBody
var fl: FaceLight


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	man = HumanBody.new()
	world.add_child(man)
	fl = FaceLight.new()
	fl.tuning = FaceLifeTuning.new()
	_box(Vector3(0, 1.0, -0.6), Vector3(3, 0.1, 0.6))   # the bar's top, in front of him
	await physics_frames(3)
	SightLight._cache.clear()


func after_each() -> void:
	SightLight._cache.clear()
	world.queue_free()
	await physics_frames(1)


func _box(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	b.add_child(shape)
	b.position = at
	world.add_child(b)
	return b


func _lamp(at: Vector3) -> OilLamp:
	var lamp := OilLamp.new()
	lamp.lit_from_hour = 0
	lamp.lit_until_hour = 24
	lamp.position = at
	world.add_child(lamp)
	lamp.set_lit(true)
	return lamp


func _look() -> void:
	SightLight._cache.clear()
	fl.rest()
	fl.step(man, man.global_position + EYES, FRONT, man.global_position + YOU, 1.0)


func test_no_light_no_fill_and_no_rim() -> void:
	_look()
	check(fl.fill == null or not fl.fill.visible, "in the dark: no fill")
	check(fl.rim == null or not fl.rim.visible, "in the dark: no rim")


func test_a_lamp_over_the_bar_fills_his_face_from_low_in_front() -> void:
	var lamp := _lamp(Vector3(0.7, 1.4, -0.7))
	await physics_frames(3)
	_look()
	check(fl.fill != null and fl.fill.visible, "the bar's top gives its light back")
	if fl.fill == null:
		return
	var d := fl.fill.global_position - (man.global_position + EYES)
	check(d.z < 0.0 and d.y < 0.0, "from low in front of him: %s" % d)
	check(rad_to_deg(asin(-d.y / d.length())) < fl.tuning.fill_drop_max + 0.1, "not a footlight")
	check_eq(fl.fill.light_cull_mask, Layers.VIS_BODY, "only people see it: no light on the bar with no lamp for it")
	check(not fl.fill.shadow_enabled, "no shadow to pay for")
	check(float(fl._fill_now.strength) < FaceLight.light_at(lamp._light, man.global_position + EYES), "weaker than the lamp it comes from")
	check(fl._fill_now.colour.r > fl._fill_now.colour.b, "warm, as the lamp and the wood are")
	var full := fl.fill.light_energy
	lamp._light.light_energy *= 0.5
	_look()
	check_near(fl.fill.light_energy, full * 0.5, full * 0.02, "half the lamp, half the fill")
	lamp.set_lit(false)
	_look()
	check(not fl.fill.visible, "put out: none")


func test_a_wall_between_keeps_a_lamp_off_him() -> void:
	_lamp(Vector3(0.0, 1.5, 2.0))
	await physics_frames(3)
	_look()
	check(fl.rim != null and fl.rim.visible, "a lamp behind him edges him")
	if fl.rim:
		check((fl.rim.global_position - (man.global_position + EYES)).z > 0.0, "from where the lamp is")
	_box(Vector3(0, 1.5, 1.0), Vector3(4, 4, 0.1))
	await physics_frames(2)
	_look()
	check(not fl.rim.visible, "a wall between: none")


func test_a_lamp_in_front_makes_no_rim() -> void:
	_lamp(Vector3(0.7, 1.4, -0.7))
	await physics_frames(3)
	_look()
	check(fl.rim == null or not fl.rim.visible, "nothing behind him: no rim")


func test_he_has_none_far_off_and_it_fades_in() -> void:
	_lamp(Vector3(0.7, 1.4, -0.7))
	await physics_frames(3)
	SightLight._cache.clear()
	fl.step(man, EYES, FRONT, EYES + Vector3(0, 0, -fl.tuning.fill_near - 1.0), 1.0)
	check(fl.fill == null or not fl.fill.visible, "past fill_near: none")
	fl.step(man, EYES, FRONT, EYES + Vector3(0, 0, -fl.tuning.fill_near * 0.98), 1.0)
	var far := fl.fill.light_energy if fl.fill else 0.0
	fl.step(man, EYES, FRONT, EYES + Vector3(0, 0, -fl.tuning.fill_near * 0.5), 1.0)
	check(fl.fill != null and fl.fill.light_energy > far * 4.0, "eased in over the last of its distance")


func test_men_take_turns_to_look_and_one_who_moves_looks_afresh() -> void:
	_lamp(Vector3(0.7, 1.4, -0.7))
	await physics_frames(3)
	SightLight._cache.clear()
	var other := FaceLight.new()
	other.tuning = fl.tuning
	fl.step(man, EYES, FRONT, YOU, 0.1)
	other.step(man, EYES, FRONT, YOU, 0.1)
	check(fl.fill != null and other.fill == null, "one man looks a tick")
	await physics_frames(1)
	other.step(man, EYES, FRONT, YOU, 0.1)
	check(other.fill != null and other.fill.visible, "the next has his turn the tick after")
	var kept := fl._spots
	fl.fill_for(man, EYES + Vector3(0.01, 0, 0), FRONT, YOU, [])
	check(is_same(fl._spots, kept), "staying put: what's before him is remembered")
	fl.fill_for(man, EYES, FRONT.rotated(Vector3.UP, 1.0), YOU, [])
	check(not is_same(fl._spots, kept), "turned: looked for afresh")
