extends TestCase
## LampAir (#2176): the air within `lamp_air_radius` of each lit lamp's flame holds no haze (the fog's flash by a
## lamp: lamp_air.gdshader says why). The lit lamps whose light shows in the air are its list, the nearest
## `MAX` to the camera when there are more; a lamp put out or smashed leaves it; under the painted look there's none.

var was_real := false


func before_each() -> void:
	was_real = Settings.real_look
	Settings.real_look = true


func after_each() -> void:
	Settings.real_look = was_real


func _lamp(at: Vector3) -> OilLamp:
	var lamp := OilLamp.new()
	add_child(lamp)
	lamp.global_position = at
	lamp.set_lit(true)
	return lamp


func test_the_lit_lamps_are_its_list() -> void:
	var radius := RoomLight.tune().lamp_air_radius
	check(radius > 0.0 and radius <= 0.25, "the clear air is a lamp's own (%.2f m), not a room's" % radius)
	var a := _lamp(Vector3(1.0, 2.0, 3.0))
	var b := _lamp(Vector3(4.0, 2.0, 3.0))
	var list := LampAir.nearest(get_tree(), Vector3.INF, radius)
	check(list.size() == 2, "both lit lamps (%d)" % list.size())
	var at := a.light_position()
	var found := false
	for v in list:
		if Vector3(v.x, v.y, v.z).distance_to(at) < 0.001 and is_equal_approx(v.w, radius):
			found = true
	check(found, "a lamp's place is its flame's, its radius the dial's")
	b.set_lit(false)
	check(LampAir.nearest(get_tree(), Vector3.INF, radius).size() == 1, "a lamp put out leaves the list")
	b.set_lit(true)
	b.broken = true
	check(LampAir.nearest(get_tree(), Vector3.INF, radius).size() == 1, "and a smashed one")
	b.broken = false
	a._light.light_volumetric_fog_energy = 0.0
	check(LampAir.nearest(get_tree(), Vector3.INF, radius).size() == 1, "and one whose light doesn't show in the air")
	a.queue_free()
	b.queue_free()
	await physics_frames(1)


func test_the_nearest_are_kept_when_there_are_more_than_it_holds() -> void:
	var lamps: Array[OilLamp] = []
	for i in LampAir.MAX + 6:
		lamps.append(_lamp(Vector3(float(i) * 2.0, 2.0, 0.0)))
	var list := LampAir.nearest(get_tree(), Vector3(0.0, 2.0, 0.0), 0.1)
	check(list.size() == LampAir.MAX, "no more than it holds (%d)" % list.size())
	var far := 0.0
	for v in list:
		far = maxf(far, v.x)
	check(far < float(LampAir.MAX) * 2.0 + 0.5, "the nearest to the camera (the furthest kept %.1f m)" % far)
	for l in lamps:
		l.queue_free()
	await physics_frames(1)


func test_its_volume_is_there_under_the_real_look_and_follows_the_lamps() -> void:
	var air := LampAir.new()
	add_child(air)
	if air.fog() == null:  # (no fog volumes on this renderer: nothing to clear)
		air.queue_free()
		return
	var lamp := _lamp(Vector3(2.0, 2.0, 2.0))
	air.look()
	check(air.fog().visible, "in the world under the real look")
	check(air.fog().shape == RenderingServer.FOG_VOLUME_SHAPE_WORLD, "one volume over the world")
	check(air.sent().size() == 1, "the lit lamp sent to its shader (%d)" % air.sent().size())
	lamp.set_lit(false)
	air.look()
	check(air.sent().is_empty() and air.fog().visible, "the lamp out: nothing cleared, the volume still there (no shader made later)")
	lamp.set_lit(true)
	Settings.real_look = false
	air.look()
	check(not air.fog().visible and air.sent().is_empty(), "none under the painted look")
	Settings.real_look = true
	var was := RoomLight.tune().lamp_air_radius
	RoomLight.tune().lamp_air_radius = 0.0
	air.look()
	check(not air.fog().visible, "none with the dial at 0")
	RoomLight.tune().lamp_air_radius = was
	air.queue_free()
	lamp.queue_free()
	await physics_frames(1)
