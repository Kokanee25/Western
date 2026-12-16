class_name CoffinCarry
extends RefCounted
## A coffin carried by two men (#1744: the funeral's, out of the undertaker's showroom and up to the
## grave; numbers in config/coffin_stock.json). The undertaker leads: his brain walks him by the
## town's places. His help is held (CivilianBrain.held) and walked a coffin's length behind him. The
## coffin rides on their shoulders between them, feet first, out of the world's physics while it's
## carried. Nothing is seen to pop: what you can't see of it (the men, the coffin, where they're going)
## is simply there (`skip`), as the funeral's mourners are (#1526).
##
## States: `fetch` (both walk to the shop's front door), `carry` (the coffin's out, on the way),
## `down` (set on the grave's boards: the bearers are the funeral's mourners again).

var folk: ValleyFolk
var shop: Node3D
var dead := "sheriff"
var lead: HumanBody
var help: HumanBody
var door := Vector3.ZERO
## Where the leader goes to set it down, and the coffin's place there (its base's middle, its +x east).
var near := Vector3.ZERO
var rest := Transform3D.IDENTITY
## The prop, once out of the shop.
var coffin: Node3D
var state := &"fetch"
var t := 0.0
var _sent := false
var _waits := false
## Taken up by both bearers at the door (#1994), not set down at the grave by nobody (a bearer never came).
var borne := false


static func _cfg(k: String, d: float) -> float:
	return float(CoffinStock.data().get(k, d))


func done() -> bool:
	return state == &"down"


func _ok(m: HumanBody) -> bool:
	return m != null and is_instance_valid(m) and m.is_inside_tree() and m.physiology.is_conscious() \
			and m.get_node_or_null(^"Brain") is CivilianBrain


func _brain(m: HumanBody) -> CivilianBrain:
	return m.get_node_or_null(^"Brain") as CivilianBrain


func _seen(at: Vector3) -> bool:
	return folk._you_see(at, 120.0)


## The coffin out of the shop now (its fact saved): the prop off its trestles, out of the world's
## physics (it's carried: no footing to find), into the town's space.
func take_out(street: Node3D, day: int, hour: float) -> Node3D:
	if coffin != null:
		return coffin
	coffin = CoffinStock.take_out(shop, dead, day, hour)
	if coffin == null:
		return null
	coffin.reparent(street, true)
	coffin.process_mode = Node.PROCESS_MODE_DISABLED
	return coffin


## Set on the grave's boards (out of the shop first if it never came out: nobody saw it go).
func put_down(street: Node3D, day: int, hour: float) -> void:
	if take_out(street, day, hour) != null:
		coffin.global_transform = rest
	if help != null and is_instance_valid(help) and _brain(help):
		_brain(help).held = false
	if lead != null and is_instance_valid(lead) and _brain(lead):
		_brain(lead).held = false
	state = &"down"


## One tick. `unseen` (the funeral's: the grave's place out of your view too) lets it skip ahead.
## Returns true while it still has the bearers (the funeral leaves them be).
func step(street: Node3D, delta: float, day: int, hour: float, grave_unseen: bool) -> bool:
	if state == &"down":
		return false
	t += delta
	var both := _ok(lead) and _ok(help)
	if not both:
		# A bearer not come yet (the funeral's gathering tries again), or down or gone: it's at the
		# grave once nobody would see it go (held where it is till then).
		if t > 20.0 and (coffin == null or not _seen(coffin.global_position)) and grave_unseen:
			put_down(street, day, hour)
		elif state == &"carry" and coffin != null:
			# (Dropped where they were: on the ground under it, not hung in the air.)
			var at := coffin.global_position
			coffin.global_position.y = folk.ground(at.x, at.z)
		return false
	var lb := _brain(lead)
	var hb := _brain(help)
	match state:
		&"fetch":
			if not _sent:
				_sent = true
				lb.rest_pose = &"stand"
				hb.rest_pose = &"stand"
				lb.go_to(door)
				hb.go_to(door + Vector3(0.0, 0.0, 1.2))
			var there := Funeral._flat(lead.global_position, door) < 2.5 and Funeral._flat(help.global_position, door) < 3.5
			if not there and not _seen(lead.global_position) and not _seen(help.global_position) and not _seen(door):
				lead.global_position = door
				help.global_position = door + Vector3(0.0, 0.0, 1.2)
				there = true
			if there:
				# (Out of the showroom unseen if it can be: you inside watching it, they wait a little.)
				var p := CoffinStock.prop(shop, CoffinStock.claim(dead, day, hour))
				if p != null and shop.is_ancestor_of(p) and _seen(p.global_position) and t < 60.0:
					return true
				if take_out(street, day, hour) == null:
					put_down(street, day, hour)
					return false
				lb.walk_speed = _cfg("pace", 1.0)
				lb.go_to(near)
				hb.held = true
				state = &"carry"
				borne = true
		&"carry":
			if not _seen(lead.global_position) and not _seen(help.global_position) and not _seen(coffin.global_position) and grave_unseen:
				put_down(street, day, hour)
				return false
			var apart := _cfg("apart_m", 2.1)
			var to_lead := lead.global_position - help.global_position
			to_lead.y = 0.0
			var gap := to_lead.length()
			# He keeps a coffin's length behind; the leader waits for him if he's fallen back.
			if gap > apart + 0.08:
				var aim := lead.global_position - to_lead.normalized() * apart
				help.walk_to(aim, clampf(_cfg("pace", 1.0) + (gap - apart) * 1.5, 0.3, 2.0), delta)
			var wait := gap > apart + 1.4
			if wait != _waits:
				_waits = wait
				lb.held = wait
			_lay_on_shoulders()
			if Funeral._flat(lead.global_position, near) < 0.9:
				put_down(street, day, hour)
				return false
	return true


## On their shoulders between them, feet first (its +x toward the leader).
func _lay_on_shoulders() -> void:
	if coffin == null:
		return
	var a := help.global_position
	var b := lead.global_position
	var x := Vector3(b.x - a.x, 0.0, b.z - a.z)
	if x.length() < 0.2:
		return
	x = x.normalized()
	var z := x.cross(Vector3.UP)
	var mid := (a + b) * 0.5 + Vector3.UP * _cfg("shoulder_m", 1.38)
	coffin.global_transform = Transform3D(Basis(x, Vector3.UP, z), mid)
