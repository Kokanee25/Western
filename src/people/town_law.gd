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
## (`let_go`): G at the cell (`jail_cell_door`, else the jail's door) or E at a bound man frees him; he walks
## off. Each answered as the arrest is: the news (`jailed`, `let_go`), regard (`jailed`/`jailed_him`;
## `let_go_shooter` costs trust, `let_go_man` is liked, `let_go_him`), the witnesses' `react.jailed` and
## `react.let_go`. A scene's man is never walked in or let go here.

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
var _n_men := 0


func _init(f: ValleyFolk, dials: Dictionary = {}) -> void:
	folk = f
	d = dials
	Events.person_arrested.connect(_on_arrested)


func _n(k: String, dflt: float) -> float:
	return float(d.get(k, dflt))


func _on_arrested(person: Node, by: Node) -> void:
	if by is Player and person is HumanBody:
		if arrested(person as HumanBody, by as Player) and not _bound.has(person):
			_bound.append(person as HumanBody)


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
		folk._later.append([folk._ran + _n("say_s", 1.5) + _n("say_per_m", 0.15) * m.global_position.distance_to(at), m, String(l[1])])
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
	if p != null and p.input_enabled and Input.is_action_just_pressed(&"shove"):
		var h := bound_in_reach(p)
		if h != null and let_go_bound(h, p):
			p.wounds.say("\"Go on. Get out of here.\"", 2.0)
	for i in range(_bound.size() - 1, -1, -1):
		var m := _bound[i]
		var b := _brain(m)
		if b == null or not (b.arrested_by is Player) or not m.physiology.is_conscious():
			_bound.remove_at(i)
			continue
		var door := jail_door()
		if b.follow and Vector2(m.global_position.x - door.x, m.global_position.z - door.z).length() < _n("jail_in_m", 2.5):
			_bound.remove_at(i)
			jailed(m, b.arrested_by)
	for k: String in kept:
		var e: Dictionary = kept[k]
		if not e.get("folk", false):
			continue
		var pd := folk._person(StringName(String(e.whom)))
		var blk := folk.block_now(pd, folk.hour())
		if not blk.is_empty():
			folk.kept_out[StringName(String(e.whom))] = ValleyFolk.block_key(blk)  # in the cell: his day waits


## `man` put in the jail by `harlan`: the news, the regard, the lines; on the book; a townsman out of
## the world, any other man on a cell's bunk. Bodiless men (the lab's tokens) the same. The key, or "".
func jailed(man: HumanBody, harlan: Node3D) -> String:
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
	kept[k] = {"since": folk._abs_hours(), "why": "shooter" if shooter else "man", "whom": String(whom),
			"name": folk.news.name_of(whom) if folk.news != null and whom != &"" else "", "folk": townsman}
	if townsman:
		folk.state[whom] = &"in"
		folk._going_to[whom] = [&"jail", &"sit"]
		folk._gone(whom)
	else:
		_cells[k] = man
		var b := _brain(man)
		if b != null:
			b.follow = false  # he waits in there
		var cell := _jail_spot("jail_cell")
		if not cell.is_empty():
			man.global_position = cell[0]
			man.face(cell[1])
			man.set_meta(&"kept", true)  # (G there is let go, not the arrest's come-on: PlayerWounds)
	log[-1].append(k)
	return k


## The kept man by `key` freed by `harlan`: his hands, the book, the news, regard and lines; he walks off.
func let_go(key: String, harlan: Node3D) -> bool:
	if not kept.has(key):
		return false
	var e: Dictionary = kept[key]
	kept.erase(key)
	var whom := StringName(String(e.whom))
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
	return "Go on. You're free to go." if _kept_by(p) != "" else ""


func shouted(p: Node3D) -> void:
	var k := _kept_by(p)
	if k != "":
		let_go(k, p)


## The kept man let go from where Harlan stands: within `let_go_m` of the cell's door, the first kept.
func _kept_by(p: Node3D) -> String:
	if kept.is_empty() or p == null:
		return ""
	var d := cell_door()
	if Vector2(p.global_position.x - d.x, p.global_position.z - d.z).length() > _n("let_go_m", 3.0):
		return ""
	for k: String in kept:
		if _cells.has(k):
			return k  # a man in a cell before one on the book alone
	return String(kept.keys()[0])


## A bound man of Harlan's in reach, in front of him (not one in a cell), or null.
func bound_in_reach(p: Player) -> HumanBody:
	if p == null or p.wounds == null:
		return null
	var h: HumanBody = p.wounds._given_up_in_reach()
	var b := _brain(h)
	return h if b != null and b.arrested_by == p else null


## E is this (PlayerShove's `claims_use`): a bound man of Harlan's in reach. TownLaw's step lets him go.
func claims_use(p: Player) -> bool:
	return bound_in_reach(p) != null


func _player() -> Player:
	return folk.get_tree().get_first_node_in_group(&"player") as Player if folk.is_inside_tree() else null


func to_dict() -> Dictionary:
	return {"kept": kept.duplicate(true), "n": _n_men}


func from_dict(s: Dictionary) -> void:
	kept = (s.get("kept", {}) as Dictionary).duplicate(true)
	_n_men = int(s.get("n", 0))
	_cells.clear()
	_bound.clear()


## For the bridge's `read law`.
func report() -> Dictionary:
	return {"log": log.slice(-20), "kept": kept.duplicate(true), "bound": _bound.size()}
