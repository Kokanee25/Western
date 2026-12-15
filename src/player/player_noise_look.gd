class_name PlayerNoiseLook
extends Node
## Look toward a noise (#1868; Sean, 2026-12-11: "a button to track a noise"). A loud sound you
## heard but couldn't see (off the screen, or behind a wall) is kept with its place for a few
## seconds; while you hold its key (Tab, mouse 4, the pad's d-pad right) the view eases toward it,
## turning first and then closing in a little, and letting go gives the view back where it is. It
## never moves the view on its own: only the key does. A small mark at the screen's edge, toward
## it, says there's something to look toward.
##
## A system, not a scene: it takes every sound the world makes (Events.noise: a shot, a blast, a
## shout, glass, timber, a door forced), the same ones people hear (Senses), by how far each carries.
## Its dials: NoiseLookTuning (config/noise_look.tres).

var player: Player
var tuning: NoiseLookTuning
## What there is to look toward: its place, what it was, and how long ago (s). `heard` false: nothing.
var heard := false
var at := Vector3.ZERO
var kind := &""
var age := 0.0
## Held this tick (the key down, and something to look toward when it went down).
var looking := false
## The zoom on the view now (the FOV times this; 1 none). WeaponViewmodel takes it into the FOV.
var zoom := 1.0

var _mark: Control


func _ready() -> void:
	if tuning == null:
		tuning = NoiseLookTuning.t()
	Events.noise.connect(_on_noise)
	var layer := CanvasLayer.new()
	layer.name = "NoiseMark"
	layer.layer = 5
	add_child(layer)
	_mark = _Mark.new()
	_mark.look = self
	_mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_mark)


## Whether there's something to look toward now.
func has_target() -> bool:
	return heard and age <= tuning.remember_s


func _on_noise(where: Vector3, loudness: float, what: StringName, source: Node) -> void:
	if player == null or not player.is_inside_tree() or looking:
		return  # (held, it stays on what it's turning to)
	if loudness < tuning.loud_m or _yours(source):
		return
	var eye := player.camera.global_position
	if eye.distance_to(where) > loudness * tuning.heard_share:
		return
	if _seen(where):
		return
	heard = true
	at = where
	kind = what
	age = 0.0


## A sound the screen says you heard, however far (a scene's voice told as "A man's voice, down the
## road": #1873, the sheriff's calls are shown from 360 m but a shout's noise carries 40): kept to look
## toward as any loud sound you couldn't see.
func hear(where: Vector3, what: StringName) -> void:
	if player == null or not player.is_inside_tree() or looking or _seen(where):
		return
	heard = true
	at = where
	kind = what
	age = 0.0


## You made it (your gun, your feet, your shove): you know where that was.
func _yours(source: Node) -> bool:
	return source != null and (source == player or player.is_ancestor_of(source))


## On the screen and nothing in the way: you saw it.
func _seen(where: Vector3) -> bool:
	var cam := player.camera
	var to := where - cam.global_position
	if to.length() < 0.5:
		return true
	var local := cam.global_basis.inverse() * to
	if local.z >= 0.0:
		return false  # behind you
	var half_v := deg_to_rad(cam.fov * 0.5)
	var vp := cam.get_viewport()
	var aspect := 16.0 / 9.0
	if vp != null:
		var size := vp.get_visible_rect().size
		if size.y > 0.0:
			aspect = size.x / size.y
	var half_h := atan(tan(half_v) * aspect)
	var share := tuning.seen_share
	if absf(atan2(local.x, -local.z)) > half_h * share or absf(atan2(local.y, -local.z)) > half_v * share:
		return false
	var rid: Array[RID] = [player.get_rid()]
	return Sight.clear(player, cam.global_position, where, rid, 0.6)


## Where it is from where you look (deg): x to the right, y up.
func off_view() -> Vector2:
	var cam := player.camera
	var to := at - cam.global_position
	var flat := Vector2(to.x, to.z)
	var want_yaw := atan2(-flat.x, -flat.y)
	var fwd := -cam.global_basis.z
	var yaw := atan2(-fwd.x, -fwd.z)
	var right := -rad_to_deg(wrapf(want_yaw - yaw, -PI, PI))
	var want_pitch := rad_to_deg(atan2(to.y, flat.length()))
	return Vector2(right, want_pitch - player.get_pitch_degrees())


func _physics_process(delta: float) -> void:
	if player == null:
		return
	if heard:
		age += delta
	var held := player.input_enabled and Input.is_action_pressed(&"look_noise")
	if not held:
		looking = false
	elif not looking and has_target():
		looking = true
	var on_it := false
	if looking:
		var off := off_view()
		var k := 1.0 - exp(-tuning.turn_rate * delta)
		var step := off * k
		var most := tuning.turn_most * delta
		if step.length() > most:
			step = step.normalized() * most
		player.add_look(step, false)
		on_it = off.length() <= tuning.on_it_deg
	zoom = move_toward(zoom, tuning.zoom if on_it else 1.0, absf(1.0 - tuning.zoom) * tuning.zoom_rate * delta)
	if player.weapon == null and player.camera:
		player.camera.fov = Settings.fov * zoom
	if not looking and heard and age > tuning.remember_s:
		heard = false
	_mark.queue_redraw()


## The mark: a small chevron at the edge of the screen toward the sound, fading as it's forgotten;
## a ring in the middle while you're on it.
class _Mark extends Control:
	var look: PlayerNoiseLook

	func _draw() -> void:
		if look == null or look.player == null or not look.has_target():
			return
		var fade := clampf(1.0 - look.age / maxf(look.tuning.remember_s, 0.01), 0.0, 1.0)
		var colour := Color(0.95, 0.9, 0.8, 0.55 * (0.4 + 0.6 * fade))
		var off := look.off_view()
		var mid := size * 0.5
		if off.length() <= look.tuning.on_it_deg * 2.0:
			draw_arc(mid, 14.0, 0.0, TAU, 24, colour, 1.5)
			return
		var dir := Vector2(off.x, -off.y).normalized()
		var r := minf(mid.x, mid.y) * 0.82
		var tip := mid + dir * r
		var side := Vector2(-dir.y, dir.x) * 7.0
		draw_polyline(PackedVector2Array([tip - dir * 10.0 + side, tip, tip - dir * 10.0 - side]), colour, 2.0)
