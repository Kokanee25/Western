extends SceneTree
## Before and after on film (#1413): each clip played by two of the game's men side by side, the
## take as captured on the left and as tools/mocap/mocap_clean.gd cleaned it on the right, on a
## floor ruled every half metre (a planted foot should stay on its mark); each clip twice, the whole
## man and then his feet close. Also the game-side check: each man's feet measured while he plays
## (the standing feet's slide, the lowest sole, how far the game's feet are from the clean pass's), one line a clip.
##   xvfb-run -a godot --path . --rendering-driver vulkan --fixed-fps 60 -s res://tools/mocap/film.gd -- \
##       --raw=DIR --clean=DIR --out=DIR [--only=a,b] [--man=private/sean_metahuman_t1_lod1] [--size=960x540] [--measure] [--labels=left,right]
## Frames: DIR/frames/%05d.png, 30 a second (tools/mocap/film.sh makes the mp4).

var vp: SubViewport
var w: Node3D
var cam: Camera3D
var title: Label3D
var tags: Array[Label3D] = []
var men := []
var labels := []
var mc: RefCounted
const GAP := 1.8
const MocapClean := preload("res://tools/mocap/mocap_clean.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var raw := ""
	var clean := ""
	var out := "/tmp/mocap_film"
	var only := []
	# The man the game's people are (the MetaHuman townsman when he's laid in, #1683), else a Studio man.
	var man: String = load("res://tools/mocap/clean_clips.gd").default_model()
	if man == "":
		man = "bold_cowboy_s3_talking"
	var size := Vector2i(960, 540)
	var measure := false
	labels = ["as captured", "cleaned"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--raw="):
			raw = a.substr(6)
		elif a.begins_with("--clean="):
			clean = a.substr(8)
		elif a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
		elif a.begins_with("--man="):
			man = a.substr(6)
		elif a.begins_with("--size="):
			var p := a.substr(7).split("x")
			size = Vector2i(int(p[0]), int(p[1]))
		elif a == "--measure":
			measure = true
		elif a.begins_with("--labels="):  # the two men's tags (a model's take beside its truth, #1684)
			labels = Array(a.substr(9).split(","))
	DirAccess.make_dir_recursive_absolute(out + "/frames")
	root.get_node("/root/Settings").set("library_motion", false)
	mc = MocapClean.new({}, StringName(man))
	_stage(size)
	var body_script = load("res://src/bodies/human_body.gd")
	for i in 2:
		var m = body_script.new()
		m.body_model = StringName(man)
		m.person_id = StringName("mocap_film_%d" % i)
		m.rng_seed = 7
		m.has_gun = false
		m.walk_clip = &"none"
		w.add_child(m)
		men.append(m)
	_place()
	for f in 20:
		await physics_frame
	var files := Array(DirAccess.get_files_at(clean)).filter(func(f: String) -> bool: return f.ends_with(".json") and not f in ["report.json", "notes.json"])
	files.sort()
	var n := 0
	var lines := []
	for f: String in files:
		var nm := f.get_basename()
		if not only.is_empty() and not nm in only:
			continue
		var pair := []
		var data := []
		for k in 2:
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string((raw if k == 0 else clean).path_join(f)))
			var c := MotionClip.new()
			var id := StringName("mocap_film/%s/%s" % ["raw" if k == 0 else "clean", nm])
			c._read(id, d)
			MotionClip._cache[id] = c
			pair.append(id)
			data.append(d)
		for view in (["whole"] if measure else ["whole", "feet"]):
			var res: Array = await _play(pair, data, nm, view, out, n, measure)
			n = res[0]
			if view == "whole":
				lines.append("%s: in the game, the standing feet slide %.3f -> %.3f m (the clip's own by this rule %.3f -> %.3f), the lowest sole %.3f -> %.3f m, the feet off the clean pass's by %.3f -> %.3f m" % [
					nm, res[1][0][0], res[1][1][0], res[1][0][3], res[1][1][3], res[1][0][1], res[1][1][1], res[1][0][2], res[1][1][2]])
				print(lines[-1])
	var fo := FileAccess.open(out.path_join("game_check.txt"), FileAccess.WRITE)
	fo.store_string("\n".join(lines) + "\n")
	fo.close()
	print("frames: %d" % n)
	quit()


func _place() -> void:
	for i in men.size():
		var m = men[i]
		m.stop_clip()
		m.global_position = Vector3((i - 0.5) * GAP, 0.0, 0.0)
		m.global_rotation.y = PI * 0.85  # facing the camera, a little to its left


## Both men play their clip from the start; returns [frames written, [[slide m, lowest sole m, the
## feet's furthest from the clean pass's own posing m] a man]]: measured on the game's men while the
## clip wholly leads (not its ease in and out, which is the game's), the standing frames by the
## clean pass's own rule on each man's clip.
func _play(pair: Array, data: Array, nm: String, view: String, out: String, n: int, measure: bool) -> Array:
	_place()
	for f in 12:
		await physics_frame
	var len := 0.0
	var start := []
	for i in 2:
		len = maxf(len, men[i].play_clip(pair[i]))
		start.append(men[i].global_transform)
	title.text = nm.replace("_", " ") + ("" if view == "whole" else "  (feet)")
	var ticks := int((len + 0.4) * Engine.physics_ticks_per_second)
	var track := [{}, {}]
	for t in ticks:
		await physics_frame
		for i in 2:
			var m = men[i]
			# Only the ticks on one of the clip's frames (at 60 a second every other one is between
			# two; its time is summed, so a between tick can round onto a frame, #1704).
			var at: float = m.clip_time() * 30.0 if m.clip_playing() else -1.0
			if m.clip_playing() and m._clip_w >= 0.999 and absf(at - roundf(at)) < 0.01:
				var fi := int(roundf(at))
				var inv: Transform3D = (start[i] as Transform3D).affine_inverse()
				track[i][fi] = {&"l": _ends(m, &"foot_l", inv), &"r": _ends(m, &"foot_r", inv)}
		if t % 2 == 1 or measure:
			continue
		_aim(view)
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/frames/%05d.png" % [out, n])
		n += 1
	return [n, [_measure(track[0], data[0]), _measure(track[1], data[1])]]


## A foot's heel and toe as the game posed them, in his frame as the clip began.
func _ends(m, sid: StringName, inv: Transform3D) -> Array:
	var s: Dictionary = m.anatomy.segments[sid]
	var node := m.pivots[sid] as Node3D
	var piv: Vector3 = m._pivot_rest(sid)
	return [inv * (node.global_transform * ((s.a as Vector3) - piv)), inv * (node.global_transform * ((s.b as Vector3) - piv))]


## [the standing feet's slide (m, summed), the lowest sole (m), the furthest a heel or toe is from
## where the clean pass's own posing puts it (m), the clean pass's own feet's slide by this same
## rule (m: the standing frames found on the clip as it is, which may be a few more than the frames
## the cleanup locked and reports, #1704)] over the frames the game played.
func _measure(track: Dictionary, d: Dictionary) -> Array:
	var c: Dictionary = mc.read(d)
	# The game starts a clip where he stands (its travel from its first frame, HumanBody._clip_now),
	# so the clean pass's posing is set there too (#1704: the carry's root began 2 cm out).
	var r0 := Vector3((c.root[0] as Vector3).x, 0.0, (c.root[0] as Vector3).z)
	for i in c.root.size():
		c.root[i] = (c.root[i] as Vector3) - r0
	var ps: Array = mc.poses(c)
	var on: Dictionary = mc.contacts(c, ps)
	var slide := 0.0
	var own := 0.0
	var sole := INF
	var off := 0.0
	var keys := track.keys()
	keys.sort()
	for k in keys.size():
		var fi: int = keys[k]
		if fi >= ps.size():
			continue
		for side: StringName in [&"l", &"r"]:
			var e: Array = track[fi][side]
			var fk: Array = mc.foot_points(ps[fi], side)
			for j in 2:
				sole = minf(sole, (e[j] as Vector3).y - mc.sole_r)
				off = maxf(off, (e[j] as Vector3).distance_to(fk[j]))
			if k > 0 and keys[k - 1] == fi - 1 and on[side][fi] and on[side][fi - 1]:
				var j := 0 if (track[fi - 1][side][0] as Vector3).y <= (track[fi - 1][side][1] as Vector3).y else 1
				var a: Vector3 = track[fi - 1][side][j]
				var b: Vector3 = e[j]
				slide += Vector2(b.x - a.x, b.z - a.z).length()
				var fa: Vector3 = mc.foot_points(ps[fi - 1], side)[j]
				own += Vector2(fk[j].x - fa.x, fk[j].z - fa.z).length()
	return [slide, sole, off, own]


func _aim(view: String) -> void:
	var c := Vector3.ZERO
	for m in men:
		c += (m.pivots[&"pelvis"] as Node3D).global_position
	c /= men.size()
	c.y = 0.0
	if view == "whole":
		cam.fov = 40.0
		cam.global_position = c + Vector3(1.6, 1.5, 5.6)
		cam.look_at(c + Vector3(0.0, 0.9, 0.0))
	else:
		cam.fov = 34.0
		cam.global_position = c + Vector3(1.0, 0.55, 3.4)
		cam.look_at(c + Vector3(0.0, 0.15, 0.0))
	for i in men.size():
		var p := (men[i].pivots[&"pelvis"] as Node3D).global_position
		tags[i].global_position = Vector3(p.x, 2.15 if view == "whole" else 0.9, p.z)
	title.global_position = c + Vector3(0.0, 2.55 if view == "whole" else 1.15, -0.5)


func _stage(size: Vector2i) -> void:
	vp = SubViewport.new()
	vp.size = size
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	w = Node3D.new()
	vp.add_child(w)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.6, 0.56)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.78, 0.74, 0.68)
	e.ambient_light_energy = 0.75
	env.environment = e
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	w.add_child(sun)
	sun.rotation_degrees = Vector3(-50, 20, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	cs.shape = box
	ground.add_child(cs)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box.size
	mesh.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.47, 0.37)
	mesh.material_override = mat
	ground.add_child(mesh)
	ground.position.y = -0.5
	w.add_child(ground)
	# Lines every half metre both ways: a planted foot stays on its square.
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.33, 0.27, 0.21)
	for k in range(-12, 13):
		for along in 2:
			var tick := MeshInstance3D.new()
			var tm := BoxMesh.new()
			tm.size = Vector3(0.015, 0.004, 12.0) if along == 0 else Vector3(12.0, 0.004, 0.015)
			tick.mesh = tm
			tick.material_override = tmat
			tick.position = Vector3(k * 0.5, 0.002, 0.0) if along == 0 else Vector3(0.0, 0.002, k * 0.5)
			w.add_child(tick)
	cam = Camera3D.new()
	w.add_child(cam)
	cam.current = true
	title = _label(64)
	for txt in labels:
		var l := _label(44)
		l.text = txt
		tags.append(l)



func _label(px: int) -> Label3D:
	var l := Label3D.new()
	l.font_size = px
	l.pixel_size = 0.004
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color(0.1, 0.08, 0.06)
	l.outline_size = 0
	l.no_depth_test = true
	w.add_child(l)
	return l
