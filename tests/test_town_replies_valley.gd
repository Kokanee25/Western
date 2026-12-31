extends TestCase
## What Harlan overhears, he can use (#2248), in the valley's saloon B on a payday night, with its real people, the
## screen and the key (the rules are test_town_replies.gd's, on the social lab's town):
## - a line said too far off to hear whole isn't heard; said close by, it's kept only once its words are on the screen;
## - then, facing the man it's for, T says it out loud and he answers out loud;
## - a man sat at a table gets up and goes: the section hand pays the saloon woman, the wagonwright has his money out
##   with the shift boss in front of the room (both were sent and never left their chairs).

const GIRL := &"saloon_girl"
const HAND := &"section_hand"
const WRIGHT := &"wagonwright"
const BOSS := &"shift_boss"

var holder: Node
var valley: ValleyWorld
var said: Array = []


func after_each() -> void:
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)
	ValleyFolk.murder_auto = true
	StoryState.clear()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _on_spoke(who: Node, text: String) -> void:
	said.append([String(who.get("person_id")) if who.get("person_id") != null else "", text])


## A payday Saturday at `hour`, nothing planned and no other talk about: only what the test starts.
func _valley(hour: float) -> void:
	ValleyFolk.murder_auto = false
	StoryState.clear()
	said.clear()
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	var c := valley.get_node(^"DayCycle") as DayCycle
	c.day = 8
	c.set_time(hour)
	await physics_frames(1)
	valley.folk._look = 0.0
	await physics_frames(60 * 4)
	Events.spoke.connect(_on_spoke)


func _alone() -> void:
	valley.folk.overheard.running.clear()
	valley.folk.overheard._try_at = INF
	valley.folk.happen.due.clear()
	valley.folk.happen.stand_aside("test")


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


## You, `m` from `pid` on the side away from `from`, looking at him.
func _by(pid: StringName, m: float, off := Vector3(1.0, 0.0, 0.0)) -> void:
	var p := _player()
	var man := valley.folk.folk_man(pid)
	p.global_position = man.global_position + off.normalized() * m
	p.velocity = Vector3.ZERO
	await physics_frames(2)
	_look(pid)
	await physics_frames(2)


func _look(pid: StringName) -> void:
	var p := _player()
	var to := valley.folk.folk_man(pid).global_position + Vector3.UP * 1.1 - p.camera.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	p.camera.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())


func _say_exchange(id: String, a: StringName, b: StringName) -> void:
	var f := valley.folk
	f.overheard._begin(id, {a: f.folk_man(a), b: f.folk_man(b)}, f._ran, 0.2)


## Till `f` is true, `s` seconds at most.
func _until(f: Callable, s: float) -> bool:
	for i in int(s * 10.0):
		if f.call():
			return true
		await physics_frames(6)
	return bool(f.call())


func _spoke(pid: StringName) -> Array:
	return said.filter(func(e: Array) -> bool: return e[0] == String(pid)).map(func(e: Array) -> String: return e[1])


func test_heard_at_the_table_and_used() -> void:
	await _valley(21.0)
	_alone()
	var f := valley.folk
	var hp := f.happen
	var o := f.overheard
	var p := _player()
	if not check(p != null and f.folk_man(WRIGHT) != null and f.folk_man(BOSS) != null and f.folk_man(HAND) != null and f.folk_man(GIRL) != null, "they're all in tonight"):
		return
	# Too far off: said, and not heard.
	p.global_position = f.folk_man(WRIGHT).global_position + Vector3(0.0, 0.0, 16.0)
	p.velocity = Vector3.ZERO
	await physics_frames(2)
	_say_exchange("heard.hundred_eighteen", WRIGHT, BOSS)
	await _until(func() -> bool: return o.running.is_empty(), 45.0)
	check(not o.lines.has("heard.hundred_eighteen.1"), "said out of his hearing: not heard (%s)" % [o.lines.keys()])
	await _by(WRIGHT, 1.8)
	await physics_frames(30)
	check_eq(hp.replies.options(p), [], "and nothing to say to him")
	# Close by: heard, once it's been on the screen.
	_say_exchange("heard.hundred_eighteen", WRIGHT, BOSS)
	check(await _until(func() -> bool: return o.lines.has("heard.hundred_eighteen.1"), 45.0), "stood by him, he hears it (%s)" % [o.lines.keys()])
	await _until(func() -> bool: return o.running.is_empty(), 45.0)
	await _by(WRIGHT, 1.8)
	check(await _until(func() -> bool: _look(WRIGHT); return hp.replies.options(p) == ["reply.account"], 15.0), "then T is a reply to him: %s" % [hp.replies.options(p)])
	said.clear()
	check(String(f.folk_man(WRIGHT).pose).begins_with("sit"), "(sat at his table: %s)" % f.folk_man(WRIGHT).pose)
	p.wounds.word.tap()
	check(p.wounds.word.said_line == "reply.account", "T said it (%s)" % p.wounds.word.said_line)
	check(await _until(func() -> bool: return not _spoke(WRIGHT).is_empty(), 6.0), "and he answers out loud: %s" % [said])
	var his: String = _spoke(WRIGHT)[0] if not _spoke(WRIGHT).is_empty() else "?"
	check(await _until(func() -> bool: return p.wounds._lines.any(func(l: Array) -> bool: return String(l[0]).contains(his)), 1.0), "on the screen too, the prompt's row given up to it: %s" % [p.wounds._lines])
	check(not p.wounds._lines.any(func(l: Array) -> bool: return String(l[0]).begins_with("T: ")), "the prompt gone with the saying of it")
	check(await _until(func() -> bool: return hp.running.any(func(h: Dictionary) -> bool: return h.kind == "dispute" and StringName(h.a) == WRIGHT and StringName(h.b) == BOSS), 45.0),
			"up out of his chair and across the room to him: %s" % [hp.log.slice(-4)])
	check(f.folk_man(WRIGHT).global_position.distance_to(f.folk_man(BOSS).global_position) < 2.2, "right up to him, not shouted from his own table (%.1f m)" % f.folk_man(WRIGHT).global_position.distance_to(f.folk_man(BOSS).global_position))
	check(await _until(func() -> bool: return hp.log.any(func(x: Array) -> bool: return x[0] == "said" and String(x[2]) == "reply.account.asks"), 6.0), "and asks him for it before the room: %s" % [hp.log.slice(-4)])
	hp.stand_aside("test")
	hp.due.clear()
	await physics_frames(60 * 8)
	# The four dollars: she tells the room, he's told, and he walks over and pays her.
	hp.due.append({"kind": "dispute", "h": f.hour() + 1.0, "tries": 0, "book": "saloon_girl+section_hand", "with": ["saloon_girl", "section_hand"]})
	check(hp.money.debt(HAND, GIRL) == 400 and hp.money.has(HAND) >= 400, "he owes her four dollars and has it on him")
	await _by(GIRL, 1.6, Vector3(0.0, 0.0, 1.0))
	check(await _until(func() -> bool: return o.lines.has("happen.debt.means"), 40.0), "she says she means to have it, with him by to hear: %s" % [hp.log.slice(-4)])
	await _by(HAND, 1.5)
	check(await _until(func() -> bool: _look(HAND); return hp.replies.options(p) == ["reply.debt"], 15.0), "T is a word to the section hand: %s" % [hp.replies.options(p)])
	var hers := hp.money.has(GIRL)
	(hp.d.word.mind as Dictionary).at.backs_off = 99.0  # (of a mind to pay)
	p.wounds.word.tap()
	check(hp.replies.errands.size() == 1 and String(hp.replies.errands[0].kind) == "pay", "he's going to pay it: %s" % [hp.replies.errands])
	check(await _until(func() -> bool: return hp.replies.errands.is_empty(), 45.0) and hp.money.has(GIRL) == hers + 400,
			"up from his table and over to her, and she has it: %s" % [hp.log.slice(-4)])
	# His day has him back in his chair after.
	# (By the long way: over a table's end and round the bar, ~38 s on main, ~43 s with #2154's street; it's his route home's fault.)
	check(await _until(func() -> bool: return String(f.folk_man(HAND).pose).begins_with("sit"), 60.0), "and back to his seat (%s, %s)" % [f.state.get(HAND), f.folk_man(HAND).pose])
	# Taken by the badge where he sits: up, and after you to the jail.
	f.law.lead(f.folk_man(HAND))
	await _by(HAND, 2.0)
	check(await _until(func() -> bool: return not String(f.folk_man(HAND).pose).begins_with("sit"), 4.0), "led off, he gets up out of his chair (%s)" % f.folk_man(HAND).pose)
	f.law.stop_lead(HAND)
	check(await _until(func() -> bool: return String(f.folk_man(HAND).pose).begins_with("sit"), 40.0), "and let go, he sits again (%s)" % f.folk_man(HAND).pose)
	# Told whose the Pueblo money is, the saloon woman goes from him, though she stands boxed in by the stair and the tables.
	Events.heard.emit(f.folk_man(&"barkeep"), "heard.eight_back.2")
	await _by(GIRL, 1.2, Vector3(0.0, 0.0, 1.0))
	check(await _until(func() -> bool: _look(GIRL); return hp.replies.options(p) == ["reply.eight"], 15.0), "T is a word to her: %s" % [hp.replies.options(p)])
	var stood := f.folk_man(GIRL).global_position
	p.wounds.word.tap()
	check(await _until(func() -> bool: return f.folk_man(GIRL).global_position.distance_to(stood) > 1.8, 20.0), "and she's off away from him (%s)" % [hp.replies.errands])
	check(await _until(func() -> bool: return hp.replies.errands.is_empty() and f.folk_man(GIRL).global_position.distance_to(stood) < 1.5, 90.0), "and back when she's ready (%s)" % f.folk_man(GIRL).global_position)
