class_name PlayerKnock
extends Node
## Banging on a door (#1057, No Law: Harlan bangs on the doctor's door with Earl at his feet). E at a
## building's door (its door point within PlayerTuning.knock_reach, in front of you) bangs on it: three
## blows of a fist on the boards (the sound where the door is, heard as any sound is: GameAudio),
## a deed (`Events.deed`, kind &"knock") and the door's owner told (`knock(place, by, at)`), who
## tells whoever's inside: ValleyFolk's `knocked` signal carries who's in that place on the book, so
## an act (or later, the folk's own brains) answers it. Works with a man by the collar (one hand's
## enough to bang with): PlayerCarry leaves E to this at a door.
## The doors: any node in the group `knock_doors` with `door_near(at, fwd, reach) -> {place, at}`
## and `knock(place, by, at) -> Array` (who heard it). In the group `claims_use` at a door.

signal knocked(place: StringName, heard: Array)

var player: Player
## Banged on: {place, at, heard (ids), t (msec)} of the last one; how many all told.
var last := {}
var count := 0
var _cool := 0.0
var _told_for := &""
## No oftener than this (s): one bang is three blows.
const GAP := 0.9
## The prompt again at the same door no sooner than this (s).
const RETELL_S := 20.0
var _said_at := {}
var _clock := 0.0
const LOOK_EVERY := 0.25
var _look_t := 0.0


func _ready() -> void:
	add_to_group(&"claims_use")


## The door you're at (its owner's {place, at, by}), or {}. Only a door worth banging on (#1095):
## someone in there on the town's book (`heard`), a hurt man by it (`hurt`), or you've a man by the
## collar to bring in; never
## from inside it, nor at a place with no door (the owner's `door_near` leaves those out).
## `any`: any of the town's doors you're at, worth it or not: E there is the door's, never a shove
## (#1184: a man in the store's doorway, nobody inside on the book, took the knock as a shove; in gate 3
## the keeper out on his walk, the shove broke the door's glass). The prompt still only where it's worth it.
## (No Justice's shack isn't one of the folk's doors: its door is still kicked in.)
func door_here(any := false) -> Dictionary:
	if player == null or not player.is_inside_tree() or player.is_crawling or player.ladder != null:
		return {}
	if player.seat != null and player.seat.seated():
		return {}
	var fwd := player.get_forward()
	fwd.y = 0.0
	for n: Node in player.get_tree().get_nodes_in_group(&"knock_doors"):
		var d: Dictionary = n.call(&"door_near", player.global_position, fwd.normalized(), player.tuning.knock_reach)
		if not d.is_empty():
			if player.carry != null and player.carry.carrying() and player.carry.door_open_for != &"" \
					and StringName(d.get("place", &"")) == player.carry.door_open_for:
				continue  # (held open to you with him: E lays him down, PlayerCarry.door_open_for)
			if not any and not bool(d.get("heard", true)) and not bool(d.get("hurt", false)) and not (player.carry != null and player.carry.carrying()):
				continue
			d["by"] = n
			return d
	return {}


func claims_use(p: Player) -> bool:
	return p == player and not door_here(true).is_empty() and not _man_over()


## A man before you with something to say on E (#1850, DayOne's talks: the storekeeper by his door): E is his.
func _talk_first() -> bool:
	for n: Node in player.get_tree().get_nodes_in_group(&"talks_first"):
		if n.call(&"talk_offered", player):
			return true
	return false


## A door's leaf under the crosshair: E is the hand on it (PlayerDoors, #1883: a locked one bangs).
func _door_hand() -> bool:
	return player.doors != null and player.doors.takes_e()


func _physics_process(delta: float) -> void:
	if player == null:
		return
	_cool = maxf(_cool - delta, 0.0)
	_clock += delta
	var pressed := player.input_enabled and Input.is_action_just_pressed(&"interact")
	# Looked for a few times a second (and on E), not every tick: the doors are a search.
	_look_t -= delta
	if _look_t > 0.0 and not pressed:
		return
	_look_t = LOOK_EVERY
	var d := door_here()
	var place: StringName = d.get("place", &"")
	var folk := get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
	var job: TownDeputy = folk.badge.job if folk != null and folk.badge != null else null
	var todo := job.hint_at(place) if job != null else ""
	if todo != "" and player.wounds and not _door_hand():
		player.wounds.hint(todo, 0.5)
		_told_for = place  # (and once it's tried, no word of banging on it this approach)
	elif place != _told_for:
		_told_for = place
		# Once an approach (#1095: it came back each time you stepped in and out of reach).
		var now := _clock
		if place != &"" and player.wounds and now - float(_said_at.get(place, -INF)) > RETELL_S:
			player.wounds.say("E: bang on the door", 1.5)
		if place != &"":
			_said_at[place] = now
	if pressed and not _man_over() and not _door_hand() and not _talk_first():
		var any := d if not d.is_empty() else door_here(true)
		var on_round: StringName = any.get("place", &"") if not any.is_empty() else (job.plain_door(player) if job != null else &"")
		if job != null and on_round != &"" and job.try_door(on_round, player):
			return  # (the deputy's round, #2259: tried, not banged on)
		if not any.is_empty():
			bang(any)


## A man down by the door that your view's on, not carried yet: E takes him up, not a bang
## (PlayerCarry.man_here weighs the two, #1525).
func _man_over() -> bool:
	return player.carry != null and not player.carry.carrying() and player.carry.man_here() != null


## Bang on the door `d` (door_here's): the blows, the deed, the inside told. Who heard it.
func bang(d := {}) -> Array:
	if d.is_empty():
		d = door_here()
	if d.is_empty() or _cool > 0.0:
		return []
	_cool = GAP
	var at: Vector3 = d.at + Vector3.UP * 1.3
	if GameAudio.enabled():
		for i in 3:
			GameAudio.play(player, &"thump", at, {"after": 0.22 * i, "volume_db": 2.0, "pitch": 0.8 + 0.05 * i})
	Events.deed.emit(player, &"knock", null, at)
	var heard: Array = (d.by as Node).call(&"knock", d.place, player, at) if d.has("by") else []
	count += 1
	last = {"place": String(d.place), "at": d.at, "heard": heard, "t": Time.get_ticks_msec()}
	knocked.emit(d.place, heard)
	return heard


func report() -> Dictionary:
	var d := door_here()
	return {"at_door": String(d.get("place", "")), "count": count,
			"last": String(last.get("place", "")), "heard": (last.get("heard", []) as Array).map(func(i: Variant) -> String: return String(i))}
