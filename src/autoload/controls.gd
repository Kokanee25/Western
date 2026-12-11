extends Node
## Builds the input map in code so every binding lives in one readable place.
## Keyboard + mouse and controller (Xbox names; any SDL-mapped pad works).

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
	# Tap to shove, hold and let go to kick (PlayerShove; the right stick's click, as many shooters
	# put their melee).
	_bind(&"shove", [KEY_E], [JOY_BUTTON_RIGHT_STICK])
	_bind(&"release_mouse", [KEY_ESCAPE], [])
	_bind(&"debug_help", [KEY_F1], [])
	_bind(&"debug_resolution", [KEY_F2], [])
	_bind(&"debug_pixel_shading", [KEY_F6], [])
	_bind(&"debug_aa", [KEY_0], [])  # the real look's anti-aliasing, FSR2 <-> TAA (RealLook, #721)
	_bind(&"debug_texel_size", [KEY_F7], [])
	_bind(&"debug_tiles", [KEY_P], [])
	_bind(&"debug_mosaic", [KEY_O], [])  # the screen mosaic on/off (Settings.mosaic)
	_bind(&"debug_quantise", [KEY_I], [])  # the quantise-once look on/off (Settings.quantise_once)
	_bind(&"debug_blocks", [KEY_M], [])  # the surface-blocks look on/off (Settings.surface_blocks)
	_bind(&"debug_probe_mosaic", [KEY_V], [])  # the probe mosaic trial on/off (Settings.probe_mosaic)
	_bind(&"look_panel", [KEY_N], [])  # the live look panel (LookPanel; controller: Back + Start)
	_bind(&"debug_overlay", [KEY_F3], [JOY_BUTTON_BACK])
	_bind(&"debug_time_scale", [KEY_T], [])  # held / x1 / x30 / x180 (DayCycle.cycle_time_scale)
	_bind(&"debug_hour", [KEY_7], [])  # noon / afternoon / golden hour / night (DayCycle.next_hour_stop)
	_bind(&"light_look", [KEY_8], [])  # the light pass's looks: today / A / B / C (LightLooks)
	_bind(&"reset_game", [KEY_BACKSPACE], [])  # the game back as it started (GameReset)
	_bind(&"debug_teleport", [KEY_F5], [])  # (the pad's d-pad up is the notebook's, #1847)
	_bind(&"debug_traces", [KEY_F8], [])
	_bind(&"debug_xray", [KEY_F10], [])
	# Letters too: in a browser F11 is full screen and F12 opens the developer tools.
	_bind(&"debug_break", [KEY_F11, KEY_K], [])
	_bind(&"debug_ignite", [KEY_L], [])
	_bind(&"bug_report", [KEY_F12], [])  # save a bug report (BugRecorder; controller: Back + Y)
	_bind(&"debug_wound", [KEY_SEMICOLON], [])  # (J is the notebook's, #1847)
	# Harlan's notebook and his watch (Notebook, #1847): J, or the pad's d-pad up.
	_bind(&"notebook", [KEY_J], [JOY_BUTTON_DPAD_UP])
	_bind(&"toggle_gore", [KEY_F4], [])
	# The guns.
	_bind(&"fire", [], [], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]], [MOUSE_BUTTON_LEFT])
	_bind(&"aim", [], [], [[JOY_AXIS_TRIGGER_LEFT, 1.0]], [MOUSE_BUTTON_RIGHT])
	_bind(&"cock", [KEY_Q], [JOY_BUTTON_RIGHT_SHOULDER], [], [MOUSE_BUTTON_WHEEL_DOWN])
	_bind(&"reload", [KEY_R], [JOY_BUTTON_X])
	_bind(&"holster", [KEY_H], [JOY_BUTTON_LEFT_SHOULDER])
	# The Winchester's hammer (#734): eased down to half cock (the safety) or thumbed back to full.
	_bind(&"hammer", [KEY_ALT], [], [], [MOUSE_BUTTON_MIDDLE])
	# What's in your hand: 1 the revolver, 2 the shotgun, 3 dynamite, or the next (wheel up / Y).
	_bind(&"weapon_revolver", [KEY_1], [])
	_bind(&"weapon_shotgun", [KEY_2], [])
	_bind(&"weapon_dynamite", [KEY_3], [])
	_bind(&"weapon_bucket", [KEY_4], [])  # a water bucket (BucketViewmodel): R fills it at a trough
	_bind(&"weapon_plunger", [KEY_5], [])  # the plunger box (PlungerViewmodel): sets off the wired bundles (#647)
	_bind(&"weapon_rifle", [KEY_6], [])  # the Winchester 1873 (Winchester73Viewmodel, #734)
	_bind(&"weapon_next", [], [JOY_BUTTON_Y], [], [MOUSE_BUTTON_WHEEL_UP])
	# Hold to press on your wounds (a belt goes round a bleeding limb after a few seconds).
	_bind(&"tend_wounds", [KEY_B], [JOY_BUTTON_DPAD_DOWN])
	_bind(&"shout", [KEY_G], [JOY_BUTTON_DPAD_LEFT])
	_bind(&"debug_reset_outlaw", [KEY_F9], [JOY_BUTTON_DPAD_RIGHT])
	# Bring the gang into town now (they otherwise ride in after a while).
	_bind(&"debug_gang", [KEY_U], [])
	# The gunfight lab's three gunmen, played (experiments/gunfight_lab/play.gd).
	_bind(&"gunfight_next", [KEY_Y], [])
	_bind(&"gunfight_again", [KEY_X], [])
	_bind(&"gunfight_free", [KEY_Z], [])
	# The player's movement presets, light / middle / heavy (Player.next_movement).
	_bind(&"movement_preset", [KEY_F], [])
	# A lost mission's "try again" (FarmhouseMission): Enter or Start only. Not ui_accept, which is
	# Space and A as well, the jump (issue #668: a jump after the rancher died reset the game).
	_bind(&"mission_retry", [KEY_ENTER, KEY_KP_ENTER], [JOY_BUTTON_START])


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
