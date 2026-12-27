extends "res://experiments/saloon_realism/tests/bar_study.gd"
## Local continuation of the bar study, starting with the rebuilt counter.
const Dressing := preload("res://experiments/saloon_realism/variant/shelf_dressing.gd")
var dressing := Dressing.new()
const ReturnRoom := preload("res://experiments/saloon_realism/variant/return_room.gd")
const TARNISH := preload("res://experiments/saloon_realism/variant/tarnish.gdshader")
var returns := ReturnRoom.new()
var max_error := 0.0


func _install_bar(plan: Dictionary) -> void:
	super._install_bar(plan)
	returns.build(plan)
	dressing.prepare(bottles_new)
	dressing.apply(true)
	print("STOCK layout ",dressing.report())
	dressing.apply(false)
	_switch("new")
	_switch("old")

	if mode == "check":
		returns.model.free()


func _projection() -> void:
	assert(is_equal_approx(cam.position.x+observer.position.x, 2.0*plane_x))
	assert(is_equal_approx(cam.fov,observer.fov))
	var size := Vector2(root.size)
	for offset in [Vector2(0.22,0.37),Vector2(0.50,0.50),Vector2(0.79,0.60)]:
		var ray := cam.project_ray_normal(offset*size)
		var hit := cam.position + ray * ((plane_x-cam.position.x)/ray.x)
		var observed := observer.unproject_position(hit)/Vector2(mirror.size)
		var target := Vector2(1.0-offset.x,offset.y)
		var err := ((observed-target)*size).length()
		max_error = maxf(max_error,err)
		assert(err < 0.02)


func _state(tag: String) -> void:
	var changed := tag == "new" or tag == "hero"
	dressing.apply(changed or tag == "shelf")
	returns.apply(changed,hour)
	silver.shader = TARNISH if changed else SILVER
	silver.set_shader_parameter("scuff",load(OAK+"rough.jpg"))
	silver.set_shader_parameter("reflected",mirror.get_texture())


func _stock_sequence(angle: String, t: float) -> void:
	for step in ["07","08","09"]:
		_change(step,t)
	var pose := cam.global_transform
	var lights_before := rig.inventory()
	var reflected_pose := observer.global_transform
	var initial_exposure := cam.environment.tonemap_exposure
	for tag in ["old","shelf","new","reset","before","hero"]:
		if mode == "preview" and tag != "hero":
			continue
		root.use_taa = tag in ["before","hero"]
		_state(tag)
		await _render_frame(angle+"-"+tag,17 if root.use_taa else 8)
		_projection()
		assert(cam.global_transform == pose and observer.global_transform == reflected_pose)
		assert(lights_before == rig.inventory() and probe.cull_mask == 1)
		assert(cam.environment.tonemap_exposure == initial_exposure)
	root.use_taa = false
	_state("reset")
	_change("reset",0.0)


func _series() -> void:
	if dest.is_empty() or DirAccess.make_dir_recursive_absolute(dest)!=OK or not _enough_space():
		errors.append("output blocked")
		return
	_setup_set()
	returns.install(stage,cam,observer,pane)
	var aisle := _source(Vector3(4.90,1.32,8.39),Color("ecd7b3"),1.65,5.3,0)
	aisle.shadow_enabled = false
	aisle.light_specular = 0.37
	aisle.light_volumetric_fog_energy = 0.0
	var last := 0.0
	for angle: String in ["service","stock","dusk","sash","front"]:
		var next := 21.5 if angle == "service" else (12.0 if angle == "front" else 17.6)
		# Capture the same probe as bar09-c before switching to the rebuilt bar.
		_switch("old")
		if angle == "sash":
			_aim(Vector3(2.04,1.672,10.19),Vector3(0.25,1.651,10.068),23.1)
		else:
			_place(angle)
		aisle.visible = angle == "front"
		if last != next:
			await _hour(next)
			last = next
		_switch("new")
		await _stock_sequence(angle,0.44 if next == 17.6 else 2.30)
		if not _enough_space():
			break
	_switch("reset")
	returns.restore()
	for lamp in draft:
		lamp.restore()
	_return_light(false)
	assert(rig.held() and study.faults.is_empty())
	rig.restore()
	assert(rig.inventory()==baseline and cam.environment == original)
	silver.set_shader_parameter("reflected",null)
	mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	probe.free()
	mirror.free()
	for tick in 3:
		await process_frame
	var values := dressing.report()
	values["max_projection_error_px"] = max_error
	var file := FileAccess.open(dest.path_join("geometry.json"),FileAccess.WRITE)
	if file == null:
		errors.append("geometry report")
	else:
		file.store_string(JSON.stringify(values,"  ")+"\n")
		file.close()
	print("STOCK restored, maximum projection error ",max_error," px")
