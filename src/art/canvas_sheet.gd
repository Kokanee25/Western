class_name CanvasSheet
extends RefCounted
## A cloth sheet that can come apart along its weave (#2312): a grid of points, each square of it two triangles,
## worked out by the garments' own solver (`ClothCore`, native) while something's happening to it. A tear cuts the
## grid's lines: where a cut parts a point's squares the point becomes two or more, and the solver is made again from
## what's left, its points where they were. Squares burnt away are gone the same way, and whatever they held hangs by
## what's left of it. Only the points at a cut are looked at, so a tear costs the same on any size of sheet.
##
## Points are the world's (the solver's gravity is down whatever the frame's tipped to); `rest` is the sheet as made,
## in its frame. Line `bar` is sewn along the front bar and line 0 laced at the head: both pinned.

var cols := 0
var rows := 0
var bar := 0
## A grid point each: where it's made (the frame's metres), and where in the cloth (metres along and down).
var rest := PackedVector3Array()
var rest_normals := PackedVector3Array()
var weave := PackedVector2Array()
## The cut lines: `edge(i, j, down)` -> true. The squares gone, and the head points off their lacing.
var cuts := {}
var gone := PackedByteArray()
var unlaced := {}
var unseamed := {}  # (the same along the bar)
## How much longer the cloth is than where it was made (a share): 0 taut.
var slack := 0.0

## The points as they are now (the grid's first, then those a cut made), and which grid point each is.
var points := PackedVector3Array()
var grid_of := PackedInt32Array()
var uv := PackedVector2Array()
var tris := PackedInt32Array()
var pins := PackedInt32Array()
var core: RefCounted
## Cut or burnt since the solver was made.
var stale := false

var _corner := PackedInt32Array()  # square * 4: its points nw, ne, se, sw
var _extra := {}  # grid point -> the points a cut made there
var _spare := {}  # points no square has any more (pinned out of the way)


## `at`: each grid point's place, row by row from the head; `in_weave`: the same in the cloth.
func _init(columns: int, lines: int, bar_row: int, at: PackedVector3Array, in_weave: PackedVector2Array) -> void:
	cols = columns
	rows = lines
	bar = bar_row
	rest = at
	weave = in_weave
	gone.resize((cols - 1) * (rows - 1))
	for j in rows:
		for i in cols:
			var along := rest[j * cols + mini(i + 1, cols - 1)] - rest[j * cols + maxi(i - 1, 0)]
			var fall := rest[mini(j + 1, rows - 1) * cols + i] - rest[maxi(j - 1, 0) * cols + i]
			rest_normals.append(fall.cross(along).normalized())
	whole()


## As made: nothing cut, nothing gone.
func whole() -> void:
	cuts.clear()
	unlaced.clear()
	unseamed.clear()
	slack = 0.0
	_extra.clear()
	_spare.clear()
	gone.fill(0)
	points = rest.duplicate()
	uv = weave.duplicate()
	grid_of = PackedInt32Array(range(rest.size()))
	_corner.resize(gone.size() * 4)
	tris.resize(gone.size() * 6)
	for j in rows - 1:
		for i in cols - 1:
			var q := square(i, j)
			var a := j * cols + i
			_corner[q * 4] = a
			_corner[q * 4 + 1] = a + 1
			_corner[q * 4 + 2] = a + cols + 1
			_corner[q * 4 + 3] = a + cols
			_triangles(q)
	_pin()
	core = null
	stale = true


func square(i: int, j: int) -> int:
	return j * (cols - 1) + i


## The line from grid point (i, j) to the next along the cloth, or down it.
func edge(i: int, j: int, down: bool) -> int:
	return (j * cols + i) * 2 + (1 if down else 0)


func _triangles(q: int) -> void:
	var k := q * 6
	if gone[q]:
		for n in 6:
			tris[k + n] = 0  # (no triangle: the solver and the drawing both pass it by)
		return
	tris[k] = _corner[q * 4]
	tris[k + 1] = _corner[q * 4 + 1]
	tris[k + 2] = _corner[q * 4 + 3]
	tris[k + 3] = _corner[q * 4 + 1]
	tris[k + 4] = _corner[q * 4 + 2]
	tris[k + 5] = _corner[q * 4 + 3]


## Cut these lines (`edge`s): the points they part are parted now, `make` gives the solver the rest.
func cut(edges: PackedInt32Array) -> void:
	var at := {}
	for e in edges:
		if cuts.has(e):
			continue
		cuts[e] = true
		var g := e >> 1
		at[g] = true
		at[g + (cols if e & 1 else 1)] = true
	for g: int in at:
		_part(g)
	stale = stale or not at.is_empty()
	_pin()


## These squares are gone (burnt).
func lose(squares: PackedInt32Array) -> void:
	var at := {}
	for q in squares:
		if gone[q]:
			continue
		gone[q] = 1
		_triangles(q)
		var i := q % (cols - 1)
		var g := (q / (cols - 1)) * cols + i
		for n: int in [g, g + 1, g + cols, g + cols + 1]:
			at[n] = true
	for g: int in at:
		_part(g)
	stale = stale or not at.is_empty()
	_pin()


## The head's points `from` to `to` off their lacing.
func unlace(from: int, to: int) -> void:
	for i in range(maxi(from, 0), mini(to, cols - 1) + 1):
		unlaced[i] = true
	stale = true
	_pin()


## Its seam along the bar pulled out from column `from` to `to`.
func unseam(from: int, to: int) -> void:
	for i in range(maxi(from, 0), mini(to, cols - 1) + 1):
		unseamed[i] = true
	stale = true
	_pin()


## The squares round grid point `g` in the bunches that still hold together there, a point each.
func _part(g: int) -> void:
	var i := g % cols
	var j := g / cols
	# Round it: nw, ne, se, sw; and the line between each and the next (up, right, down, left).
	var qs := [_sq(i - 1, j - 1), _sq(i, j - 1), _sq(i, j), _sq(i - 1, j)]
	var open := [j == 0 or cuts.has(edge(i, j - 1, true)), i == cols - 1 or cuts.has(edge(i, j, false)),
			j == rows - 1 or cuts.has(edge(i, j, true)), i == 0 or cuts.has(edge(i - 1, j, false))]
	var bunch := [0, 1, 2, 3]
	for _pass in 3:
		for n in 4:
			var m := (n + 1) % 4
			if qs[n] >= 0 and qs[m] >= 0 and not open[n]:
				var low := mini(bunch[n], bunch[m])
				bunch[n] = low
				bunch[m] = low
	var have: Array = [g]
	have.append_array(_extra.get(g, []))
	# (each bunch keeps the point it had, if no other bunch has it already)
	var of := {}
	var taken := {}
	for n in 4:
		if qs[n] < 0 or of.has(bunch[n]):
			continue
		var was := _corner[qs[n] * 4 + (n + 2) % 4]
		if not taken.has(was):
			of[bunch[n]] = was
			taken[was] = true
	for n in 4:
		if qs[n] < 0 or of.has(bunch[n]):
			continue
		var was := _corner[qs[n] * 4 + (n + 2) % 4]
		var p := -1
		for h: int in have:
			if not taken.has(h):
				p = h
				points[p] = points[was]
				break
		if p < 0:
			p = points.size()
			points.append(points[was])
			uv.append(weave[g])
			grid_of.append(g)
			have.append(p)
			(_extra.get_or_add(g, []) as Array).append(p)
		of[bunch[n]] = p
		taken[p] = true
	for h: int in have:
		if taken.has(h):
			_spare.erase(h)
		else:
			_spare[h] = true
	for n in 4:
		if qs[n] >= 0:
			_corner[qs[n] * 4 + (n + 2) % 4] = of[bunch[n]]
			_triangles(qs[n])


func _sq(i: int, j: int) -> int:
	if i < 0 or j < 0 or i >= cols - 1 or j >= rows - 1:
		return -1
	var q := square(i, j)
	return -1 if gone[q] else q


## What holds it: the head's lacing (a point's first bunch down), the bar's seam (the valance under it; with that
## gone, the slope over it), and the points nothing has any more.
func _pin() -> void:
	pins = PackedInt32Array()
	for i in cols:
		if not unlaced.has(i):
			for p: int in [i] + _extra.get(i, []):
				if not _spare.has(p):
					pins.append(p)
	for i in cols:
		var g := bar * cols + i
		if unseamed.has(i):
			continue
		if not _extra.has(g):
			if not _spare.has(g):
				pins.append(g)
			continue
		var under := [_sq(i - 1, bar), _sq(i, bar)]
		var held := false
		for side in 2:
			if under[side] >= 0:
				var p := _corner[under[side] * 4 + (1 if side == 0 else 0)]
				if not pins.has(p):
					pins.append(p)
				held = true
		if not held:
			for p: int in [g] + _extra[g]:
				if not _spare.has(p):
					pins.append(p)
	for p: int in _spare:
		pins.append(p)


## What's been done to it and where it hangs (its points in `frame`), for a save, and that put back.
func to_dict(frame: Transform3D) -> Dictionary:
	var burnt: Array[int] = []
	for q in gone.size():
		if gone[q]:
			burnt.append(q)
	return {"cuts": cuts.keys(), "unlaced": unlaced.keys(), "unseamed": unseamed.keys(), "slack": slack, "gone": burnt, "grid": Array(grid_of), "corners": Array(_corner),
			"spare": _spare.keys(), "points": Array(frame.affine_inverse() * points)}


func from_dict(d: Dictionary, frame: Transform3D) -> bool:
	var grid: Array = d.get("grid", [])
	var corners: Array = d.get("corners", [])
	if grid.size() < rest.size() or corners.size() != _corner.size() or (d.get("points", []) as Array).size() != grid.size():
		return false  # (a sheet of another make: left whole)
	whole()
	grid_of = PackedInt32Array(grid)
	_corner = PackedInt32Array(corners)
	points = frame * PackedVector3Array(d.points)
	uv.resize(grid_of.size())
	for p in range(rest.size(), grid_of.size()):
		uv[p] = weave[grid_of[p]]
		(_extra.get_or_add(grid_of[p], []) as Array).append(p)
	for e: int in d.cuts:
		cuts[e] = true
	for i: int in d.unlaced:
		unlaced[i] = true
	for i: int in d.get("unseamed", []):
		unseamed[i] = true
	slack = float(d.get("slack", 0.0))
	for p: int in d.spare:
		_spare[p] = true
	for q: int in d.gone:
		gone[q] = 1
	for q in gone.size():
		_triangles(q)
	_pin()
	stale = true
	return true


## The solver made from the sheet as it's cut now, its points where they are (world). `frame`: the sheet's own,
## for its rest shape's pins.
func make() -> void:
	var t := CanvasTuning.t()
	stale = false
	if not SolverCloth.available():
		return
	core = ClassDB.instantiate(&"ClothCore")
	for k: String in ["substeps", "limit_passes", "bend_stiffness", "damping", "max_strain"]:
		core.tune(k, float(t.get(k)))
	core.tune("floor_on", 0.0)
	var made := PackedVector3Array()
	made.resize(points.size())
	for p in points.size():
		made[p] = rest[grid_of[p]] * (1.0 + slack)
	core.build(made, tris, t.density)
	# Put where it is: all held, moved there in a step, and let go but for its pins.
	var every := PackedInt32Array(range(points.size()))
	core.pin(every, true)
	core.move_pins(every, points)
	core.step(1e-4)
	core.pin(every, false)
	core.pin(pins, true)


## The squares whose points are off where they were made by more than `by` (a flap, a belly), `frame` the sheet's.
func moved(frame: Transform3D, by: float) -> PackedInt32Array:
	var off := PackedByteArray()
	off.resize(points.size())
	var as_made := frame * rest
	for p in points.size():
		off[p] = 1 if points[p].distance_squared_to(as_made[grid_of[p]]) > by * by else 0
	var out := PackedInt32Array()
	for q in gone.size():
		var k := q * 4
		if not gone[q] and off[_corner[k]] + off[_corner[k + 1]] + off[_corner[k + 2]] + off[_corner[k + 3]] > 0:
			out.append(q)
	return out


## The squares not burnt away.
func standing() -> PackedInt32Array:
	var out := PackedInt32Array()
	for q in gone.size():
		if not gone[q]:
			out.append(q)
	return out


## Where a line goes through these squares as they hang: [[world, in the weave], ...].
func meet(squares: PackedInt32Array, from: Vector3, to: Vector3) -> Array:
	var out := []
	var way := (to - from).normalized()
	for q in squares:
		if (points[_corner[q * 4]] - from).cross(way).length_squared() > 0.16:  # (a square's under a foot corner to corner)
			continue
		for k: int in [q * 6, q * 6 + 3]:
			var a := tris[k]
			var b := tris[k + 1]
			var c := tris[k + 2]
			var hit: Variant = Geometry3D.segment_intersects_triangle(from, to, points[a], points[b], points[c])
			if hit != null:
				var w := Geometry3D.get_triangle_barycentric_coords(hit, points[a], points[b], points[c])
				out.append([hit, uv[a] * w.x + uv[b] * w.y + uv[c] * w.z])
				break
	return out


## Where a place in the weave is now (world).
func place(at: Vector2) -> Vector3:
	var g := _find(at)
	var q := square(g.x, g.y)
	var k := q * 4
	var a := weave[g.y * cols + g.x]
	var b := weave[(g.y + 1) * cols + g.x + 1]
	var f := ((at - a) / (b - a)).clampf(0.0, 1.0)
	return points[_corner[k]].lerp(points[_corner[k + 1]], f.x).lerp(points[_corner[k + 3]].lerp(points[_corner[k + 2]], f.x), f.y)


## The square a place in the weave is in, as (along, down).
func _find(at: Vector2) -> Vector2i:
	var i := clampi(int(at.x / maxf(weave[cols - 1].x, 1e-4) * (cols - 1)), 0, cols - 2)
	var j := 0
	while j < rows - 2 and weave[(j + 1) * cols].y <= at.y:
		j += 1
	return Vector2i(i, j)


func square_at(at: Vector2) -> int:
	var g := _find(at)
	return square(g.x, g.y)


## Is there whole cloth there, for a weight to lie on: its square there and none of its lines cut?
func sound(at: Vector2) -> bool:
	var g := _find(at)
	if gone[square(g.x, g.y)]:
		return false
	return not (cuts.has(edge(g.x, g.y, false)) or cuts.has(edge(g.x, g.y, true))
			or cuts.has(edge(g.x, g.y + 1, false)) or cuts.has(edge(g.x + 1, g.y, true)))
