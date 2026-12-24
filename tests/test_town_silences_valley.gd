extends TestCase
## Where nobody spoke (#2233: TownMoments writes down what people saw, TownSilences has one of them say a line to
## what's gone unanswered), in the valley on a payday night:
## - each kind of moment left silent gets its line, from someone who's there, once, and marked answered;
## - not if somebody's spoken to it already, and not once it's no longer so (the gun put up, the man on his feet, you
##   gone from the door): Speech's `moment`;
## - a shut door's answered through it by someone the book has in there, and nobody's called out for it;
## - every silence line can be picked by the one it's written for, and is said to nothing but its own kind.

var holder: Node
var valley: ValleyWorld
var f: ValleyFolk
var _murder_was := ValleyFolk.murder_auto


func before_each() -> void:
	ValleyFolk.murder_auto = false
	if holder != null:
		return
	StoryState.clear()
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	f = valley.folk
	await _clock(8, 21.0)  # (the second Saturday: a payday)


func after_all() -> void:
	ValleyFolk.murder_auto = _murder_was
	StoryState.clear()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		await physics_frames(3)


func _clock(day: int, hour: float) -> void:
	var c := valley.get_node(^"DayCycle") as DayCycle
	c.day = day
	c.set_time(hour)
	await physics_frames(1)
	f._look = 0.0
	await physics_frames(60 * 4)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _stand(at: Vector3) -> void:
	_player().global_position = at + Vector3.UP * 0.1
	_player().velocity = Vector3.ZERO


## A fresh moment, everyone's mouth shut and nobody's said it today.
func _moment(kind: String, family: String, who: String, whom: String, at: Vector3, sub := "") -> Dictionary:
	_quiet()
	f.moments.log.clear()
	f.moments._open.clear()
	f.moments._lately.clear()
	return f.moments.note(kind, family, who, whom, at, sub, false)


func _quiet() -> void:
	Speech.settle()
	f.moments._lately.clear()
	f.barks.said.clear()
	f.barks.last_said.clear()
	f.barks.heard = {"day": -1, "by": {}}
	f.moments.silences._last_t = -INF
	f.moments.silences._again.clear()


func _answer(m: Dictionary) -> bool:
	f.moments.silences._last_t = -INF
	return f.moments.silences.speak(m, f.moments.silences.rule(m.kind))


## `m` met with a line of its own kind, by one of `f`'s people; then said to nobody once `undo` has made it untrue.
func _said_when_true(m: Dictionary, what: String) -> void:
	check(not m.is_empty(), "%s: a moment" % what)
	if m.is_empty():
		return
	check(_answer(m), "%s: somebody speaks to it (saw it: %s)" % [what, m.seers])
	check(String(m.key).begins_with("silence.%s." % m.kind), "%s: with a line of its own, and it's marked answered (%s, %s: %s)" % [what, m.key, m.by, m.line])


func _not_when_false(kind: String, family: String, whom: String, at: Vector3, sub: String, what: String) -> void:
	var m := _moment(kind, family, "harlan", whom, at, sub)
	check(not m.is_empty() and not _answer(m) and m.line == "", "%s: nothing said (%s)" % [what, m.get("line", "")])


func test_a_line_said_first_is_the_answer() -> void:
	var man := f.folk_man(&"barkeep")
	var m := _moment("laid_out", "hurt", "harlan", "loudmouth", man.global_position)
	Speech.say(man, "That's enough, he's done.", {"tier": Speech.Tier.VIOLENCE, "key": "react.test"})
	check(m.line != "" and m.by == "barkeep", "his line answers it (%s)" % [m.line])
	var before := f.moments.silences.log.size()
	m.t = float(m.t) - 6.0
	f.moments.silences.step(f.moments._open)
	check(f.moments.silences.log.size() == before, "and nobody adds to it")
	# Talk of something else isn't an answer.
	Speech.settle()
	var n := _moment("laid_out", "hurt", "harlan", "loudmouth", man.global_position)
	Speech.say(man, "Wool's at twenty-two cents.", {"key": "chat.test"})
	check(n.line == "" and int(n.other) == 1, "the price of wool's no answer")


func test_a_shut_door_is_answered_through_it() -> void:
	await _clock(9, 22.6)  # (a Sunday night: the town's in bed)
	for place: StringName in [&"general_store", &"hotel", &"blacksmith", &"undertaker", &"doctor"]:
		var at := f.places.at(place)
		_stand(at)
		_quiet()
		f.moments.log.clear()
		f.moments._open.clear()
		var inside := f.knock(place, _player(), at + Vector3.UP * 1.3)
		var m: Dictionary = f.moments.log[-1] if not f.moments.log.is_empty() else {}
		check(not inside.is_empty() and m.get("kind", "") == "knock", "%s: somebody's in (%s)" % [place, inside])
		if m.is_empty():
			continue
		m.where = String(place)
		_said_when_true(m, "a knock at %s" % place)
		check(StringName(String(m.by)) in inside and f.book.has(StringName(String(m.by))), "%s: by one who's in there, and stays there (%s)" % [place, m.by])
		# You've gone: nobody talks to an empty step.
		_stand(at + Vector3(0.0, 0.0, 20.0))
		_quiet()
		var gone := m.duplicate()
		gone.line = ""
		check(not _answer(gone), "%s: you gone from the door, nothing said" % place)


func test_every_silence_line_is_one_somebody_could_say() -> void:
	var pools: Dictionary = f.data.barks.pools
	var kinds: Dictionary = f.data.silences.kinds
	var n := 0
	for id: String in TownScript.meta():
		var c: Dictionary = TownScript.meta()[id].get("if", {})
		var on := String(c.get("on", ""))
		if not on.begins_with("silence."):
			continue
		n += 1
		check(id.begins_with(on + "."), "%s: its id is its kind's (%s)" % [id, on])
		check(kinds.has(on.trim_prefix("silence.")), "%s: a kind the data has" % id)
		var who := String(TownScript.meta()[id].speaker)
		check(pools.values().any(func(p: Array) -> bool: return p.has(who)), "%s: somebody has the pool %s" % [id, who])
		check(Speech.needs_of(id).get("moment", false) == true, "%s: still so when it's said" % id)
	check(n >= 15, "the script has them (%d)" % n)


## The book puts the doctor away while a man's running to him: the run goes on to where he was, and nothing breaks (#2233).
func test_a_run_to_a_man_put_away() -> void:
	var b := f.folk_man(&"barkeep").get_node(^"Brain") as CivilianBrain
	var r := Reaction.new(b)
	var gone := Node3D.new()
	r.errand = {"to": &"doctor", "man": gone, "at": Vector3(3.0, 0.0, 4.0)}
	gone.free()
	check(r._errand_point() == Vector3(3.0, 0.0, 4.0), "where he was")
