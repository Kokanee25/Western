class_name SpeechWatch
extends RefCounted
## The check that keeps Speech true (#2056): listens to every line that comes out (Events.spoke,
## Events.overheard) and judges it on its own, not on Speech's word: one that went round the director, one
## said by the dead, a man out cold or one who isn't there, one said over his own last line, the same words
## again too soon, a key said too often, one about what he couldn't know (`unknowing`, #2078: its `knows` asked
## again of the town's news as it comes out); and, from Speech's log, what the gate and the director stopped
## (or, with Speech off, would have: what main says). `catalogue` gives the keys never said.
## Tests check `faults()`; the soak writes `report_md()`.

## [what, who, key, text] of each fault (the first `KEEP`).
var found: Array = []
const KEEP := 60
## How many of each: round, dead, out, absent, unknowing, stacked, repeat_man, repeat_any.
var n := {}
var lines := 0
## Key -> times said.
var by_key := {}
var _last := {}  # speaker id -> [t, until, text, key]
var _text_at := {}  # text -> t
var _log_from := 0
var _was_log := false
var _t0 := 0.0
var _often: Dictionary


func _init() -> void:
	_was_log = Speech.keep_log
	Speech.keep_log = true
	_log_from = Speech.said_log.size()
	_t0 = Speech.now()
	_often = Speech.data().get("often", {})
	Events.spoke.connect(_on_spoke)
	Events.overheard.connect(_on_overheard)


## Done: stop listening, Speech's log as it was.
func stop() -> void:
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)
		Events.overheard.disconnect(_on_overheard)
	Speech.keep_log = _was_log


func _on_overheard(speaker: Node, text: String, _info: Dictionary) -> void:
	_on_spoke(speaker, text)


func _on_spoke(speaker: Node, text: String) -> void:
	lines += 1
	var e: Dictionary = Speech.said_log[-1] if Speech.passing and not Speech.said_log.is_empty() else {}
	var key := String(e.get("key", ""))
	var who := Speech._id_of(speaker) if speaker != null and is_instance_valid(speaker) else "?"
	if not Speech.passing:
		_fault("round", who, key, text)
	if key != "":
		by_key[key] = int(by_key.get(key, 0)) + 1
	if speaker is HumanBody:
		var man := speaker as HumanBody
		var p := man.physiology
		var groan: bool = Speech.needs_of(key).get("awake", true) == false
		if not man.is_inside_tree():
			_fault("absent", who, key, text)
		elif p != null and not p.alive:
			_fault("dead", who, key, text)
		elif p != null and not p.is_conscious() and not groan:
			_fault("out", who, key, text)
	for fact: Variant in e.get("knows", []):
		if speaker != null and is_instance_valid(speaker) and not Speech.knows(speaker, String(fact)):
			_fault("unknowing", who, key, "%s (%s)" % [text, fact])
			break
	var t := Speech.now()
	var id := speaker.get_instance_id() if speaker != null and is_instance_valid(speaker) else 0
	var last: Variant = _last.get(id)
	if last != null:
		# Over his own last line, by a line that had no call to cut in (a scene's and a reaction's do).
		if t < float(last[1]) and int(e.get("tier", Speech.Tier.AMBIENT)) < Speech.Tier.PLAYER and (key == "" or key.get_slice(".", 0) != String(last[3]).get_slice(".", 0)):
			_fault("stacked", who, key, text)
		if String(last[2]) == text and t - float(last[0]) < float(_often.get("same_man_s", 20.0)):
			_fault("repeat_man", who, key, text)
	if (last == null or String(last[2]) != text) and _text_at.has(text) and t - float(_text_at[text]) < float(_often.get("same_any_s", 60.0)) \
			and text.split(" ", false).size() > 2:
		_fault("repeat_any", who, key, text)
	_last[id] = [t, t + Speech.seconds_of(text), text, key]
	_text_at[text] = t


func _fault(what: String, who: String, key: String, text: String) -> void:
	n[what] = int(n.get(what, 0)) + 1
	if found.size() < KEEP:
		found.append([what, who, key, text])


## What the gate and the director made of the lines since this began: Speech's reasons -> count (with
## Speech on: lines not said; off: lines said that wouldn't have been).
func stopped() -> Dictionary:
	var out := {}
	if Speech.on:
		for r: Dictionary in Speech.refused:
			if float(r.t) >= _t0:
				out[r.why] = int(out.get(r.why, 0)) + 1
	else:
		for i in range(mini(_log_from, Speech.said_log.size()), Speech.said_log.size()):
			var w := String(Speech.said_log[i].get("wrong", ""))
			if w != "":
				out[w] = int(out.get(w, 0)) + 1
	return out


## The faults a test fails on: a line round the director, or said by the dead, a man out cold or one not there, or
## of what he couldn't know.
func faults() -> Array:
	return found.filter(func(f: Array) -> bool: return f[0] in ["round", "dead", "out", "absent", "unknowing"])


## Keys said more than `often.key_an_hour` times an hour of the director's clock: [[key, times]].
func too_often() -> Array:
	var hours := maxf((Speech.now() - _t0) / 3600.0, 1.0 / 6.0)
	var out := []
	for k: String in by_key:
		if float(by_key[k]) / hours > float(_often.get("key_an_hour", 30)):
			out.append([k, int(by_key[k])])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return out


## Every key a line can be said under, from the data: the town's script, the brains' kinds.
static func catalogue() -> Array:
	var out: Array = TownScript.lines().keys()
	for k: StringName in OutlawBrain.LINES:
		out.append("outlaw." + String(k))
	for k: StringName in CivilianBrain.LINES:
		out.append("civ." + String(k))
	return out


## The catalogue's keys not said since this began, by family (the key's first part): {family: count}.
func never_said() -> Dictionary:
	var out := {}
	for k: String in catalogue():
		if not by_key.has(k):
			var fam := k.get_slice(".", 0)
			out[fam] = int(out.get(fam, 0)) + 1
	return out


func report() -> Dictionary:
	return {"lines": lines, "speech_on": Speech.on, "faults": n.duplicate(), "stopped": stopped(), "cut": int(Speech.counts.get("cut", 0)),
			"too_often": too_often().slice(0, 12), "never_said": never_said(), "keys_said": by_key.size(), "keys": catalogue().size(),
			"examples": found.slice(0, 20)}


## The soak's section.
func report_md() -> String:
	var r := report()
	var md := "## The lines (Speech %s)\n\n%d lines said, %d keys of %d in the catalogue.\n\n" % ["on" if Speech.on else "OFF: as before #2056", lines, by_key.size(), catalogue().size()]
	md += "| what | count |\n|---|---|\n"
	for k: String in ["round", "dead", "out", "absent", "unknowing", "stacked", "repeat_man", "repeat_any"]:
		md += "| heard: %s | %d |\n" % [k, int(n.get(k, 0))]
	var st: Dictionary = r.stopped
	var keys := st.keys()
	keys.sort()
	for k: String in keys:
		md += "| %s: %s | %d |\n" % ["not said" if Speech.on else "said, though", k, int(st[k])]
	md += "| a line cut by his next | %d |\n\n" % int(r.cut)
	if not (r.too_often as Array).is_empty():
		md += "Said too often: " + ", ".join((r.too_often as Array).map(func(x: Array) -> String: return "%s x%d" % x)) + "\n\n"
	md += "Never said, by family: " + ", ".join((r.never_said as Dictionary).keys().map(func(k: String) -> String: return "%s %d" % [k, int(r.never_said[k])])) + "\n\n"
	for f: Array in found.slice(0, 20):
		md += "- %s: %s (%s) \"%s\"\n" % f
	return md
