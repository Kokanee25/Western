extends "res://experiments/saloon_realism/tests/take79.gd"
## The same camera path, lighting and actor as the 09 study. No scene is saved.
const Cabinet := preload("res://experiments/saloon_realism/variant/cabinet.gd")
const Counter := preload("res://experiments/saloon_realism/variant/counter_front.gd")
const Stock := preload("res://experiments/saloon_realism/variant/barrel_stock.gd")
const ANGLES := ["service", "rye", "stock", "dusk", "front"]
var oakwork := Node3D.new()
var bottles_new := Node3D.new()
var stock := Stock.new()
var old_bar := []
var old_stock := []
var checks := 0


func _member(part: Dictionary, at: Vector3, turn: Basis) -> void:
	var first := stage.get_child_count()
	super._member(part,at,turn)
	for i in range(first,stage.get_child_count()):
		old_bar.append(stage.get_child(i))


func _study_prop(parent: Node3D, kind: String, at: Vector3, yaw: float, version := 0) -> void:
	super._study_prop(parent,kind,at,yaw,version)
	if not Stock.TYPES.has(kind):
		return
	var old := parent.get_child(-1) as Node3D
	old_stock.append(old)
	var featured := is_equal_approx(at.y,BAR)
	var obj := stock.make(kind,featured)
	bottles_new.add_child(obj)
	obj.position = old.position
	# The shelf labels face the aisle. Roll a few round bottles towards
	# the wall. Keep the original flat flask and square case clearances.
	var offset := old_stock.size()
	var angle := yaw if yaw > 30.0 else 90.0
	if kind in ["liquor_quart","liquor_quart_flint","beer_bottle"]:
		angle += 15.0*sin(1.231*offset)+7.0*sin(3.86*offset)
		if offset%6 == 4:
			angle -= 108.0
	obj.rotation.y = deg_to_rad(78.0 if featured else angle)
	var shape := AABB()
	var first := true
	for draw: MeshInstance3D in obj.get_children():
		var bounds := draw.transform * draw.get_aabb()
		shape = bounds if first else shape.merge(bounds)
		first = false
	assert(is_equal_approx(obj.position.y, at.y) and absf(shape.position.y)<0.0001)
	assert((shape.size-stock.sizes[kind]).length()<0.002)
	checks += 1


func _install_bar(plan: Dictionary) -> void:
	stage.add_child(oakwork)
	stage.add_child(bottles_new)
	super._install_bar(plan)
	var cabinet := Cabinet.new()
	cabinet.install(oakwork,plan,silver)
	var front := Counter.new()
	front.build(oakwork,plan)
	assert(is_equal_approx(cabinet.plane_x,plane_x) and cabinet.panes == panes)
	assert(front.sections == 2 and old_stock.size() == 83 and checks == old_stock.size())
	assert(oakwork.find_children("*","CollisionObject3D",true,false).is_empty())
	assert(bottles_new.find_children("*","CollisionObject3D",true,false).is_empty())
	print("BAR checked ",checks," containers ",stock.counts," labels ",stock.labels.cache.size())
	_switch("old")


func _switch(state: String) -> void:
	var original_room := state in ["old","reset"]
	for member: Node3D in old_bar:
		member.visible = original_room
	for bottle: Node3D in old_stock:
		bottle.visible = state != "new"
	oakwork.visible = not original_room
	bottles_new.visible = state == "new"
	for i in old_stock.size():
		var draw := bottles_new.get_child(i) as Node3D
		assert(draw.global_position.is_equal_approx(old_stock[i].global_position))
		assert(draw.is_visible_in_tree() != old_stock[i].is_visible_in_tree())


func _place(angle: String) -> void:
	match angle:
		"service": _shot("bar")
		"dusk": _shot("dusk")
		"rye":
			_aim(Vector3(3.59,1.346,8.988),Vector3(2.58,1.272,9.19),31.8)
		"front":
			_aim(Vector3(5.92,1.36,10.46),Vector3(1.80,1.27,8.43),46.0)
		"stock":
			_aim(Vector3(1.527,1.709,10.777),Vector3(0.29,1.658,10.056),27.8)


func _bar(wood: ShaderMaterial) -> void:
	if mode != "check":
		await super._bar(wood)
		return
	# Headless integration check of the two furniture sets and stock locations.
	stage.add_child(room)
	stage.add_child(bottles)
	top_mat = wood
	_install_bar(JSON.parse_string(FileAccess.get_file_as_string(PLAN)))
	for step in ["old","wood","new","reset"]:
		_switch(step)
	# In this path the inherited camera and key never entered the scene tree.
	observer.free()
	mirror.free()
	key.free()
	print("BAR PASS pivots, dimensions, mirror planes, toggles and no collision additions")


func _series() -> void:
	if dest.is_empty() or DirAccess.make_dir_recursive_absolute(dest)!=OK or not _enough_space():
		errors.append("output blocked")
		return
	_setup_set()
	# Supply broad return light from the missing customer room in the full
	# cabinet view. Keep it fixed across the entire four-state sequence.
	var aisle := _source(Vector3(4.90,1.32,8.39),Color("ecd7b3"),1.65,5.3,0)
	aisle.shadow_enabled = false
	aisle.light_specular = 0.37
	aisle.light_volumetric_fog_energy = 0.0
	_place("service")
	var last := 0.0
	for angle: String in ANGLES:
		var next := 21.5 if angle in ["service","rye"] else (17.6 if angle in ["stock","dusk"] else 12.0)
		_switch("old")
		_place(angle)
		aisle.visible = angle == "front"
		if last != next:
			await _hour(next)
			last = next
		var t := 0.44 if angle in ["stock","dusk"] else 2.30
		for step in ["07","08","09"]:
			_change(step,t)
		var pose := cam.global_transform
		var lights_before := rig.inventory()
		root.use_taa = false
		if mode == "full":
			for step in ["old","wood","new","reset"]:
				_switch(step)
				await _render_frame(angle+"-"+step,8)
				assert(cam.global_transform == pose and lights_before == rig.inventory())
		_switch("new")
		root.use_taa = true
		await _render_frame(angle+"-hero",18)
		root.use_taa = false
		_change("reset",0)
		if not _enough_space():
			break
	_switch("reset")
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
	print("BAR restored")
