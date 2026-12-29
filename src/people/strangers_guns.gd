class_name StrangersGuns
extends RefCounted
## Strangers in town past the shove (#2286; docs/briefs/strangers-in-town.md, step 2), held by TownStrangers (`rough`):
## the beating, the till or a man's pocket at gunpoint, the guns out, the room's own men, their money and their dead.
## Numbers: config/strangers.json `leans` and `rough`; lines: docs/scripts/town.json, scene `strangers`.
## - **Each still waits** its `lean_s` for a deputy to come, and what stopped a lesser leaning stops these; told off
##   with a gun in his hand, one who won't be told turns it on the deputy (`answers`). A warning's still the most anyone
##   gets from them for less than that (`Relations.most`): lifted as the guns came out, every time you'd stood too near
##   that evening came due at once, and they shot a deputy who'd only watched (#2286's play).
## - **The room**: a man with a gun on him puts his hands up, a shot sends the frightened out and the rest to the floor
##   (CivilianBrain, Reaction, as for any gun). One with the nerve and temper for it (`_who_goes`) goes for the man
##   nearest him with his fists.
## - **Their money** (TownMoney): each rides in with his card's `pocket_c`; what he takes is on `took`, who from, and rides
##   off with him; jailed or dead, it goes back to whose it was. The bottle's price (`tab`) is paid if they're sent home.
## - **Their dead** lie where they fell till the undertaker comes, as the town's do (FolkDayBook._dead_step), and don't
##   ride in again another week.

const GUNS := ["till", "holdup", "guns"]

var s: TownStrangers
## Dead: id -> the town day.
var dead := {}
## The dead in the world, not yet the undertaker's: id -> HumanBody.
var bodies := {}
## Townsmen going for one of them: [{pid, on, t, swing_t, hits, take}].
var goes: Array = []


func _init(owner: TownStrangers) -> void:
	s = owner
	Events.shot_fired.connect(_on_shot)


## A shot of anyone's while they're in town is the evening's; a townsman's or one of theirs, any time, is a gun fired in town (TownFines).
func _on_shot(origin: Vector3, _dir: Vector3, by: Node) -> void:
	if not is_instance_valid(s.folk) or not s.folk.is_inside_tree() or s.folk._story_on():
		return
	var pid := TownNews.id_of(by)
	var ours := by is HumanBody and TownStrangers.is_one(pid)
	var by_jail := s.night.shot(origin)
	if not s.visit.is_empty() and s.visit.phase != "planned" and (ours or by_jail or s._in_room(origin)):
		s.visit["shots"] = int(s.visit.get("shots", 0)) + 1
	if by is HumanBody and s.folk.folk_man(pid) == by and s.folk.badge != null and s.folk.places != null \
			and s.folk.places.has(&"saloon") and origin.distance_to(s.folk.places.at(&"saloon")) <= _n("town_m", 150.0):
		s.folk.badge.job.fines.offence(pid, "gun")


func _r() -> Dictionary:
	return s.d.get("rough", {})


func _n(k: String, dflt: float) -> float:
	return float(_r().get(k, dflt))


# --- What comes next ----------------------------------------------------------------------------------------

## The leanings one place in `leans.order` may be, the likeliest first: where it has two, their leader's own way of
## getting money (his card's `takes`) before the other.
func choices(entry: Variant) -> Array:
	if not entry is Array:
		return [String(entry)]
	var out: Array = (entry as Array).duplicate()
	var way := String(s.card(s.lead()).get("takes", ""))
	if out.has(way):
		out.erase(way)
		out.push_front(way)
	return out


func gunned() -> bool:
	return s.h.get("lean", "") in GUNS and bool(s.h.get("up", false))


## Anyone with a gun in his hand, a fight, or trouble in the room they've only just walked away from.
func hot() -> bool:
	if gunned() or s.h.get("phase", "") in ["fight", "fists"]:
		return true
	var over: bool = s.visit.get("phase", "") == "going" and s.visit.get("why", "") == "fight"
	for id: StringName in s.men:
		var b := s._brain(id)
		if b != null and b.mood in [OutlawBrain.Mood.FIGHTING, OutlawBrain.Mood.RELOADING] or over and s.man(id) != null and s._in_room(s.man(id).global_position):
			return true
	return false


## The room's stopped what it was at (a gun out in it is trouble, as a shot is): no cards, no story, no order.
func hush(by: HumanBody) -> void:
	if s.folk.room != null and by != null:
		s.folk.room.trouble(by.global_position, by)


# --- Guns in their hands --------------------------------------------------------------------------------------

## The leaning's under way (`off` has got to him): his gun comes out, or all of theirs.
func begin(what: String, off: StringName, on: HumanBody) -> void:
	if not what in GUNS:
		return
	for id: StringName in s.here():
		if id == off or what == "guns":
			_cover(id, on if id == off else null)
	s.h["shot_t"] = _n("shot_s", 5.0) if what == "guns" else INF
	s.hp.log.append(["strangers_gun", what, String(off)])


## `id`, where he stands, with his gun out: on `at`, or on the room.
func _cover(id: StringName, at: HumanBody) -> void:
	var m := s.man(id)
	var b := s._brain(id)
	var face: Vector3 = b.agenda[0].get("face", m.global_position - m.global_basis.z * 3.0) if not b.agenda.is_empty() else m.global_position - m.global_basis.z * 3.0
	b.agenda = [{"do": &"to", "at": m.global_position, "face": face, "near": 1.5, "gun": true, "aim": at}]
	b._step_started = false


## Their guns put up.
func put_up() -> void:
	for id: StringName in s.men:
		var b := s._brain(id)
		if b == null or b.mood != OutlawBrain.Mood.CALM:
			continue
		if not b.agenda.is_empty() and b.agenda[0].has("gun"):
			b.agenda[0].erase("gun")
			b.agenda[0].erase("aim")


## Told off with a gun in his hand: false, and they do as TownStrangers has it; true, he's stood his ground or turned on
## the deputy.
func answers(ans: String, id: StringName, harlan: Node3D) -> bool:
	if not gunned() or ans in ["backs_off", "mouths_goes"]:
		return false
	if ans == "escalates" and harlan != null:
		s._say(id, "strangers.guns.turns", &"", true, harlan)
		for o: StringName in s.here():
			if o == id or s._role(o) != "green":
				s._brain(o).turn_on(harlan)
		s.hp.log.append(["strangers_turn", String(id)])
	else:
		s._say(id, "strangers.guns.wont", &"", true, harlan)
	return true


## Each step of a leaning that's under way; true while it has more to do than talk (TownStrangers waits on it).
func step(delta: float, ma: HumanBody, mw: HumanBody) -> bool:
	if gunned():
		hush(ma)
	match String(s.h.lean):
		"beat":
			return _beat_step(delta, ma, mw)
		"guns":
			_guns_step(delta)
	return false


# --- The beating -----------------------------------------------------------------------------------------------

## Talked to long enough, he's hit: a blow each `swing_s` till he's down, or he's got away.
func _beat_step(delta: float, ma: HumanBody, mw: HumanBody) -> bool:
	var h := s.h
	if float(h.t) < s.lean_s():
		return false
	if not h.has("hits"):
		h["hits"] = 0
		h["take"] = s.hp.trouble._can_take(StringName(h.w))
		h["swing_t"] = 0.0
	var off := ma.global_position.distance_to(mw.global_position)
	if int(h.hits) > 0 and mw.limp:
		return false
	h.swing_t = float(h.swing_t) - delta
	if float(h.swing_t) > 0.0:
		return true
	if off > _n("reach_m", 1.6):
		s._close_in()
		h.swing_t = 0.5
		h["closing"] = int(h.get("closing", 0)) + 1
		return int(h.closing) < 12  # (he goes after him a few steps; got clean away, it's been done)
	h.swing_t = _n("swing_s", 1.4) * s.hp.rng.randf_range(0.8, 1.2)
	h.hits = int(h.hits) + 1
	s.hp.trouble.punch(ma, mw, int(h.hits) >= int(h.take))
	hush(ma)
	if int(h.hits) == 1:
		s.hp._shove_law(ma, mw)
		s.hp.offence([ma.person_id])
	return true


## It was done to him, to the end or as far as the first blow.
func beaten() -> bool:
	return s.h.get("lean", "") == "beat" and int(s.h.get("hits", 0)) > 0


# --- The till, and a man's pocket ----------------------------------------------------------------------------------

## What `on` has on him is `off`'s: the cents.
func rob(off: StringName, on: StringName, what: String) -> int:
	var n := s.hp.money.move(on, off, s.hp.money.has(on), what)
	if n > 0:
		(s.visit.took as Array).append({"by": String(off), "from": String(on), "cents": n, "what": what})
	return n


# --- The guns, and the room ----------------------------------------------------------------------------------------

func _guns_step(delta: float) -> void:
	var h := s.h
	h.shot_t = float(h.shot_t) - delta
	if float(h.shot_t) <= 0.0:
		h.shot_t = INF
		for role: String in ["hothead", "leader", "green"]:
			var who := s.here().filter(func(id: StringName) -> bool: return s._role(id) == role)
			if not who.is_empty():
				if _over_their_heads(who[0]):
					s._say(who[0], "strangers.guns.shot", &"", true)
				break
		_who_goes()


## A ball into the wall over the room, where there's nobody the length of its flight.
func _over_their_heads(id: StringName) -> bool:
	var b := s._brain(id)
	var m := s.man(id)
	if b == null or m.held_gun == null or not m.gun_ready():
		return false
	var from := m.global_position + Vector3.UP * 1.5
	var up := _n("over_m", 2.6)
	var best := Vector3.INF
	var most := 0.0
	for i in 16:
		var flat := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
		var clear := INF
		for n: Node in s.folk.get_tree().get_nodes_in_group(&"people") + s.folk.get_tree().get_nodes_in_group(&"player"):
			var o := n as Node3D
			if o == null or o == m or o.global_position.distance_to(from) > 60.0:
				continue
			# How far off him it goes: to the side, or over the top of him.
			var out := o.global_position - from
			var along := out.dot(flat)
			if along > -0.3:
				var side := Vector2(out.x - flat.x * along, out.z - flat.z * along).length()
				clear = minf(clear, maxf(side - 0.35, maxf(along, 0.0) * up / 4.0 - (out.y + 1.9)))
		if clear > most:
			most = clear
			best = from + flat * 4.0 + Vector3.UP * up
	if most < _n("clear_m", 0.4):
		return false
	b.fire_over(best)
	return true


## The one man of the room who won't have it: by his nerve and temper against `goes_at`, the readiest of them.
func _who_goes() -> void:
	var best: StringName = &""
	var most := _n("goes_at", 1.25)
	for m: HumanBody in s._in_there():
		var pid := m.person_id
		if s.hp.trouble.is_woman(pid) or not s.hp.is_free(pid) or not TryBrawlFoe.may_fight(m):
			continue
		var on := _nearest(m)
		if on == null or on.global_position.distance_to(m.global_position) > _n("goes_m", 6.0):
			continue
		var x := s.hp.trouble.mind_of(pid, {})
		var will := float(x.nerve) + float(x.temper) + (0.25 if bool(x.drunk) else 0.0) + _n("goes_noise", 0.2) * s.hp.rng.randf_range(-1.0, 1.0)
		if will > most:
			most = will
			best = pid
	if best != &"":
		go(best)


func _nearest(m: HumanBody) -> HumanBody:
	var best: HumanBody = null
	for id: StringName in s.here():
		if best == null or s.man(id).global_position.distance_to(m.global_position) < best.global_position.distance_to(m.global_position):
			best = s.man(id)
	return best


## `pid` goes for the nearest of them with his fists (his own brain waits, as in any fist fight: TryBrawlFoe).
func go(pid: StringName) -> bool:
	var m := s.folk.folk_man(pid)
	var on := _nearest(m) if m != null else null
	var b := m.get_node_or_null(^"Brain") as CivilianBrain if m != null else null
	if on == null or b == null or b.held:
		return false
	b.held = true
	s.folk.state[pid] = &"called"
	goes.append({"pid": pid, "on": on.person_id, "t": 0.0, "swing_t": 0.0, "hits": 0, "take": s.hp.trouble._can_take(on.person_id)})
	s._say(pid, "strangers.guns.goes", on.person_id, true, on)
	s.hp.log.append(["strangers_goes", String(pid), String(on.person_id)])
	return true


## Each step, whatever the evening's at: whoever's gone for one of them. Hit, the man he's gone for shoots him if he can;
## down, he's done, and the others make of it what they will.
func goes_step(delta: float) -> void:
	for i in range(goes.size() - 1, -1, -1):
		var g: Dictionary = goes[i]
		var m := s.folk.folk_man(g.pid)
		var on := s.man(g.on)
		g.t = float(g.t) + delta
		if m == null or on == null or m.limp or not m.physiology.is_conscious() or on.limp or not on.physiology.is_conscious() \
				or s._brain(g.on).mood in [OutlawBrain.Mood.SURRENDERED, OutlawBrain.Mood.FLEEING] or float(g.t) > _n("goes_s", 12.0):
			_come_off(i)
			continue
		m.face(on.global_position + Vector3.UP * 1.5)
		if m.global_position.distance_to(on.global_position) > 1.0:
			m.walk_to(on.global_position, _n("goes_mps", 2.6), delta, true)
			continue
		g.swing_t = float(g.swing_t) - delta
		if float(g.swing_t) > 0.0:
			continue
		g.swing_t = _n("swing_s", 1.4)
		g.hits = int(g.hits) + 1
		var down := int(g.hits) >= int(g.take)
		s.hp.trouble.punch(m, on, down)
		var b := s._brain(g.on)
		if down:
			b._surrender()  # (on his back, with the room looking on: he's had enough)
			for o: StringName in s.here():
				if o != g.on and s.hp.trouble.nerve_of(o) >= _n("backs_mate", 0.7):
					s._brain(o).turn_on(m)
		elif int(g.hits) == 1:
			b.turn_on(m)


func _come_off(i: int) -> void:
	var g: Dictionary = goes[i]
	goes.remove_at(i)
	var m := s.folk.folk_man(g.pid)
	var b := m.get_node_or_null(^"Brain") as CivilianBrain if m != null else null
	if b != null:
		b.held = false
	s.hp.trouble._release([g.pid])


# --- You and them, at fists (TryBrawl) ---------------------------------------------------------------------------------

## One of them in a fist fight with you now?
func at_fists() -> bool:
	return s.men.keys().any(func(id: StringName) -> bool: return s._brain(id) != null and s._brain(id).fists)


## A fist fight's over and it went their way: you're on the floor, or he'd made his point and left it there.
func beat_you(harlan: Node3D) -> bool:
	return TownManners.floored(harlan as Player) or s.here().any(func(id: StringName) -> bool: return s._brain(id).fists_won)


## Those of his friends near who'd be in it with him.
func mates(of: HumanBody, within: float) -> Array[HumanBody]:
	var out: Array[HumanBody] = []
	for id: StringName in s.here():
		var m := s.man(id)
		if m != of and s._role(id) != "green" and m.global_position.distance_to(of.global_position) <= within:
			out.append(m)
	return out


# --- Money ----------------------------------------------------------------------------------------------------------------

func money() -> TownMoney:
	return s.hp.money


## He's ridden in with this on him.
func arrives(id: StringName) -> void:
	money().comes_with(id, int(s.card(id).get("pocket_c", 0)))


## Sent home with the bottle still owed for: they pay it, whoever has it on him.
func pay_up() -> void:
	var t: Dictionary = s.visit.get("tab", {})
	if t.is_empty():
		return
	for id: StringName in [StringName(String(t.by))] + s.here():
		if s.present(id) and money().has(id) >= int(t.cents):
			money().move(id, StringName(String(t.to)), int(t.cents), "tab")
			s._say(id, "strangers.pays", StringName(String(t.to)), false)
			s.visit.erase("tab")
			return


## He's got away: what's on him is out of the town with him.
func rides_off(id: StringName) -> void:
	var m := s.man(id)
	if m != null and not s.visit.is_empty() and m.physiology.can_stand() and m.physiology.total_bleed_rate() <= 0.01:
		(s.visit.get_or_add("off", []) as Array).append(String(id))  # (fit to come back for a friend, StrangersNight.owe)
		if m.held_gun != null:
			(s.visit.get_or_add("armed", []) as Array).append(String(id))
	money().leaves(id, "rode_off")


## `id` jailed or dead: what he took is its owners' again, and the bottle's paid for. The cents given back. What else he had goes with him
## (to be kept for him, or to bury him), out of the town's pockets.
func give_back(id: StringName, harlan: bool) -> int:
	var n := 0
	var whom: StringName = &""
	for t: Dictionary in s.visit.get("took", []):
		if String(t.by) == String(id) and not t.has("back"):
			t["back"] = money().move(id, StringName(String(t.from)), int(t.cents), "given_back")
			n += int(t.back)
			whom = StringName(String(t.from))
	var tab: Dictionary = s.visit.get("tab", {})
	if String(tab.get("by", "")) == String(id):
		money().move(id, StringName(String(tab.to)), int(tab.cents), "tab")
		s.visit.erase("tab")
	money().leaves(id, "his_own")
	if n > 0:
		s._tell(&"strangers_back", id, whom, TownMoney.words(n), [s.folk.folk_man(whom)], harlan)
	return n


# --- The dead --------------------------------------------------------------------------------------------------------------

## `id` is dead: he's off the evening's list, lies where he is, and his pockets have been seen to.
func fell(id: StringName) -> void:
	var m := s.man(id)
	dead[id] = s.folk.town_day()
	bodies[id] = m
	s.men.erase(id)
	s.folk.state[id] = &"dead"
	give_back(id, bool(s.visit.get("by_harlan", false)))
	s.hp.log.append(["strangers_dead", String(id)])


## Those the undertaker's still to come for, as the folk's people are written (FolkDayBook._dead_step).
func to_bury() -> Array:
	return dead.keys().filter(func(id: StringName) -> bool: return s.folk.state.get(id) == &"dead" and not s.folk.gone_for_good.has(id)) \
			.map(func(id: StringName) -> Dictionary: return {"id": String(id), "name": "A stranger", "day": []})


## This week's men with the dead left out: another of his kind for him, or one fewer. {} when there aren't two to ride in.
func living(x: Dictionary) -> Dictionary:
	if x.is_empty() or dead.is_empty():
		return x
	var out: Array = []
	for id: String in x.men:
		if not dead.has(StringName(id)):
			out.append(id)
			continue
		for o: String in s.d.men:
			if TownStrangers.is_one(StringName(o)) and s._role(StringName(o)) == s._role(StringName(id)) and not dead.has(StringName(o)) and not out.has(o):
				out.append(o)
				break
	return x.merged({"men": out}, true) if out.size() >= 2 else {}


# --- An evening nobody was by for ---------------------------------------------------------------------------------------------

## The hours have gone over what was left of it: the house's till went with them, if it hadn't yet and there's a man behind the bar to have
## it off. (No blow or shot's said to have been that nobody has the marks of.)
func slept(day: int, hour: float) -> void:
	var house := StringName(String(money().d.get("house", "barkeep")))
	if (s.visit.done as Array).any(func(w: String) -> bool: return w in ["till", "holdup"]) or s.folk.gone_for_good.has(house) \
			or s.folk.state.get(house) == &"dead" or s.folk._person(house).is_empty():
		return
	var by := StringName(String(s.visit.men[0]))
	if dead.has(by):
		return
	if not money().cents.has(by):
		money().comes_with(by, 0)
	var n := rob(by, house, "till")
	if n <= 0:
		return
	(s.visit.done as Array).append("till")
	s._been(day, hour, &"strangers_till", house, TownMoney.words(n))
	money().leaves(by, "rode_off")


# --- Saved -----------------------------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var out := {}
	for id: StringName in dead:
		out[String(id)] = int(dead[id])
	return out


func from_dict(x: Dictionary) -> void:
	dead.clear()
	for id: String in x:
		dead[StringName(id)] = int(x[id])
	for id: StringName in bodies:
		if is_instance_valid(bodies[id]) and s.folk.stages.bodies.get(String(id)) != bodies[id]:
			(bodies[id] as Node).queue_free()
	bodies.clear()
	goes.clear()
