class_name PlayerWounds
extends Node
## The player's own hidden anatomy and physiology: bullets that reach the player's capsule are
## traced through a standing (or crouched) body, and the wounds act on you: red flash and a kick
## when hit, the edges greying with blood loss, no running with a holed lung, down on the ground
## with a broken leg, the gun gone from a broken arm, blackout. Hold B (D-pad down) to press on your
## wounds; keep holding and you cinch a belt round a bleeding limb. Knocked out (or killed), you
## come round hours later, patched up but still hurt, beside the doctor's cot (the store's floor
## where there's no doctor's).
## Sits under the Player; registers itself as the thing bullets hit (meta "human_body").

signal knocked_out
## A line put on the screen (`say`): the dev bridge's `events` logs it.
signal shown(text: String)

const OVERLAY_SHADER := preload("res://src/player/wound_overlay.gdshader")
const GRIT_SHADER := preload("res://src/player/blast_grit.gdshader")
## The whine of ringing ears (SynthSounds' `ringing`), Hz.
const RING_HZ := 3800.0
## What's between a blast and you is asked from this far over the charge (m).
const SHIELD_FROM := 0.3
const CLOTHES_RESISTANCE := 3.0
const TEND_TOURNIQUET_SECONDS := 4.0
## Out cold, you come round this many game hours later, with this share of your blood still
## missing and your wounds' pain eased to this share of disabling.
const OUT_HOURS := 6
## A faint (the pain or your breath took you under, not a blow, the blood or death) is this long (#2113, the #2094
## playtest: "6 hours on" after a few seconds' faint).
const FAINT_HOURS := 2
## The line as you go under (#2011).
const BLACKED_OUT := "You black out."
## Why you went under, said before BLACKED_OUT (#2057, the #2051 playtest: "You black out." 28 s after the last ball,
## blood at 99%: the pain had come on as the fight's blood cooled, and nothing said so). Keys: `blackout_cause`.
const BLACKOUT_WHY := {"head": "The blow to your head.", "breath": "You can't get your breath.",
		"blood": "You've lost too much blood.", "pain": "The pain's too much."}
## Said once as the pain nears fainting (this share of `pain_faint`), awake: the black-out's coming.
const PAIN_NEAR := 0.85
## The pain's warning (#2113, the #2094 playtest: "as your blood cools" 2.5 s after a ball with 7% of the blood lost: the
## cause was shock, not blood): the pain alone, and "as your blood cools" only once you've lost a good deal
## (`PAIN_NEAR_BLOOD`, of the blood).
const PAIN_NEAR_LINE := "The pain's coming on hard. You're near fainting."
const PAIN_NEAR_BLOOD_LINE := "The pain's coming on hard as your blood cools. You're near fainting."
const PAIN_NEAR_BLOOD := 0.15


func pain_near_line() -> String:
	return PAIN_NEAR_BLOOD_LINE if physiology.blood_loss() >= PAIN_NEAR_BLOOD else PAIN_NEAR_LINE


## After you come round, this long (s) a key's complaint about the gun isn't said (#2011: "Your gun's put away."
## three times under the doctor's lines, read as said while you were out).
const WOKE_QUIET_S := 10.0
## Cartridges left on the belt that are said (#2011: nothing till the dry click, mid-fight).
const LOW_BELT := 6
## The rounds left in the gun that are said as you fire down to them.
const LOW_LOADED := 1
const WAKE_BLOOD_LOSS := 0.2
const WAKE_PAIN := 0.6
## Your mending (#1125, Sean on #1093: the player's wounds don't last; fully recovered within a day,
## nothing permanent): game hours from the doctor's (or from your bleeding stopping) to as you were.
## Half way the bones, nerves and muscles have mended (`Physiology.mend`); at the end, everything.
const RECOVER_HOURS := 24.0
## Game hours into your mending (-1: not mending).
var recovering := -1.0
var _mend_from := {}
var _mended := false
var _clock_was := -1.0
## Why your wounds slow you ("" if they don't): told once when it starts or changes (#1125: hurt, and
## carrying a man, you went 3-6 m in 30 s with no word why).
var slow_why := ""
var _slow_told := ""

var physiology: Physiology
var anatomy: Anatomy
var player: Player
## {segments: [...], lodged, hits: [{id, effect}]}
var wounds: Array[Dictionary] = []
var tending := 0.0
var out_cold := 0.0
## The last thing that hurt you, in words (#1095: out cold at the hideout with nothing saying what
## hit you): {kind (&"ball", &"cut", &"blow", &"fall", &"blast"), words, by (who fired it, if known)}.
var last_hurt := {}
## What put you under, as `blackout_cause` read it as you went ("" awake).
var down_cause := ""
## The words of every hit line said since the doctor last saw you (#2057: his card names only what these named).
var hit_said: PackedStringArray = []
var _pain_near_told := false
## Put down by fists (TryBrawl, #2231): how you come round instead of at the doctor's, taken once: {at (Vector3, INF:
## where you lie), where ("on the floor where you fell"), hours, hours_words ("half an hour"), lines [..., what it cost]}.
## Killed, or carrying a wound the doctor hasn't seen, you're still taken to him, with its `lines` on his card.
var floor_wake := {}
## Down (or dead), you stay down: no coming round (the gunfight lab, once its played fight is over,
## so its record, `read all` and what happens next agree: #595's "dead, then up again").
var stays_down := false
## Why the gun in your hand can't be used, as last told (so it's said once, and again only when tried).
var _gun_why := ""
var _gun_told := -INF
var _woke_t := -INF
var _belt_seen := {}

var _rng := RandomNumberGenerator.new()
var _flash := 0.0
var _throb_t := 0.0  ## the pain throb's clock: game time, so a fixed screenshot view throbs alike every run
var _drip_ml := 0.0
var _overlay: ColorRect
var _message: Label
var _message_time := 0.0
## Talk overheard (#1293, Events.overheard): its own line above the message, dimmer the fainter it's
## heard; a clearer exchange isn't written over by a fainter one while it shows.
var _heard: Label
var _heard_time := 0.0
## The key's hint (what E does here): its own line at the screen's foot, under what's said (#1985).
var _hint: Label
var _hint_time := 0.0
var _heard_clarity := 0.0
var _heard_ex := ""
## Seconds it's been up, and the least it's to be (`floor_s`) before another talk takes its place.
var _heard_up := 0.0
var _heard_floor := 0.0
## The last overheard subtitle: [who, the words as shown, clarity] (the tests, the bridge).
var last_heard: Array = []
## The overheard line's foot (px from the screen's), and a spoken row's height: `_place_heard`.
const HEARD_BOTTOM := -64.0
const HEARD_ROW := 24.0
var _held := 0.0
var _day_cycle: Node
## What a blast does to you that isn't a wound (#596 step 2; BlastTuning's "On you"), each by the
## pressure at your ear: the world dulled, ringing ears, the view shaken, grit in your eyes.
## Seconds of ringing ears left, of `_ring_len` when it began, its whine `_ring_top` loud (linear).
var ringing := 0.0
var _ring_len := 0.0
var _ring_top := 0.0
## What you hear through now (Hz: the ears' low-pass), and the dulling's way: from what you heard
## through when it hit, down to its deepest, for `_muffle_len` s after it settles in.
var muffle_hz := 20000.0
var _muffle_from := 20000.0
var _muffle_deep := 20000.0
var _muffle_len := 0.0
var _muffle_t := INF
## The whine's clock: from when its blast reached you (it comes in as your ears give).
var _ring_t := INF
## Burst eardrums' muffle as it's come in (it comes in as your ears give, after the blast).
var _deaf := 0.0
## How far the view is shaken now (degrees), and the shake's way: its top, its length, its clock
## (less than 0 while the blast is still on its way), the kick away from it (pitch, yaw: degrees),
## its wobble's phases, and the turn it gives the camera now (degrees: pitch, yaw, roll; the gun in
## your hands puts it on with its kick, WeaponViewmodel._animate_camera).
var view_shake := Vector3.ZERO
var shake := 0.0
var _shake_top := 0.0
var _shake_len := 0.0
var _shake_t := INF
var _jolt := Vector2.ZERO
var _shake_phase := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
## Grit on your eyes: how much is left (0-1), how much it threw (0-1), its dust wash, the seconds it
## takes to clear and to arrive.
var grit := 0.0
var _grit_top := 0.0
var _dust := 0.0
var _grit_len := 1.0
var _grit_wait := 0.0
var _grit_rect: ColorRect
var _ear_filter: AudioEffectLowPassFilter
var _ring: AudioStreamPlayer
## Since the last blast reached you (s; less than 0 while it's on its way): your ears hold, then
## give (BlastTuning.ear_hold_s). The dulling and the whine keep clocks of their own (a weaker
## blast on top of them doesn't start them again).
var _since_blast := INF


func _ready() -> void:
	player = get_parent() as Player
	player.set_meta(&"human_body", self)
	_rng.seed = 1882
	Events.deed.connect(_on_deed)
	Events.hours_passed.connect(_on_hours_passed)
	anatomy = Anatomy.shared()
	physiology = Physiology.new(null, anatomy)
	physiology.roll_rng.seed = hash(["physiology", "player"])
	var layer := CanvasLayer.new()
	layer.name = "WoundOverlay"
	layer.layer = 4
	add_child(layer)
	_overlay = ColorRect.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = OVERLAY_SHADER
	_overlay.material = mat
	layer.add_child(_overlay)
	_grit_rect = ColorRect.new()
	_grit_rect.name = "BlastGrit"
	_grit_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_grit_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grit_mat := ShaderMaterial.new()
	grit_mat.shader = GRIT_SHADER
	_grit_rect.material = grit_mat
	_grit_rect.visible = false
	layer.add_child(_grit_rect)
	layer.move_child(_grit_rect, 0)  # under the wounds' red and the black
	# Across the middle 80% of the screen at the bottom, wrapped (a long line, the doctor's in No
	# Justice, ran off both edges, #859's playtest), growing upward from where one line sits.
	_message = Label.new()
	_message.anchor_left = 0.1
	_message.anchor_right = 0.9
	_message.anchor_top = 1.0
	_message.anchor_bottom = 1.0
	_message.offset_top = -60.0
	_message.offset_bottom = -36.0
	_message.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_message.add_theme_color_override(&"font_color", Color(0.95, 0.9, 0.8))
	_message.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_message.add_theme_constant_override(&"outline_size", 4)
	layer.add_child(_message)
	_heard = Label.new()
	_heard.anchor_left = 0.1
	_heard.anchor_right = 0.9
	_heard.anchor_top = 1.0
	_heard.anchor_bottom = 1.0
	_heard.offset_top = HEARD_BOTTOM - 48.0
	_heard.offset_bottom = HEARD_BOTTOM
	_heard.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_heard.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_heard.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heard.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_heard.add_theme_color_override(&"font_color", Color(0.86, 0.84, 0.78))
	_heard.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_heard.add_theme_constant_override(&"outline_size", 4)
	layer.add_child(_heard)
	# The key's hint at the very foot, under the lines (#1985: prompts were hidden while anyone talked).
	_hint = Label.new()
	_hint.name = "KeyHint"
	_hint.anchor_left = 0.1
	_hint.anchor_right = 0.9
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_top = -32.0
	_hint.offset_bottom = -8.0
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_color_override(&"font_color", Color(1.0, 0.86, 0.55))
	_hint.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_hint.add_theme_constant_override(&"outline_size", 4)
	layer.add_child(_hint)
	Events.spoke.connect(_on_spoke)
	Events.overheard.connect(_on_overheard)
	Events.scorched.connect(_on_scorched)


func _on_scorched(who: Node, amount: float) -> void:
	if who != player:
		return
	physiology.burn(amount)
	_flash = maxf(_flash, 0.5)
	if _message_time <= 0.0:
		say("You're burning!", 1.5)


## Subtitles for anyone talking within earshot.
## The next line said is a scene's own (Act.speak sets it round its emit): pinned as its prompts are.
var pin_next_talk := false


func _on_spoke(speaker: Node, text: String) -> void:
	if _held > 0.0 or not physiology.is_conscious():
		return  # what you're being told matters more than what's said round you
	# (A man giving up is heard further: #1953's second playtest lost two surrenders from 50 m.)
	# Where he is, his body (#2007: Kett carried into town, his root still back at the hideout where he fell, 2 km
	# off: his lines in town were never shown).
	var at := FolkDayBook._body_at(speaker as HumanBody) if speaker is HumanBody else (speaker as Node3D).global_position if speaker is Node3D else Vector3.INF
	if at != Vector3.INF and at.distance_to(player.global_position) < (70.0 if _gives_up(speaker) else 45.0):
		if Speech.passing and not _gives_up(speaker) and not _reads(speaker, at):
			return
		var who := _name_of(speaker) if speaker is HumanBody else "Someone"
		# Up as long as he takes to say it (his mouth, FaceSpeech), and a moment more. A man giving up is
		# kept up over the fight's barks (#1953: "I quit! Don't shoot!" went under three shouts and he
		# was shot after it).
		_talk_keep_s = Speech.passing_keep_s if Speech.passing else INF
		var line := "%s: \"%s\"" % [who, text]
		if Speech.passing and Speech.passing_key != "":
			_to_hear[line] = [speaker, Speech.passing_key]
		_show(line, FaceSpeech.read_seconds(text), false, pin_next_talk or _gives_up(speaker), true)  # (#1845)
		_talk_keep_s = INF
		_hear_shown()


## Lines said to be heard once they're on the screen: the row's text -> [who, the line's key] (#2248).
var _to_hear := {}


## What's come up on the screen has been heard (Events.heard); what waited and was dropped never was.
func _hear_shown() -> void:
	for line: String in _to_hear.keys():
		var up := func(l: Array) -> bool: return String(l[0]) == line
		if _lines.any(up):
			var h: Array = _to_hear[line]
			_to_hear.erase(line)
			if is_instance_valid(h[0]):
				Events.heard.emit(h[0], h[1])
		elif not _waiting.any(up):
			_to_hear.erase(line)


## How far the town's talk is read, and its shouts (m); what a wall between leaves of it (#2230: the card table's
## talk was printed on the screen at the jail and the hotel, 25 to 45 m off and indoors).
const TALK_M := 16.0
const SHOUT_M := 45.0
const WALL_SHARE := 0.35
## Talk that isn't yours (nobody said it to you, and he's not at your elbow, `NEAR_M`) is shown only with fewer rows
## than this up, and waits for none: three to five lines at once were up for under a second each (#2230).
const TALK_ROWS := 2
const NEAR_M := 2.2


## Is the line in the air (Speech's) one to print: heard from here, and yours or with room for it? A scene's always.
func _reads(speaker: Node, at: Vector3) -> bool:
	var tier := Speech.passing_tier
	if tier == Speech.Tier.SCENE:
		return true
	var ear := player.camera.global_position if player.camera != null else player.global_position + Vector3.UP * 1.6
	var d := at.distance_to(player.global_position)
	var far := SHOUT_M if tier == Speech.Tier.VIOLENCE else TALK_M
	if d > far * WALL_SHARE:
		if d > far:
			return false
		# (The ray only on the physics frame, where the folk's lines go out; else as if nothing's between.)
		if Engine.is_in_physics_frame() and Overheard.walled(player, ear, at + Vector3.UP * 1.6):
			return false
	if tier >= Speech.Tier.PLAYER or d <= NEAR_M or Speech.passing_to == player \
			or Speech.passing_key.begins_with("card.") and player.seat != null and player.seat.seated() \
			or TownReplies.stands_on(Speech.passing_key):  # (what you could use isn't lost among the room's chat, #2248)
		return true
	return _lines.size() + _waiting.size() + (1 if _heard_time > 0.0 else 0) < TALK_ROWS


## He's given himself up and isn't taken yet (his words then matter more than the fight's).
static func _gives_up(speaker: Node) -> bool:
	var b := speaker.get_node_or_null(^"Brain") as OutlawBrain if speaker is HumanBody else null
	return b != null and b.mood == OutlawBrain.Mood.SURRENDERED and b.arrested_by == null


## The overheard line sits above the spoken ones, however many rows those take (#2206: its place was fixed
## where their second row comes, and with three people talking at once on a payday night the two were
## printed one over the other).
func _place_heard() -> void:
	var rows := maxf(_message.size.y - HEARD_ROW, 0.0) if _message.text != "" else 0.0
	_heard.offset_bottom = HEARD_BOTTOM - rows
	_heard.offset_top = HEARD_BOTTOM - 48.0 - rows


## Two men talking near you (Overheard): the words as clearly as you hear them (`info.clarity`: whole
## close by, words dropping out further off or through a wall, nothing under `min_clarity`).
func _on_overheard(speaker: Node, text: String, info: Dictionary) -> void:
	var c := float(info.get("clarity", 0.0))
	if c < float(Overheard.DIALS.min_clarity):
		return
	var ex := String(info.get("exchange", ""))
	var use := TownReplies.stands_on(String(info.get("line", "")))  # (what you could use isn't lost among the room's chat, #2248)
	if _heard_time > 0.0 and ex != _heard_ex and (c < _heard_clarity or _heard_up < _heard_floor) and not use:
		return  # the nearer talk stays up, and any till it could be read (#2230)
	if _heard_time <= 0.0 and _lines.size() >= TALK_ROWS and not use:
		return  # (the screen's full of talk: heard, not printed)
	var full := float(Overheard.DIALS.full_at)
	var shown := Overheard.garbled(text, c, full, hash(text))
	if shown.replace("…", "").strip_edges() == "":
		return  # (not a word of it made out: a murmur, and nothing to read, #2230)
	var who := _name_of(speaker) if speaker is HumanBody and c >= 0.5 else "Someone"
	_heard.text = "%s: \"%s\"" % [who, shown]
	_heard.modulate.a = lerpf(0.4, 0.92, clampf(c / full, 0.0, 1.0))
	_heard_time = FaceSpeech.subtitle_seconds(text)
	_heard_clarity = c
	_heard_ex = ex
	_heard_up = 0.0
	_heard_floor = floor_s(shown)
	last_heard = [String(speaker.get("person_id")) if speaker.get("person_id") != null else "", shown, c]
	if c >= full and String(info.get("line", "")) != "":
		Events.heard.emit(speaker, String(info.line))


## Show a line; `hold` keeps people's talk off the screen while it shows; `pin` (a story's prompt,
## Act.prompt) keeps it up its whole time, never pushed off by talk (#1953: "The red shirt's barred
## himself in the shack" was gone under the gang's barks in under 2 s).
func say(text: String, seconds := 3.0, hold := false, pin := false) -> void:
	_show(text, seconds, hold, pin)
	shown.emit(text)


## Harlan's own words (a shout, the quick word) asked of the director as the player's tier (#2089): the
## director counts them and keeps his voice (`Speech.say` `silent`: nothing goes out as `spoke`, his screen is this one);
## shown only if said. True if it was.
func own_say(text: String, seconds: float, key: String) -> bool:
	if player != null and not Speech.say(player, text, {"tier": Speech.Tier.PLAYER, "key": key, "silent": true}):
		return false
	say(text, seconds)
	return true


## A key's hint (what E does here, again and again): its own line at the screen's foot, under what's
## up, never over or in place of what's being said or told (#1845: "E: take him up" wrote over the
## sheriff's "Christ! That's it. Keep on it."), and never kept off by it either (#1873, #1985: a scene's
## talk kept the screen full, and the hint never came; Cues: prompts and speech both readable).
## Said once a showing (#1975: the door's hint, renewed each tick, went to `shown` and the bridge's
## `events` ~100 times in 2 s): while it's still up it's only kept up.
func hint(text: String, seconds := 1.5) -> bool:
	# A line up already says it (#2000: "Kett's bound. He can't walk; E: take him up." over "E: take him up": two
	# E prompts at once): the line's enough.
	for l: Array in _lines:
		if String(l[0]).contains(text):
			return true
	if _hint_time > 0.0 and _hint.text == text:
		_hint_time = maxf(_hint_time, seconds)
		return true
	_hint.text = text
	_hint_time = maxf(seconds, MIN_LINE_S)
	shown.emit(text)
	return true


## The key's hint up now ("" : none).
func hint_up() -> String:
	return _hint.text if _hint_time > 0.0 else ""


## Seconds a line's still up for (and whether people's talk is kept off it: `held_s`).
func line_left_s() -> float:
	return _message_time


func held_s() -> float:
	return _held


## A new line goes under any still up, each kept for its own time (#1845: a line said, then a prompt the
## same tick, and the first was gone before it could be read); at most MAX_LINES. Each is up at least
## `floor_s` (#1873: "Closer: kneel by his wound" flashed for 0.35 s and 1.25 s, pushed off by newer
## lines). When the screen's full a line already read (and not pinned) makes room; a pinned line (a
## story's prompt, a man giving up: #1953) may push talk off; otherwise the new line waits for room,
## and talk with only pinned lines up isn't shown (#1953).
func _show(text: String, seconds: float, hold := false, pin := false, talk := false) -> void:
	seconds = maxf(seconds, floor_s(text))
	if hold:
		_held = maxf(_held, seconds)  # (a later unheld line doesn't end it)
	for l: Array in _lines:
		if String(l[0]) == text:
			l[1] = maxf(float(l[1]), seconds)  # (said again: kept up, not put back at the bottom)
			l[4] = bool(l[4]) or pin
			return
	_waiting = _waiting.filter(func(w: Array) -> bool: return String(w[0]) != text)
	if _lines.size() >= MAX_LINES:
		var room := _room_for(pin)
		if room < 0:
			if pin or not _lines.all(func(l: Array) -> bool: return bool(l[4])):
				_waiting.append([text, seconds, pin, talk, Speech.now(), _talk_keep_s])
			return
		_lines.remove_at(room)
	_lines.append([text, seconds, 0.0, floor_s(text), pin])
	_draw_lines()


## Which line up makes room for a new one (-1: none yet): one up its least time and not pinned, then
## for a pinned line any not pinned, then one pinned and up its least time. Pressed for room a line
## goes once it's been up MIN_LINE_S; its longer floor (more words) is kept only while there's room
## (#1873: a scene's run of pinned lines each held its slot its whole floor, and the screen fell 10 s
## behind the scene).
func _room_for(pin: bool) -> int:
	for i in _lines.size():
		if not bool(_lines[i][4]) and float(_lines[i][2]) >= MIN_LINE_S:
			return i
	if pin:
		for i in _lines.size():
			if not bool(_lines[i][4]):
				return i
		for i in _lines.size():
			if float(_lines[i][2]) >= MIN_LINE_S:
				return i
	return -1


## The least time a line is up (s): MIN_LINE_S, and longer for more words (a slow reader's pace from
## a standing start).
static func floor_s(text: String) -> float:
	return maxf(MIN_LINE_S, 1.0 + 0.3 * float(text.split(" ", false).size()))


## A line up (or waiting) that has `part` in it taken down: what it told you is done (#2000: "Kett's bound. He
## can't walk; E: take him up." still up with "E: put him down" once you had him: two E prompts at once).
func unsay(part: String) -> void:
	var n := _lines.size()
	_lines = _lines.filter(func(l: Array) -> bool: return not String(l[0]).contains(part))
	_waiting = _waiting.filter(func(w: Array) -> bool: return not String(w[0]).contains(part))
	if _lines.size() != n:
		_draw_lines()


## A line up (or waiting) that reads `old` given the words `text` in its place, keeping its time and slot (#2083, the
## #2065 playtest: "The door's ahead of you, 20 m off" still up after you'd walked 16 m; "Joe's down, 10 m" with you
## 0.6 m from him): "" takes it down. True if it was there (with `old` == `text`: if it's still up).
func retext(old: String, text: String) -> bool:
	for list: Array in [_lines, _waiting]:
		for i in list.size():
			if String(list[i][0]) != old:
				continue
			if old == text:
				return true
			if text == "" or (list == _lines and _lines.any(func(l: Array) -> bool: return String(l[0]) == text)):
				list.remove_at(i)
			else:
				list[i][0] = text
				if list == _lines:
					list[i][3] = floor_s(text)
			if list == _lines:
				_draw_lines()
			return true
	return false


## Every line off the screen, and none waiting (the tests' clean screen).
func clear_lines() -> void:
	_lines.clear()
	_waiting.clear()
	_hint_time = 0.0
	_hint.text = ""
	_draw_lines()


## Lines pinned up now (story prompts, a man giving up).
func pinned_lines() -> PackedStringArray:
	var out: PackedStringArray = []
	for l: Array in _lines:
		if bool(l[4]):
			out.append(String(l[0]))
	return out


## The lines up now, oldest first: [text, seconds left, seconds up, its floor, pinned].
var _lines: Array = []
## Lines waiting for room: [text, seconds, pinned, talk (dropped once its time's run out waiting, or the director's
## `keep_s` for its tier: a line past its moment), said at (Speech.now()), keep_s].
var _waiting: Array = []
var _talk_keep_s := INF
const MAX_LINES := 3
const MIN_LINE_S := 1.5


func _draw_lines() -> void:
	var texts: PackedStringArray = []
	_message_time = 0.0
	for l: Array in _lines:
		texts.append(String(l[0]))
		_message_time = maxf(_message_time, float(l[1]))
	for w: Array in _waiting:
		_message_time = maxf(_message_time, float(w[1]))
	_message.text = "\n".join(texts)


## Each line's own time down; gone lines off the screen, and the waiting in their room.
func _lines_step(delta: float) -> void:
	if _lines.is_empty() and _waiting.is_empty():
		if _message_time > 0.0:
			_message_time -= delta
			if _message_time <= 0.0:
				_message.text = ""
		return
	var n := _lines.size()
	for l: Array in _lines:
		l[1] = float(l[1]) - delta
		l[2] = float(l[2]) + delta
	_lines = _lines.filter(func(l: Array) -> bool: return float(l[1]) > 0.0)
	# Talk that waited out its own time is gone unshown, a scene's pinned talk too (the voice was heard;
	# shown late it holds the screen past the scene, #1873); a prompt waits.
	for w: Array in _waiting:
		if bool(w[3]):
			w[1] = float(w[1]) - delta
	var now := Speech.now()
	_waiting = _waiting.filter(func(w: Array) -> bool: return not bool(w[3]) or (float(w[1]) > 0.0 and now - float(w[4]) <= float(w[5])))
	var changed := _lines.size() != n
	while not _waiting.is_empty():
		if _lines.size() >= MAX_LINES:
			var room := _room_for(bool(_waiting[0][2]))
			if room < 0:
				break
			_lines.remove_at(room)
		var w: Array = _waiting.pop_front()
		_lines.append([w[0], maxf(float(w[1]), floor_s(String(w[0]))), 0.0, floor_s(String(w[0])), w[2]])
		changed = true
	if changed:
		_draw_lines()
	else:
		_message_time = maxf(_message_time - delta, 0.0)
	if not _to_hear.is_empty():
		_hear_shown()


## Ballistics reached the player's capsule. Traces the rest of the path through the body inside.
func take_bullet(_collider: Node3D, pos: Vector3, dir: Vector3, energy: float, bullet_radius: float, _mass := 0.0165, _travelled := 99.0, _blast := -1.0, _projectile := &"") -> Dictionary:
	var xf := player.global_transform
	var inv := xf.affine_inverse()
	# Crouched, the body is squashed into the shorter capsule: stretch back to standing.
	var squash := player.height_share()
	var o := inv * pos
	var d := inv.basis * dir
	o.y /= squash
	d.y /= squash
	d = d.normalized()
	o -= d * 0.6
	var res := anatomy.trace_through(o, d, maxf(energy - CLOTHES_RESISTANCE, 0.0), bullet_radius, _rng, _projectile == &"")
	if res.get("spent", false):
		return {"segment": &"", "exit": null, "energy_out": 0.0, "spent": true}  # it can't break the skin: a bruise
	if res.traces.is_empty():
		return {"segment": &"", "exit": null, "energy_out": energy}
	var hits: Array = []
	var segs: Array = []
	var new_bleeds: Array = []
	for tr: Dictionary in res.traces:
		new_bleeds.append_array(physiology.apply_trace(tr))
		segs.append(tr.segment)
		for h: Dictionary in tr.hits:
			hits.append({"id": h.id, "effect": h.effect})
	wounds.append({"segments": segs, "lodged": res.exit == null, "hits": hits})
	_flash = 1.0
	player.add_look(Vector2(_rng.randf_range(-4.0, 4.0), _rng.randf_range(-2.0, 5.0)))
	var words := hit_words(res.traces, new_bleeds)
	last_hurt = {"kind": &"ball", "words": words, "by": null, "t": _throb_t}
	var exit_world: Variant = null
	if res.exit != null:
		var e: Vector3 = res.exit
		e.y *= squash
		exit_world = xf * e
	var first: Dictionary = res.traces[0]
	var entry_local: Vector3 = first.entry
	entry_local.y *= squash
	var info := {"person": player, "person_id": &"player", "segment": first.segment, "hits": hits,
			"position": xf * entry_local, "direction": dir, "exit": exit_world, "lodged": res.exit == null}
	Events.body_hit.emit(info)
	_say_hit(words)
	return {"segment": first.segment, "exit": exit_world, "energy_out": res.energy_out, "hits": hits}


## A ball's line (#2011, the No Justice playtest: "Hit in the pelvis" up 1.5 s, pushed off by Joe's shout, and two
## hits in one moment two lines one over the other): pinned (talk waits), up `HIT_S`, and a second ball within
## `HIT_JOIN_S` joins the first's line ("Again: ...") instead of stacking another.
const HIT_S := 4.5
const HIT_JOIN_S := 1.0
var _hit_line := ""
var _hit_t := -INF


func _say_hit(words: String) -> void:
	if words == "":
		return
	hit_said.append(words)
	if _hit_line != "" and _throb_t - _hit_t < HIT_JOIN_S and _lines.any(func(l: Array) -> bool: return String(l[0]) == _hit_line):
		var first := _hit_line
		_lines = _lines.filter(func(l: Array) -> bool: return String(l[0]) != first)
		words = "%s Again: %s" % [first, words.trim_prefix("Hit ")]
	_hit_line = words
	_hit_t = _throb_t
	say(words, HIT_S, false, true)


## Flying glass: a shallow slice where it hits (see HumanBody.take_cut).
func take_cut(_collider: Node3D, pos: Vector3, dir: Vector3, depth: float, embedded := false) -> Dictionary:
	var seg := _segment_at(pos)
	var xf := player.global_transform
	var squash := player.height_share()
	var o := xf.affine_inverse() * pos
	o.y /= squash
	var d := (xf.affine_inverse().basis * dir).normalized()
	var tr := anatomy.trace(seg, o - d * 0.3, d, depth * 100.0 * anatomy.flesh_resistance, 0.002, _rng)
	tr.cut = true
	physiology.apply_trace(tr)
	wounds.append({"segments": [seg], "lodged": embedded, "hits": [], "kind": &"cut"})
	_flash = maxf(_flash, 0.4)
	var cut_words := "Glass cut your %s%s." % [_place(seg), ", and a shard's still in it" if embedded else ""]
	last_hurt = {"kind": &"cut", "words": cut_words, "by": null}
	say(cut_words, 2.5)
	Events.body_hit.emit({"person": player, "person_id": &"player", "segment": seg, "hits": [], "position": pos,
			"direction": dir, "exit": null, "lodged": embedded, "kind": &"cut"})
	return {}


## Something heavy fell on you.
func take_blow(_collider: Node3D, joules: float, point: Vector3, dir := Vector3.DOWN, _momentum := -1.0) -> PackedStringArray:
	var seg := _segment_at(point)
	var harm := physiology.blow(seg, joules, _rng)
	_flash = 1.0
	player.add_look(Vector2(_rng.randf_range(-6.0, 6.0), _rng.randf_range(-6.0, 2.0)))
	var blow_words := "Something heavy caught your %s: %s." % [_place(seg), ", ".join(harm)]
	last_hurt = {"kind": &"blow", "words": blow_words, "by": null}
	say(blow_words, 3.0)
	Events.body_hit.emit({"person": player, "person_id": &"player", "segment": seg, "hits": [], "position": point,
			"direction": dir, "exit": null, "lodged": false, "kind": &"blow", "harm": harm, "joules": joules})
	return harm


## You land from a fall (issue #759; Falls, config/falls.tres): you always land on your feet, so the
## feet-first rules a falling man's landing has (HumanBody._step_fall): your weight and `speed`
## (m/s down as you landed), your feet first, the rest up your legs as the falls lab measured, the
## load into your pelvis and low back, and the whole body's stop on the aorta. Under `min_speed`
## (about 1.5 m) nothing. Returns what it did.
func take_fall(speed: float) -> PackedStringArray:
	var ft := Falls.t()
	var harm: PackedStringArray = []
	if speed < ft.min_speed or not physiology.alive:
		return harm
	var joules := Falls.hurt_energy(ft.player_mass, speed, 0.0, ft) * ft.feet_soften
	var blows := {}
	blows[&"foot_r"] = joules * ft.feet_lead_share * 0.5
	blows[&"foot_l"] = joules * ft.feet_lead_share * 0.5
	var weights := 0.0
	for region: String in ft.player_rest:
		weights += float(ft.player_rest[region])
	for region: String in ft.player_rest:
		var j := joules * (1.0 - ft.feet_lead_share) * float(ft.player_rest[region]) / maxf(weights, 1e-6)
		if region in ["thigh", "shin", "foot", "upper_arm", "forearm", "hand"]:
			blows[StringName(region + "_r")] = float(blows.get(StringName(region + "_r"), 0.0)) + j * 0.5
			blows[StringName(region + "_l")] = float(blows.get(StringName(region + "_l"), 0.0)) + j * 0.5
		else:
			blows[StringName(region)] = float(blows.get(StringName(region), 0.0)) + j
	blows[&"pelvis"] = float(blows.get(&"pelvis", 0.0)) + joules * ft.spine_share
	for seg: StringName in blows:
		if float(blows[seg]) >= ft.least_blow:
			for h in physiology.blow(seg, float(blows[seg]), _rng):
				if h != "bruised" and not harm.has(h):
					harm.append(h)
	harm.append_array(physiology.axial(&"spine", joules * ft.spine_share, _rng))
	harm.append_array(physiology.axial(&"aorta", joules / maxf(ft.injury_share, 1e-6), _rng))
	_flash = 1.0
	player.add_look(Vector2(_rng.randf_range(-3.0, 3.0), _rng.randf_range(-10.0, -4.0)))
	var fall_words := "You landed hard%s." % (": " + ", ".join(harm) if not harm.is_empty() else "")
	last_hurt = {"kind": &"fall", "words": fall_words, "by": null}
	say(fall_words.replace("landed", "land"), 3.0)
	Events.body_hit.emit({"person": player, "person_id": &"player", "segment": &"foot_r", "hits": [],
			"position": player.global_position, "direction": Vector3.DOWN, "exit": null, "lodged": false,
			"kind": &"blow", "harm": harm, "joules": joules, "fall": true})
	return harm


## Caught by a charge going off at `at` (`held`: it went off in your own right hand). The same
## rules as anyone: ears, lungs, head, burns, a hand or more torn off; and you hear nothing but
## ringing for a while (for good, muffled, if an eardrum went).
func take_blast(at: Vector3, kg: float, held := false) -> Dictionary:
	var bt := Blast.t()
	var xf := player.global_transform
	var squash := player.height_share()
	var kpa := {}
	var chest := xf * Vector3(0, 1.3 * squash, 0)
	var head := player.camera.global_position
	# (Asked from the blast's air just over the charge: from the dirt it lay on, the lip of its own
	# crater, dug a moment before, stopped the line to you from 15 m or more.)
	var shield := 1.0 if held else Blast.shielding(player.get_parent() as Node3D, at + Vector3.UP * SHIELD_FROM, chest, [player.get_rid()])
	for sid: StringName in anatomy.segments:
		if physiology.severed_segments.has(sid):
			continue
		var c := anatomy.segment_center(sid)
		c.y *= squash
		var d := (xf * c).distance_to(at) - float(anatomy.segments[sid].radius)
		if held:
			# The stick in your right hand, out in front of you.
			d = {&"hand_r": 0.03, &"forearm_r": 0.18, &"upper_arm_r": 0.42, &"head": 0.5, &"neck": 0.5,
					&"chest": 0.45}.get(sid, maxf(d, 0.6))
		# The side turned to it takes the reflected pressure (#220).
		kpa[sid] = Blast.reflected_kpa(Blast.overpressure_kpa(kg, maxf(d, 0.02)) * shield)
	var ear_kpa: float = kpa.get(&"head", Blast.reflected_kpa(Blast.overpressure_kpa(kg, head.distance_to(at)) * shield))
	var harm := physiology.blast_injury(ear_kpa, kpa.get(&"chest", 0.0), ear_kpa, bt, _rng)
	if chest.distance_to(at) < Blast.fireball_radius(kg) or held:
		physiology.burn(bt.burn_in_fireball)
		harm.append("burnt")
	for side in ["r", "l"]:
		for chain: Array in HumanBody.LIMBS:
			var take := &""
			for kind: String in chain:
				var sid := StringName(kind + "_" + side)
				if kpa.get(sid, 0.0) > float(bt.sever_kpa.get(kind, INF)):
					take = sid
			if take != &"":
				physiology.sever(take)
				harm.append("your %s is gone" % _place(take))
	_feel(at, ear_kpa)
	var dir := (chest - at).normalized()
	var speed := minf(Blast.impulse(kg, maxf(chest.distance_to(at), 0.05)) * shield * 0.7 * bt.throw_factor / 80.0, bt.max_throw)
	player.velocity += (dir + Vector3.UP * 0.3).normalized() * speed * 1.5
	# The red is for a wound (it flashed for every blast in reach: a stick across the street that
	# did nothing to you flashed you red); the dust and grit are the rest (_feel).
	if not harm.is_empty():
		_flash = 1.0
	var info := {"person": player, "person_id": &"player", "segment": &"chest", "hits": [], "position": chest,
			"direction": dir, "exit": null, "lodged": false, "kind": &"blast", "harm": harm, "kpa": kpa.get(&"chest", 0.0)}
	# Only what it did to you is a wound and a hit (as HumanBody.take_blast, #488): the ringing,
	# the shake and the shove above are all a blast that missed you leaves, and it rattles you as
	# a hit would (PlayerComposure took it from the hit before).
	if harm.is_empty():
		if player.composure:
			player.composure.incoming(1.0)
		return info
	last_hurt = {"kind": &"blast", "words": "The blast: %s." % ", ".join(harm), "by": null}
	say("The blast: %s." % ", ".join(harm), 5.0)
	wounds.append({"segments": [&"chest"], "lodged": false, "hits": [], "kind": &"blast", "harm": harm})
	Events.body_hit.emit(info)
	return info


## A blast past its reach for anything else (Blast.detonate, out to BlastTuning.felt_reach_x times
## it): only what it does to you by the pressure at your ear (_feel), most of all the shake.
func feel_blast(at: Vector3, kg: float) -> void:
	var head := player.camera.global_position
	var shield := Blast.shielding(player.get_parent() as Node3D, at + Vector3.UP * SHIELD_FROM, head, [player.get_rid()])
	_feel(at, Blast.reflected_kpa(Blast.overpressure_kpa(kg, head.distance_to(at)) * shield))


## How much of something a blast does to you at `kpa` at your ear: none at `from`, all at `full`,
## by the log of the pressure between (the ear's own scale).
static func blast_share(kpa: float, from: float, full: float) -> float:
	if kpa <= from:
		return 0.0
	return clampf(log(kpa / from) / log(maxf(full / from, 1.0001)), 0.0, 1.0)


## A blast reaching your ears at `ear_kpa` (reflected): it dulls the world, rings, shakes the view
## and throws grit in your eyes, each by its share (BlastTuning "On you"), each from when its wave
## gets to you (the sound's speed: 0.09 s from 30 m). A weaker blast on top of a stronger one adds
## nothing the stronger one isn't already doing.
func _feel(at: Vector3, ear_kpa: float) -> void:
	var bt := Blast.t()
	var head := player.camera.global_position
	var arrive := head.distance_to(at) / GameAudio.SPEED_OF_SOUND
	# Your ears hold clear for a bang only if they've come back: a second charge while you're still
	# deafened by the first (bundles a moment apart, #647) stays muffled (ear_rehold_ringing).
	var deafened := ringing >= bt.ear_rehold_ringing
	var m := blast_share(ear_kpa, bt.muffle_from_kpa, bt.muffle_full_kpa)
	var deep := 20000.0 * pow(bt.muffle_floor_hz / 20000.0, m)
	if m > 0.0 and deep <= muffle_hz:
		_muffle_from = muffle_hz
		_muffle_deep = deep
		_muffle_len = bt.muffle_s * m
		_muffle_t = -arrive + (bt.ear_hold_s if deafened else 0.0)
	var r := blast_share(ear_kpa, bt.ring_from_kpa, bt.ring_full_kpa)
	var ring_len := bt.ringing_max * r
	if ring_len > ringing:
		# One already sounding goes on, louder and longer; else it comes in as this one's bang passes.
		if ring_level(clampf((_ring_t - bt.ear_hold_s) / maxf(bt.ear_ease_s, 0.01), 0.0, 1.0)) <= 0.0:
			_ring_t = -arrive
		ringing = ring_len
		_ring_len = ring_len
		_ring_top = bt.ring_level * r * r
	_since_blast = -arrive
	var sh := blast_share(ear_kpa, bt.shake_from_kpa, bt.shake_full_kpa)
	var top := bt.shake_deg * pow(sh, 1.5)
	# (the shake left of an earlier one, at this one's start)
	var left := _shake_top * pow(clampf(1.0 - _shake_t / maxf(_shake_len, 0.01), 0.0, 1.0), 2.0) if _shake_len > 0.0 else 0.0
	var local := player.camera.global_basis.inverse() * (at - head)
	var toward := local.normalized() if local.length() > 0.01 else Vector3.FORWARD
	if sh > 0.0 and top >= left:
		_shake_top = top
		_shake_len = bt.shake_s * (0.35 + 0.65 * sh)
		_shake_t = -arrive
		for i in _shake_phase.size():
			_shake_phase[i] = _rng.randf() * TAU
		# The kick: your head snapped back from it (up, and more from in front) and turned off it.
		var j := bt.shake_jolt_deg * pow(sh, 1.5)
		_jolt = Vector2(j * (0.5 + 0.5 * maxf(-toward.z, 0.0)), j * 0.7 * toward.x)
	var g := blast_share(ear_kpa, bt.grit_from_kpa, bt.grit_full_kpa) * (0.6 + 0.4 * maxf(-toward.z, 0.0))
	if g > 0.0 and g >= _grit_top * grit:
		_grit_top = g
		grit = 1.0
		_dust = g
		_grit_len = bt.grit_clear_s * (0.5 + 0.5 * g)
		_grit_wait = arrive
		var mat := _grit_rect.material as ShaderMaterial
		var side := Vector2(toward.x, -toward.y)
		mat.set_shader_parameter(&"from_dir", side.normalized() * minf(side.length() * 1.5, 1.0) if side.length() > 0.01 else Vector2.ZERO)
		mat.set_shader_parameter(&"seed", _rng.randf() * 100.0)
		mat.set_shader_parameter(&"strength", g)


## Ears: after a blast you hear the world through a pillow under a high whine, fading; a burst
## eardrum keeps it muffled for good (until the doctor, one day).
func _update_ears(delta: float) -> void:
	_since_blast += delta
	_muffle_t += delta
	_ring_t += delta
	var bt := Blast.t()
	var hold := bt.ear_hold_s
	var ease := maxf(bt.ear_ease_s, 0.01)
	# How far your ears have given since its bang: not at all for ear_hold_s, then all of it.
	var give := clampf((_ring_t - hold) / ease, 0.0, 1.0)
	if give > 0.0:
		ringing = maxf(ringing - delta, 0.0)
	# The dulling: held at what you heard through for ear_hold_s, down to its deepest over ear_ease_s,
	# held there, then given back over its last muffle_recover (on the log of the cutoff: as heard).
	muffle_hz = 20000.0
	if _muffle_len > 0.0:
		var settle := clampf((_muffle_t - hold) / ease, 0.0, 1.0)
		var back_len := maxf(_muffle_len * bt.muffle_recover, 0.01)
		var back := clampf((_muffle_t - hold - ease - (_muffle_len - back_len)) / back_len, 0.0, 1.0)
		if back <= 0.0:
			muffle_hz = exp(lerpf(log(_muffle_from), log(_muffle_deep), smoothstep(0.0, 1.0, settle)))
		else:
			muffle_hz = exp(lerpf(log(_muffle_deep), log(20000.0), smoothstep(0.0, 1.0, back)))
		if back >= 1.0:
			_muffle_len = 0.0
			muffle_hz = 20000.0
	# A burst eardrum: the world stays dull (comes in after the bang, as the rest).
	var deaf_to := physiology.deaf_ears() * 0.3
	if _since_blast > hold or deaf_to < _deaf:
		_deaf = move_toward(_deaf, deaf_to, delta / ease)
	var cutoff := minf(muffle_hz, lerpf(20000.0, 500.0, _deaf))
	if _ear_filter == null:
		var master := AudioServer.get_bus_index(&"Master")
		for i in AudioServer.get_bus_effect_count(master):
			if AudioServer.get_bus_effect(master, i) is AudioEffectLowPassFilter:
				_ear_filter = AudioServer.get_bus_effect(master, i)
		if _ear_filter == null:
			_ear_filter = AudioEffectLowPassFilter.new()
			AudioServer.add_bus_effect(master, _ear_filter, 0)
	_ear_filter.cutoff_hz = cutoff
	if _ring == null:
		_ring = AudioStreamPlayer.new()
		_ring.stream = SynthSounds.get_sound(&"ringing")
		add_child(_ring)
	var level := ring_level(give)
	if level > 0.0:
		# The whine is in your head, not the world: it plays through the ears' filter (Master's;
		# a stream can't skip its bus's effects), so it's raised by just what the filter takes off
		# at its pitch.
		_ring.volume_db = linear_to_db(level) - lowpass_db(cutoff, RING_HZ, _ear_filter.resonance)
		if not _ring.playing:
			_ring.play()
	elif _ring.playing:
		_ring.stop()


## The whine's loudness now (linear; 0 when there's none): its top, fading as the square of the
## time left, coming in as your ears give (`give`).
func ring_level(give := 1.0) -> float:
	if ringing <= 0.05 or _ring_len <= 0.0 or give <= 0.0:
		return 0.0
	return maxf(_ring_top * pow(ringing / _ring_len, 2.0) * give, 0.001)


## What Godot's low-pass at `cutoff` (Hz) does to a tone at `hz` (dB, 0 or less): its filter is the
## Audio EQ Cookbook's biquad (Robert Bristow-Johnson) with Q its resonance, one stage at 6 dB.
static func lowpass_db(cutoff: float, hz: float, q := 0.5) -> float:
	var rate := AudioServer.get_mix_rate()
	var fc := minf(cutoff, rate * 0.5 - 1.0)
	var w0 := TAU * fc / rate
	var alpha := sin(w0) / (2.0 * maxf(q, 0.0001))
	var c := cos(w0)
	var b0 := (1.0 - c) * 0.5
	var b1 := 1.0 - c
	var a0 := 1.0 + alpha
	var a1 := -2.0 * c
	var a2 := 1.0 - alpha
	var w := TAU * hz / rate
	var nr := b0 + b1 * cos(w) + b0 * cos(2.0 * w)
	var ni := -(b1 * sin(w) + b0 * sin(2.0 * w))
	var dr := a0 + a1 * cos(w) + a2 * cos(2.0 * w)
	var di := -(a1 * sin(w) + a2 * sin(2.0 * w))
	return minf(linear_to_db(sqrt((nr * nr + ni * ni) / maxf(dr * dr + di * di, 1e-30))), 0.0)


## The view shaken and the grit on it, a drawn frame at a time. The shake is the camera's only (on
## top of the gun's kick, which owns the camera's turn: WeaponViewmodel._animate_camera), so your
## aim stays where it was.
func _process(delta: float) -> void:
	_shake_view(delta)
	_grit_view(delta)


func _shake_view(delta: float) -> void:
	if _shake_len <= 0.0 or player == null or player.camera == null:
		return
	_shake_t += delta
	view_shake = Vector3.ZERO
	shake = 0.0
	if _shake_t >= 0.0:
		var k := clampf(1.0 - _shake_t / _shake_len, 0.0, 1.0)
		if k <= 0.0:
			_shake_len = 0.0
		else:
			shake = _shake_top * k * k
			var w := TAU * Blast.t().shake_hz * _shake_t
			var p := _shake_phase
			var kick := exp(-_shake_t / 0.09)
			view_shake = Vector3(
					shake * (0.7 * sin(w + p[0]) + 0.3 * sin(2.3 * w + p[1])) + _jolt.x * kick,
					shake * (0.7 * sin(0.9 * w + p[2]) + 0.3 * sin(2.1 * w + p[3])) + _jolt.y * kick,
					shake * 1.4 * sin(0.6 * w + p[4]))
	# With no gun in your hands to put it on (none selected), on the camera here; its roll always.
	var cam := player.camera
	if player.weapon == null or not player.weapon.selected:
		cam.rotation.x = deg_to_rad(view_shake.x)
		cam.rotation.y = deg_to_rad(view_shake.y)
	cam.rotation.z = deg_to_rad(view_shake.z)


func _grit_view(delta: float) -> void:
	if grit <= 0.0 and _dust <= 0.0:
		if _grit_rect.visible:
			_grit_rect.visible = false
		return
	if _grit_wait > 0.0:
		_grit_wait -= delta
		return
	grit = maxf(grit - delta / maxf(_grit_len, 0.01), 0.0)
	_dust = maxf(_dust - delta / 1.2, 0.0)
	var mat := _grit_rect.material as ShaderMaterial
	var size := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(16, 9)
	mat.set_shader_parameter(&"aspect", size.x / maxf(size.y, 1.0))
	# The last of it goes faster (a blink, a wipe): what's left as the square.
	mat.set_shader_parameter(&"amount", grit * (0.5 + 0.5 * grit))
	mat.set_shader_parameter(&"dust", _dust * Blast.t().dust_wash)
	_grit_rect.visible = true


## Which part of you is at a world point (standing, or crouched and squashed down).
func _segment_at(point: Vector3) -> StringName:
	var xf := player.global_transform
	var squash := player.height_share()
	var p := xf.affine_inverse() * point
	p.y /= squash
	var best := &"chest"
	var best_d := INF
	for sid: StringName in anatomy.segments:
		for c: Array in anatomy.segments[sid].capsules:
			var a: Vector3 = c[0]
			var ab: Vector3 = (c[1] as Vector3) - a
			var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
			var dist := p.distance_to(a + ab * t) - float(c[2])
			if dist < best_d:
				best_d = dist
				best = sid
	return best


func _place(seg: StringName) -> String:
	return String(seg).replace("_r", "").replace("_l", "").replace("_", " ")


## Bones by what you'd call them ("Your upper arm's broken", as `Physiology.why_cant_hold` says it).
const BONE_WORDS := {"humerus": "upper arm", "radius": "forearm", "ulna": "forearm", "hand_bones": "hand",
		"femur": "thigh", "tibia": "shin", "fibula": "shin", "patella": "kneecap", "foot_bones": "foot",
		"pelvis_bone": "hip", "sacrum": "hip", "clavicle": "collarbone", "scapula": "shoulder blade",
		"sternum": "breastbone", "skull": "skull", "jaw": "jaw", "ribs": "ribs",
		"cervical_spine": "neck", "thoracic_spine": "back", "lumbar_spine": "back"}
## An artery or vein outside him this fast or more pumps (ml/s; as `Physiology.describe`'s
## "blood pumping out bright").
const PUMPING := 6.0


## What you're told when a ball goes into you (#607): the wound that matters, not only the first
## part it went through. Each thing it did is ranked (a killing wound, a bleed pumping out, inside,
## the gut, a lung, a broken bone, the cord, a lost part); the worst two are said, the worst's part
## named first. How it bleeds is read from the bleeds it made (`bleed_ids`, the physiology's).
func hit_words(traces: Array, bleed_ids: Array) -> String:
	var found: Array = []  # [rank, segment, words]
	for tr: Dictionary in traces:
		var seg: StringName = tr.segment
		for h: Dictionary in tr.hits:
			var w := _wound_words(h, seg)
			if not w.is_empty():
				found.append([w[0], seg, w[1]])
	# The bleeds as the physiology has them: outside or inside, and how fast.
	var out_rate := {}
	var inside := false
	for i: int in bleed_ids:
		if i >= physiology.bleeds.size():
			continue
		var b: Dictionary = physiology.bleeds[i]
		if b.kind == &"internal":
			# (a broken bone bleeding into the flesh round it is the bone's, said with it)
			inside = inside or not physiology.broken.has(b.source)
		elif b.kind == &"artery" or b.kind == &"vein":
			out_rate[b.segment] = maxf(float(out_rate.get(b.segment, 0.0)), float(b.rate))
	for seg: StringName in out_rate:
		var r: float = out_rate[seg]
		found.append([9 if r >= PUMPING else 5, seg, "It's pumping." if r >= PUMPING else "It's bleeding steady."])
	if inside and not found.any(func(f: Array) -> bool: return f[0] >= 10):
		var seg_in: StringName = traces[0].segment
		for i: int in bleed_ids:
			if i < physiology.bleeds.size() and physiology.bleeds[i].kind == &"internal" and not physiology.broken.has(physiology.bleeds[i].source):
				seg_in = physiology.bleeds[i].segment
				break
		found.append([8, seg_in, "You're bleeding inside."])
	# Every finger it took in one line (#607: four gone and told of two, the rest past the second line).
	var fingers: PackedStringArray = []
	var finger_seg := &""
	for f: Array in found.duplicate():
		if String(f[2]).begins_with("finger:"):
			fingers.append(String(f[2]).get_slice(":", 1))
			finger_seg = f[1]
			found.erase(f)
	if not fingers.is_empty():
		found.append([4, finger_seg, _fingers_words(fingers)])
	# The bone that takes your gun is said, whatever else it did (#607: disarmed by "a broken
	# collarbone" never told of).
	var gun_why := physiology.why_cant_hold("r")
	var disarms := ""
	for f: Array in found:
		var bone := String(f[2]).trim_prefix("Your ").trim_suffix("'s broken.").trim_prefix("right ").trim_prefix("left ")
		if String(f[2]).begins_with("Your ") and String(f[2]).ends_with("'s broken.") and gun_why.contains(bone):
			disarms = f[2]
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var places: PackedStringArray = []
	if not found.is_empty():
		places.append(_place(found[0][1]))
	for tr: Dictionary in traces:
		var p := _place(tr.segment)
		if not places.has(p) and places.size() < 2:
			places.append(p)
	var text := "Hit in the %s." % " and the ".join(places)
	var said: PackedStringArray = []
	for f: Array in found:
		if said.size() >= 2:
			break
		if not said.has(f[2]):
			said.append(f[2])
	if disarms != "" and not said.has(disarms):
		said.append(disarms)
	return text if said.is_empty() else "%s %s" % [text, " ".join(said)]


## "Your thumb's gone.", "Your ring and little fingers are gone.", "Your thumb and index finger are gone."
static func _fingers_words(fingers: PackedStringArray) -> String:
	var thumb := fingers.has("thumb")
	var rest: PackedStringArray = []
	for f in fingers:
		if f != "thumb" and not rest.has(f):
			rest.append(f)
	var named := " and ".join(rest) if rest.size() <= 2 else ", ".join(rest.slice(0, -1)) + " and " + rest[-1]
	if rest.is_empty():
		return "Your thumb's gone."
	var what := "%s finger%s" % [named, "s" if rest.size() > 1 else ""]
	if thumb:
		return "Your thumb and %s are gone." % what
	return "Your %s are gone." % what if rest.size() > 1 else "Your %s's gone." % what


## One thing a ball did inside you, as [rank, words] (none: [] ).
func _wound_words(h: Dictionary, seg: StringName) -> Array:
	var id := String(h.id)
	var st := anatomy.structure(h.id)
	match h.kind:
		&"organ":
			match String(st.get(&"organ", "")):
				"heart": return [10, "It's your heart."]
				"brain": return [10, "It's in your head."]
				"lung": return [7, "A lung's holed."]
				"gut": return [7, "You're gut-shot."]
				"gullet": return [7, "Your throat's torn."]  # (#607: a neck hit called "gut-shot")
				"airway": return [7, "There's blood in your throat."]
				"eye": return [7, "An eye's gone."]
				"liver", "spleen", "kidney": return [6, "Something inside's torn."]
		&"artery", &"vein":
			if id in ["aorta", "vena_cava", "abdominal_aorta", "abdominal_vena_cava"]:
				return [10, "You're bleeding inside, bad."]
		&"nerve":
			if st.has(&"cord"):
				return [8, "You can't feel your legs." if String(st.get(&"cord", "")) != "cervical" else "You can't move."]
		&"bone":
			if h.effect == &"broken":
				for k: String in BONE_WORDS:
					if id.begins_with(k):
						var w: String = BONE_WORDS[k]
						# Which side (#633: "your forearm's broken" left you guessing if it was the gun hand).
						var side := "right " if id.ends_with("_r") else ("left " if id.ends_with("_l") else "")
						return [6, ("Your %sribs are broken." % side) if w == "ribs" else "Your %s%s's broken." % [side, w]]
				return [6, "Something broke."]
		&"finger":
			return [4, "finger:" + id.get_slice("_", 0)]  # (all of a ball's fingers said as one: hit_words)
		&"appendage":
			return [4, "Your nose is shot off." if id == "nose" else "Your ear's shot off."]
	return []


func _physics_process(delta: float) -> void:
	var t := Prof.start()
	_physics_step(delta)
	Prof.stop(&"player", t)


## The gun in your hand can't be used (a broken gun arm, your hands on a wound): say why when it
## first goes, and again when you try it (draw, fire, aim, reload), at most every few seconds.
func _tell_gun() -> void:
	var w := player.weapon
	if w == null or not w.selected or not physiology.is_conscious():
		_gun_why = ""
		return
	_tell_belt(w)
	var now := _throb_t  # (game time)
	# Just come round to the doctor's lines: nothing about the gun (#2011).
	if now - _woke_t < WOKE_QUIET_S:
		_gun_why = ""
		return
	var why := w.why_not_usable() if w.armed else ""
	if why == "" and w.armed and player.input_enabled:
		# A reload or a shot that does nothing: out of cartridges, the gun put away (#607).
		# (Your fists up, `fire` is a punch: nothing about the gun, #2206.)
		var fists: bool = player.brawl != null and player.brawl.hands_up()
		for a: StringName in [&"reload", &"fire"]:
			if InputMap.has_action(a) and Input.is_action_just_pressed(a) and not (fists and a == &"fire"):
				var not_now := w.why_not(a)
				if not_now != "" and (not_now != _gun_why or now - _gun_told > 1.0):
					_gun_why = not_now
					_gun_told = now
					# A hint, only on an empty line (#1957's playtest: "Work the lever." after every shot held
					# the box 2-5 s over surrenders and barks); out of cartridges is said.
					var words := not_now.substr(0, 1).to_upper() + not_now.substr(1) + "."
					if not_now.contains("cartridges"):
						say(words, 2.5)
					else:
						hint(words, 2.0)
				return
	if why == "":
		_gun_why = ""
		return
	var tried := false
	# (Only keys that were yours: 1 picking a place on the ride's list isn't the revolver, #1944.)
	for a: StringName in [&"fire", &"aim", &"holster", &"reload", &"cock", &"weapon_revolver", &"weapon_shotgun"]:
		if player.input_enabled and InputMap.has_action(a) and Input.is_action_just_pressed(a):
			tried = true
	# The ones you're doing yourself (your hands on a wound; sat at a table, said only when you try
	# the gun): nothing to tell.
	# (Dealt in at the table, fire and aim are the cards', #1879: "You can't hold the gun" for each draw.)
	var carding := player.cards != null and player.cards.game != null
	if why == "your hands are pressing on a wound" or (why == w.busy_why and (not tried or carding)):
		_gun_why = ""
		return
	if why != _gun_why or (tried and now - _gun_told > 2.0):
		_gun_why = why
		_gun_told = now
		var line := "You can't hold the gun: %s." % why
		# What hit you (said the tick before) stays on with it.
		say(line, 4.0)  # (what hit you, said the tick before, stays on above it: `_show`)


## Cartridges on the belt for `gun` (-1: not a gun with a belt).
static func belt_of(gun: Node) -> int:
	if gun is RevolverViewmodel and (gun as RevolverViewmodel).state != null:
		return (gun as RevolverViewmodel).state.belt
	if gun is Winchester73Viewmodel and (gun as Winchester73Viewmodel).state != null:
		return (gun as Winchester73Viewmodel).state.belt()
	return -1


## The belt running low, said once as it goes under `LOW_BELT` and once as it's empty (#2011's playtest: no
## word till "You're out of cartridges." at the dry click, in the middle of a fight).
func _tell_belt(w: WeaponViewmodel) -> void:
	if w == null or not w.armed or not w.selected:
		return
	_tell_loaded(w)
	var n := belt_of(w)
	if n < 0:
		return
	var key := w.get_instance_id()
	var was := int(_belt_seen.get(key, n))
	_belt_seen[key] = n
	if n >= was:
		return
	if n == 0:
		say("That's the last off your belt: what's in the gun is all you've got.", 3.0)
	elif n <= LOW_BELT and was > LOW_BELT:
		say("%d cartridges left on your belt." % n, 3.0)


## Rounds ready to fire in `gun` (-1: not one counted).
static func loaded_of(gun: Node) -> int:
	if gun is RevolverViewmodel and (gun as RevolverViewmodel).state != null:
		return (gun as RevolverViewmodel).state.rounds_loaded()
	if gun is Winchester73Viewmodel and (gun as Winchester73Viewmodel).state != null:
		return (gun as Winchester73Viewmodel).state.rounds_ready()
	return -1


var _loaded_seen := {}


## The gun's last round said as you fire down to it (#2041, the #2027 playtest: 5 to 0 three times, and the only word
## was "It's empty: reload." at the dry click): `LOW_LOADED` left, once each time it goes under.
func _tell_loaded(w: WeaponViewmodel) -> void:
	var n := loaded_of(w)
	if n < 0:
		return
	var key := w.get_instance_id()
	var was := int(_loaded_seen.get(key, n))
	_loaded_seen[key] = n
	if n < was and n == LOW_LOADED:
		say("One left in the gun." if n == 1 else "%d left in the gun." % n, 2.5)


## Your own blood going (#2041, the #2027 playtest: "Bleeding steady" to "grey and cold, pulse thready" in 15 s, 4,977 to
## 3,183 ml, and nothing on the screen but the gang's shouts): said as your shock passes `SHOCK_PALE` and
## `SHOCK_GREY`, each once till you're back under it by `SHOCK_AGAIN`, with what you can do.
const SHOCK_PALE := 0.3
const SHOCK_GREY := 0.7
const SHOCK_AGAIN := 0.1
var _shock_said := 0


func _tell_shock() -> void:
	if not physiology.is_conscious() or not physiology.alive:
		return
	var sh := physiology.shock()
	var level := 2 if sh > SHOCK_GREY else 1 if sh > SHOCK_PALE else 0
	if level < _shock_said and sh < (SHOCK_GREY if _shock_said == 2 else SHOCK_PALE) - SHOCK_AGAIN:
		_shock_said = level
	if level <= _shock_said:
		return
	_shock_said = level
	say(shock_words(level), 4.0, false, true)


## What your shock looks like from the inside, and what to do: 1 pale, 2 grey and thready.
func shock_words(level: int) -> String:
	var outside := physiology.bleeds.any(func(b: Dictionary) -> bool: return b.get("kind", &"ooze") != &"internal" \
			and not b.get(&"bandaged", false) and not b.get("tourniquet", false))
	var what := "Hold B on the wound." if outside else "You're bleeding inside: get to the doctor."
	if level >= 2:
		return "You're grey and cold, your pulse thready: you're bleeding out. " + what
	return "You're pale and sweating: you're losing blood. " + what


## Arm's reach of a man who's given himself up (or one you've arrested), in front of you: the
## nearest. Shouting then is "hands behind your back" (and after it, "come on" or "wait here").
const ARREST_REACH := 3.0
## A man you've bound is G's (wait / follow) within this (m), in view or not (#2113).
const BOUND_REACH := 6.0


func _given_up_in_reach(awake := true) -> HumanBody:
	var cam := player.camera
	var fwd := -cam.global_transform.basis.z
	fwd.y = 0.0
	var best: HumanBody = null
	var best_d := maxf(ARREST_REACH, BOUND_REACH)  # (the nearest wins; each man's own reach is checked below)
	for p: Node in get_tree().get_nodes_in_group(&"people"):
		var h := p as HumanBody
		if h == null or h.physiology.is_conscious() != awake or not h.physiology.alive:
			continue
		var b := h.get_node_or_null(^"Brain") as OutlawBrain
		if b == null or b.mood != OutlawBrain.Mood.SURRENDERED or h.has_meta(&"kept"):
			continue  # (one in a cell: G there lets him go, TownLaw)
		# Where he is: his chest (a man lying down has fallen away from where he stood).
		var chest := h.parts.get(&"chest") as Node3D
		var to := (chest.global_position if chest else h.global_position) - player.global_position
		to.y = 0.0
		# (#2113, the #2094 playtest: G with Kett bound and following BEHIND you shouted "Drop it!" at nobody: a man
		# of yours within `BOUND_REACH` is G's whatever way you face, "Wait here.".)
		var mine := b.arrested_by == player and to.length() < BOUND_REACH
		if to.length() < best_d and (mine or to.length() < ARREST_REACH and (to.length() < 0.6 or rad_to_deg(fwd.angle_to(to)) < 50.0)):
			best = h
			best_d = to.length()
	return best


## G, the law's word, shown the first time it would do something (#1630, Cues `law`): a man who's given
## up in reach before you, or a drunk G would walk to the jail (TownLaw, TownDrunk). Once a game.
var _law_cue_t := 0.0


## After that, each man who gives up in reach is named once with it (#1953: Kett gave up at the shack's
## door and nothing said G; the one "G: bind him" seen had been for Pete, 140 s before).
var _bind_told := {}


func _law_cue(delta: float) -> void:
	if not player.input_enabled:
		return
	_law_cue_t -= delta
	if _law_cue_t > 0.0:
		return
	_law_cue_t = float(Cues.data("law").get("every_s", 0.25))
	var h := _given_up_in_reach()
	if h != null and (h.get_node(^"Brain") as OutlawBrain).arrested_by == null and not _bind_told.has(h.get_instance_id()):
		_bind_told[h.get_instance_id()] = true
		if not Cues.told("law"):
			Cues.tell(player, "law", "arrest", _day_cycle as DayCycle)
		else:
			say(BIND_LINE % _name_of(h), 4.0, false, true)
		return
	if Cues.told("law") and Cues.told("word"):
		return
	for n: Node in get_tree().get_nodes_in_group(&"shout_takers"):
		var vf := n as ValleyFolk
		if vf == null or vf.law == null:
			continue
		if vf.happen != null and vf.happen.tomorrow.having_it_out():
			return  # (a first hint is held over people's talk: not over what a man's come across the room to say, #2256)
		if not Cues.told("word") and vf.happen != null and vf.happen.trouble.could_part(player):
			Cues.tell(player, "word", "text", _day_cycle as DayCycle)
			return
		if Cues.told("law"):
			continue
		if (vf.drunk != null and vf.drunk.shout_for(player) == &"lead") or vf.law.drunk_in_front(player) != null:
			Cues.tell(player, "law", "drunk", _day_cycle as DayCycle)
			return


const BIND_LINE := "%s's given up. G: bind him."
## G over a man who's given up and out cold (#2041): what it can't do, and what to do.
const OUT_COLD_LINE := "%s's out cold: you can't bind him like that. E: take him up and carry him."
const BOUND_LINE := "%s's bound. He follows you; G again and he waits."
const BOUND_DOWN_LINE := "%s's bound. He can't walk; E: take him up."
## After the bind, how long (s) "He follows you" is watched: down in it, it's taken back and BOUND_DOWN_LINE said.
const BOUND_WATCH_S := 3.0
var _bound_watch: HumanBody = null
var _bound_watch_s := 0.0


## The bound man watched after "He follows you" (`_arrest`): down, or can't stand, it's put right.
func _bound_watch_step(delta: float) -> void:
	if _bound_watch == null:
		return
	_bound_watch_s -= delta
	var h := _bound_watch
	if not is_instance_valid(h) or _bound_watch_s <= 0.0 or not h.physiology.is_conscious() \
			or (player.carry != null and player.carry.carrying(h)):
		_bound_watch = null
		return
	if h.physiology.can_stand() and not PlayerCarry.is_down(h):
		return
	_bound_watch = null
	var who := _name_of(h)
	unsay(BOUND_LINE % who)
	say(BOUND_DOWN_LINE % who, 4.0, false, true)
const FOLLOWS_LINE := "(%s follows you.)"
const WAITS_LINE := "(%s waits. G: he follows.)"


func _arrest(h: HumanBody) -> void:
	var b := h.get_node(^"Brain") as OutlawBrain
	var again := b.arrested_by == player
	if not b.arrest(player):
		return
	# What G did, on the screen (#1953: the bind showed nothing, and a second G made him wait unseen).
	var who := _name_of(h)
	# (Down and can't stand, he follows nobody: #1987's playtest.)
	var down := not h.physiology.can_stand() or PlayerCarry.is_down(h)
	if not again:
		say("\"Hands behind your back.\"", 2.5)
		say((BOUND_DOWN_LINE if down else BOUND_LINE) % who, 4.0, false, true)
		# Watched a moment on (#2007: bound lying with a ball through his pelvis and thigh, "He follows you": on his way
		# up or down at that tick): down in it, the line's put right.
		_bound_watch = null if down else h
		_bound_watch_s = BOUND_WATCH_S
	elif down:
		say(BOUND_DOWN_LINE % who, 3.0, false, true)  # (#2007: no "Come on. Walk." to a man who can't)
	elif b.follow:
		say("\"Come on. Walk.\" " + FOLLOWS_LINE % who, 3.0, false, true)
	else:
		say("\"Wait here.\" " + WAITS_LINE % who, 3.0, false, true)
	Events.deed.emit(player, &"arrest", h, player.camera.global_position)


## The quick word (#2038, QuickWord).
var word: QuickWord


func _physics_step(delta: float) -> void:
	if _day_cycle == null and is_inside_tree():
		_day_cycle = get_tree().get_first_node_in_group(&"day_cycle")
	var scale: float = _day_cycle.time_scale if _day_cycle != null else 1.0
	# The quick word (#2038): T, exact (Ctrl+T is a test key); the pad's d-pad left (G's) when trouble's in reach.
	if word == null:
		word = QuickWord.new(player)
	word.step(delta)
	var pad_word := Input.is_action_just_pressed(&"shout") and _pad_held(JOY_BUTTON_DPAD_LEFT) and word.in_reach()
	if player.input_enabled and physiology.can_speak() and (Input.is_action_just_pressed(&"quick_word", true) or pad_word):
		word.tap()
	elif player.input_enabled and Input.is_action_just_pressed(&"shout") and physiology.can_speak():
		var w := player.weapon
		var given_up := _given_up_in_reach()
		var companion := CompanionBrain.in_view(player)
		var taker := _shout_taker()
		var out_cold := _given_up_in_reach(false) if given_up == null else null
		if given_up != null:
			_arrest(given_up)
		elif out_cold != null and not (out_cold.get_node(^"Brain") as OutlawBrain).arrested_by == player:
			# (#2041, the #2027 playtest: G over Kett given up and out cold shouted "Hands where I can see 'em!".)
			say(OUT_COLD_LINE % _name_of(out_cold), 4.0, false, true)
		elif taker != null:
			# A scene that takes your shout (#1284: No Law's night, Cody come for Earl: "Earl! Behind you!").
			own_say("\"%s\"" % String(taker.call(&"shout_words", player)), 2.5, "player.shout.scene")
			taker.call(&"shouted", player)
		elif _at_cards():
			# Sat at the card table (#1279): calling a cheat on the man you face (CardGame.accuse).
			own_say("\"You're dealing off the bottom!\"", 2.5, "player.shout.cheat")
			Events.shouted.emit(player, &"cheat")
		elif player.drink != null and player.drink.bar_here() != null and not player.drink.gun_out():
			# At a bar, the barkeep before you (#1292): drinks for the house (BarService's round).
			own_say("\"Drinks for the house!\"", 2.0, "player.shout.round")
			player.drink.order(&"round")
		elif companion != null:
			# Your companion in the middle of your view: a word to him (wait here, come on; #843).
			own_say(companion.told(player), 2.0, "player.shout.companion")
		elif w != null and w.armed and w.selected and w.drawn:
			own_say("\"Drop it! Hands where I can see 'em!\"", 2.5, "player.shout.drop_it")
			Events.shouted.emit(player, &"drop_it")
		elif _armed_faced() != null:
			# Gun in its holster: calling the armed man you're facing out.
			own_say("\"You! Step out here and face me!\"", 2.5, "player.shout.call_out")
			Events.shouted.emit(player, &"call_out")
		else:
			# Nobody armed in front of you (#1529: the challenge went to unarmed townsmen, who never
			# answer it): the badge's word (hands where he can see them), else a plain hail.
			var law := StoryState.has_fact("nolaw.deputy")
			own_say("\"Hands where I can see 'em!\"" if law else "\"Hey! You there!\"", 2.0, "player.shout.law" if law else "player.shout.hey")
			Events.shouted.emit(player, &"law" if law else &"hey")
	_law_cue(delta)
	_tend(delta)
	_tell_shock()
	_update_ears(delta)
	physiology.step(delta * scale)
	_drip(delta * scale)
	_mend_by_clock()
	var p := physiology
	var legs := p.leg_ok("r") and p.leg_ok("l") and not p.legs_paralysed() and not p.broken.has(&"pelvis_bone")
	player.force_crouch = not legs or p.shock() > 0.85
	player.move_factor = (1.0 - p.shock() * 0.5) * (lerpf(0.45, 1.0, p.leg_strength()) if legs else 0.35)
	player.can_sprint = p.can_run()
	player.can_jump = legs and p.shock() < 0.5
	_tell_slow(legs)
	# (Your hands, arms, pain and shock asked once, not for every gun, #2145.)
	var hold_r := p.can_hold("r")
	var hold_l := p.can_hold("l")
	var steady_r := p.arm_steadiness("r")
	var steady_l := p.arm_steadiness("l")
	var t: PlayerTuning = player.tuning if player.tuning else PlayerTuning.new()
	var wobble := p.felt_pain() * t.wound_pain_wobble + p.shock() * t.wound_shock_wobble
	# Sat at a table no gun comes out (PlayerSeat, #766), as with your hands on a wound.
	var sat := player.seat != null and player.seat.seated()
	# A man by the collar (PlayerCarry, #1057): your hands are his.
	var hauling := player.carry != null and player.carry.carrying()
	for gun in player.weapons:
		# One you don't carry (No Law: the revolver till the sheriff gives it, Player.lacks).
		var lacked := not player.carries(gun)
		gun.hands_busy = tending > 0.0 or sat or lacked or hauling
		gun.busy_why = "you haven't got one" if lacked else ("you're sat at the table" if sat and tending <= 0.0 \
				else ("you've a man by the collar" if hauling and tending <= 0.0 else ""))
		# The shotgun and the rifle take both hands; the revolver only the right.
		gun.arm_disabled = not hold_r or ((gun is ShotgunViewmodel or gun is Winchester73Viewmodel) and not hold_l)
		var steadiness := steady_r if gun is RevolverViewmodel else minf(steady_r, steady_l)
		gun.extra_spread = wobble + (1.0 - steadiness) * t.wound_arm_wobble
		gun.arm_why = "" if not gun.arm_disabled else p.why_cant_hold("r") if p.why_cant_hold("r") != "" else p.why_cant_hold("l")
	_tell_gun()
	if not p.is_conscious():
		if out_cold <= 0.0:
			# Said (#2011: "you blacked out" was in the bridge's events only, and Joe's "Stay low" came over it): held, so
			# no talk's shown over it while you're under. With why (#2057).
			down_cause = blackout_cause()
			_down_late = -1
			_down_late = 1 if late_down() else 0  # (taken now: the wake's card is seconds on)
			say(blackout_line(down_cause), 4.0, true, true)
		out_cold += delta
		if out_cold > 4.0 and not stays_down:
			_come_round()
	else:
		out_cold = 0.0
		_down_late = -1
		_pain_near_step()
	_flash = maxf(_flash - delta * 2.5, 0.0)
	var mat := _overlay.material as ShaderMaterial
	mat.set_shader_parameter(&"flash", _flash)
	mat.set_shader_parameter(&"shock", p.shock())
	mat.set_shader_parameter(&"pain", clampf(p.felt_pain(), 0.0, 1.0))
	_throb_t += delta
	mat.set_shader_parameter(&"throb_t", _throb_t)
	mat.set_shader_parameter(&"black", clampf(out_cold / 1.5, 0.0, 1.0) if out_cold > 0.0 else clampf((p.shock() - 0.8) * 2.0, 0.0, 0.6))
	_held = maxf(_held - delta, 0.0)
	_bound_watch_step(delta)
	_lines_step(delta)
	if _hint_time > 0.0:
		_hint_time -= delta
		if _hint_time <= 0.0:
			_hint.text = ""
	if _heard_time > 0.0:
		_heard_time -= delta
		_heard_up += delta
		if _heard_time <= 0.0:
			_heard.text = ""
			_heard_clarity = 0.0
	_place_heard()


## You leave a trail: drops of your blood on the ground where you go.
func _drip(dt: float) -> void:
	_drip_ml += physiology.total_bleed_rate() * dt
	if _drip_ml < 4.0 or not player.is_inside_tree():
		return
	var exclude: Array[RID] = [player.get_rid()]
	var from := player.global_position + Vector3(_rng.randf_range(-0.2, 0.2), 0.9, _rng.randf_range(-0.2, 0.2))
	Blood.throw(player.get_parent() as Node3D, from, Vector3.DOWN * 0.5, _drip_ml, exclude)
	_drip_ml = 0.0


## Hold the tend button: press on the worst bleeding; hold on and a belt goes round a limb.
func _tend(delta: float) -> void:
	# (Out cold you can't: #607, "Pressing on the wound..." on the screen of a man blacked out.)
	var held := player.input_enabled and Input.is_action_pressed(&"tend_wounds") and physiology.is_conscious()
	if not held or physiology.bleeds.is_empty():
		if tending > 0.0:
			for b in physiology.bleeds:
				if not b.get(&"bandaged", false):
					b.pressure = false
		tending = 0.0
		return
	var worst: Dictionary = {}
	for b in physiology.bleeds:
		if not b.tourniquet and not b.get(&"bandaged", false) and b.get("kind", &"ooze") != &"internal" and (worst.is_empty() or physiology.bleed_rate(b) > physiology.bleed_rate(worst)):
			worst = b
	if worst.is_empty():
		if tending == 0.0:
			say("Nothing more you can do here.", 2.0)
		tending += delta
		return
	if tending == 0.0:
		# (#2041: pressing said what it couldn't do: a ball inside bleeding more than the hole you can press.)
		var inside := 0.0
		for b: Dictionary in physiology.bleeds:
			if b.get("kind", &"ooze") == &"internal":
				inside += physiology.bleed_rate(b)
		say("Pressing on the wound..." if inside <= physiology.bleed_rate(worst) \
				else "Pressing on the wound... but you're bleeding inside, and your hands can't stop that.", 2.5 if inside <= physiology.bleed_rate(worst) else 4.0)
	tending += delta
	physiology.apply_pressure(worst.segment)
	if tending >= TEND_TOURNIQUET_SECONDS:
		var seg: StringName = worst.segment
		var limb := String(seg).contains("arm") or String(seg).contains("thigh") or String(seg).contains("shin") or String(seg).contains("hand") or String(seg).contains("foot")
		if limb and worst.rate > physiology.tuning.clot_max_rate:
			var top := _limb_top(seg)
			physiology.apply_tourniquet(top)
			say("Belt cinched tight above the wound.", 3.0)
		else:
			for b in physiology.bleeds:
				if b.segment == seg:
					b.bandaged = true
					b.pressure = true
			say("Packed and bound it with your bandana.", 3.0)
		tending = 0.01


## A tourniquet goes high on the limb: the thigh or the upper arm.
func _limb_top(seg: StringName) -> StringName:
	var s := String(seg)
	var side := s.right(1)
	if s.begins_with("forearm") or s.begins_with("hand") or s.begins_with("upper_arm"):
		return StringName("upper_arm_" + side)
	return StringName("thigh_" + side)


## Out cold (or killed): somebody carries you off and patches you up, and you come round hours
## later, hurt as you were but bound up, and told what happened (DESIGN.md §3: you wake up at the
## doctor's, hurt, poorer, and the town knows): beside the doctor's cot (no doctor himself yet:
## M5), or the store where there's no doctor's (WorldPlaces.wake_spots: the valley's own, #864);
## where the world has neither, where you fell. Until there's a purse it costs you nothing but
## the hours.
func _come_round() -> void:
	knocked_out.emit()
	if not floor_wake.is_empty() and physiology.alive and not needs_doctor():
		_come_round_on_the_floor()
		return
	_woke_t = _throb_t
	_hit_line = ""
	# Whoever hit you last may be long freed: read the meta untyped and check it's still there.
	var hit_by: Variant = player.get_meta(&"last_hit_by") if player.has_meta(&"last_hit_by") else null
	var by: Node = hit_by if is_instance_valid(hit_by) else null
	var by_name := _name_of(by)
	var was_dead := not physiology.alive
	var worst := _worst_for_doctor()  # (before the patching clears it: #1957)
	var says := doctor_says()  # (before the patching too: #2057, "right in a day" only for small wounds)
	var late := late_down()  # (before the patching: what put you under)
	hit_said.clear()
	for w: Dictionary in wounds:
		w["doctored"] = true  # (told once: `hit_heart` is of what you came in with this time)
	_patch_up()
	out_cold = 0.0
	if player.has_meta(&"last_hit_by"):
		player.remove_meta(&"last_hit_by")
	var where := "where you fell"
	var spots := WorldPlaces.wake_spots(get_tree())
	if not spots.is_empty():
		where = String(spots[0].where)
		player.global_position = player.clear_spot_near(spots[0].at)
		player.velocity = Vector3.ZERO
	var clock := ""
	var hours := FAINT_HOURS if not was_dead and down_cause in ["pain", "breath"] else OUT_HOURS
	var day := get_tree().get_first_node_in_group(&"day_cycle")
	if day != null:
		day.pass_hours(hours)
		clock = " It's %s." % day.get_clock_text()
	# Who left while you were out (#1125: the riders went with no word).
	var left_town: Array[String] = []
	var on_left := func(who: Node, _why: StringName) -> void:
		var n := _name_of(who)
		if n != "" and not n in left_town:
			left_town.append(n)
	Events.person_left.connect(on_left)
	Events.hours_passed.emit(hours, &"out_cold")
	Events.person_left.disconnect(on_left)
	var lines: PackedStringArray = ["You come round %s, bandaged, %d hours on.%s" % [where, hours, clock]]
	var gone := not is_instance_valid(by) or (by as Node).is_queued_for_deletion()
	var put := put_down_line(by_name, gone, late, down_cause)
	if put != "":
		lines.append(put)
	if was_dead:
		lines.append("They say you were as good as dead.")
	if not left_town.is_empty():
		lines.append("%s rode out while you were under." % _and_list(left_town))
	# The doctor's word follows the worst of it (#1957: "your leg's splinted, right in a day" beside the
	# card's "A lung's holed"): what he mended first, then what's still on you (all mended in a day, #1125).
	if worst != "":
		lines.append(worst)
	var left := _what_still_hurts()
	if left != "":
		lines.append(left)
	if left != "" or says != DOCTOR_DAY:
		lines.append(says)
	lines.append_array(floor_wake.get("lines", []))
	floor_wake = {}
	say("\n".join(lines), 10.0, true)


## Put down by fists and nothing worse (`floor_wake`): you come round where you lie, or where they put you, a
## while on, your head your own again; nobody's bandaged you.
func _come_round_on_the_floor() -> void:
	var f := floor_wake
	floor_wake = {}
	_woke_t = _throb_t
	_hit_line = ""
	physiology.concussion = 0.0
	out_cold = 0.0
	if player.has_meta(&"last_hit_by"):
		player.remove_meta(&"last_hit_by")
	var at: Vector3 = f.get("at", Vector3.INF)
	if at != Vector3.INF:
		player.global_position = player.clear_spot_near(at)
	player.velocity = Vector3.ZERO
	var hours := float(f.get("hours", 0.5))
	var clock := ""
	var day := get_tree().get_first_node_in_group(&"day_cycle")
	if day != null:
		day.pass_hours(hours)
		clock = " It's %s." % day.get_clock_text()
	Events.hours_passed.emit(hours, &"out_cold")
	var lines: PackedStringArray = ["You come round %s, %s on.%s" % [f.get("where", "where you fell"), f.get("hours_words", "a while"), clock]]
	lines.append_array(f.get("lines", []))
	say("\n".join(lines), 8.0, true)


## The broken bones a doctor's seen to on the ride in (`doctor_sees_you`).
var _bones_seen := {}


## Hurt and not yet seen by the doctor: a wound of yours he hasn't doctored, or a bone broken (#2113).
func needs_doctor() -> bool:
	for bone: StringName in physiology.broken:
		if not _bones_seen.has(bone):
			return true
	for w: Dictionary in wounds:
		if not w.get("doctored", false):
			return true
	return false


## You rode in hurt (#2113, the #2094 playtest: a pelvis wound, rode back, and no card): the doctor sees to you the
## way he does when you come round, without the hours (the ride was them): what he mended, what still hurts, how long.
## Returns the card's text ("" when there's nothing to see to); said as a held card.
func doctor_sees_you() -> String:
	if not needs_doctor() or not physiology.alive or not physiology.is_conscious():
		return ""
	var worst := _worst_for_doctor()
	var says := doctor_says()
	var left := _what_still_hurts()
	for w: Dictionary in wounds:
		w["doctored"] = true
	for bone: StringName in physiology.broken:
		_bones_seen[bone] = true
	hit_said.clear()
	_patch_up()
	var lines: PackedStringArray = ["The doctor takes you in the moment you ride up, and sees to you."]
	if worst != "":
		lines.append(worst)
	if left != "":
		lines.append(left)
	if left != "" or says != DOCTOR_DAY:
		lines.append(says)
	var text := "\n".join(lines)
	say(text, 10.0, true)
	return text


## What put you down, on the card as you come round: who shot you down, or (gone under long after the last hit,
## `late`) what did it and the last hit after (#2083, the #2065 playtest: "Lew shot you down." for a black-out 24 s
## after his ball, the true card 12 s later). "" with neither.
static func put_down_line(by_name: String, gone: bool, late: bool, cause: String) -> String:
	if late and BLACKOUT_WHY.has(cause):
		return "%s You blacked out.%s" % [String(BLACKOUT_WHY[cause]), (" The last hit was %s's ball." % by_name) if by_name != "" else ""]
	if by_name != "":
		return "%s shot you down%s." % [by_name, ", and he's long gone" if gone else ""]
	return ""


## A ball of yours touched your heart (the wound record's hits: `_wound_words`' "It's your heart.").
func hit_heart() -> bool:
	for w: Dictionary in wounds:
		if w.get("doctored", false):
			continue
		for h: Dictionary in w.get("hits", []):
			if String(anatomy.structure(h.get("id", &"")).get(&"organ", "")) == "heart":
				return true
	return false


## The worst thing you came in with, as the doctor tells it, then in the same line what else was
## serious ("" if nothing past a bleed bound up): read from the physiology before `_patch_up` clears it.
## #1975 (the #1966 playtest): the lung was said, the broken back on the retry card wasn't.
func _worst_for_doctor(with_blood := true) -> String:
	var p := physiology
	var found: Array = []  # [the doctor's words, as one more thing]
	# One name for a chest ball, the field's and the doctor's (#2041, the #2027 playtest: "It's your heart." when it hit,
	# "A ball holed your lung." at the doctor's): a ball the field called the heart is the heart here too.
	if hit_heart():
		found.append(["A ball went into your heart. The doctor got it out; he says no man should have lived through it.", "your heart"])
	# The head (#2057, the #2051 playtest: "Hit in the head. It's in your head. Your skull's broken." and the card
	# named only the gut and the leg).
	if hit_in(&"brain") and said_at_hit("in your head"):
		found.append(["A ball went into your head. The doctor got it out; he can't say how you came round.", "your head"])
	elif _skull_broken() and said_at_hit("skull"):
		found.append(["Your skull's broken. The doctor's bound your head.", "your broken skull"])
	# Only what the screen named as it hit you (#2057: "He's seen to the lung and your broken back too" after a
	# heart ball whose line said neither).
	if not p.lung_damage.is_empty() and said_at_hit("lung"):
		found.append(["A ball holed your lung. The doctor's sealed it; every breath tells you where.", "the lung"])
	if p.gut_seconds >= 0.0 and said_at_hit("gut"):
		found.append(["You were gut-shot. The doctor's sewn the gut shut.", "the gut"])
	if p.neck_seconds >= 0.0 and said_at_hit("throat"):
		found.append(["Your throat was torn. The doctor's stitched it.", "the throat"])
	if p.broken.has(&"cervical_spine") and (said_at_hit("neck's broken") or said_at_hit("can't move")):
		found.append(["Your neck's broken. The doctor's braced it.", "your broken neck"])
	var back := (p.broken.has(&"thoracic_spine") or p.broken.has(&"lumbar_spine")) and said_at_hit("back's broken")
	var cord := p.legs_paralysed() and said_at_hit("feel your legs")
	if back:
		# (#1980: "He's seen to your broken back too", then "You can't feel your legs": the cord's said.)
		if cord:
			found.append(["Your back's broken, and the cord in it: you can't feel your legs. The doctor's strapped you to a board.",
					"your broken back"])
		else:
			found.append(["Your back's broken. The doctor's strapped you to a board.", "your broken back"])
	elif cord:
		found.append(["The ball hurt the cord in your back: you can't feel your legs.", "the cord in your back"])
	if with_blood and p.blood_loss() > 0.35:
		found.append(["You came in near bled white. The doctor says another minute and you'd not have.", "the blood you lost"])
	if found.is_empty():
		return ""
	var rest: Array[String] = []
	for f: Array in found.slice(1):
		rest.append(String(f[1]))
	if rest.is_empty():
		return String(found[0][0])
	return "%s He's seen to %s too." % [String(found[0][0]), _and_list(rest)]


## Did a hit line since the doctor last saw you say `part` (#2057)? With no hit line said at all (a fall, a blast, the
## state set by a test), what's on you is all there is to go by: yes.
func said_at_hit(part: String) -> bool:
	if hit_said.is_empty():
		return true
	for w: String in hit_said:
		if w.contains(part):
			return true
	return false


## A ball of yours, not yet doctored, touched `organ` (the wound record's hits).
func hit_in(organ: StringName) -> bool:
	for w: Dictionary in wounds:
		if w.get("doctored", false):
			continue
		for h: Dictionary in w.get("hits", []):
			if StringName(anatomy.structure(h.get("id", &"")).get(&"organ", "")) == organ:
				return true
	return false


func _skull_broken() -> bool:
	for bone: StringName in physiology.broken:
		if String(bone).begins_with("skull"):
			return true
	return false


## What the patching did: every bleed tied off and bound, the belts off, a holed lung sealed, the
## gut sewn, and (as if days of care had gone by) the worst of the shock and pain behind you; a
## killing wound is one you lived through. What stays: broken bones (splinted, not mended), lost
## fingers and limbs, an eye, torn muscle, burnt ears, the scars, and a good deal of blood still
## missing (`WAKE_BLOOD_LOSS`: pale, and the next wound puts you down sooner).
func _patch_up() -> void:
	var p := physiology
	var t := p.tuning
	p.alive = true
	p.cause_of_death = &""
	p.brain_dead = false
	p.neck_seconds = -1.0
	p.gut_seconds = -1.0
	p.lung_damage.clear()
	p.airway_blood = false
	p.concussion = 0.0
	p.oxygen = 1.0
	p.adrenaline = 0.0
	for b in p.bleeds:
		b.clot = 0.0
		b.tourniquet = false
		b.pressure = true
		b.bandaged = true
	p.blood_ml = maxf(p.blood_ml, t.blood_ml * (1.0 - WAKE_BLOOD_LOSS))
	p.burns = minf(p.burns, t.burns_fatal * 0.5)
	p.wound_pain = minf(p.wound_pain, t.pain_disabling * WAKE_PAIN)
	p.pain = p.wound_pain
	for w in wounds:
		w.dressed = true
	# The doctor splints a broken leg (the card said so; #1125: you couldn't stand on it).
	for bone: StringName in p.broken:
		var b := String(bone)
		if b.begins_with("femur_") or b.begins_with("tibia_") or b.begins_with("patella_"):
			p.splinted[b.right(1)] = true
	tending = 0.0
	_start_mending()


## Your mending from here (#1125): how far your blood and pain have to come back from.
func _start_mending() -> void:
	recovering = 0.0
	_mended = false
	_mend_from = {"blood": physiology.blood_ml, "pain": physiology.wound_pain}


## Hurt, not bleeding, awake: you're mending (a wound you bound yourself mends as the doctor's does).
func _hurt_and_bound() -> bool:
	var p := physiology
	if not p.alive or not p.is_conscious() or p.total_bleed_rate() > 0.01:
		return false
	return p.wounds > 0 or not p.broken.is_empty() or p.blood_ml < p.tuning.blood_ml - 1.0 or p.wound_pain > 0.0 or p.burns > 0.0


## Why you're slow, in words, and the line on the screen the first time it is (when you move).
func _tell_slow(legs: bool) -> void:
	var p := physiology
	var why := ""
	if p.legs_paralysed():
		why = "You can't feel your legs: you can only drag yourself."
	elif not legs:
		var broken_leg := false
		for bone: StringName in p.broken:
			var b := String(bone)
			if b.begins_with("femur") or b.begins_with("tibia") or b.begins_with("patella") or b == "pelvis_bone":
				broken_leg = true
		# The hip by its name (#2057, the #2051 playtest: "Your hip's broken." at the hit, then "Your leg's broken").
		var hip := p.broken.has(&"pelvis_bone") and not p.broken.keys().any(func(b: StringName) -> bool:
				return String(b).begins_with("femur") or String(b).begins_with("tibia") or String(b).begins_with("patella"))
		why = ("Your hip's broken: you can only hobble." if hip else "Your leg's broken: you can only hobble.") if broken_leg \
				else "Your leg won't hold you: you can only hobble."
	elif p.shock() > 0.5:
		why = "You're weak from the blood you've lost: you can't go fast."
	elif p.leg_strength() < 0.6:
		why = "Your leg's hurt: you limp."
	slow_why = why
	if why == "":
		_slow_told = ""
	elif why != _slow_told and p.is_conscious() and (not legs or player.get_horizontal_speed() > 0.05):
		# Legs gone, said as they go (#2057, the #2051 playtest: the hobble line 15-103 s after the break, when you
		# first tried to walk); a limp or the weakness, when you move.
		_slow_told = why
		say(why, 3.0)


## Your mending goes by the clock as it runs (a jump of it, a black-out's, comes by hours_passed).
func _mend_by_clock() -> void:
	if _day_cycle == null or not is_instance_valid(_day_cycle):
		return
	var now := float(_day_cycle.day) * 24.0 + float(_day_cycle.time_of_day)
	var d := now - _clock_was if _clock_was >= 0.0 else 0.0
	_clock_was = now
	if d > 0.0 and d < 0.25:
		mend_hours(d)


func _on_hours_passed(hours: float, _why: StringName) -> void:
	mend_hours(hours)


## `hours` more of your mending (the clock running, or jumped).
func mend_hours(hours: float) -> void:
	if recovering < 0.0:
		if not _hurt_and_bound():
			return
		_start_mending()
	if physiology.total_bleed_rate() > 0.01:
		return  # bleeding again (a new wound): it waits till that's stopped
	recovering += hours
	var f := clampf(recovering / RECOVER_HOURS, 0.0, 1.0)
	var p := physiology
	p.blood_ml = maxf(p.blood_ml, lerpf(float(_mend_from.get("blood", p.blood_ml)), p.tuning.blood_ml, f))
	p.wound_pain = minf(p.wound_pain, float(_mend_from.get("pain", p.wound_pain)) * (1.0 - f))
	p.pain = minf(p.pain, maxf(p.wound_pain, 0.0) + 0.05)
	if f >= 0.5 and not _mended:
		_mended = true
		p.mend()
	if f >= 1.0:
		p.heal_all()
		wounds.clear()
		recovering = -1.0
		_mend_from.clear()
		say("You're mended: nothing hurts now.", 4.0)


## The doctor's word on how long (#1980, the #1975 playtest: "you'll be right in a day", then "You can't
## feel your legs: you can only drag yourself"): the cord joins half way through the day's mending
## (`mend_hours`, Physiology.mend), so a man who can't feel his legs is told when they come back.
const DOCTOR_DAY := "The doctor says you'll be right in a day."
const DOCTOR_BAD := "He says to go easy: he'd not have bet on you."


func doctor_says() -> String:
	var p := physiology
	# "Right in a day" only for what's small (#2057, the #2051 playtest: after a heart ball): a wound the doctor
	# names (`_worst_for_doctor`) he doesn't promise you a day for.
	var bad := _worst_for_doctor(false) != ""  # (blood lost isn't a wound: it comes back in the day)
	var back: PackedStringArray = []  # what comes back as the bones knit and the cord joins (mend, half way)
	if p.legs_paralysed():
		back.append("feel your legs")
	var legs := false
	var arms := false
	for bone: StringName in p.broken:
		var b := String(bone)
		legs = legs or b.begins_with("femur") or b.begins_with("tibia") or b.begins_with("patella") or b == "pelvis_bone"
		arms = arms or b.begins_with("humerus") or b.begins_with("radius") or b.begins_with("ulna")
	if legs and not p.legs_paralysed():
		back.append("walk on that leg")
	if arms:
		back.append("hold a gun in that hand")  # (#1980's playtest: "right in a day", then "You can't hold the gun")
	if back.is_empty():
		return DOCTOR_BAD if bad else DOCTOR_DAY
	var what := back[0] if back.size() == 1 else ", ".join(back.slice(0, back.size() - 1)) + " and " + back[-1]
	return "The doctor says you'll %s again in %d hours%s." % [what, roundi(RECOVER_HOURS * 0.5), "" if bad else ", and be right in a day"] \
			+ (" Till then you drag yourself." if p.legs_paralysed() else "") + (" " + DOCTOR_BAD if bad else "")


## What you still carry, in a line ("" if nothing much).
func _what_still_hurts() -> String:
	var p := physiology
	var parts: PackedStringArray = []
	var legs := 0
	var arms := 0
	for bone: StringName in p.broken:
		var b := String(bone)
		if b.begins_with("femur") or b.begins_with("tibia") or b.begins_with("patella") or b == "pelvis_bone":
			legs += 1
		elif b.begins_with("humerus") or b.begins_with("radius") or b.begins_with("ulna"):
			arms += 1
	# The other broken bones the hit line named (#2113, the #2094 playtest: "Your right ribs are broken." at the hit,
	# the card "Everything aches."): by the same words, once each.
	var named: PackedStringArray = []
	for bone: StringName in p.broken:
		var b := String(bone)
		if b.begins_with("femur") or b.begins_with("tibia") or b.begins_with("patella") or b == "pelvis_bone" \
				or b.begins_with("humerus") or b.begins_with("radius") or b.begins_with("ulna") \
				or b.contains("spine") or b.begins_with("skull"):
			continue  # (the legs, arms, back, neck and skull are the doctor's other lines)
		for k: String in BONE_WORDS:
			if b.begins_with(k):
				var w: String = BONE_WORDS[k]
				if said_at_hit(w) and not named.has(w):
					named.append(w)
				break
	if legs > 0:
		parts.append("your leg's splinted")
	if arms > 0:
		parts.append("your arm's in a sling")
	for w: String in named:
		parts.append("your ribs are bound" if w == "ribs" else "your %s's set" % w)
	if not p.lost_fingers.is_empty():
		parts.append("%d finger%s gone" % [p.lost_fingers.size(), "" if p.lost_fingers.size() == 1 else "s"])
	if not p.severed_segments.is_empty():
		parts.append("the stump's dressed")
	if not p.blind.is_empty():
		parts.append("one eye's gone")
	if p.blood_loss() > 0.1:
		parts.append("you're weak from the blood you lost")
	elif p.wounds > 0:
		parts.append("everything aches")
	if parts.is_empty():
		return ""
	var text := ", ".join(parts)
	return text.substr(0, 1).to_upper() + text.substr(1) + "."


## A name to tell you by: a man's own name ("Brody"), what he is ("The storekeeper"), else
## "Somebody"; "" for nobody, or yourself.
const CALLED := {&"outlaw": "The outlaw", &"kid": "The Kid", &"storekeeper": "The storekeeper",
		&"barkeep": "The barkeep", &"widow": "The widow", &"sheriff": "The sheriff", &"doctor": "The doctor", &"colter": "The Colter",
		&"invite_man": "A well-dressed man",
		# (#1879, played blind: "Dying Sheriff" gave his scene away, and "Store Wife", "Town Drunk" read as labels.)
		&"dying_sheriff": "The sheriff", &"wife": "The sheriff's wife", &"store_wife": "The storekeeper's wife",
		&"town_drunk": "The drunk", &"runner": "A townsman", &"section_hand": "The section hand",
		&"loudmouth": "The loudmouth"}


## "Brody", "Brody and Lyle", "Brody, Lyle and the Kid" (a name past the first lower-cased "The").
static func _and_list(names: Array[String]) -> String:
	var ns: Array[String] = []
	for i in names.size():
		ns.append(names[i] if i == 0 or not names[i].begins_with("The ") else "the" + names[i].substr(3))
	if ns.size() == 1:
		return ns[0]
	return ", ".join(ns.slice(0, ns.size() - 1)) + " and " + ns[-1]


func _name_of(who: Node) -> String:
	if who == null or not is_instance_valid(who) or who == player:
		return ""
	if who is HumanBody and (who as HumanBody).person_id != &"":
		var id := (who as HumanBody).person_id
		if TownStrangers.is_one(id):
			return TownStrangers.seen_as(id)  # (you've not had his name, #2279)
		return CALLED.get(id, String(id).capitalize())
	return "Somebody"


## Sat in a chair at a card game's table (#1279: a shout there calls a cheat).
## A scene with a word for you to shout now (in the group `shout_takers`: `shout_words(player)` not ""), or null.
## A pad's button down on any pad.
static func _pad_held(button: JoyButton) -> bool:
	for dev: int in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(dev, button):
			return true
	return false


func _shout_taker() -> Node:
	for n in get_tree().get_nodes_in_group(&"shout_takers"):
		if n.has_method(&"shout_words") and String(n.call(&"shout_words", player)) != "":
			return n
	return null


## The armed man you face that G would call out (PlayerDeeds' `call_out`: within 30 m, 20 degrees, a gun
## on him, awake), or null.
func _armed_faced() -> HumanBody:
	var cam := player.camera
	if cam == null:
		return null
	var fwd := -cam.global_transform.basis.z
	var best: HumanBody = null
	var best_ang := 20.0
	for n: Node in get_tree().get_nodes_in_group(&"people"):
		var h := n as HumanBody
		if h == null or h.held_gun == null or not h.physiology.is_conscious() or h.global_position.distance_to(player.global_position) >= 30.0:
			continue
		var ang := rad_to_deg(fwd.angle_to(h.global_position + Vector3.UP * 1.2 - cam.global_position))
		if ang < best_ang:
			best = h
			best_ang = ang
	return best


func _at_cards() -> bool:
	if player.seat == null or not player.seat.seated():
		return false
	var g := get_tree().get_first_node_in_group(&"card_game") as CardGame
	return g != null and g.chairs.has(player.seat.chair) and g.can_accuse()


## Where you were last hurt and by what, in one plain line from the wound record (#1095: the card
## when you go down): "Boyd's ball. Hit in the head. It's in your head." "" if nothing has.
func down_line() -> String:
	if last_hurt.is_empty():
		return ""
	var words := String(last_hurt.get("words", ""))
	var by: Variant = last_hurt.get("by")
	if last_hurt.get("kind") == &"ball":
		var who := _name_of(by as Node) if by is Node and is_instance_valid(by) else ""
		words = ("%s's ball. %s" % [who, words]) if who != "" and who != "Somebody" else "A ball. %s" % words
	# Gone under long after it (#2057, the #2051 playtest: "Lew's ball. Hit in the shin." for a black-out 28 s on):
	# what put you under, then the last hit.
	if late_down():
		return "%s The last hit: %s" % [String(BLACKOUT_WHY.get(down_cause, "")), words]
	return words


## A black-out this long (s) after the last hit isn't that hit's: `down_line` says what it was.
const LATE_DOWN_S := 5.0


## You went under of something (`down_cause`) long after the last hit, not of the hit.
func late_down() -> bool:
	if _down_late >= 0:
		return _down_late == 1
	return down_cause != "" and last_hurt.has("t") and _throb_t - float(last_hurt.t) > LATE_DOWN_S


## `late_down` as it was when you went under (-1: not under).
var _down_late := -1


## Why you'd be out now: "head" (concussed), "breath", "blood", "pain", or "" (none of those).
func blackout_cause() -> String:
	var p := physiology
	var t := p.tuning
	if p.concussion > 0.0:
		return "head"
	if p.oxygen <= t.faint_oxygen:
		return "breath"
	if p.blood_loss() >= t.unconscious_at_loss:
		return "blood"
	if p.felt_pain() >= t.pain_faint:
		return "pain"
	return ""


## "The pain's too much. You black out."
static func blackout_line(cause: String) -> String:
	var why := String(BLACKOUT_WHY.get(cause, ""))
	return BLACKED_OUT if why == "" else "%s %s" % [why, BLACKED_OUT]


## The pain coming on toward a faint, said once before it (#2057: the black-out came with no warning).
func _pain_near_step() -> void:
	var p := physiology
	var near := p.felt_pain() >= p.tuning.pain_faint * PAIN_NEAR
	if near and not _pain_near_told and p.alive:
		_pain_near_told = true
		say(pain_near_line(), 4.0, false, true)
	elif near and p.alive and p.is_conscious():
		# Kept up (pinned) as long as it's so, to the black-out (#2083, the #2065 playtest: up 1-3 s, 21-27 s before it).
		_show(pain_near_line(), 1.5, false, true)
	elif not near and p.felt_pain() < p.tuning.pain_faint * PAIN_NEAR * 0.8:
		_pain_near_told = false


## Who fired the ball that just hit you (Ballistics' deed, after take_bullet): into the record.
func _on_deed(actor: Node, kind: StringName, target: Node, _at: Vector3) -> void:
	if kind == &"hit" and target == player and last_hurt.get("kind") == &"ball" and last_hurt.get("by") == null:
		last_hurt["by"] = actor


func describe() -> String:
	return "You: blood %d%%, bleeding %.1f ml/s, pain %.2f, adrenaline %.2f, breath %.2f. %s" % [
			roundi((1.0 - physiology.blood_loss()) * 100.0), physiology.total_bleed_rate(),
			physiology.felt_pain(), physiology.adrenaline, physiology.breath_capacity(), _yours(physiology.describe())]


## The physiology's words are a man's from outside ("blood in his throat"): yours are yours (#607).
static func _yours(text: String) -> String:
	var re := RegEx.create_from_string("\\bhis\\b")
	return re.sub(text, "your", true)


## What a save keeps of your own body (SaveGame, #1138): its physiology, your wounds, how far
## you've mended. (You're never saved out cold: a save is a sleep.)
func save_dict() -> Dictionary:
	return {"physiology": physiology.to_dict(), "wounds": HumanBody.plain(wounds), "recovering": recovering,
			"mend_from": HumanBody.plain(_mend_from), "mended": _mended, "last_hurt": HumanBody.plain(last_hurt)}


func load_dict(d: Dictionary) -> void:
	physiology.from_dict(d.physiology)
	wounds.assign((d.wounds as Array).duplicate(true))
	recovering = float(d.recovering)
	_mend_from = (d.mend_from as Dictionary).duplicate(true)
	_mended = bool(d.mended)
	last_hurt = (d.last_hurt as Dictionary).duplicate(true)
	_clock_was = -1.0
	out_cold = 0.0
