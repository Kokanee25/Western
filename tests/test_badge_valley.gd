extends TestCase
## The doctor and the badge in the valley (#2231, TownBadge): a man beaten after he'd quit, by your own fists; the doctor
## hears, comes out and walks up to you, and says his word out loud; kept through a night and a load; then another, and
## he takes the badge: `nolaw.deputy` isn't set, and it's so the next day after a load, when the town has it as news.

var holder: Node
var valley: ValleyWorld
var player: Player
var said: Array = []


func before_each() -> void:
	said = []
	Try.set_on(&"brawl", true, false)
	Events.spoke.connect(_on_spoke)


func after_each() -> void:
	Events.spoke.disconnect(_on_spoke)
	Try.all_off()
	ValleyFolk.murder_auto = true
	StoryState.clear()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
	holder = null
	player = null
	await physics_frames(3)


func _on_spoke(who: Node, text: String) -> void:
	said.append([(who as HumanBody).person_id if who is HumanBody else &"", text])


func _valley(day: int, hour: float) -> void:
	ValleyFolk.murder_auto = false
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	player = get_tree().get_first_node_in_group(&"player") as Player
	TryBrawl.fit(player)
	valley.folk.badge.job.d.papers.list = []  # (papers to serve are test_town_papers_valley.gd's)
	await _at(day, hour)


func _at(day: int, hour: float) -> void:
	var clock := valley.get_node(^"DayCycle") as DayCycle
	clock.day = day
	clock.set_time(hour)
	await physics_frames(1)
	valley.folk._look = 0.0
	await physics_frames(60 * 2)


## Out on the street by the doctor's, till `cond` (or `s` seconds).
func _wait_by_doctors(cond: Callable, s: float) -> bool:
	var door: Vector3 = valley.folk.doctor_where().at
	player.global_position = player.clear_spot_near(door + Vector3(4, 0, 4))
	for i in int(s * 60.0):
		await physics_frames(1)
		if cond.call():
			return true
	return false


## A townsman out in the world, hit once he's been backing off: the game's own fist and foe.
func _beat_a_man(not_him: StringName) -> StringName:
	var vf := valley.folk
	for pid: StringName in vf.people:
		var m := vf.folk_man(pid)
		if m == null or pid in [not_him, FetchHelp.DOCTOR, BarService.BARKEEP] or not TryBrawlFoe.may_fight(m) or vf._person(pid).has("act"):
			continue
		player.global_position = player.clear_spot_near(m.global_position)
		var f := player.brawl.engage(m)
		f.state = &"backing"
		var n := vf.news.records.size()
		_jab(m)
		check(not vf.news.records.slice(n).any(func(r: Dictionary) -> bool: return r.get("beaten", false)), "the blow as he turns to go is still the fight")
		f.quit_s = 1.5
		_jab(m)
		check(vf.news.records.slice(n).any(func(r: Dictionary) -> bool: return r.get("beaten", false) and r.whom == pid), "one after he's quit is a beating")
		# He's backed out of it and the fight's over; a man hit again is in a new one, but he'd quit all the same.
		f.state = &"backing"
		f._backed = 99.0  # (as long as he backs off for: the next step ends it)
		player.brawl._step_foes(1.0 / 60.0)
		check(not player.brawl.foes.has(m.get_instance_id()), "his fight's over (%s, limp %s)" % [f.state, m.limp])
		player.brawl._t += 1.3
		check(player.brawl.had_quit(player.brawl.engage(m)), "hit again just after he's done, he'd quit")
		player.brawl.foes[m.get_instance_id()].swing_t = 0.0
		player.brawl._step_foes(0.0)
		check(not player.brawl.had_quit(player.brawl.engage(m)), "swinging again, he hasn't")
		return pid
	check(false, "nobody to hit")
	return &""


## A jab on his head, landed (TryBrawl's own landing: his harm, the news).
func _jab(m: HumanBody) -> void:
	var flat := m.global_position - player.global_position
	flat.y = 0.0
	player.brawl._land(m, m.parts.get(&"head"), m.global_position + Vector3.UP * 1.6, flat.normalized(), 2.0, 4.0, 1, false)


## The doctor has it (told: the walk of the news round town is TownNews's own).
func _tell_doctor() -> void:
	var r: Dictionary = valley.folk.news.records.filter(func(x: Dictionary) -> bool: return x.get("beaten", false))[-1]
	var v := valley.folk.news._version(FetchHelp.DOCTOR, r, &"told")
	v.merge({"who": TownNews.HARLAN, "whom": r.whom, "rough": true, "beaten": true, "how": &"told", "by": r.whom}, true)


func _doctor_said(id: String) -> bool:
	return said.any(func(x: Array) -> bool: return x[0] == FetchHelp.DOCTOR and TownScript.words(id).has(x[1]))


func _slept_and_loaded(day: int) -> void:
	valley.folk.news.overnight()
	var clock := valley.get_node(^"DayCycle") as DayCycle
	clock.day = day
	clock.set_time(9.0)
	var kept := SaveGame.capture(get_tree())
	holder.queue_free()
	await physics_frames(3)
	StoryState.clear()
	await _valley(day, 9.0)
	SaveGame.apply(get_tree(), kept)
	await _at(day, 14.0)


func test_a_word_then_the_badge_each_true_the_next_day_after_a_load() -> void:
	StoryState.clear()
	await _valley(3, 14.0)
	StoryState.set_fact("nolaw.deputy", true, 2, 9.0)
	var vf := valley.folk
	check(not await _wait_by_doctors(func() -> bool: return not vf.badge.cur.is_empty(), 10.0), "nothing heard: he leaves you be")
	var first := await _beat_a_man(&"")
	_tell_doctor()
	check(await _wait_by_doctors(func() -> bool: return StoryState.has_fact(TownBadge.WORD), 90.0), "he comes and says his word %s" % [vf.badge.report()])
	check(_doctor_said("badge.word"), "out loud (%s)" % [said.slice(-4)])
	check(said.any(func(x: Array) -> bool: return x[0] == FetchHelp.DOCTOR and vf.news.name_of(first) in String(x[1])), "and for whom (%s)" % [said.slice(-4)])
	check(TownBadge.worn(), "the badge still on")
	await physics_frames(60 * 8)
	check(vf.badge.cur.is_empty() and vf.state.get(FetchHelp.DOCTOR) != &"called", "and he goes back to his day")
	await _slept_and_loaded(4)
	vf = valley.folk
	check(StoryState.has_fact(TownBadge.WORD) and TownBadge.worn(), "the next day, loaded: the word stands, the badge on")
	said = []
	check(not await _wait_by_doctors(func() -> bool: return not vf.badge.cur.is_empty(), 10.0), "and he's nothing more to say")
	await _beat_a_man(first)
	_tell_doctor()
	check(await _wait_by_doctors(func() -> bool: return not TownBadge.worn(), 90.0), "again: he takes it %s" % [vf.badge.report()])
	check(_doctor_said("badge.take"), "out loud (%s)" % [said.slice(-4)])
	check(not StoryState.has_fact("nolaw.deputy"), "nothing that asks for the badge finds it")
	await physics_frames(60 * 6)
	check(_doctor_said("badge.taken"), "and says who's sheriff (%s)" % [said.slice(-4)])
	await _slept_and_loaded(5)
	vf = valley.folk
	check(not TownBadge.worn() and StoryState.has_fact(TownBadge.TAKEN), "the next day, loaded: no badge")
	var rid := 0
	for r: Dictionary in vf.news.records:
		if r.get("law", &"") == &"badge_taken":
			rid = int(r.id)
	var knows: Array = vf.news.versions.keys().filter(func(p: StringName) -> bool: return not vf.news.version_of(p, rid).is_empty())
	check(knows.size() > 8, "and the town knows (%d)" % knows.size())
	check(knows.any(func(p: StringName) -> bool: return "Doc" in vf.news.line_of(p, rid, TownNews.HARLAN)), "and can say so")
	var man: HumanBody = vf.folk_man(FetchHelp.DOCTOR)
	for pid: StringName in vf.people:
		if man == null:
			man = vf.folk_man(pid)
	said = []
	Speech.say(man, "Morning, deputy.", {"tier": Speech.Tier.SCENE})
	check(said.any(func(x: Array) -> bool: return x[1] == "Morning, mister."), "nobody calls you deputy (%s)" % [said])
