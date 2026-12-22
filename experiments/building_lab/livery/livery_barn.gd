extends "res://src/structures/spec_building.gd"
## A barn from a spec (#2189, the livery's three layouts): SpecBuilding with what a stable has that no building
## has had yet, driven by the spec's `barn` key. LAB ONLY: once Sean picks a layout the parts are promoted into
## src/structures as one shared part (docs/PARTS.md), this file goes, and the smithy or the freight yard can use it.
##
##   lines    the x of each line of full-height posts (either side of the passage)
##   posts    the z of each post on a line; `post` its side, `beam` [w, h] the loft's beam between them
##   purlin   [w, h] of the purlin on the posts' heads under the rafters
##   stalls   [{id, side: "west"|"east"|"west_out", z: [from, to], kind: "standing"|"box", n}] heads to the wall,
##            tails to the passage ("west_out": under a shed on the west wall's outside)
##   hoist    {walls: ["front", "back"], x, y} the hay beam out over each hay door
##
## Sizes from README.md "Research"; every piece is a member (it holds, breaks and burns as the rest does).

const PLANK := 0.05        # 2 in oak or pine plank for what a horse kicks
const HEEL := 0.13         # a stall's heel post, 5x5
const RAIL_LOW := 1.37     # a standing stall's side at the tail, 4 ft 6 in
const RAIL_HIGH := 2.03    # and at the head, 6 ft 8 in: they can't bite over it
const BOX_BOARDS := 1.37   # a box stall's planks; slats over them
const BOX_TOP := 2.13
const DECK := 0.09         # the stalls' plank floor over the dirt
const MANGER_TOP := 1.07   # 3 ft 6 in
const MANGER_DEEP := 0.56
const STALL_LEN := 2.74    # 9 ft


func _braces() -> void:
	super()
	var keep := band
	band = 1
	_girts()
	band = keep
	if not spec.has("barn"):
		return
	_barn_frame(spec.barn)
	band = 0
	for s: Dictionary in spec.barn.stalls:
		_stall_row(s)
	_hay_hoist(spec.barn.get("hoist", {}))
	band = keep


## `frame.girts` [y..]: a 2x6 let into the outside of each outer wall's studs at each height, cut round its
## openings: upright boards need something level to be nailed to (studs 24 in apart miss half of them).
func _girts() -> void:
	var tanp := tan(deg_to_rad(roof_pitch_degrees))
	for w: Dictionary in spec.walls:
		if w.get("partition", false) or not walls.has(w.id):
			continue
		var wall: Dictionary = walls[w.id].dict
		var rects := _rects_on(doorways._openings(w), "ground") + _rects_on(doorways._openings(w), "upper")
		var tops: Dictionary = {"plate": wall_height, "gable": wall_height}
		var k := 0
		for y: float in _fr.get("girts", []):
			var x0 := 0.0
			var x1: float = wall.length
			if w.top is String and w.top == "gable" and y > wall_height - 0.05:
				x0 = (y + 0.05 - wall_height) / tanp + 0.1
				x1 -= x0
			elif y > float(tops.get(w.top, w.top if w.top is float else wall_height)) - 0.15:
				continue
			# Its lengths between the openings it would cross.
			var runs: Array = [[x0, x1]]
			for o: Rect2 in rects:
				if o.position.y - 0.02 > y + 0.07 or o.end.y + 0.02 < y - 0.07:
					continue
				var nxt: Array = []
				for r: Array in runs:
					if o.position.x - 0.02 > float(r[0]):
						nxt.append([r[0], minf(r[1], o.position.x - 0.02)])
					if o.end.x + 0.02 < float(r[1]):
						nxt.append([maxf(r[0], o.end.x + 0.02), r[1]])
				runs = nxt
			for j in runs.size():
				var r: Array = runs[j]
				if float(r[1]) - float(r[0]) > (2.2 if x0 > 0.0 else 0.12):
					var n0 := _order.size()
					_wall_run(wall, "%s/girt_%d_%d" % [w.id, k, j], &"ledger", r[0], r[1], y - 0.07, y + 0.07, -0.05, 0.0)
					for q in range(n0, _order.size()):
						# (it's nailed to the cripples over the doors as well as the studs, and the boards to it)
						_order[q].set_meta(&"leaf_rung", 5)
			k += 1


func _barn_frame(b: Dictionary) -> void:
	var ps := float(b.post)
	var bs: Array = b.beam
	var pu: Array = b.purlin
	var base := float(_fr.foundation.top)
	var beam_top: float = _lv.upper_joist_bottom
	var tanp := tan(deg_to_rad(roof_pitch_degrees))
	var zs: Array = b.posts
	for i in (b.lines as Array).size():
		var x := float(b.lines[i])
		var from_eave := minf(x, width - x)
		# The purlin's outer top edge meets the rafters' underside (its corner let 15 mm into them: a birdsmouth).
		var ptop := wall_height + (from_eave - float(pu[0]) * 0.5) * tanp + 0.015
		var head := ptop - float(pu[1])
		for k in zs.size():
			var z := float(zs[k])
			band = 0
			add_member("pier/barn_%d_%d" % [i, k], &"sill", &"stone", Vector3(0.42, base + 0.35, 0.42), Vector3(x, (base - 0.35) * 0.5, z))
			add_member("post/barn_%d_%d" % [i, k], &"post", &"framing", Vector3(ps, head - base, ps), Vector3(x, (head + base) * 0.5, z))
			if k == 0 or k == zs.size() - 1:
				# The beam's end, from the end post out to the gable's studs: the first joist lies on it.
				var ga := 0.1 if k == 0 else z + ps * 0.5
				var gb := z - ps * 0.5 if k == 0 else depth - 0.1
				add_member("beam/loft_%d/end_%d" % [i, k], &"beam", &"framing", Vector3(bs[0], bs[1], gb - ga), Vector3(x, beam_top - float(bs[1]) * 0.5, (ga + gb) * 0.5))
			if k == 0:
				continue
			var z0 := float(zs[k - 1]) + ps * 0.5
			var z1 := z - ps * 0.5
			add_member("beam/loft_%d/%d" % [i, k], &"beam", &"framing", Vector3(bs[0], bs[1], z1 - z0), Vector3(x, beam_top - float(bs[1]) * 0.5, (z0 + z1) * 0.5))
			# The purlin in lengths from post to post, its joints over them.
			band = 4
			var p0 := float(zs[k - 1]) if k > 1 else 0.1
			var p1 := z if k < zs.size() - 1 else depth - 0.1
			add_member("roof/purlin_%d/%d" % [i, k], &"beam", &"framing", Vector3(pu[0], pu[1], p1 - p0 - 0.004), Vector3(x, ptop - float(pu[1]) * 0.5, (p0 + p1) * 0.5))


## The x of a row's head (at the wall) and tail (at the passage), and which way the tail lies.
func _row_x(side: String) -> Array:
	var lines: Array = spec.barn.lines
	match side:
		"west":
			return [0.12, float(lines[0]), 1.0]
		"east":
			return [width - 0.12, float(lines[-1]), -1.0]
	return [-0.09, -0.09 - STALL_LEN, -1.0]


func _stall_row(s: Dictionary) -> void:
	var xs := _row_x(String(s.side))
	var head := float(xs[0])
	var tail := float(xs[1])
	var to := float(xs[2])
	var z0 := float(s.z[0])
	var z1 := float(s.z[1])
	var id := "stall/%s" % s.id
	if s.kind == "box":
		_box_stall(id, head, tail, z0, z1)
		return
	var n := int(s.n)
	var w := (z1 - z0) / n
	for i in n + 1:
		_stall_side("%s/side_%d" % [id, i], head, tail, z0 + w * i)
	for i in n:
		var a := z0 + w * i + PLANK * 0.5 + 0.01
		var b := z0 + w * (i + 1) - PLANK * 0.5 - 0.01
		_stall_floor("%s/floor_%d" % [id, i], head, tail, a, b)
		# The manger across the head: a plank box on two bearers, its lip where a horse's breast meets it.
		var f := head + to * MANGER_DEEP
		var c := (a + b) * 0.5
		for e in 2:
			var ez := a + 0.03 if e == 0 else b - 0.03
			add_member("%s/manger_%d/leg_%d" % [id, i, e], &"post", &"framing", Vector3(0.06, 0.6, 0.06), Vector3(f - to * 0.04, 0.3, ez))
			add_member("%s/manger_%d/bearer_%d" % [id, i, e], &"furniture_frame", &"framing", Vector3(MANGER_DEEP - 0.02, 0.06, 0.06), Vector3((head + f) * 0.5, 0.63, ez))
		add_member("%s/manger_%d/bottom" % [id, i], &"furniture_top", &"framing", Vector3(MANGER_DEEP - 0.02, 0.03, b - a), Vector3((head + f) * 0.5, 0.675, c))
		add_member("%s/manger_%d/front" % [id, i], &"furniture_top", &"framing", Vector3(0.04, MANGER_TOP - 0.6, b - a), Vector3(f + to * 0.01, (MANGER_TOP + 0.6) * 0.5, c))


## One stall's side: planks on edge from the wall to the heel post, high at the head, swept down to the tail.
func _stall_side(id: String, head: float, tail: float, z: float) -> void:
	var on_post := false
	for pz: float in spec.barn.posts:
		on_post = on_post or absf(pz - z) < 0.14
	var to := signf(tail - head)
	var end := tail - to * (float(spec.barn.post) * 0.5 if on_post and to * tail > 0 or on_post and tail > 0.0 else HEEL * 0.5)
	if not on_post or tail < 0.0:
		add_member(id + "/heel_stone", &"sill", &"stone", Vector3(0.25, 0.3, 0.25), Vector3(tail, -0.13, z))
		add_member(id + "/heel", &"post", &"framing", Vector3(HEEL, RAIL_LOW + 0.12 - 0.02, HEEL), Vector3(tail, 0.02 + (RAIL_LOW + 0.1) * 0.5, z))
	# The head's post, against the wall's studs.
	add_member(id + "/head", &"post", &"framing", Vector3(0.09, RAIL_HIGH, 0.09), Vector3(head + to * 0.045, RAIL_HIGH * 0.5, z))
	var a := head + to * 0.09
	var rows := 5
	var h := RAIL_LOW / rows
	for r in rows:
		add_member("%s/plank_%d" % [id, r], &"board", &"framing", Vector3(absf(end - a), h - 0.006, PLANK), Vector3((a + end) * 0.5, 0.1 + h * (r + 0.5), z))
	# Over them at the head end, half the length: what stops two horses biting across the manger.
	var mid := lerpf(a, end, 0.5)
	for r in 2:
		var e := lerpf(a, end, 0.55 - 0.18 * r)
		add_member("%s/head_plank_%d" % [id, r], &"board", &"framing", Vector3(absf(e - a), h - 0.006, PLANK), Vector3((a + e) * 0.5, 0.1 + RAIL_LOW + h * (r + 0.5), z))
	assert(mid != a)


func _stall_floor(id: String, head: float, tail: float, z0: float, z1: float) -> void:
	head += signf(tail - head) * MANGER_DEEP  # (dirt under the manger: its legs stand there)
	for k in 3:
		add_member("%s/sleeper_%d" % [id, k], &"sill", &"framing", Vector3(0.1, 0.06, z1 - z0), Vector3(lerpf(head, tail, 0.08 + 0.42 * k), 0.01, (z0 + z1) * 0.5))
	var rows := roundi((z1 - z0) / 0.29)
	var w := (z1 - z0) / rows
	for r in rows:
		add_member("%s/plank_%d" % [id, r], &"floor_board", &"floor", Vector3(absf(tail - head) - 0.08, PLANK, w - 0.008), Vector3((head + tail) * 0.5, DECK - PLANK * 0.5, z0 + w * (r + 0.5)))


## A box stall: planked to a horse's shoulder on its passage side and both ends, slats over, a door on strap
## hinges in the passage side; dirt and straw underfoot.
func _box_stall(id: String, head: float, tail: float, z0: float, z1: float) -> void:
	for e in 2:
		var z := z0 if e == 0 else z1
		if z > depth - 0.3 or z < 0.3:
			continue
		if _side_there(id, z, tail):
			continue
		_box_side("%s/end_%d" % [id, e], Vector3(head, 0, z), Vector3(tail, 0, z))
	var dw := 1.22  # a 4 ft door
	var za := z0 + 0.1
	var zd := z1 - 0.12 - dw
	add_member(id + "/door_post", &"post", &"framing", Vector3(HEEL, BOX_TOP, HEEL), Vector3(tail, BOX_TOP * 0.5, zd - HEEL * 0.5))
	add_member(id + "/door_stone", &"sill", &"stone", Vector3(0.25, 0.3, 0.25), Vector3(tail, -0.15, zd - HEEL * 0.5))
	_box_side(id + "/front", Vector3(tail, 0, za), Vector3(tail, 0, zd - HEEL))
	# The door, shut: five planks on two ledges, hung on the post at the far side.
	var pw := dw / 5.0
	for k in 2:
		add_member("%s/leaf/ledge_%d" % [id, k], &"ledger", &"framing", Vector3(0.03, 0.12, dw + 0.06), Vector3(tail + 0.04 * signf(head - tail), 0.4 + 0.8 * k, zd + dw * 0.5))
	for k in 5:
		add_member("%s/leaf/plank_%d" % [id, k], &"board", &"framing", Vector3(0.03, BOX_BOARDS - 0.1, pw - 0.006), Vector3(tail + 0.01 * signf(head - tail), 0.12 + (BOX_BOARDS - 0.1) * 0.5, zd + pw * (k + 0.5)))


## Whether a standing stall's side already stands on this line.
func _side_there(id: String, z: float, tail: float) -> bool:
	for s: Dictionary in spec.barn.stalls:
		if "stall/%s" % s.id == id or s.kind != "standing" or absf(float(_row_x(String(s.side))[1]) - tail) > 0.1:
			if not (s.kind == "box" and "stall/%s" % s.id != id and absf(float(_row_x(String(s.side))[1]) - tail) < 0.1 and absf(float(s.z[1]) - z) < 0.05):
				continue
		if absf(float(s.z[0]) - z) < 0.05 or absf(float(s.z[1]) - z) < 0.05:
			return true
	return false


func _box_side(id: String, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var l := d.length()
	var along := d.normalized()
	var c := (a + b) * 0.5
	var half := float(spec.barn.post) * 0.5
	var cut := Vector3.ZERO
	if absf(along.x) > 0.5:
		cut = along * (-half * 0.5)  # stops at the passage post's face
		l -= half
	var section := along.abs()
	for e in 2:
		var at := (a + along * 0.05) if e == 0 else (a + along * (l - 0.05))
		add_member("%s/post_%d" % [id, e], &"post", &"framing", Vector3(0.09, BOX_TOP, 0.09), at + Vector3.UP * (BOX_TOP * 0.5))
	var clear := l - 0.2
	var h := BOX_BOARDS / 5.0
	for r in 5:
		add_member("%s/plank_%d" % [id, r], &"board", &"framing", section * clear + Vector3.UP * (h - 0.006) + (Vector3.ONE - section - Vector3.UP) * PLANK, c + cut + Vector3.UP * (0.08 + h * (r + 0.5)))
	for r in 3:
		var y := 0.08 + BOX_BOARDS + 0.12 + r * 0.24
		add_member("%s/slat_%d" % [id, r], &"board", &"framing", section * clear + Vector3.UP * 0.09 + (Vector3.ONE - section - Vector3.UP) * 0.03, c + cut + Vector3.UP * y)


## The hay beam: out over the hay door, its foot on the door's header, on a crosspiece framed between the end posts
## and a second between the next pair, 12 ft in (what holds its tail down when a bale hangs on the end); an iron
## eye at its end for the block (the tackle is the kit's, hung there in play).
func _hay_hoist(h: Dictionary) -> void:
	var b: Dictionary = spec.barn
	var lines: Array = b.lines
	var zs: Array = b.posts
	for w: String in h.get("walls", []):
		var out := -1.0 if w == "front" else 1.0
		var y := float(h.y)
		var a := (0.0 if w == "front" else depth) + out * 1.25
		var e := float(zs[1] if w == "front" else zs[-2]) - out * 0.08
		band = 4
		for k in 2:
			var z := float(zs[k] if w == "front" else zs[-1 - k])
			add_member("hoist/%s/cross_%d" % [w, k], &"beam", &"framing", Vector3(float(lines[-1]) - float(lines[0]) - float(b.post), 0.2, 0.12), Vector3(h.x, y - 0.19, z))
		add_member("hoist/%s/beam" % w, &"beam", &"framing", Vector3(0.1, 0.18, absf(e - a)), Vector3(h.x, y, (a + e) * 0.5))
		add_member("hoist/%s/eye" % w, &"trim", &"iron", Vector3(0.03, 0.16, 0.06), Vector3(h.x, y - 0.17, a - out * 0.12))
