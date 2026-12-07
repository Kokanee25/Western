class_name Missions
extends RefCounted
## The slice's acts as one table (#1329; config/missions.json; the week-3 review's finding 1): each
## names the story's facts that start it and the facts it sets, and who starts it in play. The valley
## (ValleyWorld) asks it at a plain start (a new game: the road, at Harlan's homestead at dawn), at
## each dawn and after a load (a load between No Law and No Justice brings No Justice's camp at its
## hour; a load whose facts stand mid-No-Justice starts that act again as its retry does). The
## `--mission=` flags (kept for testing) and the retries' reloads (`again`: Enter after a lost try)
## are calls to it too; a flag naming no act fails loudly.
##
## It reads facts, it doesn't write them: each act's script sets its own (StoryState, saved with the
## rest by SaveGame). No Law's beats stay ValleyFolk's (the clock and the same facts); the table
## names them so the seams are in one place.

const PATH := "res://config/missions.json"
const FLAG := "--mission="

## Asked in play (a plain start, dawn, a load) or not: null by the command line (`on`); the tests set
## it (they build the valley headless, where it's off).
static var forced: Variant = null
## An act to start again on the next valley built (`again`), or &"".
static var again_on_load := &""

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if not d is Dictionary:
			push_error("Missions: %s isn't a table" % PATH)
			return {"acts": []}
		_data = d
	return _data


static func acts() -> Array:
	return data().get("acts", [])


## The act by its id ({} if none).
static func act(id: StringName) -> Dictionary:
	for a: Dictionary in acts():
		if StringName(a.id) == id:
			return a
	return {}


## The act a `--mission=` names ({} if none).
static func by_flag(flag: String) -> Dictionary:
	for a: Dictionary in acts():
		if String(a.get("flag", "")) == flag:
			return a
	return {}


## Every `--mission=` name in `args`.
static func flags_in(args: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for a: String in args:
		if a.begins_with(FLAG):
			out.append(a.substr(FLAG.length()))
	return out


## The `--mission=` names in `args` that name no act (each a mistake to fail on).
static func unknown_flags(args: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for f: String in flags_in(args):
		if by_flag(f).is_empty():
			out.append(f)
	return out


## Every act's flag, for the message when one's mistyped.
static func flag_names() -> PackedStringArray:
	var out := PackedStringArray()
	for a: Dictionary in acts():
		if a.has("flag"):
			out.append(String(a.flag))
	return out


## Is the table asked in play? A game started plainly in a window: not headless (the tests, the
## benches), not a story or test start (`--mission=`, `--moment=`, the smoke test), not under the dev
## bridge (its `moment` and `load` drive it); `--missions` turns it on anyway, `--no-missions` off.
static func on(args: PackedStringArray = OS.get_cmdline_user_args(), headless := DisplayServer.get_name() == "headless") -> bool:
	if forced != null:
		return bool(forced)
	if "--no-missions" in args:
		return false
	if "--missions" in args:
		return true
	if headless or "--smoke-test" in args or "--dev-bridge" in args:
		return false
	for a: String in args:
		if a.begins_with(FLAG) or a.begins_with("--moment="):
			return false
	return true


## Does the story hold `cond`? ValleyFolk.story_holds's reading, plus {fact: {"not": v | [v]}}: the
## fact unset or not that value.
static func holds(cond: Dictionary) -> bool:
	var plain := {}
	for k: String in cond:
		var want: Variant = cond[k]
		if want is Dictionary and (want as Dictionary).has("not"):
			if not StoryState.has_fact(k):
				continue
			var nots: Variant = want["not"]
			var have: Variant = StoryState.get_fact(k)
			if (nots is Array and (nots as Array).has(have)) or (not nots is Array and typeof(nots) == typeof(have) and nots == have):
				return false
			continue
		plain[k] = want
	return ValleyFolk.story_holds(plain)


## Is `day` late enough for the act (its `days_after`: the day each fact was set, plus n)?
static func day_ok(a: Dictionary, day: int) -> bool:
	var da: Dictionary = a.get("days_after", {})
	for k: String in da:
		if not StoryState.has_fact(k):
			return false
		var set_day := int((StoryState.when.get(k, [1, 0.0]) as Array)[0])
		if day < set_day + int(da[k]):
			return false
	return true


## The act's facts hold and its day's come.
static func ready(a: Dictionary, day: int) -> bool:
	return holds(a.get("needs", {})) and day_ok(a, day)


## Is `hour` in the act's `hours` (round midnight too; no hours: any)?
static func in_hours(a: Dictionary, hour: float) -> bool:
	var hs: Array = a.get("hours", [])
	if hs.size() < 2:
		return true
	return ValleyFolk.in_hours(hour, hs)


## Where the story is: the first act (in the table's order) whose facts hold and whose day's come
## (&"" past them all). The free roam between counts; flag-only acts don't.
static func now(day: int) -> StringName:
	for a: Dictionary in acts():
		if String(a.get("by", "")) == "flag":
			continue
		if ready(a, day):
			return StringName(a.id)
	return &""


## What the valley should start when it asks (`when`: &"start" a new game, &"dawn", &"load"):
## [{id, opts, now}]: `now` true to start at once, else once the clock's in its hours (and its facts
## still hold then). A new game brings the `at_start` acts; dawn the `table` ones due today; a load
## those, and a `chain` act whose facts stand (started again as its retry: on a load nothing's mid-act).
## (In play, a `chain` act with a `near` place starts again as you come back to it: `near_due`.)
static func due(when: StringName, day: int) -> Array:
	var out: Array = []
	for a: Dictionary in acts():
		var by := String(a.get("by", ""))
		if not ready(a, day):
			continue
		match when:
			&"start":
				if a.get("at_start", false):
					out.append({"id": StringName(a.id), "opts": {}, "now": true})
			&"dawn":
				if by == "table" and not a.get("at_start", false):
					out.append({"id": StringName(a.id), "opts": {}, "now": false})
			&"load":
				if by == "table" and not a.get("at_start", false):
					out.append({"id": StringName(a.id), "opts": {}, "now": false})
				elif by == "chain":
					var o := opts_of(a.get("load", {}))
					o["world_kept"] = true  # (the save's clock and world, not a set-up's: #1530)
					out.append({"id": StringName(a.id), "opts": o, "now": true})
	return out


## The `chain` act left unfinished whose `near` place you've come back to (#1621: the hideout ridden or
## walked off mid-fight came back only on a load): `xz` where you are, `how` &"walked" or &"rode".
## {id, opts} ({} if none): the act's facts still stand and you're within its `m` of the place; its
## `opts` plus the `how` ones, and `back` = how. The distance first (cheap), the facts after.
static func near_due(xz: Vector2, day: int, how: StringName) -> Dictionary:
	for a: Dictionary in acts():
		var nr: Dictionary = a.get("near", {})
		if nr.is_empty() or String(a.get("by", "")) != "chain":
			continue
		var at := ValleyLayout.main().place_at(String(nr.get("place", "")))
		if at == Vector2.ZERO or xz.distance_to(at) > float(nr.get("m", 0.0)):
			continue
		if not ready(a, day):
			continue
		var o := opts_of(nr.get("opts", {}))
		o.merge(opts_of(nr.get(String(how), {})), true)
		o["back"] = String(how)
		return {"id": StringName(a.id), "opts": o}
	return {}


## A retry (Enter after a lost try): `id` starts again on the next valley built, with its `retry`
## options (the story put back to its checkpoint by GameReset.retry).
static func again(id: StringName) -> void:
	if act(id).is_empty():
		push_error("Missions: no act %s to start again (the table's: %s)" % [id, ", ".join(acts().map(func(a: Dictionary) -> String: return String(a.id)))])
		return
	again_on_load = id


## The retry left for this valley, once (&"" if none).
static func take_again() -> StringName:
	var id := again_on_load
	again_on_load = &""
	return id


## The options as the act's start takes them: "@fact" read from the story.
static func opts_of(o: Dictionary) -> Dictionary:
	var out := {}
	for k: String in o:
		var v: Variant = o[k]
		if v is String and (v as String).begins_with("@"):
			var f := (v as String).substr(1)
			if StoryState.has_fact(f):
				out[k] = StoryState.get_fact(f)
			continue
		out[k] = v
	return out


## A flag's options: its `flag_opts`, plus each `flag_args` option whose arg is given.
static func flag_opts(a: Dictionary, args: PackedStringArray) -> Dictionary:
	var o := opts_of(a.get("flag_opts", {}))
	var fa: Dictionary = a.get("flag_args", {})
	for arg: String in fa:
		if arg in args:
			o.merge(fa[arg] as Dictionary, true)
	return o
