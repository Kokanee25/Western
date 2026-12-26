extends RefCounted
## Local smoke, lit by the existing fixtures. Never edit the room's WorldEnvironment.
const HAZE := preload("res://experiments/saloon_realism/variant/haze.gdshader")
const MOTES := preload("res://experiments/saloon_realism/variant/motes.gdshader")
var camera: Camera3D
var saved: Environment
var bank: Node3D
var fog := ShaderMaterial.new()
var dust := ShaderMaterial.new()


func install(cam: Camera3D, hour: float, floor_space := Transform3D.IDENTITY) -> void:
	assert(not is_instance_valid(bank))
	camera = cam
	saved = camera.environment
	var source := saved if saved else camera.get_world_3d().environment
	var sky := source.duplicate() as Environment if source else Environment.new()
	camera.environment = sky
	sky.volumetric_fog_enabled = true
	sky.volumetric_fog_length = 20.0
	sky.volumetric_fog_temporal_reprojection_enabled = false
	sky.volumetric_fog_anisotropy = 0.32
	sky.volumetric_fog_density = 0.0
	sky.volumetric_fog_ambient_inject = 0.38
	sky.volumetric_fog_sky_affect = 0.0
	bank = Node3D.new()
	camera.get_parent().add_child(bank)
	bank.top_level = true
	bank.global_transform = floor_space
	var volume := FogVolume.new()
	volume.size = Vector3(12.65,5.90,13.42)
	volume.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	volume.position = volume.size/2
	fog.shader = HAZE
	fog.set_shader_parameter("mass", 0.029 if hour >= 18.0 else 0.016)
	volume.material = fog
	bank.add_child(volume)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.005,0.005)
	dust.shader = MOTES
	quad.material = dust
	var grains := MultiMesh.new()
	grains.transform_format = MultiMesh.TRANSFORM_3D
	grains.mesh = quad
	grains.instance_count = 1750
	var random := RandomNumberGenerator.new()
	random.seed = 7907
	for i in grains.instance_count:
		var p := Vector3(random.randf_range(0.2,12.4), random.randf_range(0.6,3.45),
				random.randf_range(0.25,13.18))
		grains.set_instance_transform(i, Transform3D(Basis.IDENTITY,p))
	var flecks := MultiMeshInstance3D.new()
	flecks.multimesh = grains
	flecks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flecks.extra_cull_margin = 0.25
	bank.add_child(flecks)
	sample(0)


func sample(seconds: float) -> void:
	for mat in [dust,fog]:
		mat.set_shader_parameter("seconds",seconds)


func restore() -> void:
	if is_instance_valid(bank):
		bank.free()
	if is_instance_valid(camera):
		camera.environment = saved
	camera = null
	saved = null
