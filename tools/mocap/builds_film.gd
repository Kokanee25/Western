extends "res://tools/mocap/film.gd"
## The body builds on film (#1697): four of the game's men side by side, thin, average (the take as
## cleaned), stocky and heavy, each playing his build's version of a clip (tools/mocap/bake_builds.gd's
## <name>@<build>.json; each man by a card of that build, so the card picks it as in the game); then
## each walking on with a man over his shoulder, the load leaned into live (LoadLean). A line a man and
## clip of what the game measured (his standing feet's slide, the lowest sole) in builds_check.txt.
## Each clip whole, then its feet close from the front, behind and the side (#1728).
##   xvfb-run -a godot --path . --rendering-driver vulkan --fixed-fps 60 -s res://tools/mocap/builds_film.gd -- \
##       --clean=DIR --out=DIR [--only=walk_old,carry_shoulder] [--load=75] [--man=...] [--size=1280x540] [--live-only]
## Frames: DIR/frames/%05d.png, 30 a second.

const BUILDS := [["thin", &"barkeep"], ["average", &"churchman"], ["stocky", &"landlady"], ["heavy", &"smith"]]
const SPREAD := 1.1


func _run() -> void:
	var clean := ""
	var out := "/tmp/builds_film"
	var only := []
	var load_kg := 75.0
	var man: String = load("res://tools/mocap/clean_clips.gd").default_model()
	if man == "":
		man = "bold_cowboy_s3_talking"
	var size := Vector2i(1280, 540)
	var skip := false
	for a in OS.get_cmdline_user_args():
		if a == "--live-only":
			skip = true
		if a.begins_with("--clean="):
			clean = a.substr(8)
		elif a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
		elif a.begins_with("--man="):
			man = a.substr(6)
		elif a.begins_with("--load="):
			load_kg = float(a.substr(7))
		elif a.begins_with("--size="):
			var p := a.substr(7).split("x")
			size = Vector2i(int(p[0]), int(p[1]))
	DirAccess.make_dir_recursive_absolute(out + "/frames")
	root.get_node("/root/Settings").set("library_motion", false)
	mc = MocapClean.new({}, StringName(man))
	labels = []
	for b: Array in BUILDS:
		labels.append("%s\n%d kg%s" % [b[0], int(BodyBuilds.mass(StringName(b[0]))), ", as cleaned" if b[0] == "average" else ""])
	_stage(size)
	for l in tags:
		l.font_size = 34
	var body_script = load("res://src/bodies/human_body.gd")
	for b: Array in BUILDS:
		var m = body_script.new()
		m.body_model = StringName(man)
		m.person_id = b[1]
		m.rng_seed = 7
		m.has_gun = false
		m.walk_clip = &"none"
		w.add_child(m)
		men.append(m)
	_line_up()
	for f in 20:
		await physics_frame
	var files := Array(DirAccess.get_files_at(clean)).filter(func(f: String) -> bool:
		return f.ends_with(".json") and not "@" in f and not f in ["report.json", "notes.json"])
	files.sort()
	var n := 0
	var lines := []
	var walk := &""
	for f: String in files:
		var nm := f.get_basename()
		if not only.is_empty() and not nm in only:
			continue
		var id := StringName("builds_film/" + nm)
		var datas := {}
		for b: Array in BUILDS:
			var path := clean.path_join(nm + ("" if b[0] == "average" else "@" + String(b[0])) + ".json")
			if not FileAccess.file_exists(path):
				continue
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			var c := MotionClip.new()
			c._read(id, d)
			c.build = StringName(d.get("build", ""))
			MotionClip._cache[id if b[0] == "average" else StringName("%s@%s" % [id, b[0]])] = c
			datas[b[0]] = d
		if nm.begins_with("walk") and walk == &"":
			walk = id
		if skip:
			continue
		# Every clip's feet close from the front, behind and the side (#1728; Sean on #1739: heels
		# down, and the soles flat across, not on their outside edges).
		for view in ["whole", "feet_front", "feet_behind", "feet_side"]:
			var res: Array = await _play_all(id, datas, nm, view, out, n)
			n = res[0]
			if view == "whole":
				for k in BUILDS.size():
					lines.append("%s %s: in the game, the standing feet slide %.3f m (the clip's own %.3f), the lowest sole %.3f m" % [
						nm, BUILDS[k][0], res[1][k][0], res[1][k][3], res[1][k][1]])
					print(lines[-1])
	if walk != &"":
		n = await _carry_live(walk, load_kg, out, n)
	var fo := FileAccess.open(out.path_join("builds_check.txt"), FileAccess.WRITE)
	fo.store_string("\n".join(lines) + "\n")
	fo.close()
	print("frames: %d" % n)
	quit()


## The four in a row, turned a little to the camera; for the feet straight on (front and behind)
## facing +z; for the side, in echelon (each a step further on) so from the side none hides another.
func _line_up(view := "") -> void:
	for i in men.size():
		var m = men[i]
		m.stop_clip()
		m.burden.drop()
		m.global_position = Vector3((i - 1.5) * SPREAD, 0.0, 0.0)
		m.global_rotation.y = PI * 0.85
		if view.begins_with("feet"):
			m.global_rotation.y = PI
		if view == "feet_side":
			m.global_position = Vector3((i - 1.5) * 0.5, 0.0, (1.5 - i) * 1.3)


## All four play the clip (each his build's version) from the start, filmed; returns [frames
## written, [[slide, lowest sole, off, the clip's own slide] a man]].
func _play_all(id: StringName, datas: Dictionary, nm: String, view: String, out: String, n: int) -> Array:
	_line_up(view)
	for f in 12:
		await physics_frame
	var len := 0.0
	var start := []
	for m in men:
		len = maxf(len, m.play_clip(id))
		start.append(m.global_transform)
	title.text = nm.replace("_", " ") + ("" if view == "whole" else "  (feet, %s)" % view.trim_prefix("feet_"))
	var ticks := int((len + 0.4) * Engine.physics_ticks_per_second)
	var track := []
	for m in men:
		track.append({})
	for t in ticks:
		await physics_frame
		for i in men.size():
			var m = men[i]
			var at: float = m.clip_time() * 30.0 if m.clip_playing() else -1.0
			if m.clip_playing() and m._clip_w >= 0.999 and absf(at - roundf(at)) < 0.01:
				var inv: Transform3D = (start[i] as Transform3D).affine_inverse()
				track[i][int(roundf(at))] = {&"l": _ends(m, &"foot_l", inv), &"r": _ends(m, &"foot_r", inv)}
		if t % 2 == 1:
			continue
		_aim_wide(view)
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/frames/%05d.png" % [out, n])
		n += 1
	var res := []
	for i in men.size():
		var d: Dictionary = datas.get(BUILDS[i][0], datas.get("average", {}))
		res.append(_measure(track[i], d) if not d.is_empty() else [0.0, 0.0, 0.0, 0.0])
	return [n, res]


## Each man walks on 3.5 m on his walk (his build's) with `kg` over his right shoulder, live.
func _carry_live(walk: StringName, kg: float, out: String, n: int) -> int:
	_line_up()
	var sacks := []
	for m in men:
		m.walk_clip = walk
		m.burden.carry(kg, &"shoulder")
		# The load to see: a man's length across his shoulders (a stand-in, not a body).
		var sack := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.16
		cap.height = 1.5
		sack.mesh = cap
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.36, 0.3, 0.24)
		sack.material_override = sm
		(m.pivots[&"chest"] as Node3D).add_child(sack)
		sack.position = (m._pivot_rest(&"neck") - m._pivot_rest(&"chest")) + Vector3(0.17, 0.2, 0.05)
		sack.rotation_degrees = Vector3(90, 0, 0)
		sacks.append(sack)
	title.text = "a %d kg man on his shoulder, leaned into live" % int(kg)
	var goals := []
	for m in men:
		goals.append(m.global_position + Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, m.global_rotation.y) * 3.5)
	var t := 0
	var done := false
	while not done and t < 60 * 9:
		await physics_frame
		done = true
		for i in men.size():
			if not men[i].walk_to(goals[i], 1.3, 1.0 / 60.0):
				done = false
		t += 1
		if t % 2 == 1:
			continue
		for i in men.size():
			var b: LoadLean = men[i].burden
			tags[i].text = "%s\n%.0f°, x%.2f" % [String(BUILDS[i][0]), float((b.leans.get(&"chest", Vector3.ZERO) as Vector3).z
				+ (b.leans.get(&"abdomen", Vector3.ZERO) as Vector3).z), b.step_scale()]
		_aim_wide("whole")
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/frames/%05d.png" % [out, n])
		n += 1
	for m in men:
		m.burden.drop()
		m.walk_clip = &"none"
	for s in sacks:
		s.queue_free()
	return n


func _aim_wide(view: String) -> void:
	_aim(view)
	var c := Vector3.ZERO
	for m in men:
		c += (m.pivots[&"pelvis"] as Node3D).global_position
	c /= men.size()
	c.y = 0.0
	if view == "whole":
		cam.global_position = c + Vector3(1.0, 1.4, 5.6)
		cam.look_at(c + Vector3(0.0, 0.9, 0.0))
	elif view == "feet_front":  # they face +z: low, straight at the toes
		cam.global_position = c + Vector3(0.0, 0.35, 3.6)
		cam.look_at(c + Vector3(0.0, 0.12, 0.0))
	elif view == "feet_behind":  # at the heels
		cam.global_position = c + Vector3(0.0, 0.35, -3.6)
		cam.look_at(c + Vector3(0.0, 0.12, 0.0))
	elif view == "feet_side":  # from his right, the echelon across the frame
		cam.global_position = c + Vector3(-4.4, 0.35, 0.0)
		cam.look_at(c + Vector3(0.0, 0.12, 0.0))
	else:
		cam.global_position = c + Vector3(0.8, 0.6, 3.8)
		cam.look_at(c + Vector3(0.0, 0.15, 0.0))
