class_name Speech
## The one way anyone speaks (#2056): the gate and the director.
##
## Every system that makes a person say a line calls `Speech.say(speaker, text, opts)`; nothing else emits
## `Events.spoke` or `Events.overheard` (tests/test_speech.gd reads the source for it, and `SpeechWatch`
## catches one at run time).
##
## **The gate.** A line may declare what must be so when it's said (`needs`): in the line's own data (a town
## script line's `needs`, a moment's beat `needs`) or by its key in `config/speech.json` (`needs`, the longest
## key prefix that fits). Checked against the world at the moment it's spoken; false: not said, and written
## down (`refused`) with the line, the speaker and the fact that failed. Under every line, whatever it
## declares: the speaker is there, alive, awake and can speak (`voice: false` for a grunt, `awake: false`
## for a groan in his sleep). An unknown need is false: never guess.
##
## **The director.** One owner of every voice, by a fixed order: a mission's scene > a reaction to violence
## and wounds > the player's word and its answers > the town's happenings > ambient talk.
##   - A scene's cast is the scene's: a man a SceneHold holds, one a scene claimed (`claim`), or one who's
##     just said a scene's line says no happening's or ambient line (but the keys in `cast_keeps`).
##   - One thing at a time: while he's saying a line, a line no higher isn't said (a scene's, a reaction's
##     and an answer to you cut in on their own kind: the newest is what's happening; a cry of pain or
##     fright, the keys in `cuts`, cuts anything; a system's next line cuts its own last, its gaps its own).
##   - A line that waited past its moment (`born`, `keep_s`) is dropped, never said late.
##
## Cheap: a dictionary look-up and a few comparisons a line; nothing a frame.

## Who's speaking for what, lowest first (the director's order).
enum Tier { AMBIENT, HAPPENING, PLAYER, VIOLENCE, SCENE }
const TIER_NAMES := ["ambient", "happening", "player", "violence", "scene"]

const DATA_PATH := "res://config/speech.json"

## Off: every line goes straight out as it did before #2056 (the soak's `--speech=off`, to count what the
## gate and the director stop).
static var on := true
## Keep every line said in `said_log` and count by key (tests, the soak; SpeechWatch turns it on).
static var keep_log := false
## Every line said while `keep_log`: {t, who, key, tier, text, cut, wrong ("" or why the gate and the
## director would have stopped it: only with `on` false)}.
static var said_log: Array = []
## Every line not said (always kept, the last `REFUSED_MAX`): {t, who, key, tier, text, why, fact}.
static var refused: Array = []
const REFUSED_MAX := 400
## Counts since the last `clear`: said, and each reason a line wasn't.
static var counts := {}
## True only inside `say`'s own emit (SpeechWatch: a line that comes out with it false went round).
static var passing := false
## While `passing`: how long the line in the air is worth showing late (s: the opts' `keep_s`, else its tier's), for the
## subtitles' waiting list (PlayerWounds, #2089).
static var passing_keep_s := 4.0
## While `passing`: its tier, its key, who it's said to (the subtitles': how far it's heard, whose screen it's for, #2230).
static var passing_tier := Tier.SCENE
static var passing_key := ""
static var passing_to: Object = null

static var _data := {}
static var _needs_cache := {}
## Speaker's instance id -> [until (s), tier, key].
static var _voice := {}
## Speaker's instance id -> the scene's until (s): he said a scene's line, or a scene claimed him (INF).
static var _cast := {}
## What Speech can't see itself, asked of who can: name -> Callable(want: Variant, speaker: Node, opts: Dictionary) -> bool.
static var _sources := {}
## What each man's been told outright (#2078, `knows`: a scene's cast knows its scene): person id -> {fact: true}.
static var _told := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		var d: Variant = JSON.parse_string(f.get_as_text()) if f != null else null
		_data = d if d is Dictionary else {"needs": {}}
	return _data


## Seconds on the director's clock (physics frames: the same in a headless run flat out).
static func now() -> float:
	return float(Engine.get_physics_frames()) / float(Engine.physics_ticks_per_second)


## A fresh world (GameReset.clear_world) or a test's start: nobody's mid-line, no cast, no log.
static func clear() -> void:
	_voice.clear()
	_cast.clear()
	_sources.clear()
	_told.clear()
	said_log.clear()
	refused.clear()
	counts.clear()
	passing = false


## Everyone's finished his line (a jump of the clock: a night slept through, a test's next day).
static func settle() -> void:
	_voice.clear()


## A fact Speech can't see for itself (`happening`, `quiet`): who knows it answers. One a name; the last wins.
## A method, never a lambda: `_sources` is static, so the engine frees it at quit after the scripts, and a
## lambda whose script has gone writes into freed memory as it goes (the cabin's aborted at quit, #924).
static func source(name: StringName, f: Callable) -> void:
	_sources[name] = f


## These men know these facts (#2078, `knows`): a scene tells its cast what it's about (Act.claim_cast), and
## what happens in it (a death in front of them). Until `clear` (a fresh world: by then the town's news holds it).
static func tell(men: Array, facts: Array) -> void:
	for m: Variant in men:
		var pid := _id_of(m as Node) if m is Node and is_instance_valid(m) else String(m) if m is String or m is StringName else ""
		if pid == "":
			continue
		var mine: Dictionary = _told.get(pid, {})
		_told[pid] = mine
		for f: Variant in facts:
			mine[String(f)] = true


## Does he know `fact` (#2078: a man speaks only of what he could know)? Told outright (`tell`), else the town's
## news (the `knows` source, ValleyFolk's: TownNews.knows, what he saw, heard or was told; #2082's rule for a death).
## No news here (a lab with no town): nothing to know it by, so he does, as BodyStages.knows.
static func knows(speaker: Node, fact: String) -> bool:
	if speaker == null or not is_instance_valid(speaker):
		return false
	if (_told.get(_id_of(speaker), {}) as Dictionary).has(fact):
		return true
	var f: Variant = _sources.get(&"knows")
	if f is Callable and (f as Callable).is_valid():
		return bool((f as Callable).call(fact, speaker, {}))
	return true


## A line's `knows` as a list of facts, its `{n}` the key's n-th part ("dead.{1}" under "dead.townsman.fond":
## "dead.townsman"), so one prefix entry in the data serves every man's line.
static func knows_of(want: Variant, key: String) -> Array:
	var out := []
	for w: Variant in (want if want is Array else [want]):
		var t := String(w)
		for i in 4:
			if t.contains("{%d}" % i):
				t = t.replace("{%d}" % i, key.get_slice(".", i))
		out.append(t)
	return out


## A scene takes these men's voices until `release` (the hideout, the funeral: scenes with no SceneHold).
static func claim(men: Array) -> void:
	for m: Variant in men:
		if m is Node and is_instance_valid(m):
			_cast[(m as Node).get_instance_id()] = INF


static func release(men: Array) -> void:
	for m: Variant in men:
		if m is Node and is_instance_valid(m):
			_cast.erase((m as Node).get_instance_id())


## Is he a scene's now (held, claimed, or just spoke for one)?
static func in_scene(man: Node) -> bool:
	if man == null or not is_instance_valid(man):
		return false
	if now() < float(_cast.get(man.get_instance_id(), -INF)):
		return true
	return SceneHold.holding(man) != null


## Is he mid-line (the director's count, with or without a face)?
static func speaking(man: Node) -> bool:
	if man == null or not is_instance_valid(man):
		return false
	var v: Variant = _voice.get(man.get_instance_id())
	return v != null and now() < float(v[0])


## Seconds of his line still to say (0: he's quiet).
static func left_s(man: Node) -> float:
	if man == null or not is_instance_valid(man):
		return 0.0
	var v: Variant = _voice.get(man.get_instance_id())
	return maxf(float(v[0]) - now(), 0.0) if v != null else 0.0


## How long a line takes to say (the director's count: words, not the mouth's plan).
static func seconds_of(text: String) -> float:
	var d: Dictionary = data().get("pace", {})
	return float(d.get("base_s", 0.4)) + float(d.get("word_s", 0.3)) * text.split(" ", false).size()


## What `key` needs, from config/speech.json: its own entry, else the longest prefix entry ("outlaw.call_").
static func needs_of(key: String) -> Dictionary:
	if key == "":
		return {}
	var hit: Variant = _needs_cache.get(key)
	if hit != null:
		return hit
	var all: Dictionary = data().get("needs", {})
	var out := {}
	if all.has(key):
		out = all[key]
	else:
		var best := ""
		for k: String in all:
			if k.length() > best.length() and (k.ends_with(".") or k.ends_with("_")) and key.begins_with(k):
				best = k
		if best != "":
			out = all[best]
	var own := TownScript.says_needs(key)  # (a town script line's own `needs`)
	if not own.is_empty():
		out = out.merged(own, true)
	_needs_cache[key] = out
	return out


## A key's tier where the data gives one (`tiers`: "civ.shoved": "player"), else `dflt`.
static func tier_of(key: String, dflt: int) -> int:
	var t: Variant = (data().get("tiers", {}) as Dictionary).get(key)
	return TIER_NAMES.find(String(t)) if t != null and TIER_NAMES.has(String(t)) else dflt


## Say it, if it's true and his voice is free. `opts`:
##   `tier` (Tier; AMBIENT), `key` (the line's id: "outlaw.surrender", a town script id, "moment.<act>.<beat>"),
##   `needs` (the line's own, from its data; added to the key's), `to` (who it's said to),
##   `heard` (Events.overheard's info: it goes out as overheard, not spoke),
##   `born` (Speech.now() when it was wanted) and `keep_s` (how long it's worth saying; the tier's from data),
##   `pin` (a story's line: kept on screen over the barks, #1953).
## True if it was said.
static func say(speaker: Node, text: String, opts: Dictionary = {}) -> bool:
	if text == "" or speaker == null or not is_instance_valid(speaker):
		return false
	if StoryState.has_fact("badge.taken"):
		text = unsworn(text)
	var tier := int(opts.get("tier", Tier.AMBIENT))
	var key := String(opts.get("key", ""))
	var id := speaker.get_instance_id()
	var t := now()
	# Would it be said? Off (the soak's count of what main says), it goes out all the same, marked.
	var why := _why_not(speaker, tier, key, opts) if on or keep_log else ""
	if why != "" and on:
		_refuse(speaker, text, tier, key, why)
		return false
	var v: Variant = _voice.get(id)
	var cut: bool = v != null and t < float(v[0])
	_voice[id] = [t + seconds_of(text), tier, key]
	if tier == Tier.SCENE and float(_cast.get(id, -INF)) != INF:
		_cast[id] = t + float(data().get("scene_keeps_s", 12.0))
	counts["said"] = int(counts.get("said", 0)) + 1
	if cut:
		counts["cut"] = int(counts.get("cut", 0)) + 1
	if keep_log:
		said_log.append({"t": t, "who": _id_of(speaker), "key": key, "tier": tier, "text": text, "cut": cut, "wrong": why,
				"knows": _knows_in(key, opts)})
	if opts.get("silent", false):  # (his own words, already on his own screen: only the director's count of them)
		return true
	var pinned: Object = null
	if opts.get("pin", false):
		pinned = _player_wounds(speaker)
		if pinned != null:
			pinned.set(&"pin_next_talk", true)
	passing = true
	passing_tier = tier as Tier
	passing_key = key
	var to: Variant = opts.get("to")
	passing_to = to if is_instance_valid(to) and to is Object else null
	passing_keep_s = float(opts.get("keep_s", (data().get("keep_s", {}) as Dictionary).get(TIER_NAMES[tier], 4.0)))
	if opts.has("heard"):
		Events.overheard.emit(speaker, text, opts.heard)
	else:
		Events.spoke.emit(speaker, text)
	passing = false
	passing_tier = Tier.SCENE
	passing_key = ""
	passing_to = null
	passing_keep_s = 4.0
	if pinned != null and is_instance_valid(pinned):
		pinned.set(&"pin_next_talk", false)
	return true


static var _the_deputy: RegEx
static var _deputy: RegEx


## `text` as it's said of or to a man who's had the badge taken off him (#2231, TownBadge; the fact `badge.taken`): talked
## of, he's "the new man" again (TownNews.name_of's word for him); spoken to, "mister". One place for every line, whoever
## wrote it: a line that's only true with the badge on still needs `nolaw.deputy` itself.
static func unsworn(text: String) -> String:
	if not text.containsn("deputy"):
		return text
	if _deputy == null:
		_the_deputy = RegEx.create_from_string("\\b([Tt])(he|his|hat) [Dd]eputy\\b")
		# Spoken to: "Deputy" at the start, a sentence's start or after a comma; not "a deputy", "no deputy".
		_deputy = RegEx.create_from_string("(^\\W*|[.!?]\\W+|, )[Dd]eputy\\b")
	text = _the_deputy.sub(text, "$1$2 new man", true)
	var out := ""
	var from := 0
	for m: RegExMatch in _deputy.search_all(text):
		out += text.substr(from, m.get_start() - from) + m.get_string(1) + ("mister" if m.get_string(1) == ", " else "Mister")
		from = m.get_end()
	return out + text.substr(from)


## A wording's own needs, by its key and text ("outlaw.call_press\tHe's empty! Get him!"), read when first asked
## from the brains' line files (config/speech.json's `wordings`; not at load: the brains' lists load inside
## Speech's own loading, and its statics would wipe what they'd put here).
static var _wording := {}
static var _wordings_read := false


## A brain's lines from its data file (config/outlaw_lines.json's `lines`, #2089): kind (StringName) -> its
## wordings' texts. A wording there is its text, or {"text", "needs"} (`wording_needs`).
static func kinds_from(path: String, section := "lines") -> Dictionary:
	var out := {}
	var d: Variant = _read(path)
	if not (d is Dictionary and d.get(section) is Dictionary):
		push_error("Speech: no %s in %s" % [section, path])
		return out
	for k: String in d[section]:
		if not k.begins_with("_"):
			out[StringName(k)] = (d[section][k] as Array).map(func(w: Variant) -> String: return String(w.text) if w is Dictionary else String(w))
	return out


static func _read(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	return JSON.parse_string(f.get_as_text()) if f != null else null


## A wording's own needs, {} if it has none.
static func wording_needs(key: String, text: String) -> Dictionary:
	if not _wordings_read:
		_wordings_read = true
		for e: Variant in data().get("wordings", []):
			var d: Variant = _read(String(e.file))
			var sec: Variant = d.get(String(e.get("section", "lines"))) if d is Dictionary else null
			if not sec is Dictionary:
				push_error("Speech: no wordings in %s" % [e])
				continue
			for k: String in sec:
				if k == "by" and sec[k] is Dictionary:  # (a man's own wordings of a kind: card_game's `by.<man>.<kind>`)
					for man: String in sec[k]:
						_read_wordings(String(e.prefix), sec[k][man])
				else:
					_read_wordings(String(e.prefix), {k: sec[k]})
	return _wording.get(key + "\t" + text, {})


static func _read_wordings(prefix: String, kinds: Variant) -> void:
	if not kinds is Dictionary:
		return
	for k: String in kinds:
		for w: Variant in (kinds[k] if kinds[k] is Array else []):
			if w is Dictionary:
				_wording[prefix + k + "\t" + String(w.text)] = (w as Dictionary).get("needs", {})


## The wordings of a line under `key` that are true now, each [text, its own needs] ("He's empty!" needs the man
## it's about with nothing in his gun, #2089). Only a wording's own needs are asked here; the key's, the
## speaker's and the director's are `say`'s.
static func true_wordings(speaker: Node, key: String, lines: Array, opts: Dictionary = {}) -> Array:
	var out := []
	for w: Variant in lines:
		var n := wording_needs(key, String(w))
		var ok := true
		for k: String in n:
			if k != "awake" and k != "voice" and not _holds(k, n[k], speaker, opts):
				ok = false
				break
		if ok:
			out.append([String(w), n])
	return out


## Does need `k` hold of `speaker` now (for a caller choosing between two lines)?
static func holds(k: StringName, want: Variant, speaker: Node) -> bool:
	return _holds(String(k), want, speaker, {})


## Would it be said now ("" yes; else why not)? The same check `say` makes, nothing changed.
static func why_not(speaker: Node, opts: Dictionary = {}) -> String:
	if speaker == null or not is_instance_valid(speaker):
		return "gone"
	return _why_not(speaker, int(opts.get("tier", Tier.AMBIENT)), String(opts.get("key", "")), opts)


static func _why_not(speaker: Node, tier: int, key: String, opts: Dictionary) -> String:
	var needs := needs_of(key)
	var own: Variant = opts.get("needs")
	if own is Dictionary and not (own as Dictionary).is_empty():
		needs = needs.merged(own, true)
	# The speaker himself: there, alive, awake, with a voice.
	if speaker is HumanBody:
		var man := speaker as HumanBody
		if not man.is_inside_tree():
			return "absent"
		var p := man.physiology
		if p != null:
			if not p.alive:
				return "dead"
			if needs.get("awake", true) and (not p.is_conscious() or man.has_meta(&"asleep")):
				return "out"  # (cold, or asleep: a man dozing on a bench, SpotChore `doze`, #2154)
			if needs.get("voice", true) and needs.get("awake", true) and not p.can_speak():
				return "no_voice"
	elif speaker is Node and not speaker.is_inside_tree():
		return "absent"
	# Its moment's gone.
	if opts.has("born"):
		var keep := float(opts.get("keep_s", (data().get("keep_s", {}) as Dictionary).get(TIER_NAMES[tier], 4.0)))
		if now() - float(opts.born) > keep:
			return "late"
	# A scene's man says the scene's lines.
	if tier <= Tier.HAPPENING and in_scene(speaker) and not _starts(key, "cast_keeps"):
		return "cast"
	# A man in a cell (TownTomorrow) has the cell's lines and his cries, not the bar's (#2256: "My spot's still mine.").
	if tier <= Tier.PLAYER and speaker.has_meta(&"in_cell") and not _starts(key, "in_cell"):
		return "in_cell"
	# One thing at a time.
	var v: Variant = _voice.get(speaker.get_instance_id())
	if v != null and now() < float(v[0]):
		var held := int(v[1])
		# (His own system's next line is that system's timing: its gaps are its own, and the card table's or a
		# brain's clock can run faster than this one. The director settles it between systems.)
		var same: bool = tier == held and key != "" and key.get_slice(".", 0) == String(v[2]).get_slice(".", 0)
		if (tier < held or (tier == held and tier < Tier.PLAYER and not same)) and not _starts(key, "cuts"):
			return "busy"
	# What the line itself needs.
	for k: String in needs:
		if k == "awake" or k == "voice":
			continue
		if k == "knows":  # (the key's parts in it: `knows_of`)
			for fact: String in knows_of(needs[k], key):
				if not knows(speaker, fact):
					return "needs:knows"
			continue
		if not _holds(k, needs[k], speaker, opts):
			return "needs:" + k
	return ""


## The facts a line's `knows` asks (its key's and its own), for the log (SpeechWatch's `unknowing`).
static func _knows_in(key: String, opts: Dictionary) -> Array:
	var w: Variant = needs_of(key).get("knows")
	var own: Variant = opts.get("needs")
	if own is Dictionary and (own as Dictionary).has("knows"):
		w = own.knows
	return knows_of(w, key) if w != null else []


## Does `key` begin with one of the data's `list` (`cast_keeps`, `cuts`)?
static func _starts(key: String, list: String) -> bool:
	if key == "":
		return false
	for k: Variant in data().get(list, []):
		if key.begins_with(String(k)):
			return true
	return false


## One need against the world, now. An unknown one is false.
static func _holds(k: String, want: Variant, speaker: Node, opts: Dictionary) -> bool:
	var man := speaker as HumanBody
	match k:
		"armed":  # a gun on him, drawn or not
			return man != null and (man.held_gun != null) == bool(want)
		"gun_out":
			return man != null and man.gun_ready() == bool(want)
		"loaded":  # rounds in it (his brain's count)
			var b := man.get_node_or_null(^"Brain") if man != null else null
			var r: Variant = b.get(&"rounds") if b != null else null
			return r != null and (int(r) > 0) == bool(want)
		"wounded":
			return man != null and man.physiology != null and (man.physiology.wounds > 0) == bool(want)
		"fighting":  # not given up (#2113: a surrendered man called "Covering!"): his brain's mood isn't SURRENDERED
			var b := man.get_node_or_null(^"Brain") if man != null else null
			var m: Variant = b.get(&"mood") if b != null else null
			return (m == null or int(m) != int(OutlawBrain.Mood.SURRENDERED)) == bool(want)
		"knows_down":  # a man down that he knows of (CivilianBrain.knows_down)
			var b := man.get_node_or_null(^"Brain") if man != null else null
			return b != null and b.has_method(&"knows_down") and bool(b.call(&"knows_down")) == bool(want)
		"hit_by_own":  # a friend's round in him lately (his brain's `hit_by_own_at`, within `want` s or 3)
			var b := man.get_node_or_null(^"Brain") if man != null else null
			var at: Variant = b.get(&"hit_by_own_at") if b != null else null
			var within := float(want) if (want is float or want is int) else 3.0
			return at != null and now() - float(at) <= within
		"to":  # who it's said to: {alive, awake, within (m), gun_out}
			return _person_holds(opts.get("to") as Node, want, speaker)
		"player":  # Harlan: {alive, awake, within (m), gun_out}
			var tree := speaker.get_tree() if speaker.is_inside_tree() else null
			return _person_holds(tree.get_first_node_in_group(&"player") if tree != null else null, want, speaker)
		"scene":  # a scene holding men somewhere
			var any := false
			for h: SceneHold in SceneHold.live:
				if is_instance_valid(h) and h.on:
					any = true
					break
			return any == bool(want)
		"in_scene":  # he's a scene's himself
			return in_scene(speaker) == bool(want)
		"knows":  # (a wording's own: `true_wordings`; a line's is `_why_not`'s)
			for fact: String in knows_of(want, String(opts.get("key", ""))):
				if not knows(speaker, fact):
					return false
			return true
		"fact":  # the story's: {key: value}; `true` for any value set; [values] one of them ("" not set)
			for fk: String in (want as Dictionary):
				var fv: Variant = (want as Dictionary)[fk]
				if fv is bool:
					if StoryState.has_fact(fk) != bool(fv):
						return false
				elif fv is Array:  # one of these ("" for not set: "Earl tipped me" while Earl's alive, #2075)
					if not (fv as Array).has(str(StoryState.get_fact(fk, ""))):
						return false
				elif str(StoryState.get_fact(fk, "")) != str(fv):
					return false
			return true
		_:
			var f: Variant = _sources.get(StringName(k))
			if f is Callable and (f as Callable).is_valid():
				return bool((f as Callable).call(want, speaker, opts))
			return false


static func _person_holds(who: Node, want: Variant, speaker: Node) -> bool:
	if who == null or not is_instance_valid(who) or not who.is_inside_tree():
		return false
	if not want is Dictionary:
		return true
	var w := want as Dictionary
	var p: Variant = _physiology_of(who)
	if w.has("alive") and (p != null and bool(p.alive)) != bool(w.alive):
		return false
	if w.has("awake") and (p != null and bool(p.is_conscious())) != bool(w.awake):
		return false
	if w.has("gun_out") and _gun_out(who) != bool(w.gun_out):  # (a gun drawn in his hand: "Put that up")
		return false
	if w.has("empty") and _empty(who) != bool(w.empty):  # nothing in his gun ("He's empty!", #2089)
		return false
	if w.has("wounded") and (p != null and int(p.wounds) > 0) != bool(w.wounded):  # (a wound on him: "You are hit", #2089)
		return false
	if w.has("person") and String(who.get(&"person_id")) != String(w.person):  # (who he is: a line that names a man, #2089)
		return false
	if w.has("within") and who is Node3D and speaker is Node3D:
		if at_of(who).distance_to(at_of(speaker)) > float(w.within):
			return false
	return true


## His body's state: a man's own, Harlan's in his wounds (Player has none of its own: #2070, `player: {alive}`
## was false for him).
static func _physiology_of(who: Node) -> Variant:
	var p: Variant = who.get(&"physiology")
	if p == null:
		var w: Variant = who.get(&"wounds")
		p = w.get(&"physiology") if w is Object else null
	return p


## A gun drawn in his hand: a man's `gun_ready`, Harlan's drawn and selected (PlayerDrink.gun_out).
static func _gun_out(who: Node) -> bool:
	if who is HumanBody:
		return (who as HumanBody).gun_ready()
	var d: Variant = who.get(&"drink")
	return d is Object and d.has_method(&"gun_out") and bool(d.gun_out())


## Nothing to shoot in the gun in his hand: a man's brain's count (or no gun), Harlan's weapon's own.
static func _empty(who: Node) -> bool:
	if who is HumanBody:
		var b := who.get_node_or_null(^"Brain")
		var r: Variant = b.get(&"rounds") if b != null else null
		return (who as HumanBody).held_gun == null or (r != null and int(r) <= 0)
	var w: Variant = who.get(&"weapon")
	if w is RevolverViewmodel:
		return (w as RevolverViewmodel).state.rounds_loaded() == 0
	if w is ShotgunViewmodel:
		return (w as ShotgunViewmodel).state.shells_loaded() == 0
	if w is Winchester73Viewmodel:
		return (w as Winchester73Viewmodel).state.rounds_ready() == 0
	return w == null


## Where he is: his body (a man carried or fallen: his root can be far from it, #2007).
static func at_of(n: Node) -> Vector3:
	if n is HumanBody:
		return FolkDayBook._body_at(n as HumanBody)
	return (n as Node3D).global_position if n is Node3D else Vector3.INF


static func _refuse(speaker: Node, text: String, tier: int, key: String, why: String) -> void:
	counts[why] = int(counts.get(why, 0)) + 1
	if refused.size() >= REFUSED_MAX:
		refused.pop_front()
	refused.append({"t": now(), "who": _id_of(speaker), "key": key, "tier": tier, "text": text, "why": why})


static func _id_of(speaker: Node) -> String:
	var pid: Variant = speaker.get(&"person_id")
	return String(pid) if pid != null and String(pid) != "" else String(speaker.name)


static func _player_wounds(speaker: Node) -> Object:
	if not speaker.is_inside_tree():
		return null
	var p := speaker.get_tree().get_first_node_in_group(&"player")
	var w: Variant = p.get(&"wounds") if p != null else null
	return w if w is Object else null
