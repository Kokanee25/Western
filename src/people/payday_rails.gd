class_name PaydayRails
extends RefCounted
## Payday's short rails (#2154, Main Street's quirks): on a payday evening more horses come than there's rail. The
## free stalls go first, then the late men tie up at what's left: an awning's post, the store's dock, a wagon's
## wheel (config/quirks.json `payday.late`, each by its hour). A horse left for hours at a walk leaves what horses
## leave on its edge, and the storekeeper minds it: he says so at the time, and sweeps it off his dock on Monday.
##
## Nobody rides in to do it: a horse is there once you've looked away (ValleyFolk.seen), and gone the same way once
## the men have gone home (`until_h`, or the hours slept through). What's on the walks stays till it's swept.

var q: TownQuirks
## The late men's horses: {at: its entry, horse, day}.
var horses: Array = []
## What they've left: {lot, x, y, z, yaw, node}.
var dung: Array = []
## The storekeeper's Monday: {id, i (the pile he's at), t, chore}.
var sweeping := {}
var _swept_day := -1


func _init(quirks: TownQuirks) -> void:
	q = quirks


func rule() -> Dictionary:
	return q.rule("payday")


func on_now() -> bool:
	var d := q.vf.town_day()
	if not Calendar.is_payday(d):
		return false
	var h := q.vf.hour()
	return h >= float(rule().get("from_h", 17.5)) or h < float(rule().get("until_h", 1.0))


## Hours into the evening (past midnight too).
func _into() -> float:
	var h := q.vf.hour()
	return (h if h > 12.0 else h + 24.0)


func step(dt: float, quiet: bool) -> void:
	var s := q.street()
	if s == null:
		return
	if on_now():
		_tie_up(s)
		_droppings(s)
		if not quiet:
			_storekeeper()
	elif not horses.is_empty():
		for e: Dictionary in horses.duplicate():
			if not is_instance_valid(e.horse) or not q.vf.seen((e.horse as Node3D).global_position + Vector3.UP * 1.2):
				horses.erase(e)
				if is_instance_valid(e.horse):
					s.drop_horse(e.horse)
	if not quiet:
		_monday(dt)


# --- Tying up -------------------------------------------------------------------------------------------

func _tie_up(s: ValleyStreetDressing) -> void:
	for e: Dictionary in rule().get("late", []):
		if _into() < float(e.at_h) or horses.any(func(x: Dictionary) -> bool: return is_same(x.at, e)):
			continue
		var places := stand_for(s, e)
		if places.is_empty():
			continue
		var xf: Transform3D = places[0]
		if q.vf.seen(xf.origin + Vector3.UP * 1.2) or q.vf.seen(xf.origin + Vector3.UP * 0.4):
			continue
		var h := s.add_horse(xf)
		if h == null:
			continue
		h.set_meta(&"not_to_ride", true)  # (his owner's in the saloon)
		h.tie_to(places[1])
		horses.append({"at": e, "horse": h, "day": q.vf.town_day(), "left": 0})
		return  # (one a look)


## Where a late man's horse stands for entry `e` and what he's tied to: [his transform, the tie], [] if there's no
## room (something's there, or a way crosses it).
func stand_for(s: ValleyStreetDressing, e: Dictionary) -> Array:
	if e.has("rail"):
		return _free_stall(s, String(e.rail))
	if e.has("post"):
		return _at_post(s, String(e.post), float(e.get("along", 0.0)))
	if e.has("wheel"):
		return _at_wheel(s, String(e.wheel), float(e.get("x", 0.0)))
	return []


## A stall of that lot's rail nobody's horse is in, nose to it as the rest are.
func _free_stall(s: ValleyStreetDressing, lot: String) -> Array:
	for r in s.rails:
		if not is_instance_valid(r) or not String(r.name).begins_with("Rail_%s_" % lot) or not r.stands():
			continue
		var stall := float(s.data.get("stall_m", 1.7))
		var north := r.global_position.z < 0.0
		for i in floori(r.length / stall):
			var tie := r.to_global(Vector3(stall * (i + 0.5), r.height - 0.02, 0.0))
			var at := Vector3(tie.x, 0.0, tie.z + (1.7 if north else -1.7))
			at.y = s.surface(at.x, at.z)
			var xf := Transform3D(Basis(Vector3.UP, deg_to_rad((-90.0 if north else 90.0) + float((i * 5) % 7) - 3.0)), at)
			if s.horse_fits(xf):
				return [xf, tie]
	return []


## At the awning post nearest `along` on that lot's walk: his head at it on the street side, his quarters swung in
## against the walk's edge, east or west of it as there's room.
func _at_post(s: ValleyStreetDressing, lot: String, along: float) -> Array:
	var post := awning_post(s, lot, along)
	if post == Vector3.INF:
		return []
	var north := post.z < 0.0
	var out := 1.0 if north else -1.0  # (the street's way, in z)
	var edge := (float(s._front) - s.town.walk_depth) * (-1.0 if north else 1.0)
	var turn := deg_to_rad(float(rule().get("quarters_in_deg", 17.0)))
	for way: float in [1.0, -1.0]:
		# His tail end a hand off the edge, his head out from it by the turn, by the post.
		var fwd := Vector3(-way * cos(turn), 0.0, out * sin(turn))
		var rump := Vector3(post.x + way * 2.25, 0.0, edge + out * 0.42)
		var at := rump + fwd * 1.05
		at.y = s.surface(at.x, at.z)
		var xf := Transform3D(Basis(Vector3.UP, atan2(fwd.z, -fwd.x)), at)
		if s.horse_fits(xf):
			return [xf, Vector3(post.x, maxf(post.y, at.y + 1.15), post.z + out * 0.06)]
	return []


## The awning posts' feet on a lot's walk: the one nearest `along` (m east of the lot's x0), a hand's reach up it.
func awning_post(s: ValleyStreetDressing, lot: String, along: float) -> Vector3:
	var x := float(s.layout.lot(lot).get("x0", 0.0)) + along
	var best := Vector3.INF
	for w: Dictionary in s.town.walks:
		var walk := w.node as Structure
		if String(w.id) != lot or walk == null:
			continue
		for m in walk.get_members():
			if m.broken or not String(m.member_id).contains("/awning/post"):
				continue
			var at := m.global_position
			if best == Vector3.INF or absf(at.x - x) < absf(best.x - x):
				best = Vector3(at.x, float(w.top) + 0.35, at.z)
	return best


## At the wheel of a wagon of that kit, the one nearest `x` along the street first: nose to its hub.
func _at_wheel(s: ValleyStreetDressing, kit: String, near_x: float) -> Array:
	var wagons := s.made.filter(func(m: Dictionary) -> bool: return String(m.what) == kit)
	wagons.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf((a.at as Vector3).x - near_x) < absf((b.at as Vector3).x - near_x))
	for m: Dictionary in wagons:
		if String(m.what) != kit or not is_instance_valid(m.node) or (m.node as KitProp).loose:
			continue
		var w := m.node as KitProp
		var box := PropKit.bounds(w.definition)
		for x: float in [box.end.x - 0.7, box.position.x + box.size.x * 0.45]:
			for side: float in [box.end.z, box.position.z]:
				var tie := w.global_transform * Vector3(x, 1.0, side)
				var off := (w.global_basis * Vector3(0.0, 0.0, signf(side))).normalized()
				var at := tie + off * 1.75
				at.y = s.surface(at.x, at.z)
				var fwd := -off
				var xf := Transform3D(Basis(Vector3.UP, atan2(fwd.z, -fwd.x)), at)
				if s.horse_fits(xf):
					return [xf, tie]
	return []


## The horse tied at the store's dock, or null.
func dock_horse() -> Horse:
	for e: Dictionary in horses:
		if String((e.at as Dictionary).get("post", "")) == "general_store" and is_instance_valid(e.horse):
			return e.horse
	return null


# --- What they leave -------------------------------------------------------------------------------------

func _droppings(s: ValleyStreetDressing) -> void:
	for e: Dictionary in horses:
		if not is_instance_valid(e.horse) or not (e.at as Dictionary).has("post"):
			continue
		var stood := _into() - float((e.at as Dictionary).at_h)
		if int(e.left) >= int(rule().get("piles", 2)) or stood < float(rule().get("pile_every_h", 0.8)) * (int(e.left) + 1):
			continue
		var h := e.horse as Horse
		var lot := String((e.at as Dictionary).post)
		var tail := h.to_global(Vector3(1.2, 0.0, 0.0))
		var north := tail.z < 0.0
		var edge := (float(s._front) - s.town.walk_depth) * (-1.0 if north else 1.0)
		# On the planks' edge behind him: a horse swings his quarters about.
		var at := Vector3(tail.x + 0.34 * int(e.left), 0.0, edge + (-0.2 if north else 0.2))
		at.y = s.surface(at.x, at.z)
		if q.vf.seen(at + Vector3.UP * 0.1):
			continue
		e.left = int(e.left) + 1
		_put({"lot": lot, "x": at.x, "y": at.y, "z": at.z, "yaw": fposmod(at.x * 2.7, TAU)})
		return


func _put(d: Dictionary) -> void:
	var s := q.street()
	if s == null:
		return
	var p := PropKit.spawn(&"horse_droppings", StringName("payday_dung_%d_%d" % [roundi(float(d.x) * 100.0), roundi(float(d.z) * 100.0)]))
	p.rests = true
	s.add_child(p)
	p.global_transform = Transform3D(Basis(Vector3.UP, float(d.yaw)), Vector3(float(d.x), float(d.y), float(d.z)))
	d["node"] = p
	dung.append(d)


func dung_at(lot: String) -> Array:
	return dung.filter(func(d: Dictionary) -> bool: return String(d.lot) == lot and is_instance_valid(d.get("node")))


# --- The storekeeper ---------------------------------------------------------------------------------------

func keeper() -> StringName:
	return StringName(String(rule().get("keeper", "storekeeper")))


## Out on his walk with a horse at his dock post: he's seen it before.
func _storekeeper() -> void:
	var h := dock_horse()
	if h == null or not q.in_earshot(h.global_position) or not q._due("dock", float(rule().get("again_s", 600.0))):
		return
	var man := q.by(keeper(), h.global_position, float(rule().get("sees_m", 14.0)))
	if man == null:
		return
	if q.say(man, "quirk.dock"):
		q._said["dock"] = q.vf._ran
		man.face(h.global_position + Vector3.UP * 1.3)


## Monday morning: out with the broom to each pile on his dock, off it into the street, swearing.
func _monday(dt: float) -> void:
	var day := q.vf.town_day()
	var h := q.vf.hour()
	if sweeping.is_empty():
		var hours: Array = rule().get("sweep_h", [6.0, 11.5])
		if Calendar.weekday(day) != int(rule().get("sweep_day", 1)):
			return
		# (The other walks': their own men's Monday, out of sight.)
		if h >= float(hours[1]):
			for d: Dictionary in dung.duplicate():
				if not is_instance_valid(d.node) or not q.vf.seen((d.node as Node3D).global_position):
					_clear(d)
			return
		if _swept_day == day or h < float(hours[0]) or dung_at("general_store").is_empty():
			return
		if q.vf.state.get(keeper()) not in [&"in", &"out"]:
			return
		var man := q.vf.call_out(keeper())
		if man == null:
			return
		sweeping = {"id": keeper(), "t": 0.0, "day": day}
		_next_pile(man)
		return
	var man := q.vf.folk_man(sweeping.id)
	sweeping.t = float(sweeping.t) + dt
	if man == null or not man.physiology.is_conscious() or q.vf.state.get(sweeping.id) != &"called" or float(sweeping.t) > 120.0:
		_done()
		return
	var c := sweeping.get("chore") as SpotChore
	if c == null or not c.busy():
		return
	sweeping["at"] = float(sweeping.get("at", 0.0)) + dt
	if not sweeping.get("swore", false) and float(sweeping.at) > 2.0:
		sweeping["swore"] = true
		q.say(man, "quirk.dock.sweep")
	if float(sweeping.at) < float(rule().get("sweep_s", 7.0)):
		return
	# Off the edge with it: a shove of the broom, and it drops in the street.
	var d: Dictionary = sweeping.pile
	if is_instance_valid(d.node):
		var out := Vector3(0.0, 0.0, 1.0 if float(d.z) < 0.0 else -1.0)
		(d.node as KitProp).go_loose(out * 1.8 + Vector3.UP * 0.6)
	dung.erase(d)
	_next_pile(man)


func _next_pile(man: HumanBody) -> void:
	var brain := man.get_node_or_null(^"Brain") as CivilianBrain
	var left := dung_at("general_store")
	var was := sweeping.get("chore") as SpotChore
	if was != null:
		was.leave()
	if left.is_empty() or brain == null:
		_done()
		return
	var d: Dictionary = left[0]
	var to := Vector3(float(d.x), float(d.y) + 0.05, float(d.z))
	var inward := Vector3(0.0, 0.0, -1.0 if float(d.z) < 0.0 else 1.0)
	var post := to + inward * 0.75
	for old: RefCounted in brain.chores:
		if old is SpotChore:
			(old as SpotChore).leave()
	var c := SpotChore.new(man, &"sweep", post, to - inward * 3.0 + Vector3.UP, {"reach": 0.3})
	brain.chores = [c]
	brain.chore = null
	brain.go_to(post, to - inward * 3.0 + Vector3.UP)
	sweeping["pile"] = d
	sweeping["chore"] = c
	sweeping["at"] = 0.0
	sweeping["t"] = 0.0


func _done() -> void:
	var c := sweeping.get("chore") as SpotChore
	if c != null:
		c.leave()
	_swept_day = int(sweeping.get("day", -1))
	q.vf.call_over(sweeping.id)
	sweeping = {}


func _clear(d: Dictionary) -> void:
	dung.erase(d)
	if is_instance_valid(d.get("node")):
		(d.node as Node).queue_free()


# --- Saved ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"swept": _swept_day, "dung": dung.map(func(d: Dictionary) -> Dictionary:
		return {"lot": d.lot, "x": d.x, "y": d.y, "z": d.z, "yaw": d.yaw})}


func from_dict(d: Dictionary) -> void:
	_swept_day = int(d.get("swept", -1))
	for x: Dictionary in dung.duplicate():
		_clear(x)
	for x: Dictionary in d.get("dung", []):
		_put.call_deferred(x.duplicate())  # (the street's dressed after the folk)
