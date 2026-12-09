extends SceneTree
## A kick kept low (Sean, #1739: "not some ninja kick, it's more of a swipe or low kick to the chair
## legs"): the clip's kicking leg lowered by MocapClean.low_kick (its ankle's rise scaled to `--top`,
## the swing's timing and line kept), then the kick's marks the game places the kicker by
## (MotionClip.events: strike, reach_x/z, reach_m, kick_height_m, strike_hips_x/z) measured again on
## the lowered clip, the strike at the kicking ankle's fastest. Writes the clip's JSON in place.
##   godot --headless -s res://tools/mocap/low_kick.gd -- --clip=assets/animations/kick_back.json [--side=r] [--top=0.25]
## The .glb beside it (the retarget's record) is left as captured. Written for this project.


func _init() -> void:
	var path := ""
	var side := &"r"
	var top := 0.25
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--clip="):
			path = a.substr(7)
		elif a.begins_with("--side="):
			side = StringName(a.substr(7))
		elif a.begins_with("--top="):
			top = float(a.substr(6))
	if path == "":
		printerr("low_kick: --clip=FILE.json")
		quit(1)
		return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var out := lower(d, side, top)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(out.clip, "", false))
	f.close()
	print("low_kick %s: %s; events %s" % [path, out.report, out.clip.events])
	quit()


## `d` (a clip's JSON) with its `side` kick lowered to `top` m and its kick marks measured again:
## {"clip": the JSON, "report": what low_kick did}.
static func lower(d: Dictionary, side: StringName, top: float) -> Dictionary:
	var mc = load("res://tools/mocap/mocap_clean.gd").new({}, &"")
	var c: Dictionary = mc.read(d)
	var rep: Dictionary = mc.low_kick(c, side, top)
	var out: Dictionary = mc.write(d, c)
	var ps: Array = mc.poses(c)
	var ft := StringName("foot_" + side)
	var fps: float = c.fps
	var best := 1
	var fastest := -1.0
	for i in range(1, ps.size()):
		var v := ((ps[i].P[ft] as Vector3) - (ps[i - 1].P[ft] as Vector3)).length()
		if v > fastest:
			fastest = v
			best = i
	var hip: Vector3 = ps[best].P[&"pelvis"]
	var ank: Vector3 = ps[best].P[ft]
	var ev: Dictionary = (out.get("events", {}) as Dictionary).duplicate()
	ev["strike"] = snappedf(best / fps, 0.001)
	ev["reach_x"] = snappedf(ank.x - hip.x, 0.001)
	ev["reach_z"] = snappedf(ank.z - hip.z, 0.001)
	ev["reach_m"] = snappedf(Vector2(ank.x - hip.x, ank.z - hip.z).length(), 0.001)
	ev["kick_height_m"] = snappedf(ank.y - mc.ankle_rest, 0.001)
	ev["strike_hips_x"] = snappedf(hip.x, 0.001)
	ev["strike_hips_z"] = snappedf(hip.z, 0.001)
	out["events"] = ev
	rep["low_kick_top_m"] = top
	out["low_kick"] = rep
	return {"clip": out, "report": rep}
