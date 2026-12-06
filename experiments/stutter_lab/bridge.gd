extends BridgeLab
## The stutter lab (#1624): every drawn frame timed with the renderer's pipeline compiles counted in
## it, so a hitch on the first shot, fire, blood or blast is told from a compile or from the game's
## own work. Run by `run.sh` (a fresh start: the shader and pipeline caches cleared first).

const HELP := {
	"st_start": "st_start -> record every frame from now (its wall ms and the pipeline compiles in it)",
	"st_mark": "st_mark NAME -> name what's done next (each slow frame says the last mark)",
	"st_stop": "st_stop [MS] -> stop; the frames over MS (16.7) and the compiles, by mark",
	"st_new": "st_new -> what each step drew that the warm-up and the world at st_start hadn't (ShaderWarmup.draw_keys)",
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
	_frames.append({"ms": (now - _last_us) / 1000.0, "mark": _mark, "after": Engine.get_process_frames() - _mark_at, "compiles": d})
	_last_us = now


func _cmd_st_start(_a: Array) -> Dictionary:
	_frames.clear()
	_prev = _counters()
	_last_us = Time.get_ticks_usec()
	_mark = "start"
	_mark_at = Engine.get_process_frames()
	_seen = ShaderWarmup.drawn.duplicate()
	_seen.merge(ShaderWarmup.draw_keys(street))
	_new.clear()
	_on = true
	return {"counters": _prev}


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
	return {"new": _new}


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
