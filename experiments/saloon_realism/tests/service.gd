extends "res://experiments/saloon_realism/tests/counter.gd"
## Isolated 05/06 service counter. Work in the building's floor coordinates.
const Rig := preload("res://experiments/saloon_realism/lighting/rig.gd")
const Draft := preload("res://experiments/saloon_realism/variant/draft.gd")
const SILVER := preload("res://experiments/saloon_realism/variant/silver.gdshader")
const PLAN := "res://experiments/saloon_realism/variant/saloon_b.json"
const KIT_PATH := "res://assets/props/kit/"
const FPS := 24
const FRAMES := 96
var rig := Rig.new()
var draft: Array[Draft] = []
var mirror := SubViewport.new()
var observer := Camera3D.new()
var silver := ShaderMaterial.new()
var plane_x := 0.0
var panes := 0
var top_mat: ShaderMaterial
var hero: Vector3
var baseline: Dictionary
var reflected_light: Array[OmniLight3D] = []


func _xyz(at: Array) -> Vector3:
	return Vector3(at[0], at[1], at[2])


func _mirror_setup() -> void:
	mirror.size = root.size / 2
	mirror.world_3d = root.world_3d
	mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(mirror)
	mirror.add_child(observer)
	observer.environment = cam.environment
	observer.cull_mask = 1 | 2
	observer.current = true
	silver.shader = SILVER
	silver.set_shader_parameter("reflected", mirror.get_texture())
	silver.set_shader_parameter("scuff", load(OAK+"rough.jpg"))


func _aim(eye: Vector3, subject: Vector3, angle: float) -> void:
	cam.position = eye
	cam.look_at(subject)
	cam.fov = angle
	eye.x = 2 * plane_x - eye.x
	subject.x = 2 * plane_x - subject.x
	observer.position = eye
	observer.look_at(subject)
	observer.fov = angle


func _member(part: Dictionary, at: Vector3, turn: Basis) -> void:
	var dims := _xyz(part["size"])
	var key: String = part.id
	# Preserve the actual arched cutouts. Hide backing and silver from the
	# auxiliary camera, which is behind the housing looking out into the room.
	if key.begins_with("mirror") or key.begins_with("frame"):
		var contour := PackedVector2Array()
		for p: Array in part.draw.outline:
			contour.append(Vector2(p[0], p[1]))
		var indices := Geometry2D.triangulate_polygon(contour)
		assert(not indices.is_empty())
		var face := SurfaceTool.new()
		face.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in indices:
			var v := contour[j]
			face.set_normal(Vector3.BACK)
			face.set_uv(Vector2(v.x/dims.x+0.5, v.y/dims.y+0.5))
			face.add_vertex(Vector3(v.x, v.y, dims.z/2))
		var mat: Material = silver
		if key.begins_with("frame"):
			var oak := _flat(Color("895539"), 0.42)
			oak.albedo_texture = load(OAK+"albedo.jpg")
			oak.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat = oak
		else:
			var front := at.x + dims.z/2
			assert(panes == 0 or is_equal_approx(plane_x, front))
			plane_x = front
			panes += 1
		var arch := _piece(face.commit(), at, mat)
		arch.basis = turn
		arch.layers = 4
		arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	if key == "top":
		# Adjacent top profiles overlap by 14 cm. Use one level surface per
		# section, cut to pitch at the join to avoid depth fighting.
		var start := at + turn * Vector3(-1.5, dims.y/2, 0)
		assert(is_equal_approx(start.y, BAR))
		var top := _piece(_plank(0.23, dims.z, 1.0), start, top_mat)
		top.basis = turn * Basis(Vector3.RIGHT, -PI/2) * Basis.from_scale(Vector3(0.75,1,1))
		at.y -= 0.0004
		dims.x = 3.0
	var box := _oak(at, dims, Color("865837") if part.kind != "trim" else Color("613b25"))
	box.basis = turn
	if at.x < 0.18:
		box.layers = 4


func _install_bar(plan: Dictionary) -> void:
	for fixture: Dictionary in plan.fixtures:
		if fixture.kit not in ["bar", "back_bar"]:
			continue
		var path: String = KIT_PATH + fixture.kit + ".json"
		var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		var turn := Basis(Vector3.UP, deg_to_rad(fixture.facing))
		for i in int(fixture.repeat.count):
			var xz: Array = fixture.at
			var step: Array = fixture.repeat.step
			var origin := Vector3(xz[0]+i*step[0], 0, xz[1]+i*step[1])
			for part: Dictionary in spec.members:
				var rep: Dictionary = part.get("repeat", {"count":1, "step":[0,0,0]})
				for j in int(rep.count):
					_member(part, origin + turn * (_xyz(part.at) + j*_xyz(rep.step)), turn)
	assert(panes == 8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 560
	for batch in ["S1", "S5"]:
		for item: Dictionary in plan.dressing.batches[batch]:
			if item.id.begins_with("bar_glass_") or item.id == "bar_bottle" or item.get("kit") == "decanter":
				_study_prop(room, item.kit, _xyz(item.at), item.get("facing",0), item.get("variant",0))
			if not item.id.begins_with("bottles") and item.id not in ["shots_back","schooners_back"]:
				continue
			var row: Dictionary = item.row
			for i in int(row.count):
				var at := _xyz(item.at) + i * _xyz(row.step)
				var j: Array = row.jitter
				at += Vector3(rng.randf_range(-j[0],j[0]), 0, rng.randf_range(-j[1],j[1]))
				var yaw: float = item.facing + rng.randf_range(-j[2],j[2])
				var version: int = row.variants[i] if row.has("variants") else 0
				_study_prop(bottles, row.kits[i % row.kits.size()], at, yaw, version)
	print("SERVICE panes ", panes, " row props ", bottles.get_child_count(), " individual props ", room.get_child_count())

func _lighting(plan: Dictionary) -> void:
	var models_on_bar: Array[Node3D] = []
	for p: Array in plan.lamps.on_bar:
		var mount := Node3D.new()
		mount.position = Vector3(p[0], BAR, p[1])
		stage.add_child(mount)
		var shell := MeshInstance3D.new()
		shell.name = "Chimney"
		mount.add_child(shell)
		var model := study.install(mount, &"oil_lamp", true)
		models_on_bar.append(model)
		for mi: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
			mi.layers = 2
		var lamp := _source(mount.position+Vector3.UP*0.22, Color(1,0.74,0.48), 1.4, 7.0, 0.0)
		lamp.shadow_enabled = false
		lamp.light_specular = 0.38
		rig.groups.bar.append(lamp)
		if absf(p[1]-9.65)<0.05:
			hero = mount.position
			rig.groups.near.append(lamp)
			figure_lamp = lamp
			lantern = model
	assert(rig.groups.bar.size() == 2 and rig.groups.near.size() == 1)
	var initial := rig.inventory()
	rig.apply("balanced",21.5)
	for i in rig.groups.bar.size():
		var lamp := rig.groups.bar[i] as OmniLight3D
		draft.append(Draft.new(models_on_bar[i], lamp, i*0.71))
	assert(rig.held() and figure_lamp.shadow_enabled and draft[1].light == figure_lamp)
	print("SERVICE bar ", rig.inventory().bar)
	for batch: Array in plan.dressing.batches.values():
		for item: Dictionary in batch:
			if item.id not in ["hanging_lamp_1", "hanging_lamp_2"]:
				continue
			var pos := _xyz(item.at) + Vector3.UP * float(item.light)
			var overhead := _source(pos, Color("ffd19a"), item.energy*0.42, 4.8, 0)
			overhead.light_specular = 0.21
			overhead.shadow_enabled = false
	# Approximate room bounce and a cool edge from the side opening.
	_source(Vector3(0.81,2.03,7.73), Color("89baff"), 0.76, 2.47, 0.0)
	_source(Vector3(2.45,1.87,8.35), Color("ffe8ce"), 0.32, 2.87, 0.0)
	for dz in [-0.23,0.19]:
		var low := _source(hero+Vector3(0.228,0.013,dz), Color("ffb777"), 0.0, 0.74, 0.0)
		low.shadow_enabled = false
		low.light_specular = 0.29
		low.light_cull_mask = 2
		low.omni_attenuation = 1.25
		reflected_light.append(low)
	for z in [5.34,8.12,10.55]:
		var bounce := _source(Vector3(0.84,2.26,z), Color("ffbd7c"), 0.092, 2.12, 0.0)
		bounce.light_specular = 0.3
		bounce.shadow_enabled = false
	var probe := ReflectionProbe.new()
	probe.size = Vector3(5.1,4,6)
	probe.position = hero + Vector3.UP*0.34
	probe.box_projection = true
	probe.enable_shadows = true
	probe.intensity = 0.88
	probe.cull_mask = 1
	probe.max_distance = 6.25
	stage.add_child(probe)
	baseline = initial


func _setup_counter(wood: ShaderMaterial) -> void:
	for child in stage.get_children():
		if child != cam and child != actor:
			child.visible = false
	stage.add_child(room)
	stage.add_child(bottles)
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	for point: Dictionary in plan.use_points:
		if point.id == "barman_b":
			actor.position = Vector3(point.at[0], 0, point.at[2])
			actor.rotation.y = -deg_to_rad(point.facing)
	assert(actor.position.z > 8.0)
	top_mat = finish.wood_finish(wood.duplicate())
	top_mat.set_shader_parameter("furniture",1.0)
	top_mat.set_shader_parameter("varnish",0.72)
	wall_wood = finish.wood_finish(wood)
	_mirror_setup()
	_install_bar(plan)
	# Simple boundaries for the local slice. The return wall is visible in glass.
	_oak(Vector3(0.066,2,6.88),Vector3(0.08,4,13.74),Color("633b21")).layers = 4
	_oak(Vector3(4,2,13.62),Vector3(8,4,0.12),Color("814626"))
	_oak(Vector3(4,-0.048,6.88),Vector3(8,0.096,13.74),Color("724227"))
	for i in 72:
		var plank := _piece(_plank(fposmod(i*0.41,1.0)), Vector3(7.32,0,0.24+0.184*i),wall_wood)
		plank.basis = Basis(Vector3.UP,-PI/2)*Basis(Vector3.BACK,PI/2)
	for y in [0.88,0.95,2.74]:
		_oak(Vector3(7.23,y,6.87),Vector3(0.18,0.06,13.5),Color("7d4624"))
	cam.environment.ambient_light_color = Color("c0cde2")
	cam.environment.ambient_light_energy = 0.135
	cam.environment.tonemap_exposure = 0.87
	cam.environment.glow_enabled = true
	cam.environment.glow_intensity = 0.52
	cam.environment.glow_hdr_threshold = 1.34
	cam.environment.ssao_radius = 0.18
	cam.environment.ssao_intensity = 2.05
	cam.environment.ssao_light_affect = 0.42
	_lighting(plan)


func _view(t: float) -> void:
	var eye := Vector3(4.09,1.53,9.02).lerp(Vector3(3.30,1.34,9.58),t)
	var point := Vector3(2.3,1.38,9.23).lerp(hero+Vector3(-0.02,0.20,-0.105),t)
	_aim(eye, point, lerpf(29.5,32.0,t))


func _return_light(enabled: bool) -> void:
	# Two low samples stand in for the warm counter reflected in the metal.
	# The lamp layer keeps the test out of the room lights and the floor.
	for node in reflected_light:
		node.light_energy = figure_lamp.light_energy*0.29 if enabled else 0.0


func _compare(t: float, label: String) -> void:
	_view(t)
	var viewpoint := cam.global_transform
	var other := draft[0].light.light_energy
	for step in ["polished", "worn", "bounce", "out", "relit", "reset"]:
		study.set_handled(step not in ["polished","reset"])
		if step == "out":
			draft[1].extinguish()
		else:
			draft[1].restore()
		_return_light(step in ["bounce","out","relit"])
		await _render_frame(label+"-"+step, 5)
		assert(cam.global_transform == viewpoint and other == draft[0].light.light_energy)
		assert((step == "out") == (not draft[1].flame.visible))
		assert((step == "out") == (figure_lamp.light_energy == 0.0))
		assert(step == "out" or rig.held())


func _move() -> void:
	# Keep a single bounded video stream instead of individual frames.
	var movie := FileAccess.open(dest.path_join("bar.mjpg"), FileAccess.WRITE)
	if not movie:
		errors.append("movie")
		return
	for i in FRAMES:
		var t := float(i)/(FRAMES-1)
		_view(t*t*(3.0-2.0*t))
		for lamp in draft:
			lamp.sample(float(i)/FPS)
		_return_light(true)
		await process_frame
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		var buf := frame.save_jpg_to_buffer(0.94)
		if buf.is_empty() or movie.get_position()+buf.size() > 32*1024*1024 or not movie.store_buffer(buf):
			errors.append("motion frame "+str(i))
			break
	movie.close()
	for lamp in draft:
		lamp.restore()
	print("SERVICE motion ", FRAMES, " frames at ", FPS, " fps")


func _series() -> void:
	study.set_handled(true)
	_view(0)
	for tick in 18:
		await process_frame
	if mode == "verify":
		await _compare(0, "bar")
		await _compare(1, "close")
	else:
		root.use_taa = true
		_return_light(true)
		await _render_frame("bar",15)
		if mode == "movie":
			await _move()
		_view(1)
		await _render_frame("close",15)
		_aim(hero+Vector3(0.39,0.328,0.572), hero+Vector3(0.01,0.191,-0.02), 35.5)
		await _render_frame("brass",15)
	_return_light(false)
	assert(rig.held() and study.faults.is_empty())
	rig.restore()
	assert(rig.inventory() == baseline)
	mirror.free()
	print("SERVICE reset passed")
