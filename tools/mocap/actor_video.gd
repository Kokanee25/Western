extends "res://tools/mocap/film.gd"
## A phone video of a known motion (#1684): one of the game's men plays a clip, filmed as a phone on a
## tripod would (1.2 m up, 5.5 m off, a 16:9 frame, the main camera's ~65 degree field), so a
## video-to-motion model can be run on it and its answer measured against the clip it was made from
## (tools/mocap/compare_takes.py). Not for the game: a test input only.
##   xvfb-run -a godot --path . --rendering-driver vulkan --fixed-fps 60 -s res://tools/mocap/actor_video.gd -- \
##       --clips=DIR --out=DIR [--only=a,b] [--man=bold_cowboy_s3_talking] [--size=1280x720] [--turn=0.9]
## Writes DIR/<clip>/frames/%05d.png at 30 a second (ffmpeg makes the mp4) and DIR/<clip>/camera.json
## (intrinsics in pixels, the camera's pose, the man's start). The man stands still for 0.5 s first.

const CAM_POS := Vector3(0.0, 1.2, 5.5)
const CAM_AIM := Vector3(0.0, 0.95, 0.0)
const HFOV := 65.0


func _run() -> void:
	var clips := ""
	var out := "/tmp/actor_video"
	var only := []
	var man := "bold_cowboy_s3_talking"
	var size := Vector2i(1280, 720)
	var turn := 0.9
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--clips="):
			clips = a.substr(8)
		elif a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
		elif a.begins_with("--man="):
			man = a.substr(6)
		elif a.begins_with("--turn="):
			turn = float(a.substr(7))
		elif a.begins_with("--size="):
			var p := a.substr(7).split("x")
			size = Vector2i(int(p[0]), int(p[1]))
	root.get_node("/root/Settings").set("library_motion", false)
	mc = MocapClean.new()
	_stage(size)
	title.visible = false
	for t in tags:
		t.visible = false
	var m = load("res://src/bodies/human_body.gd").new()
	m.body_model = StringName(man)
	m.person_id = &"actor_video"
	m.rng_seed = 7
	m.has_gun = false
	m.walk_clip = &"none"
	w.add_child(m)
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = HFOV
	cam.global_position = CAM_POS
	cam.look_at(CAM_AIM)
	var files := Array(DirAccess.get_files_at(clips)).filter(func(f: String) -> bool: return f.ends_with(".json") and not f in ["report.json", "notes.json"])
	files.sort()
	for f: String in files:
		var nm := f.get_basename()
		if not only.is_empty() and not nm in only:
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(clips.path_join(f)))
		var c := MotionClip.new()
		var id := StringName("actor_video/" + nm)
		c._read(id, d)
		MotionClip._cache[id] = c
		var dir := out.path_join(nm)
		DirAccess.make_dir_recursive_absolute(dir + "/frames")
		m.stop_clip()
		m.global_position = Vector3.ZERO
		m.global_rotation.y = PI * turn
		for k in 30:
			await physics_frame
		var n := 0
		for k in 30:  # standing, 0.5 s
			await physics_frame
			if k % 2 == 0:
				n = await _grab(dir, n)
		var len: float = m.play_clip(id)
		var ticks := int((len + 0.3) * Engine.physics_ticks_per_second)
		for t in ticks:
			await physics_frame
			if t % 2 == 0:
				n = await _grab(dir, n)
		var f_px := size.x * 0.5 / tan(deg_to_rad(HFOV) * 0.5)
		var info := {"clip": nm, "fps": 30, "lead_s": 0.5, "size": [size.x, size.y],
			"intrinsics": [[f_px, 0, size.x * 0.5], [0, f_px, size.y * 0.5], [0, 0, 1]],
			"camera": {"position": [CAM_POS.x, CAM_POS.y, CAM_POS.z], "aim": [CAM_AIM.x, CAM_AIM.y, CAM_AIM.z]},
			"man": {"yaw": PI * turn, "model": man}, "frames": n}
		var fo := FileAccess.open(dir.path_join("camera.json"), FileAccess.WRITE)
		fo.store_string(JSON.stringify(info, " "))
		fo.close()
		print("%s: %d frames" % [nm, n])
	quit()


func _grab(dir: String, n: int) -> int:
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("%s/frames/%05d.png" % [dir, n])
	return n + 1
