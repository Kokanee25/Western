extends "res://experiments/saloon_realism/tests/test_lamps.gd"
## Local lighting fixture. The cast comes from a supplied GLB outside this
## imported project. Never package the actor or save the assembled scene.
const BAR := 1.095
const NEAR := Vector3(-0.235, BAR, -0.055)
var actor: Node3D
var skeleton: Skeleton3D
var lantern: Node3D
var figure_lamp: OmniLight3D
var room := Node3D.new()
var bottles := Node3D.new()
var daylight := []
var location := ""
var mode := "study"
var wall_wood: ShaderMaterial
var dress: Node3D
var errors: Array[String] = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--actor="):
			location=arg.trim_prefix("--actor=")
		if arg.begins_with("--mode="):
			mode=arg.trim_prefix("--mode=")
	super._initialize()


func _figure() -> bool:
	if not FileAccess.file_exists(location):
		return false
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	# Load the private source in memory. No extracted textures or imported copy.
	state.handle_binary_image = GLTFState.HANDLE_BINARY_EMBED_AS_UNCOMPRESSED
	if doc.append_from_file(location,state)!=OK:
		return false
	actor = doc.generate_scene(state) as Node3D
	if not actor:
		return false
	stage.add_child(actor)
	actor.position=Vector3(0.205,0.03,-0.702)
	actor.rotation.y=PI-0.36
	var found := actor.find_children("*","Skeleton3D",true,false)
	if found.size()!=1:
		return false
	skeleton=found[0]
	print("COUNTER actor loaded ",actor.find_children("*","MeshInstance3D",true,false).size()," meshes")
	return true


func _block(at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size=size
	return _piece(box,at,mat)


func _source(at: Vector3, tint: Color, power: float, reach: float, area: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position=at
	light.light_color=tint
	light.light_energy=power
	light.omni_range=reach
	light.omni_attenuation=1.67
	light.light_size=area
	light.shadow_enabled=true
	light.shadow_bias=0.029
	light.shadow_normal_bias=0.55
	stage.add_child(light)
	return light


func _oak(at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var mat := _flat(tint,0.52)
	mat.albedo_texture=load(OAK+"albedo.jpg")
	mat.uv1_scale=Vector3(size.x*0.8+0.1,size.y*0.8+0.08,1)
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _block(at,size,mat)


func _backbar() -> void:
	var oak := Color("8f6347")
	var trim := Color("60391d")
	for i in range(-20,21):
		var x := float(i)*0.184
		if x>0.86 and x<1.91:
			continue
		var plank := _piece(_plank(fposmod(i*0.217,1.0)),Vector3(x,0,-2.57),wall_wood)
		plank.rotation.z=PI*0.5
	var pane := _flat(Color("303b46"))
	pane.emission_enabled=true
	pane.emission=Color("b4cbd9")
	pane.emission_energy_multiplier=1.2
	daylight.append(pane)
	_block(Vector3(1.38,1.76,-2.61),Vector3(1.09,1.8,0.025),pane)
	for y in [0.87,1.48,2.08,2.65]:
		_oak(Vector3(1.38,y,-2.54),Vector3(1.15,0.044,0.072),trim)
	for i in 4:
		_oak(Vector3(0.83+float(i)*0.37,1.75,-2.54),Vector3(0.045,1.8,0.074),trim)
	for i in 2:
		var center := 0.104-float(i)*1.39
		_oak(Vector3(center,1.65,-2.53),Vector3(1.34,1.86,0.055),Color("58351e"))
		for k in range(-1,2,2):
			var x := center+k*0.673
			_oak(Vector3(x,1.67,-2.31),Vector3(0.085,1.79,0.30),oak)
			_oak(Vector3(x,1.67,-2.15),Vector3(0.055,1.79,0.049),trim)
			_oak(Vector3(x,2.32,-2.16),Vector3(0.136,0.064,0.090),oak)
		for y in [0.95,1.355,1.76,2.165,2.556]:
			_oak(Vector3(center,y-0.018,-2.333),Vector3(1.31,0.036,0.31),oak)
			_oak(Vector3(center,y-0.046,-2.18),Vector3(1.32,0.026,0.046),trim)
			if y>2.2:
				continue
			for k in 10:
				var seed1 := i*143+k*3+int(y*12)
				if seed1%7==1 or seed1%5==0:
					continue
				var offset := Vector3((k-4.5)*0.117,0,0.042*cos(seed1*2.0))
				_study_prop(bottles,"beer_bottle" if k%3 else "liquor_quart",Vector3(center,y,-2.318)+offset,float(seed1*41),seed1%4)
		_oak(Vector3(center,2.56,-2.309),Vector3(1.39,0.15,0.385),oak)
		_oak(Vector3(center,2.639,-2.31),Vector3(1.41,0.04,0.424),trim)
	_oak(Vector3(-0.62,0.477,-2.335),Vector3(2.79,0.946,0.46),trim)
	_source(Vector3(-1.46,1.76,-1.73),Color("ffae65"),0.135,1.9,0.16)
	_source(Vector3(0.71,2.22,-2.02),Color("ffbd7c"),0.095,1.53,0.16)


func _setup_counter(wood: ShaderMaterial) -> void:
	for light in stage.get_children():
		if light is Light3D:
			light.visible=false
	stage.add_child(room)
	stage.add_child(bottles)
	wall_wood=finish.wood_finish(wood)
	_backbar()
	var counter := wood.duplicate() as ShaderMaterial
	counter.set_shader_parameter("furniture",1.0)
	counter.set_shader_parameter("varnish",0.74)
	var top := _piece(_plank(0.23,0.84,1.0),Vector3(-2,BAR,0),finish.wood_finish(counter))
	top.rotation.x=-PI/2
	_oak(Vector3(0,BAR-0.042,0),Vector3(4,0.082,0.84),Color("8f6347"))
	_oak(Vector3(0,0.5,0),Vector3(4,1,0.72),Color("74492e"))
	_study_prop(room,"liquor_quart",Vector3(-0.65,BAR,-0.17),126)
	_study_prop(room,"beer_bottle",Vector3(-0.79,BAR,-0.02),-113,4)
	_study_prop(room,"shot_glass",Vector3(0.029,BAR,-0.20),35)
	_study_prop(room,"ledger_book",Vector3(0.351,BAR,0.037),6)
	_study_prop(room,"schooner",Vector3(0.681,BAR,-0.14),28)
	# A small mounting node provides the same interface as a kit lamp.
	var mount := Node3D.new()
	mount.position=NEAR
	stage.add_child(mount)
	var shell := MeshInstance3D.new()
	shell.name="Chimney"
	mount.add_child(shell)
	lantern=study.install(mount,&"oil_lamp",true)
	figure_lamp=_source(NEAR+Vector3.UP*0.22,Color("ffbf78"),0.27,3.6,0.024)
	_source(Vector3(1.27,2.05,-1.67),Color("b4d8ff"),0.82,3.1,0.42)
	_source(Vector3(-1.04,2.09,0.30),Color("ffdeab"),0.42,3.4,0.28)
	var fill := _source(Vector3(0.54,1.70,0.96),Color("ffe8d4"),0.22,3.7,0.53)
	fill.shadow_enabled=false
	cam.environment.ambient_light_color=Color("bfcbde")
	cam.environment.ambient_light_energy=0.145
	cam.environment.tonemap_exposure=0.87
	cam.environment.glow_enabled=true
	cam.environment.glow_intensity=0.53
	cam.environment.glow_hdr_threshold=1.34
	cam.environment.glow_bloom=0.0
	cam.environment.ssao_radius=0.18
	cam.environment.ssao_intensity=2.05
	cam.environment.ssao_light_affect=0.42
	for node in targets:
		if node[2]=="timber":
			node[0].material_override=node[1]


func _look_at_bar() -> void:
	cam.position=Vector3(-0.018,1.405,1.215)
	cam.look_at(Vector3(0.054,1.445,-0.285))
	cam.fov=29.0


func _render_frame(label: String, settle:=12) -> void:
	for i in settle:
		await process_frame
	await RenderingServer.frame_post_draw
	if dest.is_empty() or DirAccess.make_dir_recursive_absolute(dest)!=OK:
		errors.append("destination")
		return
	var frame := root.get_texture().get_image()
	if frame.save_png(dest.path_join(label+".png"))!=OK:
		errors.append("save "+label)
	print("COUNTER frame ",label," ",frame.get_size())


func _series() -> void:
	_look_at_bar()
	await _render_frame("counter")
	cam.position=Vector3(-0.14,1.53,0.39)
	cam.look_at(Vector3(0.185,1.597,-0.58))
	cam.fov=26.0
	await _render_frame("face")


func _bar(wood: ShaderMaterial) -> void:
	if not _figure():
		push_error("Local actor missing, study cancelled")
		quit(2)
		return
	_setup_counter(wood)
	await _series()
	study.restore()
	print("COUNTER complete ",errors.size()," faults")
	if not errors.is_empty():
		quit(2)
