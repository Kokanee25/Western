extends SceneTree
## The camera tour (docs/briefs/review-tools.md item "tour video"): a fixed, smooth 30-second path
## through the valley's town (#1753: never the old street), so every build has a video Sean can watch
## on his phone. Down Main Street at golden hour, up to saloon B and in, across its bar room while
## night falls, and out into the street at night. Only the saloon's part of the valley is built
## (ValleyRegion, 60 m: #1615). Run under Movie Maker so every frame is written:
##
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver vulkan \
##       --resolution 1280x720 --fixed-fps 30 --write-movie build/tour/frame.png \
##       -s res://tools/tour.gd -- [--render=960x540] [--light]
##   ffmpeg -framerate 30 -start_number 3 -i build/tour/frame%08d.png -c:v libx264 -pix_fmt yuv420p -crf 30 tour.mp4
##
## (-start_number 3: the first frames are written before the street is up and the tour's camera
## takes over, with the key help on screen.)
##
## --render=WxH renders the 3D at that size (scaled up to the window, as F2 does; default the
## window's own size). --light turns off the volumetric haze and SSAO to render faster (CI).
## --look=FILE applies a look preset first, as the game does. --frames=N stops after N frames and
## --start=S begins S seconds in (previews).

const SECONDS := 30.0
## The path: [time s, eye position, looking at, hour], in saloon B's space (x along its front from
## its east corner, z back from Main Street, its floor at 0.95). Catmull-Rom through the points, the
## hour eased between them.
const LOT := "saloon"
const PATH := [
	[0.0, Vector3(34.0, 1.8, -11.0), Vector3(-30.0, 3.0, -8.0), 17.6],
	[5.0, Vector3(24.0, 1.8, -9.0), Vector3(-30.0, 2.5, -6.0), 17.62],
	# In by the corner doors: the cut corner's diagonal from (10.36, 0) to (12.8, 2.44), its doors'
	# middle (11.58, 1.22), the iron column on the corner (12.8, 0) in line with them; the curve
	# crosses within 0.1 m of the doors' middle and ~0.9 m from the column (checked numerically).
	[9.0, Vector3(11.6, 1.9, -5.0), Vector3(11.58, 2.6, 1.22), 17.65],
	[12.5, Vector3(12.0, 2.6, -0.6), Vector3(9.0, 2.6, 3.8), 17.68],
	[15.5, Vector3(10.4, 2.65, 3.0), Vector3(4.05, 2.6, 10.5), 17.7],
	[19.0, Vector3(6.5, 2.65, 7.5), Vector3(2.5, 2.2, 11.0), 19.0],
	[23.0, Vector3(1.2, 2.65, 12.3), Vector3(8.34, 2.4, 3.5), 23.2],
	# Out the same way.
	[26.0, Vector3(10.4, 2.65, 3.0), Vector3(12.6, 2.5, -1.5), 23.4],
	[28.0, Vector3(12.0, 2.6, -0.6), Vector3(12.5, 2.2, -6.0), 23.45],
	[30.0, Vector3(12.5, 1.9, -6.5), Vector3(-30.0, 3.0, -8.0), 23.5],
]

## Frames a second of the video (run with --fixed-fps 30 so each frame is this much game time).
const FPS := 30.0

var _camera: Camera3D
var _path := []
var _clock: Node
var _building: Node3D
var _frame := 0
var _stop_at := -1


func _initialize() -> void:
	var render := Vector2i.ZERO
	var light := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--render="):
			var p := a.substr(9).split("x")
			render = Vector2i(int(p[0]), int(p[1]))
		elif a == "--light":
			light = true
		elif a.begins_with("--frames="):
			_stop_at = int(a.substr(9))
		elif a.begins_with("--start="):
			_frame = int(float(a.substr(8)) * FPS)
	# Its frames go in build/tour: a .gdignore there keeps the editor from importing 900 PNGs.
	DirAccess.make_dir_recursive_absolute("res://build/tour")
	if not FileAccess.file_exists("res://build/tour/.gdignore"):
		FileAccess.open("res://build/tour/.gdignore", FileAccess.WRITE).store_string("")
	var settings := root.get_node(^"Settings")
	settings.autosave = false
	if render != Vector2i.ZERO:
		settings.internal_resolution = render
	settings.set_world(&"valley")
	# No mission's start (its captions would be in the picture): a window's plain start asks them.
	load("res://src/missions/missions.gd").forced = false
	var cams := []
	for p: Array in PATH:
		cams.append(p[1])
	load("res://src/world/valley_region.gd").for_render(LOT, cams)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	for n in ["DebugOverlay", "LookPanel", "TouchLayer"]:
		var c := main.get_node_or_null(NodePath(n)) as CanvasLayer
		if c:
			c.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var street := main.find_child("Valley", true, false) as Node3D
	_clock = street.find_child("DayCycle", true, false)
	_clock.set_physics_process(false)  # the tour sets the hour itself
	var player := street.get_node(^"Player")
	player.input_enabled = false
	player.global_position = Vector3(0.0, -50.0, 0.0)  # out of the way, out of shot
	player.set_physics_process(false)
	for w in player.get(&"weapons"):
		w.visible = false
	# The valley's place names (its markers' labels) are a map's, not the picture's.
	for l in street.find_children("*", "Label3D", true, false):
		l.visible = false
	_building = street.get(&"buildings").get(LOT)
	# The camera walks through the saloon's doors: their leaves set aside, as the labs' inside views.
	for m in _building.get_members():
		if String(m.member_id).contains("/door_"):
			_building.unbatch(m)
			m.visible = false
	if light:
		var env: Environment = load("res://src/debug/look_preset.gd").environment(self)
		env.volumetric_fog_enabled = false
		env.ssao_enabled = false
	_camera = Camera3D.new()
	_camera.name = "TourCamera"
	street.add_child(_camera)
	var eye: Camera3D = player.camera
	_camera.attributes = eye.attributes
	_camera.cull_mask = eye.cull_mask & ~load("res://src/bodies/layers.gd").VIS_HELD
	_camera.fov = 70.0
	_camera.near = eye.near
	_camera.far = eye.far
	_camera.make_current()
	load("res://src/render/depth_mosaic.gd").apply(_camera, settings.mosaic, settings.MOSAIC_K, settings.MOSAIC_STEPS)
	if _stop_at > 0:
		_stop_at += _frame
	_path = laid_out()
	_place(float(_frame) / FPS)
	process_frame.connect(_step)


func _step() -> void:
	_frame += 1
	var t := float(_frame) / FPS
	_place(t)
	if t >= SECONDS or (_stop_at > 0 and _frame >= _stop_at):
		process_frame.disconnect(_step)
		quit()


## PATH in the world: through the saloon's building as it stands.
func laid_out() -> Array:
	var out := []
	for p0: Array in PATH:
		var p := p0.duplicate()
		p[1] = _building.to_global(p[1])
		p[2] = _building.to_global(p[2])
		out.append(p)
	return out


func _place(t: float) -> void:
	var i := 0
	while i < _path.size() - 2 and t > float(_path[i + 1][0]):
		i += 1
	var a: Array = _path[i]
	var b: Array = _path[i + 1]
	var u := clampf((t - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
	var p0: Array = _path[maxi(i - 1, 0)]
	var p3: Array = _path[mini(i + 2, _path.size() - 1)]
	var eye := _spline(p0[1], a[1], b[1], p3[1], u)
	var look := _spline(p0[2], a[2], b[2], p3[2], u)
	var hour := lerpf(float(a[3]), float(b[3]), smoothstep(0.0, 1.0, u))
	_camera.global_position = eye
	_camera.look_at(look, Vector3.UP)
	if absf(hour - _clock.time_of_day) > 0.0005:
		_clock.set_time(hour)


static func _spline(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, u: float) -> Vector3:
	var u2 := u * u
	var u3 := u2 * u
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * u3)
