extends "res://experiments/saloon_realism/tests/service.gd"
## Matched local controls, portraits and motion. The room and the actor stay in
## memory for the whole test. No recording while a pass is being installed.
const Air := preload("res://experiments/saloon_realism/variant/air.gd")
const Person := preload("res://experiments/saloon_realism/variant/performance.gd")
const Grade := preload("res://experiments/saloon_realism/variant/grade.gd")
const SHOTS := {"bar":21.5, "portrait":21.5, "dusk":17.6, "day":12.0}
var air := Air.new()
var performance := Person.new()
var grade := Grade.new()
var key := SpotLight3D.new()
var pane := StandardMaterial3D.new()
var practicals: Array = []
var probe: ReflectionProbe
var original: Environment
var hour := 21.5
var eyes := {}
var glint: OmniLight3D
var focus := CameraAttributesPractical.new()


func _setup_set() -> void:
	study.set_handled(true)
	_return_light(true)
	original = cam.environment
	assert(cam.attributes == null)
	focus.dof_blur_far_enabled = true
	focus.dof_blur_far_distance = 1.97
	focus.dof_blur_far_transition = 0.82
	for part: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		var label := String(part.name).to_lower()
		if label.contains("eye") and not label.contains("brow") and not label.contains("lash"):
			eyes[part] = part.layers
	assert(eyes.size() == 1)
	for child in stage.get_children():
		if child is ReflectionProbe:
			probe = child
		if child is OmniLight3D and child.visible and child not in rig.groups.bar and child not in reflected_light:
			practicals.append([child, child.light_energy])
	# Window and sash return a patch of sky to the mirror. The narrow bars
	# interrupt the angled daylight key on both sides of every comparison.
	pane.albedo_color = Color("354151")
	pane.emission_enabled = true
	pane.emission = Color("b1caef")
	_block(Vector3(7.14,1.91,9.74),Vector3(0.05,1.77,1.63),pane)
	for z in [8.92,9.33,9.74,10.15,10.56]:
		_oak(Vector3(7.08,1.91,z),Vector3(0.065,1.88,0.047),Color("655142"))
	for y in [1.01,1.94,2.81]:
		_oak(Vector3(7.06,y,9.74),Vector3(0.084,0.056,1.76),Color("4d3628"))
	var trim := _flat(Color("4a3224"))
	for z in [6.22,6.59,6.96,7.33]:
		_block(Vector3(4.82,2.74,z),Vector3(0.047,1.5,0.028),trim)
	_block(Vector3(4.82,2.92,6.76),Vector3(0.047,0.037,1.42),trim)
	stage.add_child(key)
	key.position = Vector3(6.12,3.62,6.11)
	key.look_at(Vector3(0.80,1.26,9.36))
	key.spot_range = 10.0
	key.spot_attenuation = 0.54
	key.spot_angle = 18.0
	key.spot_angle_attenuation = 0.57
	key.light_specular = 0.39
	key.light_volumetric_fog_energy = 2.4
	key.shadow_enabled = true
	key.shadow_bias = 0.017
	key.shadow_normal_bias = 0.33
	key.shadow_blur = 2.2


func _hour(value: float) -> void:
	hour = value
	var day := hour < 17
	var night := hour >= 18
	var sky := original
	sky.ambient_light_energy = 0.135 if night else (0.39 if day else 0.218)
	sky.ambient_light_color = Color("c0cde2") if night else Color("b8d2ed")
	pane.emission_energy_multiplier = 0.058 if night else (1.65 if day else 0.8)
	key.visible = not night
	key.light_color = Color("fff3df") if day else Color("ffb675")
	key.light_energy = 3.9 if day else 2.78
	for row: Array in practicals:
		var fixture := row[0] as OmniLight3D
		fixture.light_energy = row[1] * (1.0 if night else (0.32 if day else 0.59))
	for lamp in draft:
		if day:
			lamp.extinguish()
		else:
			lamp.restore()
	_return_light(not day)
	# Rebuild the frozen environment reflection only at an hour boundary.
	var updated := probe.duplicate() as ReflectionProbe
	probe.free()
	probe = updated
	stage.add_child(probe)
	for tick in 22:
		await process_frame


func _travel(t: float) -> void:
	var u := t*t*(3.0-2.0*t)
	var eye := Vector3(4.07,1.52,9.25).lerp(Vector3(2.98,1.574,9.30),u)
	var to := Vector3(2.3,1.39,9.30).lerp(Vector3(1.25,1.534,8.84),u)
	_aim(eye, to, lerpf(29.2,19.5,u))


func _shot(label: String) -> void:
	match label:
		"portrait": _travel(1.0)
		"bar": _travel(0.0)
		"dusk":
			_aim(Vector3(3.88,1.506,9.91),Vector3(1.93,1.363,9.29),31.5)
		"day":
			_aim(Vector3(3.66,1.54,8.36),Vector3(1.81,1.408,8.94),32.0)


func _portrait_focus(progress: float) -> void:
	# Keep the transparent lamp sharp until it has left the shot. Focus on
	# the eyes as the camera clears the counter and approaches the subject.
	var amount := smoothstep(0.68,0.96,progress)
	focus.dof_blur_amount = 0.155 * amount
	cam.attributes = focus if amount > 0 else null


func _change(step: String, t: float) -> void:
	match step:
		"07":
			air.install(cam,hour)
			air.sample(t)
		"08":
			if not performance.install(actor) or performance.changed_count() == 0:
				errors.append("character setup")
				return
			performance.sample(t)
			print("TAKE appearance ",performance.changed_count()," surfaces, crown ",performance._cards.size())
			for eye in eyes:
				eye.layers = eyes[eye] | 16
			# A small reflected source on the cornea. Keep its light out of
			# the surrounding skin, cloth, shadows and atmospheric scattering.
			glint = _source(Vector3(2.28,1.91,9.19),Color("ffe2bc"),0.082,2.32,0.0)
			glint.light_specular = 1.75
			glint.light_cull_mask = 16
			glint.light_volumetric_fog_energy = 0.0
			glint.shadow_enabled = false
		"09":
			grade.install(cam,hour)
		"reset":
			cam.attributes = null
			if is_instance_valid(glint):
				glint.free()
			for eye in eyes:
				eye.layers = eyes[eye]
			grade.restore()
			performance.restore()
			air.restore()
			assert(cam.environment == original)


func _enough_space() -> bool:
	var d := DirAccess.open(dest)
	if not d:
		return false
	var free := d.get_space_left()
	if free > 0 and free < 14000000000:
		errors.append("space guard")
		return false
	return true


func _still(label: String) -> void:
	_shot(label)
	var pose := cam.global_transform
	var field := rig.inventory()
	var t := 0.44 if label == "dusk" else 2.30
	root.use_taa = false
	if mode != "preview":
		for step in ["06","07","08","09","reset"]:
			_change(step,t)
			if step == "09" and label == "portrait":
				_portrait_focus(1.0)
			await _render_frame(label+"-"+step,8)
			assert(cam.global_transform == pose and rig.inventory() == field)
	root.use_taa = true
	for step in ["07","08","09"]:
		_change(step,t)
	if label == "portrait":
		_portrait_focus(1.0)
	await _render_frame(label+"-hero",16)
	_change("reset",0)
	root.use_taa = false

func _record(tag: String) -> void:
	_travel(0.0)
	root.use_taa = true
	if tag == "09":
		for step in ["07","08","09"]:
			_change(step,0.0)
	for tick in 18:
		await process_frame
	var movie := FileAccess.open(dest.path_join(tag+".mjpg"),FileAccess.WRITE)
	if not movie:
		errors.append("stream unavailable")
		return
	var count := 0
	for i in FRAMES:
		var t := float(i)/FPS
		_travel(float(i)/(FRAMES-1))
		for lamp in draft:
			lamp.sample(t)
		_return_light(true)
		if tag == "09":
			air.sample(t)
			performance.sample(t)
			_portrait_focus(float(i)/(FRAMES-1))
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var buf := image.save_jpg_to_buffer(0.93)
		if i%24 == 0 and not _enough_space():
			break
		if buf.is_empty() or movie.get_position()+buf.size() > 32*1024*1024 or not movie.store_buffer(buf):
			errors.append("frame write failed")
			break
		count += 1
	movie.close()
	for lamp in draft:
		lamp.restore()
	_return_light(true)
	if tag == "09":
		_change("reset",0)
	root.use_taa = false
	print("TAKE ",tag," frames ",count)
	if count != FRAMES:
		errors.append("incomplete movie")


func _series() -> void:
	if dest.is_empty() or DirAccess.make_dir_recursive_absolute(dest) != OK or not _enough_space():
		errors.append("output blocked")
		return
	_setup_set()
	_shot("bar")
	for label: String in SHOTS:
		if not _enough_space() or not errors.is_empty():
			break
		if label != "portrait":
			await _hour(SHOTS[label])
		await _still(label)
		if label == "portrait" and mode == "pair":
			for tag in ["06","09"]:
				if _enough_space() and errors.is_empty():
					await _record(tag)
	for lamp in draft:
		lamp.restore()
	_return_light(false)
	assert(rig.held() and study.faults.is_empty())
	rig.restore()
	assert(rig.inventory() == baseline and cam.environment == original)
	silver.set_shader_parameter("reflected",null)
	mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	probe.free()
	mirror.free()
	for tick in 3:
		await process_frame
	print("TAKE restored")
