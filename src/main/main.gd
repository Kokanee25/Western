extends Node
## Owns the pixel pipeline: the 3D world renders into a SubViewport at the internal resolution (a
## setting, 1280x720 by default, F2 for coarser ones) and is drawn to the window with
## nearest-neighbour scaling; the chunky pixels are the textures' squares, each several screen
## pixels big. Also turns mouse motion into
## look input and handles capturing the mouse.

const VALLEY_SCENE := "res://scenes/valley.tscn"

@onready var game_viewport: SubViewport = $GameViewport
@onready var screen: TextureRect = $Screen
## The options screen (Esc; OptionsPanel, #1443).
var options: OptionsPanel


## The world switch (Settings.world, docs/briefs/valley-plan.md §12 G1): main.tscn holds neither
## world. The old town's street goes in as the scene is instantiated (so a tool that instantiates
## main.tscn finds GameViewport/TestStreet before it's in the tree); the valley's scene goes in as
## it enters the tree. The two never load together, and a valley start never loads the street
## (#1586: it once came in with main.tscn and was freed).
const STREET_SCENE := "res://scenes/test_street.tscn"


func _notification(what: int) -> void:
	if what == NOTIFICATION_SCENE_INSTANTIATED and Settings.world != &"valley":
		_add_street()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		GameQuit.quit(get_tree())


func _add_street() -> void:
	var viewport := get_node(^"GameViewport")
	var street: Node = (load(STREET_SCENE) as PackedScene).instantiate()
	street.name = "TestStreet"
	viewport.add_child(street)
	viewport.move_child(street, 0)


func _enter_tree() -> void:
	var viewport := get_node(^"GameViewport")
	var street := viewport.get_node_or_null(^"TestStreet")
	if Settings.world != &"valley":
		if street == null:  # the world was switched to the town after instantiating
			_add_street()
		return
	if not NativeGuard.require(get_tree()):  # no plugin: one plain line and exit 1, not an out-of-memory first frame (#1328)
		return
	if street:  # instantiated for the town, then switched to the valley
		viewport.remove_child(street)
		street.free()
	var valley: Node = (load(VALLEY_SCENE) as PackedScene).instantiate()
	viewport.add_child(valley)
	viewport.move_child(valley, 0)


func _ready() -> void:
	get_tree().auto_accept_quit = false  # the window's close quits through GameQuit (#435)
	SynthSounds.warm_all()  # every sound made ahead on a worker, so the first shot doesn't freeze
	BlastSounds.warm()  # the dynamite's recordings loaded on a worker too (#596)
	screen.texture = game_viewport.get_texture()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.stretch_mode = TextureRect.STRETCH_SCALE
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var post := ShaderMaterial.new()
	post.shader = preload("res://src/render/pixel_screen.gdshader")
	screen.material = post
	Settings.changed.connect(_apply_settings)
	get_viewport().size_changed.connect(_layout)
	_apply_settings()
	var recorder := BugRecorder.new()  # F12: a bug report with a replayable recording
	recorder.name = "BugRecorder"
	add_child(recorder)
	CrashReports.start(self, recorder)  # the black box, the crash and freeze reports (#624)
	DevBridge.maybe_start(self)  # only with --dev-bridge, in a debug build
	CompanionBrain.maybe_start(self)  # --joe: Joe beside you, the companion (#843)
	var town := Settings.world == &"town"  # the moments and the labs' keys need the old town
	if town:
		Moment.maybe_start(self)  # --moment=NAME: a showcase moment once the town's in (config/moments/)
	SmokeTest.maybe_start(self)  # only with --smoke-test: 30 s of the street, then a verdict
	var play := "res://experiments/gunfight_lab/play.gd"  # Y/X/Z: the three gunmen, played (if the lab's here; the valley's saloon B, #1349)
	if ResourceLoader.exists(play) and (town or Settings.world == &"valley"):
		var node: Node = (load(play) as GDScript).new()
		node.name = "GunfightPlay"
		add_child(node)
	var trains := "res://experiments/train_lab/play.gd"  # 9/0: the train lab's line and cab (if the lab's here)
	if town and ResourceLoader.exists(trains):
		var node: Node = (load(trains) as GDScript).new()
		node.name = "TrainLabPlay"
		add_child(node)
	options = OptionsPanel.new()  # Esc: the options screen (the comfort settings, #1443)
	options.name = "OptionsPanel"
	add_child(options)
	var panel := LookPanel.new()  # N: the live look panel
	panel.name = "LookPanel"
	add_child(panel)
	LookPreset.apply_from_args.call_deferred(get_tree())  # --look=FILE
	var looks := LightLooks.new()  # 8: the light pass's looks, today / A / B / C
	looks.name = "LightLooks"
	add_child(looks)
	var room := RoomLight.new()  # indoor light that knows the building (Settings.room_light: on under the real look, B4)
	room.name = "RoomLight"
	add_child(room)
	var shafts := SunShafts.new()  # dust in the sunlight indoors (#1576; with RoomLight, Settings.sun_dust)
	shafts.name = "SunShafts"
	add_child(shafts)
	var real := RealLook.new()  # the real look (Settings.real_look, docs/briefs/red-dead.md R0; off)
	real.name = "RealLook"
	add_child(real)
	if not DisplayServer.is_touchscreen_available() and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_warm_shaders.call_deferred()


## No stutter (#1624): every shader and effect drawn once behind a black screen before play, so the
## first shot, fire or blast compiles nothing (ShaderWarmup). Only the game itself (the main scene
## run), not a tool that instantiates main.tscn; `-- --no-warmup` skips it (to measure without).
func _warm_shaders() -> void:
	if get_tree().current_scene != self or "--no-warmup" in OS.get_cmdline_user_args():
		return
	var world := game_viewport.get_child(0) as Node3D if game_viewport.get_child_count() > 0 else null
	ShaderWarmup.begin(world, game_viewport.get_camera_3d(), screen)


func _apply_settings() -> void:
	game_viewport.size = Settings.render_size(get_viewport().get_visible_rect().size)
	var post := screen.material as ShaderMaterial
	post.set_shader_parameter(&"shading_enabled", Settings.pixel_shading and not Settings.real_look)
	post.set_shader_parameter(&"finish_soften", Settings.FINISH_SOFTEN if Settings.finish and not Settings.real_look else 0.0)
	post.set_shader_parameter(&"source_size", Vector2(game_viewport.size))
	DepthMosaic.apply(game_viewport.get_camera_3d(), Settings.mosaic_active(), Settings.MOSAIC_K, Settings.MOSAIC_STEPS)
	ProbeMosaic.apply(game_viewport.get_camera_3d(), Settings.probe_active(), Settings.probe_texels, Settings.probe_cell, Settings.probe_bands)
	_layout()


func _layout() -> void:
	if Settings.internal_resolution == Settings.NATIVE:
		var want := Settings.render_size(get_viewport().get_visible_rect().size)
		if game_viewport.size != want:
			game_viewport.size = want
			(screen.material as ShaderMaterial).set_shader_parameter(&"source_size", Vector2(want))
	var rect := fit_rect(get_viewport().get_visible_rect().size, Vector2(game_viewport.size), Settings.integer_scaling)
	screen.position = rect.position
	screen.size = rect.size


## Where the low-res frame goes in the window: as large as fits, same aspect, centred; with
## `integer` only whole-number scales (perfectly even pixels, may letterbox).
static func fit_rect(window: Vector2, source: Vector2, integer: bool) -> Rect2:
	var scale := minf(window.x / source.x, window.y / source.y)
	if integer and scale >= 1.0:
		scale = floorf(scale)
	var size := (source * scale).floor()
	return Rect2(((window - size) * 0.5).floor(), size)


func get_display_scale() -> float:
	return screen.size.x / float(game_viewport.size.x)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var motion := (event as InputEventMouseMotion).screen_relative * Settings.mouse_sensitivity
			var pitch := motion.y if Settings.invert_y else -motion.y
			Events.look_input.emit(Vector2(motion.x, pitch))
	elif event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed(&"release_mouse"):
		# Esc: the mouse freed and the options screen (OptionsPanel); Esc again, back to the game.
		# Not over a menu of its own that Esc shuts (Ride there's: it takes your input while open).
		var player := get_tree().get_first_node_in_group(&"player") as Player
		if options.is_open():
			options.close()
		elif player == null or player.input_enabled:
			options.open()
		else:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event.is_action_pressed(&"debug_resolution"):
		Settings.cycle_internal_resolution()
	elif event.is_action_pressed(&"debug_texel_size"):
		Settings.cycle_texel_density()
	elif event.is_action_pressed(&"debug_pixel_shading"):
		Settings.set_pixel_shading(not Settings.pixel_shading)
	elif event.is_action_pressed(&"debug_tiles"):
		Settings.cycle_tile_look()
	elif event.is_action_pressed(&"debug_mosaic"):
		Settings.set_mosaic(not Settings.mosaic)
	elif event.is_action_pressed(&"debug_quantise") or event.is_action_pressed(&"debug_blocks"):
		_old_look_key(&"debug_blocks" if event.is_action_pressed(&"debug_blocks") else &"debug_quantise")
	elif event.is_action_pressed(&"reset_game"):
		GameReset.reset(get_tree())


## Ctrl+I and Ctrl+M, the quantise-once and surface-blocks looks: each reloads the whole scene (#671).
## Under the real look neither is drawn, and the reload is a second valley built while the first is
## still in memory (#1873: a blind player's M on the GPU pod and the game went down): there they only
## say so. With the real look off (the pixel looks' tests) they work as before.
func _old_look_key(action: StringName) -> void:
	if not old_look_key_reloads():
		var overlay := get_node_or_null(^"DebugOverlay")
		if overlay and overlay.has_method(&"toast"):
			overlay.toast("%s: that look isn't drawn under the real look (no reload)" % ("Ctrl+M" if action == &"debug_blocks" else "Ctrl+I"))
		return
	if action == &"debug_blocks":
		Settings.set_surface_blocks(not Settings.surface_blocks)
	else:
		Settings.set_quantise_once(not Settings.quantise_once)


## Whether Ctrl+I and Ctrl+M do anything now (not under the real look).
static func old_look_key_reloads() -> bool:
	return not Settings.real_look


func _exit_tree() -> void:
	get_tree().auto_accept_quit = true
	SynthSounds.finish_warm()
