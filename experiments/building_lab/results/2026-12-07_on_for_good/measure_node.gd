extends Node
## B4 (#1638): each lit spec building's fills, RoomLight's default (SPEC_BOUNCE) against its constants.
## godot --headless -s res://experiments/building_lab/results/2026-12-07_on_for_good/run_measure.gd -- --specs=jail,church
## Prints a zone a line: its probe, the constant night and day fills, RoomLight's night and day fills, its lamps.


func _ready() -> void:
	var specs := "doctor,store,saloon_b,undertaker,jail,church,hotel,line_shack,harlan_cabin,harlan_barn"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--specs="):
			specs = a.substr(8)
	await get_tree().process_frame
	for name in specs.split(","):
		await _one(name)
	get_tree().quit(0)


func _one(name: String) -> void:
	var Lab: GDScript = load("res://experiments/building_lab/lab.gd")
	Lab.set(&"spec_path", "res://config/buildings/%s.json" % name)
	var lab: Node3D = Lab.new()
	get_tree().root.add_child(lab)
	Lab.set(&"spec_path", "")
	for i in 3:
		await get_tree().physics_frame
	var rl := RoomLight.new()
	get_tree().root.add_child(rl)
	await get_tree().process_frame
	await RoomLight.settle(get_tree())
	for i in 90:
		await get_tree().physics_frame
		await get_tree().process_frame
	var b: FalseFrontBuilding = lab.get(&"building")
	if b == null or not rl._rooms.has(b):
		print("%-12s no room" % name)
	else:
		var r: RoomLight.Room = rl._rooms[b]
		var lamps := 0
		for l: RoomLight.Lamp in rl._lamps.values():
			if l.room == b:
				lamps += 1
		if r.zones.is_empty():
			print("%-12s no zones (bounce %s), %d lamps" % [name, r.bounce, lamps])
		for z: RoomLight.Zone in r.zones:
			var p := z.probe
			print("%-12s %-16s night %.3f -> %.3f   day %.3f -> %.3f   lamps %d  enclosure %.2f" % [name, p.name,
					z.night_base, float(p.get_meta(&"room_fill_night", -1.0)), z.day_base,
					float(p.get_meta(&"room_fill_day", -1.0)), lamps, float(z.get(&"enclosure") if z.get(&"enclosure") != null else -1.0)])
	rl.queue_free()
	lab.queue_free()
	for i in 3:
		await get_tree().process_frame
