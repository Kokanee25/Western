extends SceneTree
const Air := preload("res://experiments/saloon_realism/variant/air.gd")
const Grade := preload("res://experiments/saloon_realism/variant/grade.gd")


func _initialize() -> void:
	_check.call_deferred()


func _check() -> void:
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.position = Vector3(4,2,9)
	cam.look_at(Vector3(1,1.5,8))
	cam.current = true
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.tonemap_exposure = 0.77
	root.add_child(world)
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.position = Vector3(1,1.5,8)
	root.add_child(box)
	var light := OmniLight3D.new()
	light.position = Vector3(2.5,1.83,8)
	root.add_child(light)
	var count := root.get_child_count()
	var air := Air.new()
	var grade := Grade.new()
	for h in [12.0,17.6,21.5]:
		var original: Environment = null if h == 12.0 else world.environment
		cam.environment = original
		air.install(cam,h)
		air.sample(2.3)
		var raised := cam.environment
		assert(raised != world.environment and raised.volumetric_fog_enabled)
		grade.install(cam,h)
		assert(cam.environment != raised and cam.environment.adjustment_enabled)
		assert(is_equal_approx(cam.environment.tonemap_exposure,0.77))
		var ramp: Image = cam.environment.adjustment_color_correction.get_image()
		for i in range(1,256):
			var a := ramp.get_pixel(i-1,0)
			var b := ramp.get_pixel(i,0)
			assert(b.r>=a.r and b.g>=a.g and b.b>=a.b)
		for tick in 5:
			await process_frame
		grade.restore()
		assert(cam.environment == raised)
		air.restore()
		assert(cam.environment == original and root.get_child_count() == count)
		assert(not world.environment.adjustment_enabled and not world.environment.volumetric_fog_enabled)
	print("AIR PASS inherited and explicit environments, monotone grades, three restores")
	quit()
