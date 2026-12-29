extends RefCounted
## Matched close-ups on the actual saloon. The street outside the frame
## is omitted, so the shot only needs the building and its boardwalk.
const Block := preload("res://src/art/occidental_block.gd")
const Trim := preload("res://src/art/occidental_threshold.gd")
const Surface := preload("res://src/art/occidental_surface.gd")
const Bay := preload("res://src/art/tear_canvas.gd")


static func shoot(vp: SubViewport, cam: Camera3D, sun: DirectionalLight3D, out: String) -> int:
	var tree := vp.get_tree()
	var saloon: Structure = vp.get_node("Building_saloon")
	var town: ValleyTown = vp.get_node("Town")
	var walk: Boardwalk = town.get_node("Walk_saloon")
	var trim := Trim.new()
	for i in 10:
		var post := saloon.get_member("valley_saloon/street/post/%d" % i)
		if post:
			trim._column(post, i)
	trim._marquee(saloon.get_member("valley_saloon/street/beam/3"))
	trim._windows(saloon)
	trim._stairs(walk)
	preload("res://src/art/occidental_patina.gd")._carpentry(saloon, walk)
	Surface._paint(saloon, 1.0)
	var interior := saloon.get_node_or_null("Furnishings") as Node3D
	if interior:
		interior.visible = true
	var light := preload("res://src/art/occidental_light.gd").new()
	var env := cam.environment
	env.ssil_enabled = true
	env.tonemap_exposure = light.exposure(1.0)
	env.ambient_light_energy = 0.76
	sun.shadow_caster_mask = Layers.ALL_BUT_WALLS
	sun.directional_shadow_max_distance = 17.0
	light.apply(env, sun, 1.0)
	vp.anisotropic_filtering_level = Viewport.ANISOTROPY_16X
	var middle := _fit(saloon)
	var origin := middle.global_position
	print("Saloon awnings at ", origin)
	cam.position = origin + Vector3(-1.73, 3.32, 4.01)
	cam.look_at(origin + Vector3(0.0, -0.19, 0.57), Vector3.UP)
	cam.fov = 38.5
	await tree.physics_frame
	if not await _photo(vp, out, "before"):
		return 1
	var corner := "--corner" in OS.get_cmdline_user_args()
	var man := HumanBody.new()
	man.rng_seed = 7
	man.position = origin + (Vector3(0.74, 1.76, 0.88) if corner else Vector3(-0.12, 1.64, 0.66))
	vp.add_child(man)
	for i in 3:
		await tree.physics_frame
	man.go_limp(Vector3(0.15, -0.4, -0.05))
	for i in 85:
		await tree.physics_frame
		if middle.cuts.size() == 1:
			break
	print("Torn strip ", middle.cuts, " work ", middle.absorbed, " mounts ", middle.rack.failed)
	if middle.cuts.size() != 1 or middle.absorbed <= 0.0 or (corner and middle.rack.failed != 2):
		return 1
	for i in 8:
		await tree.physics_frame
	if not await _photo(vp, out, "fall"):
		return 1
	for i in 100:
		await tree.physics_frame
	man.queue_free()
	await tree.process_frame
	if not await _photo(vp, out, "torn"):
		return 1
	var slot := "canvas_study_%d" % Time.get_ticks_usec()
	var state := SaveGame.capture(tree)
	if not state.has("awnings") or SaveGame.write(state, slot) != OK:
		return 1
	var disk := SaveGame.read(slot)
	DirAccess.remove_absolute(SaveGame.path_of(slot))
	for panel: Bay in saloon.find_children("CanvasContact", "Area3D", true, false):
		panel.frame.queue_free()
	await tree.process_frame
	middle = _fit(saloon)
	if not middle.cuts.is_empty():
		return 1
	SaveGame.apply(tree, {"awnings": disk.get("awnings", {})})
	print("Restored ", middle.save_dict())
	if middle.save_dict() != state.awnings[middle.beam_id] or middle.cuts.is_empty():
		return 1
	if not await _photo(vp, out, "restored"):
		return 1
	cam.position = origin + Vector3(1.85, -1.58, 3.82)
	cam.look_at(origin + Vector3(-0.05, -0.51, 0.76), Vector3.UP)
	cam.fov = 39.0
	if corner:
		cam.position = origin + Vector3(1.92, -1.91, 2.7)
		cam.look_at(origin + Vector3(0.51, -1.09, 0.86), Vector3.UP)
	var ok := await _photo(vp, out, "below")
	light.restore()
	return 0 if ok else 1


static func _fit(saloon: Structure) -> Bay:
	Block._awnings(saloon, true)
	for panel: Bay in saloon.find_children("CanvasContact", "Area3D", true, false):
		panel.frame.process_mode = Node.PROCESS_MODE_ALWAYS
		panel.cloth.set_shader_parameter(&"study_time", 0.5)
	return saloon.get_member("valley_saloon/street/beam/1").get_node("Sunshade/CanvasContact")


static func _photo(vp: SubViewport, out: String, label: String) -> bool:
	print("Drawing ", label, " at ", Time.get_ticks_msec())
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var path := "%s/canvas-%s.png" % [out, label]
	var result := vp.get_texture().get_image().save_png(path)
	print("Saved ", path, " at ", Time.get_ticks_msec())
	return result == OK
