extends SceneTree
## A building's lights as the game builds them (#2163): every lamp, and every door and window RoomLight lights
## a room through, room by room, with the hours the sun stands in front of each. A building's lighting plan is
## written from it (tools/props/building_plan.py reads tools/props/building_plans/light/<id>.json), never from a
## hand-made list: lamps come from five places in a spec (#2019's audit), and this asks the building itself.
##
##   godot --headless -s res://tools/props/light_census.gd -- --spec=res://config/buildings/saloon_b.json [--out=FILE]
##
## Places are the building's metres (x along its front, y up from its lot's 0, z back). An opening's `faces` is the
## compass it looks out on in the valley (its lot's `facing`; 0 north, 90 east), and `sun` the hours (half hours,
## the game's own sun: DayCycle) it stands within SUN_OFF degrees of straight in front and over the horizon.
## Untyped where it names game classes: -s scripts compile before the autoloads exist.

const SUN_OFF := 80.0

var spec_path := "res://config/buildings/saloon_b.json"
var out_path := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--spec="):
			spec_path = a.substr(7)
		elif a.begins_with("--out="):
			out_path = a.substr(6)
	_run.call_deferred()


func _run() -> void:
	var lab_script: GDScript = load("res://experiments/building_lab/lab.gd")
	lab_script.set(&"spec_path", spec_path)
	var lab: Node3D = lab_script.new()
	root.add_child(lab)
	lab_script.set(&"spec_path", "")
	for i in 4:
		await physics_frame
	var b: Node3D = lab.get(&"building")
	var spec: Dictionary = lab.get(&"spec")
	var room_light: GDScript = load("res://src/render/room_light.gd")
	var rl: Node = room_light.new()
	root.add_child(rl)
	root.get_node(^"Settings").room_light = true
	await room_light.settle(self)
	for i in 4:
		await physics_frame
		await process_frame
	var rooms: Array = []
	var by_id := {}
	for r: Dictionary in spec.rooms:
		var lv: Dictionary = spec.levels[r.level]
		var entry := {"id": r.id, "level": r.level, "rect": r.rect, "floor": float(lv.get("top", lv.get("floor", 0.0))),
				"use": String(r.get("use", r.get("_doc", ""))), "lamps": [], "openings": []}
		rooms.append(entry)
		by_id[r.id] = entry
	var stray := {"lamps": [], "openings": []}
	# The lamps (every OilLamp under the building, wherever its spec put it).
	# (Every one in the tree, not the building's own list: a dressing prop's lamp, a hung lamp's, isn't in that.)
	for lamp: Node3D in b.find_children("*", "OilLamp", true, false):
		var at: Vector3 = b.to_local(lamp.global_position)
		var named: Node = lamp
		while String(named.name) in ["Light", "Body"] and named.get_parent() != b:
			named = named.get_parent()
		var l := {"name": String(named.name), "at": _v(at), "energy": snappedf(lamp.energy, 0.01), "reach": snappedf(lamp.light_range, 0.01),
				"lit": [lamp.lit_from_hour, lamp.lit_until_hour], "shadows": lamp.casts_shadows, "hanging": lamp.hanging,
				"falloff": snappedf(lamp.attenuation, 0.01)}
		(_room_at(rooms, at, 0.25).get("lamps", stray.lamps) as Array).append(l)
	# The doors and windows (RoomLight's: what lights a room by day and by the moon).
	var clock: Node = load("res://src/world/day_cycle.gd").new()
	clock.config = load("res://config/day_cycle.tres")
	var turn := Basis(Vector3.UP, deg_to_rad(float((spec.lot as Dictionary).get("facing", 0.0))))
	for o: Dictionary in rl.openings_of(b):
		if o.kind == &"hole":
			continue
		var w: Dictionary = o.frame
		var rect: Rect2 = o.rect
		if w.is_empty():
			continue
		var mid: Vector3 = (w.origin as Vector3) + (w.along as Vector3) * rect.get_center().x + Vector3.UP * rect.get_center().y
		var out_way: Vector3 = turn * -(w.inward as Vector3)
		var hours: Array = []
		var since := -1.0
		for half in range(8, 44):
			var h := half * 0.5
			clock.time_of_day = h
			var sun: Vector3 = clock.get_sun_direction()
			var on: bool = sun.y > 0.02 and rad_to_deg(sun.angle_to(out_way)) < SUN_OFF
			if on and since < 0.0:
				since = h
			elif not on and since >= 0.0:
				hours.append([since, h])
				since = -1.0
		if since >= 0.0:
			hours.append([since, 22.0])
		var e := {"kind": String(o.kind), "wall": String(o.wall), "at": _v(mid), "w": snappedf(rect.size.x, 0.01), "h": snappedf(rect.size.y, 0.01),
				"faces": _compass(out_way), "sun": hours}
		(_room_at(rooms, mid + (w.inward as Vector3) * 0.6, 0.0).get("openings", stray.openings) as Array).append(e)
	clock.free()
	var light: Dictionary = spec.get("light", {})
	var report := {"id": spec.id, "spec": spec_path, "facing": float((spec.lot as Dictionary).get("facing", 0.0)),
			"valley_lot": String((spec.lot as Dictionary).get("valley_lot", "")),
			"light": {"window_day": light.get("window_day"), "day_fill": light.get("day_fill"), "fill": light.get("fill"),
				"haze": spec.get("room_haze", light.get("haze"))},
			"rooms": rooms, "stray": stray}
	if out_path == "":
		out_path = "res://tools/props/building_plans/light/%s.json" % String(spec.id)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_path).get_base_dir())
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(report, " ") + "\n")
	f.close()
	var lamps := 0
	var opens := 0
	for r: Dictionary in rooms:
		lamps += (r.lamps as Array).size()
		opens += (r.openings as Array).size()
	print("light census %s: %d rooms, %d lamps and %d doors and windows in them (%d, %d in none) -> %s" % [spec.id, rooms.size(),
			lamps, opens, (stray.lamps as Array).size(), (stray.openings as Array).size(), out_path])
	quit()


## The room a point stands in: its rect, grown by `grow`, and the nearest floor under it (a chandelier in a
## two-storey well hangs in the room it hangs over); {} if none (a lamp out on the walk).
func _room_at(rooms: Array, at: Vector3, grow: float) -> Dictionary:
	var best := {}
	var gap := INF
	var out := INF
	var size := INF
	for r: Dictionary in rooms:
		var rc: Array = r.rect
		# How far outside its rect (a lamp on a wall stands in the wall's own thickness, within `grow` of two rooms):
		# on the floor it's over, the room it's inside, else the nearest (saloon B's card room lamp was the dance hall's).
		var off := maxf(maxf(maxf(float(rc[0]) - at.x, at.x - float(rc[2])), maxf(float(rc[1]) - at.z, at.z - float(rc[3]))), 0.0)
		if off > grow:
			continue
		var up: float = at.y - float(r.floor)
		# (A room inside another's rect, the hotel's office in its lobby's corner: the smaller.)
		var area := (float(rc[2]) - float(rc[0])) * (float(rc[3]) - float(rc[1]))
		if up > -0.2 and (up < gap - 0.01 or (absf(up - gap) <= 0.01 and (off < out - 0.001 or (absf(off - out) <= 0.001 and area < size)))):
			gap = up
			out = off
			size = area
			best = r
	return best


func _v(v: Vector3) -> Array:
	return [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]


## A way's compass point (0 north is -Z, 90 east is +X: ValleyWorld's).
func _compass(way: Vector3) -> String:
	var deg := fposmod(rad_to_deg(atan2(way.x, -way.z)), 360.0)
	return ["N", "NE", "E", "SE", "S", "SW", "W", "NW"][int(round(deg / 45.0)) % 8]
