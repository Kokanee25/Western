extends TestCase
## A shadowed lamp draws everything in its reach six times a frame, so its full shadow (people,
## props) is drawn only for a camera near it, and a lamp in a building only for a camera in it or
## at its door; farther off only the world's layer casts it (OilLamp.shadow_reach; the saloon's
## lamps seen from the street were three quarters of the frame's draw calls). The shadow itself
## stays on, so walls still keep the light in.

var world: Node3D
var cam: Camera3D


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	cam = Camera3D.new()
	world.add_child(cam)
	cam.current = true


func after_each() -> void:
	world.queue_free()
	await physics_frames(1)


func _shadow(lamp: OilLamp) -> bool:
	var light := lamp.find_children("*", "OmniLight3D", false, false)[0] as OmniLight3D
	check(light.shadow_enabled, "its shadow is always on (walls keep its light in)")
	return light.shadow_caster_mask != OilLamp.FAR_CASTERS


func test_a_lamp_shades_near_the_camera_and_not_far_off() -> void:
	var lamp := OilLamp.new()
	world.add_child(lamp)
	lamp.set_lit(true)
	cam.global_position = Vector3(0, 1.6, 5)
	await process_frames(30)
	check(_shadow(lamp), "5 m off: its full shadow")
	var light := lamp.find_children("*", "OmniLight3D", false, false)[0] as OmniLight3D
	cam.global_position = Vector3(0, 1.6, 30)
	await process_frames(30)
	check(not _shadow(lamp), "30 m off: walls only")
	check(light.omni_shadow_mode == OmniLight3D.SHADOW_CUBE, "in six passes still (in two, its light leaks through a wall's seams)")
	cam.global_position = Vector3(0, 1.6, 60)
	await process_frames(30)
	check(not _shadow(lamp), "60 m off: walls only")
	check(light.omni_shadow_mode == OmniLight3D.SHADOW_DUAL_PARABOLOID, "and two shadow passes, not six")
	cam.global_position = Vector3(0, 1.6, 4)
	await process_frames(30)
	check(_shadow(lamp), "back near: full again")


func test_a_lamp_in_a_building_shades_only_for_a_camera_in_it() -> void:
	var b := FalseFrontBuilding.new()
	world.add_child(b)
	await physics_frames(2)
	var lamp := OilLamp.new()
	b.add_child(lamp)
	lamp.position = Vector3(b.width * 0.5, 1.6, b.depth * 0.5)
	lamp.set_lit(true)
	cam.global_position = b.to_global(Vector3(b.width * 0.5, 1.6, b.depth * 0.5 + 2.0))
	await process_frames(30)
	check(_shadow(lamp), "inside, 2 m from it: full shadow")
	cam.global_position = b.to_global(Vector3(b.width * 0.5, 1.6, -6.0))
	await process_frames(30)
	check(not _shadow(lamp), "out in the street ~10 m off: walls only (the rest is behind them)")
	var plain := OilLamp.new()
	world.add_child(plain)
	plain.global_position = cam.global_position + Vector3(0, 0, 8)
	plain.set_lit(true)
	await process_frames(30)
	check(_shadow(plain), "a lamp in no building, 8 m off: full shadow")
	var porch := OilLamp.new()
	b.add_child(porch)
	porch.position = Vector3(b.width * 0.5, 2.4, -0.4)
	porch.set_lit(true)
	cam.global_position = b.to_global(Vector3(b.width * 0.5, 1.6, -9.0))
	await process_frames(30)
	check(_shadow(porch), "a lantern hung on its porch, 9 m off in the street: full shadow (it's the street's)")


func test_from_inside_one_building_a_lamp_next_door_shades_fully() -> void:
	var a := FalseFrontBuilding.new()
	world.add_child(a)
	var b := FalseFrontBuilding.new()
	world.add_child(b)
	b.position = Vector3(a.width + 0.1, 0, 0)
	await physics_frames(2)
	var lamp := OilLamp.new()
	b.add_child(lamp)
	lamp.position = Vector3(b.width * 0.5, 1.6, b.depth * 0.5)
	lamp.set_lit(true)
	cam.global_position = a.to_global(Vector3(a.width * 0.3, 1.6, a.depth * 0.5))
	await process_frames(30)
	check(_shadow(lamp), "inside the building next door, its light shows through the boards: full shadow")
	cam.global_position = a.to_global(Vector3(a.width * 0.3, 1.6, -8.0))
	await process_frames(30)
	check(not _shadow(lamp), "out in the street: walls only")


func test_a_rooms_lamps_light_its_people_only_with_you_in_it() -> void:
	var b := FalseFrontBuilding.new()
	world.add_child(b)
	await physics_frames(2)
	var lamp := OilLamp.new()
	b.add_child(lamp)
	lamp.position = Vector3(b.width * 0.5, 1.6, b.depth * 0.5)
	lamp.set_lit(true)
	var light := lamp.find_children("*", "OmniLight3D", false, false)[0] as OmniLight3D
	cam.global_position = b.to_global(Vector3(b.width * 0.5, 1.6, b.depth * 0.5 + 2.0))
	await process_frames(30)
	check(light.light_cull_mask & Layers.VIS_BODY != 0, "in the room: it lights the people there")
	cam.global_position = b.to_global(Vector3(b.width * 0.5, 1.6, -9.0))
	await process_frames(30)
	check(light.light_cull_mask & Layers.VIS_BODY == 0, "from the street: not them (their glimpse is the room's fill)")
	check(light.light_cull_mask & 1 != 0, "but still the room")
	var plain := OilLamp.new()
	world.add_child(plain)
	plain.global_position = cam.global_position + Vector3(0, 0, 30)
	plain.set_lit(true)
	var street_light := plain.find_children("*", "OmniLight3D", false, false)[0] as OmniLight3D
	await process_frames(30)
	check(street_light.light_cull_mask & Layers.VIS_BODY != 0, "a lamp in no building, 30 m off: lights people still")


## #2163: a shaded lamp's own light leaves the white inside of its shade alone (a dressing entry's `unlit`:
## centimetres from the flame it burnt to a flat disc and the lamp read as an electric globe), which still casts
## the lamp's shadow and takes every other light; and its flame has a width (`flame_size`), so the shade's rim
## throws a soft edge on the walls, not a ruled line.
func test_a_shaded_lamps_own_light_leaves_its_shades_inside_alone() -> void:
	var placed := PropDressing.place(world, [
			{"id": "g", "kit": "hanging_lamp_shaded", "at": [0, 3, 0], "facing": 0, "light": 0.14, "unlit": ["ShadeInner"],
			"flame_size": 0.03, "shadows": true, "halves": true, "lit": [0, 24]},
			{"id": "p", "kit": "hanging_lamp_shaded", "at": [3, 3, 0], "facing": 0, "light": 0.14, "lit": [0, 24]}], 0.0)
	await physics_frames(3)
	var lamp := (placed.g as Node).find_child("Light", true, false) as OilLamp
	check(lamp != null, "the gaming lamp has its light")
	if lamp == null:
		return
	var light := lamp.find_children("*", "OmniLight3D", false, false)[0] as OmniLight3D
	var inner: MeshInstance3D = null
	var others := 0
	for mi: Node in (placed.g as Node).find_children("*", "MeshInstance3D", true, false):
		if String(mi.name) == "ShadeInner":
			inner = mi
		elif (mi as MeshInstance3D).layers & PropDressing.OWN_LAMP_LAYER:
			others += 1
	check(inner != null and inner.layers == PropDressing.OWN_LAMP_LAYER, "the shade's inside is on the lamp's own layer")
	check(others == 0, "and nothing else of the lamp is (%d)" % others)
	check(light.light_cull_mask & PropDressing.OWN_LAMP_LAYER == 0, "its own light leaves that layer alone")
	check(inner != null and inner.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			and light.shadow_caster_mask & PropDressing.OWN_LAMP_LAYER != 0, "which still casts the lamp's shadow")
	check(absf(light.light_size - 0.03) < 0.0001, "its flame is 3 cm wide (%.3f)" % light.light_size)
	cam.global_position = lamp.global_position + Vector3(0, -1.4, 2.0)
	await process_frames(30)
	check(light.light_cull_mask & PropDressing.OWN_LAMP_LAYER == 0, "with the camera by it too")
	var other := (placed.p as Node).find_child("Light", true, false) as OilLamp
	var other_light := other.find_children("*", "OmniLight3D", false, false)[0] as OmniLight3D
	check(other_light.light_cull_mask & PropDressing.OWN_LAMP_LAYER != 0, "another lamp lights it as it lights anything")
	check(other_light.light_size == 0.0, "a lamp given no `flame_size` is a point, as before")
