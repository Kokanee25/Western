class_name PlayerLegs
extends Node3D
## Your legs and boots as you see them looking down and kicking (#1882; Sean, 2026-12-13: "that kick
## is still not looking good at all": the leg was a grey capsule). The painted Studio man's own legs
## (HeldHand.MODEL: his trousers and boots, the man whose sleeves and hands you have), cut out of his
## model as the hands are (HeldHand._cut) and skinned to a thigh, shin and foot that follow
## PlayerBody's hip and knee pivots each frame: the walk, the crouch, the seat and the kick move them
## as they moved the capsules.
##
## Leg space: the hip joint at the origin, facing -Z (the player's forward), up +Y; the man's model
## faces +Z, so it's turned half round. A leg whose model can't be loaded builds nothing (`ok` false)
## and the capsules stay.

## His hip joint's height in his model (m): the skeleton is scaled to PlayerBody.HIP_HEIGHT from it.
var model_hip := 0.9
var ok := false
var _skel: Skeleton3D
var _thigh_pivot: Node3D
var _knee_pivot: Node3D
## Bone rests (leg space): thigh, shin, foot.
var _rests: Array[Transform3D] = []
var _knee_at := Vector3.ZERO
## What they were last posed to (none yet: a scale of 0).
var _thigh_was := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
var _knee_was := Transform3D.IDENTITY

static var _sources := {}


## The leg on `side` (+1 the right, -1 the left), following these pivots.
static func make(side: float, thigh_pivot: Node3D, knee_pivot: Node3D, scale_to := 0.95) -> PlayerLegs:
	var src := source(side)
	if not src.has("mesh"):
		return null
	var l := PlayerLegs.new()
	l.name = "Leg" + ("R" if side > 0.0 else "L")
	l._thigh_pivot = thigh_pivot
	l._knee_pivot = knee_pivot
	l.model_hip = float(src.hip)
	l.scale = Vector3.ONE * (scale_to / maxf(l.model_hip, 0.5))
	l._skel = Skeleton3D.new()
	l._skel.name = "Skeleton"
	l.add_child(l._skel)
	var names: Array = src.names
	for i in names.size():
		var r: Transform3D = src.rests[names[i]]
		l._rests.append(r)
		l._skel.add_bone(names[i])
		l._skel.set_bone_rest(i, r)
		l._skel.set_bone_pose(i, r)
	l._knee_at = l._rests[1].origin
	var mi := MeshInstance3D.new()
	mi.name = "Leg"
	mi.mesh = src.mesh
	mi.skin = src.skin
	mi.material_override = HeldHand._material()
	mi.custom_aabb = AABB(Vector3(-0.5, -1.2, -1.2), Vector3(1.0, 2.0, 2.4))
	l._skel.add_child(mi)
	mi.skeleton = NodePath("..")
	l.ok = true
	return l


## The man's leg on `side` cut into leg space: {names, rests, mesh, skin, hip}; empty where his model
## isn't there.
static func source(side: float) -> Dictionary:
	var key := 1 if side > 0.0 else -1
	if _sources.has(key):
		return _sources[key]
	var out := {}
	_sources[key] = out
	var path := PeopleBodies.PATH % HeldHand.MODEL if PeopleBodies.has_model(HeldHand.MODEL) else ""
	var scene := load(path) as PackedScene if path != "" else null
	if scene == null:
		return out
	var root := scene.instantiate()
	var mi: MeshInstance3D = null
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).to_lower() == "body_skin":
			mi = m
	var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D if mi else null
	if skel == null or mi.skin == null:
		root.free()
		return out
	var rest := {}
	for b in skel.get_bone_count():
		rest[String(skel.get_bone_name(b))] = skel.get_bone_global_rest(b)
	if not (rest.has("thigh_r") and rest.has("thigh_l")):
		root.free()
		return out
	# Turned half round (he faces +Z, you face -Z): his leg that lands on your `side`.
	var turn := Basis(Vector3.UP, PI)
	var s := "r" if signf((turn * (rest["thigh_r"] as Transform3D).origin).x) == signf(side) else "l"
	var names := ["thigh_" + s, "shin_" + s, "foot_" + s]
	var hip: Vector3 = turn * (rest[names[0]] as Transform3D).origin
	var to_leg := Transform3D(turn, -hip)
	var rests := {}
	for n: String in names:
		rests[n] = (to_leg * (rest[n] as Transform3D)).orthonormalized()
	var cut := HeldHand._cut(mi, skel, names, {}, to_leg, {})
	root.free()
	if cut == null:
		return out
	var skin := Skin.new()
	for i in names.size():
		skin.add_bind(i, (rests[names[i]] as Transform3D).affine_inverse())
	out["names"] = names
	out["rests"] = rests
	out["mesh"] = cut
	out["skin"] = skin
	out["hip"] = (rest[names[0]] as Transform3D).origin.y
	return out


func _process(_delta: float) -> void:
	pose()


## The bones to the pivots' angles: the thigh about the hip, the shin and foot about the knee.
func pose() -> void:
	if not ok or _thigh_pivot == null:
		return
	var a := Transform3D(Basis(Vector3.RIGHT, _thigh_pivot.rotation.x), Vector3.ZERO)
	var kb := Basis(Vector3.RIGHT, _knee_pivot.rotation.x if _knee_pivot else 0.0)
	var k := Transform3D(kb, _knee_at - kb * _knee_at)
	# Standing still they aren't posed again (#2220, art's): a posed caster has every lamp and window light that
	# reaches it draw its whole shadow again (saloon B by day: ~1,300 draws a frame for two legs at rest).
	if a.is_equal_approx(_thigh_was) and k.is_equal_approx(_knee_was):
		return
	_thigh_was = a
	_knee_was = k
	_skel.set_bone_pose(0, a * _rests[0])
	_skel.set_bone_pose(1, a * k * _rests[1])
	_skel.set_bone_pose(2, a * k * _rests[2])


## Where the boot is (the foot bone's joint) in this leg's parent's space, as posed now.
func boot() -> Vector3:
	if not ok:
		return Vector3.ZERO
	return transform * _skel.get_bone_global_pose(2).origin
