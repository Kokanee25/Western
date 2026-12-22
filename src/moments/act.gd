class_name Act
extends Moment
## A mission's scene, the first cut of "acts" (roadmap 3.5; docs/missions/BUILD_ORDER.md's 0.1,
## started by the sheriff on the road, issue #746): a Moment (a situation from data, played by the
## systems) with what a story scene needs on top:
## - lines chosen by a man's state: `lines.<beat>.<band>` in the data, the band by his blood loss
##   (`bands`: clear, weak, fading; out when he's not conscious), a list taken in turn;
## - typed cards (a black screen and a line: the stand-ins for what isn't built, a ride, a wait);
## - prompts on screen (what a key does here);
## - the story facts it sets (StoryState), stamped with the clock.
## Small on purpose: the next mission grows it, and when two have used it it's tidied into a system.

## The blood-loss bands by default (`bands` in the data overrides): under each share lost, that band.
const BANDS := {"clear": 0.22, "weak": 0.32, "fading": 0.5}

var _said := {}  # beat -> how many of its lines have been said
var _card_layer: CanvasLayer
var _card_label: Label
var _card_left := 0.0
var _player: Player
## The reading floor's scale (an act's `pace`: the tests run them quicker); 0 = no floor, a card's own
## seconds only. Opt-in (#1845: the sheriff's act sets it), so other acts' paced tests keep their timing.
var read_pace := 0.0
## The card up waits for a key once it's been read (#1845: the end card went before Sean could read it,
## and Enter on it started the opening again): any key, a click or a pad's button goes on, never the
## retry. Unattended (a run, the bridge), it goes after CARD_WAIT_MAX_S.
var _card_wait := false
var _card_up_s := 0.0
var _card_hint: Label
## A key goes on only once the card's been up this long (not the key that was down as it came up).
const CARD_KEY_AFTER_S := 1.0
const CARD_WAIT_MAX_S := 90.0
const CARD_HINT := "(any key: go on)"
## The last card was put away by a key (the tests).
var card_keyed := false


## The men an act with no SceneHold takes the voices of (the hideout, the funeral): `Speech.claim` till it ends.
var _claimed: Array = []


func claim_cast(men: Array) -> void:
	Speech.claim(men)
	Speech.tell(men, scene_knows())  # (#2078: a scene's cast knows its scene)
	for m: Variant in men:
		if not _claimed.has(m):
			_claimed.append(m)


## What its cast knows (#2078, Speech's `knows`): `scene.<moment>`, the data's `knows` and the deaths in it so far.
var _seen_dead: Array = []


func scene_knows() -> Array:
	var out: Array = ["scene." + String(moment_name)]
	out.append_array(data.get("knows", []) as Array)
	out.append_array(_seen_dead)
	return out


## A man dies while the scene runs: its cast saw it (within `SEEN_DEAD_M` of one of them), so knows it.
const SEEN_DEAD_M := 40.0


func _on_scene_death(p: Node, _cause: StringName) -> void:
	if not p is HumanBody or not is_instance_valid(p):
		return
	var at := Speech.at_of(p)
	var near := _claimed.any(func(m: Variant) -> bool: return m is Node3D and is_instance_valid(m) and Speech.at_of(m).distance_to(at) <= SEEN_DEAD_M)
	if not near:
		return
	var f := "dead." + Speech._id_of(p)
	if not _seen_dead.has(f):
		_seen_dead.append(f)
	Speech.tell(_claimed, [f])


func release_cast() -> void:
	Speech.release(_claimed)
	_claimed.clear()


func _finish(final_state: StringName) -> void:
	release_cast()
	super._finish(final_state)


func player() -> Player:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Player
	return _player


## The day's clock: the street's own, else the game's (the valley under Main has it beside it).
func clock() -> DayCycle:
	var c := street.find_child("DayCycle", true, false) as DayCycle if street else null
	if c == null and is_inside_tree():
		c = get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	return c


## A man's band by his body: out (not conscious), else by blood lost (`bands`).
func band_of(p: Physiology) -> String:
	if p == null or not p.alive:
		return "dead"
	if not p.is_conscious():
		return "out"
	return band_for_loss(p.blood_loss(), data.get("bands", BANDS))


static func band_for_loss(loss: float, bands: Dictionary = BANDS) -> String:
	var best := ""
	var best_at := INF
	for k: String in bands:
		var at := float(bands[k])
		if loss < at and at < best_at:
			best = k
			best_at = at
	return best if best != "" else "fading"


## The beat's next line for this band (`lines.<beat>.<band>`, else `lines.<beat>.any`); "" if none.
## A list is said in turn and its last line kept; a string is the line.
## A line's text -> the beat it's of (`speak`: the line's key and its `needs`).
var _beat_of := {}


func line(beat: String, band := "any") -> String:
	var all: Dictionary = data.get("lines", {})
	var by: Variant = all.get(beat, {})
	var l: Variant = (by as Dictionary).get(band, (by as Dictionary).get("any", "")) if by is Dictionary else by
	if l is Array:
		var arr := l as Array
		if arr.is_empty():
			return ""
		var k := "%s.%s" % [beat, band]
		var i := mini(int(_said.get(k, 0)), arr.size() - 1)
		_said[k] = i + 1
		_beat_of[String(arr[i])] = beat
		return String(arr[i])
	if String(l) != "":
		_beat_of[String(l)] = beat
	return String(l)


# --- Said again on a stall (the direction pass, #1874; Stalls) ---------------------------------------

## `again_s.<beat>` in the data is the beat's stall (seconds, times `again_pace`), `lines.<beat>_again`
## its line (by band, as `line`). `agains` (Stalls) holds what's been said.
const AGAIN_DEFAULT_S := 20.0
var again_pace := 1.0
var agains := Stalls.new()


## The beat's again-line, the tick its stall's passed with `waiting` still holding; else "".
func again(beat: String, waiting: bool, band := "any") -> String:
	var after := float((data.get("again_s", {}) as Dictionary).get(beat, AGAIN_DEFAULT_S)) * again_pace
	if not agains.due(beat, waiting, t, after):
		return ""
	_note("again: " + beat)
	return line(beat + "_again", band)


## As `again`, and `man` says it.
func say_again(beat: String, waiting: bool, man: Node, band := "any") -> String:
	var text := again(beat, waiting, band)
	if text != "" and text != "...":
		speak(man, text)
		_note("said again: " + text)
	return text


## The beat's closed (done before its stall): never said again.
func again_done(beat: String) -> void:
	agains.close(beat)


## A man says it (his mouth, FaceSpeech; the subtitle, PlayerWounds; DeedWatch hears it). `to`: the man it's
## said to, for a beat's `to` need (#2080: Joe's "Look at me" to Kett, the doctor's "ma'am" to the widow, Cody's
## "Earl" over Earl). True if it was said.
func speak(man: Node, text: String, to: Node = null) -> bool:
	if text != "" and man != null and is_instance_valid(man):
		# The scene's own line (Speech: the director's top; `pin`: kept on screen over barks, #1953), with
		# what its beat needs (the moment's data, `needs.<beat>`).
		var beat := String(_beat_of.get(text, ""))
		var o := {"tier": Speech.Tier.SCENE, "pin": true, "key": "moment.%s.%s" % [moment_name, beat] if beat != "" else "moment.%s" % moment_name}
		var needs: Variant = (data.get("needs", {}) as Dictionary).get(beat) if beat != "" else null
		if needs is Dictionary:
			o["needs"] = needs
		if to != null and is_instance_valid(to):
			o["to"] = to
		Speech.tell([man], scene_knows())  # (#2078: he's in it, so he knows it: a held cast's man too)
		return Speech.say(man, text, o)
	return false


## A line on screen for the player (what a key does here): up at least as long as it takes to read
## (FaceSpeech.read_seconds) and pinned, never pushed off by people's talk (#1953: the hideout's
## "barred himself in the shack" was up under 2 s, under the gang's barks).
func prompt(text: String, seconds := 2.0, hold := false) -> void:
	var p := player()
	if p and p.wounds and text != "":
		p.wounds.say(text, maxf(seconds, FaceSpeech.read_seconds(text)), hold, true)


## A prompt whose words follow the world (#2083, the #2065 playtest: the door's, the picket line's and "Joe's down"
## distances said once and left up stale): said as `prompt`, under `key`; its older words, if still up, taken down.
func prompt_live(key: String, text: String, seconds := 2.0) -> void:
	var p := player()
	if p == null or p.wounds == null or text == "":
		return
	if _live_lines.has(key):
		p.wounds.retext(String(_live_lines[key]), "")
	_live_lines[key] = text
	prompt(text, seconds)


## The live prompt `key`'s new words put in its place while it's up ("" takes it down). False once it's gone.
func live_line(key: String, text: String) -> bool:
	var p := player()
	if not _live_lines.has(key) or p == null or p.wounds == null:
		return false
	if not p.wounds.retext(String(_live_lines[key]), text):
		_live_lines.erase(key)
		return false
	if text == "":
		_live_lines.erase(key)
	else:
		_live_lines[key] = text
	return true


## The live prompt `key`'s words up now ("" with none).
func live_text(key: String) -> String:
	return String(_live_lines.get(key, ""))


var _live_lines := {}


## A typed card: the screen goes black with a line for `seconds` (a stand-in for what isn't built:
## a ride, a wait, a time later), and at least as long as it takes to read (#1845:
## FaceSpeech.read_seconds). `wait`: once read, it stays till a key goes on (CARD_HINT shows then).
func card(text: String, seconds := 4.0, wait := false) -> void:
	if _card_layer == null:
		_card_layer = CanvasLayer.new()
		_card_layer.layer = 90
		add_child(_card_layer)
		var black := ColorRect.new()
		black.color = Color(0.03, 0.025, 0.02, 0.96)
		black.set_anchors_preset(Control.PRESET_FULL_RECT)
		black.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_card_layer.add_child(black)
		_card_label = Label.new()
		_card_label.set_anchors_preset(Control.PRESET_FULL_RECT)
		_card_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_card_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_card_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_card_label.add_theme_color_override(&"font_color", Color(0.93, 0.88, 0.78))
		_card_label.add_theme_font_size_override(&"font_size", 26)
		black.add_child(_card_label)
		_card_hint = Label.new()
		_card_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_card_hint.position.y -= 80.0
		_card_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_card_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_card_hint.add_theme_color_override(&"font_color", Color(0.75, 0.7, 0.6))
		_card_hint.add_theme_font_size_override(&"font_size", 18)
		_card_hint.text = CARD_HINT
		black.add_child(_card_hint)
	_card_label.text = text
	_card_layer.visible = true
	_card_left = maxf(seconds, FaceSpeech.read_seconds(text) * read_pace)
	_card_wait = wait
	_card_up_s = 0.0
	_card_hint.visible = false
	card_keyed = false
	_note("card: " + text)
	# Logged as the screen's lines are (the bridge's `events`): #979's blind playtest, drawn at a frame
	# a second, never saw a ride's card and read each join as a jump.
	var p := player()
	if p and p.wounds:
		p.wounds.shown.emit(text)


func card_up() -> bool:
	return _card_layer != null and _card_layer.visible


## Why you can't ride off ("Ride there", #1120: RideThere asks every running act): "" lets you go
## (the data's `"ride": "ok"`); else the data's `ride_no`, or a line that this isn't done with.
## (An act's `ride` may be its own card's numbers, a dictionary: #1530's playtest, `String(...)` of it
## threw at the camp each time the list was asked.)
func ride_refusal() -> String:
	var ok: Variant = data.get("ride", "")
	if (ok is String or ok is StringName) and String(ok) == "ok":
		return ""
	var no: Variant = data.get("ride_no", "")
	return String(no) if (no is String or no is StringName) and String(no) != "" else "Not now: there's something here to see through."


## The card's own clock (call each tick): read, it goes, or waits for a key (`wait`).
func card_step(delta: float) -> void:
	if not card_up():
		return
	_card_up_s += delta
	if _card_left > 0.0:
		_card_left -= delta
		if _card_left > 0.0:
			return
		_card_left = 0.0
		if not _card_wait:
			_card_layer.visible = false
			return
		_card_hint.visible = true
		_card_waited = 0.0
	_card_waited += delta
	if _card_waited > CARD_WAIT_MAX_S * (read_pace if read_pace > 0.0 else 1.0):
		_card_layer.visible = false
		_note("card: nobody went on (%.0f s)" % _card_waited)


var _card_waited := 0.0


## A key on a waiting card (`wait`): it goes on (read or not, once it's been up CARD_KEY_AFTER_S),
## and the key's spent on it. Which key it was is the act's to read (`Input`): nothing here restarts
## anything. A card that doesn't wait is only timed (a walk's W doesn't put it away).
## (#1869: the game's world is drawn in the GameViewport, a bare SubViewport that gets no input events,
## so an act there never had its `_input`: the window's own input is read too, as the critic's run
## found, the card staying up through Space, Enter, E and W.)
func _enter_tree() -> void:
	var w := get_tree().root
	if not w.window_input.is_connected(_on_window_input):
		w.window_input.connect(_on_window_input)
	if not Events.person_died.is_connected(_on_scene_death):
		Events.person_died.connect(_on_scene_death)


func _exit_tree() -> void:
	release_cast()  # (a reset, a test's free: nobody stays a dead scene's)
	if Events.person_died.is_connected(_on_scene_death):
		Events.person_died.disconnect(_on_scene_death)
	var w := get_tree().root
	if w.window_input.is_connected(_on_window_input):
		w.window_input.disconnect(_on_window_input)


func _on_window_input(event: InputEvent) -> void:
	_card_key(event)


func _input(event: InputEvent) -> void:
	_card_key(event)


func _card_key(event: InputEvent) -> void:
	if not card_up() or not _card_wait or _card_up_s < CARD_KEY_AFTER_S * minf(read_pace, 1.0):
		return
	var key := (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo) \
			or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) \
			or (event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed)
	if not key:
		return
	_card_layer.visible = false
	_card_left = 0.0
	card_keyed = true
	_note("card: put away by a key")
	if is_inside_tree():
		get_viewport().set_input_as_handled()


## Set a story fact, stamped with the clock's day and hour.
func fact(key: String, value: Variant) -> void:
	var c := clock()
	StoryState.set_fact(key, value, c.day if c else 1, c.time_of_day if c else -1.0)
	_note("fact %s = %s" % [key, str(value)])


## What happened when (game seconds since it started), for the bridge and the runs.
var timeline: Array = []


func _note(what: String) -> void:
	timeline.append([snappedf(t, 0.01), what])
