class_name TryDoorKick
extends Node
## `try doorkick on` (#2091): ChatGPT's "Door Kick 08" on Kett's barred cabin door (No Justice), in
## place of the game's cracking planks: the four boards stay whole and buckle inward between their
## battens a little more each kick, the seams opening (3 mm shut to ~29 mm after four), sunlight and
## dust through the seams, the bar tearing at its fibres before it snaps on the fifth, nails working
## loose, your standing foot planted and your boot meeting the bent face. The game's DoorKick still
## decides the hold, when the bar snaps and the way in (its numbers for this door are ChatGPT's while
## the switch is on: `CFG`, and the kick's timing in `doorkick/plant.gd`); with the switch off, or on
## any other door, nothing here runs. The layer's parts are `src/try/doorkick/` (made by ChatGPT).
##
## The mission adds one of these (`watch`); it does nothing until the switch is on and you're near.

## ChatGPT's numbers for the barred leaf (stage.gd): no fracture on the uprights (the boards bend),
## a livelier shudder and give, a harder burst.
const CFG := {"crack": 0.0, "crack_from": 1, "crack_most": 0, "cracks_late": 0,
	"splits_most": 0, "behind": 1.3, "behind_r": 0.001,
	"free_m": 0.048, "shudder_deg": 5.7, "shudder_hz": 5.4, "give_deg": 2.45,
	"burst_throw": 3.85, "burst_chips": 10, "burst_chip_speed": 2.85,
	"burst_dust": 10, "burst_dps": 746.0, "bang_shudder_deg": 3.6, "rebound": 0.15}
## Set up once you're this near the door (m): the leaf is made then, as it is at your first kick.
const NEAR_M := 14.0
const DIR := "res://src/try/doorkick/"

## What the layer's parts read (the lab's `g`).
var act: Node
var leaf: DoorLeaf
var p: Player
var world: Node3D
var stage: TryDoorKick
var wood: RefCounted
var boards: RefCounted
var shafts: RefCounted
var plant: RefCounted
var sole: RefCounted
var _old_cfg: Dictionary
var _up := false
## The boards' 81 bent shapes all built (one a frame from the set-up on, so no kick waits on one).
var _warm := false


static func watch(mission: Node) -> TryDoorKick:
	var w := TryDoorKick.new()
	w.name = "TryDoorKick"
	w.act = mission
	mission.add_child(w)
	return w


func _process(_delta: float) -> void:
	if not Try.on(&"doorkick"):
		if _up:
			_tear_down()
		return
	if _up and (not is_instance_valid(p) or leaf == null or leaf.kick == null or act.get(&"_leaf") != leaf):
		_tear_down()
	if not _up:
		_set_up()
	if not _up:
		return
	if not _warm:
		_warm = boards.warm(1) and shafts.warm(self, boards)
	if plant:
		plant.step(self)
	boards.step(self)
	if sole:
		sole.measure(self, true)
	wood.step(self)
	shafts.step(self, boards)


func _set_up() -> void:
	if act == null or not act.has_method(&"door_leaf") or act.get(&"shack") == null or act.get(&"hideout") == null:
		return
	p = act.player() as Player
	if p == null or act.door_open():
		return
	var door_at: Vector3 = act.hideout._shack_door(0.0)
	if p.global_position.distance_to(door_at) > NEAR_M:
		return
	var l: DoorLeaf = act.door_leaf()
	# Only the barred batten leaf this was made for: four uprights and a bar, not yet kicked in.
	if l == null or l.kick == null or l.kick.bar == null or l.kick.planks.size() != 4 or l.kick.burst:
		return
	leaf = l
	stage = self
	world = Node3D.new()
	world.name = "World"
	add_child(world)
	var door := leaf.kick
	_old_cfg = door.cfg
	door.cfg = door.cfg.duplicate(true)
	door.cfg.merge(CFG, true)
	# Your legs (the cut model's): the planted foot and the boot's contact; without them, the door alone.
	var legs: Array = p.body.legs if p.body != null else []
	if legs.size() >= 2 and legs[0] != null and legs[1] != null and legs[0].ok and legs[1].ok and p.shove != null:
		sole = load(DIR + "contact.gd").new()
		sole.setup(self)
		plant = load(DIR + "plant.gd").new()
		plant.setup(self)
	wood = load(DIR + "timber.gd").new()
	wood.setup(self)
	boards = load(DIR + "boards.gd").new()
	boards.setup(self)
	shafts = load(DIR + "sunlight.gd").new()
	shafts.setup(self, boards)
	_up = true


## The game's own door back: its numbers, the boards' meshes, your kick's timing.
func _tear_down() -> void:
	_up = false
	_warm = false
	if leaf != null and leaf.kick != null and not _old_cfg.is_empty():
		leaf.kick.cfg = _old_cfg
	if boards:
		boards.restore()
	if plant:
		plant.restore(self)
	if wood:
		wood.free_all()
	if is_instance_valid(world):
		world.queue_free()
	world = null
	leaf = null
	boards = null
	shafts = null
	wood = null
	plant = null
	sole = null
	_old_cfg = {}


func _exit_tree() -> void:
	if _up:
		_tear_down()
