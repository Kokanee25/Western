extends TestCase
## The funeral from a save (#2016; ChatGPT's fifth playtest, `tests/saves/day3_dawn_docs.save`: a real
## save, day 3 06:00, the widow and Doc at Doc's from the sheriff's scene). On Continue FolkSave marks the
## last scene's men `in`; FolkRoster.take gave null for the widow, alive in the world, so the funeral
## said "no wife": the Baron made his offer to nobody and begged his own pardon, Doc never gave his word.
## Now the scene takes the living widow; the exchange plays only with its listener there; Doc's word (or
## the town's) reaches you; the notebook's burial and Doc's call are apart.

const SAVE := "res://tests/saves/day3_dawn_docs.save"
const DAY2 := "res://tests/saves/day2_docs_cot.save"  # (#2001's, the same playthrough a day before)
const SLOT := "test_funeral_from_save"

var holder: Node
var valley: ValleyWorld
var said: Array = []  # [speaker id, text]


func before_each() -> void:
	GameReset.clear_statics()
	Missions.forced = true
	ValleyFolk.murder_auto = true
	said.clear()
	if not Events.spoke.is_connected(_on_spoke):
		Events.spoke.connect(_on_spoke)


func after_each() -> void:
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)
	Missions.forced = null
	SaveGame.pending = {}
	GameReset.clear_statics()
	if FileAccess.file_exists(SaveGame.path_of(SLOT)):
		DirAccess.remove_absolute(SaveGame.path_of(SLOT))
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _on_spoke(who: Node, text: String) -> void:
	said.append([String((who as HumanBody).person_id) if who is HumanBody else "?", text])


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _clock() -> DayCycle:
	return valley.get_node(^"DayCycle") as DayCycle


func _at(h: float, frames := 60) -> void:
	_clock().set_time(h)
	await physics_frames(1)
	valley.folk._look = 0.0
	await physics_frames(frames)


## Continue, as the game does it (test_day_two_reload's way).
func _continue(path := SAVE) -> bool:
	var d := SaveGame._read_file(path)
	check(not d.is_empty(), "the playtest's save reads (%s)" % SaveGame.last_error)
	if d.is_empty():
		return false
	GameReset.clear_for_load(d)
	SaveGame.last_load = {}
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	for i in 60 * 3:
		await physics_frames(1)
		if not SaveGame.last_load.is_empty():
			break
	check(not SaveGame.last_load.is_empty(), "the save's on")
	return not SaveGame.last_load.is_empty()


## The service from where the playtest stood: by the grave from before ten, to its end.
func test_continue_the_widow_at_her_husbands_grave_refuses_the_baron() -> void:
	if not await _continue():
		return
	var f := valley.folk
	check_eq(_clock().day, 3, "day 3")
	var wife := f.folk_man(&"wife")
	check(wife != null, "the widow's in the world from the save")
	check(f.state.get(&"wife") != &"act", "no scene has her after the load (%s)" % f.state.get(&"wife"))
	await _the_funeral(wife)


## The same playthrough slept through instead (#2016's comparison): Day 2's save, the sheriff's scene at
## 07:30, the night at Doc's (his spare cot), the funeral the next morning.
func test_sleep_through_the_widow_at_her_husbands_grave_refuses_the_baron() -> void:
	if not await _continue(DAY2):
		return
	var f := valley.folk
	var p := _player()
	await _at(7.55, 30)
	var started := await wait_until(func() -> bool: return f.sheriff_scene != null and is_instance_valid(f.sheriff_scene), 60 * 3)
	check(started, "at 07:30 the sheriff's scene")
	if not started:
		return
	var sd := f.sheriff_scene as SheriffDies
	sd.opts["pace"] = 0.25
	for i in 40:
		if sd.state == &"room":
			break
		p.global_position = sd._local(sd.data.you_spot) + Vector3.UP * 0.1
		p.velocity = Vector3.ZERO
		await physics_frames(30)
	var over := await wait_until(func() -> bool: return sd.done, 60 * 300)
	check(over, "it plays out (%s)" % sd.result())
	check_eq(StoryState.get_fact("nolaw.sheriff"), "dead", "he dies")
	# Evening; to the spare cot, and asleep till Day 3.
	p.sleep.slot = SLOT
	await _at(21.0, 30)
	var bed: Node3D = null
	for b: Node in get_tree().get_nodes_in_group(&"beds"):
		if bed == null or (b as Node3D).global_position.distance_to(p.global_position) < bed.global_position.distance_to(p.global_position):
			bed = b as Node3D
	check(bed != null and bed.global_position.distance_to(p.global_position) < 15.0, "a bed at Doc's")
	if bed == null:
		return
	var off := bed.global_basis.z
	off.y = 0.0
	p.global_position = p.clear_spot_near(bed.global_position + off.normalized() * 1.0 - Vector3.UP * 0.5, 1.5)
	p.velocity = Vector3.ZERO
	await physics_frames(3)
	var slept: bool = await p.sleep.sleep()
	check(slept, "you sleep (%s)" % p.sleep.refused)
	if not slept:
		return
	check_eq(_clock().day, 3, "day 3")
	await physics_frames(30)
	var wife := f.folk_man(&"wife")
	if wife == null:
		# (walked home after the scene: the funeral makes her at her door)
		print("  the widow's not in the world at dawn (state %s)" % f.state.get(&"wife"))
	await _the_funeral(wife)


## From Day 3's dawn: by her (if she's in the world) at 08:00, the town gathers; she walks to the grave,
## the service with you there, and her refusal of the Baron.
func _the_funeral(wife: HumanBody) -> void:
	var f := valley.folk
	var p := _player()
	# Harlan wakes by Doc's spare cot, beside her, looking at her; the hour on, the town gathers.
	if wife != null:
		var to_her := wife.global_position - p.global_position
		p.rotation.y = atan2(-to_her.x, -to_her.z)
	await _at(8.2, 90)
	var fu := await wait_until(func() -> bool: return f.funeral != null and is_instance_valid(f.funeral), 60 * 5)
	check(fu, "the funeral's begun gathering")
	if not fu:
		return
	var m := f.funeral as Funeral
	check(m.men.has(&"wife"), "the widow's among the mourners (%s)" % [m.men.keys()])
	if wife != null:
		check(m.man(&"wife") == wife, "the same living widow, not a second one")
	wife = m.man(&"wife")
	if wife == null:
		return
	check(not m.timeline.any(func(e: Array) -> bool: return String(e[1]) == "no wife"), "not 'no wife' (%s)" % [m.timeline])
	# She walks out of Doc's (past you, through the sick room's door and the hall) to the street.
	var doc: Node3D = valley.buildings.get("doctor")
	var indoors := m._out_of.has(&"wife")
	print("  the widow at dawn: %s" % ("in Doc's rooms" if indoors else "outdoors"))
	var out := not indoors or await wait_until(func() -> bool:
		var to_w := wife.global_position - p.global_position
		p.rotation.y = atan2(-to_w.x, -to_w.z)  # (watched all the way: never put out of sight)
		var lp := doc.global_transform.affine_inverse() * wife.global_position
		return lp.z < -0.5, 60 * 90)
	check(out, "she's out of Doc's street door (at %s)" % [doc.global_transform.affine_inverse() * wife.global_position])
	var grave := m.grave
	p.global_position = grave + Vector3(-4.0, 0.0, 6.0)
	p.global_position.y = f.ground(p.global_position.x, p.global_position.z) + 0.1
	p.velocity = Vector3.ZERO
	# You wait at the grave; she walks up the lane (the town's ways from Doc's door).
	var her := m.spot(m._spot_xz(&"wife"))
	var came := await wait_until(func() -> bool:
		if p.global_position.distance_to(grave) > 8.0:
			p.global_position = grave + Vector3(-4.0, 0.0, 6.0)
			p.global_position.y = f.ground(p.global_position.x, p.global_position.z) + 0.1
		return Funeral._flat(wife.global_position, her) < 2.0, 60 * 480)
	check(came, "she walks up to her place by the grave (%.1f m off)" % Funeral._flat(wife.global_position, her))
	m.opts["pace"] = 0.3  # (the service's lines; she's there)
	if _clock().time_of_day < 10.0:
		await _at(10.02, 30)
	var over := await wait_until(func() -> bool:
		if p.global_position.distance_to(grave) > 8.0:
			p.global_position = grave + Vector3(-4.0, 0.0, 6.0)
			p.global_position.y = f.ground(p.global_position.x, p.global_position.z) + 0.1
		return m.done, 60 * 400)
	check(over, "the service plays out (%s)" % [m.result()])
	check_eq(StoryState.get_fact("nolaw.funeral"), "attended", "you attended")
	for beat: String in ["offer", "refuse", "doc_tomorrow"]:
		check(m.heard.has(beat), "heard: %s (%s; %s)" % [beat, m.heard, m.timeline.filter(func(e: Array) -> bool: return "wife" in String(e[1]) or "isn't there" in String(e[1]) or "baron" in String(e[1]))])
	check(_spoken_by("wife") > 0, "the widow spoke (%s; %s)" % [m.result(), m.timeline.slice(-30)])
	check(StoryState.has_fact("nolaw.doc_word"), "Doc's word reached you")


func _spoken_by(id: String) -> int:
	return said.filter(func(s: Array) -> bool: return s[0] == id).size()
