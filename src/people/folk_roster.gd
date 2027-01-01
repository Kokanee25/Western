class_name FolkRoster
extends RefCounted
## ValleyFolk's roster (#1365, split from valley_folk.gd, moves only): who the town's people are and
## where they stand. The set and its points (lots, halls, the bar and table, the piano and band, the
## seats), each man's spot, door, home and dials, building men and bringing them into the world or
## out of it (`_bring`, `_send_off`, `_gone`), the acts' men (take, seize, borrow, lend, call out) and
## the report.

## The town's people it works for: the node others call, which holds the state.
var vf: ValleyFolk


func _init(folk: ValleyFolk) -> void:
	vf = folk


# --- Where things are ---------------------------------------------------------------------------

## A point of a lot: `a` m east of its west side, `b` m back from the street front, on the ground
## (`up` over it).
func lot_point(lot_id: String, a: float, b: float, up := 0.0) -> Vector3:
	return point_of_lot(vf.layout, vf.town, lot_id, a, b, up)


## `lot_point` for any valley town (ValleyWorld's wake spots too); `b` under 0 is out on its walk.
static func point_of_lot(l: ValleyLayout, t: ValleyTown, lot_id: String, a: float, b: float, up := 0.0) -> Vector3:
	var lot := l.lot(lot_id)
	var north := l.lots("north").any(func(x: Dictionary) -> bool: return String(x.id) == lot_id)
	var front := float((l.town().get("main_street", {}) as Dictionary).get("width_between_fronts", 20.1)) * 0.5
	var x := float(lot.get("x0", 0.0)) + a
	var z := (-1.0 if north else 1.0) * (front + b)
	return Vector3(x, surface_of(t, x, z) + up, z)


## What a man stands on there: the town's walks, else the ground.
func ground(x: float, z: float) -> float:
	return surface_of(vf.town, x, z)


## What a man stands on at (x, z) near height `near_y`: a building's floor under it (a ray down from a
## little over `near_y`: #1230, No Law's night in saloon B), else `ground`.
func floor_under(x: float, z: float, near_y: float) -> float:
	var space := vf.get_world_3d().direct_space_state if vf.is_inside_tree() else null
	var best := -INF
	if space != null:
		# Five rays a hand apart: one may go down a gap between the boards.
		for o: Vector2 in [Vector2.ZERO, Vector2(0.07, 0.0), Vector2(-0.07, 0.0), Vector2(0.0, 0.07), Vector2(0.0, -0.07)]:
			var q := PhysicsRayQueryParameters3D.create(Vector3(x + o.x, near_y + 1.2, z + o.y), Vector3(x + o.x, near_y - 1.5, z + o.y), Layers.WORLD)
			for k in 4:  # (through a chair or a table over it: their members are no floor)
				var hit := space.intersect_ray(q)
				if hit.is_empty():
					break
				if not ((hit.collider as Node).get_parent() is KitProp):
					best = maxf(best, (hit.position as Vector3).y)
					break
				q.exclude = q.exclude + [hit.rid]
	return best if best > -INF else ground(x, z)


static func surface_of(t: ValleyTown, x: float, z: float) -> float:
	if t:
		return t.surface(x, z)
	return ValleyTerrain.main().height(x, z)


func _set_point(at: Array, up := 0.0) -> Vector3:
	return lot_point(String(vf.data.set.lot), float(at[0]), float(at[1]), up)


## The set's own places, each linked as the data says (and to the nearest of the town's).
func _add_set_places() -> void:
	var own: Dictionary = vf.data.get("places", {})
	var town_names := vf.places.points.keys()
	for n: String in own:
		if n.begins_with("_"):
			continue
		var d: Dictionary = own[n]
		# A place in another lot (`lot`: a lot with no walk has no door of its own), else in the set's.
		var at: Vector3
		if d.has("hall"):
			# In a spec building (#938: saloon B's stair, hall, wing and stage): none, no place.
			if not vf.halls.has(String(d.hall)):
				continue
			at = hall_point(String(d.hall), d.local, 0.05)
		elif d.has("lot"):
			at = lot_point(String(d.lot), float(d.at[0]), float(d.at[1]), 0.05)
		else:
			at = _set_point(d.at, 0.05)
		var links: Array = []
		for l: String in d.get("links", []):
			if vf.places.has(StringName(l)):
				links.append(StringName(l))
		if d.get("nearest", false):
			var best := &""
			var best_d := INF
			for t: StringName in town_names:
				var dd := (vf.places.at(t) as Vector3).distance_to(at)
				if dd < best_d:
					best_d = dd
					best = t
			if best != &"" and not links.has(best):
				links.append(best)
		vf.places.add(StringName(n), at, links)
		# Up a stair to these (its ramp carries him; a level sweep would meet its treads).
		for l: String in d.get("stair_to", []):
			if vf.places.has(StringName(l)):
				vf.places.link(StringName(n), StringName(l))
				vf.places.mark_stair(StringName(n), StringName(l))


## A point in a spec building's own space (`local` [x, y, z]: x, the floor's height y, z as its
## spec's), `up` over it; a `local` y under 0.05 is the ground's there (outside, in its yard).
func hall_point(lot_id: String, local: Array, up := 0.0) -> Vector3:
	var b: Node3D = vf.halls.get(lot_id)
	if b == null or not is_instance_valid(b):
		return Vector3.INF
	var p := b.global_transform * Vector3(float(local[0]), float(local[1]), float(local[2]))
	if float(local[1]) < 0.05:
		p.y = ground(p.x, p.z)
	return p + Vector3.UP * up


## A spec building's use point (its spec's `use_points` by id): [where, the point it faces (2 m
## along its `facing`, +Z at 0 as a chair's), its local spot]; [] if there's none.
func hall_use(lot_id: String, id: String) -> Array:
	var b: Node3D = vf.halls.get(lot_id)
	if b == null or not is_instance_valid(b):
		return []
	for u: Dictionary in (b.get(&"spec") as Dictionary).get("use_points", []):
		if String(u.get("id", "")) == id and u.has("at"):
			var f := deg_to_rad(float(u.get("facing", 0.0)))
			var at: Array = u.at
			var ahead := [float(at[0]) + sin(f) * 2.0, float(at[1]), float(at[2]) + cos(f) * 2.0]
			return [hall_point(lot_id, at), hall_point(lot_id, ahead), at]
	return []


# --- The set: the bar, the card table, the piano ------------------------------------------------

## The table's cards by this run of the town (#2230: a fresh game dealt Earl eights and fours every time); run 0, the
## tests', as they always fell.
static func seed_cards(game: CardGame, s: Dictionary, run: int) -> void:
	game.rng.seed = int(s.get("cards_seed", 766)) + run


## The night's set is saloon B's own (#1230, Sean on #755: the evening moved in off the yard): its
## bar (`bar`: the kit bar section nearest `hall_bar` [x, z] in the building's space), No Law's card
## table (`table`: the kit card table nearest `hall_table`) and its four chairs (`chair_n` .. `chair_w`
## by compass from the table, each with meta `compass`), the bar room's upright and its stool (`piano`,
## `chair_piano`: the building's dressing). The building lights itself (its lamps, lit 17-4); the set
## puts `cups` on the table. Payday Night's second upright on the stage is the folk's own (#938).
func _build_set() -> void:
	var s: Dictionary = vf.data.set
	vf.cards = CardGame.new()
	# The table talks between hands, not over them (#1293).
	vf.cards.between_talk = func() -> float: return vf.overheard.table_break(vf._ran) if vf.overheard else 0.0
	seed_cards(vf.cards, s, vf.run_seed)
	var hall := String(s.get("hall", ""))
	if vf.halls.has(hall) and is_instance_valid(vf.halls[hall]):
		_bind_hall_set(s)
	elif not ValleyRegion.on:  # (a render's region may leave the hall out, #1615)
		push_error("ValleyFolk: no %s to hold the night's set (the bar, the card table)" % hall)
	if vf.props.has("table"):
		vf.cards.table = vf.props.table
		for c: String in ["n", "e", "s", "w"]:
			if vf.props.has("chair_" + c):
				vf.cards.chairs.append(vf.props["chair_" + c])
	vf.add_child(vf.cards)
	_build_piano("stage_piano", s.get("stage_piano", {}))
	var i := 0
	for c: Dictionary in s.get("cups", []):
		if not vf.props.has(String(c.on)):
			continue
		var cup := PropKit.make(&"tin_cup")
		cup.name = "FolkCup%d" % i
		cup.transform = Transform3D(Basis(Vector3.UP, float(i) * 1.3), top_point(String(c.on), float(c.get("along", 0.0)), c.get("off", [0.0, 0.0])) + Vector3.UP * 0.005)
		vf.add_child(cup)
		vf.props["cup_%d" % i] = cup
		i += 1


## A table's chairs (the building puts four round each card table) by compass from it (north is -z, each
## with meta `compass`): `chair_<pre>n` .. `chair_<pre>w`.
func _bind_chairs(kit: Array, table: Node3D, pre: String, within: float) -> void:
	var dirs := {"n": Vector3(0, 0, -1), "e": Vector3(1, 0, 0), "s": Vector3(0, 0, 1), "w": Vector3(-1, 0, 0)}
	for k: Node in kit:
		var c := k as KitProp
		if c == null or c.kit_id != &"chair":
			continue
		var to := c.global_position - table.global_position
		to.y = 0.0
		if to.length() > within:
			continue
		var best := ""
		var best_dot := -INF
		for d: String in dirs:
			var dd := to.normalized().dot(dirs[d])
			if dd > best_dot:
				best_dot = dd
				best = d
		if not vf.props.has("chair_" + pre + best):
			c.set_meta(&"compass", best)
			vf.props["chair_" + pre + best] = c


func _bind_hall_set(s: Dictionary) -> void:
	var hall := String(s.hall)
	var b: Node3D = vf.halls[hall]
	var fl := float(s.get("floor", 0.95))
	var kit: Array = b.get(&"kit_props")
	var ba: Array = s.get("hall_bar", [2.25, 6.9])
	var bar := _nearest_kit(kit, &"bar", hall_point(hall, [ba[0], fl, ba[1]]), 1.5)
	if bar:
		vf.props["bar"] = bar
	var ta: Array = s.get("hall_table", [13.1, 7.3])
	var table := _nearest_kit(kit, &"card_table", hall_point(hall, [ta[0], fl, ta[1]]), 1.0)
	if table == null:
		return
	vf.props["table"] = table
	_bind_chairs(kit, table, "", float(s.get("chair_m", 1.3)))
	# The room's other tables (#2206, payday: sixteen chairs stood empty every night): `tables` id -> [x, z],
	# each one's chairs `chair_<id>_n` .. `chair_<id>_w` and the table `table_<id>`.
	var more: Dictionary = s.get("tables", {})
	for id: String in more:
		if id.begins_with("_"):
			continue
		var at: Array = more[id]
		var t := _nearest_kit(kit, &"card_table", hall_point(hall, [at[0], fl, at[1]]), 1.0)
		if t != null and t != table:
			vf.props["table_" + id] = t
			_bind_chairs(kit, t, id + "_", float(s.get("chair_m", 1.3)))
	var pd: Dictionary = s.get("hall_piano", {})
	var dressed: Dictionary = (b.get(&"dressed") as Dictionary).get(String(pd.get("batch", "S1")), {})
	if dressed.get(String(pd.get("id", "piano"))) is Node3D:
		vf.props["piano"] = dressed[String(pd.get("id", "piano"))]
	if dressed.get(String(pd.get("chair", "piano_stool"))) is KitProp:
		var stool: KitProp = dressed[String(pd.get("chair", "piano_stool"))]
		stool.set_meta(&"compass", "piano")
		vf.props["chair_piano"] = stool


## The kit prop of `id` among `kit` nearest `at` (across the ground), within `within` m; null if none.
static func _nearest_kit(kit: Array, id: StringName, at: Vector3, within: float) -> KitProp:
	var best: KitProp = null
	var best_d := within
	for k: Node in kit:
		var p := k as KitProp
		if p == null or p.kit_id != id:
			continue
		var d := Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length()
		if d < best_d:
			best_d = d
			best = p
	return best


## A piano (the kit's upright) and its player's chair `chair_out` before its keys: on the set's lot
## (`at` [a, b], `yaw` in the world) or in a spec building (`hall`, `local`, `yaw` in its space).
## props `key` and "chair_" + key.
func _build_piano(key: String, pd: Dictionary) -> void:
	if pd.is_empty() or not PropKit.has(&"upright_piano"):
		return
	var pc: Vector3
	var pb := Basis(Vector3.UP, deg_to_rad(float(pd.get("yaw", 90.0))))
	if pd.has("hall"):
		var b: Node3D = vf.halls.get(String(pd.hall))
		if b == null or not is_instance_valid(b):
			return
		pc = hall_point(String(pd.hall), pd.local)
		pb = b.global_basis.orthonormalized() * pb
	else:
		pc = _set_point(pd.at)
	var piano := PropKit.make(&"upright_piano")
	piano.name = "Folk_" + key
	piano.transform = Transform3D(pb, pc)
	vf.add_child(piano)
	vf.props[key] = piano
	var d := pb.z
	var at := pc + d * float(pd.get("chair_out", 0.75))
	if not pd.has("hall"):
		at.y = ground(at.x, at.z)
	var stool := PropKit.make(&"chair")
	stool.name = "FolkChair_" + key
	stool.transform = Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), at)
	vf.add_child(stool)
	vf.props["chair_" + key] = stool


## The band (#799, config/band.json) when it plays on this set's lot: its players' men are folk
## with a `plays` (PlayChore), its other parts placed sound only.
func _build_band() -> void:
	if not ValleyFolk.band_default or not FileAccess.file_exists(Band.DATA):
		return
	var bd: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Band.DATA))
	if String(bd.get("lot", "")) != String(vf.data.set.get("lot", "")):
		return
	vf.band = Band.new()
	vf.band.data = bd
	vf.band.folk = vf
	vf.add_child(vf.band)


## The kit prop's box (its own space).
static func _bounds(prop: Node3D) -> AABB:
	var kp := prop as KitProp
	return PropKit.bounds(kp.definition) if kp else AABB()


## A point on the top of the bar (`along` its length, + to the north) or the table (`off` [x, z]).
func top_point(on: String, along: float, off: Array) -> Vector3:
	var prop: Node3D = vf.props[on]
	var b := _bounds(prop)
	var t := prop.global_transform
	if on == "bar":
		# The top's middle across its depth, a hand in from the customers' edge.
		return t * Vector3(along * -1.0 if t.basis.x.z > 0.0 else along, b.end.y, b.get_center().z + 0.05)
	return t * Vector3(float(off[0]), b.end.y, float(off[1]))


## Where a man stands or sits at a spot (`spots` in the data, or one given inline), and the point
## he faces there.
func spot_point(post: Dictionary) -> Array:
	if post.has("hall"):
		# In a spec building (#938): its use point (`use`), or `local` facing `faces` (local [x, z]).
		var lot_id := String(post.hall)
		if post.has("use"):
			var u := hall_use(lot_id, String(post.use))
			if not u.is_empty():
				# `shift` [x, z] in its space off the use point (a way round what's been put by it).
				var sh: Array = post.get("shift", [0.0, 0.0])
				var b: Node3D = vf.halls[lot_id]
				var d := b.global_basis * Vector3(float(sh[0]), 0.0, float(sh[1]))
				return [(u[0] as Vector3) + d + Vector3.UP * 0.05, (u[1] as Vector3) + d + Vector3.UP * 1.5]
		var l: Array = post.get("local", [0.0, 0.0, 0.0])
		var fa: Array = post.get("faces", [float(l[0]), float(l[2]) - 2.0])
		var at := hall_point(lot_id, l, 0.05)
		return [at, hall_point(lot_id, [fa[0], l[1], fa[1]], 1.5)]
	if post.has("chair"):
		var chair := vf.props.get("chair_" + String(post.chair)) as KitProp
		if chair == null or not is_instance_valid(chair):
			# (no such chair here, #2206: the social lab's town has no furniture, a region may leave the hall out)
			var by := lot_point(String((vf.data.get("set", {}) as Dictionary).get("hall", "saloon")), 6.0, 6.0, 0.05)
			return [by, by + Vector3.FORWARD]
		return [Seating.spot(chair), Seating.faces(chair)]
	if post.get("_seat") is KitProp and is_instance_valid(post._seat):
		var seat: KitProp = post._seat
		return [Seating.spot(seat), Seating.faces(seat)]
	if post.has("lot"):
		# Stood on a lot's walk or ground ([a, b] as lot_point's), facing `faces` (else the street).
		var at_a: Array = post.at
		var lot_id := String(post.lot)
		var at := lot_point(lot_id, float(at_a[0]), float(at_a[1]), 0.05)
		var fa: Array = post.get("faces", [float(at_a[0]), float(at_a[1]) - 6.0])
		var look := lot_point(lot_id, float(fa[0]), float(fa[1]))
		look.y = at.y + 1.5
		return [at, look]
	var bar: Node3D = vf.props[String(post.get("behind", post.get("at_bar", "bar")))]
	var b := _bounds(bar)
	var t := bar.global_transform
	# The bar's length is its own x; along + runs north (as top_point).
	var along := float(post.get("along", 0.0)) * (-1.0 if t.basis.x.z > 0.0 else 1.0)
	var behind := post.has("behind")
	var z := (b.position.z - 0.45) if behind else (b.end.z + 0.42)
	var at := t * Vector3(along, 0.0, z)
	at.y = ground(at.x, at.z) + 0.05
	var look := t * Vector3(along, 0.0, z + (2.0 if behind else -2.0))
	look.y = at.y + (1.4 if behind else 1.1)
	return [at, look]


## A spot by name (`spots`), or the block's own inline one.
func spot(at: Variant) -> Dictionary:
	if at is Dictionary:
		return at
	return (vf.data.get("spots", {}) as Dictionary).get(String(at), {})


## His spot now: his block's, else the first spot in his day (where he'd be when he's out). `block`: his block now,
## from a caller that has it already (#1326).
func spot_of(p: Dictionary, block := {}) -> Dictionary:
	if p.has("post"):
		return p.post
	var b: Dictionary = block if not block.is_empty() else vf.daybook.block_now(p, vf.daybook.hour())
	if b.has("at"):
		return spot(b.at)
	for x: Dictionary in FolkDayBook.blocks_of(p, vf.daybook.day_kind(vf.daybook.town_day())):
		if x.has("at"):
			return spot(x.at)
	return {}


## Where he stands or sits now (his spot's point), and the point he faces there.
func post_of(p: Dictionary, block := {}) -> Array:
	return spot_point(spot_of(p, block))


# --- The people ------------------------------------------------------------------------------

## Each man's row by his id (#2145: the whole list was walked at every ask, several a frame), made again
## when the list is another or has grown or shrunk.
var _by_id := {}
var _by_id_of: Array = []
var _by_id_n := -1


func _person(id: StringName) -> Dictionary:
	var all: Array = vf.data.people
	if _by_id_n != all.size() or not is_same(all, _by_id_of):
		_by_id.clear()
		_by_id_of = all
		_by_id_n = all.size()
		for p: Dictionary in all:
			var key := StringName(p.id)
			if not _by_id.has(key):
				_by_id[key] = p
	return _by_id.get(id, {})


static func _colour(a: Array) -> Color:
	return Color(float(a[0]), float(a[1]), float(a[2]), float(a[3]) if a.size() > 3 else 1.0)


func _make(p: Dictionary) -> HumanBody:
	var man := HumanBody.new()
	man.body_model = StringName(p.get("model", "outlaw"))
	man.person_id = StringName(p.id)
	man.name = String(p.get("name", p.id))
	man.rng_seed = int(p.get("seed", 1))
	man.has_gun = bool(p.get("gun", false))
	man.start_holstered = true
	man.shirt_color = _colour(p.get("shirt", [0.8, 0.78, 0.7]))
	man.vest_color = _colour(p.get("vest", [0, 0, 0, 0]))
	man.hat_color = Color(0, 0, 0, 0)
	man.bandana_color = Color(0, 0, 0, 0)
	# Played by a private man when he's laid in (#933, #1282): HumanBody._ready casts him.
	return man


## A place's door: where a man goes in at it and comes out of it (his own spot, if there's no such
## place).
func door(place: StringName, p := {}) -> Vector3:
	if vf.places.has(place):
		return vf.places.at(place)
	return post_of(p)[0] if not p.is_empty() else Vector3.ZERO


## His home (`home`, else the act men's `from`): where he's built and goes when nothing says.
static func home_of(p: Dictionary) -> StringName:
	return StringName(String(p.get("home", p.get("from", ""))))


## His dials, each 0 to 1 (townsfolk brief section 2): `nerve` (stays when frightened), `nosy` (comes to
## look), `duty` (helps, fetches, tells): his CivilianBrain's Reaction decides by them (townsfolk step
## 5); a man with none gets the middle.
static func dials_of(p: Dictionary) -> Dictionary:
	var d: Dictionary = p.get("dials", {})
	return {"nerve": float(d.get("nerve", 0.5)), "nosy": float(d.get("nosy", 0.5)), "duty": float(d.get("duty", 0.5)),
			"ducks": float(d.get("ducks", 0.0)), "steady": float(d.get("steady", 0.0))}


func refuges_of(p: Dictionary) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for place: StringName in [home_of(p)] + ValleyFolk.REFUGES:
		if vf.places != null and vf.places.has(place):
			var d := vf.places.at(place)
			if not out.has(d):
				out.append(d)
	return out


## The door he's on his way in at (going), else his block's, else his home's.
func way_out(p: Dictionary) -> Vector3:
	return door(_going_place(p), p)


func _going_place(p: Dictionary) -> StringName:
	var id := StringName(p.id)
	if vf._going_to.has(id):
		return StringName(vf._going_to[id][0])
	if p.has("day"):
		var b := vf.daybook.block_now(p, vf.daybook.hour())
		if b.has("in"):
			return StringName(String(b.in))
	return home_of(p)


## Where he comes out from: his row on the book, else his home.
func _book_place(p: Dictionary) -> StringName:
	var r := vf.book.row(StringName(p.id))
	return StringName(r.in) if not r.is_empty() else home_of(p)


## Everyone built while the valley loads, put in the world and straight out again (no frame
## passes with them in it), to wait for their hours.
func _prebuild() -> void:
	if not vf.is_inside_tree():
		return
	var u := Time.get_ticks_usec()
	for p: Dictionary in vf.data.people:
		var id := StringName(p.id)
		if vf.people.has(id) or vf._waiting.has(id):
			continue
		var man := _make(p)
		var at := door(home_of(p), p)
		man.enter(vf.get_parent(), at, 0.0)
		vf.get_parent().remove_child(man)
		vf._waiting[id] = man
	vf.build_ms["men"] = (Time.get_ticks_usec() - u) / 1000.0
	vf._look = 0.0
	vf.daybook._step(0.0)


## Into the world: at his spot, or (`walk`) out of `from_place`'s door, walking to it. Off the book.
func _bring(p: Dictionary, walk: bool, from_place := &"", from_at := Vector3.INF) -> HumanBody:
	var id := StringName(p.id)
	var man: HumanBody = vf._waiting.get(id)
	vf._waiting.erase(id)
	if man != null and not is_instance_valid(man):
		man = null
	if man == null:
		man = _make(p)
	var sp := spot_of(p)
	var pf := spot_point(sp) if not sp.is_empty() else [door(home_of(p)), door(home_of(p)) + Vector3.FORWARD]
	var brain := CivilianBrain.new()
	brain.name = "Brain"
	brain.post = pf[0]
	brain.faces = pf[1]
	brain.places = vf.places
	brain.dials = dials_of(p)
	brain.refuges = refuges_of(p)
	brain.fetch = vf.fetch
	brain.bark = vf.bark_for
	if vf.news:
		vf.news.join(brain)
	brain.chores = _chores_for(man, p, sp)
	man.add_child(brain)
	man.move_child(brain, 0)
	var from := door(from_place if from_place != &"" else _book_place(p), p) if from_at == Vector3.INF else from_at
	var at: Vector3 = from if walk else pf[0]
	man.enter(vf.get_parent(), at, HumanBody.yaw_toward(at, pf[0] if walk else pf[1]))
	vf.indoors._put_back(man)
	vf.people[id] = man
	vf.state[id] = &"coming" if walk else &"in"
	vf.book.take(id)
	vf.daybook._log_view(id, "in", at, not walk)
	return man


## What he does at a spot: sat in its chair (SitChore), a player in the band (#799) at his
## instrument, his part sounding, his hands following it (PlayChore); else his block's `do` there
## (SpotChore's kinds: lean, sit, counter, sweep, carry, talk, drink, work; `stand` and anything
## else, a stand with its breaks), townsfolk step 4 (#957).
func _chores_for(man: HumanBody, p: Dictionary, sp: Dictionary, doing := &"") -> Array:
	var chair: KitProp = vf.props.get("chair_" + String(sp.get("chair", "")))
	var sit: SitChore = SitChore.new(man, chair) if chair != null else null
	if p.has("plays") and vf.band != null:
		# The instrument the spot names (#938: the stage's piano on Payday), else his own.
		var inst := String(sp.get("instrument", p.get("instrument", "")))
		return [PlayChore.new(man, vf.band, StringName(p.plays), sit, vf.props.get(inst))]
	if sit != null:
		return [sit]
	if sp.is_empty():
		return []
	if doing == &"":
		doing = _doing_now(p)
	var pf := spot_point(sp)
	var extra := spot_extras(sp)
	var c := SpotChore.new(man, doing if SpotChore.KINDS.has(doing) else &"stand", pf[0], pf[1], extra)
	if c.kind == &"sit" or c.kind == &"doze":
		var seat: KitProp = _street_seat(sp) if sp.has("seat_on") else sp.get("_seat")
		if seat == null or not is_instance_valid(seat):
			c = SpotChore.new(man, &"stand", pf[0], pf[1], extra)
		else:
			c.sit = SitChore.new(man, seat)
	return [c]


## The place on the street's own bench a spot names (`seat_on`: "<kit id>/<place id>", #2154: the bench before the
## jail, art's dressing, built after the folk), or null.
func _street_seat(sp: Dictionary) -> KitProp:
	var want := String(sp.seat_on).split("/")
	for s: Node in vf.get_tree().get_nodes_in_group(&"kit_seats"):
		var k := s as KitPlace
		if k != null and String(k.kit_id) == want[0] and String(k.place_id) == want[1]:
			return k if not k.loose else null
	return null


## His block's `do` now, at a spot (else `stand`).
func _doing_now(p: Dictionary) -> StringName:
	if p.has("post"):
		return StringName(String(p.get("do", "stand")))
	var b := vf.daybook.block_now(p, vf.daybook.hour())
	return StringName(String(b.get("do", "stand"))) if b.has("at") else &"stand"


## A spot's data for its chore, with its points worked out: `top` (the bar's top before a man behind
## it or at it), `to_at` (where a carry's pile goes: `to` [a, b] on the spot's lot).
func spot_extras(sp: Dictionary) -> Dictionary:
	var out := sp.duplicate()
	out.erase("_seat")
	if (sp.has("behind") or sp.has("at_bar")) and vf.props.has(String(sp.get("behind", sp.get("at_bar", "bar")))):
		out["top"] = top_point(String(sp.get("behind", sp.get("at_bar", "bar"))), float(sp.get("along", 0.0)), [0.0, 0.0])
	if sp.get("bar_top", false) and vf.props.has("bar"):
		# A use point at saloon B's bar (#1230): the top before him, a hand over its edge.
		var pf := spot_point(sp)
		var ahead: Vector3 = pf[1] - pf[0]
		ahead.y = 0.0
		var top: Vector3 = (pf[0] as Vector3) + ahead.normalized() * float(sp.get("reach", 0.5))
		top.y = top_point("bar", 0.0, [0.0, 0.0]).y
		out["top"] = top
	if sp.has("lot") and sp.has("top_at"):  # (what's before him to lean on or look into: [along, out, up off the walk], #2154)
		var ta: Array = sp.top_at
		out["top"] = lot_point(String(sp.lot), float(ta[0]), float(ta[1]), float(ta[2]))
		out["into"] = out.top
	if sp.has("lot") and sp.has("to"):
		var to: Array = sp.to
		out["to_at"] = lot_point(String(sp.lot), float(to[0]), float(to[1]), 0.05)
	return out


## The seats the street's `sit` spots name (`seat`: a kit prop, the chair), stood on the spot
## facing its `faces` (townsfolk step 4). Kept on the spot (`_seat`) for its sitter.
func _build_seats() -> void:
	for k: String in vf.data.get("spots", {}):
		if not vf.data.spots[k] is Dictionary:
			continue
		var sp: Dictionary = vf.data.spots[k]
		if not sp.has("seat") or not sp.has("lot") or not PropKit.has(StringName(String(sp.seat))):
			continue
		var at_a: Array = sp.at
		var at := lot_point(String(sp.lot), float(at_a[0]), float(at_a[1]))
		var fa: Array = sp.get("faces", [float(at_a[0]), float(at_a[1]) - 6.0])
		var f := lot_point(String(sp.lot), float(fa[0]), float(fa[1])) - at
		var seat := PropKit.make(StringName(String(sp.seat)))
		seat.name = "FolkSeat_%s" % k
		seat.transform = Transform3D(Basis(Vector3.UP, atan2(f.x, f.z)), at)
		vf.add_child(seat)
		vf.props["seat_" + k] = seat
		sp["_seat"] = seat


## Out of town or indoors: up from his chair and off to his door (`walk`), or gone at once (onto the
## book there).
func _send_off(id: StringName, walk: bool) -> void:
	var man: HumanBody = vf.people.get(id)
	if man == null or not is_instance_valid(man):
		vf.people.erase(id)
		vf.state[id] = &"out"
		return
	if not man.physiology.alive:
		vf.state[id] = &"dead"  # his body stays where it lies (No Law: Earl's, #773)
		return
	if man.dragged_by != null:
		return  # carried or dragged (PlayerCarry, #1081): with whoever has him, not off home
	var p := _person(id)
	if not vf._going_to.has(id):
		vf._going_to[id] = [_going_place(p), _doing_at(p, _going_place(p))]
	var brain := man.get_node_or_null(^"Brain") as CivilianBrain
	if not walk or brain == null or man.limp:
		_gone(id, true)
		return
	_stand_up(brain)
	brain.go_to(way_out(p))
	vf.state[id] = &"going"
	vf._going_for[id] = 0.0


## The same spot, another block: if it does something else there (stand, then lean), the new chore.
func _new_doing(man: HumanBody, brain: CivilianBrain, p: Dictionary, b: Dictionary) -> void:
	var doing := StringName(String(b.get("do", "stand")))
	for c: RefCounted in brain.chores:
		if c is SpotChore and (c as SpotChore).kind == (doing if SpotChore.KINDS.has(doing) else &"stand"):
			return
		if not c is SpotChore:
			return  # (a chair's or a player's: as it was)
	_stand_up(brain)
	brain.chores = _chores_for(man, p, spot_of(p), doing)
	brain.chore = null


func _stand_up(brain: CivilianBrain) -> void:
	for c: RefCounted in brain.chores:
		if c is SitChore:
			(c as SitChore).wanted = false
		elif c is SpotChore:
			(c as SpotChore).leave()


## What he does in at `place` by his day: the next block there's, else home.
func _doing_at(p: Dictionary, place: StringName) -> StringName:
	if p.has("day"):
		var b := vf.daybook.block_now(p, vf.daybook.hour())
		if b.has("in") and StringName(String(b.in)) == place:
			return StringName(String(b.get("do", "home")))
	return &"home"


## Out of the world: in at the door he was going to (onto the book), or (an act's man, the dead)
## just gone. `cut`: the clock jumped (he's not watched going).
func _gone(id: StringName, cut := false) -> void:
	var man: HumanBody = vf.people.get(id)
	if man != null and is_instance_valid(man) and man.dragged_by != null:
		return  # carried or dragged (PlayerCarry, #1081): he stays with whoever has him, seen or not
	vf.people.erase(id)
	vf.state[id] = &"out"
	vf._going_for.erase(id)
	vf._at_door.erase(id)
	vf._walk_from.erase(id)
	var to: Array = vf._going_to.get(id, [])
	vf._going_to.erase(id)
	var p := _person(id)
	if p.has("day") and (man == null or not is_instance_valid(man) or man.physiology.alive):
		var place: StringName = StringName(to[0]) if not to.is_empty() else _going_place(p)
		vf.book.put(id, place, StringName(to[1]) if not to.is_empty() else _doing_at(p, place))
	if man != null and is_instance_valid(man):
		vf.daybook._log_view(id, "out", man.global_position, cut)
		if p.has("day"):
			vf.indoors._keep(id, man)
		var brain := man.get_node_or_null(^"Brain") as CivilianBrain
		if brain:
			for c: RefCounted in brain.chores:
				if c is SitChore and (c as SitChore).chair and is_instance_valid((c as SitChore).chair):
					Seating.stand_up(man, (c as SitChore).chair)
				elif c is SpotChore:
					(c as SpotChore).leave()
					var sc: SitChore = (c as SpotChore).sit
					if sc and sc.chair and is_instance_valid(sc.chair):
						Seating.stand_up(man, sc.chair)
		# (Out of his name first: brought again this frame, the new body takes it, not an @Node3D@ one
		# the save would see as another man.)
		man.name = String(man.name) + "_gone"
		man.queue_free()


# --- The acts' men and No Law's murder -----------------------------------------------------------

## An act's man (`act` in the data, no hours) into the world at `at`, facing `faces`: no brain, the
## act moves him. Null if he isn't one or he's out already. A day man (the doctor, #1095: one man,
## in by the town's book, in every scene) is taken off his day the same way (`seize`).
func take(id: StringName, at: Vector3, faces: Vector3) -> HumanBody:
	var p := _person(id)
	if not p.is_empty() and not p.has("act"):
		return seize(id, at, faces)
	if p.is_empty() or not p.has("act"):
		return null
	if vf.people.has(id) and is_instance_valid(vf.people[id]):
		return _take_live(id, at, faces)
	var man: HumanBody = vf._waiting.get(id)
	vf._waiting.erase(id)
	if man == null or not is_instance_valid(man):
		man = _make(p)
	man.enter(vf.get_parent(), at, HumanBody.yaw_toward(at, faces))
	vf.people[id] = man
	vf.state[id] = &"act"
	return man


## An act's man already in the world and no act's now (#2016: a save marks the last scene's men `in`,
## FolkSave.load_dict; the widow at Doc's on Day 3's Continue was "no wife" at her husband's grave):
## handed to the scene where he is, moved to `at` as `seize` moves a day man. Null if an act has him, or
## he's dead or down.
func _take_live(id: StringName, at: Vector3, faces: Vector3) -> HumanBody:
	var man: HumanBody = vf.people[id]
	if vf.state.get(id) in [&"act", &"dead"] or vf.gone_for_good.has(id) or not man.physiology.alive or man.limp:
		return null
	vf._going_for.erase(id)
	vf._going_to.erase(id)
	vf._due.erase(id)
	vf.kept_out.erase(id)
	if vf.fetch:
		vf.fetch.drop_calls(man)
	_strip_brain(man)
	man.set_pose(&"stand")
	man.global_position = at
	man.rotation.y = HumanBody.yaw_toward(at, faces)
	vf.state[id] = &"act"
	return man


## A day man taken off his day for an act (#1095: the doctor in SheriffDies, No Justice's office, the
## funeral): from the book (borrowed) or, out in the world already, his brain taken off him and moved
## to `at`. Null if he's dead, gone or an act has him.
func seize(id: StringName, at: Vector3, faces: Vector3) -> HumanBody:
	var p := _person(id)
	if p.is_empty() or p.has("act") or vf.gone_for_good.has(id) or vf.state.get(id) in [&"dead", &"act"]:
		return null
	var man := folk_man(id)
	if man == null:
		man = borrow(id, at, faces)
		if man == null and not vf._waiting.has(id) and vf.state.get(id, &"out") == &"out":
			man = _make(p)
			man.enter(vf.get_parent(), at, HumanBody.yaw_toward(at, faces))
			vf.indoors._put_back(man)
			vf.people[id] = man
			vf.state[id] = &"act"
		if man != null:
			vf.book.take(id)
		return man
	if not man.physiology.alive or man.limp:
		return null
	vf._going_for.erase(id)
	vf._going_to.erase(id)
	vf._due.erase(id)
	vf.kept_out.erase(id)
	if vf.fetch:
		vf.fetch.drop_calls(man)
	_strip_brain(man)
	man.set_pose(&"stand")
	man.global_position = at
	man.rotation.y = HumanBody.yaw_toward(at, faces)
	vf.state[id] = &"act"
	vf.book.take(id)
	return man


static func _strip_brain(man: HumanBody) -> void:
	for n: String in ["Brain", "Senses"]:
		var c := man.get_node_or_null(NodePath(n))
		if c:
			man.remove_child(c)
			c.free()


## An act's man out of the world (he's walked off). A day man goes back to his day (`give_back`).
func release(id: StringName) -> void:
	var man: HumanBody = vf.people.get(id)
	if man != null and is_instance_valid(man) and man.dragged_by != null:
		return  # carried or dragged (#1081): not out of the world off someone's shoulder
	var p := _person(id)
	if not p.is_empty() and not p.has("act"):
		give_back(id)
		return
	vf.people.erase(id)
	vf.state[id] = &"out"
	if man != null and is_instance_valid(man):
		man.queue_free()


## A day man who's on the book now (the night's barkeep, by day), for an act: into the world
## at `at` as `take` does (no brain). Null if he's in town, dead or gone.
func borrow(id: StringName, at: Vector3, faces: Vector3) -> HumanBody:
	var p := _person(id)
	var man: HumanBody = vf._waiting.get(id)
	if p.is_empty() or p.has("act") or vf.gone_for_good.has(id) or vf.state.get(id, &"out") != &"out" \
			or man == null or not is_instance_valid(man):
		return null
	vf._waiting.erase(id)
	man.enter(vf.get_parent(), at, HumanBody.yaw_toward(at, faces))
	vf.indoors._put_back(man)
	vf.people[id] = man
	vf.state[id] = &"act"
	return man


## An act's man (taken or borrowed) out of the world and back to wait, as he was built (not freed:
## his hours, or the next act, bring him in with no long frame). The act's brain goes; a dead man
## stays where he lies.
func give_back(id: StringName) -> void:
	vf.lends.erase(id)
	var man: HumanBody = vf.people.get(id)
	if man == null or not is_instance_valid(man):
		vf.people.erase(id)
		vf.state[id] = &"out"
		return
	if not man.physiology.alive or man.limp:
		vf.state[id] = &"dead"
		return
	vf.people.erase(id)
	vf.state[id] = &"out"
	_strip_brain(man)
	man.set_pose(&"stand")
	if man.get_parent():
		man.get_parent().remove_child(man)
	vf._waiting[id] = man
	if not _person(id).has("act"):
		vf._key[id] = ""  # a day man: his block anew, so a block out in town brings him out again


## Up and away for the rest of his block (an act's: No Law's drifter and miner after the shot): he
## walks home and isn't brought back till his day moves on to another block.
func send_off(id: StringName) -> void:
	if not vf.state.get(id, &"out") in [&"coming", &"in"]:
		return
	vf.kept_out[id] = vf._key.get(id, "")
	_send_off(id, true)


## Lend an act's man back to the town (#1106): off the act's set and on the book in his own rooms
## (`home`), as a day man indoors, the act told (`lends`); from there the town has him (the doctor
## answers his door and comes out of it, as any day). True if he was the act's to lend.
func lend(id: StringName) -> bool:
	var man := folk_man(id)
	var p := _person(id)
	if man == null or p.is_empty() or p.has("act") or vf.state.get(id) != &"act" or not man.physiology.alive or man.limp:
		return false
	var told: Callable = vf.lends.get(id, Callable())
	vf.lends.erase(id)
	if told.is_valid():
		told.call(id)
	give_back(id)
	vf.book.put(id, home_of(p), _doing_at(p, home_of(p)))
	return true


## Where a runner finds the doctor (FetchHelp): his body if he's out in the world, else his door if
## the book has him indoors in town; {} if there's no doctor to fetch (dead, gone, an act has him,
## the dying sheriff's scene has the doctor's house).
func doctor_where() -> Dictionary:
	var id := FetchHelp.DOCTOR
	var p := _person(id)
	if p.is_empty() or vf.gone_for_good.has(id) or vf.state.get(id) in [&"dead", &"act"]:
		return {}
	if vf.sheriff_scene != null and is_instance_valid(vf.sheriff_scene) and not vf.sheriff_scene.done:
		return {}
	var man := folk_man(id)
	if man != null and man.physiology.alive:
		return {"at": man.global_position, "man": man}
	if man != null:
		return {}
	var r := vf.book.row(id)
	if r.is_empty() or not vf.places.has(StringName(r.in)):
		return {}
	return {"at": door(StringName(r.in), p), "man": null}


## Called out of his day (the doctor to a man down): out of his door if he's in (seen or not: he's
## needed), his day held (`called`) till `call_over`. `from_inside`: he starts a step in past his door and
## walks out through it (#1845; a shop's keeper has his walk to the door timed already, `door_walk_s`).
## His body, or null.
func call_out(id: StringName, from_inside := false) -> HumanBody:
	var p := _person(id)
	if p.is_empty() or vf.state.get(id) in [&"dead", &"act"] or vf.gone_for_good.has(id):
		return null
	var man := folk_man(id)
	if man == null:
		var place := _book_place(p)
		man = _bring(p, true, place, inside_door(place) if from_inside else Vector3.INF)
	vf._going_for.erase(id)
	vf._going_to.erase(id)
	vf.kept_out.erase(id)
	vf.state[id] = &"called"
	return man


## A step inside `place`'s door (past its leaf, on its floor), where a man called out of it starts
## (#1845: the doctor popped up on his doorstep at Earl's knock; now he walks out through the door, seen
## coming). INF where the place has no building (he comes from its door point as before).
func inside_door(place: StringName) -> Vector3:
	var bs: Variant = vf.get_parent().get(&"buildings") if vf.get_parent() else null
	var b: Node3D = (bs as Dictionary).get(String(place)) if bs is Dictionary else null
	if b == null or not is_instance_valid(b) or not vf.places.has(place):
		return Vector3.INF
	var into := b.global_basis.z
	into.y = 0.0
	if into.length() <= 0.01:
		return Vector3.INF
	into = into.normalized()
	var d := vf.places.at(place)
	var at := d + into * (vf.indoors._leaf_depth(place, b, into) + INSIDE_DOOR_M)
	at.y = vf.floor_under(at.x, at.z, d.y + 1.0)
	return at


## How far in past its door's leaf a man called out of a building starts (m).
const INSIDE_DOOR_M := 1.6


## Done with what he was called for: back to his day (to wherever its block has him, walking).
func call_over(id: StringName) -> void:
	if vf.state.get(id) != &"called":
		return
	vf.state[id] = &"in"
	vf._key[id] = ""  # his block anew: he walks to it


## The folk man by id in the world, or null.
func folk_man(id: StringName) -> HumanBody:
	var m: HumanBody = vf.people.get(id)
	if m == null and vf.happen != null and TownStrangers.is_one(id):
		return vf.happen.strangers.man(id)  # (in town for the evening, #2279)
	return m if m != null and is_instance_valid(m) else null


## Who's where, for the bridge and the tests: {id: {state, at, seated, from_post, block, book}}, and
## the town's day (`_day`: its number, kind, the lit windows and smoke).
func report() -> Dictionary:
	var out := {}
	for p: Dictionary in vf.data.people:
		var id := StringName(p.id)
		var man: HumanBody = vf.people.get(id)
		var d := {"state": String(vf.state.get(id, &"out"))}
		if p.has("day"):
			var b := vf.daybook.block_now(p, vf.daybook.hour())
			d["block"] = "%s %s %s" % [b.get("from", ""), "at " + str(b.at) if b.has("at") else "in " + String(b.get("in", "")), b.get("do", "")]
			if vf.book.has(id):
				d["book"] = vf.book.report()[String(id)]
		if man != null and is_instance_valid(man) and p.has("act"):
			d["at"] = [snappedf(man.global_position.x, 0.01), snappedf(man.global_position.y, 0.01), snappedf(man.global_position.z, 0.01)]
			d["alive"] = man.physiology.alive
		elif man != null and is_instance_valid(man):
			var post: Vector3 = post_of(p)[0]
			d["at"] = [snappedf(man.global_position.x, 0.01), snappedf(man.global_position.y, 0.01), snappedf(man.global_position.z, 0.01)]
			d["from_post"] = snappedf(Vector2(man.global_position.x - post.x, man.global_position.z - post.z).length(), 0.01)
			var chair: KitProp = vf.props.get("chair_" + String(spot_of(p).get("chair", "")))
			d["seated"] = chair != null and chair.seated == man
			d["alive"] = man.physiology.alive
		out[String(id)] = d
	out["_day"] = {"day": vf.daybook.town_day(), "kind": String(vf.daybook.day_kind(vf.daybook.town_day())), "shows": vf.lights.report() if vf.lights else {}}
	return out
