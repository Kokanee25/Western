class_name RoomShadows
extends Node
## The furnishings inside a building you're well away from cast no shadow (#2220). The sun and the moon draw every
## caster within 90 m again in each of their four shadow passes, and a chair in the store's back room, seen from the
## saloon or down the street, was one of ~450 such draws whose shadow falls on its own room's floor. The building's
## walls, floors, doors and roof cast as they always do (the light through its windows is theirs), and so does
## everything on its porch. Back within REACH of the building, before you could make out a chair's shadow through
## its window, they all cast again.
##
## Asked of the renderer and not set on the nodes: their own `cast_shadow` is PropBatch's and the props' to use. A
## prop made or changed meanwhile casts till the next look.

static var on := not "--no-room-shadows" in OS.get_cmdline_user_args()

## From the building's walls (m), and how much farther before they stop again.
const REACH := 30.0
const SLACK := 4.0
## Buildings looked at a frame.
const LOOKS := 2

## [the building, its furnishings' node, whether its room's casters are held]
var _rooms: Array = []
var _at := 0
## The building -> the instances held (RIDs are theirs: read again from the node when let go)
var _held := {}


func _ready() -> void:
	name = "RoomShadows"


func add(b: FalseFrontBuilding) -> void:
	if on:
		_rooms.append(b)


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _rooms.is_empty():
		return
	for k in mini(LOOKS, _rooms.size()):
		_at = (_at + 1) % _rooms.size()
		var b: Variant = _rooms[_at]
		if not is_instance_valid(b):
			_held.erase(b)
			_rooms.remove_at(_at)
			return
		look(b as FalseFrontBuilding, cam.global_position)


## Hold or let go a building's furnishings by how far `eye` is from its walls.
func look(b: FalseFrontBuilding, eye: Vector3) -> void:
	if not b.is_inside_tree():
		return
	var p := b.global_transform.affine_inverse() * eye
	var off := Vector2(maxf(maxf(-p.x, p.x - b.width), 0.0), maxf(maxf(-p.z, p.z - b.depth), 0.0)).length()
	if _held.has(b):
		if off < REACH:
			_let_go(b)
	elif off > REACH + SLACK:
		_hold(b)


func is_held(b: FalseFrontBuilding) -> bool:
	return _held.has(b)


func _hold(b: FalseFrontBuilding) -> void:
	var list: Array = []
	for g: GeometryInstance3D in _inside(b):
		# A cork, a label, a lamp's burner: under two pixels from here, and a draw a kind in every room.
		if g is MultiMeshInstance3D and StaticBatch.is_slight((g as MultiMeshInstance3D).multimesh.mesh):
			RenderingServer.instance_set_visible(g.get_instance(), false)
			list.append(g)
			continue
		# (A far lamp's shadow meshes, Layers.VIS_WALLS, aren't the sun's: its pool on the street keeps its shape.)
		if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or g.layers & Layers.ALL_BUT_WALLS == 0:
			continue
		# (A mesh that's only a shadow would be drawn if it stopped casting: it's put out of sight.)
		if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			RenderingServer.instance_set_visible(g.get_instance(), false)
		else:
			RenderingServer.instance_geometry_set_cast_shadows_setting(g.get_instance(), RenderingServer.SHADOW_CASTING_SETTING_OFF)
		list.append(g)
	_held[b] = list


func _let_go(b: FalseFrontBuilding) -> void:
	for g: Variant in _held[b]:
		if is_instance_valid(g):
			var i := g as GeometryInstance3D
			RenderingServer.instance_geometry_set_cast_shadows_setting(i.get_instance(), int(i.cast_shadow) as RenderingServer.ShadowCastingSetting)
			RenderingServer.instance_set_visible(i.get_instance(), i.is_visible_in_tree())
	_held.erase(b)


## What's drawn of a building's furnishings within its walls: its own, and its cells of PropBatch.
func _inside(b: FalseFrontBuilding) -> Array[GeometryInstance3D]:
	var out: Array[GeometryInstance3D] = []
	var f := b.get(&"_furnish") as Node
	if f == null:
		return out
	var inv := b.global_transform.affine_inverse()
	for g: GeometryInstance3D in f.find_children("*", "GeometryInstance3D", true, false):
		var at := inv * (g.global_transform * g.get_aabb()).get_center()
		if at.x > 0.0 and at.x < b.width and at.z > 0.0 and at.z < b.depth:
			out.append(g)
	var batch := PropBatch.for_prop(b)
	if batch:
		out.append_array(batch.cells_in(b))
	return out
