extends "res://experiments/saloon_realism/materials/lamp_take.gd"
## Keep the dressed, worn-lamp reference fixed. Only the three new passes
## accumulate. All five stills share one frozen simulation and camera.
const AirPass := preload("res://experiments/saloon_realism/variant/air.gd")
const PersonPass := preload("res://experiments/saloon_realism/variant/performance.gd")
const GradePass := preload("res://experiments/saloon_realism/variant/grade.gd")
const STEPS := ["reference", "air", "people", "grade", "reset"]


func _shoot_plan() -> void:
	var args := OS.get_cmdline_user_args()
	var ready: bool = args.has("--quick") and args.has("--handled") and take == "copy" \
			and report.get("cast", {}).get("model") == String(T1.MODEL) \
			and not str(report.cast.get("glb", "")).is_empty() and not str(report.cast.get("looks", "")).is_empty()
	if ready:
		await super._shoot_plan()
	else:
		report["complete"] = false
		push_error("Use the mounted quick plan, T1 and worn lamps")
	# The inherited shot check compares exact rosters in memory. Drop both the
	# roster and private asset details before the bakeoff writes report.json.
	report["matched_cast"] = ready and report.get("complete", false)
	report.erase("rosters")
	report.erase("cast")


func _people() -> Array:
	var applied := []
	for person in get_nodes_in_group(&"people"):
		if not person is Node3D or not "person_id" in person or person.get("person_id") == &"player":
			continue
		if not "body_model" in person or person.get("body_model") != T1.MODEL:
			continue
		var treatment := PersonPass.new()
		# Keep all in-game bone transforms and job poses intact.
		if treatment.install(person, false):
			applied.append(treatment)
		else:
			treatment.restore()
	return applied


func _capture_series(key: String, h: float, view: Array) -> void:
	_look(view)
	await _settle(24)
	paused = true
	var light := Rig.new()
	light.collect(b, rl._rooms.get(b))
	var initial := light.inventory()
	var label := "balanced" if h == 21.5 else ("wick" if h == 17.6 else "base")
	var edits := light.apply(label, h)
	surface.isolate(b)
	await _draw(150 if h == 12.0 else 40)
	var lit := light.inventory()
	var original := _signature()
	var pose := cam.global_transform
	var fov := cam.fov
	var environment := cam.environment
	var attributes := cam.attributes
	surface.timber(b)
	surface.furniture(b)
	surface.fittings(b)
	var tray := Deal.arrange(b)
	for mesh: MeshInstance3D in tray.find_children("*", "MeshInstance3D", true, false):
		surface._metal(mesh)
	_apply_revision()
	var dressed := _signature()
	var row := {"lighting": label, "light_edits": edits, "restored": false,
			"placed": tray.get_meta("placed"), "pieces": tray.get_meta("pieces"),
			"oil_lamps": int(revision.counts.get(&"oil_lamp", 0)), "treated": 0}
	report.views[key] = row
	var air := AirPass.new()
	var people := []
	var grade := GradePass.new()
	for step: String in STEPS:
		match step:
			"air":
				air.install(cam, h, b.global_transform * Transform3D(Basis.IDENTITY, Vector3(0,0.95,0)))
				air.sample(1.0)
			"people":
				people = _people()
				row.treated = people.size()
				if people.is_empty():
					faults.append("No supported character surfaces " + key)
			"grade":
				grade.install(cam, h)
			"reset":
				grade.restore()
				for person in people:
					person.restore()
				air.restore()
		await _draw(36)
		var id := step + "--" + key
		_picture(id)
		if not surface.held() or not light.held() or light.inventory() != lit:
			faults.append("Material or light drift " + id)
		if cam.global_transform != pose or cam.fov != fov or _signature() != dressed:
			faults.append("Camera or physics drift " + id)
		if report.rosters[id] != report.rosters["reference--" + key]:
			faults.append("Cast drift " + id)
	revision.restore()
	surface.restore()
	tray.free()
	surface.reunite()
	await _draw(3)
	light.restore()
	row.restored = original == _signature() and initial == light.inventory() and surface.edits.is_empty() \
			and cam.environment == environment and cam.attributes == attributes \
			and b.find_children("LampStudy05", "Node3D", true, false).is_empty()
	if not row.restored:
		faults.append("Scene restore " + key)
	paused = false
	say("Realism 07-09 %s %s restored=%s faults=%d" % [key, label, row.restored, faults.size()])
