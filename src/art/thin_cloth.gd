class_name ThinCloth
extends Node3D
## Cloth stretched on something: an awning, later a tent, a wagon's cover (#2312, art's). Nothing in the physics:
## the three systems that could meet it ask here, a line each, and a cloth of any kind answers by these calls:
##   - a ball's flight (Ballistics.step) and a splash's (BucketViewmodel._fly): `ball`, `met`;
##   - a building's save (Structure.to_dict, maybe_changed, untouched, from_dict): `state`, `changed`, `restore`.
## Fire needs no line: a cloth lights and heats through FireSystem's own calls (`fire_near`, `small_fire`) and hears
## Events.doused and Events.exploded.

## Every cloth in the world now.
static var all: Array[ThinCloth] = []
## On a structure: its cloths, wherever they've fallen (Array[ThinCloth]).
const META := &"thin_cloths"

## The building it's part of, and its name there (the save's key).
var structure: Node3D
var cloth_id := ""


func _enter_tree() -> void:
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)


## `s`'s from now on.
func belongs_to(s: Node3D, id: String) -> void:
	structure = s
	cloth_id = id
	var mine: Array = of(s)
	mine.append(self)
	s.set_meta(META, mine)


static func of(s: Node) -> Array:
	var out: Array = s.get_meta(META, [])
	return out.filter(func(c: Variant) -> bool: return is_instance_valid(c) and not (c as Node).is_queued_for_deletion())


# --- What a cloth answers ---------------------------------------------------------------------------

## Near enough to (from, to) to be worth asking (world)?
func near(_from: Vector3, _to: Vector3) -> bool:
	return false


## A ball of `diameter` m went from `from` to `to`: the holes it made, and the energy they cost it (J).
func take_ball(_from: Vector3, _to: Vector3, _diameter: float) -> float:
	return 0.0


## Where a line meets its cloth first (not through a hole in it): Vector3.INF if it doesn't.
func meets(_from: Vector3, _to: Vector3) -> Vector3:
	return Vector3.INF


## What's happened to it ({}: nothing), and that put back on one as made.
func save_dict() -> Dictionary:
	return {}


func load_dict(_d: Dictionary) -> void:
	pass


# --- What the game asks -----------------------------------------------------------------------------

## A ball flown from `from` to `to` this tick, `diameter` across: every cloth it went through holed. Returns what
## that cost it (J).
static func ball(from: Vector3, to: Vector3, diameter: float) -> float:
	var cost := 0.0
	for c in all:
		if c.near(from, to):
			cost += c.take_ball(from, to, diameter)
	return cost


## Where a drop going from `from` to `to` lands on a cloth (Vector3.INF: on none).
static func met(from: Vector3, to: Vector3) -> Vector3:
	var best := Vector3.INF
	for c in all:
		if c.near(from, to):
			var at := c.meets(from, to)
			if at != Vector3.INF and (best == Vector3.INF or from.distance_squared_to(at) < from.distance_squared_to(best)):
				best = at
	return best


## A structure's cloths for its save ({cloth_id: what's happened to it}), whether there's any, and back again.
static func state(s: Node) -> Dictionary:
	var out := {}
	if s.has_meta(META):
		for c: ThinCloth in of(s):
			var d := c.save_dict()
			if not d.is_empty():
				out[c.cloth_id] = d
	return out


static func changed(s: Node) -> bool:
	return s.has_meta(META) and not state(s).is_empty()


static func restore(s: Node, d: Dictionary) -> void:
	for c: ThinCloth in of(s):
		if d.has(c.cloth_id):
			c.load_dict(d[c.cloth_id])
