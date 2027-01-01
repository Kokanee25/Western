class_name WallOccluders
extends Node
## Buildings' walls and floors hide what's behind them from the renderer (#2220): a room you can't see isn't drawn,
## nor is a lamp whose whole reach is behind a wall given its shadow passes. A few rectangles a wall (sections),
## worked out from the boards themselves, never from the plan: a section is only ever laid where boards of one
## layer stand edge to edge, so a window, a doorway, a gap between boards or a board left off is never covered.
## The instant anything happens to a board of a section (a ball through it, a kick, a blast, burnt away, fallen)
## that section is gone, before the next frame is drawn, and it never comes back: what shows through the hole is
## drawn (tests/test_wall_occluders.gd). A door's leaf and glass are never part of one.
##
## A building's sections are one occluder mesh, made again without the lost ones: Godot's occlusion is a low
## picture of the occluders drawn on the CPU, so a few big rectangles cost less than a board each, and its own
## rule (a thing unseen for nine frames goes, a thing seen is back at once) keeps a turn of the head clean.
## The sun's shadow passes don't ask it. Off: `-- --no-occluders` (the measure's before).

static var on := not "--no-occluders" in OS.get_cmdline_user_args()

## The grid a layer's cover is counted on (m). A square counts as shut when boards right across it leave no slit over
## 4 mm (24 places a square, `_places`; a joint that fine is drawn shut, scan_wood's `joint_close`), or when one layer's boards fill this much of it (boards' ends, a floor's joints).
const CELL := 0.1
const PLACES := 24
const ALL := (1 << PLACES) - 1
const FULL := 0.955
## A section is at most this wide (so a hole opens a bay, not the wall), and at least this big (m2).
const WIDE := 2.4
const LEAST := 0.5
## Boards this thin (m) make a layer; two faces this near are one layer.
const THIN := 0.08
const LAYER := 0.005
## A layer within this of another lies on it: a batten shuts the joint of the siding it's nailed over.
const ON := 0.036
## Of the layers of one wall (siding, inside boards) the one that hides most is used: layers this near are one wall.
const WALL := 0.35
## A layer of less than this (m2) isn't worth a rectangle.
const LAYER_LEAST := 1.5
## Sections looked over a frame, besides the ones an event names (`_look_over`).
const LOOKS := 6

## Structure -> {"sections": [[corners PackedVector3Array(4), [member ids]] or null once open], "of": {id: [section]},
## "occluder": RID, "instance": RID}
var _of := {}
## Structure -> {"layers", "sections", "task"}, its sections being cut on a worker.
var _jobs := {}
var _dirty := {}
var _queued := false
var _turn: Array = []
var _at := 0


static func find(world: Node) -> WallOccluders:
	return world.get_node_or_null(^"WallOccluders") as WallOccluders


func _ready() -> void:
	name = "WallOccluders"
	Events.member_broken.connect(_on_broken)


func _exit_tree() -> void:
	for st: Variant in _jobs:
		WorkerThreadPool.wait_for_task_completion(_jobs[st].task)
	_jobs.clear()
	for st: Variant in _of.keys():
		_forget(st)


## A building just built (every member a node, nothing resting as rows yet): its sections worked out and laid.
func add(st: Structure) -> void:
	if not on or st == null or _of.has(st) or _jobs.has(st):
		return
	# Cut on a worker: about a second for the biggest (the hotel), and nobody waits for it.
	var job := {"layers": layers_of(st), "sections": []}
	job.task = WorkerThreadPool.add_task(func() -> void: job.sections = cut(job.layers), false, "wall occluders")
	_jobs[st] = job


## Wait for every building's sections (tests, the census).
func wait() -> void:
	for st: Variant in _jobs.keys():
		_take(st)


func _take(st: Variant) -> void:
	var job: Dictionary = _jobs[st]
	WorkerThreadPool.wait_for_task_completion(job.task)
	_jobs.erase(st)
	if is_instance_valid(st) and (st as Structure).is_inside_tree():
		_begin(st, job.sections)


func _begin(st: Structure, sections: Array) -> void:
	if sections.is_empty():
		return
	for i in sections.size():
		for id: StringName in sections[i][1]:
			if not _stands(st, id):  # (something happened to it while they were cut)
				sections[i] = null
				break
	var of := {}
	for i in sections.size():
		if sections[i] == null:
			continue
		for id: StringName in sections[i][1]:
			var in_: PackedInt32Array = of.get(id, PackedInt32Array())
			in_.append(i)
			of[id] = in_  # (a packed array in a dictionary is a copy: written back)
	var occ := RenderingServer.occluder_create()
	var inst := RenderingServer.instance_create2(occ, st.get_world_3d().scenario)
	RenderingServer.instance_set_transform(inst, st.global_transform)
	_of[st] = {"sections": sections, "of": of, "occluder": occ, "instance": inst}
	_turn.append(st)
	st.member_hurt.connect(_on_hurt.bind(st))
	st.tree_exiting.connect(_forget.bind(st), CONNECT_ONE_SHOT)
	_lay(st)
	st.get_viewport().use_occlusion_culling = true


func _forget(st: Variant) -> void:
	var e: Dictionary = _of.get(st, {})
	if e.is_empty():
		return
	RenderingServer.free_rid(e.instance)
	RenderingServer.free_rid(e.occluder)
	_of.erase(st)
	_turn.erase(st)
	_dirty.erase(st)
	if is_instance_valid(st):
		var s := st as Structure
		if s.member_hurt.is_connected(_on_hurt.bind(s)):
			s.member_hurt.disconnect(_on_hurt.bind(s))


## How many sections a building has, and how many still stand shut (tests, the census).
func count(st: Structure) -> Vector2i:
	var e: Dictionary = _of.get(st, {})
	if e.is_empty():
		return Vector2i.ZERO
	return Vector2i(e.sections.size(), e.sections.filter(func(s: Variant) -> bool: return s != null).size())


func _on_hurt(m: StructureMember, st: Structure) -> void:
	_open(st, m.member_id)


## (The signal names the member alone: whichever building has lost one of that name.)
func _on_broken(id: StringName) -> void:
	for st: Structure in _of:
		if (_of[st].of as Dictionary).has(id) and not _stands(st, id):
			_open(st, id)


## The sections `id` is in are open from now: gone before the next frame's drawn.
func _open(st: Structure, id: StringName) -> void:
	var e: Dictionary = _of.get(st, {})
	if e.is_empty() or not (e.of as Dictionary).has(id):
		return
	for i: int in e.of[id]:
		if e.sections[i] != null:
			e.sections[i] = null
			_dirty[st] = true
	if _dirty.has(st) and not _queued:
		_queued = true
		_lay_dirty.call_deferred()


func _lay_dirty() -> void:
	_queued = false
	for st: Structure in _dirty:
		_lay(st)
	_dirty.clear()


## The building's occluder made of the sections that still stand.
func _lay(st: Structure) -> void:
	var e: Dictionary = _of[st]
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	for s: Variant in e.sections:
		if s == null:
			continue
		var n := verts.size()
		verts.append_array(s[0])
		idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	RenderingServer.instance_set_visible(e.instance, not idx.is_empty())
	if not idx.is_empty():
		RenderingServer.occluder_set_mesh(e.occluder, verts, idx)


## Is the member still where it was built and whole: drawn by its batch, or at rest as a row (nothing has touched it)?
static func _stands(st: Structure, id: StringName) -> bool:
	var m: StructureMember = st.members.get(id)
	if m == null:
		if st.sleep == null or st.sleep.rows == null:
			return false
		var row := int(st.sleep.rows.row_of.get(id, -1))
		return row >= 0 and st.sleep.rows.asleep[row] == 1
	return is_instance_valid(m) and st._batched.has(m)


## A few sections a frame looked over, so a board lost some way no event says (a save's damage put back) opens
## its section too.
func _process(_delta: float) -> void:
	for st: Variant in _jobs:
		if WorkerThreadPool.is_task_completed(_jobs[st].task):
			_take(st)
			break
	if _turn.is_empty():
		return
	for k in LOOKS:
		var st: Structure = _turn[0]
		var sections: Array = _of[st].sections
		if _at >= sections.size():
			_at = 0
			_turn.push_back(_turn.pop_front())
			continue
		var s: Variant = sections[_at]
		_at += 1
		if s == null:
			continue
		for id: StringName in s[1]:
			if not _stands(st, id):
				_open(st, id)
				break


# --- Working them out -----------------------------------------------------------------------------

## The building's sections: [[four corners (its space), [the ids of every board in it]], ...].
static func sections_of(st: Structure) -> Array:
	return cut(layers_of(st))


## Its boards by the plane they lie in: [normal, offset, [[id, Rect2 in the plane]], area] each.
static func layers_of(st: Structure) -> Array:
	var layers := {}  # "normal|offset" -> [normal, offset, [[id, Rect2 in the plane]], area]
	for m: StructureMember in st.get_members():
		if not st._batched.has(m) or m.kind == &"glass" or m.has_meta(&"hinge") or m.has_meta(&"hung_on"):
			continue  # (what isn't drawn by a batch isn't as built, or never was a wall)
		var s := m.size
		var thin := s.min_axis_index()
		if s[thin] > THIN:
			continue
		var b := m.transform.basis
		var n := b[thin].normalized()
		if n[n.abs().max_axis_index()] < 0.0:
			n = -n
		n = n.snapped(Vector3.ONE * 0.01)
		var f := _frame(n)
		# Its two long sides must run along the plane's (a brace, a raked board isn't a rectangle there).
		var a := b[(thin + 1) % 3].normalized()
		if maxf(absf(a.dot(f.x)), absf(a.dot(f.y))) < 0.9998:
			continue
		var half := Vector2.ZERO
		for k in 3:
			if k != thin:
				var d := b[k] * s[k] * 0.5
				half += Vector2(absf(d.dot(f.x)), absf(d.dot(f.y)))
		var o := m.transform.origin
		var at := Vector2(o.dot(f.x), o.dot(f.y))
		var off := roundi(o.dot(f.z) / LAYER)
		var key := "%s|%d" % [n, off]
		if not layers.has(key):
			layers[key] = [n, off * LAYER, [], 0.0]
		var r := Rect2(at - half, half * 2.0)
		(layers[key][2] as Array).append([m.member_id, r])
		layers[key][3] = float(layers[key][3]) + r.get_area()
	return layers.values()


static func cut(order: Array) -> Array:
	var out := []
	var done := []  # [normal, offset, Rect2] of every section laid: another layer of the same wall adds only what they leave
	order.sort_custom(func(p: Array, q: Array) -> bool: return p[3] > q[3])
	for l: Array in order:
		if float(l[3]) < LAYER_LEAST:
			continue
		var on_it := []
		for o: Array in order:
			if o != l and (o[0] as Vector3).is_equal_approx(l[0]) and absf(float(o[1]) - float(l[1])) < ON:
				on_it.append_array(o[2])
		_cut(l, on_it, out, done)
	return out


## The plane's own frame for a normal: x along it level, y up it, z the normal.
static func _frame(n: Vector3) -> Basis:
	var nn := n.normalized()
	var x := (Vector3.UP.cross(nn) if absf(nn.y) < 0.99 else Vector3.RIGHT).normalized()
	return Basis(x, nn.cross(x).normalized(), nn)


## One layer's rectangles, biggest first, of squares its boards fill edge to edge.
static func _cut(l: Array, on_it: Array, out: Array, done: Array) -> void:
	var boards: Array = l[2]
	var box: Rect2 = boards[0][1]
	for b: Array in boards:
		box = box.merge(b[1])
	var w := int(box.size.x / CELL) + 1
	var h := int(box.size.y / CELL) + 1
	var cover := PackedFloat32Array()
	cover.resize(w * h)
	var along := PackedInt64Array()  # the places across a square that boards standing its whole height shut
	along.resize(w * h)
	var up := PackedInt64Array()  # and those up it, by boards lying its whole width
	up.resize(w * h)
	var own := boards.size()
	boards = boards + on_it
	for k in boards.size():
		var r := Rect2((boards[k][1] as Rect2).position - box.position, (boards[k][1] as Rect2).size)
		if r.end.x < 0.0 or r.end.y < 0.0:
			continue
		var i0 := maxi(int(r.position.x / CELL), 0)
		var i1 := mini(int(r.end.x / CELL), w - 1)
		for j in range(maxi(int(r.position.y / CELL), 0), mini(int(r.end.y / CELL), h - 1) + 1):
			var y0 := maxf(r.position.y - j * CELL, 0.0)
			var y1 := minf(r.end.y - j * CELL, CELL)
			for i in range(i0, i1 + 1):
				var x0 := maxf(r.position.x - i * CELL, 0.0)
				var x1 := minf(r.end.x - i * CELL, CELL)
				var at := j * w + i
				if k < own:
					cover[at] += (y1 - y0) * (x1 - x0)
				if y1 - y0 > CELL * 0.999:
					along[at] |= _places(x0, x1)
				if x1 - x0 > CELL * 0.999:
					up[at] |= _places(y0, y1)
	var full := PackedByteArray()
	full.resize(w * h)
	for i in cover.size():
		full[i] = 1 if along[i] == ALL or up[i] == ALL or cover[i] >= FULL * CELL * CELL else 0
	# What another layer of the same wall hides already.
	for d: Array in done:
		if (d[0] as Vector3).is_equal_approx(l[0]) and absf(float(d[1]) - float(l[1])) < WALL:
			var r := Rect2((d[2] as Rect2).position - box.position, (d[2] as Rect2).size)
			for j in range(maxi(ceili(r.position.y / CELL - 0.01), 0), mini(int(r.end.y / CELL + 0.01), h)):
				for i in range(maxi(ceili(r.position.x / CELL - 0.01), 0), mini(int(r.end.x / CELL + 0.01), w)):
					full[j * w + i] = 0
	var f := _frame(l[0])
	var wide := int(WIDE / CELL)
	for x0 in range(0, w, wide):  # a bay at a time
		var bw := mini(wide, w - x0)
		var bay := PackedByteArray()
		for j in h:
			bay.append_array(full.slice(j * w + x0, j * w + x0 + bw))
		while true:
			var r := _biggest(bay, bw, h)
			if r.get_area() * CELL * CELL < LEAST:
				break
			for j in range(r.position.y, r.end.y):
				for i in range(r.position.x, r.end.x):
					bay[j * bw + i] = 0
			var rect := Rect2(box.position + Vector2(r.position + Vector2i(x0, 0)) * CELL, Vector2(r.size) * CELL)
			var ids: Array[StringName] = []
			for b: Array in boards:
				if rect.intersects(b[1]):
					ids.append(b[0])
			var c := PackedVector3Array()
			for p: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
				c.append(f.x * p.x + f.y * p.y + f.z * float(l[1]))
			out.append([c, ids])
			done.append([l[0], l[1], rect])


## The places of a square (bits) whose middles lie from `a` to `b` m into it.
static func _places(a: float, b: float) -> int:
	var from := ceili(a / CELL * PLACES - 0.5)
	var to := floori(b / CELL * PLACES - 0.5)
	return ((1 << (to - from + 1)) - 1) << from if to >= from else 0


## The biggest rectangle of full squares (the histogram's stack, a row at a time).
static func _biggest(full: PackedByteArray, w: int, h: int) -> Rect2i:
	var best := Rect2i()
	var up := PackedInt32Array()
	up.resize(w + 1)
	for j in h:
		for i in w:
			up[i] = up[i] + 1 if full[j * w + i] == 1 else 0
		var stack := PackedInt32Array()
		for i in w + 1:
			while not stack.is_empty() and up[stack[-1]] >= up[i]:
				var k := stack[-1]
				stack.remove_at(stack.size() - 1)
				var left := stack[-1] + 1 if not stack.is_empty() else 0
				if (i - left) * up[k] > best.get_area():
					best = Rect2i(left, j - up[k] + 1, i - left, up[k])
			stack.append(i)
	return best
