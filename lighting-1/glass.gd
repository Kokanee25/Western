extends RefCounted
## One off-axis reflection shared by the four panes of the study window.
const WINDOW := "valley_saloon/front/window_808_154/"
const LAYER := 1 << 18
const SIZE := Vector2i(336, 240)
const HEIGHT := 2.92
const ATLAS := "res://surfaces-1/saloon-bay.png"
const MATERIAL := preload("res://lighting-1/glass.gdshader")

var _view: SubViewport
var _house: Structure
var _mirror: SubViewport
var _lens: Camera3D
var _panes: Array[Dictionary] = []
var _center := Vector3.ZERO
var _shown := false
var _last := Vector3.INF
var _age := 0.0
var _loading := false
var _failed := false


func _init(view: SubViewport, house: Structure) -> void:
	_view = view
	_house = house


func _prepare(atlas: Texture2D) -> void:
	_mirror = SubViewport.new()
	_mirror.name = "SaloonReflection"
	_mirror.size = SIZE
	_mirror.world_3d = _view.find_world_3d()
	_mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.add_child(_mirror)
	_lens = Camera3D.new()
	_lens.cull_mask &= ~(LAYER | Layers.VIS_HELD | Layers.VIS_EYES)
	_lens.environment = Environment.new()
	_lens.environment.background_mode = Environment.BG_SKY
	_lens.environment.tonemap_exposure = 0.25
	_mirror.add_child(_lens)
	for row: String in ["upper", "lower"]:
		for col in 2:
			var m := _house.get_member(StringName(WINDOW + row + "/pane%d_0" % col))
			if not m or m.broken:
				continue
			_house.unbatch(m)
			var mesh := m.drawn_node()
			var mat := ShaderMaterial.new()
			mat.shader = MATERIAL
			mat.set_shader_parameter(&"mirror", _mirror.get_texture())
			mat.set_shader_parameter(&"packed_bay", atlas)
			mat.set_shader_parameter(&"center", m.global_position)
			mat.set_shader_parameter(&"span", Vector2(m.size.x, m.size.y))
			mat.set_shader_parameter(&"tile", Vector2(416 * (1 - col), 336 if row == "lower" else 0))
			_panes.append({"member": m, "mesh": mesh, "before": mesh.material_override,
					"layers": mesh.layers, "mat": mat})
			_center += m.global_position
	_center /= maxi(1, _panes.size())
	for pane in _panes:
		pane.mat.set_shader_parameter(&"plane", _center)


func _show(on: bool, daylight: float) -> void:
	for pane in _panes:
		var mesh := pane.mesh as MeshInstance3D
		if not is_instance_valid(mesh):
			continue
		if on and is_instance_valid(pane.member) and not pane.member.broken:
			mesh.layers = LAYER
			mesh.material_override = pane.mat
			pane.mat.set_shader_parameter(&"daylight", daylight)
		elif mesh.material_override == pane.mat:
			mesh.material_override = pane.before
			mesh.layers = pane.layers
	_shown = on


func _visible(cam: Camera3D) -> bool:
	# Test the whole sash against each frustum plane, including close-up crops.
	for p in cam.get_frustum():
		if p.distance_to(_center) > absf(p.normal.x) * 0.88 + absf(p.normal.y) * 1.15 + 0.05:
			return false
	for pane in _panes:
		if is_instance_valid(pane.member) and not pane.member.broken and is_instance_valid(pane.mesh):
			return true
	return false


# Don't hold a sunny reflection for 0.4 s after the sky has changed.
func invalidate() -> void:
	_age = 0.4


func update(cam: Camera3D, delta: float, sky: Sky, daylight: float) -> void:
	var eye := cam.global_position
	if not _mirror:
		if _failed or not is_instance_valid(_house) or daylight < 0.01:
			return
		var range_sq := eye.distance_squared_to(_house.global_position)
		if range_sq > 55.0 * 55.0:
			return
		if not _loading:
			_loading = ResourceLoader.load_threaded_request(ATLAS, "Texture2D") == OK
			_failed = not _loading
			return
		if range_sq > 36.0 * 36.0 or ResourceLoader.load_threaded_get_status(ATLAS) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		var atlas := ResourceLoader.load_threaded_get(ATLAS) as Texture2D
		_loading = false
		if not atlas:
			_failed = true
			return
		_prepare(atlas)
	var distance := eye.distance_to(_center)
	var d := eye.z - _center.z
	if d < 0.16 or distance > 18.0 or daylight < 0.01 or not _visible(cam):
		if _shown:
			_show(false, 0.0)
		return
	_age += delta
	var moved := eye.distance_squared_to(_last) > 0.000025
	if _shown and _age < (1.0 / 20.0 if moved else 0.4):
		return
	_last = eye
	_age = 0.0
	_lens.environment.sky = sky
	_lens.global_position = Vector3(eye.x, eye.y, _center.z - d)
	_lens.look_at(_lens.global_position + Vector3.BACK, Vector3.UP)
	# Clip the saloon wall itself. The camera looks along +Z, so its right is -X.
	var near_z := d + 0.2
	var scale := near_z / d
	var shift := Vector2(eye.x - _center.x, _center.y - eye.y)
	_lens.set_frustum(HEIGHT * scale, shift * scale, near_z, 180.0)
	_mirror.render_target_update_mode = SubViewport.UPDATE_ONCE
	_show(true, daylight)


func dispose() -> void:
	if _loading:
		ResourceLoader.load_threaded_get(ATLAS)
	_show(false, 0.0)
	_panes.clear()
	if is_instance_valid(_mirror):
		_mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_mirror.queue_free()
