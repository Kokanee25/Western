class_name LampAir
extends Node
## Clear air round each lit lamp's flame, under the real look (#2176: the bright square that flashed by saloon
## B's chandelier in the bake-off's pan). One FogVolume over the world (one draw), its shader
## (lamp_air.gdshader, which says why) taking the haze away within `lamp_air_radius` of the nearest
## `MAX` lit lamps whose light shows in the air; the list is made again every LOOK_S.
## Nothing is hidden by it: a lamp's chimney and the hot air over it hold no smoke, and the froxel the flame is
## in still takes the lamp's light at every point of it further off than that.

const SHADER := preload("res://src/render/lamp_air.gdshader")
const MAX := 32
const LOOK_S := 0.25

var _fog: FogVolume
var _material: ShaderMaterial
var _wait := 0.0
var _sent: PackedVector4Array = []


func _ready() -> void:
	if not GunSmoke.supports_fog_volumes():
		set_process(false)
		return
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_fog = FogVolume.new()
	_fog.name = "LampAirFog"
	_fog.shape = RenderingServer.FOG_VOLUME_SHAPE_WORLD
	_fog.material = _material
	_fog.visible = false
	add_child(_fog)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = LOOK_S
	look()


## The lamps looked at now (every LOOK_S; the tests).
func look() -> void:
	if _fog == null:
		return
	var radius := RoomLight.tune().lamp_air_radius
	# In the world whenever the real look is (no lamp lit: nothing taken away), so its shader is made at the load,
	# not as the first lamp is lit.
	var on := Settings.real_look and radius > 0.0
	if _fog.visible != on:
		_fog.visible = on
	var list := nearest(get_tree(), _camera_at(), radius) if on else PackedVector4Array()
	if list == _sent:
		return
	_sent = list
	var padded := list.duplicate()
	padded.resize(MAX)
	_material.set_shader_parameter(&"lamps", padded)
	_material.set_shader_parameter(&"count", float(list.size()))


func _camera_at() -> Vector3:
	var look := get_parent() as RealLook
	var vp := look.viewport() if look else null
	var cam := (vp if vp else get_viewport()).get_camera_3d()
	return cam.global_position if cam else Vector3.INF


## The lit lamps whose light shows in the air, the nearest MAX to `from` (INF: any), each its flame and `radius`.
static func nearest(tree: SceneTree, from: Vector3, radius: float) -> PackedVector4Array:
	var found: Array = []
	for n: Node in tree.get_nodes_in_group(&"oil_lamps"):
		var lamp := n as OilLamp
		if lamp == null or lamp._light == null or not lamp.is_inside_tree():
			continue
		var light := lamp._light
		if not lamp.shines() or not light.is_visible_in_tree() or light.light_volumetric_fog_energy <= 0.0:
			continue
		var at := light.global_position
		found.append([at.distance_squared_to(from) if from != Vector3.INF else 0.0, at])
	if found.size() > MAX:
		found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		found.resize(MAX)
	var out := PackedVector4Array()
	for f: Array in found:
		var at: Vector3 = f[1]
		out.append(Vector4(at.x, at.y, at.z, radius))
	return out


## What its shader was last sent (the tests).
func sent() -> PackedVector4Array:
	return _sent


func fog() -> FogVolume:
	return _fog
