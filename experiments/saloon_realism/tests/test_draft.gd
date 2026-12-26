extends SceneTree
const Study := preload("res://experiments/saloon_realism/variant/lamps.gd")
const Draft := preload("res://experiments/saloon_realism/variant/draft.gd")


func _initialize() -> void:
	_test.call_deferred()


func _test() -> void:
	var study := Study.new()
	var pair: Array[Draft] = []
	for i in 2:
		var mount := Node3D.new()
		root.add_child(mount)
		mount.position.x = 4.4*i
		var mesh := MeshInstance3D.new()
		mesh.name = "Chimney"
		mount.add_child(mesh)
		var light := OmniLight3D.new()
		light.light_energy = 0.42
		mount.add_child(light)
		pair.append(Draft.new(study.install(mount, &"oil_lamp", true), light, float(i)))
	study.set_handled(true)
	assert(pair[0].glass.material_override == pair[1].glass.material_override)
	for i in 240:
		for lamp in pair:
			lamp.sample(i/24.0)
			var ratio := lamp.light.light_energy/lamp.energy
			assert(ratio >= 0.9299 and ratio <= 1.0701)
			assert(is_equal_approx(ratio, lamp.glass.get_instance_shader_parameter("output_scale")))
			assert(is_equal_approx(ratio, lamp.flame.get_instance_shader_parameter("output_scale")))
			var lean: Vector2 = lamp.flame.get_instance_shader_parameter("tip_offset")
			assert(lean.length() < 0.006)
	pair[0].sample(1.5)
	var reference := pair[0].light.light_energy
	var other := pair[1].light.light_energy
	pair[0].extinguish()
	assert(not pair[0].flame.visible and pair[0].light.light_energy == 0)
	assert(pair[0].glass.get_instance_shader_parameter("output_scale") == 0.0)
	assert(pair[1].light.light_energy == other and pair[1].flame.visible)
	pair[0].sample(1.5)
	assert(reference == pair[0].light.light_energy)
	for lamp in pair:
		lamp.restore()
		assert(lamp.flame.visible and lamp.light.light_energy == lamp.energy)
	study.restore()
	assert(study.faults.is_empty())
	print("DRAFT PASS 480 samples, isolation, replay, reset")
	quit()
