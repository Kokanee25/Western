class_name TownLaw
extends RefCounted
## The town's side of the deputy's work (#1433, docs/briefs/law-verbs.md): every law verb gets an
## answer (DESIGN §2 pillar 6; §10 "the law as a real process": a clean arrest is rewarded over a body
## count). Merge 1, **the arrest answered**: Harlan binds a man who's given up (PlayerWounds._arrest ->
## OutlawBrain.arrest -> Events.person_arrested) and the town takes it in three ways:
## - **The news** (TownNews.law): a record `arrest`, who Harlan, whom the man, held by the man and each
##   townsman who saw it; big enough to reach the whole town overnight when the town holds the man the
##   shooter of a man (`shooter`), else told on only (TownNews.SIZES `law`, LAW_GRAVE).
## - **Regard** (TownRegard.saw_harlan): the men who saw it keep `arrest_shooter` or `arrest_man` (dials in
##   valley_folk.json `regard.deeds`); the man himself `arrested_him`.
## - **Lines**: the `speak` nearest calm witnesses say `react.arrest` (TownBarks' `law` condition: `shooter`
##   or `man`), `say_s` + `say_per_m` a metre on, through the folk's `_later` (as TownDrunk's hearers).
## It needs no body to work out an answer (who saw it is Senses' `sees`, the lines are picked by the
## barks' rules), so the social lab runs it as the game does.
## A scene's arrest is its own (SceneHold.answers_for, or an act's man: No Law's Cody, No Justice's Kett
## and `nojustice.jail`): the town leaves those to it.
## Merge 2, **the jail and let go**: a man Harlan's arrested and told to come (OutlawBrain.arrested_by,
## `follow`) walked to the jail's door goes in (`jailed`): a townsman out of the world on the book (as
## Sarge sleeping it off, his day waiting), any other man put on a cell's bunk (`jail_cell`, the jail's own
## use point) where he waits. Kept on the book (`kept`) till let go, and saved with the folk. **Let go**
## (`let_go`): G at the cell (`jail_cell_door`, else the jail's door) or a held E at a bound man (#1876) frees him; he walks
## off. Each answered as the arrest is: the news (`jailed`, `let_go`), regard (`jailed`/`jailed_him`;
## `let_go_shooter` costs trust, `let_go_man` is liked, `let_go_him`), the witnesses' `react.jailed` and
## `react.let_go`. A scene's man is never walked in or let go here.
## Merge 3, **the drunk tank** (TownDrunk's way for Sarge, made any man's): a townsman past the line (in a
## drink block `drunk_after_h` or more, or a man with the meta `drunk`), G at him with the badge on and no gun
## out walks him to the jail (`tank.lead`; G again, or `lead_lost_m` off, lets him be: `tank.let_go`). At its
## door he goes in (`tank`) to sleep it off: on the book (`why` drunk, `until` the sober hour, `sober_until`),
## out of the world till then, then back to his day; let go frees him early. Answered: the news (TownNews.bar
## `jailed_drunk`), regard (`jailed_drunk`, his own `jailed_drunk_him`), his `tank.jail` and a hearer's
## `react.jailed_drunk`. Sarge stays TownDrunk's (his own facts, news and regard): he uses the sober hour
## (`sober_until`), the walk (`walk_behind`), G's aim (`faced`), the hearers and `sleep_off` from here.
## Merge 4, **look the other way**: a crime the town expects the deputy to answer (first, a townsmen's fight:
## TownNews.fight) within `look_m` of him with the badge on opens his window (`crime`). He answers it by
## arresting, shouting (G, Events.shouted), laying hands on either man, or stepping between them (within
## `between_m` of either); left `look_s`, he `looked_away`: the news (TownNews.law `looked_away`, held by the
## wronged man), regard (`looked_away` for those who saw him, the wronged man's to him), the witnesses'
## `react.looked_away`. A scene's men and an act's are never a crime here (TownNews.is_fight).

var folk: ValleyFolk
var d: Dictionary = {}
## What was answered: [verb, whom, shooter, witnesses (pids), lines said].
var log: Array = []
## The jail's book (#1433 merge 2): key (his person_id, else `man_<n>`) -> {since (the folk's absolute
## hours), why (`shooter` or `man`), whom (his person_id, may be empty), name, folk (a townsman: out of
## the world on the book)}. Kept till let go (Sean's default: a cell holds till then).
var kept := {}
## The bodies in the cells now (key -> HumanBody): not saved (a load keeps the book, not the man).
var _cells := {}
## Men Harlan's arrested (to be walked to the jail): the bodies, checked each step.
var _bound: Array[HumanBody] = []
## Drunks Harlan's walking to the jail (#1433 merge 3): person_id -> seconds to his next step's order.
var _led := {}
var _n_men := 0
## Crimes the deputy's yet to answer (#1433 merge 4): {rid, at, who, whom, left (s), harlan}.
var _windows: Array = []
## Men Harlan's taken for a crime and is walking in (#993: a thief), not drunks: person_id -> {why, until, harlan}.
var _why := {}


func _init(f: ValleyFolk, dials: Dictionary = {}) -> void:
	folk = f
	d = dials
	Events.person_arrested.connect(_on_arrested)
	Events.deed.connect(_on_deed)
	Events.shouted.connect(_on_shouted)
	Events.person_died.connect(_on_died)


func _n(k: String, dflt: float) -> float:
	return float(d.get(k, dflt))


func _on_arrested(person: Node, by: Node) -> void:
	if by is Player and person is HumanBody:
		if arrested(person as HumanBody, by as Player) and not _bound.has(person):
			_bound.append(person as HumanBody)


## A man on the book (kept, bound, led) who died is off it: nobody lets a dead man go (#1433 merge 5: the lab's
## kept townsman died of illness in the cell and was let go twenty days on, and so told of it).
func _on_died(p: Node, _cause: StringName) -> void:
	if not p is HumanBody:
		return
	var man := p as HumanBody
	_bound.erase(man)
	_led.erase(man.person_id)
	_why.erase(man.person_id)
	for k: String in kept.keys():
		var e: Dictionary = kept[k]
		if _cells.get(k) == man or (man.person_id != &"" and String(e.whom) == String(man.person_id)):
			kept.erase(k)
			_cells.erase(k)
			if e.get("folk", false):
				folk.kept_out.erase(man.person_id)
			log.append(["died_kept", String(man.person_id), false, [], 0, k])


## Harlan arrested `man`: the news, the regard and the witnesses' lines. False if it's a scene's.
func arrested(man: HumanBody, harlan: Node3D) -> bool:
	if folk == null or man == null or not is_instance_valid(man):
		return false
	var whom := man.person_id
	if SceneHold.answers_for(&"arrest", man) or (folk.news != null and folk.news._is_story(whom)):
		return false  # a scene's own arrest (No Law's, No Justice's): it answers it its own way
	var at := man.global_position
	var shooter := folk.news != null and folk.news.held_shooter(whom)
	var saw: Array[StringName] = []
	if folk.regard != null:
		saw = folk.regard.saw_harlan("arrest_shooter" if shooter else "arrest_man", at, harlan, null, [], false, man)
		folk.regard.saw_harlan("arrested_him", at, harlan, man, [], true)
	if folk.news != null:
		folk.news.law(&"arrest", man, harlan, at, {"grave": shooter})
	var said := _witnesses_say("react.arrest", saw, at, {"law": "shooter" if shooter else "man"}, whom)
	log.append(["arrest", String(whom), shooter, saw.map(func(p: StringName) -> String: return String(p)), said])
	return true


## The `speak` nearest calm men of `saw` say a line `on` asks for (the folk's `_later`, a beat on by
## their distance). Returns how many did.
func _witnesses_say(on: String, saw: Array[StringName], at: Vector3, extra: Dictionary, whom: StringName) -> int:
	if folk.barks == null:
		return 0
	var men: Array[HumanBody] = []
	for pid: StringName in saw:
		var m := folk.folk_man(pid)
		if m != null and pid != whom and not folk._person(pid).has("act"):
			men.append(m)
	men.sort_custom(func(a: HumanBody, b: HumanBody) -> bool:
		return a.global_position.distance_to(at) < b.global_position.distance_to(at))
	var name := folk.news.name_of(whom) if folk.news != null and whom != &"" else "that man"
	var slots := {"whom": name, "Whom": TownNews._cap(name)}
	var n := 0
	for m: HumanBody in men:
		if n >= int(_n("speak", 2.0)):
			break
		var b := m.get_node_or_null(^"Brain") as CivilianBrain
		if not TownNews._calm(b) or not b.may_speak():
			continue
		var ctx := folk.bark_ctx(m.person_id, m)
		ctx.merge(extra, true)
		var l := folk.barks.pick(on, ctx, folk.town_day(), folk._ran, slots)
		if l.is_empty():
			continue
		folk._later.append([folk._ran + _n("say_s", 1.5) + _n("say_per_m", 0.15) * m.global_position.distance_to(at), m, String(l[1]), null, 0.0, {"tier": Speech.Tier.PLAYER, "key": String(l[0])}])
		folk.heard.append([String(m.person_id), String(l[0]), String(l[1])])
		n += 1
	return n


# --- The jail and let go (merge 2) ----------------------------------------------------------------------

## Where a man's walked to: the jail's door (its place, else the walk in front of it). (TownDrunk's too.)
func jail_door() -> Vector3:
	if folk.places != null and folk.places.has(&"jail"):
		return folk.places.at(&"jail")
	return folk.spot_point(folk.spot("jail_walk"))[0]


## A spot in the jail's own space ([at, faces]), or [] with no jail building (the lab, a bare test).
func _jail_spot(id: String) -> Array:
	var sp := folk.spot(id)
	if sp.is_empty() or (sp.has("hall") and not (folk.halls.has(String(sp.hall)) and is_instance_valid(folk.halls[String(sp.hall)]))):
		return []
	return folk.spot_point(sp)


## Where G lets a kept man go: by his cell's door, else the jail's.
func cell_door() -> Vector3:
	var at := _jail_spot("jail_cell_door")
	return at[0] if not at.is_empty() else jail_door()


static func _brain(man: HumanBody) -> OutlawBrain:
	return man.get_node_or_null(^"Brain") as OutlawBrain if man != null and is_instance_valid(man) else null


func _key(man: HumanBody) -> String:
	if man.has_meta(&"law_key"):
		return String(man.get_meta(&"law_key"))
	var k := String(man.person_id)
	if k == "" or kept.has(k):
		_n_men += 1
		k = "man_%d" % _n_men
	man.set_meta(&"law_key", k)
	return k


## Each physics step (ValleyFolk): a bound man walked to the jail's door goes in; a kept townsman's
## day waits (TownDrunk's way for Sarge).
func step(_delta: float) -> void:
	var p := _player()
	_let_go_step(p, _delta)
	for i in range(_bound.size() - 1, -1, -1):
		if not is_instance_valid(_bound[i]):
			_bound.remove_at(i)  # (a stranger, gone with the hours: #2279)
			continue
		var m := _bound[i]
		var b := _brain(m)
		if b == null or not (b.arrested_by is Player) or not m.physiology.is_conscious():
			_bound.remove_at(i)
			continue
		var door := jail_door()
		if b.follow and Vector2(m.global_position.x - door.x, m.global_position.z - door.z).length() < _n("jail_in_m", 2.5):
			_bound.remove_at(i)
			jailed(m, b.arrested_by)
	_tank_step(_delta, p)
	look_step(_delta)
	sober_step()
	for k: String in kept:
		var e: Dictionary = kept[k]
		if not e.get("folk", false):
			continue
		var pd := folk._person(StringName(String(e.whom)))
		var blk := folk.block_now(pd, folk.hour())
		if not blk.is_empty():
			folk.kept_out[StringName(String(e.whom))] = ValleyFolk.block_key(blk)  # in the cell: his day waits


## The drunks slept it off by now off the book: back to their day when the roster next looks (the lab's
## place_all calls it too).
func sober_step() -> void:
	for k: String in kept.keys():
		var e: Dictionary = kept[k]
		if e.has("until") and folk._abs_hours() >= float(e.until):
			var his: Variant = _cells.get(k)
			if not e.get("folk", false) and his != null and is_instance_valid(his):
				if folk.daybook != null and folk.daybook.seen_man_at((his as HumanBody).global_position):
					continue  # (a stranger's time's up: out and gone when you're not looking, #2279)
				(his as HumanBody).queue_free()
			_cells.erase(k)
			kept.erase(k)
			folk.kept_out.erase(StringName(String(e.whom)))
			log.append(["sober", String(e.whom), false, [], 0, k])


## `man` put in the jail by `harlan`: the news, the regard, the lines; on the book; a townsman out of
## the world, any other man on a cell's bunk. Bodiless men (the lab's tokens) the same. The key, or "".
## `why` (#993: `theft`) names it on the book; `until` (the folk's absolute hours) frees him then (sober_step).
func jailed(man: HumanBody, harlan: Node3D, why := "", until := -1.0) -> String:
	if folk == null or man == null or not is_instance_valid(man):
		return ""
	var whom := man.person_id
	if SceneHold.answers_for(&"arrest", man) or (folk.news != null and folk.news._is_story(whom)):
		return ""
	var at := man.global_position
	var shooter := folk.news != null and folk.news.held_shooter(whom)
	var saw := _answer(&"jailed", "jailed", "jailed_him", man, whom, at, harlan, shooter)
	var k := _key(man)
	var townsman := whom != &"" and not folk._person(whom).is_empty()
	kept[k] = {"since": folk._abs_hours(), "why": why if why != "" else ("shooter" if shooter else "man"), "whom": String(whom),
			"name": folk.news.name_of(whom) if folk.news != null and whom != &"" else "", "folk": townsman}
	if TownStrangers.is_one(whom) and folk.happen != null:
		kept[k].why = kept[k].why if shooter else "strangers"
		until = folk.happen.strangers.free_at() if until < 0.0 else until
	if until >= 0.0:
		kept[k]["until"] = until
	if townsman:
		folk.state[whom] = &"in"
		folk._going_to[whom] = [&"jail", &"sit"]
		folk._gone(whom)
	else:
		_bound.erase(man)
		_cells[k] = man
		var b := _brain(man)
		if b != null:
			b.follow = false  # he waits in there
		var slot := _free_slot(k)
		kept[k]["slot"] = slot
		var cell := cell_spot(slot)
		if not cell.is_empty():
			man.global_position = cell[0]
			man.face(cell[1])
			man.set_meta(&"kept", true)  # (G there is let go, not the arrest's come-on: PlayerWounds)
	log[-1].append(k)
	if folk.badge != null:
		folk.badge.job.booked(whom, String(kept[k].why), String(kept[k].name))  # (the deputy's fee, and the doctor's reading: #2259)
	if folk.happen != null:
		folk.happen.on_law(&"jailed", whom)
	return k


## The first cell with nobody of ours in it but `k`.
func _free_slot(k: String) -> int:
	var taken := {}
	for o: String in kept:
		if o != k and _cells.has(o):
			taken[int(kept[o].get("slot", 0))] = true
	for i in 3:
		if not taken.has(i):
			return i
	return 0


## Where a man sits in cell `slot` (0 the first), as `_jail_spot`.
func cell_spot(slot: int) -> Array:
	var first := _jail_spot("jail_cell")
	if slot <= 0 or first.is_empty():
		return first
	var u := folk.roster.hall_use("jail", "cell_%d_bunk" % (slot + 1))
	return [u[0], u[1]] if u.size() > 1 else first


## The man kept by `key` got out by his friends (#2292): off the book, with nobody's word for it. His body, or null.
func taken_out(key: String) -> HumanBody:
	if not kept.has(key):
		return null
	var man: Variant = _cells.get(key)
	log.append(["taken_out", String(kept[key].whom), false, [], 0, key])
	kept.erase(key)
	_cells.erase(key)
	if man == null or not is_instance_valid(man):
		return null
	(man as HumanBody).remove_meta(&"kept")
	return man as HumanBody


## The kept man by `key` freed by `harlan`: his hands, the book, the news, regard and lines; he walks off.
func let_go(key: String, harlan: Node3D) -> bool:
	if not kept.has(key):
		return false
	var e: Dictionary = kept[key]
	kept.erase(key)
	var whom := StringName(String(e.whom))
	if folk.badge != null:
		folk.badge.job.freed(whom)
	var man: HumanBody = _cells.get(key)
	var in_cell := _cells.has(key)
	_cells.erase(key)
	if man != null and not is_instance_valid(man):
		man = null
	if e.get("folk", false):
		folk.kept_out.erase(whom)  # back to his day when the roster next looks
		man = folk.folk_man(whom)
	var at := man.global_position if man != null else cell_door()
	_answer(&"let_go", "let_go_shooter" if e.why == "shooter" else "let_go_man", "let_go_him", man, whom, at, harlan,
			e.why == "shooter")
	log[-1].append(key)
	if folk.happen != null:
		if TownStrangers.is_one(whom) and man != null:
			folk.happen.strangers.night.loose[whom] = man  # (its body's theirs again, #2292)
		folk.happen.on_law(&"let_go", whom)
	_free(man, harlan, in_cell)
	return true


## Let go a bound man Harlan has by him (not yet in): as `let_go`, never kept.
func let_go_bound(man: HumanBody, harlan: Node3D) -> bool:
	var b := _brain(man)
	if b == null or b.arrested_by != harlan:
		return false
	if SceneHold.answers_for(&"arrest", man) or (folk.news != null and folk.news._is_story(man.person_id)):
		return false
	_bound.erase(man)
	var shooter := folk.news != null and folk.news.held_shooter(man.person_id)
	_answer(&"let_go", "let_go_shooter" if shooter else "let_go_man", "let_go_him", man, man.person_id, man.global_position,
			harlan, shooter)
	_free(man, harlan, false)
	return true


## His hands freed and off he walks, away from Harlan (`walk_off_m`); out of a cell, from the jail's door
## (PROPOSED: he's put out at the door, not walked through the building, which has no ways for him yet).
func _free(man: HumanBody, harlan: Node3D, in_cell: bool) -> void:
	var b := _brain(man)
	if b == null:
		return
	man.remove_meta(&"kept")
	var door := jail_door()
	if in_cell:
		man.global_position = door
	var away := man.global_position - (harlan.global_position if harlan != null else door)
	away.y = 0.0
	b.let_go(man.global_position + (away.normalized() if away.length() > 0.1 else Vector3.FORWARD) * _n("walk_off_m", 40.0))


## The town's answer to a jail verb: the news (`verb`), regard (`deed` for those who saw, `his` the man's
## own), the nearest calm witnesses' `react.<verb>`. Logged; returns who saw.
func _answer(verb: StringName, deed: String, his: String, man: HumanBody, whom: StringName, at: Vector3, harlan: Node3D,
		shooter: bool) -> Array[StringName]:
	var saw: Array[StringName] = []
	if folk.regard != null:
		saw = folk.regard.saw_harlan(deed, at, harlan, null, [], false, man)
		if man != null:
			folk.regard.saw_harlan(his, at, harlan, man, [], true)
		elif whom != &"":
			folk.regard.done_to(whom, his)  # out of the world on the book: his all the same
	if folk.news != null:
		folk.news.law(verb, man, harlan, at, {"grave": shooter, "whom": whom})
	var said := _witnesses_say("react." + String(verb), saw, at, {"law": "shooter" if shooter else "man"}, whom)
	log.append([String(verb), String(whom), shooter, saw.map(func(p: StringName) -> String: return String(p)), said])
	return saw


## G at the cell: the words when there's a kept man by (else "": not this shout's).
func shout_words(p: Node3D) -> String:
	if _crime_near(p):
		return "Break it up! That's enough."  # (#1433 merge 5: before the drunk tank's G, or a drunk by took it)
	if _kept_by(p) != "":
		return "Go on. You're free to go."
	if not _led.is_empty():
		return "Go on home, then. Easy."
	# The town drunk (TownDrunk, #1529): G walking him or leaving off is the law's word, not a challenge.
	var sarge := folk.drunk.shout_for(p as Player) if folk != null and folk.drunk != null else &""
	if sarge == &"let_go":
		return "Go on home, then. Easy."
	if sarge == &"lead":
		return "Come on. You're sleeping this off in the jail."
	return "Come on. You're sleeping this off in the jail." if drunk_in_front(p as Player) != null else ""


func shouted(p: Node3D) -> void:
	var k := _kept_by(p)
	if _crime_near(p):
		answered(p)
	elif k != "":
		let_go(k, p)
	elif not _led.is_empty():
		for pid: StringName in _led.keys():
			stop_lead(pid)
	elif folk != null and folk.drunk != null and folk.drunk.take_shout(p as Player):
		pass
	else:
		var m := drunk_in_front(p as Player)
		if m != null:
			lead(m)


## A crime's window open within `look_m` of Harlan: his G is his word on it, whoever else is by.
func _crime_near(p: Node3D) -> bool:
	if p == null:
		return false
	for w: Dictionary in _windows:
		if p.global_position.distance_to(w.at as Vector3) <= _n("look_m", 15.0):
			return true
	return false


## The kept man let go from where Harlan stands: within `let_go_m` of the cell's door, the first kept.
func _kept_by(p: Node3D) -> String:
	if kept.is_empty() or p == null:
		return ""
	var d := cell_door()
	if Vector2(p.global_position.x - d.x, p.global_position.z - d.z).length() > _n("let_go_m", 3.0):
		return ""
	var best := ""
	var near := INF
	for k: String in kept:  # a man in a cell before one on the book alone; of two, the nearest
		var m: Variant = _cells.get(k)
		best = k if best == "" and _cells.has(k) else best
		if m != null and is_instance_valid(m) and (m as HumanBody).global_position.distance_to(p.global_position) < near:
			near = (m as HumanBody).global_position.distance_to(p.global_position)
			best = k
	return best if best != "" else String(kept.keys()[0])


## A bound man of Harlan's in reach, in front of him (not one in a cell), or null.
func bound_in_reach(p: Player) -> HumanBody:
	if p == null or p.wounds == null:
		return null
	var h: HumanBody = p.wounds._given_up_in_reach()
	var b := _brain(h)
	return h if b != null and b.arrested_by == p else null


## E is this (PlayerDoors' `claims_use`): a bound man of Harlan's in reach he may let go, and E not
## another thing's (a door under the crosshair, a man in your arms). Held, TownLaw's step lets him go.
func claims_use(p: Player) -> bool:
	return may_let_go(p) != null


## The bound man a held E would let go (#1876: E pressed for a door or a man in your arms let Kett go
## twice, unwarned): in reach and before you, not an act's prisoner (the meta `no_let_go`: No Justice's
## Kett), and E not wanted by a door under the crosshair or the carry. Else null.
func may_let_go(p: Player) -> HumanBody:
	var h := bound_in_reach(p)
	if h == null or h.has_meta(&"no_let_go"):
		return null
	if p.carry != null and (p.carry.carrying() or p.carry.man_here() != null):
		return null
	if p.doors != null and p.doors._aim() != null:
		return null
	return h


var _let_go_e := 0.0
var _let_go_man: HumanBody
var _let_go_told_t := -INF


## Letting a bound man go is its own act (#1876): a held E (`let_go_hold_s`) at him, a prompt saying so
## while he's before you. A tap does nothing; a press begun for something else never runs on into it.
func _let_go_step(p: Player, delta: float) -> void:
	var h := may_let_go(p) if p != null and p.input_enabled else null
	var e := p != null and p.input_enabled and Input.is_action_pressed(&"interact")
	if h == null or h != _let_go_man:
		_let_go_man = h
		# (a press already held when he came before you isn't for him)
		_let_go_e = -INF if e else 0.0
	if h == null:
		return
	if folk._ran - _let_go_told_t > _n("let_go_told_s", 4.0) and p.wounds and p.wounds.hint("Hold E: untie him and let him go", 2.0):
		_let_go_told_t = folk._ran
	if not e:
		_let_go_e = 0.0
		return
	_let_go_e += delta
	if _let_go_e >= _n("let_go_hold_s", 1.2):
		_let_go_e = -INF
		if let_go_bound(h, p):
			p.wounds.say("\"Go on. Get out of here.\"", 2.0)


func _player() -> Player:
	return folk.get_tree().get_first_node_in_group(&"player") as Player if folk.is_inside_tree() else null


# --- The drunk tank (merge 3) -----------------------------------------------------------------------------

## Past the line: a townsman (not Sarge, TownDrunk's; not an act's) in the world, conscious, `drunk_after_h`
## or more into a drink block; or any man with the meta `drunk` (true or false, as set).
func drunk(man: HumanBody) -> bool:
	if man == null or not is_instance_valid(man) or not man.physiology.is_conscious():
		return false
	if man.has_meta(&"drunk"):
		return bool(man.get_meta(&"drunk"))
	var pid := man.person_id
	var pd := folk._person(pid) if pid != &"" else {}
	if pid == TownDrunk.ID or pd.is_empty() or pd.has("act") or folk.state.get(pid) != &"in":
		return false
	var h := folk.hour()
	var b := folk.block_now(pd, h)
	return String(b.get("do", "")) == "drink" and ValleyFolk.since(h, float(b.get("from", h))) >= _n("drunk_after_h", 1.0)


## `m` before Harlan's eyes: within `max_m` of his camera and `deg` of where he looks (G's aim, Sarge's too).
static func faced(p: Player, m: Node3D, max_m: float, deg := 25.0) -> bool:
	if p == null or m == null or p.camera == null:
		return false
	var to := m.global_position + Vector3.UP * 1.3 - p.camera.global_position
	return to.length() <= max_m and rad_to_deg((-p.camera.global_basis.z).angle_to(to)) <= deg


## Two men in line: a metre nearer is worth this much nearer the middle; and two this close to each other in your view
## are both the one you're looking at (deg).
const IN_LINE_DEG := 1.0
const SAME_DEG := 3.0


## How far `m` is from the middle of your view (deg, across it: his head or his boots; a little more the further off he
## is), INF if you don't face him within `max_m`.
static func off_view(p: Player, m: HumanBody, max_m: float) -> float:
	if not faced(p, m, max_m, 40.0):
		return INF
	var fwd := -p.camera.global_basis.z
	var to := m.global_position - p.camera.global_position
	return rad_to_deg(absf(Vector2(fwd.x, fwd.z).angle_to(Vector2(to.x, to.z)))) + Vector2(to.x, to.z).length() * IN_LINE_DEG


## Is `m` the man you're looking at, of `people` on their feet within `max_m`? G is his or nobody's (#2230: G at Sarge
## took the miner beside him).
static func looked_at(p: Player, m: HumanBody, people: Dictionary, max_m: float) -> bool:
	var his := off_view(p, m, max_m)
	if his == INF:
		return false
	for v: Variant in people.values():
		var o := v as HumanBody if is_instance_valid(v) else null
		if o != null and o != m and not o.limp and off_view(p, o, max_m) < his - SAME_DEG:
			return false
	return true


## The drunk G would walk to the jail: the badge on, no gun out, the drunk townsman you're looking at.
func drunk_in_front(p: Player) -> HumanBody:
	if p == null or not StoryState.has_fact("nolaw.deputy") or (p.drink != null and p.drink.gun_out()):
		return null
	var best: HumanBody = null
	var best_off := INF
	for pid: StringName in folk.people:
		var m: HumanBody = folk.people[pid]
		if m == null or not is_instance_valid(m) or _led.has(pid) or not drunk(m) or not faced(p, m, _n("lead_m", 4.0)):
			continue
		if SceneHold.answers_for(&"arrest", m) or (folk.news != null and folk.news._is_story(pid)):
			continue
		if folk.happen != null and folk.happen.tomorrow.come_over(pid):
			continue  # (he's come over to have it out: that first, and no hint held over what he says, #2256)
		var off := off_view(p, m, _n("lead_m", 4.0))
		if off < best_off:
			best_off = off
			best = m
	return best if best != null and looked_at(p, best, folk.people, _n("lead_m", 4.0)) else null


## Walk `m` to the jail: his day waits while he comes (as Sarge's), his word on it.
func lead(m: HumanBody) -> void:
	var pid := m.person_id
	_led[pid] = 0.0
	folk.state[pid] = &"called"
	_his_line(m, "tank.lead")


## Leave off walking him: back to his day, walking; his word on it. A man taken for a crime (#993) is let go:
## answered as `let_go` is (the news, regard, the witnesses'), his hands his own.
func stop_lead(pid: StringName) -> void:
	if not _led.has(pid):
		return
	_led.erase(pid)
	folk.state[pid] = &"in"
	folk._due[pid] = true
	var m := folk.folk_man(pid)
	walk_over(m)
	if _why.has(pid):
		var e: Dictionary = _why[pid]
		_why.erase(pid)
		if m != null:
			_answer(&"let_go", "let_go_man", "let_go_him", m, pid, m.global_position, e.harlan as Node3D, false)
		if folk.happen != null:
			folk.happen.on_law(&"let_go", pid)
		return
	if m != null:
		_his_line(m, "tank.let_go")


## Harlan takes `m` for a crime (#993: a thief) and walks him to the jail, as a drunk's walked: the arrest
## answered (the news, regard, the witnesses'), his day waiting while he comes; at the door `jailed` (`why`,
## kept till `until`); G again lets him go. False if he's a scene's or an act's.
func take(m: HumanBody, harlan: Node3D, why := "theft", until := -1.0) -> bool:
	if m == null or not is_instance_valid(m) or not arrested(m, harlan):
		return false
	var pid := m.person_id
	answered(harlan, m)
	_led[pid] = 0.0
	_why[pid] = {"why": why, "until": until, "harlan": harlan}
	folk.state[pid] = &"called"
	return true


## Is `pid` being walked in for a crime (not a drunk)?
func taking(pid: StringName) -> bool:
	return _why.has(pid) and _led.has(pid)


func _tank_step(delta: float, p: Player) -> void:
	for pid: StringName in _led.keys():
		var m := folk.folk_man(pid)
		if p == null or m == null or not m.physiology.is_conscious() or m.global_position.distance_to(p.global_position) > _n("lead_lost_m", 10.0):
			stop_lead(pid)
			continue
		var door := jail_door()
		if Vector2(m.global_position.x - door.x, m.global_position.z - door.z).length() < _n("jail_in_m", 2.5):
			if _why.has(pid):
				var e: Dictionary = _why[pid]
				_why.erase(pid)
				_led.erase(pid)
				walk_over(m)
				jailed(m, p, String(e.why), float(e.until))
			else:
				tank(m, p)
			continue
		_led[pid] = float(_led[pid]) - delta
		if float(_led[pid]) > 0.0:
			continue
		_led[pid] = 0.5
		var b := m.get_node_or_null(^"Brain") as CivilianBrain
		if b != null:
			folk.roster._stand_up(b)  # (sat at a table he never got up for it: his chair kept him, #2248)
		walk_behind(b, m, p, door)


## A pace behind Harlan on his way to `door`; the last of it, the door itself (TownDrunk's walk, shared).
static func walk_behind(b: CivilianBrain, m: HumanBody, p: Node3D, door: Vector3) -> void:
	if b == null:
		return
	var back := m.global_position - p.global_position
	back.y = 0.0
	if back.length() < 0.01:
		back = -p.global_basis.z
	var to := p.global_position + back.normalized() * 1.2 if p.global_position.distance_to(door) > 3.0 else door
	# He keeps up (#2206: at your walk, 2.8 m/s to his 1.2, he was ten metres behind and "let go" in six
	# seconds): his own pace within a pace or two of you, quicker the further he's fallen back.
	b.walk_speed = lerpf(CivilianBrain.WALK, KEEP_UP, clampf((back.length() - 1.5) / 2.5, 0.0, 1.0))
	b.go_to(to, door + Vector3.UP * 1.5)


## A led man's best pace behind you (m/s: a little over your walk), and his own pace back once it's over.
const KEEP_UP := 3.2
static func walk_over(m: HumanBody) -> void:
	var b := m.get_node_or_null(^"Brain") as CivilianBrain if m != null and is_instance_valid(m) else null
	if b != null:
		b.walk_speed = CivilianBrain.WALK


## The sober hour from now: `until_h` (`sober_h`) the next morning; today's if it's still more than
## `sober_late_h` before it (a drunk put in at 3 in the morning is out at 9).
func sober_until(until_h := -1.0) -> float:
	if until_h < 0.0:
		until_h = _n("sober_h", 9.0)
	var now := folk._abs_hours()
	var day_start := floorf(now / 24.0) * 24.0
	return day_start + until_h + (24.0 if fmod(now, 24.0) >= until_h - _n("sober_late_h", 3.0) else 0.0)


## `pid` into the jail to sleep (out of the world, the book's `in` the jail).
func sleep_off(pid: StringName) -> void:
	folk.state[pid] = &"in"
	folk._going_to[pid] = [&"jail", &"sleep"]
	folk._gone(pid)


## The townsfolk within `m` of `at` who'd hear it (in the world, conscious), but `skip`.
func hearers(at: Vector3, skip: Array, m: float) -> Array:
	var out: Array = []
	for pid: StringName in folk.people:
		var h: HumanBody = folk.people[pid]
		if skip.has(pid) or h == null or not is_instance_valid(h) or not h.physiology.is_conscious():
			continue
		if folk.state.get(pid) != &"in" or h.global_position.distance_to(at) > m:
			continue
		out.append(h)
	return out


## His own line (`on`), if he's a word for it.
func _his_line(m: HumanBody, on: String) -> void:
	var b := m.get_node_or_null(^"Brain") as CivilianBrain
	if folk.barks == null or (b != null and not b.may_speak()):
		return
	var l := folk.barks.pick(on, folk.bark_ctx(m.person_id, m), folk.town_day(), folk._ran)
	if l.is_empty():
		return
	folk.say_soon(m, String(l[1]), {"tier": Speech.Tier.PLAYER, "key": String(l[0])})
	folk.heard.append([String(m.person_id), String(l[0]), String(l[1])])


## `man` walked in at the jail's door drunk, by `harlan`: answered (the news `jailed_drunk`, regard, his
## line and a hearer's), on the book till sober, out of the world. Bodiless men the same. The key, or "".
func tank(man: HumanBody, harlan: Node3D) -> String:
	if folk == null or man == null or not is_instance_valid(man):
		return ""
	var whom := man.person_id
	_led.erase(whom)
	walk_over(man)
	if whom == &"" or folk._person(whom).is_empty() or SceneHold.answers_for(&"arrest", man) \
			or (folk.news != null and folk.news._is_story(whom)):
		return ""
	var at := man.global_position
	var hear := hearers(at, [whom], float(folk.drunk.d.get("hear_m", 12.0)) if folk.drunk != null else 12.0)
	var saw: Array[StringName] = []
	if folk.regard != null:
		saw = folk.regard.saw_harlan("jailed_drunk", at, harlan, null, hear, false, man)
		folk.regard.saw_harlan("jailed_drunk_him", at, harlan, man, [], true)
	if folk.news != null:
		folk.news.bar(&"jailed_drunk", hear + [man], at, whom)
	_his_line(man, "tank.jail")
	var said := _witnesses_say("react.jailed_drunk", saw, at, {}, whom)
	log.append(["jailed_drunk", String(whom), false, saw.map(func(q: StringName) -> String: return String(q)), said])
	var k := _key(man)
	kept[k] = {"since": folk._abs_hours(), "why": "drunk", "whom": String(whom), "name": folk.news.name_of(whom) if folk.news != null else "",
			"folk": true, "until": sober_until()}
	sleep_off(whom)
	log[-1].append(k)
	if folk.badge != null:
		folk.badge.job.booked(whom, "drunk", String(kept[k].name))
	return k


# --- Look the other way (merge 4) ------------------------------------------------------------------------

func _on_deed(actor: Node, kind: StringName, target: Node, at: Vector3) -> void:
	if folk == null or folk.news == null:
		return
	if actor is Player:
		if target != null:
			answered(actor as Node3D, target)  # his hands (or his gun) on a man in it
		return
	if folk.news.is_fight(actor, kind, target):
		crime(folk.news.fight(actor as HumanBody, target as HumanBody, at), _player())


func _on_shouted(speaker: Node, _kind: StringName) -> void:
	if speaker is Player:
		answered(speaker as Node3D)


## A crime (a TownNews record: the fight's) with the deputy by (`harlan`, the badge on, within `look_m`):
## his window opens, `look_s` to answer it in (once a record). True if it opened.
func crime(r: Dictionary, harlan: Node3D, on := "react.looked_away") -> bool:
	if r.is_empty() or harlan == null or not is_instance_valid(harlan) or not StoryState.has_fact("nolaw.deputy"):
		return false
	if harlan.global_position.distance_to(r.at as Vector3) > _n("look_m", 15.0):
		return false
	for w: Dictionary in _windows:
		if int(w.rid) == int(r.id):
			return false
	_windows.append({"rid": int(r.id), "at": r.at, "who": r.who, "whom": r.whom, "left": _n("look_s", 20.0), "harlan": harlan,
			"on": on})
	return true


## Harlan answered the crimes near him: shouted (`target` null) within `look_m`, or laid hands on a man in one.
func answered(harlan: Node3D, target: Node = null) -> void:
	for i in range(_windows.size() - 1, -1, -1):
		var w: Dictionary = _windows[i]
		if target != null:
			var id := TownNews.id_of(target)
			if id == w.who or id == w.whom:
				_answered(i)
		elif harlan.global_position.distance_to(w.at as Vector3) <= _n("look_m", 15.0):
			_answered(i)


func _answered(i: int) -> void:
	var w: Dictionary = _windows[i]
	_windows.remove_at(i)
	log.append(["answered_crime", String(w.whom), false, [], 0])


## The crimes' windows run down (`delta` s): stepped between, answered; run out, looked away.
func look_step(delta: float) -> void:
	for i in range(_windows.size() - 1, -1, -1):
		var w: Dictionary = _windows[i]
		var harlan: Node3D = w.harlan
		if harlan == null or not is_instance_valid(harlan):
			_windows.remove_at(i)
			continue
		var between := false
		for id: StringName in [StringName(w.who), StringName(w.whom)]:
			var m := folk.folk_man(id)
			if m != null and m.global_position.distance_to(harlan.global_position) <= _n("between_m", 2.0):
				between = true
		if between:
			_answered(i)
			continue
		w.left = float(w.left) - delta
		if float(w.left) <= 0.0:
			_windows.remove_at(i)
			looked_away(w)


## Harlan left the crime `w` unanswered: the news (held by the wronged man and those who saw Harlan),
## regard (`looked_away`, the wronged man's to him), the nearest calm witnesses' `react.looked_away`.
func looked_away(w: Dictionary) -> void:
	var harlan: Node3D = w.harlan
	var whom := StringName(w.whom)
	var man := folk.folk_man(whom)
	var at: Vector3 = man.global_position if man != null else w.at
	var saw: Array[StringName] = []
	if folk.regard != null:
		saw = folk.regard.saw_harlan("looked_away", at, harlan, null, [], false, man)
		if man != null:
			folk.regard.saw_harlan("looked_away", at, harlan, man, [], true)
		else:
			folk.regard.done_to(whom, "looked_away")
	if folk.news != null:
		folk.news.law(&"looked_away", man, harlan, at, {"whom": whom})
	# (a theft's witnesses say what fits a theft, #993: `on`, the moment the window was opened with)
	var said := _witnesses_say(String(w.get("on", "react.looked_away")), saw, at, {}, whom)
	log.append(["looked_away", String(whom), false, saw.map(func(p: StringName) -> String: return String(p)), said])


## The crimes waiting on him (the bridge's, the tests').
func windows() -> Array:
	return _windows.map(func(w: Dictionary) -> Dictionary: return {"rid": w.rid, "who": w.who, "whom": w.whom, "left": w.left})


func to_dict() -> Dictionary:
	return {"kept": kept.duplicate(true), "n": _n_men}


func from_dict(s: Dictionary) -> void:
	kept = (s.get("kept", {}) as Dictionary).duplicate(true)
	_n_men = int(s.get("n", 0))
	_cells.clear()
	_bound.clear()
	_led.clear()
	_why.clear()
	_windows.clear()


## For the bridge's `read law`.
func report() -> Dictionary:
	return {"log": log.slice(-20), "kept": kept.duplicate(true), "bound": _bound.size(), "led": _led.keys(), "windows": windows()}
