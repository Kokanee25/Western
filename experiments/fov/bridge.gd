extends BridgeLab
## The field-of-view sheet (#1851): the player's own camera set to a vertical FOV, and the overlays
## hidden, so the same player-eye view can be shot at 75 / 65 / 60 / 55 degrees. `request.txt` here
## is the GPU runner's job (tools/gpu_render.py run); README.md says how the sheet is made.

const HELP := {
	"fov": "fov [DEG] -> the player's camera at DEG degrees vertical (and the held gun's rest FOV); answers it and the degrees across at the window's aspect",
	"fov_hold": "fov_hold PERSON X Y Z FX FY FZ | fov_hold PERSON over -> a valley man taken off his day and stood at X Y Z facing the point F (FolkRoster.seize, as acts do); over: given back",
	"fov_hud": "fov_hud on|off -> every CanvasLayer (the overlay, the touch layer, cards, hints) shown or hidden, for clean shots",
}


## Degrees across for a vertical FOV at this aspect (width / height).
static func across(vertical: float, aspect: float) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(vertical) * 0.5) * aspect))


func _cmd_fov(a: Array) -> Dictionary:
	var cam: Camera3D = player.camera
	if a.size() > 0:
		cam.fov = float(a[0])
		# The held gun eases the camera back to its own rest FOV each frame (WeaponViewmodel).
		for w in cam.find_children("*", "", true, false):
			if "_base_fov" in w:
				w.set("_base_fov", cam.fov)
	var size := get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(size.y, 1.0)
	return {"fov": snappedf(cam.fov, 0.1), "across": snappedf(across(cam.fov, aspect), 0.1), "aspect": snappedf(aspect, 0.001)}


func _cmd_fov_hud(a: Array) -> Dictionary:
	var show := a.size() > 0 and String(a[0]) == "on"
	var n := 0
	for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = show
		n += 1
	return {"hud": show, "layers": n}


## PERSON taken off his day and stood still at X Y Z facing F (FolkRoster.seize, as the acts do: the
## doctor in SheriffDies), so the same man is in every shot; `fov_hold PERSON over` gives him back.
func _cmd_fov_hold(a: Array) -> Dictionary:
	var vf := get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
	if vf == null or a.is_empty():
		return {"ok": false, "error": "fov_hold PERSON X Y Z FX FY FZ | fov_hold PERSON over"}
	var pid := StringName(a[0])
	if a.size() > 1 and String(a[1]) == "over":
		vf.release(pid)
		return {"over": String(pid)}
	if a.size() < 7:
		return {"ok": false, "error": "fov_hold PERSON X Y Z FX FY FZ"}
	var man := vf.seize(pid, vec(a, 1), vec(a, 4))
	if man == null:
		return {"ok": false, "error": "%s can't be held" % pid, "state": String(vf.state.get(pid, &""))}
	await physics_frames(10)
	return {"at": arr(man.global_position)}
