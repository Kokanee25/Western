extends "res://experiments/saloon_realism/tests/test_finishes.gd"
## Paired local study with the bar fixture used in the previous material pass.
const Study := preload("res://experiments/saloon_realism/variant/lamps.gd")
var study := Study.new()
var models := {}
var seen := {}
var lights := []
var kit := false


func _initialize() -> void:
	kit = "--kit" in OS.get_cmdline_user_args()
	super._initialize()


func _kit(parent: Node3D, kind: String, at: Vector3) -> void:
	var folder := "res://assets/props/models/"+kind
	var obj := (load(folder+".glb") as PackedScene).instantiate() as Node3D
	parent.add_child(obj)
	obj.position=at
	var mat := StandardMaterial3D.new()
	mat.resource_name="pbr_"+kind
	mat.albedo_texture=load(folder+"_albedo.png")
	var orm := load(folder+"_orm.png") as Texture2D
	mat.metallic=1.0
	mat.metallic_texture=orm
	mat.metallic_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	mat.roughness=1.0
	mat.roughness_texture=orm
	mat.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	mat.ao_enabled=true
	mat.ao_texture=orm
	mat.ao_light_affect=0.6
	var found := false
	var h := 0.205 if kind=="reflector_lamp" else 0.33
	for mi: MeshInstance3D in obj.find_children("*","MeshInstance3D",true,false):
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.name==&"Chimney":
			var glass := ShaderMaterial.new()
			glass.shader=load(Finish.CHIMNEY)
			glass.set_shader_parameter("glow",1.0)
			glass.set_shader_parameter("flame_y",h)
			mi.material_override=glass
			found=true
		else:
			mi.material_override=mat
		finish._metal(mi)
	assert(found)
	models[kind]=obj
	var lamp := OmniLight3D.new()
	lamp.position=at+Vector3.UP*h
	lamp.light_color=Color(1,0.71,0.39)
	lamp.light_energy=0.19
	lamp.omni_range=2.0
	lamp.omni_attenuation=1.35
	parent.add_child(lamp)
	lights.append(lamp)


func _bar(wood: ShaderMaterial) -> void:
	if not kit:
		await super._bar(wood)
		return
	var room := Node3D.new()
	stage.add_child(room)
	var board := finish.wood_finish(wood)
	for i in range(-8,9):
		var wall := _piece(_plank(fposmod(i*0.13,1.0)),Vector3(i*0.184,-0.2,-0.43),board)
		wall.rotation.z=PI*0.5
	_kit(room,"hanging_lamp",Vector3(-0.52,1.0,0))
	_kit(room,"reflector_lamp",Vector3(-0.13,1.060,-0.304))
	_kit(room,"hanging_lamp_shaded",Vector3(0.34,1.0,0))
	cam.position=Vector3(0.04,1.18,1.97)
	cam.look_at(Vector3(-0.04,1.44,0))
	cam.fov=22.5
	await _sequence("kit")


func _save(step: String) -> void:
	if step!="bar-dressed":
		return
	var model := Node3D.new()
	stage.add_child(model)
	model.position=Vector3(0.65,1.095,0.03)
	for node in stage.get_children():
		if not node is Node3D or node==model:
			continue
		if node is OmniLight3D and node.position.distance_to(model.position+Vector3.UP*0.22)<0.001:
			lights.append(node)
		if node is MeshInstance3D and node.position.is_equal_approx(model.position):
			node.reparent(model)
			node.name="Chimney" if node.material_override is ShaderMaterial else "Foot"
	assert(model.has_node("Foot") and model.has_node("Chimney") and lights.size()==1)
	models["oil_lamp"]=model
	await _sequence("bar")
	cam.position=model.position+Vector3(-0.095,0.275,0.795)
	cam.look_at(model.position+Vector3(-0.087,0.186,0))
	cam.fov=32
	# Keep transparent glass in focus. Screen-space DOF reads the wall depth
	# through the chimney and blurs the glass and flame along with that wall.
	await _sequence("portrait")


func _sequence(label: String) -> void:
	var pose := cam.global_transform
	var originals := {}
	for obj: Node3D in models.values():
		for item: MeshInstance3D in obj.find_children("*","MeshInstance3D",true,false):
			originals[item]=[item.material_override,item.visible]
	for step in ["before","lit","reset","off"]:
		if step=="reset":
			study.restore()
			for item in originals:
				assert([item.material_override,item.visible]==originals[item])
		if step=="lit" or step=="off":
			for light: OmniLight3D in lights:
				light.visible=step=="lit"
			for kind: String in models:
				var obj: Node3D=models[kind]
				var repl := study.install(obj,StringName(kind),step=="lit")
				assert(repl!=null)
				assert(repl.has_node("Flame")==bool(step=="lit"))
				assert(not obj.get_node("Chimney").visible)
				if kind=="oil_lamp":
					var box: AABB=repl.get_node("Foot").get_aabb()
					assert(absf(box.position.y)<0.00001 and box.size.x<=0.14001)
				else:
					var rim: AABB=repl.get_node("Rim").get_aabb()
					var wall := kind=="reflector_lamp"
					assert(absf(rim.get_center().y-(0.090 if wall else 0.214))<0.001)
					assert(absf(rim.size.x-(0.118 if wall else 0.152))<0.001)
				assert(repl.find_children("*","CollisionObject3D",true,false).is_empty())
				assert(repl.find_children("*","Light3D",true,false).is_empty())
			if "--handled" in OS.get_cmdline_user_args():
				study.set_handled(true)
				for item in originals:
					assert(item.material_override==originals[item][0])
				if kit:
					for obj: Node3D in models.values():
						assert(not obj.get_node("Font").visible)
						var font: MeshInstance3D=obj.get_node("LampStudy05/WornFont")
						assert(font.is_visible_in_tree() and font.material_override.shader==Study.PRESSED)
					assert(models["hanging_lamp_shaded"].get_node("LampStudy05/WornShade").is_visible_in_tree())
		for i in 16:
			await process_frame
		assert(cam.global_transform==pose and study.faults.is_empty())
		if not dest.is_empty():
			DirAccess.make_dir_recursive_absolute(dest)
			var file := dest.path_join(label+"-"+step+".png")
			var rc := root.get_texture().get_image().save_png(file)
			if rc!=OK:
				quit(2)
				return
			print("LAMP ",label," ",step," ",study.counts)
	study.restore()
	for light: OmniLight3D in lights:
		light.visible=true
	for obj: Node3D in models.values():
		assert(obj.get_node("Chimney").visible and not obj.has_node("LampStudy05"))
	assert(study.counts.is_empty())
	for item in originals:
		assert([item.material_override,item.visible]==originals[item])
	print("LAMP PASS ",label)
