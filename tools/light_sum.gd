extends SceneTree
## Every room's light to the last digit (#2209, #2262): the valley loaded as the game loads it, its far
## buildings resting as rows, then every lamp lit and every ray RoomLight casts cast again (`redo`), by day
## and by night, and what it found written down a line each: each zone's fill and what went into it, each
## lamp's flux and albedo and where each of its bounces lands, each window's reach, bounces and sun patch,
## each spot. Run on main and on a branch and compare the two files: a change to how the light reads a
## building must leave every number as it was.
##
##   godot --headless --fixed-fps 60 -s res://tools/light_sum.gd -- --world=valley --deterministic --no-folk --no-missions
##       [--out=build/light_sum.txt] [--hours=10,22]
##       [--visit]            then out of town till all of it rests, and all of it again ("away"); then in
##                            down Main Street, the light worked out with its buildings made of nodes, out
##                            again, and all of it a third time ("back")
##       [--unheld]           nothing a light looked at while it was a node is held one (TownMemory's
##                            `touched_hold_s` 0): with `--visit`, every room's light read off resting boards
##       [--no-town-memory]   every building whole: what the light is when nothing rests
##
## What it printed (not in the file): how many members are rows, and how many the light's rays made.

var out_path := "build/light_sum.txt"
var hours: Array = [10.0, 22.0]
var visit := false
var unheld := false
var _lines: Array[String] = []
var _rl: Node
var _tm: Node
var _clock: Node


func _initialize() -> void:
	if not NativeGuard.require(self):
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.trim_prefix("--out=")
		elif a.begins_with("--hours="):
			hours = Array(a.trim_prefix("--hours=").split_floats(","))
		elif a == "--visit":
			visit = true
		elif a == "--unheld":
			unheld = true
	_run.call_deferred()


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	await _ticks(3)
	root.get_node(^"Settings").autosave = false
	load("res://src/world/valley_terrain.gd").main()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _ticks(3)
	var valley: Node = main.find_child("Valley", true, false)
	_tm = get_first_node_in_group(&"town_memory")
	_rl = get_first_node_in_group(&"room_light")
	_clock = valley.find_child("DayCycle", true, false)
	_clock.set_time(hours[0])
	_clock.set_physics_process(false)
	if unheld and _tm != null:
		for st: Node in _tm._all:
			st.sleep.touched_hold_s = 0.0
	await _rested()
	for h: float in hours:
		await _pass("rest", h)
	if visit:
		var player: Node3D = get_first_node_in_group(&"player")
		var cross: Vector3 = valley.layout.crossroads()
		var heading: float = valley.layout.main_street_heading()
		var along := Vector3(-sin(heading), 0.0, -cos(heading))
		var out := cross - along * 700.0
		await _out_of_town(player, out)
		for h: float in hours:
			await _pass("away", h, player, out)
		for step: float in [-50.0, 20.0, 90.0]:
			await _hold(player, cross + along * step, 600)
			_relight()
			await _hold(player, cross + along * step, 240)
		await _out_of_town(player, out)
		for h: float in hours:
			await _pass("back", h, player, out)
	DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string("\n".join(_lines) + "\n")
	f.close()
	print("light_sum: %d lines to %s" % [_lines.size(), out_path])
	quit(0)


func _out_of_town(player: Node3D, at: Vector3) -> void:
	await _hold(player, at, 600)  # (TownMemory's `hold_s`, and past it)
	var n := 0
	while _tm != null and not _tm.settled() and n < 20000:
		await _hold(player, at, 30)
		n += 30


func _hold(player: Node3D, at: Vector3, n: int) -> void:
	for i in n:
		player.global_position = Vector3(at.x, player.global_position.y, at.z)
		if player is CharacterBody3D:
			player.velocity = Vector3.ZERO
		await physics_frame


func _rested() -> void:
	var quiet := 0
	while quiet < 30:
		await physics_frame
		quiet = 0 if get_nodes_in_group(&"structures").any(func(st: Node) -> bool:
				return st.last_analysis != null and st.last_analysis.running()) else quiet + 1
	var n := 0
	while _tm != null and not _tm.settled() and n < 20000:
		await physics_frame
		n += 1


func _relight() -> void:
	for lamp in get_nodes_in_group(&"oil_lamps"):
		if not lamp.broken:
			lamp.set_lit(true)
	_rl.redo()


func _pass(name: String, h: float, player: Node3D = null, at := Vector3.ZERO) -> void:
	var SS: GDScript = load("res://src/structures/structure_sleep.gd")
	_clock.set_time(h)
	var before := [SS.single_wakes, SS.looks, OS.get_static_memory_usage()]
	_relight()
	var still := 0
	var n := 0
	while (still < 420 and n < 12000):
		if player != null:
			await _hold(player, at, 1)
		else:
			await physics_frame
		n += 1
		still = 0 if _rl.busy() else still + 1
	var counts: Vector2i = _tm.counts() if _tm != null else Vector2i.ZERO
	print("%s, %.1f h: %d of %d members are rows; the light made %d nodes and looked at %d resting boards (%d since the start; %.2f MB); %d ticks" % [
			name, h, counts.x, counts.y, SS.single_wakes - before[0], SS.looks - before[1], SS.looks,
			(OS.get_static_memory_usage() - int(before[2])) / 1048576.0, n])
	_dump("%s@%s" % [name, h])


func _line(parts: Array) -> void:
	var s: PackedStringArray = []
	for p: Variant in parts:
		s.append(p if p is String else var_to_str(p).replace("\n", ""))
	_lines.append(" ".join(s))


func _dump(what: String) -> void:
	var by_id := {}
	for b: Variant in _rl._rooms:
		by_id[String(b.structure_id)] = b
	var ids := by_id.keys()
	ids.sort()
	for id: String in ids:
		var r: Object = _rl._rooms[by_id[id]]
		var head := "%s %s" % [what, id]
		for i in r.zones.size():
			var z: Object = r.zones[i]
			_line([head, "zone%d" % i, "night", z.night, "day", z.day, "lamp", z.lamp_flux, "window", z.window_flux, "rho", z.rho,
					"area", z.area, "enclosure", z.enclosure])
		var lamps: Array = _rl._lamps.values().filter(func(l: Object) -> bool: return l.room == r.building)
		lamps.sort_custom(func(a: Object, b: Object) -> bool: return a.pos < b.pos)
		for i in lamps.size():
			var l: Object = lamps[i]
			_line([head, "lamp%d" % i, l.pos, "shines", l.shines, "flux", l.flux, "rho", l.rho])
			for j in l.hits.size():
				var g: Dictionary = l.hits[j]
				_line([head, "lamp%d hit%d" % [i, j], g.pos, g.normal, "gain", g.gain, g.colour, g.sound, "char", g.char])
			for j in l.seen.size():
				_line([head, "lamp%d seen%d" % [i, j], l.seen[j][1], l.seen[j][2]])
		var pools: Array = r.pools.keys()
		pools.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
		for p: StringName in pools:
			for i in r.pools[p].spots.size():
				var s: SpotLight3D = r.pools[p].spots[i]
				_line([head, "bounce %s%d" % [p, i], s.global_transform, s.light_color, s.spot_range, s.spot_angle])
		for i in r.openings.size():
			var o: Dictionary = r.openings[i]
			var s: SpotLight3D = o.spot
			_line([head, "opening%d" % i, "open", o.get("open_now"), "reach", o.get("reach"), "tilt", o.get("tilt"), "day_e", o.get("day_e"),
					s.global_transform, s.light_energy, s.light_color, s.spot_range, s.spot_angle, s.visible])
			_line([head, "opening%d bounce" % i, o.get("bounce")])
			_line([head, "opening%d patch" % i, o.get("patch")])
		for i in r.day_spots.size():
			var s: SpotLight3D = r.day_spots[i]
			_line([head, "daybounce%d" % i, s.global_transform, s.light_color, s.light_energy, s.spot_range])
