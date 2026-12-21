extends TestCase
## The stand-off at Kett's camp (#1887; NoJusticeHideout's stand-off, direction.md 6.7 A): with the badge,
## at the watch Joe has you walk in with him; a crewman stops him, he calls the red shirt out, Kett tells his
## men easy; held (a word, your hand on his arm, between them) Joe's gun stays down till one of the crew goes
## for his; let go, he draws on Kett. Hung back, "Beside me. Now." once; beside him, never. No badge: the
## old "Creep in, or shoot from here?".

var holder: Node
var valley: ValleyWorld
var said: Array = []  # [speaker id, text]


func before_each() -> void:
	StoryState.clear()
	said.clear()
	if not Events.spoke.is_connected(_on_spoke):
		Events.spoke.connect(_on_spoke)


func after_each() -> void:
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)
	Input.action_release(&"interact")
	StoryState.clear()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _on_spoke(who: Node, text: String) -> void:
	said.append([String((who as HumanBody).person_id) if who is HumanBody else "?", text])


func _lines_of(id: String) -> Array:
	return said.filter(func(s: Array) -> bool: return s[0] == id).map(func(s: Array) -> String: return s[1])


func _all_lines() -> Array:
	return said.map(func(s: Array) -> String: return s[1])


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _put(at: Vector3) -> void:
	var p := _player()
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO


func _start(opts := {}) -> NoJusticeHideout:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	var o := {"set_up": true, "arrive": true, "pace": 0.5, "no_next": true}
	o.merge(opts, true)
	var m := Moment.start_named(&"no_justice_hideout", valley, null, o) as NoJusticeHideout
	check(m != null and not m.done, "it starts (%s)" % (m.result() if m else {}))
	return m


const BADGE := "You have the badge. Walk in with me. Slow. Let them see it."
const AGAIN := "Beside me. Now."
const FAR := "That's far enough, mister."
const CALL := "You. In the red shirt. Come out here."
const KETT := "Who's asking? ... That's a badge, boys. Easy."


## You at Joe's right hand (beside him, not between him and Kett).
func _beside(m: NoJusticeHideout) -> void:
	var to := m.kett.global_position - m.joe.global_position
	to.y = 0.0
	var side := to.normalized().cross(Vector3.UP) * 2.0
	_put(m.joe.global_position + side)


## You a third of the way from Joe to Kett, on the line.
func _between(m: NoJusticeHideout) -> void:
	_put(m.joe.global_position.lerp(m.kett.global_position, 0.3))


## 1-4: each line at its beat, beside him all the way (never "Beside me. Now."); held by a word, a hand and
## standing between them, his gun stays down till one of the crew goes for his.
func test_held_the_crew_breaks_it() -> void:
	var m := await _start()
	if m == null:
		return
	await physics_frames(10)
	_put(m.spot(m.data.watch))
	var talk := await wait_until(func() -> bool: return m.state == &"standoff" or m.alarm_t >= 0.0, 60 * 20)
	check(talk and m.state == &"standoff", "at the watch, the stand-off (%s)" % m.result())
	if m.state != &"standoff":
		return
	check(_lines_of("joe").has("Five. Six. There. By the fire. The red shirt."), "he counts them first")
	check(_lines_of("joe").has(BADGE), "1: the badge (%s)" % [_lines_of("joe")])
	check(not _lines_of("joe").has("How do you want it? Creep in, or shoot from here?"), "not the old choice")
	var shown := _player().wounds._lines.any(func(l: Array) -> bool: return String(l[0]).contains("Walk in beside Joe"))
	check(shown, "the choice's prompt, its keys")
	var called := await wait_until(func() -> bool:
		_beside(m)
		return m.sd_phase == "hold" or m.alarm_t >= 0.0, 60 * 40)
	check(called and m.sd_phase == "hold", "walked in, called out, answered (%s)" % m.result())
	check(_all_lines().has(FAR), "2: a crewman, far enough (%s)" % [_all_lines()])
	check(said.any(func(s: Array) -> bool: return s[1] == FAR and s[0] in ["dutch", "boyd", "pete", "amos", "lew"]), "in a crewman's mouth")
	check(_lines_of("joe").has(CALL), "3: Joe calls the red shirt out")
	check(_lines_of("kett").has(KETT), "4: Kett: easy, boys")
	check(said.find_custom(func(s: Array) -> bool: return s[1] == BADGE) < said.find_custom(func(s: Array) -> bool: return s[1] == FAR) \
			and said.find_custom(func(s: Array) -> bool: return s[1] == FAR) < said.find_custom(func(s: Array) -> bool: return s[1] == CALL) \
			and said.find_custom(func(s: Array) -> bool: return s[1] == CALL) < said.find_custom(func(s: Array) -> bool: return s[1] == KETT), "in that order")
	check(m.alarm_t < 0.0 and m.crew.all(func(g: Dictionary) -> bool: return (g.brain as OutlawBrain).mood == OutlawBrain.Mood.CALM), "nobody's shot yet")
	# A word: "Easy." (the quick word offers the stand-off's lines).
	var p := _player()
	check_eq(p.wounds.word.scene_lines(), ["easy", "enough"], "the word's lines here")
	p.wounds.word.tap()
	await wait_until(func() -> bool: return p.wounds.word.said_n > 0, 60 * 2)
	check_eq(p.wounds.word.said_line, "easy", "\"Easy.\" said")
	check_eq(m.holding_joe(p), "word", "a word holds him")
	await physics_frames(30)
	# Your hand on his arm.
	_beside(m)
	p.global_position = m.joe.global_position + (p.global_position - m.joe.global_position).normalized() * 0.9
	Input.action_press(&"interact")
	await physics_frames(2)
	check(m.claims_use(p), "E by him is your hand on his arm, not a shove")
	check(m.holding_joe(p) in ["word", "hand"], "a hand holds him (%s)" % m.holding_joe(p))
	await physics_frames(20)
	Input.action_release(&"interact")
	# Then between them till it breaks.
	var gun_up := [false]
	var broke := await wait_until(func() -> bool:
		if m.alarm_t < 0.0:
			_between(m)
			if not m.joe.gun_holstered or m.shots.joe > 0:
				gun_up[0] = true
		return m.alarm_t >= 0.0, 60 * 20)
	check(broke, "it breaks (%s)" % m.result())
	check(not gun_up[0], "held, Joe's gun stayed down till then")
	check_eq(m.sd_broke, "crew", "one of the crew broke it (%s)" % m.result())
	check_eq(m.started, "broke", "started: the crew's break")
	check(m.sd_held_by.has("between"), "held by standing between them (%s)" % [m.sd_held_by])
	check(m.sd_fuse < float(m.data.standoff.fuse_s), "his fuse never burnt through (%.2f s)" % m.sd_fuse)
	check_eq(m.joe_brain.fury_shots, 0, "no shot of his at Kett")
	check_eq(m.state, &"fight", "a fight")
	check(not _lines_of("joe").has(AGAIN), "beside him: never \"Beside me. Now.\"")
	check(not m.joe_brain.held, "Joe's his own man in it")


## 5-6: hung back on the slope, "Beside me. Now." once after the stall; nobody holds him, he draws on Kett.
func test_hung_back_and_let_go_he_fires_at_kett() -> void:
	var m := await _start()
	if m == null:
		return
	await physics_frames(10)
	_put(m.spot(m.data.watch))
	var talk := await wait_until(func() -> bool: return m.state == &"standoff" or m.alarm_t >= 0.0, 60 * 20)
	check(talk and m.state == &"standoff", "the stand-off (%s)" % m.result())
	if m.state != &"standoff":
		return
	var stall := float(m.data.again_s.badge) * m._pace()
	var t0 := m.t
	await wait_until(func() -> bool: return m.t - t0 > stall * 0.8, 60 * 30)
	check(not _lines_of("joe").has(AGAIN), "not before the stall")
	var again := await wait_until(func() -> bool: return _lines_of("joe").has(AGAIN), 60 * 10)
	check(again, "5: hung back, \"Beside me. Now.\" (%s; %s; refused %s)" % [_lines_of("joe"), m.result().get("timeline", []).slice(-8), Speech.refused.slice(-4)])
	var fired := await wait_until(func() -> bool: return m.joe_brain.fury_shots > 0 or m.alarm_t >= 0.0 and m.sd_broke == "crew", 60 * 60)
	check(fired, "it breaks (%s)" % m.result())
	check_eq(m.sd_broke, "joe", "6: not held, Joe's the one who couldn't hold it (%s)" % m.result())
	check(m.joe_brain.fury_shots >= 1, "he fired at the red shirt (%s)" % m.result())
	check_eq(m.started, "joe", "started by Joe")
	check(m.joe_brain.fury == null, "his fury's one shot: then Kett's unarmed, not his")
	await wait_until(func() -> bool: return m.alarm_t >= 0.0, 60 * 5)
	check(m.alarm_t >= 0.0, "the crew are in it now")
	await physics_frames(60)
	check_eq(_lines_of("joe").count(AGAIN), 1, "said once")


## 7: no badge to show: the old choice, "Creep in, or shoot from here?".
func test_no_badge_the_old_choice() -> void:
	var m := await _start()
	if m == null:
		return
	StoryState.clear("nolaw.deputy")
	await physics_frames(10)
	_put(m.spot(m.data.watch))
	var asked := await wait_until(func() -> bool: return _lines_of("joe").has("How do you want it? Creep in, or shoot from here?") or m.alarm_t >= 0.0, 60 * 12)
	check(asked, "to the ask (%s)" % m.result())
	check(not _lines_of("joe").has(BADGE), "no badge, no walk in with it")
	check(m.state != &"standoff", "no stand-off")
