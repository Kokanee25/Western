extends "res://experiments/saloon_realism/lighting/take.gd"
## One mounted valley, fixed simulation, cumulative material tests, final clean reset.
const Finish := preload("res://experiments/saloon_realism/variant/finishes.gd")
const Deal := preload("res://experiments/saloon_realism/variant/deal.gd")
const STATES := ["base", "timber", "furniture", "fittings", "dressed", "reset"]
const DETAILS := {
	"bar_room_tables_16h": ["near_table", Vector3(10.01,2.48,11.37), Vector3(9.10,1.72,10.55), 39.0],
	"bar_room_tables_21.5h": ["near_table", Vector3(10.01,2.48,11.37), Vector3(9.10,1.72,10.55), 39.0],
	"bar_room_bar_21.5h": ["service", Vector3(1.60,2.55,9.77), Vector3(2.51,2.15,8.99), 46.0],
}
var surface := Finish.new()


func _signature() -> String:
	# Only compare the same process. Identity matters here, not just the counts.
	var rows := []
	for member: Node3D in b.call("get_members"):
		rows.append([member.get_instance_id(), str(member.transform)])
	for part: Node3D in b.get("kit_props"):
		if is_instance_valid(part):
			rows.append([part.get_instance_id(), str(part.transform), part.get("kit_id")])
	for shape: CollisionShape3D in b.find_children("*", "CollisionShape3D", true, false):
		rows.append([shape.get_instance_id(), str(shape.transform), shape.disabled,
				shape.shape.get_instance_id() if shape.shape else 0])
	return JSON.stringify(rows).sha256_text()


func _capture_series(key: String, h: float, view: Array) -> void:
	_look(view)
	await _settle(24)
	paused = true
	var light := Rig.new()
	light.collect(b, rl._rooms.get(b))
	var initial := light.inventory()
	var label := "balanced" if h == 21.5 else ("wick" if h == 17.6 else "base")
	var light_edits := light.apply(label, h)
	surface.isolate(b)
	await _draw(150 if h == 12.0 else 40)
	var lit := light.inventory()
	var before := _signature()
	var pose := [str(cam.global_transform), cam.fov, h]
	var tray: Node3D
	var row := {"lighting": label, "light_edits": light_edits, "states": {}, "restored": false}
	report.views[key] = row
	for state: String in STATES:
		match state:
			"timber":
				surface.timber(b)
			"furniture":
				surface.furniture(b)
			"fittings":
				surface.fittings(b)
			"dressed":
				tray = Deal.arrange(b)
				row["placed"] = tray.get_meta("placed")
				row["pieces"] = tray.get_meta("pieces")
				for mesh: MeshInstance3D in tray.find_children("*", "MeshInstance3D", true, false):
					surface._metal(mesh)
			"reset":
				surface.restore()
				tray.free()
		await _draw(36)
		var id := state + "--" + key
		_picture(id)
		row.states[state] = surface.counts.duplicate()
		if not surface.held() or not light.held() or light.inventory() != lit:
			faults.append("material or light drift " + id)
		if [str(cam.global_transform), cam.fov, h] != pose:
			faults.append("camera drift " + id)
	surface.reunite()
	await _draw(3)
	light.restore()
	row.restored = before == _signature() and initial == light.inventory() and surface.edits.is_empty()
	if not row.restored:
		faults.append("restore " + key)
	paused = false
	say("Realism 03-06 %s %s %s restored=%s faults=%d" % [key, label, row.states.fittings, row.restored, faults.size()])


func _shoot_plan() -> void:
	report["shots"] = {}
	report["views"] = {}
	report["faults"] = faults
	if take != "copy" or not report.has("rosters"):
		faults.append("Require T1 and mounted copy")
		return
	await _set_method("A")
	var last := -1.0
	for shot: Array in _plan_shots():
		var h := float(shot[4])
		if last != h:
			last = h
			clock.set_time(h)
			rl.redo()
			_recast_shafts()
			await _tick(120)
			await _settle(90)
		var key := "%s_%s_%sh" % [shot[0], shot[1], shot[2]]
		await _capture_series(key, h, shot[3])
		if DETAILS.has(key):
			var extra: Array = DETAILS[key]
			await _capture_series("%s_%sh" % [extra[0], shot[2]], h, extra.slice(1))
	faults.append_array(surface.faults)
	report["complete"] = faults.is_empty() and report.views.size() == 10
