extends "res://experiments/saloon_realism/capture.gd"
## Reuse the frozen baseline's valley launcher, overlay, seven cameras and private T1 setup.
const Rig := preload("res://experiments/saloon_realism/lighting/rig.gd")
const PAN_FRAMES := 120
var faults: Array[String] = []


func _draw(count: int) -> void:
	for i in count:
		await process_frame


func _picture(key: String) -> void:
	var frame := vp.get_texture().get_image()
	if frame.save_png(out_dir.path_join(key + ".png")) != OK:
		faults.append("image " + key)
	report.shots[key] = _measures(frame)
	var roster := T1.roster(self)
	report.rosters[key] = roster.ids
	if not roster.wrong.is_empty() or roster.ids.is_empty():
		faults.append("cast " + key)


func _light_pan(v: Array, key: String) -> void:
	var dir := out_dir.path_join("motion").path_join(key)
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		faults.append("pan directory")
		return
	for i in PAN_FRAMES:
		_look(v)
		cam.rotate_y(deg_to_rad(lerpf(-12.0, 12.0, smoothstep(0.0, 119.0, float(i)))))
		await _draw(26 if i == 0 else 2)
		if vp.get_texture().get_image().save_png(dir.path_join("%04d.png" % i)) != OK:
			faults.append("pan " + key)
			return
	_look(v)


func _shoot_plan() -> void:
	report["shots"] = {}
	report["sources"] = {}
	report["cameras"] = {}
	report["applied"] = {}
	report["faults"] = faults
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
		_look(shot[3])
		await _settle(24)
		# The first control image at noon was previously susceptible to cold pipelines.
		# Keep that first read, then draw the same pose again before any intervention.
		paused = true
		var rig := Rig.new()
		rig.collect(b, rl._rooms.get(b))
		var initial := rig.inventory()
		report.sources[key] = initial
		report.cameras[key] = [str(cam.global_transform), cam.fov, h]
		if h == 12.0:
			_picture("cold--" + key)
			await _draw(150)
		var labels := Rig.cases(h) if take == "copy" else ["base", "reset"]
		for label: String in labels:
			var id := label + "--" + key
			report.applied[id] = rig.apply(label, h)
			await _draw(36)
			_picture(id)
			if take == "copy" and h == 21.5 and label in Rig.PANS:
				await _light_pan(shot[3], id)
			if not rig.held():
				faults.append("light drift " + id)
			rig.restore()
			if rig.inventory() != initial or str(cam.global_transform) != report.cameras[key][0]:
				faults.append("reset " + id)
		paused = false
		say("Realism 02 %s %s, %d states, %d faults" % [take, key, labels.size(), faults.size()])
	report["complete"] = faults.is_empty() and report.cameras.size() == 7
