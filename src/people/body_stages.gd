class_name BodyStages
extends RefCounted
## The body's stages at the undertaker's (#1984; Sean's two additions on #1744; step 1 of #1747, the
## dead stay dead; data config/body_stages.json). A dead man the undertaker takes (FolkDayBook's
## `to_undertaker`) is kept, not freed: his own body, his wounds on him, goes through the stages in
## order (carried in, the cellar's cooling board on ice, washed and dressed in a shroud, his coffin,
## the front window, carried to the grave, buried), each a saved fact (`body.<dead>` = the stage,
## StoryState.when its start) with a state you can see, built from the shop's own props.
##
## Watched (you in the room his body or its next place is in; for the window, on the street in front
## of it), the undertaker does the stage: called out of his day, he walks to its use point and works
## there; a change in one room is made in front of you, a move between rooms only once you're in
## neither (he asks you to give him the room, once). Unwatched, the clock moves it on: as many stages
## as the hours cover (a sleep, a ride, a load), each started when the one before fell due.
##
## Simulate what's seen, let time do what isn't (CLAUDE.md's performance rule): his body is limp and
## its parts frozen where it's laid (a dead man in a box doesn't move), ticked as the resting dead are.
## Only the dead in `dead` go through it now (Earl); #1747 adds everyone else.

const PATH := "res://config/body_stages.json"
const ORDER: Array[String] = ["in", "cellar", "dressed", "coffined", "window", "carried", "buried"]
## How often (s) it looks: the clock, who's watching, who's passing.
const LOOK_EVERY := 0.5

static var _data := {}

var vf: ValleyFolk
## dead id -> his body (HumanBody, limp, dead; not one of the folk's people).
var bodies := {}
## dead id -> the stage his body and the shop are shown at now ("" to build again).
var _shown := {}
## dead id -> the things the stage put out: {node (a Node3D of sheets, ice, wedges, the lamp)}.
var _extra := {}
## The undertaker at a stage in front of you: {dead, stage, t, sent, said}.
var work := {}
## The carry to the grave (CoffinCarry) and whose it is.
var carry: CoffinCarry
var carry_dead := ""
## Passers-by stopped at the window: pid -> [seconds left, his brain]; pid -> town day he remarked.
var _stopped := {}
var _remarked := {}
## Following him down: said this visit, and whether he sent you up.
var _down_said := false
var barred := false
## What happened, for tests and the bridge: [kind, ...].
var log: Array = []
## Tests: his respect for you, in place of the town's (NAN: the town's).
var respect_override := NAN
var _look := 0.0


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = parsed if parsed is Dictionary else {}
	return _data


func _init(folk: ValleyFolk) -> void:
	vf = folk


static func stage_of(dead: String) -> String:
	return String(StoryState.get_fact("body.%s" % dead, ""))


static func goes_through(dead: String) -> bool:
	return dead in (data().get("dead", []) as Array)


static func _stage(id: String) -> Dictionary:
	for s: Dictionary in data().get("stages", []):
		if String(s.id) == id:
			return s
	return {}


static func _next(id: String) -> String:
	var i := ORDER.find(id)
	return ORDER[i + 1] if i >= 0 and i + 1 < ORDER.size() else ""


## The undertaker's shop (SpecBuilding) or null.
func shop() -> Node3D:
	return CoffinStock.shop(vf.get_tree()) if vf.is_inside_tree() else null


# --- Taken in ---------------------------------------------------------------------------------------

## FolkDayBook.to_undertaker: `man` (his body, or null: never made in this world) taken to the shop.
## True if it's kept here (the caller doesn't free it).
func take(id: StringName, man: HumanBody) -> bool:
	var dead := String(id)
	if not goes_through(dead) or shop() == null:
		return false
	var keep := man != null and is_instance_valid(man) and not man.physiology.alive
	if keep:
		FolkRoster._strip_brain(man)
		bodies[dead] = man
	# (a live man handed over by a set-up's facts is freed by the caller, and a dead one made)
	_shown[dead] = ""
	if stage_of(dead) == "":
		var c := _clock()
		_set_stage(dead, "in", c.day if c else 1, _hour())
		log.append(["in", dead])
		# Come in so late the story's past his showing (a mission set up past it, a long sleep): buried.
		_catch_up(dead)
	_look = 0.0  # (shown on the next physics frame: a body's made and laid there, not in _process)
	return keep and bodies.has(dead)


func _set_stage(dead: String, stage: String, day: int, hour: float) -> void:
	StoryState.set_fact("body.%s" % dead, stage, day, hour)


# --- Each frame ---------------------------------------------------------------------------------

func step(delta: float) -> void:
	_stop_step(delta)
	if carry != null:
		_carry_step(delta)
	if not work.is_empty():
		_work_step(delta)
	_look -= delta
	if _look > 0.0:
		return
	_look = LOOK_EVERY
	for d: Variant in data().get("dead", []):
		var dead := String(d)
		var st := stage_of(dead)
		if st == "" or (st == "buried" and _shown.get(dead, "") == "buried"):
			continue
		if _shown.get(dead, "") != st:
			if not _show(dead, st):
				continue
		if st == "carried" and carry == null and not _watched(dead, "window") and not _watched(dead, "buried"):
			_go(dead, "buried", _abs_now())  # (carried up while you slept: a load lands after it)
			continue
		_advance(dead)
		if stage_of(dead) == "window":
			_passers(dead)
	_down_step()


## Brought in line with the story after a load (SaveGame, after its people: his body's there by then).
static func sync(tree: SceneTree) -> void:
	var folk := tree.get_first_node_in_group(&"valley_folk") as ValleyFolk if tree else null
	if folk == null or folk.stages == null:
		return
	folk.stages.refresh()


func refresh() -> void:
	for d: Variant in data().get("dead", []):
		_shown[String(d)] = ""
	work.clear()
	_look = 0.0


# --- The clock --------------------------------------------------------------------------------

func _clock() -> DayCycle:
	if vf._clock == null or not is_instance_valid(vf._clock):
		vf.daybook.hour()
	return vf._clock if vf._clock and is_instance_valid(vf._clock) else null


func _hour() -> float:
	return vf.daybook.hour()


func _abs_now() -> float:
	return vf.daybook._abs_hours()


static func _abs_of(when: Variant) -> float:
	var w: Array = when if when is Array else [1, 0.0]
	return float(w[0]) * 24.0 + maxf(float(w[1]), 0.0)


## The sheriff's funeral's day (FolkDayBook._funeral_step's), -1 while he isn't dead.
func _funeral_day() -> int:
	if StoryState.get_fact("nolaw.sheriff") != "dead":
		return -1
	var died := int((StoryState.when.get("nolaw.sheriff", [1, 0.0]) as Array)[0])
	return died + int(vf._funeral_data.get("days_after", 1))


## When the funeral's mourners set out (hours[0] - gather_h) on its day, absolute.
func _gather_abs() -> float:
	var fd := _funeral_day()
	if fd < 0:
		return INF
	var hours: Array = vf._funeral_data.get("hours", [10.0, 11.5])
	return float(fd) * 24.0 + float(hours[0]) - float(vf._funeral_data.get("gather_h", 2.0))


## When stage `st` (begun at `from`, absolute hours) falls due to end: INF while it can't yet.
func _due_at(st: String, from: float) -> float:
	var s := _stage(st)
	if s.has("after_h"):
		return from + float(s.after_h)
	if s.has("from_h"):
		var day := floori(from / 24.0)
		var at := float(day) * 24.0 + float(s.from_h)
		return at if at >= from else at + 24.0
	if s.has("out_h"):
		if StoryState.has_fact("nolaw.funeral"):
			return from
		var fd := _funeral_day()
		return maxf(from, float(fd) * 24.0 + float(s.out_h)) if fd >= 0 else INF
	return INF


## Unwatched, the clock's: every stage whose end has come, each begun when the last fell due. A stage
## whose change you'd see waits (`_watched`); the undertaker's called to do it in front of you.
func _advance(dead: String) -> void:
	for _i in ORDER.size():
		var st := stage_of(dead)
		if st in ["carried", "buried", ""]:
			return
		var from := _abs_of(StoryState.when.get("body.%s" % dead))
		var due := _due_at(st, from)
		var now := _abs_now()
		if now < due:
			return
		var nxt := _next(st)
		if st == "window" and now >= _gather_abs():
			nxt = "buried"  # (the funeral's mourners on their way: he went in before them, unseen)
		if _watched(dead, st) or _watched(dead, nxt):
			_call_to_work(dead, st)
			return
		_go(dead, nxt, due)


## On to stage `nxt` as of `at` (absolute hours; the day and hour its fact keeps).
func _go(dead: String, nxt: String, at: float) -> void:
	if nxt == "":
		return
	var at2 := minf(at, _abs_now())
	var day := floori(at2 / 24.0)
	_set_stage(dead, nxt, day, at2 - float(day) * 24.0)
	log.append([nxt, dead])
	work.clear()
	if nxt == "carried":
		_start_carry(dead)
	elif nxt == "buried":
		_bury(dead)
	_show(dead, nxt)


## Taken in past his showing (the funeral's mourners already set out: a mission set up past it, a
## long sleep): buried at once, unseen, his box out of the showroom (unless you're in it to see it go).
func _catch_up(dead: String) -> void:
	if (StoryState.has_fact("nolaw.funeral") or _abs_now() >= _gather_abs()) and not _watched(dead, "coffined"):
		_go(dead, "buried", _abs_now())
		return
	_advance(dead)


# --- Watched -----------------------------------------------------------------------------------------

## The room (`rooms` id of the shop's spec) the player's in, "street" in front of the long window
## within `pass.see_m`, else "".
func _your_room() -> String:
	var p := vf.get_tree().get_first_node_in_group(&"player") as Node3D
	var bu := shop()
	if p == null or bu == null:
		return ""
	return room_at(bu, p.global_position)


func room_at(bu: Node3D, at: Vector3) -> String:
	var l := bu.global_transform.affine_inverse() * at
	var level := "cellar" if l.y < 0.0 else ("upper" if l.y > 3.6 else "ground")
	for r: Dictionary in (bu.get(&"spec") as Dictionary).get("rooms", []):
		var rc: Array = r.get("rect", [])
		if String(r.get("level", "")) == level and rc.size() == 4 and l.x >= float(rc[0]) and l.x <= float(rc[2]) and l.z >= float(rc[1]) and l.z <= float(rc[3]):
			return String(r.id)
	var w: Array = (data().places.window as Dictionary).at
	if l.z < 0.0 and Vector2(l.x - float(w[0]), l.z - float(w[2])).length() < float(data().pass.see_m):
		return "street"
	return ""


## The room stage `st`'s place is in.
static func room_of(st: String) -> String:
	match String(_stage(st).get("where", "")):
		"trap":
			return "body_room"
		"board":
			return "cellar"
		"coffin", "window":
			return "showroom"
	return ""


## Would you see his body at stage `st` (or the grave, carried and after)?
func _watched(dead: String, st: String) -> bool:
	if st == "":
		return false
	var mine := _your_room()
	var r := room_of(st)
	if r != "" and mine == r:
		return true
	if st == "window" and mine == "street":
		return true
	if st == "coffined" and mine == "street":
		return _you_see_body(dead)
	if st in ["carried", "buried"]:
		return vf._you_see(_grave_at(), 60.0)
	return false


func _you_see_body(dead: String) -> bool:
	var man: HumanBody = bodies.get(dead)
	return man != null and is_instance_valid(man) and vf._you_see(FolkDayBook._body_at(man), 15.0)


## The undertaker to the stage's work point, called out of his day (once); he works there `work_s`.
func _call_to_work(dead: String, st: String) -> void:
	if not work.is_empty() and String(work.dead) == dead and String(work.stage) == st:
		return
	var s := _stage(st)
	var u := vf.roster.call_out(&"undertaker", true)
	var use := vf.roster.hall_use(String(data().get("building", "undertaker")), String(s.get("work", "")))
	if u == null or use.is_empty():
		return  # (not his to do now: a scene has him; it waits for the clock, unwatched)
	var b := u.get_node_or_null(^"Brain") as CivilianBrain
	if b == null:
		return
	b.rest_pose = &"stand"
	b.go_to(use[0], use[1])
	work = {"dead": dead, "stage": st, "t": 0.0, "at": use[0], "look": use[1], "said": false, "man": u}
	log.append(["work", dead, st])


func _work_step(delta: float) -> void:
	var u: HumanBody = work.get("man")
	var b := u.get_node_or_null(^"Brain") as CivilianBrain if u != null and is_instance_valid(u) else null
	var dead := String(work.dead)
	var st := String(work.stage)
	if b == null or not u.physiology.is_conscious() or stage_of(dead) != st or vf.state.get(&"undertaker") != &"called":
		_work_over()
		return
	var at: Vector3 = work.at
	if Vector2(u.global_position.x - at.x, u.global_position.z - at.z).length() > 0.9:
		return
	if barred and room_of(st) == "cellar" and _your_room() == "cellar":
		b.rest_pose = &"stand"
		return  # (he sent you up: he won't work with you down here)
	b.rest_pose = &"tend"
	u.face(work.look)
	work.t = float(work.t) + delta
	if float(work.t) < float(_stage(st).get("work_s", 30.0)):
		return
	var nxt := _next(st)
	if st == "window" and _abs_now() >= _gather_abs():
		nxt = "buried"
	# One room: done in front of you. Between rooms: once you're in neither (he asks for the room once).
	var same := room_of(st) == room_of(nxt) and room_of(st) != ""
	if nxt == "carried":
		same = true  # (the lid on in front of you; the carry's own walk shows the rest)
	if not same and (_watched(dead, st) or _watched(dead, nxt)):
		if not work.said:
			work.said = true
			_say(b, "undertaker.step_out")
		return
	_go(dead, nxt, _abs_now())
	_work_over()


func _work_over() -> void:
	var u: HumanBody = work.get("man")
	if u != null and is_instance_valid(u):
		var b := u.get_node_or_null(^"Brain") as CivilianBrain
		if b:
			b.rest_pose = &"stand"
		if vf.state.get(&"undertaker") == &"called" and (carry == null or carry.lead != u):
			vf.roster.call_over(&"undertaker")
	work.clear()


# --- Following him down ("This is no place for you, Deputy") ---------------------------------------

func respect() -> float:
	if not is_nan(respect_override):
		return respect_override
	return float(vf.regard.opinions(&"undertaker").get("respect", 0.0)) if vf.regard else 0.0


func _down_step() -> void:
	if _your_room() != "cellar":
		_down_said = false
		barred = false
		return
	if _down_said:
		return
	var body_down := false
	for d: Variant in data().get("dead", []):
		if room_of(stage_of(String(d))) == "cellar":
			body_down = true
	var u := vf.roster.folk_man(&"undertaker")
	var bu := shop()
	if not body_down or u == null or bu == null or room_at(bu, u.global_position) != "cellar":
		return
	var b := u.get_node_or_null(^"Brain") as CivilianBrain
	if b == null:
		return
	_down_said = true
	var p := vf.get_tree().get_first_node_in_group(&"player") as Node3D
	if p:
		u.face(p.global_position + Vector3.UP * 1.5)
	var stay := respect() >= float(data().get("respect_stay", 0.15))
	barred = not stay
	_say(b, "undertaker.down")
	vf._later.append([vf._ran + 2.6, u, _line("undertaker.stay" if stay else "undertaker.upstairs", "undertaker")])
	log.append(["down", "stay" if stay else "upstairs"])


func _line(key: String, who: String) -> String:
	var lines: Array = (data().get("lines", {}) as Dictionary).get(key, [])
	if lines.is_empty():
		return ""
	return String(lines[TownScript.seed_of(who, key + str(vf.daybook.town_day())) % lines.size()])


func _say(b: CivilianBrain, key: String) -> void:
	var t := _line(key, String(b.body.person_id))
	if t != "":
		b.say_line(t)
		log.append(["said", String(b.body.person_id), key, t])


# --- Townsfolk at the window ---------------------------------------------------------------------

## How he takes the dead man: by his card (`regard`), else his dials.
func remark_kind(pid: StringName, dead: String, dials: Dictionary) -> String:
	var r: Dictionary = (data().get("regard", {}) as Dictionary).get(dead, {})
	if r.has(String(pid)):
		return String(r[String(pid)])
	var pd: Dictionary = data().pass
	if float(dials.get("nerve", 0.5)) < float(pd.get("away_nerve", 0.35)):
		return "away"
	if float(dials.get("nosy", 0.5)) >= float(pd.get("stare_nosy", 0.65)):
		return "stare"
	return "plain"


func _passers(dead: String) -> void:
	var bu := shop()
	if bu == null:
		return
	var pd: Dictionary = data().pass
	var w: Array = (data().places.window as Dictionary).at
	var glass := bu.global_transform * Vector3(float(w[0]), float(bu.get(&"floor_top")), 0.0)
	var day := vf.daybook.town_day()
	for pid: StringName in vf.people:
		if _stopped.has(pid) or int(_remarked.get(pid, -1)) == day or pid == &"undertaker":
			continue
		var man: HumanBody = vf.people[pid]
		if man == null or not is_instance_valid(man) or not man.physiology.is_conscious() or man.limp:
			continue
		var b := man.get_node_or_null(^"Brain") as CivilianBrain
		if b == null or b.held or b.mood != CivilianBrain.Mood.CALM:
			continue
		var l := bu.global_transform.affine_inverse() * man.global_position
		if l.z >= 0.0 or Vector2(man.global_position.x - glass.x, man.global_position.z - glass.z).length() > float(pd.get("m", 4.5)):
			continue
		_remarked[pid] = day
		var kind := remark_kind(pid, dead, b.dials)
		log.append(["pass", String(pid), kind])
		if kind == "away":
			continue  # (a glance, and he walks on)
		var span: Array = pd.get("stare_s" if kind == "stare" else "stop_s", [6.0, 14.0])
		var u := float(TownScript.seed_of(String(pid), "window") % 1000) / 1000.0
		b.held = true
		man.face(glass + Vector3.UP * 0.8)
		man.set_pose(&"stand")
		_stopped[pid] = [lerpf(float(span[0]), float(span[1]), u), b]
		_say(b, "pass." + kind)


func _stop_step(delta: float) -> void:
	if _stopped.is_empty():
		return
	for pid: StringName in _stopped.keys():
		var e: Array = _stopped[pid]
		e[0] = float(e[0]) - delta
		var b: CivilianBrain = e[1]
		if not is_instance_valid(b) or float(e[0]) <= 0.0 or b.mood != CivilianBrain.Mood.CALM:
			if is_instance_valid(b):
				b.held = false
			_stopped.erase(pid)


## Who's stopped at the window now (tests).
func stopped() -> Array:
	return _stopped.keys()


# --- What's shown -------------------------------------------------------------------------------

## His body: the one kept, a save's (found by his id among the dead), or made of his card.
func body_of(dead: String) -> HumanBody:
	var man: HumanBody = bodies.get(dead)
	if man != null and is_instance_valid(man) and not man.is_queued_for_deletion():
		return man
	for n: Node in vf.get_tree().get_nodes_in_group(&"people"):
		var h := n as HumanBody
		if h != null and String(h.person_id) == dead and not h.is_queued_for_deletion() and not h.physiology.alive and vf.people.get(h.person_id) != h:
			bodies[dead] = h
			return h
	var p := vf.roster._person(StringName(dead))
	if p.is_empty() or vf.get_parent() == null:
		return null
	man = vf.roster._make(p)
	vf.get_parent().add_child(man)
	man.physiology.spared = false
	man.physiology._die(&"gunshot")
	man._was_alive = false  # (dead already: nothing told)
	_limp(man)
	bodies[dead] = man
	return man


## The shop and his body as stage `st` has them. False if there's no shop to show it in.
func _show(dead: String, st: String) -> bool:
	var bu := shop()
	if bu == null:
		return false
	var ex: Node3D = _extra.get(dead)
	if ex != null and is_instance_valid(ex):
		ex.queue_free()
	_extra.erase(dead)
	var s := _stage(st)
	var where := String(s.get("where", ""))
	var furnish := bu.get(&"_furnish") as Node3D
	var ft := float(bu.get(&"floor_top"))
	var places: Dictionary = data().places
	var coffin := CoffinStock.prop(bu, CoffinStock.claim(dead, _day(), _hour())) if where in ["coffin", "window"] else null
	if where == "carried":
		coffin = CoffinStock.prop(bu, CoffinStock.claim(dead, _day(), _hour()))
	_set_window(bu, where in ["window", "carried"], coffin)
	_set_board(bu, where == "board")
	if coffin != null and bu.is_ancestor_of(coffin):
		_lid(coffin, where == "carried")
	_shown[dead] = st
	if where in ["carried", "grave", ""]:
		_free_body(dead)
		if where == "grave":
			_mound(dead)
		return true
	var man := body_of(dead)
	if man == null:
		return true
	ex = Node3D.new()
	ex.name = "BodyStage_%s" % dead
	furnish.add_child(ex)
	_extra[dead] = ex
	var up := Vector3.UP
	var feet := Vector3.ZERO
	var head := Vector3.FORWARD
	var floor_y := NAN
	match where:
		"trap":
			var pl: Dictionary = places.trap
			feet = furnish.global_transform * (PropKit.vec(pl.feet) + Vector3.UP * ft)
			head = furnish.global_basis * PropKit.vec(pl.head)
			floor_y = feet.y
		"board", "coffin", "window":
			var key := "coffin" if where == "window" else where
			var pl: Dictionary = places[key]
			var prop: Node3D = coffin if key == "coffin" else CoffinStock.prop(bu, String(pl.prop))
			if prop == null:
				return true
			feet = prop.global_transform * PropKit.vec(pl.feet)
			head = prop.global_basis * PropKit.vec(pl.head)
			up = prop.global_basis.y.normalized()
			floor_y = feet.y
	head = head.normalized()
	var z := -up
	var rig := Transform3D(Basis(head.cross(z), head, z).orthonormalized(), feet + up * float(data().get("lie_up", 0.11)))
	_lay(man, rig)
	var cover := String(s.get("sheet", ""))
	if cover != "":
		_sheet(ex, man, cover == "shroud", floor_y)
	if s.get("ice", false):
		_ice(ex, CoffinStock.prop(bu, String((places.board as Dictionary).prop)))
	if where == "window":
		_window_extras(ex, bu, coffin)
	return true


func _day() -> int:
	var c := _clock()
	return c.day if c else 1


## Limp as a save's dead are made (nobody sees him fall: he was dead already).
static func _limp(man: HumanBody) -> void:
	var was := man._restoring
	man._restoring = true
	man.go_limp()
	man._restoring = was


## His limp body laid out straight under `rig` and held there (frozen: a laid-out man doesn't move).
func _lay(man: HumanBody, rig: Transform3D) -> void:
	if not man.limp:
		_limp(man)
	if man.parts_parked:
		PartsSync.unpark(man)
	for sid: StringName in man.parts:
		var rb := man.parts[sid] as RigidBody3D
		if rb:
			rb.freeze = false
	man.lay_straight(rig)
	for sid: StringName in man.parts:
		var rb := man.parts[sid] as RigidBody3D
		if rb:
			rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
			rb.freeze = true


## A sheet over all of him (the doctor's), or a white shroud to his chin (washed and dressed).
func _sheet(ex: Node3D, man: HumanBody, shroud: bool, floor_y: float) -> void:
	var pts := PackedVector3Array()
	for sid: StringName in man.parts:
		if shroud and sid in [&"head", &"neck"]:
			continue
		pts.append((man.parts[sid] as Node3D).global_position)
	if pts.size() < 2:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Shroud" if shroud else "Sheet"
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.93, 0.92, 0.88) if shroud else Color(0.86, 0.84, 0.78)
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.mesh = FolkIndoors.sheet_mesh(pts, 0.08 if shroud else 0.14, floor_y)
	ex.add_child(mi)
	mi.global_transform = Transform3D.IDENTITY


## Ice from the bin in blocks under the cooling board.
func _ice(ex: Node3D, board: Node3D) -> void:
	if board == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.78, 0.86, 0.9, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.15
	for a: Array in data().get("ice_blocks", []):
		var mi := MeshInstance3D.new()
		mi.name = "Ice"
		var bm := BoxMesh.new()
		bm.size = Vector3(0.3, 0.22, 0.24)
		mi.mesh = bm
		mi.material_override = mat
		ex.add_child(mi)
		mi.global_transform = board.global_transform * Transform3D(Basis(Vector3.UP, float(a[0]) * 0.7), PropKit.vec(a))
	ex.set_meta(&"ice", true)


## The cooling board's own stand-in sheet (a body's form with nothing under it) put away while he's
## on it, back after.
func _set_board(bu: Node3D, his: bool) -> void:
	var board := CoffinStock.prop(bu, String((data().places.board as Dictionary).prop)) as KitProp
	if board == null:
		return
	for id: Variant in (data().places.board as Dictionary).get("hide", []):
		var m := member(board, String(id))
		if m == null or m.visible == not his:
			continue
		if his:
			board.unbatch(m)
		_member_show(m, not his)


## The coffin's lid on or off (off: put by, out of sight; the prop lab's call where it stands).
func _lid(coffin: Node3D, on: bool) -> void:
	var k := coffin as KitProp
	var m := member(k, "lid") if k else null
	if m == null or m.visible == on:
		return
	if not on:
		k.unbatch(m)
	_member_show(m, on)


## A kit prop's member by its kit id (members are named `<structure>/<id>`).
static func member(k: KitProp, id: String) -> StructureMember:
	if k == null:
		return null
	for m: StructureMember in k.get_members():
		if String(m.member_id) == id or String(m.member_id).ends_with("/" + id):
			return m
	return null


static func _member_show(m: StructureMember, on: bool) -> void:
	m.visible = on
	m.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


## The window as it is with him in it (`his`): his coffin and its trestles at the glass, tilted to the
## street; the samples moved aside. Back as dressed after.
func _set_window(bu: Node3D, his: bool, coffin: Node3D) -> void:
	var pl: Dictionary = data().places.window
	var ft := float(bu.get(&"floor_top"))
	var moves := {}
	for id: String in (pl.get("aside", {}) as Dictionary):
		var a: Array = pl.aside[id]
		moves[id] = Transform3D(Basis(Vector3.UP, deg_to_rad(float(a[3]))), Vector3(float(a[0]), ft + float(a[1]), float(a[2])))
	var at := PropKit.vec(pl.at) + Vector3.UP * ft
	var yaw := Basis(Vector3.UP, deg_to_rad(float(pl.get("facing", 0.0))))
	moves[String(pl.trestles)] = Transform3D(yaw, at)
	if coffin != null:
		var half := 0.29
		var tilt := Basis(Vector3.RIGHT, -deg_to_rad(float(pl.get("tilt_deg", 18.0))))
		var pivot := Transform3D(yaw, at + Vector3(0.0, 0.56, 0.0)) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -half))
		moves[CoffinStock.coffin_of(_who_of(coffin))] = pivot * Transform3D(tilt, Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, half))
	for id: String in moves:
		var p := CoffinStock.prop(bu, id)
		if p == null or not bu.is_ancestor_of(p):
			continue
		if his:
			if not p.has_meta(&"stage_home"):
				p.set_meta(&"stage_home", p.transform)
			p.transform = moves[id]
		elif p.has_meta(&"stage_home"):
			p.transform = p.get_meta(&"stage_home")
			p.remove_meta(&"stage_home")


func _who_of(coffin: Node3D) -> String:
	for d: Variant in data().get("dead", []):
		if CoffinStock.prop(shop(), CoffinStock.coffin_of(String(d))) == coffin:
			return String(d)
	return ""


## The wedges under the coffin's back edge and the lamp on a crate at his head (lit by the clock).
func _window_extras(ex: Node3D, bu: Node3D, coffin: Node3D) -> void:
	var pl: Dictionary = data().places.window
	var ft := float(bu.get(&"floor_top"))
	if coffin != null:
		var rise := 0.58 * sin(deg_to_rad(float(pl.get("tilt_deg", 18.0))))
		var wood := StandardMaterial3D.new()
		wood.albedo_color = Color(0.42, 0.33, 0.24)
		for x: float in [-0.7, 0.7]:
			var mi := MeshInstance3D.new()
			mi.name = "Wedge"
			var bm := BoxMesh.new()
			bm.size = Vector3(0.12, rise, 0.14)
			mi.mesh = bm
			mi.material_override = wood
			ex.add_child(mi)
			mi.position = PropKit.vec(pl.at) + Vector3(x, ft + 0.56 + rise * 0.5, 0.22)
	var crate := PropKit.spawn(&"crate", &"body_stage_crate")
	crate.name = "LampCrate"
	ex.add_child(crate)
	crate.position = PropKit.vec(pl.lamp) + Vector3.UP * ft
	var top := PropKit.bounds(crate.definition).end.y
	var lamp := OilLamp.new()
	lamp.name = "WindowLamp"
	var hrs: Array = pl.get("lamp_hours", [17, 7])
	lamp.lit_from_hour = int(hrs[0])
	lamp.lit_until_hour = int(hrs[1])
	lamp.energy = 0.9
	lamp.light_range = 5.0
	ex.add_child(lamp)
	lamp.position = crate.position + Vector3.UP * top


## The window's lamp (tests).
func window_lamp(dead: String) -> OilLamp:
	var ex: Node3D = _extra.get(dead)
	return ex.get_node_or_null(^"WindowLamp") as OilLamp if ex != null and is_instance_valid(ex) else null


func _free_body(dead: String) -> void:
	var man := bodies.get(dead) as HumanBody
	bodies.erase(dead)
	if man != null and is_instance_valid(man):
		man.queue_free()
	# (a save's body of him, made again by a load: he's in his box now)
	for n: Node in vf.get_tree().get_nodes_in_group(&"people"):
		var h := n as HumanBody
		if h != null and String(h.person_id) == dead and vf.people.get(h.person_id) != h and not h.physiology.alive:
			h.queue_free()


# --- To the grave ----------------------------------------------------------------------------------

func _grave_at() -> Vector3:
	var g: Array = vf._funeral_data.get("grave", [-104.0, -197.0])
	var o: Array = data().get("grave_xz", [-7.5, -1.5])
	var x := float(g[0]) + float(o[0])
	var z := float(g[1]) + float(o[1])
	return Vector3(x, vf.ground(x, z), z)


## The lid on, his body in the box: the undertaker and his help (the funeral's bearers) carry it up.
func _start_carry(dead: String) -> void:
	var bu := shop()
	if bu == null:
		return
	var p := CoffinStock.prop(bu, CoffinStock.claim(dead, _day(), _hour()))
	if p != null:
		_lid(p, true)
	_free_body(dead)
	var c := CoffinCarry.new()
	c.folk = vf
	c.shop = bu
	c.dead = dead
	var b: Array = vf._funeral_data.get("bearers", ["undertaker", "townsman"])
	c.door = vf.door(&"undertaker", vf._person(StringName(String(b[0]))))
	var g := _grave_at()
	c.near = g + Vector3(1.6, 0.05, 0.0)
	c.rest = Transform3D(Basis.IDENTITY, g + Vector3.UP * 0.06)
	c.lead = vf.roster.call_out(StringName(String(b[0])), true)
	c.help = vf.roster.call_out(StringName(String(b[1])), true)
	carry = c
	carry_dead = dead
	log.append(["carry", dead])


func _carry_step(delta: float) -> void:
	if carry.lead == null or carry.help == null or not is_instance_valid(carry.lead) or not is_instance_valid(carry.help) \
			or not carry._ok(carry.lead) or not carry._ok(carry.help):
		carry.put_down(vf.get_parent(), _day(), _hour())  # (nobody to carry it: there, unseen)
	else:
		carry.step(vf.get_parent(), delta, _day(), _hour(), not vf._you_see(_grave_at(), 60.0))
	if not carry.done():
		return
	var dead := carry_dead
	for m: HumanBody in [carry.lead, carry.help]:
		if m != null and is_instance_valid(m) and vf.state.get(m.person_id) == &"called":
			vf.roster.call_over(m.person_id)
	carry = null
	carry_dead = ""
	if stage_of(dead) == "carried":
		_go(dead, "buried", _abs_now())


## In the ground: his coffin out of the shop for good (`coffin_out`), off the hill once you're not
## looking, a mound where it went in.
func _bury(dead: String) -> void:
	var bu := shop()
	if bu != null:
		var id := CoffinStock.claim(dead, _day(), _hour())
		if id != "" and not CoffinStock.is_out(id):
			StoryState.set_fact("coffin_out.%s" % id, dead, _day(), _hour())
		var p := CoffinStock.prop(bu, id)
		if p != null and not bu.is_ancestor_of(p):
			CoffinStock._show(p, false)  # (carried up: into the ground)
		_set_window(bu, false, null)
		CoffinStock.on_dressed(bu)
	_free_body(dead)


func _mound(dead: String) -> void:
	var host := vf.get_parent()
	if host == null or host.get_node_or_null(NodePath("Grave_%s" % dead)) != null:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Grave_%s" % dead
	var bm := BoxMesh.new()
	bm.size = Vector3(0.95, 0.3, 2.1)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.24, 0.18)
	mat.roughness = 1.0
	mi.material_override = mat
	host.add_child(mi)
	mi.global_position = _grave_at() + Vector3.UP * 0.1


## His grave's mound (tests), or null.
func mound(dead: String) -> Node3D:
	var host := vf.get_parent()
	return host.get_node_or_null(NodePath("Grave_%s" % dead)) as Node3D if host else null
