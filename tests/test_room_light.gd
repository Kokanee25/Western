extends TestCase
## RoomLight (issue #608 part 1): off it touches nothing; on, each lit lamp's bounce lights sit
## where its light lands and follow it (moved, put out); the room's fill goes amber and follows its
## lamps; a hole broken in a wall becomes an opening; a shot thickens the room's haze; off again
## puts back everything it changed. A daylight room (#829) has its windows' light run across it and
## a light off each sunlit patch; a building's own day fill is what DayCycle gives its probe. By day (#2176) a
## window's light comes back off the floor and the far wall, a window's own light has a size (soft shadows), and
## a boarded window or a shut door gives no light until it's opened again, told by the structure itself.


const SpecBuilding := preload("res://src/structures/spec_building.gd")

var was_real := false
var was_recheck := 0.0


func before_each() -> void:
	# Its own switch, under the real look (B4, #1638: on there by default; the painted look never has it).
	was_real = Settings.real_look
	Settings.real_look = true
	Settings.room_light = false
	RoomLight.active = false
	was_recheck = RoomLight.tune().open_recheck
	RoomLight.tune().open_recheck = 1.5  # (a round of looks short enough to wait for here)


func after_each() -> void:
	RoomLight.tune().open_recheck = was_recheck
	Settings.room_light = false
	Settings.real_look = was_real


func _room(lamp_at := Vector3(3.0, 1.9, 4.5), haze := 0.0) -> Array:
	var b := FalseFrontBuilding.new()
	b.structure_id = &"lit_store"
	b.furnished = false
	b.porch = false
	b.room_haze = haze
	add_child(b)
	var lamp := OilLamp.new()
	lamp.casts_shadows = false
	b.add_child(lamp)
	lamp.position = lamp_at
	var rl := RoomLight.new()
	add_child(rl)
	await physics_frames(2)
	return [b, lamp, rl]


func _settle(rl: RoomLight) -> void:
	# A refresh first (lamps are looked at every refresh_seconds), then till nothing's waiting.
	var least := int(ceil((RoomLight.tune().refresh_seconds + 0.05) * 60.0))
	for i in 400:
		await physics_frames(1)
		await process_frames(1)
		if not rl.busy() and i > least:
			break
	await physics_frames(1)


func _tidy(parts: Array) -> void:
	Settings.room_light = false
	await process_frames(2)
	for n: Node in parts:
		n.queue_free()


func test_off_it_changes_nothing() -> void:
	var parts: Array = await _room()
	var b: FalseFrontBuilding = parts[0]
	var probe := b.get_node(^"InteriorAmbient") as ReflectionProbe
	var colour := probe.ambient_color
	await process_frames(5)
	check(not RoomLight.active, "switched off")
	check(b.get_tree().get_nodes_in_group(&"room_light_bounce").is_empty(), "no bounce lights")
	check(b.get_tree().get_nodes_in_group(&"room_light_opening").is_empty(), "no opening lights")
	check(not probe.has_meta(&"room_light_scale"), "the fill left alone")
	check_eq(probe.ambient_color, colour, "its colour too")
	await _tidy(parts)


func test_on_by_default_under_the_real_look_and_never_under_the_painted() -> void:
	# B4 (#1638): Settings' own default is on; the painted look keeps its own light.
	var fresh: Node = load("res://src/autoload/settings.gd").new()
	check(bool(fresh.get(&"room_light")), "the setting's default: on")
	fresh.free()
	var parts: Array = await _room()
	Settings.room_light = true
	await process_frames(3)
	check(RoomLight.active, "on under the real look")
	Settings.real_look = false
	await process_frames(3)
	check(not RoomLight.active, "the painted look: off, whatever the switch")
	check(parts[0].get_tree().get_nodes_in_group(&"room_light_bounce").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).is_empty(), "its bounces gone")
	Settings.real_look = true
	await _tidy(parts)


func test_a_building_built_after_it_started_is_taken_on() -> void:
	# B4: a lab's building, a mission's, a region built later: found from the tree, its lamps bounce.
	var rl := RoomLight.new()
	add_child(rl)
	Settings.room_light = true
	await process_frames(3)
	check(RoomLight.active, "on before the building")
	var b := FalseFrontBuilding.new()
	b.structure_id = &"late_store"
	b.furnished = false
	b.porch = false
	add_child(b)
	var lamp := OilLamp.new()
	lamp.casts_shadows = false
	b.add_child(lamp)
	lamp.position = Vector3(3.0, 1.9, 4.5)
	await _settle(rl)
	check(rl._rooms.has(b), "the late building has its room")
	check(not rl.bounces_of(b).is_empty(), "its lamp bounces")
	await _tidy([b, rl])


func test_a_spec_building_that_names_no_bounce_fills_from_its_own_light() -> void:
	# B4: the jail's spec has `light` and no `light.bounce`: RoomLight.SPEC_BOUNCE, its probe a zone.
	var Lab: GDScript = load("res://experiments/building_lab/lab.gd")
	Lab.set(&"spec_path", "res://config/buildings/jail.json")
	var lab: Node3D = Lab.new()
	add_child(lab)
	Lab.set(&"spec_path", "")
	await physics_frames(3)
	var rl := RoomLight.new()
	add_child(rl)
	Settings.room_light = true
	await _settle(rl)
	var b: FalseFrontBuilding = lab.get(&"building")
	check(not (b.get(&"spec").light as Dictionary).has("bounce"), "the jail names no bounce")
	var r: RoomLight.Room = rl._rooms[b]
	check_eq(r.zones.size(), 1, "its house's probe a zone")
	check(r.pools.size() == 1, "its lamps bounce as before, one pool (rooms only where a spec asks)")
	var probe := b.get_node(^"InteriorAmbient") as ReflectionProbe
	var base := float(probe.get_meta(&"night_ambient"))
	check(float(probe.get_meta(&"room_fill_night", -1.0)) > base, "its lamps lit, more than its old constant: %.3f > %.3f" % [float(probe.get_meta(&"room_fill_night", -1.0)), base])
	# `"bounce": false`: its constants kept.
	(b.get(&"spec").light as Dictionary)["bounce"] = false
	var r2 := RoomLight.Room.new()
	r2.building = b
	rl._spec_pools(r2)
	check(r2.bounce.is_empty(), "bounce false: no fill of its own")
	(b.get(&"spec").light as Dictionary).erase("bounce")
	await _tidy([lab, rl])


func test_a_room_the_spec_names_has_a_fill_of_its_own() -> void:
	# (#2163) One fill a house: the doctor's dim rooms could not rise without paling his lit ones.
	var tops := {"ground": 0.95, "upper": 4.61}
	var house := AABB(Vector3(-0.02, 0.9, -0.02), Vector3(8.57, 9.0, 14.67))
	var rooms := [{"id": "a", "level": "ground", "rect": [0.1, 0.1, 8.43, 3.76]}, {"id": "b", "level": "ground", "rect": [0.1, 3.86, 4.0, 8.13]},
			{"id": "up", "level": "upper", "rect": [0.1, 0.1, 8.43, 14.53]}]
	var a := RoomLight.room_fill_box(rooms, ["a"], tops, house)
	check(is_equal_approx(a.position.x, house.position.x) and is_equal_approx(a.end.x, house.end.x) and is_equal_approx(a.position.z, house.position.z),
			"at an outside wall its side is the house's own")
	check_near(a.end.z, 3.81, 0.001, "at a partition, its middle")
	check(is_equal_approx(a.position.y, house.position.y), "from the house's floor")
	check(a.end.y < 4.61 and a.end.y > 4.61 - 0.01, "to just under the top of the boards over it: their underside in it, their top the loft's (%.3f)" % a.end.y)
	var bb := RoomLight.room_fill_box(rooms, ["b"], tops, house)
	check_near(bb.position.z, 3.81, 0.001, "the next room's side at the same partition's middle")
	check_near(bb.end.x, 4.05, 0.001, "and its own other partition's")
	var up := RoomLight.room_fill_box(rooms, ["up"], tops, house)
	check(up.position.y < 4.61 - RoomLight.ROOM_FILL_EDGE and up.position.y > 4.61 - 0.03, "a room upstairs from just under its own boards' top (%.3f)" % up.position.y)
	check(is_equal_approx(up.end.y, house.end.y), "to the house's top")
	check(RoomLight.room_fill_box(rooms, ["none"], tops, house).size.x <= 0.0, "a room the spec doesn't have: no box")
	var Lab: GDScript = load("res://experiments/building_lab/lab.gd")
	Lab.set(&"spec_path", "res://config/buildings/doctor.json")
	var lab: Node3D = Lab.new()
	add_child(lab)
	Lab.set(&"spec_path", "")
	await physics_frames(3)
	var rl := RoomLight.new()
	add_child(rl)
	Settings.room_light = true
	await _settle(rl)
	var b: FalseFrontBuilding = lab.get(&"building")
	var fills: Array = (b.get(&"spec").light as Dictionary).get("fills", [])
	check(not fills.is_empty(), "the doctor's names rooms with their own fill")
	var r: RoomLight.Room = rl._rooms[b]
	var hz: RoomLight.Zone = r.zones[0]
	var hp := b.get_node(^"InteriorAmbient") as ReflectionProbe
	var seen := 0
	for z: RoomLight.Zone in r.zones:
		print("  zone %s: windows' flux %.3f, lamps' %.3f, rho %.2f, area %.0f, enclosure %.2f; lamps %.3f windows %.3f night %.3f day %.3f (least %.3f, day floor %.3f)" % [
				z.probe.name, z.window_flux, z.lamp_flux, z.rho, z.area, z.enclosure, z.lamps, z.windows, z.night, z.day, z.night_least, z.day_floor])
		if not z.room:
			continue
		seen += 1
		check(z.probe.get_parent() == b and z.probe.is_in_group(&"interior_ambient"), "%s: a probe of the building's, in DayCycle's group" % z.probe.name)
		check(z.probe.size.x * z.probe.size.y * z.probe.size.z < 0.5 * hp.size.x * hp.size.y * hp.size.z, "%s: smaller than the house's (Godot gives the smaller one's fill)" % z.probe.name)
		check(z.window_flux > 0.0 and z.window_flux < hz.window_flux, "%s: its own windows' light, a part of the house's (%.2f of %.2f)" % [z.probe.name, z.window_flux, hz.window_flux])
		check(z.probe.has_meta(&"room_fill_day") and float(z.probe.get_meta(&"room_fill_day")) > 0.0, "%s: its fill written for DayCycle" % z.probe.name)
	check_eq(seen, fills.size(), "a zone each")
	# The house's own is as it was: every window and lamp still counts in it.
	var all := 0.0
	for o: Dictionary in r.openings:
		all += RoomLight.let_in(o)
	check(all > 0.0 and hz.window_flux > 0.0, "the house's zone still has every opening's light")
	await _tidy([lab, rl])


func test_a_lamps_bounce_lands_where_its_light_does_and_follows_it() -> void:
	var parts: Array = await _room()
	var b: FalseFrontBuilding = parts[0]
	var lamp: OilLamp = parts[1]
	var rl: RoomLight = parts[2]
	Settings.room_light = true
	await _settle(rl)
	var spots := rl.bounces_of(b)
	check(spots.size() >= 3, "floor, ceiling and wall (%d)" % spots.size())
	var floor_spot: SpotLight3D = null
	for s in spots:
		check(s.spot_angle < 90.0, "a bounce never lights the surface it comes off (%.0f)" % s.spot_angle)
		check(not s.shadow_enabled, "shadowless")
		check(s.light_energy > 0.0, "lit")
		var facing := -s.global_transform.basis.z
		if facing.y > 0.9:
			floor_spot = s
	check(floor_spot != null, "one off the floor, facing up")
	if floor_spot:
		check_near(floor_spot.global_position.x, lamp.light_position().x, 0.05, "under the lamp")
		check(floor_spot.global_position.y < b.floor_top + 0.3, "on the floor (%.2f)" % floor_spot.global_position.y)
		# Carried two metres along the room: the floor's bounce goes with it.
		lamp.position.x += 2.0
		await _settle(rl)
		var moved := false
		for s in rl.bounces_of(b):
			if (-s.global_transform.basis.z).y > 0.9 and absf(s.global_position.x - lamp.light_position().x) < 0.05:
				moved = true
		check(moved, "the floor's bounce followed the lamp")
	# Put out: no bounce left.
	lamp.set_lit(false)
	await _settle(rl)
	check(rl.bounces_of(b).is_empty(), "put out, its bounces go (%d)" % rl.bounces_of(b).size())
	# Lit again, then smashed: gone again.
	lamp.set_lit(true)
	await _settle(rl)
	check(not rl.bounces_of(b).is_empty(), "lit again, back")
	lamp.smash()  # (in the physics frame: its oil's ray)
	await _settle(rl)
	check(rl.bounces_of(b).is_empty(), "smashed, gone")
	await _tidy(parts)


func test_the_rooms_fill_goes_amber_follows_its_lamps_and_comes_back() -> void:
	var parts: Array = await _room()
	var b: FalseFrontBuilding = parts[0]
	var lamp: OilLamp = parts[1]
	var rl: RoomLight = parts[2]
	var probe := b.get_node(^"InteriorAmbient") as ReflectionProbe
	var colour := probe.ambient_color
	Settings.room_light = true
	await _settle(rl)
	var tn := RoomLight.tune()
	check_near(float(probe.get_meta(&"room_light_scale", -1.0)), tn.ambient_scale, 0.001, "the fill down to the dial with its lamp lit")
	check_eq(probe.ambient_color, tn.ambient_colour, "dark amber")
	lamp.set_lit(false)
	await _settle(rl)
	check_near(float(probe.get_meta(&"room_light_scale", -1.0)), 0.0, 0.001, "its only lamp out, no lamp fill")
	Settings.room_light = false
	await process_frames(3)
	check(not probe.has_meta(&"room_light_scale"), "off: the fill as it was")
	check_eq(probe.ambient_color, colour, "and its colour")
	check(b.get_tree().get_nodes_in_group(&"room_light_bounce").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).is_empty(), "no bounce lights left")
	await _tidy(parts)


func test_the_door_and_windows_and_a_hole_broken_in_a_wall_let_the_sky_in() -> void:
	var parts: Array = await _room()
	var b: FalseFrontBuilding = parts[0]
	var rl: RoomLight = parts[2]
	Settings.room_light = true
	await _settle(rl)
	var kinds := rl.openings_of(b).map(func(o: Dictionary) -> StringName: return o.kind)
	check_eq(kinds.count(&"door"), 1, "the door")
	check_eq(kinds.count(&"window"), 2 if b.front_windows else 0, "the front windows")
	# A floor board broken: no opening.
	var board: StructureMember = null
	for m in b.members_of_kind(&"floor_board"):
		board = m
		break
	if board:
		b.break_member(board)
	# Everything in a patch of the left wall broken: a hole.
	var patch := Rect2(3.6, 1.0, 1.4, 1.2)
	var broke: Array[StructureMember] = []
	for m in b.get_members():
		var found := RoomLight.wall_patch(b, m.transform * AABB(-m.size * 0.5, m.size))
		if found.get("wall", &"") == &"left" and (found.rect as Rect2).intersects(patch) and m.kind != &"sill":
			broke.append(m)
	check(broke.size() >= 2, "the wall's boards and studs there (%d)" % broke.size())
	var pushes: Array[Vector3] = []
	for m in broke:
		pushes.append(Vector3.LEFT * 4.0)  # blown out into the lot
	await physics_frames(1)
	b.break_members(broke, pushes)
	# Unblasted, the pieces stand where they broke: cleared, as a charge would throw them.
	await physics_frames(3)
	for n in b.get_tree().root.find_children("*", "RigidBody3D", true, false):
		if (n as Node3D).global_position.distance_to(b.to_global(Vector3(0.0, 1.6, 4.3))) < 2.5:
			n.queue_free()
	await _settle(rl)
	var holes := rl.openings_of(b).filter(func(o: Dictionary) -> bool: return o.kind == &"hole")
	check_eq(holes.size(), 1, "one hole, in the left wall")
	if holes.size() == 1:
		check_eq(holes[0].wall, &"left", "the left wall")
		check(float(holes[0].area) > 0.3, "about the patch's size (%.2f m2)" % float(holes[0].area))
		check((holes[0].spot as SpotLight3D).get_parent() == b, "its light in the building")
	await _tidy(parts)


func test_a_daylight_rooms_windows_light_across_it_and_its_sun_patch_lights_the_room() -> void:
	var clock := DayCycle.new()
	clock.config = load("res://config/day_cycle.tres")
	var sun := DirectionalLight3D.new()
	clock.sun = sun
	clock.add_child(sun)
	clock.world_environment = WorldEnvironment.new()
	clock.world_environment.environment = Environment.new()
	clock.add_child(clock.world_environment)
	add_child(clock)
	clock.set_process(false)
	clock.set_physics_process(false)
	clock.set_time(12.0)
	var b := FalseFrontBuilding.new()
	b.structure_id = &"day_store"
	b.furnished = false
	b.porch = false
	b.set_meta(&"room_window_gain", 3.0)  # a building with its own light (a spec's `light`)
	add_child(b)
	# The probe's own day fill: DayCycle's at full day.
	var probe := b.get_node(^"InteriorAmbient") as ReflectionProbe
	probe.set_meta(&"day_ambient", 0.12)
	clock.apply_visuals()
	check_near(probe.ambient_color_energy, 0.12, 0.001, "the building's own day fill")
	# The sun low in front, through the front windows and door (they face -z; in is +z).
	sun.global_transform = Transform3D(Basis.looking_at(Vector3(0.0, -0.55, 1.0).normalized(), Vector3.UP), Vector3(0, 30, -30))
	var rl := RoomLight.new()
	add_child(rl)
	await physics_frames(2)
	Settings.room_light = true
	await _settle(rl)
	for i in 4:
		await physics_frames(1)
		await process_frames(1)
	var front := rl.openings_of(b).filter(func(o: Dictionary) -> bool: return o.kind == &"window")
	check(front.size() == (2 if b.front_windows else 0), "the front windows")
	for o: Dictionary in front:
		var s := o.spot as SpotLight3D
		var aim := -s.global_basis.z
		check(rad_to_deg(aim.angle_to(Vector3(aim.x, 0.0, aim.z))) < 30.0, "a window's light runs across the room, not down the wall (%.0f deg)" % rad_to_deg(aim.angle_to(Vector3(aim.x, 0.0, aim.z))))
		check(s.spot_range >= b.depth - 0.5, "to the far wall and past it (%.1f m, %.1f deep)" % [s.spot_range, b.depth])
		check(s.spot_attenuation > 1.0, "falling off across the room")
		check(s.shadow_enabled, "casting shadows (a partition stops it)")
	var suns := b.find_children("SunPatch*", "SpotLight3D", false, false).filter(func(n: Node) -> bool: return (n as Node3D).visible)
	check(suns.size() >= 1, "a light off a sunlit patch (%d)" % suns.size())
	for n: Node in suns:
		var s := n as SpotLight3D
		var at := b.to_local(s.global_position)
		check(at.z > 0.3 and at.z < b.depth and at.x > 0.0 and at.x < b.width, "inside the room (%s)" % at)
		check(at.y < b.floor_top + 0.6, "off the floor (%.2f, floor %.2f)" % [at.y, b.floor_top])
		check((-s.global_basis.z).y > 0.8, "facing up into the room")
		check(s.light_energy > 0.0, "lit by the sun")
	# The sun gone: the patches' lights out.
	sun.visible = false
	await process_frames(2)
	check(b.find_children("SunPatch*", "SpotLight3D", false, false).all(func(n: Node) -> bool: return not (n as Node3D).visible),
			"no sun, no patch light")
	await _tidy([b, rl, clock])


## A daylight room at noon, the sun low in at the front (the windows and the door face -z): [b, rl, clock].
func _day_room(id: StringName) -> Array:
	var clock := DayCycle.new()
	clock.config = load("res://config/day_cycle.tres")
	var sun := DirectionalLight3D.new()
	clock.sun = sun
	clock.add_child(sun)
	clock.world_environment = WorldEnvironment.new()
	clock.world_environment.environment = Environment.new()
	clock.add_child(clock.world_environment)
	add_child(clock)
	clock.set_process(false)
	clock.set_physics_process(false)
	clock.set_time(12.0)
	var b := FalseFrontBuilding.new()
	b.structure_id = id
	b.furnished = false
	b.porch = false
	b.set_meta(&"room_window_gain", 3.0)
	add_child(b)
	clock.apply_visuals()
	sun.global_transform = Transform3D(Basis.looking_at(Vector3(0.0, -0.55, 1.0).normalized(), Vector3.UP), Vector3(0, 30, -30))
	var rl := RoomLight.new()
	add_child(rl)
	await physics_frames(2)
	Settings.room_light = true
	await _settle(rl)
	for i in 4:
		await physics_frames(1)
		await process_frames(1)
	return [b, rl, clock]


## Every opening of a room in view looked at again (one every open_recheck seconds over their count), and its
## light eased there.
func _look_again(rl: RoomLight) -> void:
	var tn := RoomLight.tune()
	for i in int(ceil((tn.open_recheck + tn.open_ease) * 60.0)) + 12:
		await physics_frames(1)
		await process_frames(1)
	await _settle(rl)


static func _shown(b: Node, what: String) -> Array:
	return b.find_children(what, "SpotLight3D", false, false).filter(func(n: Node) -> bool:
		return (n as Node3D).visible and not n.is_queued_for_deletion())


## (#2176, fault 1) By day a window's light alone left everything facing away from it black. Its light comes back
## now off the floor it falls on and off the far wall: soft shadowless lights facing back into the room, lit by
## the day's sky through that window and out with it at night.
func test_by_day_a_windows_light_comes_back_off_the_floor_and_the_far_wall() -> void:
	var parts: Array = await _day_room(&"bounce_store")
	var b: FalseFrontBuilding = parts[0]
	var rl: RoomLight = parts[1]
	var clock: DayCycle = parts[2]
	var tn := RoomLight.tune()
	var day := _shown(b, "DayBounce*")
	check(day.size() >= 2, "the windows' light comes back (%d lights)" % day.size())
	check(day.size() <= tn.day_bounces_max, "within their count")
	var up := 0
	var back := 0
	for n: Node in day:
		var s := n as SpotLight3D
		var at := b.to_local(s.global_position)
		var facing := b.global_basis.inverse() * -s.global_basis.z
		check(at.z > 0.2 and at.z < b.depth and at.x > 0.0 and at.x < b.width, "inside the room (%s)" % at)
		check(not s.shadow_enabled and s.light_specular == 0.0, "soft: no shadow, no highlight of its own")
		check(s.light_energy > 0.0, "lit by the day's sky")
		check(s.spot_range <= tn.day_bounce_reach_max + 0.001, "reaching no further than asked (%.1f m)" % s.spot_range)
		if facing.y > 0.8:
			up += 1
		if facing.z < -0.8:
			back += 1
			check(at.z > b.depth * 0.6, "off the far wall (%.1f of %.1f m deep)" % [at.z, b.depth])
	check(up >= 1, "off the floor, facing up (%d)" % up)
	check(back >= 1, "off the far wall, facing back at the windows: the shaded sides lit (%d)" % back)
	# A window's own light has a size by day: its shadows' edges spread with how far they fall.
	for o: Dictionary in rl.openings_of(b):
		if o.kind == &"window":
			check((o.spot as SpotLight3D).light_size > 0.1, "a day window is a wide source (%.2f m)" % (o.spot as SpotLight3D).light_size)
	check(RealLook.soft_shadows >= RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, "and the real look asks for soft-edged shadows")
	# Night: the day's bounce out with the day.
	clock.set_time(23.0)
	clock.apply_visuals()
	await _settle(rl)
	check(_shown(b, "DayBounce*").is_empty(), "no day, no day bounce")
	await _tidy([b, rl, clock])


## (#2176, critic round 1) What stands in a window isn't the room's far wall (the undertaker's coffins on show,
## 0.6 m inside the glass: its big window reached 3 m of a 6.6 m room and its bounce sat on a coffin's back, so
## nothing came back off the far wall and the coffins' shaded sides were black). A few rays across the window find
## the wall.
func test_a_thing_standing_in_the_window_isnt_the_rooms_far_wall() -> void:
	var parts: Array = await _day_room(&"show_window_store")
	var b: FalseFrontBuilding = parts[0]
	var rl: RoomLight = parts[1]
	var windows := rl.openings_of(b).filter(func(o: Dictionary) -> bool: return o.kind == &"window" and o.has("reach"))
	check(not windows.is_empty(), "a window with its reach")
	if windows.is_empty():
		await _tidy(parts)
		return
	var o: Dictionary = windows[0]
	var s := o.spot as SpotLight3D
	var level := -s.global_basis.z
	level.y = 0.0
	level = level.normalized()
	await physics_frames(1)  # (queries: inside the physics frame)
	var space := World.space(b)
	var clear: Dictionary = rl._far_wall(space, o, s.global_position, level)
	check(not (clear.hit as Dictionary).is_empty() and float(clear.depth) > 2.0, "the far wall across the room (%.2f m)" % float(clear.depth))
	# A coffin stood on end in the middle of the window, half a metre in.
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(minf(0.4, (o.rect as Rect2).size.x * 0.4), 2.0, 0.1)
	body.add_child(shape)
	add_child(body)
	body.global_transform = Transform3D(Basis.looking_at(level, Vector3.UP), s.global_position + level * 0.6)
	await physics_frames(2)
	var middle := RoomLight._ray(space, s.global_position, level, 14.0, [])
	check(not middle.is_empty() and s.global_position.distance_to(middle.position) < 0.7, "its middle ray stops at the coffin")
	var past: Dictionary = rl._far_wall(space, o, s.global_position, level)
	check_near(float(past.depth), float(clear.depth), 0.2, "the far wall still found, past it (%.2f m)" % float(past.depth))
	check((past.from as Vector3).distance_to(s.global_position) > 0.1, "by a ray beside it")
	check((past.hit as Dictionary).get("collider") != body, "not the coffin's back")
	body.queue_free()
	await _tidy(parts)


## (#2163, the barber's blind critic: "spot lamps, which 1882 did not have") A window can't light its own wall. Its
## spot stands a hand in front of the wall, so whatever of its cone pointed back past straight down fell on the lower
## sash, the door and the boards from centimetres off, in the cone's shape. The cone is narrowed as the spot tilts.
func test_by_day_a_windows_cone_never_points_back_at_its_own_wall() -> void:
	var tn := RoomLight.tune()
	check_near(RoomLight.day_spread(5.0), tn.day_window_spread, 0.01, "a level spot keeps the whole cone")
	check_near(RoomLight.day_spread(45.0), 45.0 + tn.day_window_back, 0.01, "tilted 45 it has what is left to straight down, and day_window_back")
	check(RoomLight.day_spread(tn.day_window_tilt_max) >= 20.0, "at its steepest still a wide cone")
	var parts: Array = await _day_room(&"day_cone")
	var b: FalseFrontBuilding = parts[0]
	var rl: RoomLight = parts[1]
	var seen := 0
	for o: Dictionary in rl.openings_of(b):
		var s := o.spot as SpotLight3D
		if o.kind == &"hole" or not s.visible:
			continue
		seen += 1
		var aim := -s.global_basis.z
		var tilt := rad_to_deg(asin(clampf(-aim.y, -1.0, 1.0)))
		check(o.get("shaped", false), "shaped across its room (%s)" % o.kind)
		check(tilt + s.spot_angle <= 90.0 + tn.day_window_back + 0.5,
				"tilted %.0f with a cone of %.0f: no more than %.0f past straight down (%s)" % [tilt, s.spot_angle, tn.day_window_back, o.kind])
		check(s.spot_angle <= tn.day_window_spread + 0.01, "and never wider than day_window_spread")
	check(seen >= 2, "the room's windows were looked at (%d)" % seen)
	await _tidy(parts)


## (#2163, the church's blind critic: a side window's light started on the end wall with a curved edge, "a
## spotlight's edge, which a window does not have") A window's cone is as wide as its wall allows whatever it is
## aimed at: the cone itself leans no more than day_window_axis_max, so it is never squeezed, and only the bounce
## off the floor follows the aim.
func test_by_day_a_windows_cone_is_never_squeezed_and_its_bounce_keeps_its_aim() -> void:
	var tn := RoomLight.tune()
	check_near(RoomLight.day_axis(31.0), tn.day_window_axis_max, 0.01, "aimed 31 down (the church's lancets), the cone leans day_window_axis_max")
	check_near(RoomLight.day_axis(4.0), 4.0, 0.01, "aimed flatter than that, it leans as it is aimed")
	check_near(RoomLight.day_spread(RoomLight.day_axis(tn.day_window_tilt_max)), tn.day_window_spread, 0.01,
			"at its steepest aim the cone is still the whole day_window_spread")
	check(tn.day_window_axis_max + tn.day_window_spread <= 90.0 + tn.day_window_back + 0.01, "the dials agree: that lean needs no squeeze")
	check_near(RoomLight.day_steep(tn.day_window_axis_max), 1.0, 0.001, "aimed no steeper than its cone leans, it gives all its light")
	check(RoomLight.day_steep(31.0) > 0.6 and RoomLight.day_steep(31.0) < 0.8, "aimed 31 down it gives what it gave squeezed (%.2f of it)" % RoomLight.day_steep(31.0))
	# (The test room's windows are aimed 12 to 15 down: a cap of 6 for it, so the two differ.)
	var cap := tn.day_window_axis_max
	tn.day_window_axis_max = 6.0
	var parts: Array = await _day_room(&"day_cone_axis")
	var b: FalseFrontBuilding = parts[0]
	var rl: RoomLight = parts[1]
	var seen := 0
	var steep := 0
	for o: Dictionary in rl.openings_of(b):
		var s := o.spot as SpotLight3D
		if o.kind == &"hole" or not s.visible or not o.has("tilt"):
			continue
		seen += 1
		var axis := -s.global_basis.z
		var lean := rad_to_deg(asin(clampf(-axis.y, -1.0, 1.0)))
		var tilt: float = o.tilt
		check(lean <= tn.day_window_axis_max + 0.1, "its cone leans %.1f, no more than day_window_axis_max (%s)" % [lean, o.kind])
		check_near(s.spot_angle, tn.day_window_spread, 0.01, "and is the whole spread (%s)" % o.kind)
		check(tilt >= tn.day_window_tilt_min - 0.01, "its aim keeps its tilt (%.0f)" % tilt)
		if tilt < tn.day_window_axis_max + 2.0 or o.kind != &"window":
			continue  # (a door's floor ray starts from its open part, well off its spot's line)
		steep += 1
		var level := Vector3(axis.x, 0.0, axis.z).normalized()
		var aim := level * cos(deg_to_rad(tilt)) + Vector3.DOWN * sin(deg_to_rad(tilt))
		var found := false
		var why := ""
		for h: Dictionary in o.get("bounce", []):
			# (Cast from the clear part of the window, so a little off the spot's own line.)
			var to: Vector3 = (h.pos as Vector3) - s.global_position
			why += " [%.0f off its aim, %.0f off its axis, normal y %.1f]" % [rad_to_deg(aim.angle_to(to)), rad_to_deg(axis.angle_to(to)), (h.normal as Vector3).y]
			if (h.normal as Vector3).y > 0.7 and aim.angle_to(to) < axis.angle_to(to) and rad_to_deg(aim.angle_to(to)) < 10.0:
				found = true
		check(found, "aimed %.0f down, its bounce is on the floor where it is aimed, not where the cone points (%s:%s)" % [tilt, o.kind, why])
	check(seen >= 2, "the room's windows were looked at (%d)" % seen)
	check(steep >= 1, "one at least is aimed steeper than its cone leans (%d)" % steep)
	tn.day_window_axis_max = cap
	await _tidy(parts)


## (#2163) An opening that is part shut gives its light where it is open: a door boarded up to its top quarter (a
## shut door under a transom) has its light up there, not at the middle of the boards, which it lit from a hand away.
func test_a_part_shut_openings_light_stands_where_it_is_open() -> void:
	var parts: Array = await _day_room(&"day_part")
	var b: FalseFrontBuilding = parts[0]
	var rl: RoomLight = parts[1]
	var doors := rl.openings_of(b).filter(func(o: Dictionary) -> bool: return o.kind == &"door")
	check(doors.size() >= 1, "the front door")
	if doors.is_empty():
		await _tidy(parts)
		return
	var o: Dictionary = doors[0]
	var w: Dictionary = o.frame
	var r: Rect2 = o.rect
	var s := o.spot as SpotLight3D
	var tn := RoomLight.tune()
	check(not o.has("open_part"), "open as built: no part of it named")
	var was := b.to_local(s.global_position).y
	check_near(was, r.position.y + r.size.y * tn.day_window_height, 0.02, "its light at day_window_height of the doorway")
	# Boards across all but its top quarter, outside.
	var low := Rect2(r.position, Vector2(r.size.x, r.size.y * 0.75))
	var mid: Vector3 = (w.origin as Vector3) + (w.along as Vector3) * low.get_center().x + Vector3.UP * low.get_center().y
	b.add_member("test/part_boards", &"trim", b.get_members()[0].wood,
			Vector3(low.size.x + 0.3, low.size.y, 0.025), mid - (w.inward as Vector3) * 0.08, Basis.looking_at(w.inward, Vector3.UP))
	await _look_again(rl)
	check(o.has("open_part"), "boarded to its top quarter: the open part is named")
	if o.has("open_part"):
		var part: Rect2 = o.open_part
		check(part.position.y >= r.position.y + r.size.y * 0.7 and part.end.y <= r.end.y + 0.01, "and is the top quarter (%.2f to %.2f)" % [part.position.y, part.end.y])
	var now := b.to_local(s.global_position).y
	check(now > r.position.y + r.size.y * 0.75, "its light stands in the open quarter (%.2f m up, was %.2f)" % [now, was])
	check(s.visible and RoomLight.let_in(o) > 0.0, "and still gives what gets through")
	await _tidy(parts)


## (#2176, fault 3) A window boarded over gives no light: no sky through it, no sun patch behind the boards, less
## bounce in the room; the boards taken off give it back. Told by the structure: rays through the opening.
func test_a_boarded_window_gives_no_light_and_a_board_off_gives_it_back() -> void:
	var parts: Array = await _day_room(&"boarded_store")
	var b: FalseFrontBuilding = parts[0]
	var rl: RoomLight = parts[1]
	var windows := rl.openings_of(b).filter(func(o: Dictionary) -> bool: return o.kind == &"window")
	check(windows.size() >= 1, "the front windows")
	if windows.is_empty():
		await _tidy(parts)
		return
	for o: Dictionary in windows:
		check_near(RoomLight.let_in(o), (o.rect as Rect2).get_area(), 0.3, "a glazed window stands open to the light")
		check((o.spot as SpotLight3D).visible and (o.spot as SpotLight3D).light_energy > 0.0, "and is lit")
	check(_shown(b, "SunPatch*").size() >= 1, "the sun's patch on the floor")
	var lit_open := 0.0
	for n: Node in _shown(b, "DayBounce*"):
		lit_open += (n as SpotLight3D).light_energy
	# Boards nailed across each window, outside, edge to edge; the door too (it stands open as built).
	var wood: StringName = b.get_members()[0].wood
	var boards: Array[StructureMember] = []
	for o: Dictionary in rl.openings_of(b):
		var w: Dictionary = o.frame
		var r: Rect2 = o.rect
		var mid: Vector3 = (w.origin as Vector3) + (w.along as Vector3) * r.get_center().x + Vector3.UP * r.get_center().y
		boards.append(b.add_member("test/boards%d" % boards.size(), &"trim", wood,
				Vector3(r.size.x + 0.3, r.size.y + 0.3, 0.025), mid - (w.inward as Vector3) * 0.08, Basis.looking_at(w.inward, Vector3.UP)))
	await _look_again(rl)
	for o: Dictionary in rl.openings_of(b):
		check_eq(RoomLight.let_in(o), 0.0, "boarded over (%s): it lets nothing in" % o.kind)
		check(not (o.spot as SpotLight3D).visible, "its sky light out")
	check(_shown(b, "SunPatch*").is_empty(), "no sun patch behind the boards")
	check(_shown(b, "DayBounce*").is_empty(), "nothing to come back off the floor")
	# One window's boards taken off: its light back within the look's turn, the others' still out.
	var first: Dictionary = windows[0]
	var at := rl.openings_of(b).find(first)
	boards[at].position += Vector3.UP * 40.0  # (pulled down and carried off)
	await _look_again(rl)
	check(RoomLight.let_in(first) > 0.5 * (first.rect as Rect2).get_area(), "the boards off: it lets the day in again (%.2f m2)" % RoomLight.let_in(first))
	check((first.spot as SpotLight3D).visible and (first.spot as SpotLight3D).light_energy > 0.0, "and is lit again")
	check(_shown(b, "SunPatch*").size() == 1, "its sun patch back, and only its (%d)" % _shown(b, "SunPatch*").size())
	var lit_one := 0.0
	for n: Node in _shown(b, "DayBounce*"):
		lit_one += (n as SpotLight3D).light_energy
	check(lit_one > 0.0 and lit_one < lit_open, "one window's bounce, less than them all (%.2f of %.2f)" % [lit_one, lit_open])
	for i in windows.size():
		if i > 0:
			check_eq(RoomLight.let_in(windows[i]), 0.0, "the other still boarded")
	await _tidy(parts)


## (#2176, fault 3) A shut door is wall: no sky through it. Opened, its light follows the leaf as it swings (it's
## looked at every tick it moves, with no wait for its turn), and shut again it's out.
func test_a_shut_door_lets_no_sky_in_and_its_light_follows_the_leaf() -> void:
	var clock := DayCycle.new()
	clock.config = load("res://config/day_cycle.tres")
	var sun := DirectionalLight3D.new()
	clock.sun = sun
	clock.add_child(sun)
	add_child(clock)
	clock.set_process(false)
	clock.set_physics_process(false)
	clock.set_time(12.0)
	var b := SpecBuilding.new()
	b.load_spec("res://config/buildings/doctor.json")
	b.spec_path = "res://config/buildings/doctor.json"
	b.structure_id = &"door_doctor"
	b.doors_on = true  # (its ways in shut, as the town stands them)
	add_child(b)
	var doors := Doors.new()
	add_child(doors)
	doors.add_buildings({"doctor": b})
	var rl := RoomLight.new()
	add_child(rl)
	await physics_frames(3)
	Settings.room_light = true
	await _settle(rl)
	# The street door (the outside leaf nearest the front) and its opening.
	var leaf: DoorLeaf = null
	for d in doors.leaves:
		if d.outside and d.walled and (leaf == null or d.middle().z < leaf.middle().z):
			leaf = d
	var o := {}
	if leaf:
		var at := leaf.hinge + leaf.shut_dir * leaf.width * 0.5
		at.y = leaf.y0 + leaf.height * 0.5
		for c: Dictionary in rl.openings_of(b):
			var w: Dictionary = c.frame
			var mid: Vector3 = (w.origin as Vector3) + (w.along as Vector3) * (c.rect as Rect2).get_center().x + Vector3.UP * (c.rect as Rect2).get_center().y
			if c.kind == &"door" and mid.distance_to(at) < RoomLight.DOOR_NEAR:
				o = c
	check(leaf != null and not o.is_empty(), "the street door and its opening")
	if leaf == null or o.is_empty():
		await _tidy([b, rl, clock, doors])
		return
	var s := o.spot as SpotLight3D
	var area := (o.rect as Rect2).get_area()
	check(leaf.is_shut(), "the door stands shut")
	var shut_lets := RoomLight.let_in(o)
	check(shut_lets < 0.5 * area, "shut, it lets in its own glass's share at most (%.2f of %.2f m2)" % [shut_lets, area])
	var shut_e := s.light_energy if s.visible else 0.0
	# Opened: looked at as it swings, its light there the tick it stops.
	leaf.lock = &"none"
	doors.swing(leaf, leaf.open_to)
	var part := -1.0
	for i in 300:
		await physics_frames(1)
		if leaf.deg > leaf.open_to * 0.35 and leaf.deg < leaf.open_to * 0.85:
			part = maxf(part, RoomLight.let_in(o))  # (looked at every few ticks while it swings)
		if doors.moving().is_empty():
			break
	await physics_frames(2)
	await process_frames(2)
	check(part > shut_lets, "partway, more of its light already (%.2f m2, shut %.2f)" % [part, shut_lets])
	check(RoomLight.let_in(o) > 0.6 * area, "open, it lets the day in (%.2f of %.2f m2)" % [RoomLight.let_in(o), area])
	check(s.visible and s.light_energy > shut_e, "and its light is up, as the leaf stopped (%.2f from %.2f)" % [s.light_energy, shut_e])
	# Shut again: out again.
	doors.swing(leaf, 0.0)
	for i in 300:
		await physics_frames(1)
		if doors.moving().is_empty():
			break
	await physics_frames(2)
	await process_frames(2)
	check_near(RoomLight.let_in(o), shut_lets, 0.05, "shut again, as it was")
	await _tidy([b, rl, clock, doors])


## (#1801) By night a daylight room's windows turn down onto the floor under their heads when
## opening_night_tilt asks (a cool pool by each, not the day's level wash), and with no moon the night
## sky's own glow (opening_night_sky) still comes in; both off by default.
func test_a_daylight_rooms_windows_pool_the_moon_by_them_at_night() -> void:
	var tn := RoomLight.tune()
	var was := [tn.opening_night_tilt, tn.opening_night_sky, tn.opening_night_gain]
	tn.opening_night_tilt = 50.0
	tn.opening_night_sky = 0.0
	tn.opening_night_gain = 1.0
	var clock := DayCycle.new()
	clock.config = (load("res://config/day_cycle.tres") as DayCycleConfig).duplicate()
	clock.config.moon_window_energy = 5.0
	clock.config.moon_max_energy = 1.0
	var sun := DirectionalLight3D.new()
	var moon := DirectionalLight3D.new()
	clock.sun = sun
	clock.moon = moon
	clock.add_child(sun)
	clock.add_child(moon)
	add_child(clock)
	clock.set_process(false)
	clock.set_physics_process(false)
	clock.set_time(23.0)
	moon.light_energy = 0.5
	moon.visible = true
	var b := FalseFrontBuilding.new()
	b.structure_id = &"night_store"
	b.furnished = false
	b.porch = false
	b.set_meta(&"room_window_gain", 3.0)
	add_child(b)
	var rl := RoomLight.new()
	add_child(rl)
	await physics_frames(2)
	Settings.room_light = true
	await _settle(rl)
	var front := rl.openings_of(b).filter(func(o: Dictionary) -> bool: return o.kind == &"window")
	for o: Dictionary in front:
		var s := o.spot as SpotLight3D
		var aim := -s.global_basis.z
		var down := rad_to_deg(aim.angle_to(Vector3(aim.x, 0.0, aim.z)))
		check(down > 40.0, "the moon's window light turned down onto the floor (%.0f deg)" % down)
		check(s.visible and s.light_energy > 0.0, "and lit by the moon")
	# No moon: dark, unless the night sky's own glow is asked for.
	moon.visible = false
	await _settle(rl)
	check(front.all(func(o: Dictionary) -> bool: return not (o.spot as SpotLight3D).visible), "no moon, no sky glow asked: out")
	tn.opening_night_sky = 0.1
	rl.redo()
	await _settle(rl)
	check(front.all(func(o: Dictionary) -> bool: return (o.spot as SpotLight3D).visible), "the moonless sky's glow comes in")
	tn.opening_night_tilt = was[0]
	tn.opening_night_sky = was[1]
	tn.opening_night_gain = was[2]
	await _tidy([b, rl, clock])


func test_a_shot_inside_thickens_the_rooms_haze_and_it_clears() -> void:
	var parts: Array = await _room(Vector3(3.0, 1.9, 4.5), 0.02)
	var b: FalseFrontBuilding = parts[0]
	var rl: RoomLight = parts[2]
	var haze := b.get_node_or_null(^"RoomHaze") as FogVolume
	Settings.room_light = true
	await _settle(rl)
	var inside := b.to_global(Vector3(3.0, 1.4, 4.0))
	Events.shot_fired.emit(inside, Vector3.FORWARD, null)
	Events.shot_fired.emit(b.to_global(Vector3(3.0, 1.4, -6.0)), Vector3.FORWARD, null)  # out on the street
	check_near(rl.haze_extra_of(b), RoomLight.tune().haze_per_shot, 0.0001, "one shot's haze (the street's not)")
	if haze:
		await process_frames(2)
		check((haze.material as FogMaterial).density > 0.02, "the room's fog thicker")
		Settings.room_light = false
		await process_frames(2)
		check_near((haze.material as FogMaterial).density, 0.02, 0.0001, "off: as it was")
	await _tidy(parts)


func test_the_pure_parts() -> void:
	check(RoomLight.omni_falloff(1.0, 4.0, 1.0) > RoomLight.omni_falloff(2.0, 4.0, 1.0), "falls off")
	check_near(RoomLight.omni_falloff(4.0, 4.0, 1.0), 0.0, 0.0001, "nothing at its range")
	# (#2176) what a cone holds, as its light is spread in it: a cosine out to the wall's own plane holds half of an
	# evenly lit half sphere; and a daylight window's cone holds what the buildings' `window_day` were set through.
	check_near(RoomLight.lobe(90.0, 1.0), 0.5, 0.0001, "a cosine lobe")
	check_near(RoomLight.lobe(62.0, 1.5), RoomLight.DAY_LOBE, 0.001, "the cone the windows were set through")
	check(RoomLight.lobe(78.0, 1.0) > RoomLight.lobe(62.0, 1.5), "a wider cone holds more")
	check_near(RoomLight.spot_cone(60.0, 90.0, 1.0), 0.5, 0.0001, "an edge of 1 is Lambert's cosine")
	var b := FalseFrontBuilding.new()
	b.width = 6.0
	b.depth = 9.0
	check_eq(RoomLight.wall_patch(b, AABB(Vector3(1, 1, -0.02), Vector3(0.3, 2, 0.02))).get("wall"), &"front", "a front board")
	check_eq(RoomLight.wall_patch(b, AABB(Vector3(5.95, 1, 3), Vector3(0.02, 2, 0.3))).get("wall"), &"right", "a right-hand board")
	check(RoomLight.wall_patch(b, AABB(Vector3(1, 0.3, 2), Vector3(0.15, 0.03, 4))).is_empty(), "a floor board is in no wall")
	b.free()
	# What an opening lets in (#2176): all of it standing open, less as it's covered, nothing once it's shut.
	var tn := RoomLight.tune()
	var o := {"rect": Rect2(0, 0, 1, 2)}
	check_near(RoomLight.let_in(o), 2.0, 0.0001, "an opening not yet looked at stands open")
	o["open_now"] = tn.open_full
	check_near(RoomLight.let_in(o), 2.0, 0.0001, "its sash bars cost it nothing")
	o["open_now"] = tn.open_full * 0.5
	check_near(RoomLight.let_in(o), 1.0, 0.0001, "half covered, half the light")
	o["open_now"] = tn.open_least * 0.5
	check_eq(RoomLight.let_in(o), 0.0, "shut: wall again")
	o["open_now"] = 1.0
	o["area"] = 0.5
	check_near(RoomLight.let_in(o), 0.5, 0.0001, "its own area (drapes drawn)")
	# A spot's cone as the engine draws it: whole on its axis, nothing at its rim.
	check_near(RoomLight.spot_cone(0.0, 60.0, 1.0), 1.0, 0.001, "whole on its axis")
	check_near(RoomLight.spot_cone(60.0, 60.0, 1.0), 0.0, 0.001, "nothing at its rim")
	check(RoomLight.spot_cone(20.0, 60.0, 1.0) > RoomLight.spot_cone(40.0, 60.0, 1.0), "falling to the rim")


func test_a_spec_rooms_bounce_stops_at_its_partitions_and_takes_its_surfaces_albedo() -> void:
	# B1 (#1574): a partition at x 3 (out +x) in front of a spot 1 m off it.
	var walls := [[0, 3.0, 1.0]]
	check_eq(RoomLight.clipped_reach(Vector3(2, 0, 0), Vector3(-1, 0, 0), 78.0, walls), INF, "facing away, nothing to stop it")
	check_near(RoomLight.clipped_reach(Vector3(2, 0, 0), Vector3(1, 0, 0), 78.0, walls), 1.0, 0.001, "facing it, it stops at it")
	check_near(RoomLight.clipped_reach(Vector3(2, 0, 0), Vector3(0, 1, 0), 78.0, walls), 1.0 / cos(deg_to_rad(12.0)), 0.001, "along it, its cone's edge stops")
	var pool := RoomLight.Pool.new()
	pool.box = AABB(Vector3(0, 0, 0), Vector3(3, 2.5, 4))
	pool.walls = walls
	check_near(RoomLight.nudged(Vector3(2.9, 0.1, 1), Vector3.UP, pool).x, 3.0 - RoomLight.NUDGE, 0.001, "a floor's bounce by it moved into the room")
	check_near(RoomLight.nudged(Vector3(2.9, 1.0, 1), Vector3(-1, 0, 0), pool).x, 2.9, 0.001, "a bounce off the partition itself stays")
	# The albedo a surface is drawn in: a plain material's colour, the rubble's stone by its tint.
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.5, 0.5, 0.5)
	check_near((RoomLight.material_albedo(sm) as Color).r, Color(0.5, 0.5, 0.5).srgb_to_linear().r, 0.001, "a plain material's")
	var rubble := ShaderMaterial.new()
	rubble.shader = load("res://src/render/rubble_stone.gdshader")
	rubble.set_shader_parameter(&"wall_mean", Vector3(0.3, 0.25, 0.2))
	rubble.set_shader_parameter(&"wall_tint", Color(1, 1, 1))
	var c: Color = RoomLight.material_albedo(rubble)
	check_near(c.g, 0.25, 0.001, "the rubble's stone at its scan's mean")


func test_a_building_and_its_lamps_freed_under_it_are_dropped_quietly() -> void:
	var parts: Array = await _room()
	var b: FalseFrontBuilding = parts[0]
	var rl: RoomLight = parts[2]
	Settings.room_light = true
	await _settle(rl)
	check(not rl.bounces_of(b).is_empty(), "lit")
	var rooms := rl._rooms.size()
	b.free()  # a staged scene rebuilt (the screenshots' shot_match): its lamps go with it
	await _settle(rl)
	check_eq(rl._rooms.size(), rooms - 1, "the room dropped (and no script error on the way)")
	await _tidy([rl])


# --- a spec building's rooms (#1574, docs/briefs/bounce-light.md B1): the undertaker's ---------------

## The undertaker's built (its spec's `light.bounce`) with RoomLight on and settled: [lab, building, rl].
func _undertaker() -> Array:
	var Lab: GDScript = load("res://experiments/building_lab/lab.gd")
	Lab.set(&"spec_path", "res://config/buildings/undertaker.json")
	var lab: Node3D = Lab.new()
	add_child(lab)
	Lab.set(&"spec_path", "")
	await physics_frames(3)
	var rl := RoomLight.new()
	add_child(rl)
	Settings.room_light = true
	await _settle(rl)
	return [lab, lab.get(&"building"), rl]


func test_a_cellar_lamp_bounces_in_its_own_room() -> void:
	var parts: Array = await _undertaker()
	var b: FalseFrontBuilding = parts[1]
	var rl: RoomLight = parts[2]
	var inv := b.global_transform.affine_inverse()
	var pools: Dictionary = (rl._rooms[b] as RoomLight.Room).pools
	var lamps := 0
	for l: RoomLight.Lamp in rl._lamps.values():
		var at := inv * l.pos
		if at.y > 1.0:
			check(l.pool == &"" and l.hits.size() <= 3, "an upstairs lamp as before (%s, %d rays)" % [l.pool, l.hits.size()])
		if at.y < 1.0 and l.shines:
			lamps += 1
			check(l.pool == &"cellar", "a cellar lamp in the cellar's room (%s at %s)" % [l.pool, at])
			# (7 of its 10: in plan B's one open room a ray along its length may run past the lamp's reach)
			check(l.hits.size() >= 7, "its ring of rays lands (%d)" % l.hits.size())
	check(lamps >= 3, "the cellar's three lamps found (%d)" % lamps)
	check(not pools.has(&"showroom"), "upstairs the building's own pool, as before (the spec's levels: the cellar)")
	# (#1857, Sean's plan B: the cellar one open room)
	check(not rl.bounces_in(b, &"cellar").is_empty(), "the cellar has its own bounces")
	for s in rl.bounces_in(b, &"cellar"):
		check(s.light_energy > 0.0 and not s.shadow_enabled, "%s: lit, shadowless" % s.name)
	check(rl.bounces_in(b, &"cellar").size() >= 5, "the cellar lit round, not only by the wall behind its lamps (%d)" % rl.bounces_in(b, &"cellar").size())
	await _tidy([parts[0], rl])


func test_a_rooms_bounces_light_none_of_the_next() -> void:
	var parts: Array = await _undertaker()
	var b: FalseFrontBuilding = parts[1]
	var rl: RoomLight = parts[2]
	var inv := b.global_transform.affine_inverse()
	var pools: Dictionary = (rl._rooms[b] as RoomLight.Room).pools
	# The cellar one room since #1857 (Sean's plan B): no partition to stop at, so each of its bounces
	# sits in its room. (Shadowless, a wall's bounce cone still reaches up through the floor over it, as in the
	# old plan's rooms: noted for the dressing step's light pass, docs/lanes/art.md.)
	var cel: AABB = (pools[&"cellar"] as RoomLight.Pool).box
	var leaks := 0
	for s in rl.bounces_in(b, &"cellar"):
		if not cel.grow(0.3).has_point(inv * s.global_position):
			leaks += 1
	check_eq(leaks, 0, "every cellar bounce in the cellar")
	await _tidy([parts[0], rl])


# --- each room's fill from its own light (#1611, docs/briefs/bounce-light.md B2) --------------------------

## The cellar's zone (its CellarAmbient) and its lamps, with only `lit` of them burning: its fill by night.
func _cellar_fill(rl: RoomLight, b: FalseFrontBuilding, lit: int) -> float:
	var inv := b.global_transform.affine_inverse()
	var lamps: Array = []
	for key: Variant in rl._lamps.keys():
		if is_instance_valid(key) and (rl._lamps[key] as RoomLight.Lamp).room == b and (inv * (key as OilLamp).light_position()).y < 1.0:
			lamps.append(key)
	lamps.sort_custom(func(a: OilLamp, c: OilLamp) -> bool: return a.get_instance_id() < c.get_instance_id())
	for i in lamps.size():
		(lamps[i] as OilLamp).set_lit(i < lit)
	await _settle(rl)
	var probe := b.get_node(^"CellarAmbient") as ReflectionProbe
	return float(probe.get_meta(&"room_fill_night", -1.0))


func test_a_rooms_fill_comes_from_its_own_lamps() -> void:
	var parts: Array = await _undertaker()
	var b: FalseFrontBuilding = parts[1]
	var rl: RoomLight = parts[2]
	var r: RoomLight.Room = rl._rooms[b]
	check_eq(r.zones.size(), 2, "the house's fill and the cellar's, each a zone")
	var probe := b.get_node(^"CellarAmbient") as ReflectionProbe
	# (#2163: the probe covers the whole underfloor; its lamps' light is spread on the cellar's own walls)
	for z: RoomLight.Zone in r.zones:
		if z.probe == probe:
			check(z.box.size.z < probe.size.z - 1.0, "the cellar's zone is the cellar, not the underfloor its probe covers (%s in %s)" % [z.box.size, probe.size])
	var floor_ := float(probe.get_meta(&"night_ambient")) * RoomLight.tune().fill_floor
	var all := await _cellar_fill(rl, b, 99)
	var two := await _cellar_fill(rl, b, 2)
	var one := await _cellar_fill(rl, b, 1)
	var none := await _cellar_fill(rl, b, 0)
	# (one lamp alone in plan B's one open cellar (#1857) gives less than the floor: the floor holds)
	check(all > two and two > one and one >= none, "more lamps, more fill: all %.4f, two %.4f, one %.4f, none %.4f" % [all, two, one, none])
	check_near(none, floor_, 0.0001, "its lamps out, the room dark: its floor only")
	check(all > float(probe.get_meta(&"night_ambient")), "its lamps lit, more than the old constant (its walls facing away no longer crushed)")
	# The probe follows (the labs hold DayCycle's clock: RoomLight writes it).
	await process_frames(2)
	check_near(probe.ambient_color_energy, none, 0.0005, "the probe at its fill")
	# Off (the lab's before): the constant fill back.
	RoomLight.tune().bounce_fill = 0.0
	await _settle(rl)
	check(not probe.has_meta(&"room_fill_night"), "bounce_fill 0: the constant fill")
	RoomLight.tune().bounce_fill = 1.0
	await _tidy([parts[0], rl])


func test_the_fill_falls_with_the_rooms_open_share_and_rises_with_its_light() -> void:
	var f := RoomLight.fill_level(60.0, 0.25, 200.0, 1.0)
	check_near(f, 60.0 * (0.25 / 0.75) / 200.0, 0.00001, "the bounces after the first, spread over the room")
	check_near(RoomLight.fill_level(60.0, 0.25, 200.0, 0.5), f * 0.5, 0.00001, "half its walls open, half the fill")
	check_near(RoomLight.fill_level(120.0, 0.25, 200.0, 1.0), f * 2.0, 0.00001, "two lamps' light, twice the fill")
	check(RoomLight.fill_level(60.0, 0.5, 200.0, 1.0) > f, "paler walls give more back")
	check(RoomLight.fill_level(60.0, 0.25, 400.0, 1.0) < f, "a bigger room, less")
	check(is_finite(RoomLight.fill_level(60.0, 1.0, 200.0, 1.0)), "an albedo of 1 doesn't run away")
	var r := RoomLight.Room.new()
	var house := RoomLight.Zone.new()
	house.box = AABB(Vector3(0, 0, 0), Vector3(6, 4, 6))
	var cellar := RoomLight.Zone.new()
	cellar.box = AABB(Vector3(0, -2.5, 0), Vector3(6, 2.5, 6))
	r.zones = [house, cellar]
	check(RoomLight._zone_of(r, Vector3(3, -1.2, 3)) == cellar, "a cellar lamp in the cellar's fill")
	check(RoomLight._zone_of(r, Vector3(3, 2.0, 3)) == house, "a lamp upstairs in the house's")
	check(RoomLight._zone_of(r, Vector3(3, 9.0, 3)) == house, "out of both, the nearest")


## (#2176; #2163's critic, round 1: a shuttered room by day, "the floor evenly lit by nothing") The day's least
## fill is the daylight a house's doors and windows let in: with every one of them shut or boarded it's the
## night's, and one opened brings part of it back.
func test_a_shuttered_houses_fill_by_day_is_its_nights() -> void:
	var parts: Array = await _undertaker()
	var b: FalseFrontBuilding = parts[1]
	var rl: RoomLight = parts[2]
	var r: RoomLight.Room = rl._rooms[b]
	var z := _house_zone(rl, b)
	check(z != null, "the house's zone")
	if z == null:
		await _tidy([parts[0], rl])
		return
	rl._zone_fills(r)
	var open_day: float = z.day
	var least := z.day_base * RoomLight.tune().fill_day_floor
	check(open_day >= least - 0.0001 and open_day > z.night, "open to the day: over its day's least and its night (%.4f; least %.4f, night %.4f)" % [open_day, least, z.night])
	var built: Array = r.openings.filter(func(o: Dictionary) -> bool: return o.kind != &"hole")
	check(built.size() >= 3, "its doors and windows (%d)" % built.size())
	for o: Dictionary in built:
		o["open"] = 0.0
		o["open_now"] = 0.0
	rl._zone_fills(r)
	check_near(z.day, z.night, 0.0001, "every one shut: its day's fill is its night's (%.4f, open %.4f)" % [z.day, open_day])
	var first: Dictionary = built[0]
	for o: Dictionary in built:
		if RoomLight._zone_of(r, Vector3(z.box.get_center().x, (o.rect as Rect2).get_center().y, z.box.get_center().z)) == z:
			first = o
			break
	first["open"] = 1.0
	first["open_now"] = 1.0
	rl._zone_fills(r)
	check(z.day > z.night and z.day < open_day, "one opened: part of the day back (%.4f of %.4f)" % [z.day, open_day])
	await _tidy([parts[0], rl])


# --- the fill follows breaks and fire (#1629, docs/briefs/bounce-light.md B3) ---------------------------

func _house_zone(rl: RoomLight, b: FalseFrontBuilding) -> RoomLight.Zone:
	for z: RoomLight.Zone in (rl._rooms[b] as RoomLight.Room).zones:
		if z.probe.name == &"InteriorAmbient":
			return z
	return null


func test_a_wall_blown_out_drops_the_fill_by_its_open_share_within_a_second() -> void:
	var parts: Array = await _undertaker()
	var b: FalseFrontBuilding = parts[1]
	var rl: RoomLight = parts[2]
	var z := _house_zone(rl, b)
	check(z != null, "the house's zone")
	if z == null:
		await _tidy([parts[0], rl])
		return
	var night: float = z.night
	var enclosed: float = z.enclosure
	var floor_ := z.night_base * RoomLight.tune().fill_floor
	check(night > floor_ * 1.5, "lit, the house's fill is its lamps' (%.4f, floor %.4f)" % [night, floor_])
	# Every member in the house's left wall, ground to plate, blown out into the lot.
	var broke: Array[StructureMember] = []
	for m in b.get_members():
		var found := RoomLight.wall_patch(b, m.transform * AABB(-m.size * 0.5, m.size))
		if found.get("wall", &"") == &"left" and (found.rect as Rect2).position.y > z.box.position.y - 0.3 \
				and (found.rect as Rect2).end.y < z.box.end.y + 0.3 and not m.broken:
			broke.append(m)
	check(broke.size() >= 10, "the left wall's boards and studs (%d)" % broke.size())
	var pushes: Array[Vector3] = []
	for m in broke:
		pushes.append(Vector3.LEFT * 6.0)
	b.break_members(broke, pushes)
	# Within a second (from the break) the fill has followed; the pieces cleared as a charge throws them.
	for i in 60:
		await physics_frames(1)
		_clear_rubble(broke)
		await process_frames(1)
	var open := 1.0 - z.enclosure / enclosed
	check(open > 0.1, "the wall's open share counted (%.2f of its walls; enclosure %.2f -> %.2f)" % [open, enclosed, z.enclosure])
	check(z.night < night * (1.0 - open) * 1.02 + 0.0001, "the fill fell by at least its open share: %.4f -> %.4f (x%.2f, open %.2f)" % [night, z.night, z.night / night, open])
	await _tidy([parts[0], rl])


## The broken members' pieces gone (thrown clear).
func _clear_rubble(broke: Array[StructureMember]) -> void:
	for m in broke:
		for p: Array in m.pieces:
			for o: Variant in p:
				if is_instance_valid(o) and (o as Node).get_parent() is RigidBody3D and not (o as Node).get_parent().is_queued_for_deletion():
					(o as Node).get_parent().queue_free()


func test_a_charred_wall_gives_back_less_than_sound() -> void:
	var wood := Color(0.32, 0.22, 0.14)
	check(RoomLight.charred_albedo(wood, 0.0) == wood, "sound: its own")
	check(RoomLight.charred_albedo(wood, 0.4).get_luminance() < wood.get_luminance(), "scorched: darker")
	check(RoomLight.charred_albedo(wood, 1.0).get_luminance() < 0.05, "charred through: char's black (%.3f)" % RoomLight.charred_albedo(wood, 1.0).get_luminance())
	var parts: Array = await _undertaker()
	var b: FalseFrontBuilding = parts[1]
	var rl: RoomLight = parts[2]
	# A lamp's brightest bounce off a member of the building: that member charred through.
	var best: Dictionary = {}
	var lamp: RoomLight.Lamp = null
	for l: RoomLight.Lamp in rl._lamps.values():
		if l.room != b or not l.shines:
			continue
		for h: Dictionary in l.hits:
			if h.get("member") is StructureMember and (best.is_empty() or float(h.gain) > float(best.gain)):
				best = h
				lamp = l
	check(not best.is_empty(), "a lamp's bounce off a wall or floor")
	if best.is_empty():
		await _tidy([parts[0], rl])
		return
	var sound := float(best.gain)
	var rho := lamp.rho
	# Charred through, as the fire chars it (its char only moves while the fire's at work on it).
	var m: StructureMember = best.member
	var fire := FireSystem.find(get_tree())
	m.char_depth = maxf(m.size.x, maxf(m.size.y, m.size.z))
	fire.ignite(m)
	(m.get_parent() as Structure).show_fire(m, 1.0, 0.0)
	await _settle(rl)
	check(float(best.gain) < sound * 0.4, "its bounce at char's albedo: %.4f -> %.4f" % [sound, float(best.gain)])
	check(lamp.rho < rho, "the lamp's albedo darker (%.3f -> %.3f)" % [rho, lamp.rho])
	await _tidy([parts[0], rl])


func test_a_fire_in_the_room_counts_in_its_light() -> void:
	check(RoomLight.box_flux(Vector3(3, 2, 3), AABB(Vector3.ZERO, Vector3(6, 4, 6)), 8.0, 1.4) > 0.0, "a fire in a room lights its surfaces")
	check(RoomLight.box_flux(Vector3(3, 2, 3), AABB(Vector3.ZERO, Vector3(6, 4, 6)), 8.0, 1.4) > RoomLight.box_flux(Vector3(0, 2, 3), AABB(Vector3.ZERO, Vector3(6, 4, 6)), 8.0, 1.4), "against a wall, less on the room")
	var parts: Array = await _undertaker()
	var b: FalseFrontBuilding = parts[1]
	var rl: RoomLight = parts[2]
	var z := _house_zone(rl, b)
	var fire := FireSystem.find(get_tree())
	check(z != null and fire != null, "the house's zone and the lab's fire")
	if z == null or fire == null:
		await _tidy([parts[0], rl])
		return
	for key: Variant in rl._lamps.keys():
		if is_instance_valid(key):
			(key as OilLamp).set_lit(false)
	await _settle(rl)
	var dark: float = z.night
	check_near(z.fire_flux, 0.0, 0.0001, "no fire, none of its light")
	# The floor in the middle of the house alight: its dozen boards nearest the middle.
	var mid := z.box.get_center()
	var boards: Array = []
	for m in b.get_members():
		if m.kind == &"floor_board" and absf(m.position.y - z.box.position.y) < 0.6:
			boards.append(m)
	boards.sort_custom(func(p: StructureMember, q: StructureMember) -> bool: return p.position.distance_to(mid) < q.position.distance_to(mid))
	check(boards.size() >= 12, "the house's floor boards (%d)" % boards.size())
	if boards.size() >= 12:
		for m: StructureMember in boards.slice(0, 12):
			fire.ignite(m)
		for i in 120:
			await physics_frames(1)
			await process_frames(1)
			if z.fire_flux > 0.0:
				break
		await _settle(rl)
		check(z.fire_flux > 0.0, "the fire's light counted (%.2f)" % z.fire_flux)
		check(fire.lights().size() > 0, "the fire's own lights, no new one")
		check(z.night > dark, "its lamps out, the room lit by its fire: %.4f -> %.4f" % [dark, z.night])
	await _tidy([parts[0], rl])


## A camera looking along `way` from in front of the building.
func _camera(b: FalseFrontBuilding, way: Vector3) -> Camera3D:
	var cam := Camera3D.new()
	add_child(cam)
	cam.global_position = b.to_global(Vector3(b.width * 0.5, 1.6, -40.0))
	cam.look_at(cam.global_position + way, Vector3.UP)
	cam.make_current()
	return cam


func test_a_room_out_of_view_waits_and_is_right_the_frame_it_comes_into_view() -> void:
	# #2169: its lamps' flicker, its bounces and its fill are worked out for someone to see.
	var parts: Array = await _room()
	var b: FalseFrontBuilding = parts[0]
	var lamp: OilLamp = parts[1]
	var rl: RoomLight = parts[2]
	lamp.set_lit(true)
	Settings.room_light = true
	await _settle(rl)
	var r: RoomLight.Room = rl._rooms[b]
	check(lamp.driven and not lamp.is_processing(), "RoomLight takes the lamp's turns for it")
	var cam := _camera(b, b.global_basis.z)
	await process_frames(6)
	check(not r.unseen, "before the camera: in view")
	var writes := 0
	var was := lamp._light.light_energy
	for i in 24:
		await process_frames(1)
		writes += 1 if lamp._light.light_energy != was else 0
		was = lamp._light.light_energy
	check(writes >= 6, "in view its lamp flickers every third frame (%d of 24)" % writes)
	cam.look_at(cam.global_position - b.global_basis.z, Vector3.UP)
	await process_frames(40)
	check(r.unseen, "behind the camera: out of view")
	writes = 0
	was = lamp._light.light_energy
	for i in 24:
		await process_frames(1)
		writes += 1 if lamp._light.light_energy != was else 0
		was = lamp._light.light_energy
	check(writes <= 2, "out of view, twice a second (%d of 24)" % writes)
	# The lamp put out behind you: dark the frame you turn round.
	var spots := rl.bounces_of(b)
	check(not spots.is_empty(), "it bounces")
	lamp.set_lit(false)
	cam.look_at(cam.global_position + b.global_basis.z, Vector3.UP)
	await process_frames(1)
	await process_frames(1)
	check(not r.unseen, "back in view at once")
	check(spots.all(func(s: SpotLight3D) -> bool: return not is_instance_valid(s) or not s.visible), "and its bounces out with its lamp")
	# Its own turns back when RoomLight stops.
	lamp.set_lit(true)
	Settings.room_light = false
	await process_frames(2)
	check(not lamp.driven and lamp.is_processing(), "off: the lamp's turns are its own again")
	cam.queue_free()
	await _tidy(parts)


func test_a_rooms_ball_holds_every_light_in_it() -> void:
	# What `_sees` tests must never leave out a light that shows.
	var parts: Array = await _room()
	var b: FalseFrontBuilding = parts[0]
	var rl: RoomLight = parts[2]
	(parts[1] as OilLamp).set_lit(true)
	Settings.room_light = true
	await _settle(rl)
	var r: RoomLight.Room = rl._rooms[b]
	var lights := b.find_children("*", "Light3D", true, false)
	check(lights.size() >= 3, "the lamp, its bounces, the openings (%d)" % lights.size())
	for n: Node in lights:
		var l := n as Light3D
		var reach := (l as OmniLight3D).omni_range if l is OmniLight3D else (l as SpotLight3D).spot_range
		check(l.global_position.distance_to(r.centre) + reach <= r.half + r.reach + 0.01, "%s: its reach inside the ball" % l.name)
	await _tidy(parts)


func test_the_lamps_share_of_the_days_fill_follows_the_eye() -> void:
	# (#2163) A lamp lit by day gives the room no more than it does at night once the eye has opened to the day.
	var z := RoomLight.Zone.new()
	z.night_least = 0.01
	z.day_floor = 0.16
	z.lit = 1.0
	z.lamps = 0.2
	z.windows = 0.1
	z.eye = 1.0
	var full := RoomLight._zone_day(z)
	check(is_equal_approx(full, 0.3), "the eye as at night: the lamps' fill and the windows' together")
	z.eye = 0.25
	var eyed := RoomLight._zone_day(z)
	check(is_equal_approx(eyed, 0.16), "the eye opened: the lamps' share is a quarter, and the day's least holds (%.3f)" % eyed)
	z.windows = 0.3
	check(is_equal_approx(RoomLight._zone_day(z), 0.35), "with more window light it's the windows' and a quarter of the lamps'")
	z.lit = 0.0
	z.windows = 0.0
	check(is_equal_approx(RoomLight._zone_day(z), 0.05), "shuttered, the least is the night's lamps as the eye has them")


func test_the_sky_gives_a_window_less_with_the_sun_low() -> void:
	# (#2163) Saloon B at golden hour: every window's sky at noon's strength left the low sun nothing to do.
	var clock := DayCycle.new()
	clock.config = load("res://config/day_cycle.tres")
	var dial := RoomLight.tune().day_window_low_sun
	var at := {}
	for h: float in [12.0, 15.0, 16.0, 17.6, 18.5]:
		clock.time_of_day = h
		at[h] = RoomLight.sky_level(clock)
	check(is_equal_approx(at[12.0], 1.0), "at noon, all of it")
	check(at[15.0] > 0.9, "at three nearly all (%.2f)" % at[15.0])
	check(at[17.6] < at[16.0] and at[18.5] < at[17.6], "less as the sun goes down (%.2f, %.2f, %.2f)" % [at[16.0], at[17.6], at[18.5]])
	check(at[17.6] < 0.6 and at[18.5] >= dial - 0.001, "under six tenths an hour and a half before sunset, never under the dial")
	check(is_equal_approx(RoomLight.sky_level(null), 1.0), "with no clock, all of it")
	clock.free()
	var z := RoomLight.Zone.new()
	z.day_floor = 0.16
	z.windows = 0.3
	z.sky = 0.3
	check(is_equal_approx(RoomLight._zone_day(z), 0.09), "and the windows' fill by as much")


func test_a_windows_light_holds_through_the_twilight() -> void:
	# (#2163) A window's light went by `daylight`: a tenth at sunset, nothing 13 minutes after, under a sky that
	# lights the street for fifty minutes.
	var tn := RoomLight.tune()
	check(tn.day_window_dusk > 0.0 and tn.day_window_dusk <= tn.day_window_low_sun + 0.001, "the game has it, never over the low sun's share (%s)" % tn.day_window_dusk)
	check(is_equal_approx(RoomLight.dusk_share(0.1), 1.0) and is_equal_approx(RoomLight.dusk_share(0.0), 1.0), "all of it with the sun low and on the horizon")
	check(RoomLight.dusk_share(-0.052) > 0.75, "most of it 13 minutes after sunset (3 degrees under: %.2f)" % RoomLight.dusk_share(-0.052))
	var deep := RoomLight.dusk_share(-0.122)
	check(deep > 0.2 and deep < 0.6, "less at 7 under (%.2f)" % deep)
	check(is_zero_approx(RoomLight.dusk_share(-0.21)), "none at the twilight's end (12 under)")
	var clock := DayCycle.new()
	clock.config = load("res://config/day_cycle.tres")
	var last := INF
	var falls := true
	var at_sunset := 0.0
	for i in 81:
		clock.time_of_day = 15.0 + i * 0.1
		var w := maxf(clock.get_daylight() * RoomLight.sky_level(clock), RoomLight.dusk_level(clock))
		falls = falls and w <= last + 0.0001
		if clock.get_sun_direction().y >= 0.0:
			at_sunset = w
		last = w
	check(falls, "never brighter as the sun goes down")
	check(at_sunset >= tn.day_window_dusk - 0.001, "the low sun's share still there at sunset (%.3f)" % at_sunset)
	check(is_zero_approx(last), "and none at eleven at night")
	check(is_zero_approx(RoomLight.dusk_level(null)), "with no clock, none")
	clock.free()
	check(is_zero_approx(RoomLight.dusk_cool(0.1)) and is_equal_approx(RoomLight.dusk_cool(-0.1), 1.0), "its colour the day's with the sun up, the dusk sky's with it under")
	var z := RoomLight.Zone.new()
	z.night_least = 0.01
	z.lamps = 0.05
	z.windows = 0.4
	check(is_equal_approx(RoomLight._zone_night(z), 0.05), "the night's fill is the lamps'")
	z.dusk = 0.25
	check(is_equal_approx(RoomLight._zone_night(z), 0.15), "and under the twilight the windows' share with them")


func test_a_buildings_windows_cast_shadows_only_with_the_eye_in_it_or_near() -> void:
	# (#2163) The shadow atlas holds 64 lights: every daylight building's every window asked, and the room you
	# stood in went without.
	var b := FalseFrontBuilding.new()
	b.width = 8.0
	b.depth = 10.0
	var near := RoomLight.tune().day_shadow_near
	var slack := RoomLight.tune().day_shadow_slack
	check(RoomLight.eye_near(b, Vector3(4.0, 1.6, 5.0)), "inside: yes")
	check(RoomLight.eye_near(b, Vector3(4.0, 1.6, -near + 0.5)), "on its walk: yes")
	check(not RoomLight.eye_near(b, Vector3(4.0, 1.6, -near - 0.5)), "across the street: no")
	check(RoomLight.eye_near(b, Vector3(4.0, 1.6, -near - 0.5), true), "but once it is, a little further (no flicker at the edge)")
	check(not RoomLight.eye_near(b, Vector3(4.0, 1.6, -near - slack - 0.5), true), "and no further")
	check(not RoomLight.eye_near(b, Vector3(8.0 + near, 1.6, 10.0 + near)), "off its corner, by the straight line")
	check(RoomLight.eye_near(b, Vector3(4.0, 30.0, 5.0)), "over it counts as in it (its upper floors)")
	check(RoomLight.eye_near(b, Vector3.INF), "with no eye to ask (a headless run): yes")
	b.free()
	# Of the buildings that near, the nearest always, the next while they all fit in the atlas's share.
	var most := RoomLight.tune().day_shadows_most
	check_eq(RoomLight.shadow_set([[0.0, 14, false], [3.0, 44, false], [5.0, 19, false]], near, slack, most), [true, false, false] as Array[bool],
		"in the doctor's by the hotel: 14 and 44 pass %d, so the doctor's alone" % most)
	check_eq(RoomLight.shadow_set([[0.0, 21, false], [4.0, 19, false], [40.0, 6, false]], near, slack, most), [true, true, false] as Array[bool],
		"in the saloon by the store: both fit; the barber's across the street is too far")
	check_eq(RoomLight.shadow_set([[0.0, 80, false], [2.0, 4, false]], near, slack, most), [true, false] as Array[bool],
		"the one you're in always, however many its windows")
	check_eq(RoomLight.shadow_set([[2.0, 44, false], [1.0, 6, false]], near, slack, most), [false, true] as Array[bool],
		"from the walk: the nearer first, and the hotel's 44 no longer fit")
	check_eq(RoomLight.shadow_set([[near + 1.0, 6, true], [near + 1.0, 6, false]], near, slack, most), [true, false] as Array[bool],
		"one already casting holds a little further")
	# In the game: a day store with the eye far off, then at its door.
	var clock := DayCycle.new()
	clock.config = load("res://config/day_cycle.tres")
	var sun := DirectionalLight3D.new()
	clock.sun = sun
	clock.add_child(sun)
	clock.world_environment = WorldEnvironment.new()
	clock.world_environment.environment = Environment.new()
	clock.add_child(clock.world_environment)
	add_child(clock)
	clock.set_process(false)
	clock.set_physics_process(false)
	clock.set_time(12.0)
	var store := FalseFrontBuilding.new()
	store.structure_id = &"shadow_store"
	store.furnished = false
	store.porch = false
	store.set_meta(&"room_window_gain", 3.0)
	add_child(store)
	clock.apply_visuals()
	var cam := _camera(store, Vector3(0, 0, 1))
	var rl := RoomLight.new()
	add_child(rl)
	await physics_frames(2)
	Settings.room_light = true
	await _settle(rl)
	for i in 8:
		await physics_frames(1)
		await process_frames(1)
	var windows := rl.openings_of(store).filter(func(o: Dictionary) -> bool: return o.kind == &"window")
	check(windows.size() > 0, "its windows")
	for o: Dictionary in windows:
		check((o.spot as SpotLight3D).visible and not (o.spot as SpotLight3D).shadow_enabled, "from 40 m off: lit, no shadow asked for")
	cam.global_position = store.to_global(Vector3(store.width * 0.5, 1.6, -1.0))
	for i in 24:  # (the buildings that cast are chosen four times a second)
		await physics_frames(1)
		await process_frames(1)
	for o: Dictionary in windows:
		check((o.spot as SpotLight3D).shadow_enabled, "at its door: casting")
	cam.queue_free()
	await _tidy([store, rl])
	clock.queue_free()

