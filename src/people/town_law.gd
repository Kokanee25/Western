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

var folk: ValleyFolk
var d: Dictionary = {}
## What was answered: [verb, whom, shooter, witnesses (pids), lines said].
var log: Array = []


func _init(f: ValleyFolk, dials: Dictionary = {}) -> void:
	folk = f
	d = dials
	Events.person_arrested.connect(_on_arrested)


func _n(k: String, dflt: float) -> float:
	return float(d.get(k, dflt))


func _on_arrested(person: Node, by: Node) -> void:
	if by is Player and person is HumanBody:
		arrested(person as HumanBody, by as Player)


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


## For the bridge's `read law`.
func report() -> Dictionary:
	return {"log": log.slice(-20)}
