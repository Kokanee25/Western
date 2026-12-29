extends Node
## A cutaway of three balcony bays. Use the actual lab covers and a
## HumanBody ragdoll. No keyframed contact or timed tear.
const Block := preload("res://src/art/occidental_block.gd")
const Trim := preload("res://src/art/occidental_threshold.gd")
const Canvas := preload("res://src/art/tear_canvas.gd")


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ProjectSettings.globalize_path("res://build/occidental/canvas")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var vp := SubViewport.new()
	var corner := "--corner" in OS.get_cmdline_user_args()
	vp.size = Vector2i(960, 540) if corner else Vector2i(1280, 720)
	var damage := "--damage" in OS.get_cmdline_user_args()
	var motion := "--motion" in OS.get_cmdline_user_args()
	if damage:
		vp.size = Vector2i(960, 540) if motion else Vector2i(1920, 1080)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	load("res://src/render/real_look.gd").swap_shaders(true)
	var camera := Camera3D.new()
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("b7c9d1")
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("c7dbfa")
	camera.environment.ambient_light_energy = 0.87
	camera.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	camera.environment.tonemap_agx_contrast = 1.5
	camera.fov = 41.0
	vp.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 3.5
	sun.light_color = Color("ffe2b8")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 15.0
	sun.light_angular_distance = 0.78
	sun.shadow_normal_bias = 0.32
	vp.add_child(sun)
	sun.look_at(Vector3(0.55, -0.83, -0.4), Vector3.UP)
	var house := _balcony(vp)
	var bay: Canvas = house.get_member("study/street/beam/1").get_node("Sunshade/CanvasContact")
	if damage:
		var ok := await _damage_study(house, vp, camera, out, motion)
		vp.queue_free()
		await get_tree().process_frame
		get_tree().quit(0 if ok else 1)
		return
	var man := HumanBody.new()
	man.rng_seed = 7
	man.position = Vector3(-0.19, 6.2, 0)
	vp.add_child(man)
	for i in 3:
		await get_tree().physics_frame
	_drop(man)
	var torn := -1
	var last := 0.0
	for i in 144:
		var follow := smoothstep(18, 62, i)
		var return_to_tear := smoothstep(87, 139, i)
		var land := smoothstep(50, 83, i)
		var y := 4.48 - follow * 1.82 - land * 1.34 + 2.23 * return_to_tear
		camera.position = Vector3(1.68, 6.76 - follow * 1.25 - land * 2.46 + return_to_tear * 4.02,
				4.55 + land * 0.74 - 2.78 * return_to_tear)
		if corner:
			camera.position.x -= 2.5
			y += 0.54 * (1.0 - follow)
			camera.look_at(Vector3(0.45, y - return_to_tear * 0.28, 0.42), Vector3.UP)
		else:
			camera.look_at(Vector3(-0.08, y, 0.42), Vector3.UP)
		for shade: Canvas in house.find_children("CanvasContact", "Area3D", true, false):
			shade.cloth.set_shader_parameter(&"study_time", i / 60.0)
			for flap: SolverCloth in shade.frame.find_children("*", "SolverCloth", false, false):
				flap.look.set_shader_parameter(&"study_time", i / 60.0)
		if torn < 0 and not bay.cuts.is_empty():
			torn = i
			print("Canvas tore at frame ", i, " cuts ", bay.cuts, " absorbed ", bay.absorbed, " J, mounts ", bay.rack.failed, " hit ", bay._hit)
		if i % 12 == 0 or bay.stretch != last:
			print("Frame ", i, " pelvis ", man.parts.pelvis.global_position, " strain ", bay.stretch)
		last = bay.stretch
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if vp.get_texture().get_image().save_png("%s/frame_%03d.png" % [out, i]) != OK:
			get_tree().quit(1)
			return
	var passed: bool = torn > 0 and bay.absorbed > 0.0 and man.parts.pelvis.global_position.y < 2.0
	if corner:
		passed = passed and bay.rack.failed == 2
	vp.queue_free()
	await get_tree().process_frame
	get_tree().quit(0 if passed else 1)


## Tip his centre of mass over the rail. Once released he is entirely
## in Jolt's hands, including any contact with the top rail or deck.
func _drop(man: HumanBody) -> void:
	var corner := "--corner" in OS.get_cmdline_user_args()
	man.go_limp()
	var centre: Vector3 = man.parts.pelvis.global_position
	var turn := Basis(Vector3.RIGHT, 1.03) * Basis(Vector3.UP, 2.94)
	var offset := Vector3(-0.19, 5.56, 0.21)
	if corner:
		offset.x = 0.74
		offset.z = 0.43
		offset.y = 5.83
	for rb: RigidBody3D in man.parts.values():
		rb.global_transform = Transform3D(turn * rb.global_basis, turn * (rb.global_position - centre) + offset)
		rb.angular_velocity = Vector3(0.78, 0, 0.14)
		rb.linear_velocity = Vector3(0.18, -0.28, 0.95 if corner else (0.20 if "--damage" in OS.get_cmdline_user_args() else 0.55)) + rb.angular_velocity.cross(rb.global_position - offset)


func _balcony(vp: SubViewport) -> Structure:
	var house := Structure.new()
	house.structure_id = &"study"
	vp.add_child(house)
	var finish := Node3D.new()
	house.add_child(finish)
	var cream := Trim._wood(Color("e5c79c"))
	var red := Trim._wood(Color("954737"))
	var trim := Trim._wood(Color("563a29"))
	var deck := Trim._wood(Color("a7805e"))
	for i in 3:
		var x := (i - 1) * 3.0
		var beam := house.add_member("street/beam/%d" % i, &"beam", &"framing",
				Vector3(3.0, 0.24, 0.16), Vector3(x, 3.94, -0.084))
		beam.drawn_node().material_override = trim
		Trim._piece(finish, Vector3(0.19, 5.41, 0.19), Vector3(x - 1.5, 2.54, -0.14), cream)
		Trim._piece(finish, Vector3(0.26, 0.32, 0.26), Vector3(x - 1.5, 3.66, -0.14), trim)
		Trim._piece(finish, Vector3(3.0, 0.09, 0.16), Vector3(x, 5.18, -0.12), trim)
		Trim._piece(finish, Vector3(3.0, 0.08, 0.12), Vector3(x, 4.26, -0.12), cream)
		for j in 17:
			Trim._piece(finish, Vector3(0.06, 0.87, 0.06), Vector3(x + (j - 8) * 0.166, 4.72, -0.12), cream)
		for level in [1.8, 6.22]:
			var p := Vector3(x, level, -2.81)
			Trim._piece(finish, Vector3(1.46, 2.24, 0.12), p, trim)
			Trim._piece(finish, Vector3(1.27, 2.03, 0.15), p, Trim._metal(Color("273331"), 0.23))
			Trim._piece(finish, Vector3(1.65, 0.076, 0.27), p - Vector3.UP * 1.12, cream)
			Trim._piece(finish, Vector3(1.27, 0.055, 0.19), p, cream)
			Trim._piece(finish, Vector3(0.055, 2.03, 0.19), p, cream)
	for j in 91:
		var x := (j - 45) * 0.18
		Trim._piece(finish, Vector3(0.177, 10, 0.11), Vector3(x, 4.8, -2.92), red)
		Trim._piece(finish, Vector3(0.175, 0.1, 2.90), Vector3(x, 4.11, -1.44), deck)
		Trim._piece(finish, Vector3(0.175, 0.1, 4.6), Vector3(x, -0.05, -0.62), deck)
	Trim._piece(finish, Vector3(24, 0.1, 18), Vector3(0, -0.24, 1), trim)
	Trim._join(finish)
	_solid(house, Vector3(0, 5.18, -0.12), Vector3(9, 0.09, 0.16))
	_solid(house, Vector3(0, 4.11, -1.44), Vector3(10.8, 0.1, 2.9))
	_solid(house, Vector3(0, -0.05, -0.62), Vector3(10.8, 0.1, 4.6))
	_solid(house, Vector3(0, -0.29, 1), Vector3(24, 0.2, 18))
	Block._awnings(house, true)
	return house


func _solid(parent: Node, at: Vector3, size: Vector3) -> void:
	var solid := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	collision.shape.size = size
	solid.add_child(collision)
	solid.position = at
	parent.add_child(solid)


## A real fall, followed by a close view of the next bay. Advance the same
## physics ticks for the stills and the movie, drawing only the frames needed.
func _damage_study(house: Structure, vp: SubViewport, cam: Camera3D, out: String, motion: bool) -> bool:
	var bay: Canvas = house.get_member("study/street/beam/1").get_node("Sunshade/CanvasContact")
	var other: Canvas = house.get_member("study/street/beam/2").get_node("Sunshade/CanvasContact")
	var man := HumanBody.new()
	man.rng_seed = 7
	man.position = Vector3(-0.19, 6.2, 0)
	vp.add_child(man)
	# Warm bounce off the sunlit boards under the cutaway.
	var bounce := OmniLight3D.new()
	bounce.position = Vector3(0.25, 1.26, 2.64)
	bounce.omni_range = 4.9
	bounce.light_color = Color("ffe2c4")
	bounce.light_energy = 2.1
	vp.add_child(bounce)
	var balls := Ballistics.new()
	vp.add_child(balls)
	for i in 3:
		await get_tree().physics_frame
	_drop(man)
	var peak := 0
	var frame := 0
	var stills := {41: "impact", 48: "wrap", 70: "release", 108: "holes", 220: "fire", 505: "char"}
	for i in 506:
		if i < 80:
			var follow := smoothstep(28, 69, i)
			cam.position = Vector3(1.05, 5.75 - 2.2 * follow, 3.15)
			cam.look_at(Vector3(-0.05, 4.38 - 1.93 * follow, 0.58), Vector3.UP)
			cam.fov = 39.0
			if i >= 46:
				var slide := smoothstep(49, 75, i)
				cam.position = Vector3(1.86, 2.2 - slide * 1.12, 3.0 + slide * 1.0)
				cam.look_at(Vector3(0.0, 2.96 - slide * 2.26, 0.90), Vector3.UP)
				cam.fov = 32.0 + slide * 12.0
		else:
			var centre := other.frame.to_global(Vector3(0.0, -0.32, 0.63))
			var widen := smoothstep(110, 210, i)
			cam.position = centre + Vector3(0.24, 0.65, 0.62) * (1.0 + 1.6 * widen)
			cam.look_at(centre, Vector3.UP)
			cam.fov = 35.0
		if i in [82, 88, 94, 100]:
			var xz: Vector2 = [Vector2(-0.13, 0.56), Vector2(0.05, 0.65), Vector2(0.19, 0.47), Vector2(-0.03, 0.78)][(i-82)/6]
			balls.fire(other.frame.to_global(Vector3(xz.x, -1.5, xz.y)), Vector3.UP, 238, 0.016, 0.0115)
		if i == 81:
			man.queue_free()
		if i == 118:
			other.damage.ignite(Vector2(0.56, 0.45))
		if i == 249:
			other.damage.douse(other.frame.to_global(Vector3(0,-0.3,0.6)), 1.2, 4.0)
		await get_tree().physics_frame
		var count := 0
		for wrap in bay.wraps:
			count += wrap.contacts
		if count and i % 4 == 0:
			var reach := 0.0
			for flap: SolverCloth in bay.frame.find_children("*", "SolverCloth", false, false):
				for v in flap.points_now():
					reach = maxf(reach, -v.y)
			print("Contact ", i, " points ", count, " reach ", reach)
		peak = maxi(count, peak)
		var take := (i >= 17 and i < 80) or (i >= 80 and i < 116 and i % 2 == 0) or (i >= 116 and i < 300 and i % 4 == 0) or (i >= 300 and i % 10 == 5)
		if (not motion and not stills.has(i)) or (motion and not take):
			continue
		for shade: Canvas in house.find_children("CanvasContact", "Area3D", true, false):
			shade.cloth.set_shader_parameter(&"study_time", i / 60.0)
			for flap: SolverCloth in shade.frame.find_children("*", "SolverCloth", false, false):
				flap.look.set_shader_parameter(&"study_time", i / 60.0)
		var file := "frame_%03d" % frame if motion else String(stills[i])
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if vp.get_texture().get_image().save_png("%s/%s.png" % [out, file]) != OK:
			return false
		frame += 1
		if not motion or frame % 20 == 0:
			print("Saved ", file, " on tick ", i, " holes ", other.damage.shots.size(), " radius ", other.damage.radius)
	print("Damage study ", frame, " frames, contact peak ", peak, ", holes ", other.damage.shots.size())
	return peak > 0 and bay.wraps.is_empty() and other.damage.shots.size() == 4 and other.damage.radius > 0.4 and not other.damage.burning
