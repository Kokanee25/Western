class_name TryBrawlPlace
extends RefCounted
## `try brawl` (#2141): what's at a held man's back as you drive him, and what it does to him. ChatGPT's
## lab ran each place on its own guided lane (occidental08 the gallery rail, stair08 the open stair, window08
## the side sash, corner08 the wall pin), the room moved under one fixed route; here the place is whatever the
## game's own colliders say is behind him, wherever he is, and his body (HumanBody's ragdoll) and the
## building (Structure, BodyImpacts, WoodFracture) take the rest. Its speeds are the lab's (brawl.json `place`).
##
## Kinds: &"clear", &"wall" (anything fixed at his hips or above: the pin), &"bar" (the bar's counter),
## &"rail" (a rail or its balusters: the gallery's), &"window" (a sash or a pane), &"low" (a table, a chair,
## a stool: light, or under his hips: he goes over it), &"edge" (the floor gone from behind his heels: the
## stair's head, an open gallery edge).

## How far behind his middle a ball looks (m: his walk's ball is 0.26 round).
const BALL := 0.12
const HEIGHTS := [0.35, 0.7, 1.0, 1.35]


## What's behind `man` within `reach` m going `dir` (flat): {kind, at, collider, member, kit, gap}. `gap` is how
## far his back is from it (m).
static func behind(man: HumanBody, dir: Vector3, reach: float) -> Dictionary:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() < 0.01:
		return {"kind": &"clear"}
	flat = flat.normalized()
	var space := World.space(man)
	var feet := man.global_position
	var q := _query(BALL, Layers.WORLD | Layers.SIGHT_GLASS)
	var start := HumanBody.WALK_RADIUS - BALL
	# First how far each height goes (cheap), then what's there only for those near the nearest.
	var fracs: Array = []
	var near := INF
	for up: float in HEIGHTS:
		q.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * up + flat * start)
		q.motion = flat * reach
		var frac := space.cast_motion(q)
		fracs.append(frac)
		if frac[1] < 1.0:
			near = minf(near, reach * float(frac[0]))
	var hits: Array = []
	for i in HEIGHTS.size():
		var frac: PackedFloat32Array = fracs[i]
		if frac[1] >= 1.0 or reach * frac[0] > near + 0.25:
			continue
		var up: float = HEIGHTS[i]
		q.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * up + flat * (start + reach * frac[1]))
		q.motion = Vector3.ZERO
		var rest := space.get_rest_info(q)
		if not rest.is_empty():
			hits.append([reach * frac[0], up, instance_from_id(rest.collider_id), rest.point])
	# Of what's nearest (within a few cm), the highest says what it is: a wall's foot isn't a step to go over.
	var best := {}
	var top := -1.0
	for h: Array in hits:
		if float(h[0]) <= near + 0.06 and float(h[1]) > top:
			top = float(h[1])
			best = kind_of(h[2], h[3] as Vector3, feet.y, man)
			best.gap = float(h[0])
	# A window over a sill below his hips: the sash a hand's breadth past the wall under it is what he goes
	# through (window08: hips on the sill, his top out through the sash), his back meeting the sill.
	if not best.is_empty() and StringName(best.kind) in [&"wall", &"low"]:
		var hips := float(TryBrawl.cfg("place").get("hips_m", 0.85))
		for h: Array in hits:
			if float(h[1]) >= hips and float(h[0]) <= near + 0.25:
				var k := kind_of(h[2], h[3] as Vector3, feet.y, man)
				if StringName(k.kind) == &"window":
					best = k
					best.gap = near
					break
	if best.is_empty() or best.kind == &"clear":
		# Nothing standing behind him: is there floor behind his heels? Right behind them, he's at the edge (gap 0);
		# further back, it's coming.
		var edge := float(TryBrawl.cfg("place").get("edge_drop", 0.18))
		for back: float in [0.1, reach * 0.6]:
			var heel := feet + flat * (HumanBody.WALK_RADIUS + back) + Vector3.UP * 0.4
			var drop := _drop(space, heel, feet.y)
			if drop > edge:
				return {"kind": &"edge", "at": heel, "gap": 0.0 if back <= 0.1 else back, "drop": drop}
		return {"kind": &"clear", "gap": reach}
	return best


static var _queries := {}


## A ball query of `radius` on `mask`, made once (a brawl asks a few a tick).
static func _query(radius: float, mask: int) -> PhysicsShapeQueryParameters3D:
	var key := Vector2(radius, mask)
	var q: PhysicsShapeQueryParameters3D = _queries.get(key)
	if q == null:
		var shape := SphereShape3D.new()
		shape.radius = radius
		q = PhysicsShapeQueryParameters3D.new()
		q.shape = shape
		q.collision_mask = mask
		_queries[key] = q
	return q


## How far the floor (Layers.STAND: boards, treads, a stair's ramp) under `at` is below `feet_y` (1.2 if none).
## A ball, not a ray: a ray finds the crack between two boards.
static func _drop(space: PhysicsDirectSpaceState3D, at: Vector3, feet_y: float) -> float:
	var q := _query(0.05, Layers.STAND)
	q.transform = Transform3D(Basis.IDENTITY, at)
	q.motion = Vector3.DOWN * 1.2
	var frac := space.cast_motion(q)
	if frac[1] >= 1.0:
		return 1.2
	return feet_y - (at.y - 1.2 * float(frac[0]) - 0.05)


## What a collider behind him is, as the brawl takes it.
static func kind_of(c: Object, at: Vector3, feet_y: float, man: HumanBody) -> Dictionary:
	var out := {"kind": &"wall", "at": at, "collider": c}
	var hips := float(TryBrawl.cfg("place").get("hips_m", 0.85))
	if c is StructureMember:
		var m := c as StructureMember
		out.member = m
		var id := String(m.member_id)
		var kit := m.get_parent() as KitProp
		if kit != null:
			out.kit = kit
			if String(kit.kit_id) == "bar":
				out.kind = &"bar"
			elif kit.mass() < HumanBody.STAGGER_CARRIES * man._body_mass() or at.y - feet_y < hips:
				out.kind = &"low"
			return out
		if m.kind == &"glass" or id.contains("/window_") or id.contains("/sash"):
			out.kind = &"window"
		elif id.contains("/rail") or m.kind == &"baluster" or id.contains("baluster"):
			out.kind = &"rail"
		elif at.y - feet_y < hips:
			out.kind = &"low"
		return out
	if c is RigidBody3D:
		out.kind = &"low"
	elif at.y - feet_y < hips:
		out.kind = &"low"
	return out


## What a ball from `from` going `dir` meets within `reach` (a thrown man's chest in the air): kind_of's dict, or
## {kind: &"clear"}.
static func kind_of_at(man: HumanBody, from: Vector3, dir: Vector3, reach: float) -> Dictionary:
	var space := World.space(man)
	var shape := SphereShape3D.new()
	shape.radius = 0.18
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, from)
	q.motion = dir * reach
	q.collision_mask = Layers.WORLD | Layers.SIGHT_GLASS
	var frac := space.cast_motion(q)
	if frac[1] >= 1.0:
		return {"kind": &"clear"}
	q.transform.origin += q.motion * frac[1]
	q.motion = Vector3.ZERO
	var rest := space.get_rest_info(q)
	if rest.is_empty():
		return {"kind": &"clear"}
	return kind_of(instance_from_id(rest.collider_id), rest.point as Vector3, man.global_position.y, man)


## Driven into `seen` at `v` m/s: what it does. {"do": &"over" (launched over or through it), &"pin" (held
## against it), &"none"}; for a window or a rail over, `breaks`: the members to break first.
static func outcome(seen: Dictionary, v: float) -> Dictionary:
	var p := TryBrawl.cfg("place")
	match StringName(seen.get("kind", &"clear")):
		&"wall":
			return {"do": &"pin"}
		&"bar":
			return {"do": &"over", "lift": float(p.bar_lift)} if v >= float(p.over) else {"do": &"pin"}
		&"rail":
			return {"do": &"over", "lift": float(p.lift), "breaks": true} if v >= float(p.rail_over) else {"do": &"pin"}
		&"window":
			return {"do": &"over", "lift": float(p.window_lift), "breaks": true} if v >= float(p.window) else {"do": &"pin"}
		&"low":
			return {"do": &"over", "lift": float(p.lift)} if v >= float(p.low_over) else {"do": &"none"}
		&"edge":
			return {"do": &"over", "lift": 0.0} if v >= float(p.over) else {"do": &"none"}
	return {"do": &"none"}


## A window or a rail he's driven or thrown through gives: the panes and glazing bars round where his back
## meets it shatter and break (Structure.break_member, the game's own: glass shatters, wood snaps and
## settles); a rail's cap and the balusters by him go. Returns what broke.
static func give_way(seen: Dictionary, push: Vector3) -> Array[StringName]:
	var out: Array[StringName] = []
	var m := seen.get("member") as StructureMember
	if m == null or not is_instance_valid(m):
		return out
	var s := m.get_parent() as Structure
	if s == null:
		return out
	var at: Vector3 = seen.get("at", m.global_position)
	var window := StringName(seen.kind) == &"window"
	var radius := 0.75 if window else 0.6
	var list: Array[StructureMember] = []
	for o in s.get_children():
		var om := o as StructureMember
		if om == null or om.broken:
			continue
		var oid := String(om.member_id)
		var mine := (om.kind == &"glass" or oid.contains("/window_") or oid.contains("/sash")) if window \
				else (oid.contains("/rail") or om.kind == &"baluster" or oid.contains("baluster"))
		if not mine or om.world_aabb().grow(0.02).intersects(AABB(at - Vector3.ONE * radius, Vector3.ONE * radius * 2.0)) == false:
			continue
		# (A window's lining stays: it's the wall's; the sashes' wood and glass go.)
		if window and oid.contains("/lining"):
			continue
		list.append(om)
	for om in list:
		out.append_array(s.break_member(om, push))
	return out
