class_name PlayerSleep
extends Node
## Sleeping in a bed (#1148, saving step 2; DESIGN.md §3: the game is saved only when you sleep in a
## bed; docs/briefs/saving.md). E at a bed (any node in the group `beds`: a spec building's use point
## with `use: sleep` is put there by SpecBuilding, so the doctor's cot, the jail's bunk and saloon B's
## lodgers' beds all are, and Harlan's once his cabin's spec has one) fades the screen out, ends the
## day, and in the dark: the clock on to the next dawn (`DayCycle.pass_hours`: blood and floor marks
## dry, each hour and midnight announced, so the town's news goes overnight and the folk are where
## their day puts them), the hours told to everything that heals or calms by them
## (`Events.hours_passed`, &"sleep": your wounds mend by them, PlayerWounds; a townsman's run on),
## then the save, taken AFTER the night (you wake at dawn: a load puts you there, getting up by the
## bed), then the fade back in.
##
## Refused, with a line on screen saying why (`why_not`): bleeding; a man by the collar or a seat;
## a hostile man about who could shoot you (an outlaw on his feet, Joe turned) or shooting close by
## in the last half minute (yours too); a scene in play (a Moment not done: nobody sleeps in the middle of one).
## In the group `claims_use`, so E at a bed isn't a shove.

signal slept(result: Dictionary)
## Time let pass awake (pass_time): how long and why (&"wait", &"bath").
signal passed(hours: float, why: StringName)

var player: Player
## The save slot a sleep writes (the title card's Continue reads it).
var slot := "slot1"
## Asleep now (the fade and the night).
var sleeping := false
## The last sleep's {"slept": hours, "day", "hour", "error", "capture_ms", "write_ms", "bytes"}.
var last := {}
## What the last sleep saved (the dictionary written): the tests compare a load against it.
var last_capture := {}
## The last refusal's reason ("" if the last E at a bed slept).
var refused := ""

## You wake at this hour (the sun's up a little after 6 with the arc's lift: DayCycleConfig).
const WAKE_HOUR := 6.0
## Asleep less than this (h), you sleep through to the dawn after (you can't lie down at 05:40 to
## save and be up at 06:00: a sleep is a night).
const LEAST_HOURS := 1.0
## Up less than this (h) from a night's sleep, E at the bed is a second press, not a second night (`too_soon`).
const UP_H := 1.0
## A bed within this of you (m, flat), and its height within BED_DY of your feet's.
const REACH_M := 1.9
const BED_DY := 1.3
## Facing it within this (degrees), unless you're right by it.
const VIEW_DEG := 75.0
## No sleep with a hostile man within this (m) on his feet, or a shot fired within it in SHOT_S.
const DANGER_M := 60.0
const SHOT_S := 30.0
## The fade out and in (s), and the dark between (frames: the town placed by its day, then saved).
const FADE_S := 0.7
const DARK_FRAMES := 12

var _t := 0.0
var _shot_at := -INF
var _near: Node3D
const OFFER := "E: sleep till morning (saves the game)"
## Z sat (#1850): by day the time goes to this hour (the evening: the card game's on from 19:30, the
## notebook's `tonight`); from WAIT_FROM_H. Evening or night, an hour.
const EVENING_H := 19.5
const WAIT_FROM_H := 5.0
var _line: Label
## The last line shown over the dark (pass_time's `during`), for the tests.
var last_line := ""
var _sat_told_day := -1
const LOOK_EVERY := 0.25
var _look_t := 0.0
var _layer: CanvasLayer
var _black: ColorRect


func _ready() -> void:
	add_to_group(&"claims_use")
	Events.shot_fired.connect(_on_shot)


func _on_shot(origin: Vector3, _dir: Vector3, shooter: Node) -> void:
	# Yours too (the playtest, #1148: shot a man and slept seven seconds on): nobody lies down with the
	# gun still warm.
	if player == null or not player.is_inside_tree():
		return
	if origin.distance_to(player.global_position) < DANGER_M:
		_shot_at = _t


## The bed you're at (by it and facing it), or null.
func bed_here() -> Node3D:
	if player == null or not player.is_inside_tree() or player.is_crawling or player.ladder != null:
		return null
	var fwd := player.get_forward()
	fwd.y = 0.0
	fwd = fwd.normalized()
	var best: Node3D = null
	var best_d := INF
	for n: Node in player.get_tree().get_nodes_in_group(&"beds"):
		var bed := n as Node3D
		if bed == null or not bed.is_inside_tree():
			continue
		var to := bed.global_position - player.global_position
		if absf(to.y) > BED_DY:
			continue
		to.y = 0.0
		var d := to.length()
		if d > REACH_M or d >= best_d:
			continue
		if d > 0.6 and rad_to_deg(fwd.angle_to(to)) > VIEW_DEG:
			continue
		best = bed
		best_d = d
	if best == null:
		return null
	# A man down by you or by the collar has E first (PlayerCarry), then a free chair (the doctor's
	# bedside chair) or your own seat.
	if player.carry != null and (player.carry.carrying() or player.carry.near_man() != null):
		return null
	if player.seat != null and (player.seat.seated() or player.seat.chair_here() != null):
		return null
	return best


## Why you can't sleep now ("" if you can).
func why_not() -> String:
	if player == null or player.wounds == null:
		return "no one to sleep"
	var w := player.wounds
	if not w.physiology.alive or w.out_cold > 0.0:
		return "out cold"
	if player.seat != null and player.seat.seated():
		return "Get up out of the chair first."
	if player.carry != null and player.carry.carrying():
		return "Put him down first."
	if w.physiology.total_bleed_rate() > 0.01:
		return "You're bleeding: bind it before you lie down."
	if _t - _shot_at < SHOT_S:
		return "Not with shooting this close."
	var foe := _hostile_near()
	if foe != "":
		return "Not with %s about." % foe
	for m: Node in player.get_tree().get_nodes_in_group(&"moment"):
		if m is Moment and not (m as Moment).done and m.is_inside_tree():
			return "Not now: there's something going on."
	return ""


## `_hostile_near`, for the rest of the player (the Colt's hurried reload).
func hostile_near() -> String:
	return _hostile_near()


## Who'd shoot you, on his feet within DANGER_M ("" if nobody): an outlaw not down or given up, Joe turned.
func _hostile_near() -> String:
	for n: Node in player.get_tree().get_nodes_in_group(&"people"):
		var man := n as HumanBody
		if man == null or not man.is_inside_tree() or not man.physiology.alive or not man.physiology.is_conscious():
			continue
		if man.global_position.distance_to(player.global_position) > DANGER_M:
			continue
		var brain := man.get_node_or_null(^"Brain")
		if brain is OutlawBrain:
			var mood: int = (brain as OutlawBrain).mood
			if mood in [OutlawBrain.Mood.SURRENDERED, OutlawBrain.Mood.DOWN, OutlawBrain.Mood.DEAD]:
				continue
			if brain is CompanionBrain:
				if (brain as CompanionBrain).turned:
					return "Joe turned on you"
				continue
			var ob := brain as OutlawBrain
			if ob.target == player or (ob.relations != null and ob.relations.stance(player) >= Relations.Stance.THREAT):
				return "armed men after you"
	return ""


func claims_use(p: Player) -> bool:
	return p == player and (sleeping or bed_here() != null)


func _physics_process(delta: float) -> void:
	_t += delta
	if player == null or sleeping:
		return
	_wait_step()
	var pressed := player.input_enabled and Input.is_action_just_pressed(&"interact")
	# Looked for a few times a second (and on E), not every tick.
	_look_t -= delta
	if _look_t > 0.0 and not pressed:
		return
	_look_t = LOOK_EVERY
	var here := bed_here()
	_near = here
	# Offered only when you could (#1531: the cabin's bed said so all through the standoff; E there still says why
	# not), and up for as long as E would do it (#1879, as the doors' #1985: told once for 2 s, the words were gone
	# or still up after a step had taken you off the bed, and in the dark E did nothing, twice).
	if here != null and not pressed and player.wounds and player.input_enabled and why_not() == "" and too_soon() == "" and not scene_has_e():
		player.wounds.hint(OFFER, LOOK_EVERY + 0.15)
	if here != null and pressed and not scene_has_e():
		refused = too_soon()
		if refused != "" and why_not() == "":
			player.wounds.say(refused, 2.5)
			return
		sleep(here)


## Why E at a bed wouldn't be a night ("" if it would, #1879): another press as you get up at six, or the
## burying's morning, and the sleep would run to the dawn after with the day gone unseen. (`sleep()` itself
## still goes: the tools and tests sleep days through.)
func too_soon() -> String:
	var clock := player.get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	if clock == null:
		return ""
	var h := clock.time_of_day
	if last.get("day", -1) == clock.day and not last.get("woken", false) and h - float(last.get("hour", h)) < UP_H:
		return "You're only just up."
	var folk := player.get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
	if folk != null and String(folk.daybook.wait_stop(clock.day, h, hours_to_dawn(h)).get("till", "")).contains("burying"):
		return "Not this morning: they're burying the sheriff."
	return ""


## A scene's E here (#2016: the sheriff's hold by Doc's spare cot; E said "Not now: there's something
## going on." over the hold the scene took): the bed says nothing.
func scene_has_e() -> bool:
	for n: Node in player.get_tree().get_nodes_in_group(&"claims_use"):
		if n is Moment and not (n as Moment).done and n.has_method(&"claims_use") \
				and n.get_method_argument_count(&"claims_use") == 1 and bool(n.call(&"claims_use", player)):
			return true
	return false


## Sat in a chair (#1850): Z lets the time pass; said once a day as you sit, when it could.
func _wait_step() -> void:
	if player.seat == null or not player.seat.seated():
		return
	if InputMap.has_action(&"pass_time") and player.input_enabled and Input.is_action_just_pressed(&"pass_time"):
		pass_time_from_seat()
		return
	if player.seat.last != &"sat" or player.wounds == null:
		return
	var clock := player.get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	if clock and clock.day != _sat_told_day and hours_to_pass(clock.time_of_day) > 0.0 and why_not_wait() == "":
		if player.wounds.hint("Z: let the time pass till %s" % wait_now(clock).till, 3.0):
			_sat_told_day = clock.day


## Hours from `hour` to the next wake (at least LEAST_HOURS).
static func hours_to_dawn(hour: float) -> float:
	var h := fposmod(WAKE_HOUR - hour, 24.0)
	if h < LEAST_HOURS:
		h += 24.0
	return h


## Lie down in `bed` (or the one you're at) and sleep till dawn, then save. False, with the reason on
## screen and in `refused`, if you can't. Awaitable: it returns once you're up again.
func sleep(bed: Node3D = null) -> bool:
	if sleeping:
		return false
	if bed == null:
		bed = bed_here()
	refused = "no bed here" if bed == null else why_not()
	if refused != "":
		if bed != null and player.wounds and refused != "out cold":
			player.wounds.say(refused, 2.5)
		return false
	sleeping = true
	var stood := player.global_transform
	var was_input := player.input_enabled
	player.input_enabled = false
	player.velocity = Vector3.ZERO
	if player.weapon:
		player.weapon.put_away()  # you wake standing, guns away (the brief)
	await _fade(1.0)
	var clock := player.get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	var hours := hours_to_dawn(clock.time_of_day) if clock else 8.0
	# (Asleep in the jail with a man's friends on their way to it: they wake you, and the night's not over, #2292.)
	var till := _woken_in(stood.origin)
	var woken := till >= 0.0 and till < hours
	if woken:
		hours = till
	if clock:
		clock.pass_hours(hours)
		clock.apply_visuals()
	# Who died in the night (a hurt man bled out while you slept): said when you wake.
	var died: Array[String] = []
	var on_died := func(who: Node, _cause: StringName) -> void:
		var n := player.wounds._name_of(who) if player.wounds else ""
		if n != "" and not n in died:
			died.append(n)
	Events.person_died.connect(on_died)
	# A hurt man indoors whose wounds kill him in the night (ValleyFolk.kept, #1154).
	var folk := player.get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
	var on_died_in := func(_id: StringName, n: String) -> void:
		if n != "" and not n in died:
			died.append(n)
	if folk:
		folk.died_indoors.connect(on_died_in)
	Events.hours_passed.emit(hours, &"sleep")
	# The town where its day has it at dawn (ValleyFolk looks at the clock twice a second; now).
	if folk:
		folk._look = 0.0
	for i in DARK_FRAMES:
		player.global_transform = stood
		player.velocity = Vector3.ZERO
		await player.get_tree().physics_frame
	Events.person_died.disconnect(on_died)
	if folk and is_instance_valid(folk):
		folk.died_indoors.disconnect(on_died_in)
	# Up by the bed where you lay down, and the save taken: you wake at dawn.
	player.global_transform = stood
	player.velocity = Vector3.ZERO
	if woken:
		last = {"slept": hours, "day": clock.day if clock else 0, "hour": clock.time_of_day if clock else 0.0, "woken": true}
		await _fade(0.0)
		player.input_enabled = was_input
		sleeping = false
		if player.wounds:
			player.wounds.say("Something wakes you. There's somebody outside.", 5.0)
		return true
	var u := Time.get_ticks_usec()
	last_capture = SaveGame.capture(player.get_tree())
	var c := Time.get_ticks_usec()
	var err := SaveGame.write(last_capture, slot)
	var wt := Time.get_ticks_usec()
	last = {"slept": hours, "day": clock.day if clock else 0, "hour": clock.time_of_day if clock else 0.0,
			"error": err, "capture_ms": (c - u) / 1000.0, "write_ms": (wt - c) / 1000.0,
			"bytes": FileAccess.get_file_as_bytes(SaveGame.path_of(slot)).size() if err == OK else 0}
	var line := "You sleep till dawn. %s, %s." % [Calendar.date_text(int(last.day)) if clock else "", clock.get_clock_text() if clock else ""]
	line += " Saved." if err == OK else " (The save failed: %s.)" % SaveGame.last_error
	if not died.is_empty():
		line += "\n%s died in the night." % " and ".join(died)
	last["died"] = died
	await _fade(0.0)
	player.input_enabled = was_input
	sleeping = false
	if player.wounds:
		player.wounds.say(line, 4.0)
	slept.emit(last)
	return true


## Hours till somebody comes to the jail you're lying in (StrangersNight), -1 if nobody will.
func _woken_in(at: Vector3) -> float:
	var folk := player.get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
	return folk.happen.strangers.night.wakes_in_h(at) if folk != null and folk.happen != null else -1.0


## Time let pass awake (#1850): sat in a chair, Z lets the day go by till evening (`pass_time_from_seat`);
## the barber's bath an hour (DayOne). The screen dark, `during` shown a line at a time over it (what you
## hear meanwhile), the clock on `hours` (the town placed by its day, as a sleep's), no save; you're where
## you were, sat or stood. False if a sleep or another pass is under way.
func pass_time(hours: float, why: StringName, during: Array = [], line_s := 3.4) -> bool:
	if sleeping or hours <= 0.0:
		return false
	sleeping = true
	var stood := player.global_transform
	var was_input := player.input_enabled
	player.input_enabled = false
	player.velocity = Vector3.ZERO
	await _fade(1.0)
	for line: Variant in during:
		_show_line(String(line))
		var w := 0.0
		while w < line_s:
			await player.get_tree().process_frame
			w += player.get_process_delta_time()
	_show_line("")
	var clock := player.get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	if clock:
		clock.pass_hours(hours)
		clock.apply_visuals()
	Events.hours_passed.emit(hours, why)
	var folk := player.get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
	if folk:
		folk._look = 0.0
	for i in DARK_FRAMES:
		player.global_transform = stood
		player.velocity = Vector3.ZERO
		await player.get_tree().physics_frame
	player.global_transform = stood
	player.velocity = Vector3.ZERO
	await _fade(0.0)
	player.input_enabled = was_input
	sleeping = false
	passed.emit(hours, why)
	return true


## Hours from `hour` to the evening (EVENING_H); 0 if it's evening or night already (the time's let
## pass only by day: never over the card table, the murder's hour or a sleep's night).
static func hours_to_pass(hour: float) -> float:
	if hour >= WAIT_FROM_H and hour < EVENING_H - 0.25:
		return EVENING_H - hour
	return 0.0


## What Z would let pass now: {hours, till}: till evening, or the story's next thing if it comes first
## (FolkDayBook.wait_stop, #1879: the burying, Doc's man).
func wait_now(clock: DayCycle) -> Dictionary:
	var h := hours_to_pass(clock.time_of_day if clock else 12.0)
	var folk := player.get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
	var stop := folk.daybook.wait_stop(clock.day, clock.time_of_day, h) if folk != null and clock != null else {}
	if stop.is_empty():
		return {"hours": h, "till": "evening"}
	return {"hours": minf(h, float(stop.ahead)), "till": String(stop.till) if String(stop.till) != "" else "evening"}


## Why the time can't be let pass now ("" if it can): sat, and nothing going on (as a sleep's).
func why_not_wait() -> String:
	if player == null or player.seat == null or not player.seat.seated():
		return "Sit down first."
	if not player.seat.holds.is_empty():
		return "Not now."
	var clock := player.get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	if clock and hours_to_pass(clock.time_of_day) <= 0.0:
		return "It's evening already."
	if clock and float(wait_now(clock).hours) <= 0.05:
		return "Not now: there's somewhere to be."
	if player.wounds and player.wounds.physiology.total_bleed_rate() > 0.01:
		return "You're bleeding."
	if _t - _shot_at < SHOT_S:
		return "Not with shooting this close."
	if _hostile_near() != "":
		return "Not now."
	for m: Node in player.get_tree().get_nodes_in_group(&"moment"):
		if m is Moment and not (m as Moment).done and m.is_inside_tree():
			return "Not now: there's something going on."
	return ""


## Z sat in a chair: the time let pass (till evening by day, else an hour). False with the reason said.
func pass_time_from_seat() -> bool:
	refused = why_not_wait()
	if refused != "":
		if player.wounds:
			player.wounds.say(refused, 2.0)
		return false
	var clock := player.get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	var h := float(wait_now(clock).hours)
	var ok: bool = await pass_time(h, &"wait")
	if ok and player.wounds and clock:
		player.wounds.say("You let the time go by. %s." % clock.get_clock_text(), 3.0)
	return ok


func _show_line(text: String) -> void:
	if _line == null:
		_line = Label.new()
		_line.set_anchors_preset(Control.PRESET_FULL_RECT)
		_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_line.add_theme_font_size_override(&"font_size", 22)
		_line.add_theme_color_override(&"font_color", Color(0.86, 0.82, 0.74))
		_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(_line)
	_line.text = text
	last_line = text


## The screen to black (1) or back (0) over FADE_S.
func _fade(to: float) -> void:
	if _layer == null:
		_layer = CanvasLayer.new()
		_layer.layer = 95
		add_child(_layer)
		_black = ColorRect.new()
		_black.color = Color(0, 0, 0, 0)
		_black.set_anchors_preset(Control.PRESET_FULL_RECT)
		_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(_black)
	var from := _black.color.a
	var t := 0.0
	while t < FADE_S:
		await player.get_tree().process_frame
		t += player.get_process_delta_time()
		_black.color.a = lerpf(from, to, clampf(t / FADE_S, 0.0, 1.0))
	_black.color.a = to


func report() -> Dictionary:
	var bed := bed_here()
	return {"at_bed": String(bed.name) if bed else "", "why_not": why_not() if bed else "",
			"sleeping": sleeping, "refused": refused, "last": last.duplicate()}
