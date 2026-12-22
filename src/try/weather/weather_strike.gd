class_name WeatherStrike
extends RefCounted
## Where the lightning goes (#1825): the leader comes down over the town at a point the storm's dice give, and
## the tallest thing near enough draws it, else it's the ground. "Near enough" is the electrogeometric rule: a
## thing of height h gathers strokes from about `10 h^0.6` m round it (after Eriksson 1987's and IEEE Std 1243's
## attractive radius for masts and lines; the numbers a stroke of ordinary current). So the church tower and the
## tall fronts get far more than their share, and a shack in a gully next to none.

const RADIUS_K := 10.0
const RADIUS_POW := 0.6
## Lower than this (m) it's no higher than a man on a horse: nothing to draw a stroke.
const LEAST_M := 2.5


## What may be struck round `at`: [{at (its top), h (over its own ground), what ("roof", "tree"), id}].
static func things(tree: SceneTree, at: Vector2, reach: float, ground: Callable) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for n: Node in tree.get_nodes_in_group(&"structures"):
		var s := n as Structure
		if s == null or not s.is_inside_tree() or Vector2(s.global_position.x, s.global_position.z).distance_to(at) > reach + 40.0:
			continue
		var top := top_of(s)
		if top == Vector3.INF or Vector2(top.x, top.z).distance_to(at) > reach:
			continue
		var h := top.y - float(ground.call(top.x, top.z))
		if h >= LEAST_M:
			out.append({"at": top, "h": h, "what": &"roof", "id": String(s.structure_id)})
	var valley := tree.get_first_node_in_group(&"valley_world") as ValleyWorld
	if valley != null and valley.scatter != null:
		for t: Array in valley.scatter.trees_round(at, reach):
			out.append({"at": (t[0] as Vector3) + Vector3.UP * float(t[1]), "h": float(t[1]), "what": &"tree", "id": ""})
	return out


## A building's highest point, on its highest member (the church's tower, not the air over its nave); INF with none up.
static func top_of(s: Structure) -> Vector3:
	var best := Vector3.INF
	var y := -INF
	for m: Variant in s.members.values():
		var mm := m as StructureMember
		if mm == null or not is_instance_valid(mm):
			continue
		var box := mm.transform * AABB(-mm.size * 0.5, mm.size)
		if box.end.y > y:
			y = box.end.y
			var c := box.get_center()
			best = Vector3(c.x, y, c.z)
	return s.global_transform * best if best != Vector3.INF else best


## The one the leader over `at` goes to: the highest of those whose radius takes it in ({} the ground).
static func drawn(at: Vector2, list: Array[Dictionary]) -> Dictionary:
	var best := {}
	for t: Dictionary in list:
		var p: Vector3 = t.at
		if Vector2(p.x, p.z).distance_to(at) <= RADIUS_K * pow(float(t.h), RADIUS_POW) and (best.is_empty() or float(t.h) > float(best.h)):
			best = t
	return best


## The path of a stroke from `top` to `foot`: a line broken and broken again, each middle thrown off to the side by a
## share of its length (`rough`), with a few branches going down and out. [[Vector3...] the channel, [..] each branch].
static func path(top: Vector3, foot: Vector3, r: RandomNumberGenerator, rough := 0.13) -> Array:
	var pts := PackedVector3Array([top, foot])
	var long := top.distance_to(foot)
	var levels := clampi(int(log(long / 12.0) / log(2.0)), 3, 8)
	for _l in levels:
		var next := PackedVector3Array()
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var off := Vector3(r.randfn(0.0, 1.0), r.randfn(0.0, 0.35), r.randfn(0.0, 1.0)) * a.distance_to(b) * rough
			next.append(a)
			next.append((a + b) * 0.5 + off)
		next.append(pts[pts.size() - 1])
		pts = next
	var out := [pts]
	for _b in r.randi_range(2, 5):
		var from := pts[r.randi_range(1, int(pts.size() * 0.7))]
		var down := (foot - top).normalized()
		var side := Vector3(r.randfn(0.0, 1.0), 0.0, r.randfn(0.0, 1.0)).normalized()
		var to := from + (down + side * r.randf_range(0.5, 1.3)).normalized() * long * r.randf_range(0.08, 0.28)
		if to.y > foot.y + 5.0:
			out.append(_twig(from, to, r, rough))
	return out


static func _twig(a: Vector3, b: Vector3, r: RandomNumberGenerator, rough: float) -> PackedVector3Array:
	var pts := PackedVector3Array([a, b])
	for _l in clampi(int(log(a.distance_to(b) / 15.0) / log(2.0)), 2, 5):
		var next := PackedVector3Array()
		for i in pts.size() - 1:
			next.append(pts[i])
			next.append((pts[i] + pts[i + 1]) * 0.5
					+ Vector3(r.randfn(0.0, 1.0), r.randfn(0.0, 0.35), r.randfn(0.0, 1.0)) * pts[i].distance_to(pts[i + 1]) * rough)
		next.append(pts[pts.size() - 1])
		pts = next
	return pts
