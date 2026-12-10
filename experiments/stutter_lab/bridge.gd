extends BridgeLab
## The stutter lab (#1624): every drawn frame timed with the renderer's pipeline compiles counted in
## it, so a hitch on the first shot, fire, blood or blast is told from a compile or from the game's
## own work. Run by `run.sh` (a fresh start: the shader and pipeline caches cleared first).

const HELP := {
	"st_start": "st_start -> record every frame from now (its wall ms and the pipeline compiles in it)",
	"st_mark": "st_mark NAME -> name what's done next (each slow frame says the last mark)",
	"st_stop": "st_stop [MS] -> stop; the frames over MS (16.7) and the compiles, by mark",
	"st_new": "st_new -> what each step drew that the warm-up and the world at st_start hadn't (ShaderWarmup.draw_keys, things added in play too); blame: what was added in the frames before each surface compile",
	"st_try": "st_try KIND -> make one thing by the game's own code 3 m in front of the camera (burst: a wall hit's chips)",
	"st_warmup": "st_warmup -> the load's warm-up (ShaderWarmup.last: frames, ms, things, compiles); the cache files",
}

## RenderingServer's compile counters (Godot 4.4+): cumulative since the start.
const COUNTERS := {
	"canvas": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS,
	"mesh": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
	"surface": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
	"draw": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
	"special": RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION,
}

var _on := false
var _last_us := 0
var _mark := "start"
var _mark_at := 0
var _frames: Array = []
var _prev := {}
var _seen := {}
var _new := {}  # mark -> [keys first drawn in it]
var _added: Array[Node] = []  # geometry added since the last frame (keys read a frame later)
var _blame: Array = []  # frames with surface/mesh compiles: what was added just before
var _recent: Array = []  # [frame, keys] of the last frames' added things
var _snap := {}  # node id -> its draw keys, last frame (what changed on a node already there)


func _counters() -> Dictionary:
	var out := {}
	for k: String in COUNTERS:
		out[k] = RenderingServer.get_rendering_info(COUNTERS[k])
	return out


func _process(_delta: float) -> void:
	if not _on:
		return
	var now := Time.get_ticks_usec()
	var c := _counters()
	var d := {}
	for k: String in c:
		var n: int = int(c[k]) - int(_prev.get(k, 0))
		if n:
			d[k] = n
	_prev = c
	var keys := {}
	for n in _added:
		if is_instance_valid(n):
			var where := n.get_parent()
			var k := ShaderWarmup.draw_keys(n, false)
			for key in k:
				keys["%s @%s" % [key, (where.name if where else "?")]] = true
				if not _seen.has(key):
					_seen[key] = true
					_new[_mark] = (_new.get(_mark, []) as Array) + [key + " (added)"]
	_added.clear()
	var snap := {}
	for g in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var k := ShaderWarmup.draw_keys(g, false, null, true)
		if k.is_empty():
			continue
		var line := ",".join(PackedStringArray(k.keys())) + ("" if (g as GeometryInstance3D).is_visible_in_tree() else " (hidden)")
		snap[g.get_instance_id()] = line
		if _snap.has(g.get_instance_id()) and _snap[g.get_instance_id()] != line:
			keys["CHANGED %s @%s" % [line, g.name]] = true
		elif not _snap.is_empty() and not _snap.has(g.get_instance_id()):
			keys["SHOWN %s @%s/%s" % [line, g.get_parent().name, g.name]] = true
	_snap = snap
	_recent.append(keys.keys())
	if _recent.size() > 3:
		_recent.pop_front()
	if d.has("surface") or d.has("mesh"):
		# What's new in the whole street this frame (a mesh or material changed on a node already there).
		for key in ShaderWarmup.draw_keys(get_tree().root):
			if not _seen.has(key):
				_seen[key] = true
				_new[_mark] = (_new.get(_mark, []) as Array) + [key + " (changed)"]
		var near := {}
		for r: Array in _recent:
			for k in r:
				near[k] = true
		_blame.append({"mark": _mark, "compiles": d, "added": near.keys().slice(0, 200)})
	_frames.append({"ms": (now - _last_us) / 1000.0, "mark": _mark, "after": Engine.get_process_frames() - _mark_at, "compiles": d})
	_last_us = now


func _cmd_st_start(_a: Array) -> Dictionary:
	# The load's warm-up first (#1812): its heavy frames run several physics ticks each, so a `wait`
	# can end before it does, and its own draws were counted as play's.
	var waited := 0
	while get_tree().root.find_child("ShaderWarmup", true, false) != null and waited < 36000:
		await get_tree().process_frame
		waited += 1
	_frames.clear()
	_prev = _counters()
	_last_us = Time.get_ticks_usec()
	_mark = "start"
	_mark_at = Engine.get_process_frames()
	_seen = ShaderWarmup.drawn.duplicate()
	_seen.merge(ShaderWarmup.draw_keys(street))
	_new.clear()
	_blame.clear()
	_recent.clear()
	if not get_tree().node_added.is_connected(_on_added):
		get_tree().node_added.connect(_on_added)
	_on = true
	return {"counters": _prev, "warmup_frames_waited": waited}


func _on_added(n: Node) -> void:
	if _on and n is GeometryInstance3D:
		_added.append(n)


func _take_new() -> void:
	var now := ShaderWarmup.draw_keys(street)
	var fresh: Array = []
	for k in now:
		if not _seen.has(k):
			fresh.append(k)
			_seen[k] = true
	if not fresh.is_empty():
		_new[_mark] = (_new.get(_mark, []) as Array) + fresh


func _cmd_st_new(_a: Array) -> Dictionary:
	return {"new": _new, "blame": _blame}


func _cmd_st_mark(a: Array) -> Dictionary:
	_take_new()
	_mark = String(a[0]) if a.size() > 0 else "mark"
	_mark_at = Engine.get_process_frames()
	return {"mark": _mark}


func _cmd_st_stop(a: Array) -> Dictionary:
	_take_new()
	_on = false
	var over := float(a[0]) if a.size() > 0 else 1000.0 / 60.0
	var by_mark := {}
	var slow: Array = []
	for f: Dictionary in _frames:
		var m: Dictionary = by_mark.get(f.mark, {"frames": 0, "over": 0, "worst_ms": 0.0, "compiles": {}, "slow_with_compiles": 0,
				"worst_compiling_ms": 0.0, "worst_plain_ms": 0.0, "ms": []})
		(m.ms as Array).append(f.ms)
		if (f.compiles as Dictionary).is_empty():
			m.worst_plain_ms = maxf(m.worst_plain_ms, snappedf(f.ms, 0.1))
		else:
			m.worst_compiling_ms = maxf(m.worst_compiling_ms, snappedf(f.ms, 0.1))
		m.frames += 1
		m.worst_ms = maxf(m.worst_ms, snappedf(f.ms, 0.1))
		for k: String in f.compiles:
			m.compiles[k] = int(m.compiles.get(k, 0)) + int(f.compiles[k])
		if f.ms > over:
			m.over += 1
			if not (f.compiles as Dictionary).is_empty():
				m.slow_with_compiles += 1
			slow.append({"ms": snappedf(f.ms, 0.1), "mark": f.mark, "after": f.after, "compiles": f.compiles})
		by_mark[f.mark] = m
	for k: String in by_mark:
		var ms: Array = by_mark[k].ms
		ms.sort()
		by_mark[k].median_ms = snappedf(ms[ms.size() / 2], 0.1)
		by_mark[k].erase("ms")
	return {"frames": _frames.size(), "over_ms": over, "by_mark": by_mark, "slow": slow.slice(0, 60), "counters": _counters()}


func _cmd_st_try(a: Array) -> Dictionary:
	var cam := (street as Node).get_viewport().get_camera_3d()
	var at := cam.global_position - cam.global_basis.z * 3.0
	match String(a[0]) if a.size() > 0 else "burst":
		"burst":
			ImpactEffects.burst(street, at, Vector3.UP, Color(0.62, 0.5, 0.36), 10, 2.5, 0.045)
		"burst_through":  # (the far side's, a ball through a board)
			ImpactEffects.burst(street, at, Vector3.UP, Color(0.66, 0.54, 0.38), 8, 3.0, 0.04)
		"burst_new":  # (a colour and size never made)
			ImpactEffects.burst(street, at, Vector3.UP, Color(0.1, 0.2, 0.3), 8, 1.0, 0.033)
		"smoke_own":
			GunSmoke.spawn(street, at, -cam.global_basis.z, 1.0, true)
		"flash_light":
			ImpactEffects.muzzle_flash(street, at, false)
		"vm_flash":
			for vm in get_tree().root.find_children("*", "RevolverViewmodel", true, false):
				(vm as RevolverViewmodel).flash.fire()
		"shot_event":
			Events.shot_fired.emit(at, -cam.global_basis.z, get_tree().get_first_node_in_group(&"player"))
		"hit_fx", "carve", "dent":  # (on the member under the crosshair)
			var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position - cam.global_basis.z * 60.0)
			q.collision_mask = Layers.WORLD
			var hit := World.space(street).intersect_ray(q)
			if hit.is_empty() or not hit.collider is StructureMember:
				return {"ok": false, "error": "no member ahead", "hit": str(hit.get("collider"))}
			var m := hit.collider as StructureMember
			var p: Vector3 = hit.position
			var d := -cam.global_basis.z
			match String(a[0]):
				"hit_fx":
					Events.bullet_hit.emit({"position": p, "normal": hit.normal, "collider": m, "direction": d,
							"penetrated": true, "surface": &"wood"})
				"carve":
					m.carve_hit(p, p + d * 0.1, true, d, 0.0057, 80.0, 0.0)
				"dent":
					Dents.dent(m, p, 40.0, d)
			return {"member": str(m.get_path())}
	return {"at": at}


func _cmd_st_warmup(_a: Array) -> Dictionary:
	var files := {}
	for dir in ["user://vulkan", "user://shader_cache"]:
		files[dir] = _bytes(dir)
	return {"warmup": ShaderWarmup.last, "caches": files, "gpu": RenderingServer.get_video_adapter_name()}


## The files under `dir` and their bytes.
func _bytes(dir: String) -> Dictionary:
	var out := {"files": 0, "bytes": 0}
	for d in DirAccess.get_directories_at(dir):
		var sub := _bytes(dir.path_join(d))
		out.files += sub.files
		out.bytes += sub.bytes
	for f in DirAccess.get_files_at(dir):
		var fa := FileAccess.open(dir.path_join(f), FileAccess.READ)
		if fa:
			out.files += 1
			out.bytes += fa.get_length()
	return out
