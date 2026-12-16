extends RefCounted
## A load-bearing stone building from its spec (#780, the jail; the building lab's step 3): what
## spec_building.gd builds when the spec's frame has `stone_wall`. Everything it makes is a member
## of the building (its Structure), in the builder's bands (FORMAT.md "Bands"):
##
## - **Stone walls in pieces** (`_lay`): each wall in rows (the spec's 0.6 m courses, broken at every
##   level that matters: a set-off, an opening's sill and head, a lintel's top, the coping), each row
##   cut into pieces of at most `piece` along it, staggered row to row, round its openings: a dressed
##   sill stone under each window (`<wall>/opening<j>/sill`) and a lintel over each opening
##   (`<wall>/opening<j>/lintel`), what Checks.built_right counts as framed. Every piece is kind
##   `sill` of the game's `stone`, so a piece rests on the one under it (the support ladder's
##   "beneath"), and the lowest row stands on its footing, `footing_below` under the ground (the
##   spec's ground plane: the foot follows the fall). A wall's thickness by height is its `profile`
##   ([from y, d_lo, d_hi], d along its `out`, 0 its outer face): set-offs under the floor's joists and
##   girders, a 6 in ledge where the roof's joists bear (the parapet above it the thinner). Where a
##   wall's end butts another (`ends`), it runs to that wall's inner face at each row.
## - **Floors** by the builder's `_floor` (joists, headers round a hatch, boards), the girders
##   between the walls' set-offs on stone piers, the cell wing's flags on a stone fill.
## - **The flat roofs** as floors of their own joists (the office's on the front, cross and back
##   walls' ledges; the ell's across), tin sheets over the boards.
## - **The cages**: riveted strap-iron lattices of members (`iron`), their doors and the corridor's
##   grille gate of kind `door`, a plank bunk in each.
## - **The yard's stone walls**, their tops stepped with the ground, gates open in them.
## The masonry lab's step 8 lays the walls as its stones and joints instead (the spec's `masonry`).

const STONE := &"stone"
const IRON := &"iron"

var b: Node  # the SpecBuilding
var spec: Dictionary
var fr: Dictionary
var sw: Dictionary
var plane: Array
var floor_top: float
var walls_by_id := {}
## The drip lines (#860: streaks under them): [Vector2 a, Vector2 b, y, Vector2 out, length], in x, z.
var drips := []
## The footprints the corners are found from: [origin, along, out, length, d_lo, d_hi].
var _prints := []


func _init(building: Node) -> void:
	b = building
	spec = b.spec
	fr = spec.frame
	sw = fr.stone_wall
	plane = (spec.lot.get("ground", {}) as Dictionary).get("plane", [0.0, 0.0, 0.0])
	floor_top = float(spec.levels.ground.top)
	for w: Dictionary in spec.walls:
		walls_by_id[w.id] = w


## The ground's height at (x, z) of the building's space (the spec's plane).
func ground(x: float, z: float) -> float:
	return float(plane[0]) + float(plane[1]) * x + float(plane[2]) * z


func build() -> void:
	b._lv["ell_roof"] = float(spec.levels.get("ell_roof", spec.levels.upper.top))
	b.band = 1
	for w: Dictionary in spec.walls:
		if w.get("stone", false):
			_stone_wall(w)
	_girders()
	for f: Dictionary in spec.floors:
		if f.level == "ground" and f.get("kind", "") != "flags":
			b._floor(f, spec.girders.get("x", []))
	_flags()
	b._partitions("ground", 2)
	b.band = 2
	_cells()
	_ladders()
	b.band = 1
	_steps()
	b.band = 3
	for f: Dictionary in spec.floors:
		if f.level != "ground":
			b._floor(f, [])
	b.band = 4
	_tin()
	b.band = 1
	_yard_walls()
	b.band = 0
	b.set_meta(&"stone_corners", _corners())
	b.set_meta(&"stone_drips", drips)


# --- the walls ------------------------------------------------------------------------------------

func _wall_dict(w: Dictionary) -> Dictionary:
	var a := Vector3(w.line[0][0], 0, w.line[0][1])
	var e := Vector3(w.line[1][0], 0, w.line[1][1])
	var along := (e - a).normalized()
	var out: Vector3 = b._axis(String(w.out))
	var length := a.distance_to(e)
	return b._wall(String(w.id), a, along, out, length, 0.0, length)


## A profile's band [d_lo, d_hi] at height y.
static func band_at(profile: Array, y: float) -> Vector2:
	var out := Vector2(profile[0][1], profile[0][2])
	for p: Array in profile:
		if y >= float(p[0]) - 0.0001:
			out = Vector2(p[1], p[2])
	return out


## How far a wall's end moves along it at height y where it butts `other` (+ shorter, - longer):
## to the other's inner face at that height.
func _end_shift(wall: Dictionary, end: int, other_id: Variant, y: float) -> float:
	if other_id == null or not walls_by_id.has(other_id):
		return 0.0
	var o: Dictionary = walls_by_id[other_id]
	var p := Vector3(o.line[0][0], 0, o.line[0][1])
	var n: Vector3 = b._axis(String(o.out))
	var pt: Vector3 = (wall.origin as Vector3) + (wall.along as Vector3) * (0.0 if end == 0 else float(wall.length))
	var base := (pt - p).dot(-n)
	var d := band_at(o.profile, y)
	return -d.x - base


func _stone_wall(w: Dictionary) -> void:
	var wall := _wall_dict(w)
	b.walls[w.id] = {"dict": wall, "spec": w}
	var holes := []
	var j := 0
	for o: Dictionary in w.get("openings", []):
		var lvl: String = o.get("level", w.get("level", "ground"))
		var y0 := float(spec.levels[lvl].top) + float(o.get("sill", 0.0))
		var r := Rect2(float(o.at) - float(o.width) * 0.5, y0, float(o.width), float(o.height))
		holes.append({"r": r, "j": j, "sill": o.type == "window" and float(o.get("sill", 0.0)) > 0.4, "lintel": true, "o": o})
		j += 1
	var steps: Array = w.get("parapet_steps", [])
	_lay(wall, String(w.id), 0.0, float(wall.length), float(w.top), w.profile, w.get("ends", [null, null]), holes, [floor_top], steps)
	_dress_openings(w, wall, holes)
	if float((w.profile as Array)[0][2]) <= 0.0:
		var band := band_at(w.profile, floor_top + 1.0)
		_prints.append([wall.origin, wall.along, wall.out, float(wall.length), band.x, band.y])
	# The sills' drips: down the face from each window's sill.
	var o3: Vector3 = wall.origin
	var al: Vector3 = wall.along
	var ou: Vector3 = wall.out
	for h: Dictionary in holes:
		if h.sill:
			var r: Rect2 = h.r
			var pa := o3 + al * (r.position.x - 0.1)
			var pb := o3 + al * (r.end.x + 0.1)
			drips.append([Vector2(pa.x, pa.z), Vector2(pb.x, pb.z), r.position.y, Vector2(ou.x, ou.z), 1.8])


## Lay a wall's run from s_lo to s_hi up to `top` in rows of pieces (see the top).
func _lay(wall: Dictionary, id: String, s_lo: float, s_hi: float, top: float, profile: Array, ends: Array, holes: Array, extra: Array, steps: Array = []) -> void:
	var course := float(sw.course)
	var piece := float(sw.piece)
	var below := float(sw.footing_below)
	var coping := float(sw.coping.height)
	var lintel_h := float(sw.lintel.height)
	var sill_h := float(sw.sill.height)
	# #860: the dressed stones proud of the face (the spec's `dress`; without it, flush as before).
	var dress: Dictionary = sw.get("dress", {})
	var proud_sill := float(sw.sill.get("proj", 0.0)) if not dress.is_empty() else 0.0
	var proud_lintel := float(dress.get("lintel", 0.0))
	var proud_coping := float(sw.coping.get("proj", 0.0)) if not dress.is_empty() else 0.0
	var coping_len: Array = dress.get("coping_len", [])
	var coping_jit := float(dress.get("coping_jitter", 0.0))
	# #857 pick 2a: the parapet stepped (the spec's `parapet_steps` [s0, s1, top]: higher over the
	# door, piers at the corners); the wall's top at s is the highest step over it, else `top`.
	var top_at := func(s: float) -> float:
		var t := top
		for st: Array in steps:
			if s > float(st[0]) - 0.0001 and s < float(st[1]) + 0.0001:
				t = maxf(t, float(st[2]))
		return t
	var max_top := top
	for st: Array in steps:
		max_top = maxf(max_top, float(st[2]))
	# The levels every row breaks at, then the courses between them.
	var special: Array[float] = [top, top - coping]
	for st: Array in steps:
		special.append_array([float(st[2]), float(st[2]) - coping])
	for e: float in extra:
		special.append(e)
	for p: Array in profile:
		if float(p[0]) > -5.0:
			special.append(float(p[0]))
	for h: Dictionary in holes:
		var r: Rect2 = h.r
		if h.sill:
			special.append_array([r.position.y - sill_h, r.position.y])
		elif r.position.y > -5.0:
			special.append(r.position.y)
		if h.lintel:
			special.append_array([r.end.y, r.end.y + lintel_h])
	var lowest := 0.0
	for s in [s_lo, s_hi]:
		lowest = minf(lowest, _foot(wall, s, profile))
	var levels: Array[float] = []
	for y in special:
		if y < max_top + 0.001:
			levels.append(y)
	var y := floorf(lowest / course) * course
	while y < max_top - coping - 0.05:
		var near := false
		for sp in special:
			if absf(sp - y) < 0.25:
				near = true
		if not near:
			levels.append(y)
		y += course
	levels.sort()
	var lv: Array[float] = []
	for l in levels:
		if lv.is_empty() or l - lv.back() > 0.005:
			lv.append(l)
	var row := 0
	for i in lv.size() - 1:
		var ya := lv[i]
		var yb := lv[i + 1]
		var mid := (ya + yb) * 0.5
		var d := band_at(profile, mid)
		var s0 := s_lo + _end_shift(wall, 0, ends[0], mid) if ends.size() > 0 else s_lo
		var s1 := s_hi - _end_shift(wall, 1, ends[1], mid) if ends.size() > 1 else s_hi
		# Cuts: the run's ends, the holes' edges, a sill's or lintel's bearing, the stagger.
		var cuts: Array[float] = [s0, s1]
		var named := {}  # a span's start -> its name
		var whole: Array[Vector2] = []  # spans the stagger mustn't cut (a lintel, a sill)
		for h: Dictionary in holes:
			var r: Rect2 = h.r
			if r.end.x < s0 or r.position.x > s1:
				continue
			if ya < r.end.y - 0.001 and yb > r.position.y + 0.001:
				cuts.append_array([r.position.x, r.end.x])
			elif h.lintel and absf(ya - r.end.y) < 0.002:
				var bear := float(sw.lintel.bear)
				cuts.append_array([r.position.x - bear, r.end.x + bear])
				named[snappedf(r.position.x - bear, 0.001)] = "%s/opening%d/lintel" % [id, h.j]
				whole.append(Vector2(r.position.x - bear, r.end.x + bear))
			elif h.sill and absf(yb - r.position.y) < 0.002:
				cuts.append_array([r.position.x - 0.1, r.end.x + 0.1])
				named[snappedf(r.position.x - 0.1, 0.001)] = "%s/opening%d/sill" % [id, h.j]
				whole.append(Vector2(r.position.x - 0.1, r.end.x + 0.1))
		# The steps' edges cut every row they rise through (from the base coping up).
		for st: Array in steps:
			if yb > top - coping + 0.001:
				for se in [float(st[0]), float(st[1])]:
					if se > s0 + 0.001 and se < s1 - 0.001:
						cuts.append(se)
						whole.append(Vector2(se, se))
		# The coping's stones of uneven lengths (#860), from a seed of the wall's and the row's.
		var is_coping_row := false
		for tt in [top] + steps.map(func(st: Array) -> float: return float(st[2])):
			if absf(yb - tt) < 0.002 and ya > tt - coping - 0.002:
				is_coping_row = true
		if is_coping_row and coping_len.size() == 2:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([id, row])
			var cg := s0 + rng.randf_range(float(coping_len[0]), float(coping_len[1])) * 0.6
			while cg < s1 - 0.2:
				cuts.append(cg)
				cg += rng.randf_range(float(coping_len[0]), float(coping_len[1]))
		var off := piece * 0.5 if row % 2 == 1 else 0.0
		var g := floorf((s0 - off) / piece) * piece + off
		if is_coping_row and coping_len.size() == 2:
			g = s1  # (the coping's own cuts, not the stagger)
		while g < s1:
			var inside := false
			for wsp: Vector2 in whole:
				if g > wsp.x - 0.25 and g < wsp.y + 0.25:
					inside = true
			if g > s0 and not inside:
				cuts.append(g)
			g += piece
		cuts.sort()
		var keep: Array[float] = []
		for c in cuts:
			if c < s0 - 0.001 or c > s1 + 0.001:
				continue
			if keep.is_empty() or c - keep.back() > 0.001:
				keep.append(c)
		# Merge slivers: a stagger cut within 0.25 of another goes.
		var final: Array[float] = []
		for k in keep.size():
			var c := keep[k]
			var is_grid := not (c in [s0, s1])
			for st: Array in steps:
				if absf(c - float(st[0])) < 0.0015 or absf(c - float(st[1])) < 0.0015:
					is_grid = false
			for h: Dictionary in holes:
				var r: Rect2 = h.r
				for e in [r.position.x, r.end.x, r.position.x - float(sw.lintel.bear), r.end.x + float(sw.lintel.bear), r.position.x - 0.1, r.end.x + 0.1]:
					if absf(c - e) < 0.0015:
						is_grid = false
			if is_grid and ((not final.is_empty() and c - final.back() < 0.25) or (k + 1 < keep.size() and keep[k + 1] - c < 0.25)):
				continue
			final.append(c)
		var n := 0
		for k in final.size() - 1:
			var a := final[k]
			var e := final[k + 1]
			if e - a < 0.02:
				continue
			var m := (a + e) * 0.5
			var bottom := ya
			var cap := yb
			var hole := false
			for h: Dictionary in holes:
				var r: Rect2 = h.r
				if m > r.position.x and m < r.end.x:
					if h.get("gate", false):
						# A gate: open from the ground up (a footing under it).
						if yb > r.position.y + 0.001:
							cap = minf(cap, r.position.y)
					elif ya < r.end.y - 0.001 and yb > r.position.y + 0.001:
						hole = true
			if hole or cap - bottom < 0.03:
				continue
			var t_here: float = top_at.call(m)
			if ya >= t_here - 0.001:
				continue
			cap = minf(cap, t_here)
			var foot := _foot(wall, m, profile)
			if cap <= foot + 0.02:
				continue
			bottom = maxf(bottom, foot)
			var name: String = named.get(snappedf(a, 0.001), "")
			if name == "":
				name = "%s/r%02d/%02d" % [id, row, n]
			var coping_piece := absf(cap - t_here) < 0.002 and ya > t_here - coping - 0.002
			var dlo := d.x
			var dhi := d.y
			var pa := a
			var pe := e
			var top_y := cap
			if name.ends_with("/sill"):
				dhi += proud_sill
			elif name.ends_with("/lintel"):
				dhi += proud_lintel
			elif coping_piece and proud_coping > 0.0:
				dhi += proud_coping
				# Past a free end too, so the corner's coping stands proud both ways.
				if absf(a - s0) < 0.001 and s_lo < 0.001 and (ends.size() < 1 or ends[0] == null):
					pa -= proud_coping
				if absf(e - s1) < 0.001 and s_hi > float(wall.length) - 0.001 and (ends.size() < 2 or ends[1] == null):
					pe += proud_coping
				var jr := RandomNumberGenerator.new()
				jr.seed = hash(name)
				top_y = cap + jr.randf_range(-coping_jit, coping_jit)
			var mm: StructureMember = b._wall_member(name, &"sill", STONE, wall, pa, pe, bottom, top_y, dlo, dhi)
			if coping_piece:
				mm.set_meta(&"dressed", true)
				if float(profile[0][2]) <= 0.0:
					_coping_drip(wall, pa, pe, top_y, dhi)
			n += 1
		row += 1


## The footing's foot under a point of a wall (at its middle's thickness).
func _foot(wall: Dictionary, s: float, profile: Array) -> float:
	var d := band_at(profile, -9.0)
	var p: Vector3 = (wall.origin as Vector3) + (wall.along as Vector3) * s + (wall.out as Vector3) * ((d.x + d.y) * 0.5)
	return ground(p.x, p.z) - float(sw.footing_below)


## Glass, bars, a transom and a door's leaf in each opening of a stone wall.
func _dress_openings(w: Dictionary, wall: Dictionary, holes: Array) -> void:
	var t := -band_at(w.profile, floor_top + 1.0).x  # the wall's thickness at a man's height
	for h: Dictionary in holes:
		var o: Dictionary = h.o
		var r: Rect2 = h.r
		if o.type == "window":
			if o.has("lights"):
				# A sash window (#826's part, SashWindow) behind the bars: the bars at the stone's face,
				# the sashes just inside them, the reveal lined through the wall's whole thickness (the
				# boxed reveal the inside shutters fold into, #811).
				SashWindow.build(b, wall, r, int(o.lights), {"wood": StringName(spec.materials.get("trim_outside", "dark_trim")),
						"outer": 0.0, "inner": -t})
			elif o.get("glass", true):
				b._glass(wall, r)
			if o.get("bars", false):
				b._bars(wall, r)
		elif o.type == "door":
			var lr := r
			var tr := float(o.get("transom", 0.0))
			if tr > 0.0:
				lr.size.y -= tr
				var bar := Rect2(lr.position.x, lr.end.y, lr.size.x, 0.05)
				b._wall_member("%s/transom_bar_%d" % [w.id, int(lr.position.x * 100)], &"trim", &"dark_trim", wall, bar.position.x, bar.end.x, bar.position.y, bar.end.y, -0.12, -0.04)
				var light := Rect2(lr.position.x, lr.end.y + 0.05, lr.size.x, tr - 0.05)
				b._glass(wall, light)
				b._bars(wall, light)
			b._leaf(wall, lr, String(o.get("leaf", "inward")) == "outward", -t)


## A coping stone's drip: down the wall's outer face under it, merged with the stone before it when
## they meet at one height.
func _coping_drip(wall: Dictionary, a: float, e: float, y: float, d: float) -> void:
	var o3: Vector3 = wall.origin
	var al: Vector3 = wall.along
	var ou: Vector3 = wall.out
	var pa := o3 + al * a
	var pb := o3 + al * e
	var A := Vector2(pa.x, pa.z)
	var B := Vector2(pb.x, pb.z)
	var out2 := Vector2(ou.x, ou.z)
	if not drips.is_empty():
		var last: Array = drips.back()
		if (last[1] as Vector2).distance_to(A) < 0.01 and absf(float(last[2]) - y) < 0.02 and (last[3] as Vector2).is_equal_approx(out2):
			last[1] = B
			return
	drips.append([A, B, y, out2, 2.5])


## The building's and the yard's convex corners (x, z): each free end of a wall's outer face where
## the face turns a corner, not where it runs on into another wall's (the quoins go there).
func _corners() -> Array:
	var out := []
	for p: Array in _prints:
		var o: Vector3 = p[0]
		var al: Vector3 = p[1]
		var ou: Vector3 = p[2]
		var L: float = p[3]
		for k in 2:
			var pt := o + al * (0.0 if k == 0 else L)
			var e := al * (-1.0 if k == 0 else 1.0)
			# Just past the end inside the wall's thickness, and on the face just short of the end.
			if _inside_print(pt + e * 0.05 - ou * 0.05, p) or _inside_print(pt - e * 0.1 + ou * 0.05, p):
				continue
			out.append(Vector2(pt.x, pt.z))
	return out


func _inside_print(q: Vector3, skip: Array) -> bool:
	for p: Array in _prints:
		if p == skip:
			continue
		var rel: Vector3 = q - (p[0] as Vector3)
		var s := rel.dot(p[1])
		var d := rel.dot(p[2])
		if s > -0.001 and s < float(p[3]) + 0.001 and d > float(p[4]) - 0.001 and d < float(p[5]) + 0.001:
			return true
	return false


# --- floors, the cells' flags, the girders --------------------------------------------------------

## The girders front to back under the office's floors (`girders.x`), each between the set-offs of
## the walls at its ends (the front, cross and back walls'), on stone piers.
func _girders() -> void:
	var g: Array = fr.girder.section
	var every := float(fr.girder.pier_every)
	var pier := float(fr.pier.size)
	for f: Dictionary in spec.floors:
		if f.level != "ground" or f.get("kind", "") == "flags":
			continue
		var r: Array = f.rect
		var top := floor_top - float(fr.floor_board.thick) - float(fr.joist.section[1])
		for gx: float in spec.girders.get("x", []):
			var z0 := float(r[1])
			var z1 := float(r[3])
			b.band = 1
			b.add_member("girder/%s_%d" % [f.id, int(gx * 100)], &"sill", &"framing", Vector3(g[0], g[1], z1 - z0), Vector3(gx, top - float(g[1]) * 0.5, (z0 + z1) * 0.5))
			var z := z0 + every * 0.5
			var k := 0
			while z < z1 - 0.3:
				var foot := ground(gx, z) - 0.6
				var pt := top - float(g[1])
				b.band = 0
				b.add_member("pier/%s_%d_%02d" % [f.id, int(gx * 100), k], &"sill", STONE, Vector3(pier, pt - foot, pier), Vector3(gx, (pt + foot) * 0.5, z))
				z += every
				k += 1
	b.band = 1


## The cell wing's floor: a stone fill (rammed earth and rubble) to under the flags, the flags on it.
func _flags() -> void:
	for f: Dictionary in spec.floors:
		if f.get("kind", "") != "flags":
			continue
		var r: Array = f.rect
		var x0 := float(r[0])
		var z0 := float(r[1])
		var x1 := float(r[2])
		var z1 := float(r[3])
		var ft := 0.1
		var fill_top := floor_top - ft
		# The fill in blocks about 2 m square, down to the walls' footings' depth.
		var nx := maxi(1, ceili((x1 - x0) / 2.0))
		var nz := maxi(1, ceili((z1 - z0) / 2.2))
		for i in nx:
			for k in nz:
				var a := x0 + (x1 - x0) * i / nx
				var e := x0 + (x1 - x0) * (i + 1) / nx
				var c := z0 + (z1 - z0) * k / nz
				var d := z0 + (z1 - z0) * (k + 1) / nz
				var foot := ground((a + e) * 0.5, (c + d) * 0.5) - 0.3
				b.add_member("floor/%s/fill_%d_%d" % [f.id, i, k], &"sill", STONE, Vector3(e - a - 0.004, fill_top - foot, d - c - 0.004), Vector3((a + e) * 0.5, (fill_top + foot) * 0.5, (c + d) * 0.5))
		var fl := float(f.get("flag", 0.6))
		var mx := maxi(1, roundi((x1 - x0) / fl))
		var mz := maxi(1, roundi((z1 - z0) / fl))
		for i in mx:
			for k in mz:
				var a := x0 + (x1 - x0) * i / mx
				var e := x0 + (x1 - x0) * (i + 1) / mx
				var c := z0 + (z1 - z0) * k / mz
				var d := z0 + (z1 - z0) * (k + 1) / mz
				b.add_member("floor/%s/flag_%02d_%02d" % [f.id, i, k], &"sill", STONE, Vector3(e - a - 0.006, ft, d - c - 0.006), Vector3((a + e) * 0.5, fill_top + ft * 0.5, (c + d) * 0.5))


## Stone steps up to a door: a stoop at the floor and a block a step, each down to the ground.
func _steps() -> void:
	for st: Dictionary in spec.get("stairs", []):
		if st.get("wood", "") != "stone":
			continue
		var r: Array = st.stoop
		var x0 := float(r[0])
		var z0 := float(r[1])
		var x1 := float(r[2])
		var z1 := float(r[3])
		var foot := ground((x0 + x1) * 0.5, (z0 + z1) * 0.5) - 0.4
		b.add_member("stair/%s/stoop" % st.id, &"sill", STONE, Vector3(x1 - x0, floor_top - foot, z1 - z0), Vector3((x0 + x1) * 0.5, (floor_top + foot) * 0.5, (z0 + z1) * 0.5))
		var down: Vector3 = -b._axis(String(st.dir))
		var risers := int(st.risers)
		var rise := (floor_top - float(st.from)) / risers
		var going := float(st.going)
		var head := Vector3(st.head[0], 0, st.head[1])
		var across := Vector3(absf(down.z), 0, absf(down.x))
		for k in risers - 1:
			var top := floor_top - rise * (k + 1)
			var c := head + down * going * (k + 0.5) + across * float(st.width) * 0.5
			var f := ground(c.x, c.z) - 0.3
			if top - f < 0.05:
				continue
			b.add_member("stair/%s/step_%d" % [st.id, k], &"sill", STONE, down.abs() * (going - 0.004) + Vector3.UP * (top - f) + across * float(st.width), Vector3(c.x, (top + f) * 0.5, c.z))


## Tin sheets over each roof's boards, lapped a little, round its hatch.
func _tin() -> void:
	var tin: Dictionary = fr.get("tin", {})
	if tin.is_empty():
		return
	var sw_: float = float(tin.sheet[0])
	var sl: float = float(tin.sheet[1])
	var th := float(tin.thick)
	for f: Dictionary in spec.floors:
		if f.level == "ground":
			continue
		var r: Array = f.rect
		var top := float(b._lv[f.level])
		var x0 := float(r[0])
		var z0 := float(r[1])
		var x1 := float(r[2])
		var z1 := float(r[3])
		var nx := ceili((x1 - x0) / sw_)
		var nz := ceili((z1 - z0) / sl)
		for i in nx:
			for k in nz:
				var a := x0 + (x1 - x0) * i / nx
				var e := x0 + (x1 - x0) * (i + 1) / nx
				var c := z0 + (z1 - z0) * k / nz
				var d := z0 + (z1 - z0) * (k + 1) / nz
				var skip := false
				for o: Dictionary in f.get("openings", []):
					var orr: Array = o.rect
					if e > float(orr[0]) and a < float(orr[2]) and d > float(orr[1]) and c < float(orr[3]):
						skip = true
				if skip:
					continue
				b.add_member("roof/%s/tin_%02d_%02d" % [f.id, i, k], &"board", IRON, Vector3(e - a - 0.004, th, d - c - 0.004), Vector3((a + e) * 0.5, top + th * 0.5, (c + d) * 0.5))


## An inside ladder up through a hatch (BuildingStairs.inside_ladder, the wood buildings' too).
func _ladders() -> void:
	for l: Dictionary in spec.get("ladders", []):
		if l.get("inside", false):
			BuildingStairs.inside_ladder(b, l)


# --- the cells ------------------------------------------------------------------------------------

## Three strap-iron cages (spec.cells): the lattice's verticals on the flags, its horizontals woven
## on them, straps over the top; a hung door on the corridor side; the bunk; the corridor's grille gate
## (both Doors' iron leaves, #1995).
func _cells() -> void:
	var c: Dictionary = spec.get("cells", {})
	if c.is_empty():
		return
	var st: Array = c.strap
	var sw_ := float(st[0])
	var stt := float(st[1])
	var vx := float(c.vertical_every)
	var hz := float(c.horizontal_every)
	var hgt := float(c.height)
	var y0 := floor_top
	var x0 := float(c.x[0])
	var x1 := float(c.x[1])
	var zs: Array = c.z
	var dw := float(c.door.width)
	# The faces: [id, start, end, fixed coordinate, along x?, door gaps along it]
	var faces := []
	var doors := []
	for k in zs.size() - 1:
		var za := float(zs[k])
		var zb := float(zs[k + 1])
		var zm := (za + zb) * 0.5
		doors.append(Vector2(zm - dw * 0.5, zm + dw * 0.5))
		faces.append(["cage%d/west" % (k + 1), za, zb, x0, false, [Vector2(zm - dw * 0.5, zm + dw * 0.5)]])
		faces.append(["cage%d/east" % (k + 1), za, zb, x1, false, []])
	for k in zs.size():
		faces.append(["cage_z%d" % k, x0, x1, float(zs[k]), true, []])
	for f: Array in faces:
		var a := float(f[1])
		var e := float(f[2])
		var fixed := float(f[3])
		var along_x: bool = f[4]
		var gaps: Array = f[5]
		var n := maxi(2, roundi((e - a) / vx))
		for i in n + 1:
			var p := a + (e - a) * i / n
			var in_door := false
			for gp: Vector2 in gaps:
				if p > gp.x - sw_ and p < gp.y + sw_:
					in_door = true
			if in_door:
				continue  # (the door's own leaf, hung below, and its jambs)
			var size := Vector3(sw_, hgt, stt) if along_x else Vector3(stt, hgt, sw_)
			var at := Vector3(p, y0 + hgt * 0.5, fixed) if along_x else Vector3(fixed, y0 + hgt * 0.5, p)
			b.add_member("cells/%s/v%02d" % [f[0], i], &"stud", IRON, size, at)
		# A door's jambs: a double strap either side of it, the leaf hung on the corridor side (#1995).
		for gp: Vector2 in gaps:
			for j in 2:
				var zj := gp.x - sw_ * 0.5 if j == 0 else gp.y + sw_ * 0.5
				b.add_member("cells/%s/jamb_%d" % [f[0], j], &"stud", IRON, Vector3(stt * 2.0, hgt, sw_), Vector3(fixed, y0 + hgt * 0.5, zj))
		# The horizontals, on the verticals' inside (a strap's thickness in), cut at the door.
		var rows := maxi(2, ceili(hgt / hz))
		for r in rows + 1:
			var y := y0 + 0.05 + (hgt - 0.1) * r / rows
			var spans := [Vector2(a, e)]
			for gp: Vector2 in gaps:
				spans = [Vector2(a, gp.x - 0.02), Vector2(gp.x, gp.y), Vector2(gp.y + 0.02, e)]
			for si in spans.size():
				var s: Vector2 = spans[si]
				if gaps.size() > 0 and si == 1:
					continue  # (the door's)
				var inset := stt
				var size := Vector3(s.y - s.x, sw_, stt) if along_x else Vector3(stt, sw_, s.y - s.x)
				var at := Vector3((s.x + s.y) * 0.5, y, fixed + inset) if along_x else Vector3(fixed + (inset if fixed < (x0 + x1) * 0.5 else -inset), y, (s.x + s.y) * 0.5)
				b.add_member("cells/%s/h%d_%d" % [f[0], r, si], &"plate", IRON, size, at)
	# Over the top: straps across the cages (x) at the horizontal spacing, laid on the top rails.
	var top := y0 + hgt
	var za0 := float(zs[0])
	var zb0 := float(zs[zs.size() - 1])
	var n := maxi(2, roundi((zb0 - za0) / hz))
	for i in n + 1:
		var z := za0 + (zb0 - za0) * i / n
		b.add_member("cells/top/x%02d" % i, &"board", IRON, Vector3(x1 - x0, stt, sw_), Vector3((x0 + x1) * 0.5, top + stt * 0.5, z))
	# A bunk in each: planks hung on chains from the east lattice.
	var bk: Dictionary = c.bunk
	for k in zs.size() - 1:
		var zm := (float(zs[k]) + float(zs[k + 1])) * 0.5
		b.add_member("cells/cage%d/bunk" % (k + 1), &"board", &"framing", Vector3(float(bk.width), 0.05, float(bk.length)),
				Vector3(x1 - stt * 0.5 - float(bk.width) * 0.5 - 0.002, y0 + float(bk.height), zm))
	# The corridor's grille gate.
	var gt: Dictionary = c.get("gate", {})
	if not gt.is_empty():
		var ga := float(gt.x[0])
		var gb := float(gt.x[1])
		var gz := float(gt.z)
		# Hung on the corridor's west wall, swinging in along it (#1995).
		_iron_leaf("cells/gate", Vector3(ga + 0.02, y0, gz), Vector3.RIGHT, Vector3.BACK, Vector3.BACK, gb - ga - 0.04, hgt, 3,
				gt, 88.0, 90.0, false)
	# Each cage's door (#1995, Sean's 1A on #1988): hung outside its jambs, on the corridor side, its hinge
	# at the gap's north end; it swings out and lies back along the cage (the corridor kept clear).
	var dd: Dictionary = c.door
	for k in zs.size() - 1:
		var gp: Vector2 = doors[k]
		_iron_leaf("cells/cage%d/door" % (k + 1), Vector3(x0 - 0.03, y0, gp.x), Vector3.BACK, Vector3.LEFT, Vector3.RIGHT,
				gp.y - gp.x, hgt - 0.02, maxi(2, ceili(hgt / hz)), dd, float(dd.get("open_deg", 175.0)), 178.0, true)


## A strap-iron door's leaf (#1995: the cells' doors, the corridor's gate), built shut: its hinge stile
## `<id>/panel` at `hinge`, lying `shut` from it, opening toward `open`; flat-bar stiles, the lattice's
## straps between, `rows` + 1 horizontals on the `into` side, a lock box at the latch. A Doors leaf (its
## swing's metas): iron (heavy, it clangs, a boot can't break it), locked by `spec.key`'s holders from
## either side and locked again as it's slammed; a cell's (`cell`) a townsman doesn't open in passing.
func _iron_leaf(id: String, hinge: Vector3, shut: Vector3, open: Vector3, into: Vector3, w: float, h: float, rows: int,
		spec_d: Dictionary, open_deg: float, max_deg: float, cell: bool) -> void:
	var st: Array = spec.cells.strap
	var sw_ := float(st[0])
	var stt := float(st[1])
	var y0 := hinge.y + 0.01
	var mid := y0 + h * 0.5
	var flat := open.abs()  # (the leaf's thickness)
	var size_v := func(along: float, thick: float) -> Vector3: return shut.abs() * along + Vector3.UP * h + flat * thick
	var panel: StructureMember = b.add_member(id + "/panel", &"stud", IRON, size_v.call(sw_, stt * 2.0),
			hinge + shut * (sw_ * 0.5) + Vector3.UP * (mid - hinge.y))
	b.add_member(id + "/stile", &"stud", IRON, size_v.call(sw_, stt * 2.0), hinge + shut * (w - sw_ * 0.5) + Vector3.UP * (mid - hinge.y))
	var vx := float(spec.cells.vertical_every)
	var m := maxi(2, roundi((w - sw_) / vx))
	for i in range(1, m):
		b.add_member(id + "/v%02d" % i, &"stud", IRON, size_v.call(sw_, stt), hinge + shut * (sw_ * 0.5 + (w - sw_) * i / m) + Vector3.UP * (mid - hinge.y))
	for r in rows + 1:
		var y := y0 + 0.05 + (h - 0.1) * r / rows
		b.add_member(id + "/h%d" % r, &"plate", IRON, shut.abs() * w + Vector3.UP * sw_ + flat * stt,
				hinge + shut * (w * 0.5) + into * (stt * 1.5) + Vector3.UP * (y - hinge.y))
	# The lock box on the latch stile, on the corridor's side (a key from either).
	b.add_member(id + "/lock", &"plate", IRON, shut.abs() * 0.13 + Vector3.UP * 0.2 + flat * 0.045,
			hinge + shut * (w - 0.08) - into * 0.03 + Vector3.UP * (y0 + 1.05 - hinge.y))
	if panel == null:
		return
	panel.set_meta(&"use_role", 3.0)
	panel.set_meta(&"hinge", hinge)
	panel.set_meta(&"shut", shut)
	panel.set_meta(&"latch", open)
	panel.set_meta(&"into", into)
	panel.set_meta(&"leaf_w", w)
	panel.set_meta(&"leaf_h", h)
	panel.set_meta(&"leaf_y0", y0)
	panel.set_meta(&"open_deg", open_deg)
	panel.set_meta(&"max_deg", max_deg)
	panel.set_meta(&"posed_deg", 0.0)
	panel.set_meta(&"iron", true)
	panel.set_meta(&"door_lock", "locked")
	panel.set_meta(&"door_key", String(spec_d.get("key", "cells")))
	if cell:
		panel.set_meta(&"door_cell", true)


# --- the yard's walls -----------------------------------------------------------------------------

## The yard's stone walls (spec.yard_walls): each in lengths of `step`, each length's top the
## height over the ground at its middle; the gates open from the ground up, their leaves standing
## open into the yard.
func _yard_walls() -> void:
	var yw: Dictionary = spec.get("yard_walls", {})
	if yw.is_empty():
		return
	var t := float(yw.thick)
	var hgt := float(yw.height)
	var step := float(yw.step)
	var profile := [[-9, -t, 0]]
	for w: Dictionary in yw.walls:
		w.profile = profile
		walls_by_id[w.id] = w
	for w: Dictionary in yw.walls:
		var wall := _wall_dict(w)
		var L := float(wall.length)
		_prints.append([wall.origin, wall.along, wall.out, L, -t, 0.0])
		var holes := []
		for g: Dictionary in w.get("gates", []):
			var s := float(g.at)
			var p: Vector3 = (wall.origin as Vector3) + (wall.along as Vector3) * s
			var gy := ground(p.x, p.z)
			holes.append({"r": Rect2(s - float(g.width) * 0.5, gy, float(g.width), 99.0), "j": 0, "sill": false, "lintel": false, "gate": true})
		var n := maxi(1, roundi(L / step))
		for k in n:
			var a := L * k / n
			var e := L * (k + 1) / n
			var m: Vector3 = (wall.origin as Vector3) + (wall.along as Vector3) * ((a + e) * 0.5)
			var top := snappedf(ground(m.x, m.z) + hgt, 0.05)
			var ends := [w.ends[0] if k == 0 else null, w.ends[1] if k == n - 1 else null]
			var before := drips.size()
			_lay(wall, "%s/%d" % [w.id, k], a, e, top, profile, ends, holes, [])
			# Its inside face streaks too (the yard's side).
			for di in range(before, drips.size()):
				var dl: Array = drips[di]
				var inn := -(dl[3] as Vector2)
				drips.append([(dl[0] as Vector2) + inn * t, (dl[1] as Vector2) + inn * t, dl[2], inn, dl[4]])
		# The gates' leaves, two to a gate, standing open into the yard against the wall.
		for g: Dictionary in w.get("gates", []):
			var s := float(g.at)
			var gw := float(g.width)
			var p: Vector3 = (wall.origin as Vector3) + (wall.along as Vector3) * s
			var gy := ground(p.x, p.z) + 0.05
			var into := -(wall.out as Vector3)
			for e in 2:
				# Against the wall's inside face beside the opening, its hinge stile on the opening's edge.
				var hinge := s + (gw * 0.5 + 0.02) * (-1 if e == 0 else 1)
				var lw := gw * 0.5 - 0.04
				var c: Vector3 = (wall.origin as Vector3) + (wall.along as Vector3) * hinge + into * (t + lw * 0.5)
				# A leaf the wall's height less a hand (#857 pick 3b: a 7 ft wall, a 7 ft gate), at most 8 ft.
				var lh := minf(2.4, hgt - 0.1)
				c.y = gy + lh * 0.5
				var size: Vector3 = into.abs() * lw + Vector3.UP * lh + (wall.along as Vector3).abs() * 0.05
				b.add_member("gate/%s_%d_%d" % [w.id, int(s * 10), e], &"door", &"painted_rust", size, c)
