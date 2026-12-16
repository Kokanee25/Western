extends TestCase
## The body's stages at the undertaker's (#1984; BodyStages, config/body_stages.json): Earl taken in
## the morning after the murder goes through them in order, each a saved fact with a state you can
## see; unwatched the clock moves him on, watched the undertaker does it with the shop's props; in the
## long window from the night after the murder to the funeral's morning, the townsfolk passing stop
## and remark; buried that morning; the undertaker's word when you follow him down.

const SLOT := "test_body_stages"

var holder: Node
var valley: ValleyWorld


func before_each() -> void:
	ValleyFolk.murder_auto = true
	StoryState.clear()


func after_each() -> void:
	StoryState.clear()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)
	var path := SaveGame.path_of(SLOT)
	for f: String in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)


func _valley() -> void:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _clock() -> DayCycle:
	return valley.get_node(^"DayCycle") as DayCycle


func _at(day: int, h: float, frames := 10) -> void:
	_clock().day = day
	_clock().set_time(h)
	await physics_frames(1)
	valley.folk._look = 0.0
	valley.folk.stages._look = 0.0
	await physics_frames(frames)


func _put(at: Vector3, toward := Vector3.INF) -> void:
	var p := _player()
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	if toward != Vector3.INF:
		p.rotation.y = atan2(-(toward.x - at.x), -(toward.z - at.z))


func _away() -> void:
	var f := valley.folk
	_put(f.lot_point("hotel", 4.0, -12.0), f.lot_point("hotel", 4.0, -40.0))


func _shop() -> Node3D:
	return valley.buildings.get("undertaker") as Node3D


## A point of the shop's (its use points' space: the ground floor at 1.15, the cellar's at -1.52).
func _in_shop(x: float, y: float, z: float) -> Vector3:
	return _shop().global_transform * Vector3(x, y, z)


## The night's over, the sheriff died on day 2 (the funeral day 3); Earl at the undertaker's from 7:00.
func _story() -> void:
	StoryState.set_fact("nolaw.murder", "done", 1, 22.0)
	StoryState.set_fact("nolaw.morning", true, 2, 6.0)
	StoryState.set_fact("nolaw.deputy", true, 2, 6.0)
	StoryState.set_fact("nolaw.sheriff", "dead", 2, 9.0)
	StoryState.set_fact("nolaw.sheriff_body", "undertaker", 2, 9.5)
	StoryState.set_fact("nolaw.funeral_due", "tomorrow", 2, 9.5)
	StoryState.set_fact("nolaw.earl", "undertaker", 2, 7.0)


func _stages() -> BodyStages:
	return valley.folk.stages


func _earl() -> HumanBody:
	return _stages().bodies.get("earl") as HumanBody


func _pelvis() -> Vector3:
	return FolkDayBook._body_at(_earl())


func _ex() -> Node3D:
	return _stages()._extra.get("earl") as Node3D


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _check_shown(st: String) -> void:
	var shop := _shop()
	var s := _stages()
	check_eq(BodyStages.stage_of("earl"), st, "the fact says %s" % st)
	var earl := _earl()
	var pine := CoffinStock.prop(shop, "display_1_coffin") as KitProp
	match st:
		"in":
			check(earl != null and not earl.physiology.alive and earl.limp, "his body, dead, laid out")
			check(earl != null and _flat(_pelvis(), _in_shop(9.34, 1.15, 9.35)) < 0.6, "on the trap's leaves in the body room (%s)" % (_pelvis() if earl else Vector3.ZERO))
			check(_ex() != null and _ex().get_node_or_null(^"Sheet") != null, "under a sheet")
		"cellar", "dressed":
			var board := CoffinStock.prop(shop, "cooling_board")
			check(earl != null and _flat(_pelvis(), board.global_position) < 0.6 and _pelvis().y > board.global_position.y + 0.6, "on the cooling board (%s, board %s)" % [_pelvis() if earl else Vector3.ZERO, board.global_position])
			check(_ex() != null and _ex().has_meta(&"ice"), "ice under it")
			check(_ex() != null and _ex().get_node_or_null(^"Shroud" if st == "dressed" else ^"Sheet") != null, "a shroud to his chin" if st == "dressed" else "under a sheet")
			check(not BodyStages.member(board as KitProp, "sheet").visible, "the board's stand-in sheet put by")
		"coffined":
			check(earl != null and _flat(_pelvis(), pine.global_position) < 0.6 and absf(_pelvis().y - pine.global_position.y - 0.13) < 0.12, "in his pine box (%s, box %s)" % [_pelvis() if earl else Vector3.ZERO, pine.global_position])
			check(not BodyStages.member(pine, "lid").visible, "its lid off")
		"window":
			var w := _in_shop(10.25, 1.15, 0.5)
			check(_flat(pine.global_position, w) < 0.5, "his coffin at the long window (%.2f m off)" % _flat(pine.global_position, w))
			check(pine.global_basis.y.angle_to(Vector3.UP) > deg_to_rad(10.0), "tilted to the street")
			check(earl != null and _flat(_pelvis(), w) < 0.7, "him in it")
			check(s.window_lamp("earl") != null, "a lamp at his head")
			var sample := CoffinStock.prop(shop, "window_2")
			check(_flat(sample.global_position, w) > 2.0, "the sample coffin moved aside")
		"buried":
			check(earl == null, "his body gone from the shop")
			check(pine == null or not pine.visible, "his coffin out of the showroom")
			check_eq(StoryState.get_fact("coffin_out.display_1_coffin"), "earl", "out for good: saved")
			check(s.mound("earl") != null, "a fresh grave on the hill")
			var sample := CoffinStock.prop(shop, "window_2")
			check(_flat(sample.global_position, _in_shop(10.25, 1.15, 1.25)) < 0.2, "the window's samples back")


## Unwatched: the clock moves him on, stage after stage, each with its state; a sleep across several
## lands on the right one.
func test_the_stages_in_order_unwatched() -> void:
	await _valley()
	_story()
	_away()
	await _at(2, 7.0)
	_check_shown("in")
	await _at(2, 7.6)
	_check_shown("cellar")
	await _at(2, 9.7)
	_check_shown("dressed")
	await _at(2, 11.8)
	_check_shown("coffined")
	await _at(2, 17.2)
	_check_shown("window")
	await _at(3, 6.0)
	_check_shown("window")
	await _at(3, 7.5, 60)
	var buried := await wait_until(func() -> bool: return BodyStages.stage_of("earl") == "buried", 60 * 20)
	check(buried, "carried up and buried before the funeral (%s)" % BodyStages.stage_of("earl"))
	await physics_frames(5)
	_check_shown("buried")
	var order := _stages().log.filter(func(e: Array) -> bool: return String(e[0]) in BodyStages.ORDER).map(func(e: Array) -> String: return String(e[0]))
	check_eq(order, BodyStages.ORDER as Array, "in order, none skipped")


## Slept from his coming in to the next noon: every stage between, and he's in the ground.
func test_a_sleep_across_the_stages() -> void:
	await _valley()
	_story()
	_away()
	await _at(2, 7.0)
	_check_shown("in")
	await _at(3, 12.0, 30)
	_check_shown("buried")
	var order := _stages().log.filter(func(e: Array) -> bool: return String(e[0]) in BodyStages.ORDER).map(func(e: Array) -> String: return String(e[0]))
	check_eq(order, ["in", "cellar", "dressed", "coffined", "window", "buried"], "each in turn (the funeral's morning past: no carry to watch)")


## Watched: you in the body room when he's due down, the undertaker comes and works at the trap; he
## won't move him with you there (asks for the room); you go, it's done.
func test_watched_the_undertaker_does_it() -> void:
	await _valley()
	_story()
	_away()
	await _at(2, 7.0)
	_check_shown("in")
	_put(_in_shop(8.4, 1.15, 7.0), _in_shop(9.34, 1.15, 9.3))
	await _at(2, 7.6, 10)
	check_eq(BodyStages.stage_of("earl"), "in", "watched: not moved on by the clock")
	check(not _stages().work.is_empty(), "the undertaker called to do it (%s)" % [_stages().log])
	var asked := await wait_until(func() -> bool: return _stages().log.any(func(e: Array) -> bool: return e[0] == "said" and e[2] == "undertaker.step_out"), 60 * 240)
	var u := valley.folk.folk_man(&"undertaker")
	check(asked, "he came, worked at the trap and asked for the room (%s, he's at %s)" % [_stages().work.get("t"), u.global_position if u else Vector3.ZERO])
	check(u != null and _flat(u.global_position, _in_shop(9.35, 1.15, 7.6)) < 1.2, "at the trap's end, the hoist's fall")
	check_eq(BodyStages.stage_of("earl"), "in", "not with you there")
	_away()
	var down := await wait_until(func() -> bool: return BodyStages.stage_of("earl") == "cellar", 60 * 10)
	check(down, "you gone: he's down in the cellar")
	await physics_frames(3)
	_check_shown("cellar")


## Saved mid-stage (washed and dressed), loaded into a new game: the same stage, his one body on the
## board in its shroud.
func test_a_save_mid_stage_loads_in_it() -> void:
	await _valley()
	_story()
	_away()
	await _at(2, 7.0)
	await _at(2, 9.7)
	_check_shown("dressed")
	var saved := SaveGame.save(get_tree(), SLOT)
	check_eq(saved.error, OK, "it saves")
	holder.queue_free()
	holder = null
	await physics_frames(3)
	var d := SaveGame.read(SLOT)
	check(not d.is_empty(), "it reads (%s)" % SaveGame.last_error)
	GameReset.clear_for_load(d)
	await _valley()
	await wait_until(func() -> bool: return SaveGame.pending.is_empty() and not SaveGame.coming_in, 120)
	await physics_frames(5)
	_stages()._look = 0.0
	await physics_frames(5)
	_check_shown("dressed")
	var earls := get_tree().get_nodes_in_group(&"people").filter(func(n: Node) -> bool: return n is HumanBody and (n as HumanBody).person_id == &"earl" and not n.is_queued_for_deletion())
	check_eq(earls.size(), 1, "one Earl")


## In the window from the night after the murder to the funeral's morning: lit by a lamp at night;
## gone after.
func test_earl_in_the_window_night_to_morning() -> void:
	await _valley()
	_story()
	_away()
	await _at(2, 7.0)
	await _at(2, 18.0)
	_check_shown("window")
	await _at(2, 22.5)
	var lamp := _stages().window_lamp("earl")
	check(lamp != null and lamp.lit, "the lamp lit at night")
	await _at(3, 5.0)
	_check_shown("window")
	await _at(3, 9.0, 30)
	_check_shown("buried")


## Townsfolk passing the window stop, look and remark by their regard of him; a man of no nerve
## glances and walks on; his card's friend speaks fondly.
func test_passers_by_stop_and_remark() -> void:
	await _valley()
	_story()
	_away()
	await _at(2, 7.0)
	await _at(2, 18.0)
	_check_shown("window")
	var s := _stages()
	check_eq(s.remark_kind(&"barkeep", "earl", {}), "fond", "the barkeep liked him (his card)")
	check_eq(s.remark_kind(&"miner", "earl", {}), "hard", "the miner knew what he was")
	check_eq(s.remark_kind(&"nobody", "earl", {"nerve": 0.2}), "away", "no nerve: looks away")
	check_eq(s.remark_kind(&"nobody", "earl", {"nosy": 0.8}), "stare", "nosy: stares")
	var f := valley.folk
	var man: HumanBody = null
	for pid: StringName in f.people:
		var m: HumanBody = f.people[pid]
		var b := m.get_node_or_null(^"Brain") as CivilianBrain if m else null
		if pid != &"undertaker" and b != null and not b.held and b.mood == CivilianBrain.Mood.CALM and m.physiology.is_conscious() and not m.limp \
				and s.remark_kind(pid, "earl", b.dials) != "away":
			man = m
			break
	check(man != null, "someone out in the street")
	if man == null:
		return
	man.global_position = _in_shop(10.25, 1.15, -2.4)
	s._look = 0.0
	var stopped := await wait_until(func() -> bool: return man.person_id in s.stopped(), 60 * 3)
	check(stopped, "%s stops at the window (%s)" % [man.person_id, s.log])
	var said := s.log.filter(func(e: Array) -> bool: return e[0] == "said" and e[1] == String(man.person_id))
	check(not said.is_empty() and String(said[0][2]).begins_with("pass."), "and says something (%s)" % [said])
	check((man.get_node(^"Brain") as CivilianBrain).held, "stood there looking")
	var gone := await wait_until(func() -> bool: return not man.person_id in s.stopped(), 60 * 30)
	check(gone and not (man.get_node(^"Brain") as CivilianBrain).held, "then goes on his way")
	s._look = 0.0
	await physics_frames(3)
	check(not man.person_id in s.stopped(), "once a day")


## Following him down: "This is no place for you, Deputy"; stay if he respects you, else wait upstairs
## (he won't work with you there).
func test_his_line_when_you_follow_him_down() -> void:
	await _valley()
	_story()
	_away()
	await _at(2, 7.0)
	await _at(2, 7.6)
	_check_shown("cellar")
	var s := _stages()
	for respect: float in [0.5, -0.2]:
		s.respect_override = respect
		_away()
		await physics_frames(int(BodyStages.LOOK_EVERY * 60) + 2)
		var u := valley.folk.roster.call_out(&"undertaker", true)
		check(u != null, "the undertaker in")
		if u == null:
			return
		u.global_position = _in_shop(6.12, -1.52, 11.0)
		_put(_in_shop(10.0, -1.52, 11.6), _in_shop(6.12, -1.52, 11.0))
		var heard := await wait_until(func() -> bool: return s.log.any(func(e: Array) -> bool: return e[0] == "down"), 60 * 3)
		var said := s.log.filter(func(e: Array) -> bool: return e[0] == "said" and e[2] == "undertaker.down")
		check(heard and not said.is_empty() and String(said[-1][3]) == "This is no place for you, Deputy.", "his line (%s)" % [s.log])
		var how: Array = s.log.filter(func(e: Array) -> bool: return e[0] == "down")[-1]
		check_eq(how[1], "stay" if respect > 0.15 else "upstairs", "by his respect for you (%.1f)" % respect)
		check_eq(s.barred, respect <= 0.15, "sent up, he won't work with you there")
		s.log.clear()
		valley.folk.roster.call_over(&"undertaker")
