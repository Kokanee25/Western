extends SceneTree
## Walk every room of the slice's buildings with the player's own body (#1849; tools/room_walker.gd
## says how). One building at a time, each on the building lab's set (experiments/building_lab/lab.gd:
## the building, its ground and walk; never the valley, #1615), its doors opened as a hand opens them.
##
##   godot --headless --fixed-fps 60 -s res://tools/walk_rooms.gd -- [--only=doctor,store] [--cell=0.25] [--out=build/walks] [--quick] [--stairs]
##
## Writes <out>/<building>/walk.json (python3 tools/walk_sheet.py makes the plans and the numbered list
## from it, into docs/walks/<building>/) and prints one line a building. --quick: CI's walk (no stuck
## spots); --stairs: only each stair walked again, into the walk.json there; --baseline=PATH: the rooms
## reached, for tests/test_walk_rooms.gd; --trace=x,z,x,z: one step printed frame by frame. The slice's buildings are SLICE; saloon B and the undertaker's were
## walked and rebuilt before (#1880, #1857): walked here only to confirm.

## (Loaded when run, not preloaded: a -s script compiles before the autoloads it would name.)
const LAB := "res://experiments/building_lab/lab.gd"
const WALKER := "res://tools/room_walker.gd"

const SLICE := ["doctor", "store", "jail", "hotel", "church", "railroad_saloon", "line_shack",
		"harlan_cabin", "harlan_barn", "saloon_b", "undertaker", "barber"]

var only: Array = SLICE
var cell := 0.25
var out := "res://build/walks"
var quick := false
var trace: Array = []
var stairs := false
## --baseline=PATH: the rooms each building's quick walk reaches, for tests/test_walk_rooms.gd.
var baseline := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = Array(a.substr(7).split(",", false))
		elif a.begins_with("--cell="):
			cell = float(a.substr(7))
		elif a.begins_with("--baseline="):
			baseline = a.substr(11)
		elif a.begins_with("--trace="):
			trace = Array(a.substr(8).split(","))
		elif a == "--stairs":
			stairs = true
		elif a == "--quick":
			quick = true
		elif a.begins_with("--out="):
			out = a.substr(6)
	var settings = root.get_node_or_null(^"Settings")
	if settings:
		settings.autosave = false
	_run.call_deferred()


func _run() -> void:
	var base := {"_doc": "The rooms the room walker's quick walk (tools/walk_rooms.gd --quick --cell=%s) reaches in each slice building (#1849): tests/test_walk_rooms.gd fails if one isn't reached any more. Remade by the same command with --baseline=config/walk_rooms.json when a room is meant to change." % cell,
			"cell": cell, "buildings": {}}
	for id: String in only:
		var r: Dictionary = await walk_one(root, id, cell, quick, trace, stairs)
		if r.is_empty():
			continue
		if stairs:
			for st: Dictionary in r.stairs:
				print("stair %s %s rise %.2f up %s down %s" % [id, st.id, st.rise, st.up, st.down])
			var path := out.path_join(id).path_join("walk.json")
			if FileAccess.file_exists(path):
				var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
				old["stairs"] = r.stairs
				var sf := FileAccess.open(path, FileAccess.WRITE)
				sf.store_string(JSON.stringify(old, "", false))
				sf.close()
			continue
		base.buildings[id] = reached_rooms(r)
		var dir := out.path_join(id)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir) if dir.begins_with("res://") else dir)
		var f := FileAccess.open(dir.path_join("walk.json"), FileAccess.WRITE)
		f.store_string(JSON.stringify(r, "", false))
		f.close()
		print(summary(r))
	if baseline != "":
		var bf := FileAccess.open(baseline, FileAccess.WRITE)
		bf.store_string(JSON.stringify(base, "  ", false) + "\n")
		bf.close()
	quit(0)


static func reached_rooms(r: Dictionary) -> Array:
	return (r.rooms as Array).filter(func(x: Dictionary) -> bool: return x.reached).map(func(x: Dictionary) -> String: return "%s/%s" % [x.level, x.id])


## One building walked on its own lab set (added under `parent`): the walker's report.
static func walk_one(parent: Node, id: String, p_cell: float, p_quick := false, p_trace: Array = [], p_stairs := false) -> Dictionary:
	var tree := parent.get_tree()
	var Lab = load(LAB)
	Lab.spec_path = "res://config/buildings/%s.json" % id
	var lab: Node3D = Lab.new()
	parent.add_child(lab)
	Lab.spec_path = ""
	for i in 3:
		await tree.physics_frame
	var ds = load("res://src/structures/doors.gd").new()
	ds.name = "Doors"
	lab.add_child(ds)
	ds.add_buildings({id: lab.building})
	var deg := float((ds.cfg.get("swing", {}) as Dictionary).get("open_deg", 88.0))
	for d in ds.leaves:
		d.lock = &"latch"
		ds.put(d, maxf(deg, d.open_to) if d.open_to > 100.0 else deg)
	var player = load("res://scenes/player.tscn").instantiate()
	lab.add_child(player)
	for i in 5:
		await tree.physics_frame
	player.set_physics_process(false)
	var w = load(WALKER).new(lab, player, p_cell)
	w.thorough = not p_quick
	w.trace_from = p_trace
	w.stairs_only = p_stairs
	var r: Dictionary = w.run()
	lab.queue_free()
	for i in 3:
		await tree.physics_frame
	return r


static func summary(r: Dictionary) -> String:
	var rooms_out := (r.rooms as Array).filter(func(x: Dictionary) -> bool: return not x.reached).map(func(x: Dictionary) -> String: return x.id)
	var uses_out := (r.use_points as Array).filter(func(x: Dictionary) -> bool: return not x.reached).size()
	var stairs_bad := (r.stairs as Array).filter(func(x: Dictionary) -> bool: return not x.up.ok or not x.down.ok).size()
	return "walk %s: %d spots, %d reached; rooms unreached %s; use points unreached %d/%d; stuck %d; narrow doors %d; swings blocked %d; stairs failing %d/%d; %d ms" % [
		r.building, r.spot_count, r.reached_count, rooms_out, uses_out, (r.use_points as Array).size(), (r.stuck as Array).size(),
		(r.doors.narrow as Array).size(), (r.doors.swing_failures as Array).size(), stairs_bad, (r.stairs as Array).size(), r.ms.all]
