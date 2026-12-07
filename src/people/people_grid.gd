class_name PeopleGrid
## The living people (the `people` group, then the player), gathered once a physics frame and
## shared by everyone who looks (Senses), with a grid of where they stand, so a man's look takes in
## only those within his reach, not every man in the valley (#1439, docs/briefs/sixty-people.md
## step 1). Before, each look gathered both groups afresh and walked all of them.
##
## The list keeps the tree's order (the groups' as `get_nodes_in_group` gives them), so a look
## takes its men in the order it always did. Positions are where each man stood when the list was
## gathered (the frame's first look); `near` widens the reach by `SLACK` for a frame's step and his
## chest's offset from his feet, and the look itself reads each man where he is.

## The grid's square (m): a day's sight (62 m) spans about three a side.
const CELL := 32.0
## Added to a reach asked for: a man's chest can be ~1 m off his feet (lying), and he moves a
## little within the frame after the list was gathered.
const SLACK := 2.0

static var _frame := -1
static var _tree: SceneTree
## The people, in order, and where each stood.
static var people: Array[Node3D] = []
static var _pos := PackedVector3Array()
## Each man's place in `people` (by instance id).
static var _index := {}
## Grid square key -> the indices in `people` standing in it.
static var _cells := {}

## What each man shows a look, taken once a frame at the first look that asks (`shown`), by
## index: the points an eye picks him out by (`Senses.points_on`: head, chest, pelvis; your eye
## and middle), where the light on him is taken, how far off he can be picked out (`range_of` for
## `day`), how fast he moves, and whether he's down low. His parts are placed by the skeleton's
## writes after the men's ticks, so they're where every look in the frame would find them.
static var _shown := PackedByteArray()
static var _day := PackedFloat64Array()
static var lit := PackedVector3Array()
static var reach := PackedFloat32Array()
static var speed := PackedFloat32Array()
static var low := PackedByteArray()
## His points: `point_at[i]` the first in `points`, `point_n[i]` how many.
static var points := PackedVector3Array()
static var point_at := PackedInt32Array()
static var point_n := PackedInt32Array()


## Gathered again whatever the frame (tests that add a man and look within one frame).
static func invalidate() -> void:
	_frame = -1


## Nothing kept from the world that's gone (GameReset.clear_world, #1412): a look on a new world's first
## frame gathered afresh, not handed the last world's men, freed.
static func clear() -> void:
	_frame = -1
	_tree = null
	people.clear()
	_pos.clear()
	_index.clear()
	_cells.clear()


## The people this frame (gathered at the first ask of the frame).
static func refresh(tree: SceneTree) -> void:
	var f := Engine.get_physics_frames()
	if f == _frame and tree == _tree:
		return
	var t := Prof.start()
	_frame = f
	_tree = tree
	people.clear()
	_pos.clear()
	_index.clear()
	_cells.clear()
	points.clear()
	for g: StringName in [&"people", &"player"]:
		for n in tree.get_nodes_in_group(g):
			if not (n is Node3D) or not is_instance_valid(n) or not (n as Node3D).is_inside_tree():
				continue
			var i := people.size()
			var p := (n as Node3D).global_position
			people.append(n as Node3D)
			_pos.append(p)
			_index[n.get_instance_id()] = i
			var key := _key(p)
			# (A packed array is a value: taken out, added to and put back.)
			var cell: PackedInt32Array = _cells.get(key, PackedInt32Array())
			cell.append(i)
			_cells[key] = cell
	var n := people.size()
	# (Packed arrays are values: each resized by name.)
	_shown.resize(n)
	_shown.fill(0)
	low.resize(n)
	_day.resize(n)
	reach.resize(n)
	speed.resize(n)
	lit.resize(n)
	point_at.resize(n)
	point_n.resize(n)
	Prof.stop(&"people_grid", t)


## Takes what man `i` shows this frame (once), the light from the sky at `daylight`.
static func shown(i: int, daylight: float) -> void:
	if _shown[i] != 0 and _day[i] == daylight:
		return
	var who := people[i]
	_day[i] = daylight
	reach[i] = SightLight.range_of(who, daylight)
	if _shown[i] != 0:
		return  # (only the light asked of him differed: a test's own sky)
	_shown[i] = 1
	speed[i] = Senses.speed_of(who)
	low[i] = 1 if Senses.is_low(who) else 0
	point_at[i] = points.size()
	if who is HumanBody:
		# His head, chest and pelvis (`Senses.points_on`), the light taken at his chest
		# (`SightLight.lit_point`): each part's place read once.
		var parts := (who as HumanBody).parts
		var chest := Vector3.INF
		for sid: StringName in [&"head", &"chest", &"pelvis"]:
			var part := parts.get(sid) as Node3D
			if part:
				var p := part.global_position
				points.append(p)
				if sid == &"chest":
					chest = p
		lit[i] = chest if chest != Vector3.INF else who.global_position + Vector3.UP * 1.2
	else:
		lit[i] = SightLight.lit_point(who)
		points.append_array(PackedVector3Array(Senses.points_on(who)))
	point_n[i] = points.size() - point_at[i]


## Where `who` is in this frame's list (-1 if he isn't in it).
static func index_of(who: Object) -> int:
	return _index.get(who.get_instance_id(), -1) if is_instance_valid(who) else -1


## The indices (in `people`, ascending: the list's order) of those standing within `reach` (plus
## `SLACK`) of `at` across the ground.
static func near(tree: SceneTree, at: Vector3, reach: float) -> PackedInt32Array:
	refresh(tree)
	var out := PackedInt32Array()
	var r := reach + SLACK
	var r2 := r * r
	var lo := _cell_of(at - Vector3(r, 0.0, r))
	var hi := _cell_of(at + Vector3(r, 0.0, r))
	for cx in range(lo.x, hi.x + 1):
		for cz in range(lo.y, hi.y + 1):
			var key := _pack(cx, cz)
			if not _cells.has(key):
				continue
			for i: int in _cells[key]:
				var p := _pos[i]
				var dx := p.x - at.x
				var dz := p.z - at.z
				if dx * dx + dz * dz <= r2:
					out.append(i)
	out.sort()
	return out


static func _cell_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


static func _key(p: Vector3) -> int:
	var c := _cell_of(p)
	return _pack(c.x, c.y)


static func _pack(cx: int, cz: int) -> int:
	return (cx + 1048576) * 2097152 + (cz + 1048576)
