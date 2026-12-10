extends Node
## Footfall's run and bake (#1760; Footfall in src/render/footfall.gd; docs/layout/src-render.md "Footfall"):
## the town lived headless for many days, every step inside a building logged, baked into each floor's
## footfall map for the wear layers. Run it again after rooms, furniture or routines change:
##
##   tools/footfall.sh [--days=100] [--seed=1] [--only=saloon_b,undertaker] [--proposed=0] [--write=0]
##
## 1. **The days** (the social lab's town, experiments/social_lab: the game's own ValleyFolk, day kinds,
##    blocks and round legs, the proposed people's days with `--proposed`, the default): a quarter hour a
##    step, `--days` days, seeded. Harlan stays away and nothing happens to the town (no verbs, no acts:
##    the wear is the years before him). Each man's place each step: a spot in a building (`hall:`), or in a
##    building on the book (`in:`, by what he's doing there), or outside.
## 2. **The floors** (each building with an interior, built alone by its spec, with its dressing and kit):
##    each level's rooms at 10 cm, a man's width (a 0.2 m cylinder from shin to chest) asked of the physics at
##    every cell: walls, the bar, tables, chairs and stoves block; its outer doors, its stairs between levels.
## 3. **The walks:** each man's time inside walked on those floors: from a door (a visitor's by the street,
##    a man who lives or works there by the nearest) round what's in the way to his place, his own line
##    each time (one of a few routes, his own lane along it: Footfall.own_line); between places inside; out again. Stood, sat or leant at his place a
##    step's worth (`dwell_rate` a kind); at work, rounds between the building's work points.
## 4. **The bake** (Footfall.bake_floor): per floor, assets/textures/footfall/<spec>_<level>.png; the
##    false-colour debug view of each in docs/screenshots/footfall/ (walls and furniture grey).
##
## Writes build/footfall/report.md: the run's days, time, visits a building and what's thin.

const Run := "res://experiments/social_lab/lab_run.gd"
const SHOTS := "res://docs/screenshots/footfall/"

var args := {}
var days := 100
var seed_value := 1
var out_dir := "build/footfall"
var dials := {}
## lot id -> spec path (the town's lots with a spec, the church's place)
var specs := {}
## per lot: per man: [[step, desc]] when his place in it changed ("" outside)
var log := {}
var spots := {}
var set_d := {}
var report: Array[String] = []


class Quiet:
	extends RefCounted
	## The lab's scenarios stood down: Harlan away, nothing done to the town.
	func plan_day(_t: RefCounted, _d: int) -> void:
		pass

	func place_you(t: RefCounted, _d: int, _h: float) -> void:
		t.you = {"area": "away", "away": true, "indoors": true, "pos": Vector3(0, -500, 0), "do": "away"}
		t.harlan.position = t.you.pos

	func due(_t: RefCounted, _d: int, _h: float) -> void:
		pass


class NoChecks:
	extends RefCounted
	var fails := {}

	func day_kind(_t: RefCounted, _d: int) -> void:
		pass

	func end_of_day(_t: RefCounted, _d: int) -> void:
		pass

	func step(_t: RefCounted, _d: int, _h: float) -> void:
		pass

	func line(_t: RefCounted, _s: Variant, _l: Variant, _x: Variant, _a: Variant, _h: Variant) -> void:
		pass

	func allow_seen(_t: RefCounted, _i: int, _a: Variant) -> void:
		pass


func _go() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			args[a.substr(2, a.find("=") - 2)] = a.substr(a.find("=") + 1)
	days = int(args.get("days", "100"))
	seed_value = int(args.get("seed", "1"))
	out_dir = String(args.get("out", out_dir))
	DirAccess.make_dir_recursive_absolute(out_dir)
	dials = Footfall.dials()
	_find_specs()
	var t0 := Time.get_ticks_msec()
	_live()
	var t1 := Time.get_ticks_msec()
	report.append("# Footfall run (#1760)\n")
	report.append("%d days, seed %d, proposed people %s: the days %.1f s" % [days, seed_value,
			"in" if String(args.get("proposed", "1")) == "1" else "out", (t1 - t0) / 1000.0])
	var only: Array = String(args.get("only", "")).split(",", false)
	var names := specs.keys()
	names.sort()
	for lot: String in names:
		var sn := Footfall.spec_name(String(specs[lot]))
		if not only.is_empty() and not only.has(sn) and not only.has(lot):
			continue
		await _building(lot)
	report.append("\nThe floors and walks: %.1f s" % ((Time.get_ticks_msec() - t1) / 1000.0))
	var f := FileAccess.open(out_dir + "/report.md", FileAccess.WRITE)
	f.store_string("\n".join(report) + "\n")
	f.close()
	print("\n".join(report))
	get_tree().quit(0)


## The town's lots with a spec, and the church's place.
func _find_specs() -> void:
	var layout := ValleyLayout.main()
	for side: String in ["north", "south", "extras"]:
		for l: Dictionary in layout.lots(side):
			if l.has("spec"):
				specs[String(l.id)] = String(l.spec)
	var ch := layout.place("church")
	var cs := String((ch.get("building", {}) as Dictionary).get("spec", ""))
	if cs != "":
		specs["church"] = cs
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://config/valley_folk.json"))
	spots = data.get("spots", {})
	set_d = data.get("set", {})


# --- 1. The days -------------------------------------------------------------------------------

func _live() -> void:
	var lab_town: GDScript = load("res://experiments/social_lab/lab_town.gd")
	lab_town.set("proposed", String(args.get("proposed", "1")) == "1")
	var t: RefCounted = (load(Run) as GDScript).call(&"make", seed_value, self)
	t.scen = Quiet.new()
	t.checks = NoChecks.new()
	var n := int(24.0 / float(t.STEP_H))
	var last := {}
	var step := 0
	for d in range(1, days + 1):
		t._begin_day(d)
		for i in n:
			t.step_at(d, 5.0 + i * float(t.STEP_H))
			for id: StringName in t.day_folk:
				var w: Dictionary = t.loc.get(id, {})
				var lot_desc := _desc(w)
				var prev: Array = last.get(id, ["", ""])
				if prev[0] != lot_desc[0] or prev[1] != lot_desc[1]:
					if prev[0] != "" and prev[0] != lot_desc[0]:
						_log(prev[0], id, step, "")
					if lot_desc[0] != "":
						_log(lot_desc[0], id, step, lot_desc[1])
					last[id] = lot_desc
			step += 1
		t._end_day(d)
	for id: StringName in last:
		if last[id][0] != "":
			_log(last[id][0], id, step, "")
	t.close()


func _log(lot: String, id: StringName, step: int, desc: String) -> void:
	var per: Dictionary = log.get(lot, {})
	log[lot] = per
	var l: Array = per.get(String(id), [])
	per[String(id)] = l
	l.append([step, desc])


## [lot, what he's at there] for where a man is, or ["", ""] outside or away.
func _desc(w: Dictionary) -> Array:
	var area := String(w.get("area", ""))
	var doing := String(w.get("do", ""))
	if area.begins_with("hall:"):
		var lot := area.substr(5)
		if specs.has(lot) and w.has("at"):
			return [lot, "spot:" + String(w.at)]
	elif area.begins_with("in:") or area.begins_with("at:"):
		var lot := area.substr(3)
		if specs.has(lot):
			return [lot, "do:" + doing]
	return ["", ""]


# --- 2. The floors -----------------------------------------------------------------------------

## A building's floors: {spec, size, levels: {name: {y, rooms, w, h, free: PackedByteArray, clear}}, doors, stairs}
func _plan_of(b: Node3D) -> Dictionary:
	var sp: Dictionary = b.get(&"spec")
	var lv: Dictionary = b.get(&"_lv")
	var tw: Dictionary = b.call(&"traffic_ways")
	var size: Vector2 = tw.size
	var levels := {}
	for name: String in ["cellar", "ground", "upper"]:
		var rooms := []
		for r: Dictionary in sp.get("rooms", []):
			if String(r.get("level", "ground")) == name:
				rooms.append(r.rect)
		if rooms.is_empty():
			continue
		var y := float(lv.get(name, (sp.levels.get(name, {}) as Dictionary).get("top", (sp.levels.get(name, {}) as Dictionary).get("floor", 0.0))))
		for r: Array in rooms:
			size = Vector2(maxf(size.x, float(r[2]) + 0.1), maxf(size.y, float(r[3]) + 0.1))
		levels[name] = {"y": y, "rooms": rooms}
	var w := maxi(2, ceili(size.x / Footfall.PX))
	var h := maxi(2, ceili(size.y / Footfall.PX))
	var space := b.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = float(dials.get("body_radius_m", 0.2))
	cyl.height = 1.2
	q.shape = cyl
	q.collision_mask = Layers.WORLD | Layers.DEBRIS
	q.collide_with_areas = false
	for name: String in levels:
		var L: Dictionary = levels[name]
		var free := PackedByteArray()
		free.resize(w * h)
		free.fill(0)
		for j in h:
			for i in w:
				var p := Vector2((i + 0.5) * Footfall.PX, (j + 0.5) * Footfall.PX)
				var inside := false
				for r: Array in L.rooms:
					if p.x >= float(r[0]) - 0.12 and p.x <= float(r[2]) + 0.12 and p.y >= float(r[1]) - 0.12 and p.y <= float(r[3]) + 0.12:
						inside = true
						break
				if not inside:
					continue
				q.transform = Transform3D(Basis.IDENTITY, b.global_transform * Vector3(p.x, float(L.y) + 0.92, p.y))
				if space.intersect_shape(q, 1).is_empty():
					free[j * w + i] = 1
		L["free"] = free
		L["clear"] = _clearance(free, w, h)
		L["main"] = _main_area(free, w, h)
	return {"spec": Footfall.spec_name(String(b.get(&"spec_path"))), "size": size, "w": w, "h": h, "levels": levels,
			"doors": _doors(sp, levels), "stairs": _stairs(sp, levels)}


## The floor's biggest connected stretch of free cells (1 in it): a stair's end or a place that falls in a
## pocket (between a stair's stringer and a wall, inside a counter's run) is moved to it.
func _main_area(free: PackedByteArray, w: int, h: int) -> PackedByteArray:
	var lab := PackedInt32Array()
	lab.resize(w * h)
	lab.fill(-1)
	var sizes := []
	for k0 in w * h:
		if free[k0] == 0 or lab[k0] >= 0:
			continue
		var id := sizes.size()
		var n := 0
		var st := PackedInt32Array([k0])
		lab[k0] = id
		while not st.is_empty():
			var k: int = st[st.size() - 1]
			st.resize(st.size() - 1)
			n += 1
			var i := k % w
			var j := k / w
			for nk: int in [k - 1 if i > 0 else -1, k + 1 if i < w - 1 else -1, k - w if j > 0 else -1, k + w if j < h - 1 else -1]:
				if nk >= 0 and free[nk] == 1 and lab[nk] < 0:
					lab[nk] = id
					st.append(nk)
		sizes.append(n)
	var best := 0
	for i in sizes.size():
		if sizes[i] > sizes[best]:
			best = i
	var out := PackedByteArray()
	out.resize(w * h)
	for k in w * h:
		out[k] = 1 if lab[k] == best and not sizes.is_empty() else 0
	return out


## Metres to the nearest blocked cell (a two-pass chamfer).
func _clearance(free: PackedByteArray, w: int, h: int) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	d.resize(w * h)
	for k in w * h:
		d[k] = 0.0 if free[k] == 0 else 1e6
	var px := Footfall.PX
	var dg := px * 1.4142
	for j in h:
		for i in w:
			var k := j * w + i
			if d[k] == 0.0:
				continue
			var v := d[k]
			if i > 0: v = minf(v, d[k - 1] + px)
			if j > 0: v = minf(v, d[k - w] + px)
			if i > 0 and j > 0: v = minf(v, d[k - w - 1] + dg)
			if i < w - 1 and j > 0: v = minf(v, d[k - w + 1] + dg)
			d[k] = v
	for j in range(h - 1, -1, -1):
		for i in range(w - 1, -1, -1):
			var k := j * w + i
			if d[k] == 0.0:
				continue
			var v := d[k]
			if i < w - 1: v = minf(v, d[k + 1] + px)
			if j < h - 1: v = minf(v, d[k + w] + px)
			if i < w - 1 and j < h - 1: v = minf(v, d[k + w + 1] + dg)
			if i > 0 and j < h - 1: v = minf(v, d[k + w - 1] + dg)
			d[k] = v
	return d


## The ground floor's outer doors: [{at: Vector2 just inside, public: bool}]. A visitor comes in by the
## street's (a front wall's, the corner's); a man who lives or works there by the nearest.
func _doors(sp: Dictionary, levels: Dictionary) -> Array:
	var out := []
	if not levels.has("ground"):
		return out
	var rooms: Array = levels.ground.rooms
	for wl: Dictionary in sp.get("walls", []):
		if not wl.has("out") or String(wl.get("level", "ground")) != "ground":
			continue
		var a := Vector2(wl.line[0][0], wl.line[0][1])
		var e := Vector2(wl.line[1][0], wl.line[1][1])
		var dir := (e - a).normalized()
		for o: Dictionary in wl.get("openings", []):
			if not String(o.get("type", "")) in ["door", "arch"]:
				continue
			if String(o.get("level", "ground")) not in ["ground", "<null>"]:
				continue
			var p := a + dir * float(o.at)
			out.append({"at": _inward(p, dir, rooms), "public": String(wl.out) == "-z"})
	if sp.has("corner"):
		var cf: Array = sp.corner.from
		var ct: Array = sp.corner.to
		var a := Vector2(float(cf[0]), float(cf[1]))
		var e := Vector2(float(ct[0]), float(ct[1]))
		out.append({"at": _inward((a + e) * 0.5, (e - a).normalized(), rooms), "public": true})
	return out


func _inward(p: Vector2, dir: Vector2, rooms: Array) -> Vector2:
	var n := Vector2(-dir.y, dir.x)
	for s: float in [1.0, -1.0]:
		var q := p + n * s * 0.45
		for r: Array in rooms:
			if q.x > float(r[0]) and q.x < float(r[2]) and q.y > float(r[1]) and q.y < float(r[3]):
				return q
	return p


## The stairs between two levels inside: [{lo, hi, foot: Vector2 (on lo), head: Vector2 (on hi)}].
func _stairs(sp: Dictionary, levels: Dictionary) -> Array:
	var out := []
	for s: Dictionary in sp.get("stairs", []):
		if not s.get("from") is String or not s.get("to") is String:
			continue
		var lo := String(s.from)
		var hi := String(s.to)
		if not levels.has(lo) or not levels.has(hi) or not s.has("head"):
			continue
		var dv := {"-z": Vector2(0, -1), "+z": Vector2(0, 1), "-x": Vector2(-1, 0), "+x": Vector2(1, 0)}.get(String(s.get("dir", "-z")), Vector2(0, -1)) as Vector2
		var head := Vector2(float(s.head[0]), float(s.head[1]))
		var run := float(s.get("risers", 10)) * float(s.get("going", 0.25))
		out.append({"lo": lo, "hi": hi, "foot": head - dv * (run + 0.45), "head": head + dv * 0.45})
	# The cellar's stair (its spec's `cellar.stair`: its head at the ground floor's trap, rising along `dir`).
	var cs: Variant = (sp.get("cellar", {}) as Dictionary).get("stair") if sp.get("cellar") is Dictionary else null
	if cs is Dictionary and cs.has("head") and levels.has("cellar") and levels.has("ground"):
		var dv := {"-z": Vector2(0, -1), "+z": Vector2(0, 1), "-x": Vector2(-1, 0), "+x": Vector2(1, 0)}.get(String(cs.get("dir", "-z")), Vector2(0, -1)) as Vector2
		var head := Vector2(float(cs.head[0]), float(cs.head[1]))
		var run := float(cs.get("risers", 12)) * float(cs.get("going", 0.22))
		out.append({"lo": "cellar", "hi": "ground", "foot": head - dv * (run + 0.45), "head": head + dv * 0.45})
	return out


# --- 3. The walks ------------------------------------------------------------------------------

var _paths := {}
var _exp := 0


func _cell(P: Dictionary, p: Vector2) -> int:
	return clampi(floori(p.y / Footfall.PX), 0, int(P.h) - 1) * int(P.w) + clampi(floori(p.x / Footfall.PX), 0, int(P.w) - 1)


func _pt(P: Dictionary, k: int) -> Vector2:
	return Vector2((k % int(P.w) + 0.5) * Footfall.PX, (k / int(P.w) + 0.5) * Footfall.PX)


## The free cell nearest `p` on a level (a seat's point is in its chair; a man stands by it).
func _snap(P: Dictionary, L: Dictionary, p: Vector2) -> int:
	var free: PackedByteArray = L.main
	var k0 := _cell(P, p)
	if free[k0] == 1:
		return k0
	var w := int(P.w)
	var h := int(P.h)
	for r in range(1, 40):
		var best := -1
		var bd := INF
		for j in range(-r, r + 1):
			for i in range(-r, r + 1):
				if absi(i) != r and absi(j) != r:
					continue
				var ci := k0 % w + i
				var cj := k0 / w + j
				if ci < 0 or cj < 0 or ci >= w or cj >= h or free[cj * w + ci] == 0:
					continue
				var dd := _pt(P, cj * w + ci).distance_squared_to(p)
				if dd < bd:
					bd = dd
					best = cj * w + ci
		if best >= 0:
			return best
	return -1


## A way across a level from `a` to `b` (A* on the free cells, dearer near walls and furniture, pulled
## straight where nothing's in the way), cached by its ends and its `variant` (#1789): variant 0 the
## plainest way, the others through a seeded lumpy cost (`route_noise`, a lump a `route_cell_m`), so the
## men going between two places don't all take one line: some pass a table's other side, cut a corner wider.
func _path(P: Dictionary, lname: String, a: Vector2, b: Vector2, variant := 0) -> PackedVector2Array:
	var L: Dictionary = P.levels[lname]
	var ka := _snap(P, L, a)
	var kb := _snap(P, L, b)
	if ka < 0 or kb < 0:
		return PackedVector2Array()
	var key := "%s|%d|%d|%d" % [lname, ka, kb, variant]
	if _paths.has(key):
		return _paths[key]
	var t_us := Time.get_ticks_usec()
	var w := int(P.w)
	var h := int(P.h)
	var free: PackedByteArray = L.free
	var clear: PackedFloat32Array = L.clear
	var near := float(dials.get("keep_off_m", 0.35))
	var lump := float(dials.get("route_noise", 0.0))
	var lump_cell := maxf(float(dials.get("route_cell_m", 1.0)), 0.2)
	var g := PackedFloat64Array()  # (64-bit: a float32 store rounds and a cell re-opens for ever)
	g.resize(w * h)
	g.fill(INF)
	var from := PackedInt32Array()
	from.resize(w * h)
	from.fill(-1)
	var heap: Array = []  # [f, k] min-heap
	g[ka] = 0.0
	_push(heap, [0.0, ka])
	var pb := _pt(P, kb)
	var found := false
	var offs := [[1, 0, 1.0], [-1, 0, 1.0], [0, 1, 1.0], [0, -1, 1.0], [1, 1, 1.4142], [1, -1, 1.4142], [-1, 1, 1.4142], [-1, -1, 1.4142]]
	while not heap.is_empty():
		var top: Array = _pop(heap)
		var k: int = top[1]
		_exp += 1
		if _exp % 200000 == 0 and OS.get_cmdline_user_args().has("--trace"):
			printerr("   a* %d expansions, heap %d, at %s g %.2f f %.2f" % [_exp, heap.size(), _pt(P, k), g[k], float(top[0])])
		if k == kb:
			found = true
			break
		var ci := k % w
		var cj := k / w
		var gk := g[k]
		if float(top[0]) > gk + _pt(P, k).distance_to(pb) + 1e-4:
			continue
		for o: Array in offs:
			var ni: int = ci + int(o[0])
			var nj: int = cj + int(o[1])
			if ni < 0 or nj < 0 or ni >= w or nj >= h:
				continue
			var nk := nj * w + ni
			if free[nk] == 0:
				continue
			var cost := float(o[2]) * Footfall.PX * (1.0 + 2.5 * maxf(0.0, 1.0 - clear[nk] / near))
			if variant > 0:
				cost *= 1.0 + lump * _lump(_pt(P, nk), variant, lump_cell)
			if gk + cost < g[nk]:
				g[nk] = gk + cost
				from[nk] = k
				_push(heap, [g[nk] + _pt(P, nk).distance_to(pb), nk])
	var out := PackedVector2Array()
	if found:
		var cells := PackedInt32Array()
		var k := kb
		while k != -1:
			cells.append(k)
			k = from[k]
		cells.reverse()
		out = _pull(P, L, cells)
	_paths[key] = out
	if OS.get_cmdline_user_args().has("--trace"):
		printerr("  path %s %s->%s %d pts %s %.0f ms" % [lname, a, b, out.size(), found, (Time.get_ticks_usec() - t_us) / 1000.0])
	return out


## String-pulled: from each kept point on to the farthest it sees with room to pass.
func _pull(P: Dictionary, L: Dictionary, cells: PackedInt32Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var i := 0
	out.append(_pt(P, cells[0]))
	while i < cells.size() - 1:
		var j := i + 1
		while j + 1 < cells.size() and _sees(P, L, _pt(P, cells[i]), _pt(P, cells[j + 1])):
			j += 1
		out.append(_pt(P, cells[j]))
		i = j
	return out


func _sees(P: Dictionary, L: Dictionary, a: Vector2, b: Vector2) -> bool:
	var clear: PackedFloat32Array = L.clear
	var free: PackedByteArray = L.free
	var n := ceili(a.distance_to(b) / (Footfall.PX * 0.5))
	var need := float(dials.get("pull_clear_m", 0.12))
	for s in n + 1:
		var k := _cell(P, a.lerp(b, float(s) / maxf(n, 1)))
		if free[k] == 0 or clear[k] < need:
			return false
	return true


static func _push(heap: Array, e: Array) -> void:
	heap.append(e)
	var i := heap.size() - 1
	while i > 0:
		var p := (i - 1) >> 1
		if float(heap[p][0]) <= float(heap[i][0]):
			break
		var t: Array = heap[p]
		heap[p] = heap[i]
		heap[i] = t
		i = p


static func _pop(heap: Array) -> Array:
	var top: Array = heap[0]
	var last: Array = heap.pop_back()
	if heap.is_empty():
		return top
	heap[0] = last
	var i := 0
	var n := heap.size()
	while true:
		var l := i * 2 + 1
		var r := l + 1
		var m := i
		if l < n and float(heap[l][0]) < float(heap[m][0]):
			m = l
		if r < n and float(heap[r][0]) < float(heap[m][0]):
			m = r
		if m == i:
			break
		var t: Array = heap[m]
		heap[m] = heap[i]
		heap[i] = t
		i = m
	return top


## A smooth seeded lump 0..1 at `p` (value noise on a `cell` m lattice, one field a route variant).
static func _lump(p: Vector2, variant: int, cell: float) -> float:
	var q := p / cell
	var i := floori(q.x)
	var j := floori(q.y)
	var f := q - Vector2(i, j)
	f = f * f * (Vector2(3, 3) - 2.0 * f)
	var v00 := _hash01(i, j, variant)
	var v10 := _hash01(i + 1, j, variant)
	var v01 := _hash01(i, j + 1, variant)
	var v11 := _hash01(i + 1, j + 1, variant)
	return lerpf(lerpf(v00, v10, f.x), lerpf(v01, v11, f.x), f.y)


static func _hash01(i: int, j: int, v: int) -> float:
	var h := (i * 73856093) ^ (j * 19349663) ^ (v * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return float((h ^ (h >> 16)) & 0xffff) / 65535.0


## Can a man's line pass at `p` on a level (a free cell, a hand's room off what's there).
func _room(p: Vector2, P: Dictionary, L: Dictionary) -> bool:
	if p.x < 0.0 or p.y < 0.0 or p.x >= Vector2(P.size).x or p.y >= Vector2(P.size).y:
		return false
	var k := _cell(P, p)
	return (L.free as PackedByteArray)[k] == 1 and (L.clear as PackedFloat32Array)[k] >= float(dials.get("lane_clear_m", 0.05))


## Where a man's place in a building is: {level, at: Vector2 (his feet), kind (the dwell's), work: bool}.
func _target(P: Dictionary, b: Node3D, man: String, desc: String) -> Dictionary:
	var sp: Dictionary = b.get(&"spec")
	if desc.begins_with("spot:"):
		var sd: Dictionary = spots.get(desc.substr(5), {})
		if sd.has("chair"):
			return _chair(P, b, String(sd.chair))
		if sd.has("use"):
			var u := _use(sp, String(sd.use))
			if not u.is_empty():
				var sh: Array = sd.get("shift", [0.0, 0.0])
				var t := _use_target(P, u)
				t.at += Vector2(float(sh[0]), float(sh[1]))
				return t
		if sd.has("local"):
			var l: Array = sd.local
			return {"level": _level_of(P, float(l[1])), "at": Vector2(float(l[0]), float(l[2])), "kind": "stand"}
		return {}
	var doing := desc.substr(3)
	var kinds: Array = (dials.get("in_uses", {}) as Dictionary).get(doing, dials.get("in_uses", {}).get("_other", ["stand", "sit"]))
	var cands := []
	for u: Dictionary in sp.get("use_points", []):
		if u.has("at") and kinds.has(String(u.get("use", ""))):
			cands.append(u)
	if cands.is_empty():
		# No use point of his kind: the middle of the biggest ground room.
		if not P.levels.has("ground"):
			return {}
		var best: Array = P.levels.ground.rooms[0]
		for r: Array in P.levels.ground.rooms:
			if (r[2] - r[0]) * (r[3] - r[1]) > (best[2] - best[0]) * (best[3] - best[1]):
				best = r
		return {"level": "ground", "at": Vector2((best[0] + best[2]) * 0.5, (best[1] + best[3]) * 0.5),
				"kind": _kind_of(doing), "work": doing == "work"}
	var pick: Dictionary = cands[absi(hash([man, doing, P.spec])) % cands.size()]
	var t := _use_target(P, pick)
	t.kind = _kind_of(doing) if doing != "work" else String(t.kind)
	t.work = doing == "work"
	return t


func _use(sp: Dictionary, id: String) -> Dictionary:
	for u: Dictionary in sp.get("use_points", []):
		if String(u.get("id", "")) == id and u.has("at"):
			return u
	return {}


## A use point's feet: a seat's a little ahead of it (along its facing).
func _use_target(P: Dictionary, u: Dictionary) -> Dictionary:
	var at: Array = u.at
	var p := Vector2(float(at[0]), float(at[2]))
	var kind := _kind_of(String(u.get("use", "")))
	if kind == "sit":
		var f := deg_to_rad(float(u.get("facing", 0.0)))
		p += Vector2(sin(f), cos(f)) * 0.3
	return {"level": _level_of(P, float(at[1])), "at": p, "kind": kind, "use": String(u.get("use", ""))}


func _kind_of(use: String) -> String:
	var k: Dictionary = dials.get("kinds", {})
	for kind: String in k:
		if not kind.begins_with("_") and (k[kind] as Array).has(use):
			return kind
	return "stand"


func _level_of(P: Dictionary, y: float) -> String:
	var best := "ground"
	var bd := INF
	for n: String in P.levels:
		var d := absf(float(P.levels[n].y) - y)
		if d < bd:
			bd = d
			best = n
	return best


## A card table's chair by compass (FolkRoster._bind_hall_set's way): his feet under the table.
func _chair(P: Dictionary, b: Node3D, compass: String) -> Dictionary:
	var kit: Array = b.get(&"kit_props")
	if compass == "piano" or compass == "stage_piano":
		var u := _use(b.get(&"spec"), "piano") if compass == "piano" else {}
		if u.is_empty():
			return {}
		var t := _use_target(P, u)
		t.kind = "sit"
		return t
	var ta: Array = set_d.get("hall_table", [9.44, 7.3])
	var tp := Vector2(float(ta[0]), float(ta[1]))
	var table: Node3D = null
	for k: Node in kit:
		var kp := k as KitProp
		if kp and kp.kit_id == &"card_table":
			var p := _local(b, kp.global_position)
			if table == null or p.distance_to(tp) < _local(b, table.global_position).distance_to(tp):
				table = kp
	if table == null:
		return {}
	var tc := _local(b, table.global_position)
	var dirs := {"n": Vector2(0, -1), "e": Vector2(1, 0), "s": Vector2(0, 1), "w": Vector2(-1, 0)}
	var best: Vector2 = tc + (dirs.get(compass, Vector2(0, 1)) as Vector2) * 0.75
	var bd := -INF
	for k: Node in kit:
		var c := k as KitProp
		if c == null or c.kit_id != &"chair":
			continue
		var to := _local(b, c.global_position) - tc
		if to.length() > float(set_d.get("chair_m", 1.3)):
			continue
		var dd := to.normalized().dot(dirs.get(compass, Vector2(0, 1)))
		if dd > bd:
			bd = dd
			best = tc + to * 0.6  # his feet between the seat and the table
	return {"level": "ground", "at": best, "kind": "sit"}


func _local(b: Node3D, p: Vector3) -> Vector2:
	var l := b.global_transform.affine_inverse() * p
	return Vector2(l.x, l.z)


## From one place to another inside: across levels by their stair.
func _between(P: Dictionary, a: Dictionary, z: Dictionary, rng: RandomNumberGenerator) -> void:
	if String(a.level) == String(z.level):
		_walk(P, String(a.level), a.at, z.at, rng)
		return
	for s: Dictionary in P.stairs:
		var up := String(s.lo) == String(a.level) and String(s.hi) == String(z.level)
		var down := String(s.hi) == String(a.level) and String(s.lo) == String(z.level)
		if up:
			_walk(P, String(a.level), a.at, s.foot, rng)
			_walk(P, String(z.level), s.head, z.at, rng)
			return
		if down:
			_walk(P, String(a.level), a.at, s.head, rng)
			_walk(P, String(z.level), s.foot, z.at, rng)
			return
	# Two levels with no stair between them here (through the ground's, or a ladder): each level as far
	# as it goes; a level with no way at all, its own place only.
	if P.levels.has("ground") and String(a.level) != "ground" and String(z.level) != "ground":
		_between(P, a, {"level": "ground", "at": a.at}, rng)
		_between(P, {"level": "ground", "at": a.at}, z, rng)


func _walk(P: Dictionary, lname: String, a: Vector2, b: Vector2, rng: RandomNumberGenerator) -> void:
	var p := _path(P, lname, a, b, rng.randi() % maxi(1, int(dials.get("route_variants", 1))))
	if p.size() < 2:
		return
	var L: Dictionary = P.levels[lname]
	Footfall.walk(String(P.spec), lname, P.size, Footfall.own_line(p, rng, _room.bind(P, L)), rng)
	_walked[lname] = float(_walked.get(lname, 0.0)) + 1.0


var _walked := {}


func _door_for(P: Dictionary, t: Dictionary, public: bool) -> Dictionary:
	var ds: Array = P.doors.filter(func(d: Dictionary) -> bool: return d.public) if public else P.doors
	if ds.is_empty():
		ds = P.doors
	if ds.is_empty():
		return {}
	var best: Dictionary = ds[0]
	var tp: Vector2 = t.at if String(t.level) == "ground" else _stair_ground(P, String(t.level))
	for d: Dictionary in ds:
		if (d.at as Vector2).distance_to(tp) < (best.at as Vector2).distance_to(tp):
			best = d
	return {"level": "ground", "at": best.at}


func _stair_ground(P: Dictionary, lname: String) -> Vector2:
	for s: Dictionary in P.stairs:
		if String(s.hi) == lname and String(s.lo) == "ground":
			return s.foot
		if String(s.lo) == lname and String(s.hi) == "ground":
			return s.head
	return Vector2(P.size) * 0.5


## The building: built alone, its floors asked, every man's time in it walked and stood, baked.
func _building(lot: String) -> void:
	var path := String(specs[lot])
	var t0 := Time.get_ticks_msec()
	var b: Node3D = load("res://src/structures/spec_building.gd").new()
	var sp: Dictionary = b.load_spec(path)
	if not sp.has("levels") or (sp.get("rooms", []) as Array).is_empty():
		b.free()
		return
	b.set(&"spec_path", path)
	b.set(&"structure_id", StringName("footfall_" + lot))
	b.name = "Building_" + lot
	add_child(b)
	for i in 20:
		await get_tree().physics_frame
	print("footfall: %s built in %.1f s" % [lot, (Time.get_ticks_msec() - t0) / 1000.0])
	var P := _plan_of(b)
	print("footfall: %s floors asked at %.1f s" % [lot, (Time.get_ticks_msec() - t0) / 1000.0])
	_paths.clear()
	_walked.clear()
	Footfall.clear()
	var dwell: Dictionary = dials.get("dwell_rate", {})
	var step_min := 15.0
	var per: Dictionary = log.get(lot, {})
	var visits := 0
	var men := per.keys()
	men.sort()
	var spot_min := {}
	var missed := {}
	for man: String in men:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([seed_value, lot, man])
		var ev: Array = per[man]
		var cur := {}
		for i in ev.size():
			var desc := String(ev[i][1])
			var until: int = int(ev[i + 1][0]) if i + 1 < ev.size() else int(ev[i][0])
			var steps := until - int(ev[i][0])
			if desc == "":
				if not cur.is_empty():
					var door := _door_for(P, cur, not bool(cur.get("work", false)) and String(cur.kind) != "sleep")
					if not door.is_empty():
						_between(P, cur, door, rng)
				cur = {}
				continue
			if OS.get_cmdline_user_args().has("--trace"):
				printerr(" %s %s %s %d" % [man, ev[i][0], desc, steps])
			var t := _target(P, b, man, desc)
			if t.is_empty() or not P.levels.has(String(t.level)):
				missed[desc] = int(missed.get(desc, 0)) + 1
				continue
			if cur.is_empty():
				visits += 1
				var door := _door_for(P, t, desc.begins_with("spot:"))
				if not door.is_empty():
					_between(P, door, t, rng)
			elif String(cur.level) != String(t.level) or (cur.at as Vector2).distance_to(t.at) > 0.3:
				_between(P, cur, t, rng)
			cur = t
			var minutes := steps * step_min
			spot_min[desc] = float(spot_min.get(desc, 0.0)) + minutes
			var rate := float(dwell.get(String(t.kind), dwell.get("stand", 0.4)))
			Footfall.dwell(String(P.spec), String(t.level), P.size, t.at, minutes, rate, rng)
			# At work, about the building's work points: fetching, carrying, serving.
			if bool(t.get("work", false)):
				var rounds := int(round(minutes / 60.0 * float(dials.get("work_rounds_per_hour", 1.5))))
				var ws := (sp.get("use_points", []) as Array).filter(func(u: Dictionary) -> bool:
					return u.has("at") and (dials.get("in_uses", {}).get("work", []) as Array).has(String(u.get("use", ""))))
				for r in rounds:
					if ws.is_empty():
						break
					var o := _use_target(P, ws[rng.randi() % ws.size()])
					if not P.levels.has(String(o.level)):
						continue
					if OS.get_cmdline_user_args().has("--trace"):
						printerr("   round %d to %s" % [r, o])
					_between(P, t, o, rng)
					Footfall.dwell(String(P.spec), String(o.level), P.size, o.at, 1.0, float(dwell.get("stand", 0.4)), rng)
					_between(P, o, t, rng)
	print("footfall: %s walked at %.1f s (%d ways)" % [lot, (Time.get_ticks_msec() - t0) / 1000.0, _paths.size()])
	# 4. The bake.
	var years := float((sp.get("use", {}) as Dictionary).get("years", dials.get("years_default", 5.0)))
	var lines := []
	for lname: String in P.levels:
		var k := Footfall.key(String(P.spec), lname)
		if not Footfall.grids.has(k):
			continue
		var img := Footfall.bake_floor(Footfall.grids[k], float(days), years)
		var raw := Footfall.raw_stats(Footfall.grids[k], float(days), years)
		if img == null:
			continue
		if String(args.get("write", "1")) == "1":
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Footfall.DIR))
			img.save_png(Footfall.DIR + "%s_%s.png" % [P.spec, lname])
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
			_debug_view(P, P.levels[lname], img).save_png(SHOTS + "%s_%s.png" % [P.spec, lname])
		var mx := 0.0
		for j in img.get_height():
			for i in img.get_width():
				mx = maxf(mx, img.get_pixel(i, j).r)
		lines.append("%s %.2f at most, %d walks (plants a cell over its years: half the worn floor under %.0f, a tenth over %.0f, the most %.0f)" % [lname, mx, int(_walked.get(lname, 0.0)), raw.p50, raw.p90, raw.max])
	var top := spot_min.keys()
	top.sort_custom(func(a: String, c: String) -> bool: return float(spot_min[a]) > float(spot_min[c]))
	var tops := []
	for d: String in top.slice(0, 12):
		tops.append("%s %.0f h" % [d, float(spot_min[d]) / 60.0])
	report.append("\n## %s (%s, %.0f years)\n%d men, %d visits in %d days (%.1f a day); %s.\nLongest at: %s. No place found for: %s. (%.1f s)" % [lot,
			P.spec, years, men.size(), visits, days, float(visits) / days, "; ".join(lines), ", ".join(tops), str(missed) if not missed.is_empty() else "none", (Time.get_ticks_msec() - t0) / 1000.0])
	b.queue_free()
	await get_tree().process_frame


## The false-colour view: feet on the ramp where a man can stand, walls and furniture grey, outside black.
func _debug_view(P: Dictionary, L: Dictionary, img: Image) -> Image:
	var s := 4
	var w := int(P.w)
	var h := int(P.h)
	var out := Footfall.false_colour(img, s)
	var free: PackedByteArray = L.free
	for j in h:
		for i in w:
			if free[j * w + i] == 1:
				continue
			var inside := false
			var p := Vector2((i + 0.5) * Footfall.PX, (j + 0.5) * Footfall.PX)
			for r: Array in L.rooms:
				if p.x >= float(r[0]) - 0.12 and p.x <= float(r[2]) + 0.12 and p.y >= float(r[1]) - 0.12 and p.y <= float(r[3]) + 0.12:
					inside = true
			out.fill_rect(Rect2i(i * s, j * s, s, s), Color(0.45, 0.45, 0.45) if inside else Color(0, 0, 0))
	return out
