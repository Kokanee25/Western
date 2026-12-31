extends TestCase
## Sleeping in a bed (#1148, PlayerSleep; docs/briefs/saving.md step 2): E at a bed ends the day,
## wakes you at dawn and saves; the save loaded onto a valley built fresh (as Continue does) is the
## world you slept in; a sleep's refused in a fight or bleeding; Continue's offered only with a save.

const SLOT := "test_sleep"

var holder: Node
var valley: ValleyWorld


func before_each() -> void:
	_wipe()
	ValleyFolk.murder_auto = false


func after_each() -> void:
	_wipe()
	StoryState.wipe()
	SaveGame.pending = {}
	ValleyFolk.murder_auto = true
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _wipe() -> void:
	for ext: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SaveGame.path_of(SLOT) + ext):
			DirAccess.remove_absolute(SaveGame.path_of(SLOT) + ext)


func _valley() -> void:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


## You by the valley's first bed, facing it.
func _by_a_bed(p: Player) -> Node3D:
	var beds := get_tree().get_nodes_in_group(&"beds")
	if beds.is_empty():
		return null
	var bed := beds[0] as Node3D
	var off := bed.global_basis.z
	off.y = 0.0
	var at := p.clear_spot_near(bed.global_position + off.normalized() * 1.0 - Vector3.UP * 0.5, 1.5)
	p.global_position = at
	p.velocity = Vector3.ZERO
	var to := bed.global_position - at
	p.rotation.y = atan2(-to.x, -to.z)
	return bed


func _ball(man: HumanBody, seg: StringName, dir := Vector3.FORWARD) -> void:
	var t: RevolverTuning = load("res://config/revolver.tres")
	var at := (man.parts[seg] as Node3D).global_position
	man.take_bullet(man.parts[seg], at - dir * 0.15, dir, 0.5 * t.bullet_mass * t.muzzle_velocity * t.muzzle_velocity,
			t.bullet_diameter * 0.5, t.bullet_mass, 5.0)


func _same(a: Variant, b: Variant, what: String, tol_m := 1e-3, skip: Array = [], tol := 1e-4) -> bool:
	var diff := SaveGame.differences(a, b, tol, tol_m, skip)
	return check(diff.is_empty(), "%s comes back the same (%d differ: %s)" % [what, diff.size(), ", ".join(diff.slice(0, 6))])


func test_hours_to_dawn() -> void:
	check_near(PlayerSleep.hours_to_dawn(22.0), 8.0, 1e-4, "from ten at night: eight hours")
	check_near(PlayerSleep.hours_to_dawn(2.5), 3.5, 1e-4, "from half two: three and a half")
	check_near(PlayerSleep.hours_to_dawn(12.0), 18.0, 1e-4, "from noon: to the next dawn")
	check_near(PlayerSleep.hours_to_dawn(5.5), 24.5, 1e-4, "half an hour before dawn: through to the one after")


func test_sleep_saves_wakes_at_dawn_and_loads_the_same() -> void:
	await _valley()
	var p := _player()
	p.sleep.slot = SLOT
	var clock := valley.get_node(^"DayCycle") as DayCycle
	clock.day = 1
	clock.set_time(21.0)
	valley.folk._look = 0.0
	await physics_frames(20)
	# Something to keep: a townsman shot dead, some of you gone.
	var out: Array = valley.folk.people.keys().filter(func(id: StringName) -> bool: return valley.folk.folk_man(id) != null)
	var dead: HumanBody = valley.folk.folk_man(out[0]) if not out.is_empty() else null
	if dead:
		_ball(dead, &"head")
		_ball(dead, &"chest")
		await wait_until(func() -> bool: return not dead.physiology.alive, 900)
	p.revolver().state.belt -= 4
	StoryState.set_fact("nolaw.murder", "seen", 1, 22.0)
	var bed := _by_a_bed(p)
	check(bed != null, "the valley has a bed (%d in the group)" % get_tree().get_nodes_in_group(&"beds").size())
	if bed == null:
		return
	await physics_frames(3)
	check(p.sleep.bed_here() == bed, "you're at it (%s)" % p.sleep.report())
	check(p.sleep.claims_use(p), "E at the bed is the sleep's, not a shove")
	var slept: bool = await p.sleep.sleep()
	check(slept, "you sleep (%s)" % p.sleep.refused)
	check(FileAccess.file_exists(SaveGame.path_of(SLOT)), "the save's written")
	check_eq(clock.day, 2, "it's the next day")
	check_near(clock.time_of_day, PlayerSleep.WAKE_HOUR, 0.05, "at dawn")
	check(p.input_enabled and not p.sleep.sleeping, "you're up and can move")
	var head := SaveGame.head(SLOT)
	check_eq(int(head.get("day", 0)), 2, "the file says day 2")
	var a := p.sleep.last_capture
	check(not a.is_empty(), "what was saved is kept")
	print("    sleep: %.1f h, capture %.1f ms, write %.1f ms, %d bytes" % [p.sleep.last.slept, p.sleep.last.capture_ms, p.sleep.last.write_ms, p.sleep.last.bytes])
	# Quit and Continue: the world freed, a fresh one built with the save on it (as load_slot's reload).
	holder.queue_free()
	holder = null
	await physics_frames(3)
	GameReset.clear_statics()
	var d := SaveGame.read(SLOT)
	check(not d.is_empty(), "it reads (%s)" % SaveGame.last_error)
	GameReset.clear_for_load(d)
	SaveGame.last_load = {}
	await _valley()
	await wait_until(func() -> bool: return not SaveGame.last_load.is_empty(), 120)
	check(not SaveGame.last_load.is_empty(), "the valley put the save on as it came up")
	check((SaveGame.last_load.get("missed", ["?"]) as Array).is_empty(), "everything in it found its place (%s)" % [SaveGame.last_load.get("missed")])
	var b := SaveGame.capture(get_tree())
	_same(a.story, b.story, "the story")
	_same(a.clock, b.clock, "the clock", 1e-3, [], 0.01)
	_same(a.player, b.player, "you", 0.05, [], 0.01)
	_same(a.folk, b.folk, "the town's day and its news", 1e-3, ["frame", "last_frame", "body", "ran"])
	# The folk's clock (#1430) is put back, then runs on the frames since the load.
	check(absf(float(b.folk.get("ran", -1.0)) - float(a.folk.get("ran", 0.0))) < 1.0, "the folk's clock comes back (%s / %s)" % [a.folk.get("ran"), b.folk.get("ran")])
	_same(a.blood, b.blood, "the blood")
	check_eq(b.people.keys().size(), a.people.keys().size(), "the same people are in the world")
	for id: StringName in a.people:
		if not b.people.has(id):
			check(false, "%s is in the world" % id)
			continue
		var pa: Dictionary = a.people[id]
		# (A man the town brings again while his last body's still being freed gets another node name:
		# `made.name` is only what a dead man nobody makes is called.)
		_same(pa, b.people[id], "%s" % id, 0.12 if not pa.physiology.alive else 0.5, ["mind", "pose", "name"] if pa.physiology.alive else ["mind", "name"], 0.2)
	await physics_frames(50)
	check(_player().input_enabled, "you can move once it's on")
	check(get_tree().root.find_child("LoadCover", true, false) == null, "the black's lifted")


## #1879: pressed again as you got up at six, E slept the whole next day away; the burying's morning too.
func test_a_second_e_at_dawn_isnt_a_second_night() -> void:
	await _valley()
	var p := _player()
	p.sleep.slot = SLOT
	var clock := valley.get_node(^"DayCycle") as DayCycle
	clock.day = 1
	clock.set_time(21.0)
	await physics_frames(20)
	check(_by_a_bed(p) != null, "by a bed")
	await physics_frames(3)
	check(await p.sleep.sleep(), "a night's sleep (%s)" % p.sleep.refused)
	check_eq(p.sleep.too_soon(), "You're only just up.", "at six, just up")
	Input.action_press(&"interact")
	await physics_frames(2)
	Input.action_release(&"interact")
	await physics_frames(5)
	check(not p.sleep.sleeping and clock.day == 2, "E again: still day 2 (day %d)" % clock.day)
	clock.pass_hours(2.0)
	check_eq(p.sleep.too_soon(), "", "later you may")
	StoryState.set_fact("nolaw.murder", "done", 1, 22.0)
	StoryState.set_fact("nolaw.sheriff", "dead", 1, 23.0)
	var was := ValleyFolk.murder_auto
	ValleyFolk.murder_auto = true
	check(p.sleep.too_soon().contains("burying"), "not on the burying's morning (%s)" % p.sleep.too_soon())
	ValleyFolk.murder_auto = was


func test_no_sleep_in_a_fight_or_bleeding() -> void:
	await _valley()
	var p := _player()
	p.sleep.slot = SLOT
	var clock := valley.get_node(^"DayCycle") as DayCycle
	clock.set_time(23.0)
	var day := clock.day
	var bed := _by_a_bed(p)
	if not check(bed != null, "the valley has a bed"):
		return
	await physics_frames(3)
	# A shot close by.
	Events.shot_fired.emit(p.global_position + Vector3(12, 1, 0), Vector3.LEFT, null)
	var slept: bool = await p.sleep.sleep()
	check(not slept, "no sleep with shooting close by")
	check_eq(p.sleep.refused, "Not with shooting this close.", "and it says why")
	check(not FileAccess.file_exists(SaveGame.path_of(SLOT)), "nothing's saved")
	check(clock.day == day and absf(clock.time_of_day - 23.0) < 0.1, "the night hasn't passed")
	# Your own shot counts too (the playtest slept seven seconds after shooting a man).
	p.sleep._shot_at = -INF
	Events.shot_fired.emit(p.global_position + Vector3.UP * 1.5, Vector3.FORWARD, p)
	check_eq(p.sleep.why_not(), "Not with shooting this close.", "nor with your own gun just fired")
	# Half a minute on, bleeding.
	p.sleep._shot_at = -INF
	p.wounds.physiology._add_bleed(&"test", &"forearm_l", 2.0)
	check(p.wounds.physiology.total_bleed_rate() > 0.01, "you're bleeding")
	slept = await p.sleep.sleep()
	check(not slept, "no sleep bleeding")
	check_eq(p.sleep.refused, "You're bleeding: bind it before you lie down.", "and it says why")
	p.wounds.physiology.bleeds.clear()
	check_eq(p.sleep.why_not(), "", "nothing stops it now")


func test_continue_offered_only_with_a_save() -> void:
	var was := ContinueCard.done
	ContinueCard.done = false
	var args := PackedStringArray()
	check(not ContinueCard.offered(args, SLOT, false), "no save: no Continue")
	check_eq(SaveGame.write({"version": SaveGame.VERSION, "world": "valley", "clock": {"day": 3, "hour": 6.0}}, SLOT), OK, "a save written")
	check(ContinueCard.offered(args, SLOT, false), "a save: Continue")
	check(not ContinueCard.offered(PackedStringArray(["--mission=sheriff"]), SLOT, false), "not on a story start")
	check(not ContinueCard.offered(PackedStringArray(["--dev-bridge"]), SLOT, false), "not under the bridge")
	check(ContinueCard.offered(PackedStringArray(["--dev-bridge", "--continue-card"]), SLOT, false), "the bridge asks for it")
	check(not ContinueCard.offered(args, SLOT, true), "not headless")
	ContinueCard.done = true
	check(not ContinueCard.offered(args, SLOT, false), "not twice a run")
	ContinueCard.done = was


## Saving step 3 (#1154): a townsman shot in the leg and bound, gone indoors, comes out of a sleep and a
## load still hurt (his wounds, his splinted leg's limp), and your horse is where you tied him.
func test_hurt_man_stays_hurt_overnight_and_horse_kept() -> void:
	await _valley()
	var p := _player()
	p.sleep.slot = SLOT
	var clock := valley.get_node(^"DayCycle") as DayCycle
	clock.day = 1
	clock.set_time(21.0)
	valley.folk._look = 0.0
	await physics_frames(20)
	var out: Array = valley.folk.people.keys().filter(func(id: StringName) -> bool:
		return valley.folk.folk_man(id) != null and valley.folk._person(id).has("day"))
	check(not out.is_empty(), "a townsman's out at nine at night")
	if out.is_empty():
		return
	var id: StringName = out[0]
	var man: HumanBody = valley.folk.folk_man(id)
	_ball(man, &"shin_l")
	man.physiology.bind_up(&"shin_l")
	await physics_frames(5)
	var wounds := man.wounds.size()
	check(wounds > 0 and man.physiology.alive, "%s is shot in the leg (%d wounds)" % [id, wounds])
	# Indoors: his body freed, his state on the book.
	valley.folk._send_off(id, false)
	await physics_frames(2)
	check(valley.folk.folk_man(id) == null, "he's gone in")
	check(valley.folk.kept.has(id), "the book keeps his hurt body")
	# Your horse tied somewhere other than where he was made.
	var ride := get_tree().get_first_node_in_group(&"ride_there") as RideThere
	var tie_at := &""
	if ride:
		await physics_frames(10)
		for s: StringName in ride.order:
			if s != ride.horse_at:
				tie_at = s
		ride.stand_horse(tie_at)
		if ride.horse == null:
			ride.horse_at = tie_at  # (no horse model built here: where he'd stand is still kept)
	var bed := _by_a_bed(p)
	check(bed != null, "the valley has a bed")
	if bed == null:
		return
	await physics_frames(3)
	var slept: bool = await p.sleep.sleep()
	check(slept, "you sleep (%s)" % p.sleep.refused)
	check(valley.folk.state.get(id) != &"buried", "a bound shin doesn't kill him in the night (%s)" % [p.sleep.last.get("died")])
	check_eq(String(p.sleep.last_capture.get("horse", {}).get("horse_at", "")), String(tie_at), "the save has the horse where you tied him")
	# Quit and Continue onto a fresh valley.
	holder.queue_free()
	holder = null
	await physics_frames(3)
	GameReset.clear_statics()
	var d := SaveGame.read(SLOT)
	GameReset.clear_for_load(d)
	SaveGame.last_load = {}
	await _valley()
	await wait_until(func() -> bool: return not SaveGame.last_load.is_empty(), 120)
	check(not SaveGame.last_load.is_empty(), "the save's on")
	ride = get_tree().get_first_node_in_group(&"ride_there") as RideThere
	if ride:
		await physics_frames(10)
		check_eq(String(ride.horse_at), String(tie_at), "your horse is tied where you left him")
	# Out again (at dawn by his day, or brought now): still hurt.
	var back := valley.folk.folk_man(id)
	print("    %s after the load: %s" % [id, "out at dawn" if back != null else "on the book, brought now"])
	if back == null:
		check(valley.folk.kept.has(id), "still on the book, hurt (%s)" % valley.folk.state.get(id))
		back = valley.folk._bring(valley.folk._person(id), false)
	await physics_frames(5)
	check(back != null and back.physiology.alive, "he comes out alive")
	if back == null:
		return
	check_eq(back.wounds.size(), wounds, "with his wounds")
	check(back.physiology.splinted.has("l") and back.physiology.leg_power("l") <= 0.31, "his leg bound up: he limps on it")
	check(back.physiology.bleeds.all(func(b: Dictionary) -> bool: return b.get("kind", &"") == &"internal" or b.pressure or b.clot < 1.0),
			"his bleeds bound or clotting")
	check(not valley.folk.kept.has(id), "off the book once he's out")


## A hurt man indoors who can't stand stays in (laid up); one whose wounds kill him in there is dead by
## morning: never brought out again, the story told (#1154).
func test_hurt_man_indoors_laid_up_or_dead_by_morning() -> void:
	await _valley()
	var clock := valley.get_node(^"DayCycle") as DayCycle
	clock.day = 1
	clock.set_time(21.0)
	valley.folk._look = 0.0
	await physics_frames(20)
	var out: Array = valley.folk.people.keys().filter(func(id: StringName) -> bool:
		return valley.folk.folk_man(id) != null and valley.folk._person(id).has("day"))
	check(out.size() >= 2, "two townsmen out (%d)" % out.size())
	if out.size() < 2:
		return
	var a: StringName = out[0]
	var b: StringName = out[1]
	for id: StringName in [a, b]:
		var man := valley.folk.folk_man(id)
		_ball(man, &"shin_l")
		man.physiology.bind_up(&"shin_l")
	await physics_frames(3)
	valley.folk._send_off(a, false)
	valley.folk._send_off(b, false)
	await physics_frames(2)
	check(valley.folk.kept.has(a) and valley.folk.kept.has(b), "both kept on the book")
	# A's pelvis broken: he can't stand. B gut-shot hours ago: he dies within the hour.
	(valley.folk.kept[a].body.physiology.broken as Array).append(&"pelvis_bone")
	var t: PhysiologyTuning = Physiology.new().tuning
	valley.folk.kept[b].body.physiology.gut_seconds = t.gut_death_game_hours * t.game_hour_seconds - 20.0
	var died: Array = []
	valley.folk.died_indoors.connect(func(id: StringName, n: String) -> void: died.append(id))
	clock.pass_hours(1.0)
	Events.hours_passed.emit(1.0, &"test")
	check(died.has(b), "the gut-shot man died in the night (%s)" % [died])
	check_eq(valley.folk.state.get(b), &"buried", "and he's not brought out again")
	check(StoryState.has_fact("death." + String(b)), "the story has his death")
	check(not valley.folk._can_come_out(a), "the broken pelvis keeps him in")
	check(valley.folk.kept.has(a), "still on the book")


## Every bed in the valley answers E with the sleep (#1154: saloon B's plank beds were taken as chairs,
## so E sat you on them and no sleep was offered).
func test_every_bed_offers_the_sleep() -> void:
	await _valley()
	var p := _player()
	var beds := get_tree().get_nodes_in_group(&"beds")
	check(beds.size() >= 5, "the valley has its beds (%d)" % beds.size())
	var bad: Array[String] = []
	for n: Node in beds:
		var bed := n as Node3D
		var off := bed.global_basis.z
		off.y = 0.0
		p.global_position = p.clear_spot_near(bed.global_position + off.normalized() * 1.0 - Vector3.UP * 0.5, 1.5)
		p.velocity = Vector3.ZERO
		var to := bed.global_position - p.global_position
		p.rotation.y = atan2(-to.x, -to.z)
		await physics_frames(3)
		if p.sleep.bed_here() != bed:
			bad.append("%s (%s; chair %s)" % [bed.name, p.sleep.bed_here(), p.seat.chair_here()])
	check(bad.is_empty(), "every bed offers the sleep (not: %s)" % ", ".join(bad))


## The offer's up as long as E would do it, and gone with it (#1879: told once for 2 s, then a step took the critic off
## the bed in the dark with the words still up, and E did nothing, twice).
func test_the_offer_stays_while_e_would_sleep() -> void:
	await _valley()
	var p := _player()
	var bed := _by_a_bed(p)
	if not check(bed != null, "a bed"):
		return
	await physics_frames(30)
	check_eq(p.wounds.hint_up(), PlayerSleep.OFFER, "offered")
	await physics_frames(60 * 10)
	check_eq(p.wounds.hint_up(), PlayerSleep.OFFER, "and still, ten seconds on")
	p.global_position += p.global_basis.z * 4.0
	p.rotation.y += PI
	await wait_until(func() -> bool: return p.sleep.bed_here() == null and p.wounds.hint_up() != PlayerSleep.OFFER, 60 * 4)
	check(p.wounds.hint_up() != PlayerSleep.OFFER, "off it, gone")


## Up off every wall bench you're on the bench's own side of the wall, on its floor (#1879: the New Occidental's
## landing: "behind it" was outside the east wall, a storey up).
func test_up_off_a_wall_bench_you_re_not_through_the_wall() -> void:
	await _valley()
	var p := _player()
	var n := 0
	var bad: Array[String] = []
	for s: Node in get_tree().get_nodes_in_group(&"kit_seats"):
		var c := s as KitProp
		if c == null or not String(c.kit_id).contains("bench") or c.seated != null or c.loose:
			continue
		await physics_frames(1)
		if not p.seat.sit(c):
			continue
		n += 1
		await physics_frames(3)
		var at := p.global_position
		p.seat.stand()
		await physics_frames(40)
		var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.4, p.global_position + Vector3.UP * 1.4, Layers.WORLD)
		q.exclude = [p.get_rid()]
		if absf(p.global_position.y - at.y) > 0.6 or not World.space(p).intersect_ray(q).is_empty():
			bad.append("%s: sat %s, up %s" % [c.get_path(), at, p.global_position])
	check(n >= 3, "benches sat on (%d)" % n)
	check(bad.is_empty(), "stood up through a wall: %s" % "; ".join(bad))
