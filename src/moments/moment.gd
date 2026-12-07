class_name Moment
extends Node
## A showcase moment (docs/briefs/showcase-moments.md): a situation set up from data
## (`config/moments/<name>.json`: who, where, when) and played out by the systems, so it can go
## differently each time and the player can break it. Started from the dev bridge (`moment NAME
## [key=value...]`, then `moment_result`) or at launch with `-- --moment=NAME`. Each moment is a
## script named in its data (`script`), extending this; its `result()` says what happened.

signal finished(moment: Moment)

var moment_name: StringName
var data := {}
var street: Node3D
var town: TownLife
var opts := {}
var state := &"setup"
var t := 0.0  ## game seconds since it started
var done := false


## Read `config/moments/<name>.json`, make its script's node under `street` and start it.
static func start_named(n: StringName, street_node: Node3D, town_node: TownLife, options := {}) -> Moment:
	var path := "res://config/moments/%s.json" % n
	if not FileAccess.file_exists(path):
		push_warning("Moment: no config/moments/%s.json" % n)
		return null
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not d is Dictionary or not (d as Dictionary).has("script"):
		push_warning("Moment: %s isn't a moment (no script)" % path)
		return null
	var script: GDScript = load(d.script)
	if script == null:
		return null
	var m: Moment = script.new()
	m.moment_name = n
	m.name = "Moment_%s" % n
	m.data = d
	m.street = street_node
	m.town = town_node
	m.opts = options
	m.add_to_group(&"moment")  # the bridge's moment_result finds one it didn't start (a mission's, Enter's)
	street_node.add_child(m)
	m.begin()
	return m


## At launch with `-- --moment=NAME`: the moment starts once the town's in and the player has
## come within the data's `trigger_m` of its `table` (so Sean walks into the saloon and it begins
## as he comes in; no `trigger_m`, or no player: a couple of seconds after launch).
static func maybe_start(main_node: Node) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--moment="):
			var n := StringName(a.get_slice("=", 1))
			var street_node := main_node.find_child("TestStreet", true, false) as Node3D
			if street_node == null:
				return
			var path := "res://config/moments/%s.json" % n
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
			var near := float(d.get("trigger_m", 0.0)) if d is Dictionary else 0.0
			var at_a: Array = d.get("table", [0, 0, 0]) if d is Dictionary else [0, 0, 0]
			var at := Vector3(at_a[0], at_a[1], at_a[2])
			var watch := Timer.new()
			watch.wait_time = 0.5
			watch.autostart = true
			var waited := [0.0]
			main_node.add_child(watch)
			watch.timeout.connect(func() -> void:
				waited[0] += 0.5
				var player := main_node.get_tree().get_first_node_in_group(&"player") as Node3D
				if waited[0] < 2.0 or (near > 0.0 and player != null and player.global_position.distance_to(at) > near):
					return
				watch.stop()
				watch.queue_free()
				Moment.start_named(n, street_node, street_node.get_node_or_null(^"TownLife") as TownLife))


## Set the scene up (people placed, the clock set): the first beat starts in the next tick.
func begin() -> void:
	pass


## What happened, for the bridge and the runs (filled in by each moment).
func result() -> Dictionary:
	return {"moment": String(moment_name), "state": String(state), "t": snappedf(t, 0.01), "done": done}


## Done, and started again by the Missions table as you came back near it (#1621, ValleyWorld's
## `near`): the options its next run takes from this one (the hideout's Joe, if he's with you), taken
## out of what `reset` takes back. Called just before `reset`.
func hand_on() -> Dictionary:
	return {}


## Take back what it put in the world (its people, its props), so it can run again.
func reset() -> void:
	queue_free()


func _finish(final_state: StringName) -> void:
	if done:
		return
	state = final_state
	done = true
	finished.emit(self)


## The places by name: the town's, the valley's in the valley (#864), else the test street's.
func places() -> Waypoints:
	if town != null:
		return town.places
	if street is ValleyWorld:
		return (street as ValleyWorld).places()
	return Waypoints.test_street()


## A point from the data: a place's name, else [x, y, z].
func point(name_key: String, point_key: String, d: Dictionary) -> Vector3:
	if d.has(name_key) and places().has(StringName(d[name_key])):
		return places().at(StringName(d[name_key]))
	var p: Array = d.get(point_key, [0, 0, 0])
	return Vector3(p[0], p[1], p[2])


## The clock set to the data's hour (`hour`, or the option), held there.
func set_hour() -> void:
	var hour := float(opts.get("hour", data.get("hour", -1.0)))
	if hour < 0.0:
		return
	var clock := street.find_child("DayCycle", true, false) as DayCycle
	if clock != null:
		clock.set_time(hour)
