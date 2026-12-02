extends RefCounted
## The social lab's tokens (#1423): the game's own classes with their bodies left unbuilt, so the minds
## that take a body (TownNews's `heard`/`saw_down`/`_rough`, TownRegard's `saw_harlan`, TownDrunk) run on
## them as they would in play. Each overrides only what builds or ticks a body: no mesh, skeleton,
## physics, PeopleTick or Senses' own looking. A token is a point in the stand-in world (`LabTown`), which
## answers what Senses would (who sees whom) by place and hour. Nothing of the minds is copied here.


## A HumanBody that's only a person: his id, his seed, his Physiology (alive, conscious), a position.
## Its `_ready` builds nothing (the game's builds the mesh, skeleton and hitboxes).
class Body:
	extends HumanBody

	func _enter_tree() -> void:
		pass  # (not PeopleTick's: nothing ticks him)

	func _exit_tree() -> void:
		pass

	func _ready() -> void:
		if physiology == null:
			physiology = Physiology.new()

	func _process(_delta: float) -> void:
		pass

	func face(_point: Vector3) -> void:
		pass  # (turning a body: the game's turns his skeleton, which a token hasn't)


## His Senses: who he sees is the stand-in world's answer (by place and hour), not a sight cone's.
class Sense:
	extends Senses
	var town: RefCounted

	func _ready() -> void:
		pass

	func _enter_tree() -> void:
		pass

	func _exit_tree() -> void:
		pass

	func sees(who: Node) -> bool:
		return town != null and town.call(&"token_sees", body, who)


## A CivilianBrain that never ticks (no chores, reactions or walking): calm unless the lab says not.
class Brain:
	extends CivilianBrain

	func _ready() -> void:
		pass

	func _enter_tree() -> void:
		pass

	func _exit_tree() -> void:
		pass


## Harlan: a Player that's only a place in the world (no controls, wounds or drink). `make` gives him
## the children his @onready vars look for (a head and camera, a shape, his body's stand-in).
class Harlan:
	extends Player

	static func make() -> Player:
		var h := Harlan.new()
		h.name = "Harlan"
		var head := Node3D.new()
		head.name = "Head"
		var cam := Camera3D.new()
		cam.name = "Camera3D"
		cam.current = false
		head.add_child(cam)
		h.add_child(head)
		var shape := CollisionShape3D.new()
		shape.name = "CollisionShape3D"
		h.add_child(shape)
		var b := Shape.new()
		b.name = "Body"
		h.add_child(b)
		return h

	func _ready() -> void:
		add_to_group(&"player")

	func _physics_process(_delta: float) -> void:
		pass


## His body's stand-in: a PlayerBody that builds nothing.
class Shape:
	extends PlayerBody

	func _ready() -> void:
		pass
