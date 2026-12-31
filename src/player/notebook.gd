class_name Notebook
extends Node
## Harlan's notebook and his pocket watch (#1847; Sean's play of 2026-12-10: "the player has no idea
## what to do"). A pocket notebook in his own hand, period-true: no quest markers, no map pins. Each
## entry of config/notebook.json is written once, the moment the story's facts say it's so (the same
## `needs` the Missions table reads; `days_after`, `hours`): what happened in a line, what's to do in
## another. Written, its `next` comes up on screen as a cue ("Notebook: ..."), held till it can be read
## (`Cues.read_s`), never cut short; cues queue rather than write over each other. J (a pad's d-pad up)
## brings the book up (NotebookPage, #1886: a pocket memorandum book in pencil): today's page with the
## day, his watch and the newest entry, what's to do boxed; the page before with what came earlier.
## An entry's `list` (["Flour, 25 lb", {"text": ..., "done": {facts}}]) is pencilled under it, each
## item struck through once its `done` holds. An entry with a `where` sends a townsman's word when you're far
## off ("Funeral's up at the graveyard..."), text only, once an entry.
##
## Written entries are StoryState facts (`note.<id>`, with their day and hour), so a sleep's save keeps
## them, a retry's checkpoint puts them back as they stood and a fresh start wipes them. Asked twice a
## second (`poll_s`): a few dictionary lookups. On only where the story runs (`active`): the valley with
## its folk, and the Missions table asked in play or a story start (`--mission=`, `--moment=`,
## `--notebook`); never in the screenshots' or a test's town unless the test says so (`forced`).

const DATA := "res://config/notebook.json"
const FACT := "note."

## Tests: on (true) or off (false) whatever the command line; null: by `active`.
static var forced: Variant = null
## The clock's hour at the last look (an entry's `next_by` hours; -1: not looked yet, any).
static var now_hour := -1.0

var player: Player
## Is the book open?
var open := false
## The cues still to show ([text]) and the one showing.
var _queue: PackedStringArray = []
var _cue_left := 0.0
var _poll := 0.0
var _point_t := 0.0
var _started := false
var _on := false
var _data := {}

var _layer: CanvasLayer
var _cue: Label
var _watch_line: Label
var _cue_back: PanelContainer
## The book as he holds it open (NotebookPage, #1886).
var page: NotebookPage

## What was cued this run, oldest first (the tests, the bridge).
var cued: PackedStringArray = []


static func data() -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return d if d is Dictionary else {"entries": []}


## Does the story run here? (`args` the command line's user args.)
static func active(tree: SceneTree, args: PackedStringArray = OS.get_cmdline_user_args()) -> bool:
	if forced != null:
		return bool(forced)
	if tree == null or tree.get_first_node_in_group(&"valley_folk") == null:
		return false
	if "--no-notebook" in args:
		return false
	if "--notebook" in args or Missions.on(args):
		return true
	for a: String in args:
		if a.begins_with("--mission=") or a.begins_with("--moment="):
			return true
	return false


## The words of `hour` as a man reads his watch: "twenty past ten in the morning".
static func watch_words(hour: float) -> String:
	var mins := int(roundf(fposmod(hour, 24.0) * 12.0)) * 5  # to the nearest five minutes
	var h := (mins / 60) % 24
	var m := mins % 60
	const NAMES := ["twelve", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven"]
	var hn: String = NAMES[h % 12]
	var next_hn: String = NAMES[(h + 1) % 12]
	var said := ""
	match m:
		0: said = "%s o'clock" % hn
		15: said = "a quarter past %s" % hn
		30: said = "half past %s" % hn
		45: said = "a quarter to %s" % next_hn
		_:
			var words := {5: "five", 10: "ten", 20: "twenty", 25: "twenty-five"}
			said = "%s past %s" % [words[m], hn] if m < 30 else "%s to %s" % [words[60 - m], next_hn]
	var at := h
	var part := "at night"
	if at >= 5 and at < 12:
		part = "in the morning"
	elif at >= 12 and at < 17:
		part = "in the afternoon"
	elif at >= 17 and at < 21:
		part = "in the evening"
	if m == 0 and h == 12:
		return "noon"
	if m == 0 and h == 0:
		return "midnight"
	return "%s %s" % [said, part]


## The entries written, newest first: [{id, text, next, day, hour}].
static func written(d: Dictionary = {}) -> Array:
	if d.is_empty():
		d = data()
	var out: Array = []
	var i := 0
	for e: Dictionary in d.get("entries", []):
		var k := FACT + String(e.id)
		if StoryState.has_fact(k):
			var w: Array = StoryState.when.get(k, [1, 0.0])
			out.append({"id": String(e.id), "text": String(e.get("text", "")), "next": next_of(e),
					"day": int(w[0]), "hour": float(w[1]), "order": i})
		i += 1
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.day != b.day:
			return a.day > b.day
		if not is_equal_approx(a.hour, b.hour):
			return a.hour > b.hour
		return a.order > b.order)
	return out


## What's to do under entry `e` now: the first of its `next_by` whose facts and hours hold (#1944: the
## invitation kept pointing at the store with the goods got), else its `next`.
static func next_of(e: Dictionary, hour := now_hour) -> String:
	for nb: Variant in e.get("next_by", []):
		if not nb is Dictionary:
			continue
		var hs: Array = (nb as Dictionary).get("hours", [])
		if hs.size() >= 2 and (hour < 0.0 or not ValleyFolk.in_hours(hour, hs)):
			continue
		if Missions.holds((nb as Dictionary).get("needs", {})):
			return String((nb as Dictionary).get("next", ""))
	return String(e.get("next", ""))


## Is entry `e` so now (its facts, its day, its hours)?
static func holds(e: Dictionary, day: int, hour: float) -> bool:
	if not Missions.holds(e.get("needs", {})):
		return false
	if not Missions.day_ok(e, day):
		return false
	var hs: Array = e.get("hours", [])
	return hs.size() < 2 or ValleyFolk.in_hours(hour, hs)


func _ready() -> void:
	_data = data()
	_build()
	Events.hours_passed.connect(_on_hours_passed)


## Time gone by in the dark (a sleep, Z sat): a cue still up is from before it, its hour too (#1879: "Sunday, twenty
## to eleven" over Monday's dawn). Gone; the page keeps it.
func _on_hours_passed(_hours: float, why: StringName) -> void:
	if why == &"rode":
		return
	_queue.clear()
	_cue_left = 0.0
	_next_cue()


func _clock() -> DayCycle:
	return get_tree().get_first_node_in_group(&"day_cycle") as DayCycle if is_inside_tree() else null


func _process(delta: float) -> void:
	_cue_step(delta)
	if Input.is_action_just_pressed(&"notebook") and player != null and player.input_enabled:
		toggle()
	_poll -= delta
	if _poll > 0.0:
		return
	_poll = float(_data.get("poll_s", 0.5))
	if not _started:
		_started = true
		_on = active(get_tree())
	if not _on:
		return
	step(_poll)
	if open:
		_fill()


## One look at the story: write what's come true (cue it), and a townsman's word if you're far off.
## True if anything was written.
func step(dt := 0.5) -> bool:
	var clock := _clock()
	if clock == null or SaveGame.load_waits():
		return false  # (#1944: a load's story is put back before its clock: nothing written against noon of day 1)
	var any := write(clock.day, clock.time_of_day)
	_point_step(dt, clock)
	return any


## Write every entry that's come true at `day`, `hour`; cue the newest. True if any was written.
func write(day: int, hour: float) -> bool:
	now_hour = hour
	var fresh: Array = []
	for e: Dictionary in _data.get("entries", []):
		if StoryState.has_fact(FACT + String(e.id)):
			continue
		if holds(e, day, hour):
			StoryState.set_fact(FACT + String(e.id), true, day, hour)
			fresh.append(e)
	if fresh.is_empty():
		return false
	# A load or a story start can bring several true at once: only the newest is cued.
	var e: Dictionary = fresh[-1]
	var line := next_of(e, hour)
	if line == "":
		line = String(e.get("text", ""))
	var first := not StoryState.has_fact("note._told")
	if first:
		StoryState.set_fact("note._told", true, day, hour)
	cue("Notebook: %s%s" % [line, "   (%s: read it)" % key_label() if first else ""])
	_point_t = 0.0
	return true


## Show `text` on screen, after any still showing, held till it can be read.
func cue(text: String) -> void:
	cued.append(text)
	_queue.append(text)
	if _cue_left <= 0.0:
		_next_cue()


func _next_cue() -> void:
	if _queue.is_empty():
		_cue.text = ""
		_cue_back.visible = false
		return
	var t := _queue[0]
	_queue.remove_at(0)
	var clock := _clock()
	_watch_line.text = "%s, %s by the watch" % [Calendar.date_text(clock.day), watch_words(clock.time_of_day)] if clock != null else ""
	_cue.text = t
	_cue_back.visible = not open
	_cue_left = Cues.read_s(t)


func _cue_step(delta: float) -> void:
	if _cue_left <= 0.0:
		return
	if covered():
		return  # nobody can read it under the load card or the start's card: its time waits
	_cue_left -= delta
	if _cue_left <= 0.0:
		_next_cue()


## Is the cue covered (the open book, the load card, the start's Continue card)?
func covered() -> bool:
	return open or ShaderWarmup.covering or SaveGame.load_waits() or (is_inside_tree() and get_tree().get_first_node_in_group(&"continue_card") != null)


## The cue on screen now ("" if none).
func cue_text() -> String:
	return _cue.text if _cue_back.visible else ""


## The newest entry's `where`, while its facts still hold: a townsman by you says the way once.
func _point_step(dt: float, clock: DayCycle) -> void:
	var w := written(_data)
	if w.is_empty():
		return
	var top: Dictionary = w[0]
	var e := _entry(top.id)
	var where: Dictionary = e.get("where", {})
	if where.is_empty() or StoryState.has_fact(FACT + "point." + String(e.id)) or player == null:
		return
	if not holds(e, clock.day, clock.time_of_day) or not Missions.holds(where.get("needs", {})):
		return
	_point_t += dt
	if _point_t < float(_data.get("point_after_s", 20.0)):
		return
	var at := place_at(String(where.get("place", "")))
	if at == Vector3.INF:
		return
	var me := player.global_position
	if Vector2(me.x - at.x, me.z - at.z).length() < float(where.get("far_m", 60.0)):
		return
	var man := _speaker()
	if man == null:
		return
	StoryState.set_fact(FACT + "point." + String(e.id), true, clock.day, clock.time_of_day)
	Speech.say(man, String(where.get("point", "")), {"tier": Speech.Tier.PLAYER, "key": "notebook.point"})


func _entry(id: String) -> Dictionary:
	for e: Dictionary in _data.get("entries", []):
		if String(e.id) == id:
			return e
	return {}


## Where a place is: a ValleyLayout place, else a ValleyFolk building's door (INF: unknown).
func place_at(id: String) -> Vector3:
	if id == "":
		return Vector3.INF
	var lay := ValleyLayout.main()
	if lay != null and lay.has_place(id):
		var xz := lay.place_at(id)
		return Vector3(xz.x, 0.0, xz.y)
	var vf := get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
	if vf != null:
		var d := vf.door(StringName(id))
		if d != Vector3.ZERO and d.is_finite():
			return d
	return Vector3.INF


## A townsman near you, up and calm enough to talk (null: nobody).
func _speaker() -> HumanBody:
	var vf := get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
	if vf == null:
		return null
	var best: HumanBody = null
	var best_d := float(_data.get("speaker_m", 9.0))
	for man: Variant in vf.people.values():
		if not man is HumanBody or not is_instance_valid(man):
			continue
		var h := man as HumanBody
		if h.physiology == null or not h.physiology.alive or not h.physiology.is_conscious():
			continue
		var d := h.global_position.distance_to(player.global_position)
		if d < best_d:
			best = h
			best_d = d
	return best


func toggle() -> void:
	open = not open
	# The banner waits under the open book (its time too: `covered`), not drawn over it.
	_cue_back.visible = not open and _cue.text != "" and _cue_left > 0.0
	if open:
		_fill()
	page.set_open(open)
	_page_sound(open)


## The leaves' rustle as it's opened (a turn and a settle) or shut, at his hands (GameAudio).
func _page_sound(opening: bool) -> void:
	if not is_inside_tree():
		return
	var ears := GameAudio.ears_of(self)
	if ears == null:
		return
	GameAudio.play(self, &"page_open" if opening else &"page_close", ears.global_position + Vector3(0.0, -0.35, 0.0),
			{"delay": false, "walls": false, "unit_size": 2.0, "volume_db": -4.0, "max_db": -2.0})


## The key that opens and shuts the book, as the keyboard's cap reads ("J").
static func key_label() -> String:
	for ev: InputEvent in InputMap.action_get_events(&"notebook") if InputMap.has_action(&"notebook") else []:
		var k := ev as InputEventKey
		if k != null:
			return OS.get_keycode_string(k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode)
	return "J"


## What's written, oldest first, as the page draws it: {day, part, text, next, list: [{text, done}]}.
func page_entries() -> Array:
	var out: Array = []
	var w := written(_data)
	for i in range(w.size() - 1, -1, -1):
		var e: Dictionary = w[i]
		var items: Array = []
		for it: Variant in _entry(e.id).get("list", []):
			var item: Dictionary = it if it is Dictionary else {"text": String(it)}
			var done: Variant = item.get("done", false)
			items.append({"text": String(item.get("text", "")),
					"done": Missions.holds(done) if done is Dictionary else bool(done)})
		out.append({"day": e.day, "part": _part(e.hour), "text": e.text, "next": e.next, "list": items})
	return out


func _fill() -> void:
	var clock := _clock()
	if clock != null:
		page.day = clock.day
		page.hour = clock.time_of_day
	page.key = key_label()
	page.entries = page_entries()
	page.redraw()


static func _part(hour: float) -> String:
	var h := fposmod(hour, 24.0)
	if h >= 5.0 and h < 12.0:
		return "morning"
	if h >= 12.0 and h < 17.0:
		return "afternoon"
	if h >= 17.0 and h < 21.0:
		return "evening"
	return "night"


func _build() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 96  # over the acts' black cards (90) and sleep's fade (95): a cue is read on them
	add_child(_layer)
	var ink := Color(0.16, 0.12, 0.08)
	# The cue: high on the screen, under the card layer, clear of the prompt line at the bottom.
	_cue_back = PanelContainer.new()
	var cb := StyleBoxFlat.new()
	cb.bg_color = Color(0.05, 0.04, 0.03, 0.62)
	cb.set_content_margin_all(10.0)
	cb.set_corner_radius_all(3)
	_cue_back.add_theme_stylebox_override(&"panel", cb)
	_cue_back.anchor_left = 0.18
	_cue_back.anchor_right = 0.82
	_cue_back.anchor_top = 0.07
	_cue_back.anchor_bottom = 0.07
	_cue_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cue_back.visible = false
	_layer.add_child(_cue_back)
	_cue = Label.new()
	_cue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cue.add_theme_color_override(&"font_color", Color(0.95, 0.9, 0.8))
	_cue.add_theme_font_size_override(&"font_size", 20)
	var cue_col := VBoxContainer.new()
	_cue_back.add_child(cue_col)
	cue_col.add_child(_cue)
	# The hour under it, as his watch says it (the critic's run: nothing showed the hour).
	_watch_line = Label.new()
	_watch_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_watch_line.add_theme_color_override(&"font_color", Color(0.8, 0.75, 0.66))
	_watch_line.add_theme_font_size_override(&"font_size", 15)
	cue_col.add_child(_watch_line)
	# The book (#1886): drawn by NotebookPage, under the cue's layer.
	page = NotebookPage.new()
	page.key = key_label()
	_layer.add_child(page)
	_layer.move_child(page, 0)
