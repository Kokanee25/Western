class_name FolkIndoors
extends RefCounted
## ValleyFolk's indoors (#1365, split from valley_folk.gd, moves only): doors and who's behind them.
## Door points and leaves, knocks and the shops that answer them, damage heard indoors, the hurt
## man by a door, taken in at the doctor's, the dead laid out, and the kept (`kept`: men hurt
## indoors, their wounds run on to the clock, died indoors).

## The town's people it works for: the node others call, which holds the state.
var vf: ValleyFolk


func _init(folk: ValleyFolk) -> void:
	vf = folk


# --- Doors banged on (PlayerKnock, #1057) -----------------------------------------------------------

## Every place someone lives or goes in at (homes and their day's `in`), with a door point.
func door_places() -> Array[StringName]:
	if not vf._door_places.is_empty():
		return vf._door_places
	var out: Array[StringName] = []
	for p: Dictionary in vf.data.people:
		var names: Array = [String(p.get("home", ""))]
		for k: String in ["day", "sunday"]:
			for b: Variant in p.get(k, []):
				if b is Dictionary and (b as Dictionary).has("in"):
					names.append(String(b["in"]))
		for n: String in names:
			var pn := StringName(n)
			if n != "" and vf.places.has(pn) and not out.has(pn):
				out.append(pn)
	vf._door_places = out
	return out


## The door you're at (PlayerKnock): the nearest door point within `reach` (flat, a storey's height)
## in front of you; {} if none.
func door_near(at: Vector3, fwd: Vector3, reach: float) -> Dictionary:
	var best := {}
	var best_d := reach
	for pn: StringName in door_places():
		if no_knock(pn):
			continue
		var d_at := vf.places.at(pn)
		var to := d_at - at
		if absf(to.y) > 1.6:
			continue
		to.y = 0.0
		# Its leaf (#1213: in the store's recess, 1.2 m in from the point; at its glass the point's
		# behind you): near and in front of you, either.
		var leaf := _leaf_point(pn)
		var to_leaf := leaf - at
		to_leaf.y = 0.0
		var d := minf(to.length(), to_leaf.length())
		if d > best_d:
			continue
		if d > 0.6 and fwd.length() > 0.01 and _off_ahead(fwd, to) and _off_ahead(fwd, to_leaf):
			continue
		if past_door(pn, at):
			continue  # in at it already (#1095: the prompt showed in the doorway)
		best = {"place": pn, "at": d_at}
		best_d = d
	if not best.is_empty():
		# Worth banging on (#1095): someone in on the book, or a hurt man by it to bring in.
		best["heard"] = not vf.book.inside(best.place).is_empty()
		best["hurt"] = not best.heard and hurt_by_door(best.place, null) != null
	return best


## A place with no door to bang on (#1095: the saloon's set is its open yard): `no_knock` in the data.
func no_knock(place: StringName) -> bool:
	return (vf.data.get("no_knock", []) as Array).has(String(place))


## In past `place`'s door point (its building's way in, +z in the valley's spec buildings) by more
## than `PAST_DOOR` m: in the doorway or the room, not at the door.
func past_door(place: StringName, at: Vector3) -> bool:
	var bs: Variant = vf.get_parent().get(&"buildings") if vf.get_parent() else null
	var b: Node3D = (bs as Dictionary).get(String(place)) if bs is Dictionary else null
	if b == null or not is_instance_valid(b):
		return false
	var into := b.global_basis.z
	into.y = 0.0
	if into.length() <= 0.01:
		return false
	into = into.normalized()
	var off := at - vf.places.at(place)
	off.y = 0.0
	return off.dot(into) > maxf(ValleyFolk.PAST_DOOR, _leaf_depth(place, b, into) + ValleyFolk.PAST_LEAF)


## How far in from `place`'s door point its door's leaf hangs (m along `into`): a door in a recess (the
## store's, 1.2 m back from its front, #1213: at its glass you were "past the door" and E shoved and
## broke it) is further in than the point out on the walk. The nearest door member (kind `door`, or a
## piece of an `entry_leaf`) within `LEAF_NEAR` of the point; 0 if none. Found once a place.
func _leaf_depth(place: StringName, b: Node3D, into: Vector3) -> float:
	if vf._leaf.has(place):
		return vf._leaf[place]
	var p0 := vf.places.at(place)
	var best := 0.0
	var best_d := ValleyFolk.LEAF_NEAR
	for n: Node in b.find_children("*", "StructureMember", true, false):
		var m := n as StructureMember
		if m.kind != &"door" and not String(m.member_id).contains("entry_leaf"):
			continue
		var off := m.global_position - p0
		off.y = 0.0
		var d := off.length()
		if d < best_d:
			best_d = d
			best = off.dot(into)
	vf._leaf[place] = best
	return best


## `place`'s door leaf on the ground (its door point moved in by `_leaf_depth`); the point if none.
func _leaf_point(place: StringName) -> Vector3:
	var p0 := vf.places.at(place)
	var bs: Variant = vf.get_parent().get(&"buildings") if vf.get_parent() else null
	var b: Node3D = (bs as Dictionary).get(String(place)) if bs is Dictionary else null
	if b == null or not is_instance_valid(b):
		return p0
	var into := b.global_basis.z
	into.y = 0.0
	if into.length() <= 0.01:
		return p0
	into = into.normalized()
	return p0 + into * _leaf_depth(place, b, into)


## More than 75 degrees off straight ahead (or right at it: not).
static func _off_ahead(fwd: Vector3, to: Vector3) -> bool:
	return to.length() > 0.6 and rad_to_deg(fwd.angle_to(to.normalized())) > 75.0


## A bang on `place`'s door: whoever the book has inside hears it (their ids), and it's told
## (`knocked`) for an act to answer. None does: at the doctor's, the town answers it (FetchHelp:
## the doctor out to any hurt man by his door, #1095).
func knock(place: StringName, by: Node, at: Vector3) -> Array:
	var inside: Array = []
	for id: StringName in vf.book.inside(place):
		inside.append(id)
	vf.knocks.append([Engine.get_physics_frames(), place, inside.duplicate()])
	vf.knock_claimed = false
	vf.knocked.emit(place, inside, by, at)
	if not vf.knock_claimed and place == FolkRoster.home_of(vf.roster._person(FetchHelp.DOCTOR)) and vf.fetch != null:
		if vf.state.get(FetchHelp.DOCTOR) == &"act" and vf.lends.has(FetchHelp.DOCTOR) and hurt_by_door(place, by) != null:
			vf.roster.lend(FetchHelp.DOCTOR)  # (#1106) the scene that has him lets him go to the man
		var hurt := hurt_by_door(place, by)
		if hurt != null:
			var said := vf.fetch.at_door(hurt, vf.places.at(place), inside.has(FetchHelp.DOCTOR) or vf.book.inside(place).has(FetchHelp.DOCTOR))
			if said != "" and by is Player and (by as Player).wounds:
				(by as Player).wounds.say(said, 4.0)
	if not vf.knock_claimed:
		_shop_answers(place, by)
	vf.knock_claimed = false
	return inside


## Something of a building's broken by the player (`damage`, #1213: the store's glass broke and its
## keeper, 1.7 m off, talked about the weather): one of its people, the nearest that hears it, has his say
## (his brain's `damage_mine`, glass words only for glass); the others near it look round on their own
## (CivilianBrain). #1677: seven of saloon B's people said the glass and window lines at once for a kicked
## chair: a prop (the deed's target a KitProp) is TownManners' (its chair rows), not the owner's here.
func _on_damage(actor: Node, kind: StringName, target: Node, at: Vector3) -> void:
	if kind != &"damage" or not actor is Player:
		return
	var place := &""
	var best := ValleyFolk.DAMAGE_PLACE_M
	for pn: StringName in door_places():
		var d := Vector2(vf.places.at(pn).x - at.x, vf.places.at(pn).z - at.z).length()
		if d < best:
			best = d
			place = pn
	if vf.room != null and vf.room.inside(at, 0.5):
		place = &"saloon"  # (in saloon B's bar room, whatever its door's distance: its back bar's glass is 12 m in, #1677)
	if place == &"":
		return
	# Small talk still to be said by men near it is dropped (it was picked before the crash).
	var near_it := func(x: Array) -> bool:
		var m: Variant = x[1] if x.size() == 3 else x[0]
		return not (is_instance_valid(m) and m is HumanBody and (m as HumanBody).global_position.distance_to(at) < ValleyFolk.DAMAGE_HEARD_M)
	vf._to_say = vf._to_say.filter(near_it)
	vf._later = vf._later.filter(near_it)
	var owner: HumanBody = null
	var owner_id := &""
	for id: StringName in vf.people:
		var p := vf.roster._person(id)
		var near := vf.roster.folk_man(id)
		if near != null and near.global_position.distance_to(at) < ValleyFolk.DAMAGE_HEARD_M:
			# Not straight back to the weather (the test's keeper: "You'll pay for that", then calico).
			vf._chat_at[id] = vf._ran + ValleyFolk.DAMAGE_QUIET_S
			vf._spoke_at[id] = vf.daybook._talk_clock() + ValleyFolk.DAMAGE_QUIET_S
		if FolkRoster.home_of(p) != place:
			continue
		var man := vf.roster.folk_man(id)
		if man == null or not man.physiology.is_conscious() or man.global_position.distance_to(at) > ValleyFolk.DAMAGE_HEARD_M:
			continue
		if owner == null or man.global_position.distance_to(at) < owner.global_position.distance_to(at):
			owner = man
			owner_id = id
	if owner == null or target is KitProp:
		return
	var br := owner.get_node_or_null(^"Brain") as CivilianBrain
	if br != null:
		br.damaged_mine(at, actor as Node3D, target is StructureMember and (target as StructureMember).kind == &"glass")
	vf.damaged.append([Engine.get_physics_frames(), place, owner_id])


## Is `place` a shop (data `shops`) open now?
func shop_open(place: StringName) -> bool:
	var sh: Dictionary = (vf.data.get("shops", {}) as Dictionary).get(String(place), {})
	return not sh.is_empty() and FolkDayBook.in_hours(vf.daybook.hour(), sh.get("hours", [7.0, 18.0])) and vf.daybook.day_kind(vf.daybook.town_day()) != &"sunday"


## A knock at an open shop with its keeper in: he comes out to the door, facing whoever knocked, and
## says a line by his regard of him.
func _shop_answers(place: StringName, by: Node) -> void:
	if not shop_open(place) or not by is Node3D:
		return
	var sh: Dictionary = vf.data.shops[String(place)]
	var keeper := StringName(String(sh.keeper))
	if vf.answering.has(keeper):
		return
	# In on the book, or out on his own walk by the door (#1184: he stood in the doorway and the knock
	# brought nothing): either way he answers it.
	var by_door: bool = vf.state.get(keeper) == &"in" and vf.roster.folk_man(keeper) != null \
			and vf.roster.folk_man(keeper).global_position.distance_to(vf.places.at(place)) < float(sh.get("by_door_m", 6.0))
	if not vf.book.inside(place).has(keeper) and not by_door:
		return
	if not by_door and vf.coming_to_door.has(keeper):
		return
	var wait := 0.0 if by_door else door_walk_s(place)
	if wait > 0.0:
		# In: he comes from where he is in there (`inside`, his counter), at a walk, and out at the
		# door once he's had time to get to it (#1230: he was at the door the instant you knocked).
		vf.coming_to_door[keeper] = {"shop": place, "by": by, "at": vf._ran + wait}
		return
	_answer_door(keeper, place, by)


## Seconds from the keeper's place inside (`shops.<place>.inside`: a use point of its building, by
## `hall` + `use`) to its door at his walk (`walk_mps`), and `ready_s` to put down what he's at.
func door_walk_s(place: StringName) -> float:
	var sh: Dictionary = (vf.data.get("shops", {}) as Dictionary).get(String(place), {})
	var ins: Dictionary = sh.get("inside", {})
	var from := Vector3.INF
	if ins.has("hall") and ins.has("use"):
		var u := vf.roster.hall_use(String(ins.hall), String(ins.use))
		if not u.is_empty():
			from = u[0]
	if from == Vector3.INF or not vf.places.has(place):
		return 0.0
	var to := vf.places.at(place)
	return float(sh.get("ready_s", 1.5)) + Vector2(from.x - to.x, from.z - to.z).length() / maxf(float(sh.get("walk_mps", 1.2)), 0.1)


## He's out at the door (called out of the book, or from where he stood on his walk) and on to the
## shop's spot facing whoever knocked.
func _answer_door(keeper: StringName, place: StringName, by: Node) -> void:
	var sh: Dictionary = vf.data.shops[String(place)]
	var man := vf.roster.call_out(keeper)
	if man == null:
		return
	var b := man.get_node_or_null(^"Brain") as CivilianBrain
	var pf := vf.roster.spot_point(vf.roster.spot(String(sh.spot)))
	if b != null:
		b.go_to(pf[0], (by as Node3D).global_position + Vector3.UP * 1.5 if is_instance_valid(by) else pf[1])
	vf.answering[keeper] = {"shop": place, "by": by, "t": 0.0, "said": false}


func _answer_step(delta: float) -> void:
	for keeper: StringName in vf.coming_to_door.keys():
		var c: Dictionary = vf.coming_to_door[keeper]
		if vf._ran < float(c.at):
			continue
		vf.coming_to_door.erase(keeper)
		# Still in, the shop still open, whoever knocked still about: out he comes.
		if shop_open(c.shop) and vf.book.inside(c.shop).has(keeper) and is_instance_valid(c.by) and not vf.answering.has(keeper):
			_answer_door(keeper, c.shop, c.by)
	for keeper: StringName in vf.answering.keys():
		var a: Dictionary = vf.answering[keeper]
		var sh: Dictionary = vf.data.shops[String(a.shop)]
		var man := vf.roster.folk_man(keeper)
		a.t = float(a.t) + delta
		if man == null or vf.state.get(keeper) != &"called" or not man.physiology.alive:
			vf.answering.erase(keeper)
			continue
		var by: Node3D = a.by as Node3D if is_instance_valid(a.by) else null
		var b := man.get_node_or_null(^"Brain") as CivilianBrain
		if not a.said and b != null and by != null and man.global_position.distance_to(vf.roster.spot_point(vf.roster.spot(String(sh.spot)))[0]) < 1.2:
			man.face(by.global_position + Vector3.UP * 1.5)
			# The knock's own answer first (#1184: his wary `pass` line, "There's others before you",
			# came with nobody else there), else his line by his regard (a cold man's shut door).
			# (A second knock, the knock's line said today: his "what'll it be", never his counter's
			# "I'm in the middle of something" after he's asked you in: gate 3 run 1.)
			a.said = vf.daybook.bark_for(b, "knock") or vf.daybook.bark_for(b, "knock.wait") or (not vf.barks.said_today(String(keeper), "day.store_open", vf.daybook.town_day()) and vf.daybook.bark_for(b, "pass")) or true
			a.said_t = a.t
		elif a.said and not a.get("again", false) and b != null and by != null \
				and float(a.t) - float(a.get("said_t", 0.0)) > float(sh.get("again_s", 12.0)) \
				and by.global_position.distance_to(man.global_position) < float(sh.get("again_m", 4.0)):
			man.face(by.global_position + Vector3.UP * 1.5)
			vf.daybook.bark_for(b, "knock.wait")  # you've stood there and said nothing: he asks again
			a.again = true
		if float(a.t) > float(sh.get("answer_s", 45.0)) or by == null \
				or by.global_position.distance_to(man.global_position) > float(sh.get("leave_m", 8.0)) and a.said:
			vf.answering.erase(keeper)
			vf.roster.call_over(keeper)


## An act answering the knock it's being told of (in its `knocked` handler): the town leaves it be.
func claim_knock() -> void:
	vf.knock_claimed = true


## The hurt man by `place`'s door (#1095): the one you've got hold of, else the nearest man
## within `DOOR_BODY_M` who's bleeding, down or hurt, alive. Null if none.
func hurt_by_door(place: StringName, by: Node) -> HumanBody:
	var door_at := vf.places.at(place)
	var held: HumanBody = null
	if by is Player and (by as Player).carry != null:
		held = (by as Player).carry.him
	if held != null and is_instance_valid(held) and _hurt(held) \
			and Vector2(FolkDayBook._body_at(held).x - door_at.x, FolkDayBook._body_at(held).z - door_at.z).length() < ValleyFolk.DOOR_BODY_M:
		return held
	var best: HumanBody = null
	var best_d := ValleyFolk.DOOR_BODY_M
	for n: Node in vf.get_tree().get_nodes_in_group(&"people"):
		var m := n as HumanBody
		if m == null or m == by or not _hurt(m) or _in_already(m):
			continue
		var at := FolkDayBook._body_at(m)
		var d := Vector2(at.x - door_at.x, at.z - door_at.z).length()
		if d < best_d:
			best_d = d
			best = m
	return best


## Taken in already (#1526: the road's sheriff on the sick room's cot, day 2's knock took him in again):
## on `taken_in`, or an act's man already past the doctor's door (an act's hurt man outside it, as a
## seized miner by the door, is still the doctor's to take in).
func _in_already(m: HumanBody) -> bool:
	var id := String(m.person_id) if m.person_id != &"" else String(m.name)
	if vf.taken_in.has(id):
		return true
	return m.person_id != &"" and vf.state.get(m.person_id) == &"act" and vf.people.get(m.person_id) == m \
		and vf.past_door(&"doctor", FolkDayBook._body_at(m))


## Alive and hurt: bleeding, blood lost, out cold or a wound on him.
static func _hurt(m: HumanBody) -> bool:
	if m == null or not is_instance_valid(m) or m.physiology == null or not m.physiology.alive:
		return false
	var ph := m.physiology
	return not ph.bleeds.is_empty() or ph.blood_loss() > 0.02 or not ph.is_conscious()
func take_in(man: HumanBody) -> void:
	if man == null or not is_instance_valid(man):
		return
	var you := vf.get_tree().get_first_node_in_group(&"player") as Player
	if you != null and you.carry != null and you.carry.carrying(man):
		you.carry.drop(&"laid")
	if man.dragged_by != null:
		man.dragged_by = null
	var bs: Variant = vf.get_parent().get(&"buildings") if vf.get_parent() else null
	var b: Node3D = (bs as Dictionary).get(FolkRoster.home_of(vf.roster._person(FetchHelp.DOCTOR))) if bs is Dictionary else null
	var room: Array = vf.data.get("doctor_room", [6.7, 0.95, 2.6])
	var to := b.global_transform * Vector3(float(room[0]), float(room[1]), float(room[2])) if b else FolkDayBook._body_at(man)
	var id := man.person_id
	if vf.people.get(id) == man:
		FolkRoster._strip_brain(man)
		vf._going_for.erase(id)
		vf._going_to.erase(id)
		vf.state[id] = &"act"
		vf.book.take(id)
	if man.limp:
		move_body(man, to)
	else:
		man.global_position = to
		man.set_pose(&"on_back")
	vf.taken_in[String(id) if id != &"" else String(man.name)] = {"at": to, "t": Time.get_ticks_msec()}
	if you != null and you.wounds:
		you.wounds.say("The doctor takes him in.", 4.0)


## Lay a dead man out where he is for the night (a body under a sheet: `sheet` a cloth draped over him,
## shaped to his parts as they lie, no collision), moved first to `to` if it's given and you can't see him go.
func lay_out(id: StringName, place: StringName, to := Vector3.INF) -> Node3D:
	var man := vf.roster.folk_man(id)
	if man == null:
		return null
	if to != Vector3.INF:
		move_body(man, to)
	var old: Dictionary = vf.laid.get(id, {})
	if old.get("sheet") != null and is_instance_valid(old.sheet):
		(old.sheet as Node).queue_free()
	var sheet := MeshInstance3D.new()
	sheet.name = "Sheet_%s" % id
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.84, 0.78)
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	sheet.material_override = mat
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	vf.get_parent().add_child(sheet)
	_fit_sheet(man, sheet)
	vf.laid[id] = {"place": String(place), "at": FolkDayBook._body_at(man), "sheet": sheet}
	return sheet


## The sheet over his parts as they lie (#1845: it was a pale box round him, Sean's "white box", him
## inside it): a cloth draped on him, a grid over the ground under him a hand past his outline, each
## point as high as the parts under it reach (each part a dome of SHEET_PART_R, falling off at
## SHEET_FALL a metre of its edge, as cloth hangs off a body to the floor), the floor's height past them.
func _fit_sheet(man: HumanBody, sheet: MeshInstance3D) -> void:
	sheet.mesh = sheet_mesh(man_points(man))
	sheet.global_transform = Transform3D.IDENTITY


## His parts' middles (world).
static func man_points(man: HumanBody) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for n: Variant in man.parts.values():
		pts.append((n as Node3D).global_position)
	return pts


const SHEET_PART_R := 0.13
const SHEET_FALL := 1.6
const SHEET_STEP := 0.06
const SHEET_PAST := 0.3


## The draped sheet over `pts` (world), in world space: along his length (the two points furthest
## apart) and across, the floor a little under his lowest part.
## `past`: how far past his outline it reaches (m); `floor_y`: where it stops falling (default a hand
## under his lowest part): a blanket on a bed (#1872) reaches a little past the mattress and hangs short;
## `length` its length's way (default the two points furthest apart: a bed's corners are a diagonal).
static func sheet_mesh(pts: PackedVector3Array, past := SHEET_PAST, floor_y := NAN, length := Vector3.ZERO) -> ArrayMesh:
	var a := pts[0]
	var b := pts[0]
	var far := -1.0
	if length != Vector3.ZERO:
		b = a + length
	else:
		for p: Vector3 in pts:
			for q: Vector3 in pts:
				var d := Vector2(p.x - q.x, p.z - q.z).length()
				if d > far:
					far = d
					a = p
					b = q
	var along := Vector3(b.x - a.x, 0.0, b.z - a.z)
	along = along.normalized() if along.length() > 0.01 else Vector3.RIGHT
	var across := along.cross(Vector3.UP)
	var lo := INF
	var u0 := INF
	var u1 := -INF
	var v0 := INF
	var v1 := -INF
	for p: Vector3 in pts:
		lo = minf(lo, p.y)
		u0 = minf(u0, p.dot(along))
		u1 = maxf(u1, p.dot(along))
		v0 = minf(v0, p.dot(across))
		v1 = maxf(v1, p.dot(across))
	if is_nan(floor_y):
		floor_y = lo - 0.1
	u0 -= past
	u1 += past
	v0 -= past
	v1 += past
	var nu := maxi(2, ceili((u1 - u0) / SHEET_STEP) + 1)
	var nv := maxi(2, ceili((v1 - v0) / SHEET_STEP) + 1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grid: Array[Vector3] = []
	for i in nu:
		for j in nv:
			var u := lerpf(u0, u1, float(i) / (nu - 1))
			var v := lerpf(v0, v1, float(j) / (nv - 1))
			var at := along * u + across * v
			var h := floor_y + 0.005
			for p: Vector3 in pts:
				var d := Vector2(p.x - at.x, p.z - at.z).length()
				h = maxf(h, p.y + SHEET_PART_R - SHEET_FALL * maxf(d - SHEET_PART_R * 0.6, 0.0))
			grid.append(Vector3(at.x, h, at.z))
	for i in nu - 1:
		for j in nv - 1:
			var p00 := grid[i * nv + j]
			var p10 := grid[(i + 1) * nv + j]
			var p01 := grid[i * nv + j + 1]
			var p11 := grid[(i + 1) * nv + j + 1]
			for q: Vector3 in [p00, p01, p10, p10, p01, p11]:
				st.set_uv(Vector2((q.dot(along) - u0) / 2.0, (q.dot(across) - v0) / 2.0))
				st.add_vertex(q)
	st.generate_normals()
	var mesh := st.commit()
	# Its face up (the winding's the cloth's outside): flipped if the normals came out under it.
	var arr := mesh.surface_get_arrays(0)
	var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var up := 0.0
	for n: Vector3 in normals:
		up += n.y
	if up < 0.0:
		for k in normals.size():
			normals[k] = -normals[k]
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		for k in range(0, verts.size(), 3):
			var t := verts[k + 1]
			verts[k + 1] = verts[k + 2]
			verts[k + 2] = t
			var tn := normals[k + 1]
			normals[k + 1] = normals[k + 2]
			normals[k + 2] = tn
			var tu := uvs[k + 1]
			uvs[k + 1] = uvs[k + 2]
			uvs[k + 2] = tu
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = normals
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_TANGENT] = null
		mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


## A limp body moved whole (every part by the same step) so his pelvis is over `to` and his lowest
## part a little above its height, to settle: done only where nobody sees it (the undertaker's men,
## the doctor overnight). (His ragdoll's parts are his children: each is set, the root left be.)
static func move_body(man: HumanBody, to: Vector3) -> void:
	var from := FolkDayBook._body_at(man)
	var low := INF
	for n: Variant in man.parts.values():
		low = minf(low, (n as Node3D).global_position.y)
	var step := Vector3(to.x - from.x, to.y + 0.12 - low, to.z - from.z)
	var xfs := {}
	for sid: Variant in man.parts:
		xfs[sid] = (man.parts[sid] as Node3D).global_transform.translated(step)
	for sid: Variant in man.parts:
		var rb := man.parts[sid] as Node3D
		rb.global_transform = xfs[sid]
		if rb is RigidBody3D:
			(rb as RigidBody3D).linear_velocity = Vector3.ZERO
			(rb as RigidBody3D).angular_velocity = Vector3.ZERO
			(rb as RigidBody3D).sleeping = false


# --- Hurt men indoors (saving step 3, #1154) ----------------------------------------------------

## Going in (`_gone`): alive and hurt (a wound on him, bleeding, blood lost, out cold), his body's
## state goes on the book; unhurt, nothing (he comes out as made).
func _keep(id: StringName, man: HumanBody) -> void:
	if man.physiology == null or not man.physiology.alive:
		vf.kept.erase(id)
		return
	if man.wounds.is_empty() and not _hurt(man) and man.physiology.wounds == 0:
		return  # (unhurt: as made. A kept man's entry goes only when he's brought, `_put_back`)
	vf.kept[id] = {"body": man.save_dict(), "model": man.body_model, "seed": man.rng_seed,
			"since": vf.daybook._abs_hours(), "up": man.physiology.can_stand()}


## His wounds run on to the clock now, off his body (a Physiology of his made from the book's). Dead
## of them: `_died_in`. True if he's still on the book.
func _run_on(id: StringName, force := false) -> bool:
	var e: Dictionary = vf.kept.get(id, {})
	if e.is_empty():
		return false
	var hrs := minf(vf.daybook._abs_hours() - float(e.since), ValleyFolk.KEPT_RUN_MAX_H)
	if hrs < 0.0:
		e.since = vf.daybook._abs_hours()  # (the clock set back: run on from now)
	if hrs <= 0.0 or hrs < ValleyFolk.KEPT_RUN_H and not force:
		return true
	e.since = vf.daybook._abs_hours()
	var ph := Physiology.new(null, Anatomy.for_model(StringName(e.model)))
	ph.roll_rng.seed = hash(["physiology", int(e.seed), float(e.since)])
	ph.warm()
	ph.from_dict(e.body.physiology)
	ph.pass_time(hrs * ph.tuning.game_hour_seconds)
	e.body.physiology = ph.to_dict()
	e.up = ph.can_stand()
	if not ph.alive:
		_died_in(id, ph.cause_of_death)
		return false
	return true


## Can he come out now (his wounds run on first)? False laid up or dead.
func _can_come_out(id: StringName) -> bool:
	if not _run_on(id):
		return not vf.kept.has(id) and not vf.gone_for_good.has(id)
	return bool(vf.kept[id].up)


## Dead of his wounds indoors: never brought out again (buried), the story told, `died_indoors`.
func _died_in(id: StringName, cause: StringName) -> void:
	var place := vf.roster._book_place(vf.roster._person(id))
	vf.kept.erase(id)
	vf.gone_for_good[id] = true
	vf.state[id] = &"buried"
	vf.book.take(id)
	var nm := String(vf.roster._person(id).get("name", String(id)))
	vf.daybook._story("death." + String(id), "%s, dead of his wounds at %s (%s). Taken to the undertaker's." % [nm, String(place).replace("_", " "), String(cause).replace("_", " ")])
	vf.died_indoors.emit(id, nm)


## A kept man's body put back on him as he's brought (in the world, made unhurt): his wounds, bleeds,
## dressings, holes, his blood; standing where he's brought, not where he went in.
func _put_back(man: HumanBody) -> void:
	var id := man.person_id
	if not vf.kept.has(id) or not _run_on(id, true):
		return
	var d: Dictionary = (vf.kept[id].body as Dictionary).duplicate(true)
	vf.kept.erase(id)
	d["at"] = man.global_transform
	d["limp"] = false
	d["lie"] = {}
	d["gun_dropped"] = false
	man.load_dict(d)
	var brain := man.get_node_or_null(^"Brain") as CivilianBrain
	if brain:
		brain._wounds_seen = man.physiology.injuries()  # (not hurt anew: he's been hurt all night)
		brain._hurt_spent = true


## The clock jumped (a sleep, a ride, you out cold): every kept man's wounds run on to it, so who
## dies in there dies in the night.
func _on_hours_passed(_hours: float, _why: StringName) -> void:
	for id: StringName in vf.kept.keys():
		_run_on(id, true)
