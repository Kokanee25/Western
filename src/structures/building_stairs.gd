class_name BuildingStairs
extends RefCounted
## The builder's stairs (#1379, split from spec_building.gd, moves only): stairs and their landings,
## balconies and gallery rails, a side door's plank ramp, ladders on a wall. (The ramps going with
## their stair, `_physics_process`, stay on the builder.)

const SpecBuilding := preload("res://src/structures/spec_building.gd")
const Stair := preload("res://src/structures/stair.gd")

## The building it works for: the builder, which holds the state.
var bu: SpecBuilding


func _init(building: SpecBuilding) -> void:
	bu = building


## A stair's landing between floors (#1226, the hotel's grand stair's half landing across the back): spec
## `landings` [{id, rect [x0, z0, x1, z1] (its joists'), top, z (its beam's line, over a girder), post [w, w],
## beam [width, depth], posts [x, ...], wall (the one its back edge hangs on, a ledger on its inner face),
## joist (the frame's section)}]: posts down through the ground floor's slots onto the girder, a beam on them,
## the joists front to back on the beam and the ledger, boards across. Posts and beam band 2, the rest 3.
func _landings() -> void:
	for ld: Dictionary in bu.spec.get("landings", []):
		var r: Array = ld.rect
		var x0 := float(r[0])
		var x1 := float(r[2])
		var top := float(ld.top)
		var jf: Dictionary = bu._fr[String(ld.get("joist", "joist"))]
		var jd := float(jf.section[1])
		var jb := top - float(bu._fr.floor_board.thick) - jd
		var bm: Array = ld.beam
		var bb := jb - float(bm[1])
		var z := float(ld.z)
		var foot := float(bu._fr.foundation.top) + float(bu._fr.girder.section[1])
		var id := "landing/" + String(ld.id)
		var ps: Array = ld.post
		bu.band = 2
		var posts: Array = ld.posts
		for k in posts.size():
			var m := bu.add_member("%s/post_%d" % [id, k], &"post", &"framing", Vector3(ps[0], bb - foot, ps[1]), Vector3(float(posts[k]), (bb + foot) * 0.5, z))
			PropKit.dress_member(m, {"shape": "profile", "profile": "chamfered", "along": "y", "up": "z", "args": [0.02]}, String(bu._fr.post.look))
		var bmm := bu.add_member("%s/beam" % id, &"beam", &"framing", Vector3(x1 - x0, bm[1], bm[0]), Vector3((x0 + x1) * 0.5, (jb + bb) * 0.5, z))
		PropKit.dress_member(bmm, {"shape": "profile", "profile": "chamfered", "along": "x", "up": "y", "args": [0.02]}, String(bu._fr.beam.look))
		var wall: Dictionary = bu.walls[ld.wall].dict
		bu._wall_member("%s/ledger" % id, &"ledger", &"framing", wall, x0, x1, jb - 0.15, jb, -FalseFrontBuilding.STUD_D - 0.05, -FalseFrontBuilding.STUD_D)
		bu.band = 3
		var f := {"id": "landing_" + String(ld.id), "level": "upper", "top": top, "joist": String(ld.get("joist", "joist")), "rect": r, "joists": "z"}
		if ld.has("look"):
			f["look"] = ld.look
		bu._floor(f, [])


## A plank ramp from a side door's sill down to the yard (#1174, spec `side_ramp`: the undertaker's
## workroom door 'at grade'): two stringers notched over the wall's sill, footed on a stone in the
## yard, planks across them with cleats for the feet. Band 2: it rests on the wall and its stone.
func _side_ramp() -> void:
	var sr: Dictionary = bu.spec.get("side_ramp", {})
	if sr.is_empty():
		return
	var wall: Dictionary = bu.walls[sr.wall].dict
	var at := float(sr.at)
	var w := float(sr.width)
	var run := float(sr.run)
	var wood := StringName(sr.get("wood", "framing"))
	var outv: Vector3 = wall.out
	var along: Vector3 = wall.along
	var top_p: Vector3 = (wall.origin as Vector3) + along * at + Vector3.UP * (bu.floor_top - 0.03)
	var foot_xz: Vector3 = top_p + outv * run
	var gy := bu.ground_y(foot_xz.x, foot_xz.z)
	var foot := Vector3(foot_xz.x, gy + 0.03, foot_xz.z)
	var dir := (top_p - foot).normalized()
	var acr := along.abs()
	var normal := acr.cross(dir)
	if normal.y < 0.0:
		normal = -normal
	var basis := Basis(acr, normal, acr.cross(normal)).orthonormalized()
	var length := top_p.distance_to(foot) + 0.15
	bu.band = 0
	var y0 := minf(0.0, gy - 0.2)  # (down to the building's 0: grounded)
	bu.add_member("side_ramp/foot", &"sill", &"stone", acr * (w + 0.1) + outv.abs() * 0.4 + Vector3.UP * (gy + 0.02 - y0),
			Vector3(foot.x, (gy + 0.02 + y0) * 0.5, foot.z) + outv * 0.1)
	bu.band = 2
	var mid := (top_p + foot) * 0.5 + outv * 0.075
	for k in 2:
		var off := (w * 0.5 - 0.1) * (1.0 if k == 0 else -1.0)
		bu.add_member("side_ramp/stringer_%d" % k, &"rafter", &"framing", Vector3(0.05, 0.2, length), mid + acr * off - normal * 0.12, basis)
	var n := maxi(2, floori(length / 0.2))
	for k in n:
		var c := foot + dir * ((k + 0.5) * length / n - 0.05) + outv * 0.075
		var pl := bu.add_member("side_ramp/plank_%02d" % k, &"board", wood, Vector3(w, 0.04, length / n - 0.006), c, basis)
		pl.set_meta(&"use_role", 4.0)
		if k % 2 == 1:
			bu.add_member("side_ramp/cleat_%02d" % k, &"trim", wood, Vector3(w - 0.1, 0.025, 0.04), c + normal * 0.032, basis)


# --- stairs, balconies, rails ---------------------------------------------------------------------

func _stair(st: Dictionary, lower: float, upper: float) -> void:
	var up := SpecBuilding._axis(String(st.get("dir", "+z")))
	var across := Vector3(absf(up.z), 0, absf(up.x))
	var head := Vector3(st.head[0], upper, st.head[1])
	var risers := int(st.risers)
	var rise := (upper - lower) / risers
	var posts: Array = []
	var run := float(st.going) * (risers - 1)
	for p: Array in st.get("posts", []):
		# Posts given in plan: [along from the foot, across from the head's corner].
		var foot := head - up * run
		var q := Vector3(p[0], 0, p[1]) - Vector3(foot.x, 0, foot.z)
		posts.append([q.dot(up), q.dot(across)])
	var rs := String(st.get("rail", "+x"))
	var made := Stair.build(bu, "stair/" + String(st.id), head, up, across, float(st.width), risers, rise, float(st.going),
			{"rail": 0 if rs == "none" else (2 if rs == "both" else (1 if SpecBuilding._axis(rs).dot(across) > 0.0 else -1)), "posts": posts, "wood": StringName(st.get("wood", "framing")), "look": st.get("look", ""),
			"stringer_look": st.get("stringer_look", st.get("look", "")), "ground_block": st.get("ground_block", false)})
	bu.ramps.append([made.ramp, made.stringers])
	if st.has("curtail"):
		_curtail(st, head, up, across, risers, rise, lower)


## A grand stair's flared bottom steps (#1226, the hotel's: spec `curtail` {steps, flare}): each of its lowest
## steps run out past the stringers either side, the lowest the farthest, the ends rounded by a short block in
## front, as the brief's curtail steps; solid blocks on the floor in the stair's look.
func _curtail(st: Dictionary, head: Vector3, up: Vector3, across: Vector3, risers: int, rise: float, lower: float) -> void:
	var cu: Dictionary = st.curtail
	var n := int(cu.get("steps", 3))
	var flare := float(cu.get("flare", 0.45))
	var going := float(st.going)
	var width := float(st.width)
	var foot := head - up * (going * (risers - 1))
	var look := String(st.get("look", ""))
	for i in n:
		var out := flare * float(n - i) / n
		var top := lower + rise * (i + 1)
		var front := foot + up * (going * i) - up * 0.025
		var depth := going + 0.025 if i < n - 1 else going * 0.5
		for side in 2:
			var edge := head + across * (-out * 0.5 if side == 0 else width + out * 0.5) + up * ((front - head).dot(up) + depth * 0.5)
			var c := Vector3(edge.x, (lower + top) * 0.5, edge.z)
			var size := up.abs() * depth + Vector3.UP * (top - lower) + across.abs() * out
			var m := bu.add_member("stair/%s/curtail_%d_%d" % [st.id, i, side], &"furniture_frame", StringName(st.get("wood", "framing")), size, c)
			if look != "":
				PropKit.dress_member(m, {}, look)
			if i == 0:
				# (the round of the scroll: a half-width block in front of its end)
				var rc := c - up * (depth * 0.5 + 0.06) + across * ((-1.0 if side == 0 else 1.0) * out * 0.25)
				var rm := bu.add_member("stair/%s/curtail_%d_%d_round" % [st.id, i, side], &"furniture_frame", StringName(st.get("wood", "framing")),
						up.abs() * 0.12 + Vector3.UP * (top - lower) + across.abs() * (out * 0.5), rc)
				if look != "":
					PropKit.dress_member(rm, {}, look)


func _stairs_inside() -> void:
	for st: Dictionary in bu.spec.stairs:
		if st.from is String and st.from == "ground":
			# (`to` a height: a landing's, #1226)
			_stair(st, bu._lv.ground, bu._lv[st.to] if st.to is String else float(st.to))
	if not bu.spec.has("cellar"):
		return
	var c: Dictionary = bu.spec.cellar.stair
	_stair({"id": "cellar", "head": c.head, "dir": c.dir, "width": c.width, "risers": c.risers, "going": c.going, "rail": c.get("rail", "+x")},
			bu._lv.cellar + 0.08, bu._lv.ground)


func _outside_stair() -> void:
	for st: Dictionary in bu.spec.stairs:
		if not (st.from is String):
			_stair(st, float(st.from), float(st.to) if not (st.to is String) else (bu._lv[st.to] as float))


## A butted balcony beam's play at the joint (m), past the swing's own reach (_balconies).
const JOINT_PLAY := 0.005


## Does another of the balcony's beams end where beam `k`'s end `end` (0 its start, 1 its end) is?
static func _butts(beams: Array, k: int, end: int) -> bool:
	var p := Vector2(beams[k][end][0], beams[k][end][1])
	for j in beams.size():
		if j != k and (Vector2(beams[j][0][0], beams[j][0][1]).distance_to(p) < 0.01 \
				or Vector2(beams[j][1][0], beams[j][1][1]).distance_to(p) < 0.01):
			return true
	return false


func _balconies() -> void:
	var js: Array = bu._fr.joist.section
	var top := bu._lv.upper as float
	var jt := top - float(bu._fr.floor_board.thick)
	var jb := jt - float(js[1])
	for b: Dictionary in bu.spec.get("balconies", []):
		var wood := StringName(b.wood)
		var ps: Array = b.post
		var bs: Array = b.beam
		bu.band = 0
		for k in (b.posts as Array).size():
			var p: Array = b.posts[k]
			bu.add_member("%s/post/%d" % [b.id, k], &"post", wood, Vector3(ps[0], jb - float(bs[1]), ps[1]), Vector3(p[0], (jb - float(bs[1])) * 0.5, p[1]))
		for k in (b.beams as Array).size():
			var be: Array = b.beams[k]
			var a := Vector3(be[0][0], 0, be[0][1])
			var e := Vector3(be[1][0], 0, be[1][1])
			var dir := (e - a).normalized()
			# Two beams butting over a post (one a bay, #1215) meet with a joint's clearance: blown
			# loose together, each swings down about its far post and its top corner first comes
			# toward the joint by up to depth²/2·length (~1 cm on the hotel's), then goes away. Real end
			# grain crushes that; rigid boxes butted tight met corner to corner and locked as a flat
			# arch, and which slipped first was Jolt's solve order, i.e. what bodies the world had made
			# and freed before (#1755). So each butted end stops that much (and 5 mm) short.
			var clear := float(bs[1]) * float(bs[1]) / (2.0 * a.distance_to(e)) + JOINT_PLAY
			if _butts(b.beams, k, 0):
				a += dir * clear
			if _butts(b.beams, k, 1):
				e -= dir * clear
			var size := dir.abs() * a.distance_to(e) + Vector3.UP * float(bs[1]) + Vector3(dir.z, 0, dir.x).abs() * float(bs[0])
			bu.add_member("%s/beam/%d" % [b.id, k], &"beam", wood, size, (a + e) * 0.5 + Vector3.UP * (jb - float(bs[1]) * 0.5))
		bu.band = 2 if bu._fr.get("stacked", false) else 1
		for l: Dictionary in b.ledgers:
			var wall: Dictionary = bu.walls[l.wall].dict
			bu._wall_member("%s/ledger_%s" % [b.id, l.wall], &"ledger", wood, wall, float(l.from), float(l.to), jb, jt, 0.0, 0.05)
		bu.band = 3
		for k in (b.decks as Array).size():
			var dk: Dictionary = b.decks[k]
			bu._floor({"id": "%s_%d" % [b.id, k], "level": "upper", "rect": dk.rect, "joists": dk.joists}, [])
		for k in (b.rails as Array).size():
			var r: Array = b.rails[k]
			Railing.build(bu, "%s/rail/%d" % [b.id, k], Vector3(r[0][0], top, r[0][1]), Vector3(r[1][0], top, r[1][1]),
					{"height": 1.0, "spacing": 0.15, "wood": wood})
	bu.band = 3


## A guard rail round a floor's well (#1857, the undertaker's cellar stair: a rail on its open side, not a
## wall on one floor board): `well_rails` [[[x, z], [x, z]], ...] on the ground floor's top.
func _well_rails() -> void:
	var rails: Array = bu.spec.get("well_rails", [])
	for k in rails.size():
		var r: Array = rails[k]
		Railing.build(bu, "well/rail/%d" % k, Vector3(r[0][0], bu.floor_top, r[0][1]), Vector3(r[1][0], bu.floor_top, r[1][1]),
				{"height": 0.95, "spacing": 0.15, "wood": &"framing"})


func _gallery_rails() -> void:
	if not bu.spec.has("galleries"):
		return
	var g: Dictionary = bu.spec.galleries
	var top := bu._lv.upper as float
	var look := String(g.look)
	for k in (g.rails as Array).size():
		var r: Array = g.rails[k]
		var a := Vector3(r[0][0], top, r[0][1])
		var e := Vector3(r[1][0], top, r[1][1])
		var rh := float(g.get("height", 1.0))
		var made := Railing.build(bu, "gallery/rail/%d" % k, a, e, {"height": rh, "spacing": 0.12, "baluster": 0.045,
				"rail": Vector2(0.075, 0.06), "wood": &"oak"})
		for m in made:
			if m.kind == &"trim":
				PropKit.dress_member(m, {"shape": "profile", "profile": "handrail", "along": "x", "up": "y"}, look)
			else:
				PropKit.dress_member(m, {}, look)
		# Square newels with caps at its ends.
		for p in [a, e]:
			var nw := bu.add_member("gallery/newel/%d_%d" % [k, int(p.x * 10 + p.z)], &"furniture_frame", &"oak", Vector3(0.125, rh + 0.15, 0.125), p + Vector3.UP * (rh + 0.15) * 0.5)
			PropKit.dress_member(nw, {"shape": "profile", "profile": "chamfered", "along": "y", "up": "z", "args": [0.015]}, look)


## Ladders (the game's Ladder part) fixed to a wall: its foot on the ground by the wall's face, up
## to `to` (a loft door's sill), with stiles and rungs as members on the wall's studs.
func _ladders() -> void:
	for l: Dictionary in bu.spec.get("ladders", []):
		if l.get("inside", false):
			bu.band = int(l.get("band", 2))  # (standing on the ground floor's boards: FORMAT.md "Bands")
			inside_ladder(bu, l)  # (#1995: the undertaker's, up through the workroom's scuttle)
			continue
		if not bu.walls.has(l.wall):
			continue
		var wall: Dictionary = bu.walls[l.wall].dict
		var out: Vector3 = wall.out
		var along: Vector3 = wall.along
		var foot: Vector3 = wall.origin + along * float(l.at) + out * (FalseFrontBuilding.BOARD_T + 0.08)
		if String(l.get("side", "out")) == "in":
			# Up the wall's inside (the barn's loft, #1126): on the studs' inner face, facing out into the room.
			foot = wall.origin + along * float(l.at) - out * (FalseFrontBuilding.STUD_D + 0.08)
			out = -out
		foot.y = float(l.from)
		var h := float(l.to) - float(l.from)
		var lw := float(l.width)
		bu.band = int(l.get("band", 1))  # (the church's ladder stands on the porch's floor: band 2)
		for e in 2:
			var c := foot + along * (lw * 0.5 * (1 if e == 0 else -1)) + Vector3.UP * (h * 0.5 + 0.45)
			bu.add_member("ladder/%s/stile_%d" % [l.id, e], &"post", &"framing", along.abs() * 0.05 + Vector3.UP * (h + 0.9) + out.abs() * 0.07, c)
		var y := 0.3
		var k := 0
		while y < h + 0.8:
			bu.add_member("ladder/%s/rung_%d" % [l.id, k], &"trim", &"framing", along.abs() * lw + Vector3.UP * 0.035 + out.abs() * 0.035, foot + Vector3.UP * y)
			y += 0.3
			k += 1
		var ld := Ladder.new()
		ld.name = "Ladder_" + String(l.id)
		ld.height = h
		ld.width = lw
		ld.transform = Transform3D(Basis.looking_at(-out, Vector3.UP), foot)
		bu._furnish.add_child(ld)


## A ladder standing free in a room (`inside`: the jail's up through its roof hatch, the undertaker's
## through the workroom's scuttle, #1995): its foot at `at` [x, z] on `from`, up to `to`, the climber
## facing `face`; spiked to the hatch's trimmer. The game's Ladder, with stiles and rungs as members.
static func inside_ladder(b: Node, l: Dictionary) -> void:
	var face: Vector3 = b._axis(String(l.face))
	var across := Vector3(absf(face.z), 0, absf(face.x))
	var foot := Vector3(l.at[0], float(l.from), l.at[1])
	var h := float(l.to) - float(l.from)
	var lw := float(l.width)
	for e in 2:
		var c := foot + across * (lw * 0.5 * (1 if e == 0 else -1)) + Vector3.UP * (h * 0.5 + 0.45)
		b.add_member("ladder/%s/stile_%d" % [l.id, e], &"post", &"framing", across * 0.05 + Vector3.UP * (h + 0.9) + face.abs() * 0.07, c)
	var y := 0.3
	var k := 0
	while y < h + 0.8:
		b.add_member("ladder/%s/rung_%d" % [l.id, k], &"trim", &"framing", across * lw + Vector3.UP * 0.035 + face.abs() * 0.035, foot + Vector3.UP * y)
		y += 0.3
		k += 1
	var ld := Ladder.new()
	ld.name = "Ladder_" + String(l.id)
	ld.height = h
	ld.width = lw
	ld.transform = Transform3D(Basis.looking_at(face, Vector3.UP), foot)
	b._furnish.add_child(ld)
