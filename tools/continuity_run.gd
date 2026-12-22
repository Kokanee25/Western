extends Node
## The continuity soak (#2078; docs/layout/the-soak.md "The continuity soak"; the nightly's `continuity` job):
## a messy evening in the valley (the new map), a sleep, the save, a reload as Continue does it, and the next day;
## a ledger (ContinuityLedger) written before the sleep and checked after: every fact that should persist did.
##
##   godot --headless --fixed-fps 60 -s res://tools/continuity_soak.gd (which loads this: a -s script
##   can't name the autoloads) -- --seed=2078 --out=build/continuity
##
## The evening, by the seed: a townsman shot dead (found by another, so the town knows), one shot in the leg and
## bound, a fist fight (TownHappenings' fight), Harlan cut and bound, a board of a building shot through, a chair
## broken, a small fire lit and put out, a theft, a dispute settled by Harlan's word. Then sleep in a bed (the save),
## Continue onto a fresh valley, and the morning. Every line said is judged by SpeechWatch (its faults, `unknowing`
## among them, are failures). Writes continuity.md and continuity.json; exits 1 on any failure.
## A lost tooth and a broken nose as looks aren't in the game yet (#2025's A2/B2, gore: ChatGPT's labs first, #2028):
## the run says so, and checks only the teeth on the ground (none by morning).

const SLOT := "continuity_soak"

var _seed := 2078
var _out := "build/continuity"
var _rng := RandomNumberGenerator.new()
var _holder: Node
var _valley: Node
var _staged := {}  # what the evening did: kind -> who or what, or why it couldn't
var _failures: Array = []
var _lines: RefCounted
var _counts := {}


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			_seed = int(a.get_slice("=", 1))
		elif a.begins_with("--out="):
			_out = a.get_slice("=", 1)
	_rng.seed = _seed
	get_tree().root.get_node(^"Settings").autosave = false
	_go()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _fail(rule: String, who: String, what: String) -> void:
	_failures.append([rule, who, what])
	print("continuity FAIL %s %s: %s" % [rule, who, what])


func _build() -> void:
	_holder = Node.new()
	_holder.name = "Main"
	get_tree().root.add_child(_holder)
	_valley = load("res://scenes/valley.tscn").instantiate()
	_holder.add_child(_valley)
	await _frames(5)


func _folk() -> ValleyFolk:
	return _valley.get(&"folk") as ValleyFolk


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _clock() -> DayCycle:
	return _valley.get_node(^"DayCycle") as DayCycle


func _at(day: int, h: float, frames: int) -> void:
	_clock().day = day
	_clock().set_time(h)
	await _frames(1)
	_folk()._look = 0.0
	await _frames(frames)


func _ball(man: HumanBody, seg: StringName) -> void:
	var t: RevolverTuning = load("res://config/revolver.tres")
	var at := (man.parts[seg] as Node3D).global_position
	var dir := Vector3.FORWARD
	man.take_bullet(man.parts[seg], at - dir * 0.15, dir, 0.5 * t.bullet_mass * t.muzzle_velocity * t.muzzle_velocity,
			t.bullet_diameter * 0.5, t.bullet_mass, 5.0)


func _bind(p: Physiology) -> void:
	for b: Dictionary in p.bleeds.duplicate():
		p.bind_up(b.segment)


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	ValleyFolk.murder_auto = false  # (No Law's story has its own runs: here the town's evening)
	GameReset.clear_statics()
	StoryState.clear()
	_lines = load("res://src/people/speech_watch.gd").new()
	await _build()
	var f := _folk()
	var p := _player()
	p.input_enabled = false
	p.sleep.slot = SLOT
	StoryState.set_fact("nolaw.deputy", true)  # (the law's word for the dispute: Harlan's the deputy)
	StoryState.set_fact("nolaw.murder", "seen", 1, 20.0)  # (No Law's night behind us: the town's happenings stand aside on it)
	print("continuity: seed %d, the valley" % _seed)
	await _at(3, 20.5, 60 * 3)  # (day 3: No Law's first night and its sheriff behind; the town's own evening)
	await _evening(f, p)
	# The evening runs on a minute: the news told on, the fire out, the men about.
	await _frames(60 * 60)
	var before := ContinuityLedger.take(get_tree())
	_counts["before"] = _summary(before)
	# Sleep in a bed: the save.
	var slept := await _sleep(p)
	if not slept:
		_finish()
		return
	var night := ContinuityLedger.take(get_tree())
	var saved: Dictionary = p.sleep.last_capture.duplicate(true)
	# Continue: the world freed, a fresh valley with the save on it.
	_holder.queue_free()
	_holder = null
	await _frames(3)
	GameReset.clear_statics()
	var d := SaveGame.read(SLOT)
	if d.is_empty():
		_fail("save", "", "the save doesn't read (%s)" % SaveGame.last_error)
		_finish()
		return
	GameReset.clear_for_load(d)
	SaveGame.last_load = {}
	var u := Time.get_ticks_usec()
	await _build()
	var n := 0
	while SaveGame.last_load.is_empty() and n < 600:
		await get_tree().physics_frame
		n += 1
	_counts["continue_ms"] = (Time.get_ticks_usec() - u) / 1000.0  # (the fresh valley built and the save put on: SaveGame.apply's own time is test_save_game's, under 1.5 s)
	if SaveGame.last_load.is_empty():
		_fail("save", "", "the valley never put the save on")
		_finish()
		return
	for m: Variant in SaveGame.last_load.get("missed", []):
		_fail("save", "", "missed on the load: %s" % [m])
	var after := ContinuityLedger.take(get_tree())
	for x: Array in ContinuityLedger.check(night, after, true, false):
		_fail("reload: " + String(x[0]), x[1], x[2])
	var now := SaveGame.capture(get_tree())
	for k: String in ["story", "folk"]:
		# (`legs`: a walk under way, planned again as the folk step on the load: motion, not a fact)
		var diff := SaveGame.differences(saved.get(k, {}), now.get(k, {}), 1e-4, 1e-3, ["frame", "last_frame", "body", "ran", "legs"])
		# (a man a scene or a call held, `act` or `called`, goes back to his day on a load: FolkSave, #2038)
		diff = diff.filter(func(x: Variant) -> bool: return not ("/state/" in String(x) and (": called != " in String(x) or ": act != " in String(x))))
		for dd: Variant in diff.slice(0, 8):
			_fail("save", k, "came back different: %s" % dd)
	# The next day: the morning's town, its book.
	_player().input_enabled = false
	var day := _clock().day
	await _at(day, 9.0, 60 * 30)
	var morning := ContinuityLedger.take(get_tree())
	for x: Array in ContinuityLedger.check(before, morning, true, true):
		_fail(String(x[0]), x[1], x[2])
	_counts["after"] = _summary(morning)
	_finish()


## The evening's mess, by the seed. What couldn't be staged is said in `_staged` (a run with no theft is no
## failure of the save's, but the report says so).
func _evening(f: ValleyFolk, p: Player) -> void:
	var out: Array = f.people.keys().filter(func(id: StringName) -> bool:
		return f.folk_man(id) != null and f._person(id).has("day") and not f._person(id).has("act"))
	out.sort()
	for i in range(out.size() - 1, 0, -1):  # (the seed's order)
		var j := _rng.randi_range(0, i)
		var t: Variant = out[i]
		out[i] = out[j]
		out[j] = t
	_staged["out"] = out.size()
	if out.size() < 3:
		_fail("staging", "", "only %d townsfolk out at seven" % out.size())
		return
	# The town's happenings first, with the bar full and the town calm: a fist fight, a theft, a dispute Harlan settles.
	var hp := f.happen
	if hp != null:
		_staged["story"] = "acts %s, scenes %s" % [f.state.keys().filter(func(id: StringName) -> bool: return f.state[id] == &"act"), SceneHold.live.map(func(h: SceneHold) -> String: return "%s on=%s cast=%s" % [h.label, h.on, h.cast.map(func(m: HumanBody) -> String: return String(m.person_id) if is_instance_valid(m) else "?")])]
		_staged["free"] = f.people.keys().filter(func(pid: StringName) -> bool: return hp.is_free(pid)).size()
		_staged["fight"] = "started" if hp.start("fight") else "no cast"
		_staged["theft"] = "started" if hp.start("theft") else "no cast"
		await _frames(60 * 90)  # (the thief walks to his man and lifts it; the fight comes to blows)
		if hp.start("dispute"):
			var h: Dictionary = hp.running[-1]
			p.global_position = (h.at as Vector3) + Vector3(3.0, 0.0, 0.0)
			await _frames(3)
			f.shouted(p)  # (G: "That's enough", the law's word)
			if hp.running.has(h):
				hp._end_dispute(h, "settled", p, "word")
			_staged["dispute"] = "settled"
		else:
			_staged["dispute"] = "no cast"
		for i in 4:  # (a theft needs a light-fingered man and one at a drink, both free: tried again as the room changes)
			if _staged.theft == "started":
				break
			await _frames(60 * 20)
			_staged["theft"] = "started" if hp.start("theft") else "no cast"
		await _frames(60 * 60)
		_staged["news"] = (f.news.records.map(func(r: Dictionary) -> String: return String(r.get("happen", r.what)))) if f.news else []
		_staged["log"] = str(hp.log.slice(-10))
		_staged["happened"] = hp.history.map(func(e: Dictionary) -> String: return "%s %s" % [e.get("kind", "?"), e.get("end", "")])
	# A man shot dead, found by another.
	var dead: HumanBody = f.folk_man(out[0])
	_ball(dead, &"head")
	_ball(dead, &"chest")
	var n := 0
	while dead.physiology.alive and n < 900:
		await get_tree().physics_frame
		n += 1
	_staged["dead"] = String(out[0]) if not dead.physiology.alive else "not dead (%s)" % out[0]
	if f.news:
		f.news.found(out[1], out[0], true, dead.global_position)
	# One shot in the leg and bound.
	var hurt: HumanBody = f.folk_man(out[1])
	if hurt != null:
		_ball(hurt, &"shin_l")
		_bind(hurt.physiology)
		_staged["wounded"] = "%s (%d wounds)" % [out[1], hurt.wounds.size()]
	# Harlan cut and bound.
	p.wounds.take_cut(null, p.global_position + Vector3(0.25, 1.2, 0.0), Vector3.LEFT, 0.012)
	_bind(p.wounds.physiology)
	_staged["harlan"] = "%d wounds" % int(p.wounds.physiology.wounds)
	# A board shot through, a chair broken, a small fire lit and put out.
	var structures := get_tree().get_nodes_in_group(&"structures").filter(func(s: Node) -> bool: return s is Structure and s.is_inside_tree())
	structures.sort_custom(func(a: Node, b: Node) -> bool: return String((a as Structure).structure_id) < String((b as Structure).structure_id))
	var chair: Structure = null
	var wall: Structure = null
	var burn: Structure = null
	for s: Structure in structures:
		var sid := String(s.structure_id)
		if chair == null and "chair" in sid:
			chair = s
		elif wall == null and s._order.size() > 40:
			wall = s
		elif burn == null and s != chair and ("crate" in sid or "barrel" in sid or "table" in sid):
			burn = s
	if wall != null:
		var m: StructureMember = wall._order[_rng.randi_range(0, wall._order.size() - 1)]
		var c := m.global_position
		m.add_hole(c + Vector3.FORWARD * 0.05, c - Vector3.FORWARD * 0.05, 0.0057)
		_staged["hole"] = "%s %s" % [wall.structure_id, m.member_id]
	else:
		_staged["hole"] = "no building found"
	if chair != null and not chair._order.is_empty():
		chair.break_member(chair._order[0], Vector3.DOWN)
		_staged["chair"] = String(chair.structure_id)
	else:
		_staged["chair"] = "no chair found"
	var fs := FireSystem.find(get_tree())  # (none in the valley yet: the soak's valley leg digs where the town burns)
	if fs != null and burn != null and not burn._order.is_empty():
		var m: StructureMember = burn._order[0]
		fs.ignite(m)
		await _frames(60 * 8)
		fs.douse(m.global_position, 2.0, 20.0)
		_staged["fire"] = String(burn.structure_id)
	else:
		_staged["fire"] = "none: the valley has no FireSystem" if fs == null else "nothing small to burn"
	_staged["teeth"] = "not in the game yet: a lost tooth and a broken nose as looks (#2025 A2/B2, gore: #2028)"


## A ledger's counts, for the report: what there was to check.
func _summary(l: Dictionary) -> Dictionary:
	var vs := 0
	for pid: String in l.versions:
		vs += (l.versions[pid] as Dictionary).size()
	var wounded := 0
	for id: String in l.alive:
		if int(l.alive[id].wounds) > 0:
			wounded += 1
	return {"day": l.get("day", 0), "dead": l.dead.keys(), "alive": l.alive.size(), "wounded": wounded, "harlan": l.player,
			"records": (l.records as Dictionary).values().map(func(r: Dictionary) -> String: return "%s%s" % [r.what, (":" + r.happen) if r.happen != "" else ""]),
			"versions": vs, "structures": l.structures, "gone": l.gone, "teeth": l.teeth}


func _sleep(p: Player) -> bool:
	var beds := get_tree().get_nodes_in_group(&"beds")
	if beds.is_empty():
		_fail("sleep", "", "no bed in the valley")
		return false
	var bed := beds[0] as Node3D
	var off := bed.global_basis.z
	off.y = 0.0
	var at := p.clear_spot_near(bed.global_position + off.normalized() * 1.0 - Vector3.UP * 0.5, 1.5)
	p.global_position = at
	p.velocity = Vector3.ZERO
	var to := bed.global_position - at
	p.rotation.y = atan2(-to.x, -to.z)
	_bind(p.wounds.physiology)
	p.sleep.set(&"_shot_at", -INF)  # (the evening's shots were ours, a minute back)
	await _frames(3)
	var ok: bool = await p.sleep.sleep()
	if not ok:
		_fail("sleep", "harlan", "refused: %s" % p.sleep.refused)
	return ok


func _finish() -> void:
	var report: Dictionary = _lines.call(&"report")
	for x: Array in _lines.call(&"faults"):
		_fail("lines", String(x[1]), "%s (%s) \"%s\"" % [x[0], x[2], x[3]])
	_lines.call(&"stop")
	var by := ContinuityLedger.counts(_failures)
	var ok := _failures.is_empty()
	var md := "# The continuity soak: %s\n\nSeed %d, the valley: an evening's mess, a sleep, the save, Continue, the morning.\n\n" % ["passed" if ok else "FAILED", _seed]
	md += "## The evening\n\n"
	for k: String in _staged:
		md += "- %s: %s\n" % [k, _staged[k]]
	md += "\n## The counts\n\n```\n%s\n```\n\n" % JSON.stringify(_counts, "  ")
	md += "Failures by rule: %s\n\nLines said: %d; unknowing %d; faults %d.\n\n" % [by, int(report.lines), int((report.faults as Dictionary).get("unknowing", 0)), (_lines.call(&"faults") as Array).size()]
	for x: Array in _failures.slice(0, 60):
		md += "- **%s** %s: %s\n" % x
	var fmd := FileAccess.open(_out.path_join("continuity.md"), FileAccess.WRITE)
	if fmd:
		fmd.store_string(md)
	var fj := FileAccess.open(_out.path_join("continuity.json"), FileAccess.WRITE)
	if fj:
		fj.store_string(JSON.stringify({"seed": _seed, "ok": ok, "staged": _staged, "counts": _counts, "by_rule": by, "failures": _failures,
				"lines": report}, "  "))
	print(md)
	for ext: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SaveGame.path_of(SLOT) + ext):
			DirAccess.remove_absolute(SaveGame.path_of(SLOT) + ext)
	GameQuit.quit(get_tree(), 0 if ok else 1)  # (the safe way: work in flight finished first, the soak's)
