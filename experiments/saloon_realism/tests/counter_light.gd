extends "res://experiments/saloon_realism/tests/counter.gd"
## Fixed-camera comparisons. Vary the apparent source radius separately from
## energy, exposure and the materials of the room.
func _look_at_bar() -> void:
	cam.position=Vector3(-0.096,1.475,1.39)
	cam.look_at(Vector3(0.065,1.378,-0.285))
	cam.fov=30.0


func _radius() -> void:
	_look_at_bar()
	await _render_frame("large")
	for light in stage.get_children():
		if light is OmniLight3D:
			light.light_size=0.0
	await _render_frame("point")
	for light in stage.get_children():
		if light is OmniLight3D:
			light.light_specular=0.2 if light==figure_lamp else 0.095
	await _render_frame("counter")


func _lighting(night: bool) -> void:
	var pane := daylight[0] as StandardMaterial3D
	pane.emission=Color("425574") if night else Color("91a6bf")
	pane.emission_energy_multiplier=0.18 if night else 0.54
	cam.environment.ambient_light_energy=0.110 if night else 0.18
	for light in stage.get_children():
		if not light is OmniLight3D or not light.visible:
			continue
		light.light_size=0.0
		light.light_specular=0.62
		if light==figure_lamp:
			light.light_energy=0.27
			light.light_specular=0.38
		elif light.position.x>1:
			light.light_energy=0.12 if night else 0.62
		elif light.position.z>0.5:
			light.light_energy=0.088 if night else 0.16
		elif light.position.z>0:
			light.light_energy=0.19 if night else 0.31


func _position(label: String) -> void:
	_look_at_bar()
	if label=="brass":
		cam.position=NEAR+Vector3(0.19,0.30,0.716)
		cam.look_at(NEAR+Vector3(0.063,0.19,0))
		cam.fov=34.0
	if label=="side":
		cam.position=Vector3(-0.821,1.5,1.08)
		cam.look_at(Vector3(-0.111,1.381,-0.26))
		cam.fov=31.6
	if label=="reverse":
		cam.position=NEAR+Vector3(-0.196,0.553,-0.572)
		cam.look_at(NEAR+Vector3(0.022,0.185,0))
		cam.fov=38.6


func _series() -> void:
	if mode=="radius":
		await _radius()
		return
	# Transparent parts otherwise inherit the depth of the bottles behind them.
	# A reflection probe captures the light returning from the oak counter.
	root.use_taa=mode!="verify"
	# Return wall behind the viewer in the wide shot, visible across the bar.
	for i in range(-16,17):
		var plank := _piece(_plank(fposmod(i*0.39,1.0)),Vector3(i*0.184,0,2.23),wall_wood)
		plank.basis=Basis(Vector3.UP,PI)*Basis(Vector3.BACK,PI/2)
	_oak(Vector3(0,0.926,2.12),Vector3(5.84,0.092,0.13),Color("704021"))
	_oak(Vector3(0,0.985,2.109),Vector3(5.84,0.023,0.162),Color("8b614f"))
	var probe := ReflectionProbe.new()
	probe.size=Vector3(4.2,3.6,5.4)
	probe.position=NEAR+Vector3.UP*0.30
	probe.origin_offset=Vector3(0,0.01,0)
	probe.box_projection=true
	probe.enable_shadows=true
	probe.intensity=0.85
	probe.cull_mask=1
	probe.max_distance=5.25
	for mi: MeshInstance3D in lantern.find_children("*","MeshInstance3D",true,false):
		mi.layers=2
	stage.add_child(probe)
	for night in [false,true]:
		_lighting(night)
		probe.update_mode=ReflectionProbe.UPDATE_ONCE
		probe.position.y=NEAR.y+0.30
		for tick in 18:
			await process_frame
		for label in ["counter","brass","side","reverse"]:
			_position(label)
			var tag: String=("night-" if night else "dusk-")+label+"-"
			var pose := cam.global_transform
			var energy := figure_lamp.light_energy
			for step in (["a","b","reset"] if mode in ["verify","full"] else ["a","b"]):
				study.set_handled(step=="b")
				await _render_frame(tag+step,10 if mode=="full" else (4 if mode=="verify" else 6))
				assert(cam.global_transform==pose and figure_lamp.light_energy==energy)
			assert(study.faults.is_empty())
			study.set_handled(false)
		if mode=="study":
			break
		# Recreate the probe before changing the hour. Never bake one hour's
		# reflections into the other, or refresh between the paired views.
		if not night:
			var next_probe := probe.duplicate() as ReflectionProbe
			probe.free()
			probe=next_probe
			stage.add_child(probe)
