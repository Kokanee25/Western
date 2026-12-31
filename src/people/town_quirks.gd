class_name TownQuirks
extends RefCounted
## Main Street's quirks (#2154; docs/briefs/buildings/main-street-plan.md, "Quirks"): five things wrong with the
## street that people live with. Each is a thing standing in the world with a rule (config/quirks.json); this is
## what watches them, has the people by them say so, and puts back what was knocked over, out of sight.
##
## - **The bakery's fire barrel** (kit `fire_barrel`, PropContents): half full, its top dusty. A man looks in it
##   (you, stood over it looking down; a townsman whose round stops there, SpotChore `peer`) and the baker, if he's
##   by, swears it's full; somebody asks which Monday.
## - **The New Occidental's rail** (HitchingRail `rot`): a shot near a tied horse starts him (Horse.shy); at the
##   rail with the rotten post the one with most of his weight on it hauls back, and the post comes up and he trots
##   off dragging it (HorseBolt). Whoever's it is comes out and finds him gone; the smith had said Tuesday.
## - **The sheriff's bench** (kit `jail_bench`: `places`, `joints`): Sarge sleeps on its east end (SpotChore `doze`)
##   and wakes for whoever stands over him, to say it's taken; he gets up for the sheriff. Two at the west end and
##   it folds.
## - **The undertaker's coffin** on its trestles: stop by it, or lean on it, and he offers.
## - **Payday's short rails**: PaydayRails.
##
## Every line goes through Speech with `needs: {quirk: "<what>"}` (`speech_quirk`: is it still so?), its words the
## town script's (scene `quirk`). While a story scene's on, nobody says a word of it and no horse bolts.

const CONFIG := "res://config/quirks.json"
const LOOK_EVERY := 0.25

var vf: ValleyFolk
var data := {}
var payday: PaydayRails
var _t := 0.0

## The things themselves (found once the street's dressed).
var barrel: KitProp
var bench: KitProp
var coffin: KitProp
var rail: HitchingRail
var _found := false

## What's been knocked over and when (the folk's _abs_hours), by name: put back out of sight (`put_back_h`).
var down := {}
## The town day the barrel was last filled (a fire's lesson, kept a week); -1: nobody has.
var filled_day := -1
## The horse gone with the rail: him, where he stood tied and the rest of his rail's horses with their ties.
var bolted: Horse
var bolt: HorseBolt
var _ties: Array = []  # [horse, his transform tied, his tie]
## Whose horse it was, come out to see: {id, step, t}.
var owner := {}
## How long you've been at each thing (s), and when it was last spoken to (_ran).
var _at := {}
var _said := {}
var _bench_tipped := false
var _tipped_for := -1.0  # s since it went over and nobody's yet said so
## [what, who, line id, text] said (tests).
var log: Array = []


func _init(f: ValleyFolk) -> void:
	vf = f
	data = JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	payday = PaydayRails.new(self)
	Speech.source(&"quirk", speech_quirk)
	Events.shot_fired.connect(_on_shot)
	Events.exploded.connect(_on_exploded)
	Events.shouted.connect(_on_shouted)
	Events.hours_passed.connect(_on_hours)


## Off the bus (the folk freed: the signals would keep this alive).
func stop() -> void:
	for s: Array in [[Events.shot_fired, _on_shot], [Events.exploded, _on_exploded], [Events.shouted, _on_shouted], [Events.hours_passed, _on_hours]]:
		if (s[0] as Signal).is_connected(s[1]):
			(s[0] as Signal).disconnect(s[1])


func rule(what: String) -> Dictionary:
	return data.get(what, {})


func street() -> ValleyStreetDressing:
	var w := vf.get_parent() if vf != null and vf.is_inside_tree() else null
	return w.get(&"street_dress") as ValleyStreetDressing if w != null else null


## The five in the dressed street (one a region leaves out is null).
func find() -> void:
	var s := street()
	if s == null:
		return
	_found = true
	for m: Dictionary in s.made:
		match String(m.what):
			"fire_barrel":
				barrel = m.node
			"jail_bench":
				bench = m.node
			"coffin_pine":
				coffin = m.node
	for r in s.rails:
		if not r.rot.is_empty():
			rail = r


func player() -> Player:
	return vf.get_tree().get_first_node_in_group(&"player") as Player if vf.is_inside_tree() else null


# --- Is it so? (Speech's need `quirk`) --------------------------------------------------------------

func speech_quirk(want: Variant, _speaker: Node, _opts: Dictionary) -> bool:
	return holds(String(want))


func holds(what: String) -> bool:
	match what:
		"barrel_low":  # he says he filled it Monday: it isn't full, and it isn't Monday
			return _whole(barrel) and barrel.contents.litres < barrel.contents.capacity * 0.75 and Calendar.weekday(vf.town_day()) != 1
		"rail_rotten":
			return rail != null and is_instance_valid(rail)  # (never mended: propped up again with the same post)
		"horse_gone":
			return bolted != null and is_instance_valid(bolted) and rail != null and not rail.stands() \
					and bolted.global_position.distance_to(rail.global_position) > 12.0
		"sarge_on_bench":
			return _whole(bench) and _sarge_place() != null
		"bench_end_free":
			return _whole(bench) and bench.place(&"west").seated == null
		"bench_down":
			return bench != null and is_instance_valid(bench) and bench.loose
		"coffin_out":
			return _whole(coffin)
		"horse_on_dock":
			return payday.dock_horse() != null
		"dock_fouled":
			return not payday.dung_at("general_store").is_empty()
	return false


static func _whole(p: KitProp) -> bool:
	return p != null and is_instance_valid(p) and not p.loose


# --- The step ----------------------------------------------------------------------------------------

func step(delta: float) -> void:
	_t += delta
	if _t < LOOK_EVERY:
		return
	var dt := _t
	_t = 0.0
	if not _found:
		find()
		if not _found:
			return
	var quiet := vf._story_on()
	var p := player()
	_bench_step(dt, p, quiet)
	if not quiet:
		_barrel_step(dt, p)
		_coffin_step(dt, p)
		_owner_step(dt)
	payday.step(dt, quiet)
	_put_back()


## Near enough to hear it: a line's said once a day, not to an empty street.
func in_earshot(at: Vector3) -> bool:
	var p := player()
	return p != null and p.is_inside_tree() and p.global_position.distance_to(at) < float(data.get("heard_m", 30.0))


## Seconds `on` has held at `what` (0 once it doesn't).
func _held(what: String, on: bool, dt: float) -> float:
	_at[what] = float(_at.get(what, 0.0)) + dt if on else 0.0
	return _at[what]


func _due(what: String, again_s: float) -> bool:
	return vf._ran - float(_said.get(what, -INF)) >= again_s


## `man` says the script's line for `on` (TownBarks' pick and limits), to `to` if it's to someone. True if one fits.
func say(man: HumanBody, on: String, to: Node = null, after := 0.0) -> bool:
	if man == null or not is_instance_valid(man) or not man.physiology.is_conscious():
		return false
	var id := man.person_id
	var l: Array = vf.barks.pick(on, vf.bark_ctx(id, man), vf.town_day(), vf._ran)
	if l.is_empty():
		return false
	var o := {"tier": Speech.Tier.PLAYER if to is Player else Speech.Tier.HAPPENING, "key": String(l[0])}
	if to != null:
		o["to"] = to
	if after > 0.0:
		vf._later.append([vf._ran + after, man, String(l[1]), null, 0.0, o])  # (out loud: a murmur's for Overheard's two)
	else:
		if to is Node3D and not man.pose.begins_with("sit"):
			man.face((to as Node3D).global_position + Vector3.UP * 1.5)
		vf.say_soon(man, String(l[1]), o)
	vf.heard.append([String(id), String(l[0]), String(l[1])])
	log.append([on, String(id), String(l[0]), String(l[1])])
	return true


## A townsman in town and awake with nothing on, nearest `at` within `m`, none of `but`.
func somebody(at: Vector3, m: float, but: Array) -> HumanBody:
	var best: HumanBody = null
	var best_d := m
	for id: StringName in vf.people:
		if but.has(id) or vf.state.get(id) != &"in" or vf._person(id).has("act"):
			continue
		var man := vf.folk_man(id)
		if man == null or not man.is_inside_tree() or man.has_meta(&"asleep"):
			continue
		var b := man.get_node_or_null(^"Brain") as CivilianBrain
		var d := man.global_position.distance_to(at)
		if d < best_d and TownNews._calm(b) and b.may_speak():
			best_d = d
			best = man
	return best


## `id` in town, calm, within `m` of `at`, else null.
func by(id: StringName, at: Vector3, m: float) -> HumanBody:
	var man := vf.folk_man(id)
	if man == null or not man.is_inside_tree() or vf.state.get(id) != &"in" or man.global_position.distance_to(at) > m:
		return null
	return man if TownNews._calm(man.get_node_or_null(^"Brain") as CivilianBrain) else null


## Is somebody at spot-chore `kind` within `m` of `at`: him, or null.
func _doing(kind: StringName, at: Vector3, m: float) -> HumanBody:
	for id: StringName in vf.people:
		var man := vf.folk_man(id)
		if man == null or not man.is_inside_tree() or man.global_position.distance_to(at) > m:
			continue
		var c := chore_of(man)
		if c != null and c.kind == kind and c.busy():
			return man
	return null


static func chore_of(man: HumanBody) -> SpotChore:
	var b := man.get_node_or_null(^"Brain") as CivilianBrain if man != null else null
	if b != null:
		for c: RefCounted in b.chores:
			if c is SpotChore:
				return c
	return null


# --- The fire barrel ----------------------------------------------------------------------------------

## Are you stood over it, looking down into it?
func looking_in(p: Player) -> bool:
	if p == null or not _whole(barrel) or not p.is_inside_tree():
		return false
	var cam := p.get_viewport().get_camera_3d()
	if cam == null:
		return false
	var top := barrel.global_transform * Vector3(0.0, barrel.contents.level(), 0.0)
	var to := top - cam.global_position
	var flat := Vector2(to.x, to.z).length()
	return flat < float(rule("barrel").get("look_m", 1.3)) and to.y < -0.4 and (-cam.global_basis.z).dot(to.normalized()) > 0.93


func _barrel_step(dt: float, p: Player) -> void:
	if not _whole(barrel):
		return
	var r := rule("barrel")
	var who: Node3D = null
	if _held("barrel_you", looking_in(p), dt) >= float(r.get("look_s", 1.0)):
		who = p
	elif _held("barrel_him", _doing(&"peer", barrel.global_position, 2.0) != null, dt) >= float(r.get("look_s", 1.0)) * 3.0:
		who = _doing(&"peer", barrel.global_position, 2.0)
	if who == null or not _due("barrel", float(r.get("again_s", 90.0))) or not holds("barrel_low") or not in_earshot(barrel.global_position):
		return
	var baker := by(StringName(String(r.get("keeper", "baker"))), barrel.global_position, float(r.get("hear_m", 9.0)))
	if baker == null or baker == who:
		return
	_said["barrel"] = vf._ran
	if say(baker, "quirk.barrel", who):
		var asks: HumanBody = who as HumanBody if who is HumanBody else somebody(barrel.global_position, 9.0, [baker.person_id])
		if asks != null:
			say(asks, "quirk.barrel.which", baker, float(r.get("which_s", 3.2)))


## After a fire they fill it, for a week (the plan's; the bucket line empties it, #1129).
func fill_barrel() -> void:
	if not _whole(barrel):
		return
	filled_day = vf.town_day()
	barrel.contents.set_litres(barrel.contents.capacity * 0.98, "")


# --- The sheriff's bench --------------------------------------------------------------------------------

## The place Sarge is on, asleep or not, or null.
func _sarge_place() -> KitPlace:
	if bench == null or not is_instance_valid(bench):
		return null
	for k in bench.places:
		var m := k.seated as HumanBody
		if m != null and m.person_id == TownDrunk.ID:
			return k
	return null


## Who he gets up for: the sheriff while he's living, then the doctor, acting.
func is_sheriff(id: StringName) -> bool:
	return id == &"dying_sheriff" or (id == FetchHelp.DOCTOR and StoryState.has_fact("nolaw.deputy"))


func _bench_step(dt: float, p: Player, quiet: bool) -> void:
	if bench == null or not is_instance_valid(bench):
		return
	if bench.loose:
		if not _bench_tipped:
			_bench_tipped = true
			_tipped_for = 0.0
			_knocked("bench")
		elif _tipped_for >= 0.0:
			# Once he's his breath back: Sarge if he's by, else whoever's nearest.
			_tipped_for += dt
			if _tipped_for > float(rule("bench").get("tip_say_s", 3.0)):
				var sarge := by(TownDrunk.ID, bench.global_position, 4.0)
				var who := sarge if sarge != null else somebody(bench.global_position, 6.0, [])
				if (who != null and (quiet or say(who, "quirk.bench.tip"))) or _tipped_for > 15.0:
					_tipped_for = -1.0
		return
	_bench_tipped = false
	_tipped_for = -1.0
	var on := _sarge_place()
	if on == null:
		return
	var sarge := on.seated as HumanBody
	var c := chore_of(sarge)
	if c == null or c.kind != &"doze":
		return
	var r := rule("bench")
	# The sheriff: on his feet, till he's gone by.
	for id: StringName in vf.people:
		if is_sheriff(id):
			var s := vf.folk_man(id)
			if s != null and s.is_inside_tree() and s.physiology.is_conscious() and not s.limp \
					and s.global_position.distance_to(bench.global_position) < float(r.get("sheriff_m", 4.0)):
				c.up_for(s, float(r.get("up_s", 8.0)))
				return
	if quiet or p == null:
		return
	var near := p.global_position.distance_to(on.seat_position()) < float(r.get("over_m", 1.7))
	var middle := bench.place(&"middle")
	var sat: Node3D = middle.seated if middle != null else null
	if sat != null and sat != sarge:
		if _held("bench_sat", true, dt) > 0.8 and _due("bench_sit", float(r.get("again_s", 60.0))):
			_said["bench_sit"] = vf._ran
			c.rouse(sat, float(r.get("rouse_s", 7.0)))
			say(sarge, "quirk.bench.sit", sat)
		return
	_held("bench_sat", false, dt)
	if _held("bench_over", near, dt) >= float(r.get("over_s", 1.6)) and _due("bench", float(r.get("again_s", 60.0))):
		_wake_sarge(p)


func _wake_sarge(p: Player) -> void:
	var on := _sarge_place()
	if on == null:
		return
	var sarge := on.seated as HumanBody
	var c := chore_of(sarge)
	if c == null or c.kind != &"doze":
		return
	_said["bench"] = vf._ran
	c.rouse(p, float(rule("bench").get("rouse_s", 7.0)))
	say(sarge, "quirk.bench", p)


func _on_shouted(speaker: Node, _kind: StringName) -> void:
	var p := speaker as Player
	if p == null or not vf.is_inside_tree() or vf._story_on() or _sarge_place() == null:
		return
	if p.global_position.distance_to(bench.global_position) < float(rule("bench").get("shout_m", 8.0)) and _due("bench", 8.0):
		_wake_sarge.call_deferred(p)


# --- The coffin -----------------------------------------------------------------------------------------

func _coffin_step(dt: float, p: Player) -> void:
	if not _whole(coffin):
		return
	var r := rule("coffin")
	var mid := coffin.global_transform * PropKit.bounds(coffin.definition).get_center()
	var stopped := p != null and Vector2(p.global_position.x - mid.x, p.global_position.z - mid.z).length() < float(r.get("by_m", 1.5)) \
			and p.get_horizontal_speed() < 0.4
	var who: Node3D = null
	if _held("coffin_you", stopped, dt) >= float(r.get("stop_s", 2.0)):
		who = p
	else:
		var leans := _doing(&"lean_on", mid, 2.0)
		if _held("coffin_him", leans != null, dt) >= float(r.get("stop_s", 2.0)) * 2.0:
			who = leans
	if who == null or not _due("coffin", float(r.get("again_s", 45.0))) or not in_earshot(mid):
		return
	var keeper := by(StringName(String(r.get("keeper", "undertaker"))), mid, float(r.get("hear_m", 9.0)))
	if keeper == null or keeper == who:
		return
	_said["coffin"] = vf._ran
	say(keeper, "quirk.coffin", who)


# --- The rail post ---------------------------------------------------------------------------------------

func _on_shot(origin: Vector3, _dir: Vector3, _shooter: Node) -> void:
	_loud(origin, float(rule("rail").get("spook_m", 16.0)), float(rule("rail").get("shy_m", 40.0)))


func _on_exploded(at: Vector3, _kg: float) -> void:
	_loud(at, float(rule("rail").get("spook_m", 16.0)) * 3.0, float(rule("rail").get("shy_m", 40.0)) * 2.0)


## A bang at `at`: every tied horse that hears it starts, the harder the nearer (a wall between muffles it); within
## `spook_m` the one hauling on the rotten post goes.
func _loud(at: Vector3, spook_m: float, shy_m: float) -> void:
	var s := street()
	if s == null or not vf.is_inside_tree():
		return
	var worst: Horse = null
	var worst_d := INF
	for h in s.horses:
		if not is_instance_valid(h) or not h.tied or h.gait != null:
			continue
		var d := h.global_position.distance_to(at)
		if d > shy_m:
			continue
		if _walled(at, h):
			d *= float(rule("rail").get("walled", 3.0))
		if d > shy_m:
			continue
		if h.is_processing():
			h.shy(clampf(1.2 - d / shy_m, 0.2, 1.0), at)
		if d < spook_m and rail != null and is_instance_valid(rail) and rail.stands() and _tied_to(h, rail):
			# The one nearest the rotten post has the most of his weight on it.
			var to_post := h.tie_point.distance_to(rail.to_global(Vector3(0.06 if rail.rot.has("post0") else rail.length - 0.06, rail.height, 0.0)))
			if to_post < worst_d:
				worst_d = to_post
				worst = h
	if worst != null and bolted == null and not vf._story_on():
		bolt_away.call_deferred(worst, at)


func _walled(at: Vector3, h: Horse) -> bool:
	if not Engine.is_in_physics_frame():
		return false
	var q := PhysicsRayQueryParameters3D.create(at, h.global_position + Vector3.UP * 1.7, Layers.WORLD, [h.body.get_rid()])
	var hit := World.space(vf).intersect_ray(q)
	return not hit.is_empty() and not (hit.collider as Node).has_meta(&"horse")


static func _tied_to(h: Horse, r: HitchingRail) -> bool:
	if not h.tied:
		return false
	var l := r.to_local(h.tie_point)
	return l.x > -0.3 and l.x < r.length + 0.3 and absf(l.z) < 0.4


## `h` hauls back from a bang at `from` (HorseBolt), and what becomes of the rail.
func bolt_away(h: Horse, from: Vector3) -> void:
	if not is_instance_valid(h) or rail == null or not rail.stands():
		return
	_ties.clear()
	for x in street().horses:
		if is_instance_valid(x) and _tied_to(x, rail):
			_ties.append([x, x.global_transform, x.tie_point])
	bolt = HorseBolt.start(h, rail, from, rule("bolt"), float(rule("rail").get("street_z", 0.0)))
	bolt.away.connect(_gone_with_it.bind(h))
	bolt.done.connect(func() -> void: bolt = null)


## The post's up and he's off with it: the others stand loose, and somebody's lost a horse.
func _gone_with_it(h: Horse) -> void:
	bolted = h
	_knocked("rail")
	for t: Array in _ties:
		if t[0] != h and is_instance_valid(t[0]):
			(t[0] as Horse).untie()
	owner = {"step": &"wait", "t": 0.0}


func _owner_step(dt: float) -> void:
	if owner.is_empty() or rail == null or not is_instance_valid(rail):
		return
	var r := rule("rail")
	owner.t = float(owner.t) + dt
	match StringName(owner.step):
		&"wait":
			# It's gone quiet, and he's stopped (or out of sight): his man comes to see.
			if float(owner.t) < float(r.get("owner_s", 9.0)) or not holds("horse_gone"):
				return
			for id: Variant in r.get("owners", []):
				var pid := StringName(String(id))
				if vf.folk_man(pid) == null and not vf.book.has(pid):
					continue
				if vf.state.get(pid) in [&"act", &"dead", &"called"] or vf.kept_out.has(pid):
					continue
				var man := vf.call_out(pid)
				if man == null:
					continue
				owner = {"step": &"come", "t": 0.0, "id": pid}
				var to := _stall()
				(man.get_node(^"Brain") as CivilianBrain).go_to(to, rail.to_global(Vector3(rail.length * 0.5, 1.0, 0.0)))
				return
			owner = {}  # (nobody's in town: he'll find out when he comes)
		&"come":
			var man := vf.folk_man(owner.id)
			if man == null or not man.physiology.is_conscious() or float(owner.t) > 90.0:
				_owner_over()
			elif man.global_position.distance_to(_stall()) < 1.6:
				owner.step = &"look"
				owner.t = 0.0
				if bolted != null and is_instance_valid(bolted):
					man.face(bolted.global_position + Vector3.UP * 1.4)
				say(man, "quirk.rail.gone")
				var other := somebody(rail.global_position, 14.0, [owner.id, &"smith"])
				say(other if other != null else man, "quirk.rail", man if other != null else null, float(r.get("smith_s", 4.0)))
		&"look":
			if float(owner.t) > float(r.get("look_s", 12.0)):
				_owner_over()


func _owner_over() -> void:
	if owner.has("id"):
		vf.call_over(owner.id)
	owner = {}


## Where a man stands to look at where his horse was: the walk's edge by the west end, clear of the rail.
func _stall() -> Vector3:
	var a: Array = rule("rail").get("look_at", ["saloon", 3.2, -1.6])
	return vf.lot_point(String(a[0]), float(a[1]), float(a[2]), 0.05)


# --- Put back ----------------------------------------------------------------------------------------------

func _knocked(what: String) -> void:
	if not down.has(what):
		down[what] = vf._abs_hours()


## Hours gone at once (a sleep, a ride): nobody saw it done.
func _on_hours(_h: float, _why := &"") -> void:
	if vf.is_inside_tree():
		_owner_over()
		_put_back.call_deferred()


## What was knocked over stands again once it's been down `put_back_h` and you can't see it: the bench back on its
## legs, still a brace short; the rail with the same post; the coffin on its trestles; the barrel a week after a fire
## as it ever was.
func _put_back() -> void:
	var h := vf._abs_hours()
	for what: String in down.keys():
		if h - float(down[what]) < float(data.get("put_back_h", 8.0)):
			continue
		match what:
			"bench":
				if not _seen(bench):
					_stand_again(bench)
					down.erase(what)
			"rail":
				if _rail_back():
					down.erase(what)
			"coffin":
				if not _seen(coffin):
					_stand_again(coffin)
					down.erase(what)
	if coffin != null and is_instance_valid(coffin) and coffin.loose:
		_knocked("coffin")
	if filled_day >= 0 and vf.town_day() - filled_day >= int(rule("barrel").get("kept_days", 7)) and _whole(barrel) and not _seen(barrel):
		filled_day = -1
		barrel.contents.set_litres(barrel.contents.capacity * float(barrel.definition.contents.get("share", 0.5)), "dust")


func _seen(n: Node3D) -> bool:
	return n != null and is_instance_valid(n) and vf.seen(n.global_position + Vector3.UP * 0.5)


func _stand_again(p: KitProp) -> void:
	if p == null or not is_instance_valid(p):
		return
	p.stand_again()


func _rail_back() -> bool:
	if rail == null or not is_instance_valid(rail):
		return true
	if _seen(rail) or bolt != null or (bolted != null and is_instance_valid(bolted) and vf.seen(bolted.global_position + Vector3.UP * 1.2)):
		return false
	for t: Array in _ties:
		if vf.seen((t[1] as Transform3D).origin + Vector3.UP * 1.2):
			return false
	rail.stand_again()
	for t: Array in _ties:
		var h := t[0] as Horse
		if not is_instance_valid(h):
			continue
		h.global_transform = t[1]
		h.follow_bones(true)
		h.tie_to(t[2])
		h.remove_meta(&"not_to_ride")
	_ties.clear()
	bolted = null
	return true


# --- Saved -------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"filled_day": filled_day, "payday": payday.to_dict()}


## (What was down is stood up as the hours pass: you save asleep. The barrel's water is its prop's own to keep.)
func from_dict(d: Dictionary) -> void:
	filled_day = int(d.get("filled_day", -1))
	payday.from_dict(d.get("payday", {}))
