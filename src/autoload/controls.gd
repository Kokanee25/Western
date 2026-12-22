extends Node
## Builds the input map in code so every binding lives in one readable place.
## Keyboard + mouse and controller (Xbox names; any SDL-mapped pad works).
## One key, one verb (#1868, Sean 2026-12-11): E only interacts, F kicks, V shoves, Tab (or mouse 4)
## held looks toward the last loud sound you couldn't see (PlayerNoiseLook). The test keys that were
## letters are Ctrl + the same letter (`_debug`), so a player never hits one by accident.

const STICK_DEADZONE := 0.2


func _ready() -> void:
	_bind(&"move_forward", [KEY_W, KEY_UP], [], [[JOY_AXIS_LEFT_Y, -1.0]])
	_bind(&"move_back", [KEY_S, KEY_DOWN], [], [[JOY_AXIS_LEFT_Y, 1.0]])
	_bind(&"move_left", [KEY_A, KEY_LEFT], [], [[JOY_AXIS_LEFT_X, -1.0]])
	_bind(&"move_right", [KEY_D, KEY_RIGHT], [], [[JOY_AXIS_LEFT_X, 1.0]])
	_bind(&"look_left", [], [], [[JOY_AXIS_RIGHT_X, -1.0]])
	_bind(&"look_right", [], [], [[JOY_AXIS_RIGHT_X, 1.0]])
	_bind(&"look_up", [], [], [[JOY_AXIS_RIGHT_Y, -1.0]])
	_bind(&"look_down", [], [], [[JOY_AXIS_RIGHT_Y, 1.0]])
	_bind(&"jump", [KEY_SPACE], [JOY_BUTTON_A])
	# Hold to run (Shift) or click the left stick to run until you stop.
	_bind(&"run", [KEY_SHIFT], [])
	_bind(&"run_toggle", [], [JOY_BUTTON_LEFT_STICK])
	# Hold to crouch (Ctrl) or toggle (C, B button).
	_bind(&"crouch", [KEY_CTRL], [])
	_bind(&"crouch_toggle", [KEY_C], [JOY_BUTTON_B])
	# E: use what's in front of you (pick up, press, carry, knock, sit, open, talk): nothing else. Held
	# only where the prompt says so ("Hold E: press on the wound"). The pad's X (Square).
	_bind(&"interact", [KEY_E], [JOY_BUTTON_X])
	# Your feet and hands (PlayerShove): F a front kick (the right stick's click, where many shooters put
	# their melee), V a two-handed shove (the left shoulder).
	_bind(&"kick", [KEY_F], [JOY_BUTTON_RIGHT_STICK])
	_bind(&"shove", [KEY_V], [JOY_BUTTON_LEFT_SHOULDER])
	# Held: the view eases toward the last loud sound you couldn't see (PlayerNoiseLook). Never on its
	# own. The pad's d-pad right.
	_bind(&"look_noise", [KEY_TAB], [JOY_BUTTON_DPAD_RIGHT], [], [MOUSE_BUTTON_XBUTTON1])
	_bind(&"release_mouse", [KEY_ESCAPE], [])
	_bind(&"debug_help", [KEY_F1], [])
	_debug(&"debug_resolution", KEY_F2, false)
	_debug(&"debug_pixel_shading", KEY_F6, false)
	_debug(&"debug_aa", KEY_0)  # the real look's anti-aliasing, FSR2 <-> TAA (RealLook, #721)
	_debug(&"debug_texel_size", KEY_F7, false)
	_debug(&"debug_tiles", KEY_P)
	_debug(&"debug_mosaic", KEY_O)  # the screen mosaic on/off (Settings.mosaic)
	_debug(&"debug_quantise", KEY_I)  # the quantise-once look on/off (Settings.quantise_once)
	_debug(&"debug_blocks", KEY_M)  # the surface-blocks look on/off (Settings.surface_blocks)
	_debug(&"look_panel", KEY_N)  # the live look panel (LookPanel; controller: Back + Start)
	_debug(&"debug_overlay", KEY_F3, false)  # (the pad's Back is the next gun and the holster since #1868)
	_debug(&"debug_time_scale", KEY_T)  # held / x1 / x30 / x180 (DayCycle.cycle_time_scale)
	_debug(&"debug_hour", KEY_7)  # noon / afternoon / golden hour / night (DayCycle.next_hour_stop)
	_debug(&"light_look", KEY_8)  # the light pass's looks: today / A / B / C (LightLooks)
	_debug(&"reset_game", KEY_BACKSPACE)  # the game back as it started (GameReset)
	_debug(&"debug_teleport", KEY_F5, false)  # (the pad's d-pad up is the notebook's, #1847)
	_debug(&"debug_traces", KEY_F8, false)
	_debug(&"debug_xray", KEY_F10, false)
	_debug(&"debug_break", KEY_F11, false)
	_debug(&"debug_break", KEY_K)
	_debug(&"debug_ignite", KEY_L)
	_bind(&"bug_report", [KEY_F12], [])  # save a bug report (BugRecorder; controller: Back + Y)
	_debug(&"debug_wound", KEY_SEMICOLON)  # (J is the notebook's, #1847)
	# Harlan's notebook and his watch (Notebook, #1847): J, or the pad's d-pad up.
	_bind(&"notebook", [KEY_J], [JOY_BUTTON_DPAD_UP])
	_bind(&"pass_time", [KEY_Z], [])  # sat in a chair: the time let pass till evening (PlayerSleep, #1850)
	_bind(&"toggle_gore", [KEY_F4], [])
	# The guns.
	_bind(&"fire", [], [], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]], [MOUSE_BUTTON_LEFT])
	_bind(&"aim", [], [], [[JOY_AXIS_TRIGGER_LEFT, 1.0]], [MOUSE_BUTTON_RIGHT])
	_bind(&"cock", [KEY_Q], [JOY_BUTTON_RIGHT_SHOULDER], [], [MOUSE_BUTTON_WHEEL_DOWN])
	# (The pad's X is interact's since #1868: reload is Y, holster and the next gun are on Back.)
	_bind(&"reload", [KEY_R], [JOY_BUTTON_Y])
	_bind(&"holster", [KEY_H], [])
	# The Winchester's hammer (#734): eased down to half cock (the safety) or thumbed back to full.
	_bind(&"hammer", [KEY_ALT], [], [], [MOUSE_BUTTON_MIDDLE])
	# What's in your hand: 1 the revolver, 2 the shotgun, 3 dynamite, or the next (wheel up / Y).
	_bind(&"weapon_revolver", [KEY_1], [])
	_bind(&"weapon_shotgun", [KEY_2], [])
	_bind(&"weapon_dynamite", [KEY_3], [])
	_bind(&"weapon_bucket", [KEY_4], [])  # a water bucket (BucketViewmodel): R fills it at a trough
	_bind(&"weapon_plunger", [KEY_5], [])  # the plunger box (PlungerViewmodel): sets off the wired bundles (#647)
	_bind(&"weapon_rifle", [KEY_6], [])  # the Winchester 1873 (Winchester73Viewmodel, #734)
	_bind(&"weapon_next", [], [], [], [MOUSE_BUTTON_WHEEL_UP])
	# Hold to press on your wounds (a belt goes round a bleeding limb after a few seconds).
	_bind(&"tend_wounds", [KEY_B], [JOY_BUTTON_DPAD_DOWN])
	_bind(&"shout", [KEY_G], [JOY_BUTTON_DPAD_LEFT])
	# The quick word (#2038, QuickWord): T says one short line for the moment ("Leave it.", "Break it up."...);
	# a second tap swaps it. On the pad it's G's d-pad left, when there's trouble in reach (one button, one verb).
	_bind(&"quick_word", [KEY_T], [])
	_debug(&"debug_reset_outlaw", KEY_F9, false)
	# Bring the gang into town now (they otherwise ride in after a while).
	_debug(&"debug_gang", KEY_U)
	# The gunfight lab's three gunmen, played (experiments/gunfight_lab/play.gd).
	_debug(&"gunfight_next", KEY_Y)
	_debug(&"gunfight_again", KEY_X)
	_debug(&"gunfight_free", KEY_Z)
	# The player's movement presets, light / middle / heavy (Player.next_movement; was F till #1868).
	_debug(&"movement_preset", KEY_9)
	# Round 4's four unarmed movements, blind numbered 1-4 (LocoExperiment, #1961).
	_debug(&"loco_round4", KEY_6)
	# The weather with `try weather` on: a storm, a dust storm, the creek in flood, clear (TryWeather, #1825).
	_debug(&"weather_next", KEY_7)
	# The weather with `try weather` on: a storm, a dust storm, the creek in flood, clear (TryWeather, #1825).
	_debug(&"weather_next", KEY_COMMA)
	# A lost mission's "try again" (FarmhouseMission): Enter or Start only. Not ui_accept, which is
	# Space and A as well, the jump (issue #668: a jump after the rancher died reset the game).
	_bind(&"mission_retry", [KEY_ENTER, KEY_KP_ENTER], [JOY_BUTTON_START])


## The pad's Back (View) button: a tap the next gun, held past this (s) the holster. Neither when
## another button went down while it was held (Back + Y a bug report, Back + Start the look panel).
const BACK_HOLD_S := 0.35
var _back_down := -1.0
var _back_chorded := false


func _input(event: InputEvent) -> void:
	var b := event as InputEventJoypadButton
	if b == null:
		return
	if b.button_index != JOY_BUTTON_BACK:
		if b.pressed and _back_down >= 0.0:
			_back_chorded = true
		return
	if b.pressed:
		_back_down = Time.get_ticks_msec() / 1000.0
		_back_chorded = false
	elif _back_down >= 0.0:
		var held := Time.get_ticks_msec() / 1000.0 - _back_down
		_back_down = -1.0
		if not _back_chorded:
			_tap(&"holster" if held >= BACK_HOLD_S else &"weapon_next")


## A press of `action` for one physics tick, as if its key had been tapped.
func _tap(action: StringName) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)


## Whether the test keys are bound (#1873: a blind player hunting for a map pressed M and the game
## went down): in a debug build; in a release build only when asked for (`--test-keys`, or the
## options' "Test keys" box, kept in TEST_KEYS_FILE: Sean's own testing on PC). Off, the actions are
## there (the code asks after them) with no key on them, so no test key does anything.
static var debug_keys := OS.is_debug_build() or "--test-keys" in OS.get_cmdline_user_args() or _saved_test_keys()
const TEST_KEYS_FILE := "user://controls.cfg"


static func _saved_test_keys() -> bool:
	var cfg := ConfigFile.new()
	return cfg.load(TEST_KEYS_FILE) == OK and bool(cfg.get_value("keys", "test_keys", false))


## The options' box: the test keys on or off, kept for the next run.
func save_test_keys(on: bool) -> void:
	set_debug_keys(on)
	var cfg := ConfigFile.new()
	cfg.load(TEST_KEYS_FILE)
	cfg.set_value("keys", "test_keys", on)
	cfg.save(TEST_KEYS_FILE)
## Every test key bound: [action, key, ctrl].
var _debug_binds: Array = []


## A test key: Ctrl + `key` (Ctrl is crouch's too: a test key crouches you for a moment); `ctrl`
## false for the F keys. Bound only with `debug_keys`.
func _debug(action: StringName, key: Key, ctrl := true) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, STICK_DEADZONE)
	_debug_binds.append([action, key, ctrl])
	if debug_keys:
		InputMap.action_add_event(action, _debug_event(key, ctrl))


func _debug_event(key: Key, ctrl: bool) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.ctrl_pressed = ctrl
	return ev


## The test keys on or off (a release build's are off from the start; the tests turn them off to
## see a release build's keys).
func set_debug_keys(on: bool) -> void:
	debug_keys = on
	for b: Array in _debug_binds:
		var ev := _debug_event(b[1], b[2])
		if InputMap.action_has_event(b[0], ev):
			InputMap.action_erase_event(b[0], ev)
		if on:
			InputMap.action_add_event(b[0], ev)


## The test keys' actions (each has a key only in a debug build).
func debug_actions() -> Array[StringName]:
	var out: Array[StringName] = []
	for b: Array in _debug_binds:
		if not b[0] in out:
			out.append(b[0])
	return out


func _bind(action: StringName, keys: Array, buttons: Array, axes: Array = [], mouse: Array = []) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, STICK_DEADZONE)
	for key in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(action, ev)
	for button in buttons:
		var ev := InputEventJoypadButton.new()
		ev.button_index = button
		InputMap.action_add_event(action, ev)
	for m in mouse:
		var ev := InputEventMouseButton.new()
		ev.button_index = m
		InputMap.action_add_event(action, ev)
	for axis in axes:
		var ev := InputEventJoypadMotion.new()
		ev.axis = axis[0]
		ev.axis_value = axis[1]
		InputMap.action_add_event(action, ev)
