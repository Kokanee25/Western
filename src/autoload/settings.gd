extends Node
## Player-facing settings, kept in user://settings.cfg.

signal changed

const PATH := "user://settings.cfg"
## The 3D render at the window's own size: no screen pixels, only the tiles on surfaces (the
## painting's look).
const NATIVE := Vector2i.ZERO
## F2 cycles through these. The first is the default look: native, the window's own size (Sean,
## 2026-10-02, docs/ART_REVIEW.md §8.8: the blocks are the textures' squares on the surfaces, and
## a 1.5x nearest upscale only smeared them); then 1280x720 and down.
const RESOLUTION_PRESETS: Array[Vector2i] = [
	NATIVE, Vector2i(1280, 720), Vector2i(960, 540), Vector2i(640, 360), Vector2i(480, 270), Vector2i(320, 180),
]
## Bumped when the default look changes: a settings file from before keeps the player's choices
## but moves an old default resolution to the new one.
const LOOK_VERSION := 8
## The finish (docs/ART_REVIEW.md §8.7): block edges softened by about a render pixel
## (pixel_screen.gdshader `finish_soften`) and a faint gradient of the real lighting across each
## tile (tiles.gdshaderinc `tile_gradient`). Off by default since the screen mosaic (2026-10-03):
## the softening blurs its block edges.
const FINISH_SOFTEN := 0.5
const FINISH_GRADIENT := 0.3
## The painting's mosaic in screen space (src/render/depth_mosaic.gdshader, DepthMosaic on the
## game camera): the lit frame in blocks of about MOSAIC_K / depth render pixels (3-4 px on a man
## across a table, 2 px far off, at 1280 wide), one colour each, the light in MOSAIC_STEPS tones.
const MOSAIC_K := 5.0
const MOSAIC_STEPS := 14.0
## Mosaic tiles (P cycles): "off" = smooth light; "square" = every texel a tile lit as one colour;
## "ragged" = the same with uneven tile edges, like dabs of paint (src/render/tiles.gdshaderinc).
## The world, people and props all follow it.
const TILE_LOOKS: Array[StringName] = [&"off", &"square", &"ragged"]
## How far a ragged tile's centre wanders, in tiles.
const TILE_RAGGED := 0.3
## The smallest square a texel may draw on screen, in render pixels (tiles.gdshaderinc
## `tile_square`; project.godot's shader global, set from here).
const MIN_SQUARE_PX := 2.0
## The quantise-once look (Pixel-factory's plan A1, 2026-10-03; I toggles, saved; the world is
## rebuilt from the other textures, so the scene reloads): nothing is cut into squares before
## the screen mosaic: tile light off, no minimum square, the factory's paintings laid on smooth
## at four times the texels with no palette (assets/textures/smooth/), the Tripo man's paint
## without squares, and the mosaic averaging each block with the darks kept (dark_weight), soft
## edged, in blocks of QUANTISE_TUNING.block_in render pixels under a roof and block_out in the
## open (the saloon painting's blocks are ~4 px, the street's ~6 at 1280 wide).
## The surface-blocks look (docs/briefs/renderer.md; M toggles, saved, off by default until Sean's
## eye): the blocks are the surfaces' own texels with soft edges (`block_soft` render pixels of
## blend across an edge, tiles.gdshaderinc), the light on them in `light_bands` steps with each
## material's shade tint, no minimum square (distance softens into the mip), and the screen mosaic
## and the finish off. The world's materials take their shader when built, so the scene reloads.
## `--blocks` on the command line turns it on for a run without saving it (the screenshot and
## flicker tools).
## Hard block edges since the bold style (Sean, 2026-10-05): the street painting's squares are
## crisp (0.5 render pixels of blend read as fuzz beside it).
const BLOCK_SOFT := 0.0
## The smallest square a far texel draws under the bold look, in render pixels: far surfaces stay
## blocks, as the painting's do, rather than softening into the mip.
const BOLD_MIN_SQUARE_PX := 4.0
## The bold look's line between boards, in screen pixels (texel_grid.gdshaderinc `seam_px`): the
## street painting draws it a pixel or so wide and dark at any distance.
const BOLD_SEAM_PX := 1.3
## 0: smooth light on the blocks (each block flat, lit at its centre, so the light still steps
## square by square); the judge preferred it to 8 or 12 bands (rings on the table).
const LIGHT_BANDS := 0.0
## Soft texel edges under the probe mosaic (see probe_mosaic below): 2 did no better.
const PROBE_SOFT := 1.0
const QUANTISE_TUNING := {
	"depth_power": 0.5, "soft": 0.5, "average": 1.0, "dark_weight": 2.0,
	"block_in": 4.0, "block_out": 6.0,
}

## Size of the low-resolution 3D render before it is scaled up with hard pixels (NATIVE: the
## window's size).
var internal_resolution := RESOLUTION_PRESETS[0]
## Which of TILE_LOOKS (P).
var tile_look: StringName = &"square"
## Scale by whole numbers only (perfectly even pixels, may letterbox).
var integer_scaling := false
## The finish pass (FINISH_SOFTEN, FINISH_GRADIENT) on.
var finish := false
## The screen mosaic (MOSAIC_K, MOSAIC_STEPS): off by default since 2026-10-06 (Sean: "no
## filters, the look has to be the art": it cut the drawn textures and his face into blotches);
## O still turns it on to compare.
var mosaic := false
## The fire drawn from the simulated flipbooks (FireFlipbook, docs/briefs/fire-look.md "The next
## approach") in place of the drawn fire sheets: on by default since Sean kept them (2026-10-22,
## issue #216: "keep flames for now"); the look panel (N) still turns them off.
var fire_flipbooks := true
## The quantise-once look (QUANTISE_TUNING) on (I).
var quantise_once := false
## The real look (docs/briefs/red-dead.md R0; RealLook, src/render/real_look.gd): the game drawn
## realistically (smooth filtered textures, no texel squares, mosaic or quantising, anti-aliased,
## AgX, SSIL, SDFGI outdoors, relief). The default since Sean's pick (#641, 2026-11-08; a settings
## file from before is moved to it once, look_version 7, and again at 8 for the valley start, G8);
## the look panel (N) turns it off, saved.
## `--real` / `--painted` on the command line for one run, unsaved.
var real_look := true
var surface_blocks := false
## The probe mosaic (src/render/probe_mosaic.gdshader, ProbeMosaic; a trial, V toggles, not saved):
## the frame in blocks fixed to the world by direction from an origin snapped to a grid (texel
## splatting's idea as one pass over the frame), so they stay put when you turn and walk. It
## replaces the screen mosaic while it's on, and wants the quantise-once textures under it (V
## turns those on with it, and the surface blocks off). probe_texels: texels a cube face (384:
## 3.3 px blocks at the saloon shot's lens, 1280x720); probe_cell: metres between origins;
## probe_bands: OKLab light bands (0: smooth light; 14 bands made a block near a band's edge flip
## as you moved: four times the flicker, tools/probe_walk.py stability). Under it the textures'
## texel edges are soft (PROBE_SOFT render pixels of blend) and the frame is multisampled
## (ProbeMosaic.MSAA): it re-reads the frame at each block's middle, and a texel edge or an
## outline that jumps a pixel there makes the whole block jump; the two together took its
## flicker down by a third to two fifths.
var probe_mosaic := false
var probe_texels := 384.0
var probe_cell := 0.5
var probe_bands := 0.0
## Its soft texel edges (PROBE_SOFT; --probe-soft=px on the command line for a trial).
var probe_soft := PROBE_SOFT
## The quantise-once and surface-blocks switches as they were when V turned the probe on.
var _look_before_probe := {}
## Degrees of turn per mouse count.
var mouse_sensitivity := 0.1
## Degrees per second at full stick deflection.
var stick_look_speed := 150.0
## Degrees per pixel of touch drag.
var touch_look_sensitivity := 0.25
var invert_y := false
## Cock the hammer automatically after each shot (an assist; the real thing is off).
var auto_cock := false
## Comfort (C3b, #1443; Sean 2026-11-28): each 0 (off) to 1 (as the game means it). They change what
## the camera and the drawn gun do, never where the ball goes (WeaponViewmodel keeps the shot's line).
## `master_volume`: everything you hear (the Master bus: the game's buses are by place, not by kind,
## so guns and voices have no buses of their own to turn apart). `view_kick`: the view's jolt at a
## shot. `view_bob`: the head's bob, lean and dips as you move. `gun_sway`: the held gun's wander
## as drawn (the ball still goes where the barrel truly points).
const COMFORT := [&"master_volume", &"view_kick", &"view_bob", &"gun_sway"]
var master_volume := 1.0
var view_kick := 1.0
var view_bob := 1.0
var gun_sway := 1.0
## The camera's field of view, degrees vertical (#1851; Sean, 2026-12-11: 60 the standard, a slider
## to try others). 60 is about 91 degrees across at 16:9; it was 75 (108 across), which made people
## look small and far. The guns' aim narrows by a share of it (WeaponViewmodel.AIM_FOV_REFERENCE).
const FOV_DEFAULT := 60.0
const FOV_MIN := 55.0
const FOV_MAX := 90.0
var fov := FOV_DEFAULT
## Pixel shading: banded colour levels and ordered dither on the final frame (F6).
var pixel_shading := false
## Texture pixels per metre (F7); the chunky presets also turn off distance smoothing.
var texels_per_meter := 32.0
## Reduced gore: bad wounds show as dark soaked patches, the body never opens (F4).
var reduced_gore := false
## Tests turn this off so they never touch the player's settings file.
var autosave := true
## The people's pure half of their tick on the worker pool (PeopleTick, more-cores step 4): the same
## game either way. In the settings file ([performance] people_threads, no panel yet); for one run,
## `-- --people-threads=on|off`.
var people_threads := PEOPLE_THREADS
const PEOPLE_THREADS := true
var _people_threads_file := PEOPLE_THREADS
## People far off ticking less often, each tick with the time they missed (PeopleTick's bands,
## more-cores step 4b). In the settings file ([performance] people_bands); for one run,
## `-- --people-bands=on|off`.
var people_bands := PEOPLE_BANDS
const PEOPLE_BANDS := true
var _people_bands_file := PEOPLE_BANDS
## People moved by the library clips (LibraryMotion: CMU motion capture and Uthana's gun moves,
## #529/#539): on in the game since Sean passed them as stand-ins (2026-11-02). Not saved; for one
## run, `-- --library-motion=on|off`, or the dev bridge's `library on|off`.
var library_motion := true
## Indoor light that knows the building (RoomLight, art, #608 part 1): the lamps' bounce, each
## room's own fill, sky through openings and holes, haze that holds the gunsmoke. On for good under
## the real look (docs/briefs/bounce-light.md B4, #1638); off is the before. The painted look never
## has it. Not saved. For one run `-- --room-light=on|off`; the look address `settings.room_light`
## (the screenshots' --variants, the bridge's `set`).
var room_light := true
## The period grade (art, #1746; docs/concept/look-bible/): under the real look, a grade file
## `config/looks/grade_<name>.json` laid over the game's light by LightLooks ("" none). The default is
## A dialled back with its colour kept, "remington_soft" (Sean, 2026-12-10, #1804; A "remington" before, #1758). Not saved. For one run `-- --grade=<name>`; the look address
## `settings.period_grade` (the screenshots' --variants, the bridge's `set`).
var period_grade := DEFAULT_PERIOD_GRADE
const DEFAULT_PERIOD_GRADE := "remington_soft"
## Dust in the sunlight indoors (SunShafts, art, #1576): shafts through the windows and board gaps,
## motes in them. `full`, `low` (fewer motes and steps) or `off`; saved. For one run
## `-- --sun-dust=full|low|off`; the look address `settings.sun_dust`.
const SUN_DUST: Array[StringName] = [&"full", &"low", &"off"]
var sun_dust := &"full"
## Which world the game loads (docs/briefs/valley-plan.md §12, G1): `valley`, the new town
## (config/valley.json, scenes/valley.tscn; ValleyLayout), or `town`, the old Main Street
## (scenes/test_street.tscn). Only one is ever loaded: main.tscn swaps its street for the valley
## before either is in the tree (`main.gd`). G8 (#1098, Sean 2026-11-19): a plain start of the
## game is the valley. A script run (`-s`: the tests, screenshots, goldens, tour, soak, probe,
## benches, all built on the old street) still gets the town unless it asks. Not saved: for one
## run `-- --world=town|valley`; the bridge's `world` switches and reloads.
const WORLDS: Array[StringName] = [&"town", &"valley"]
## Read from the command line as Settings is made, not in `_ready`: the main scene enters the tree
## (and main.gd picks its world) before the autoloads' `_ready`.
var world: StringName = _world_asked()
## Physics on its own thread (more-cores step 6): Jolt's step runs beside the idle frame and the
## draw instead of after the physics ticks. Godot reads it only at start, from `ENGINE_PATH`
## (project.godot's `application/config/project_settings_override`), so this is what this run has
## and `set_physics_thread` is for the next start. Off until Sean has played it; no panel or key.
## `-- --physics-thread=on|off` sets it for the next start.
var physics_thread: bool = ProjectSettings.get_setting("physics/3d/run_on_separate_thread", false)
## The renderer on its own thread (more-cores step 7, Godot's "Separate" thread model): the draw
## runs beside the next frame's ticks instead of after them. Read at start like the physics thread
## (`ENGINE_PATH`, `[rendering] driver/threads/thread_model=2`); this is what this run has, and
## `set_render_thread` is for the next start. Off until Sean has played it; no panel or key.
## `-- --render-thread=on|off` sets it for the next start. A script run (`-s`: the screenshot,
## golden, tour and lab tools read the drawn frame) never takes it from the file: it refuses to
## start (`_refuse_render_thread`); Godot's own `--render-thread separate` on its command line
## asks for it by name (the suite run under it, `perf_bench`).
var render_thread: bool = not RenderingServer.is_on_render_thread()
## Engine settings read at start, before any script runs (Godot's own keys, section by section).
const ENGINE_PATH := "user://engine.cfg"
const THREAD_MODEL_KEY := "rendering/driver/threads/thread_model"
const THREAD_MODEL_SEPARATE := 2


func _ready() -> void:
	# A look for one run, unsaved (the screenshot, flicker and pan tools): --blocks, --quantise-once.
	var args := OS.get_cmdline_user_args()
	if "--blocks" in args or "--quantise-once" in args:
		surface_blocks = "--blocks" in args
		quantise_once = "--quantise-once" in args
		autosave = false
	# The probe mosaic trial for one run (--probe-mosaic [--probe-bands=N]), with the smooth
	# textures it wants.
	if "--probe-mosaic" in args:
		probe_mosaic = true
		quantise_once = true
		surface_blocks = false
		autosave = false
		for a in args:
			if a.begins_with("--probe-bands="):
				probe_bands = float(a.substr(14))
			elif a.begins_with("--probe-soft="):
				probe_soft = float(a.substr(13))
		# A trial: the probe over the game's own squared textures, not the smooth set.
		if "--probe-squares" in args:
			quantise_once = false
	load_from_disk()
	if "--real" in args or "--painted" in args:
		real_look = "--real" in args
		autosave = false
		_apply_quantise()
		_apply_tiles()
	for a in args:
		if a.begins_with("--people-threads="):
			people_threads = a.substr(17) == "on"
		elif a.begins_with("--people-bands="):
			people_bands = a.substr(15) == "on"
		elif a.begins_with("--library-motion="):
			library_motion = a.substr(17) == "on"
		elif a.begins_with("--room-light="):
			room_light = a.substr(13) == "on"
		elif a.begins_with("--grade="):
			period_grade = "" if a.substr(8) == "none" else a.substr(8)
		elif a.begins_with("--sun-dust="):
			set_sun_dust(StringName(a.substr(11)), false)
		elif a.begins_with("--physics-thread="):
			set_physics_thread(a.substr(17) == "on")
		elif a.begins_with("--render-thread="):
			set_render_thread(a.substr(16) == "on")
	_protect_speakers()
	_refuse_render_thread()
	if physics_thread and DisplayServer.get_name() != "headless":
		add_child(SoftBodyDraw.new())


## `-- --world=NAME`, or the valley (a script run: the town).
static func _world_asked() -> StringName:
	var engine_args := OS.get_cmdline_args()
	return world_for(OS.get_cmdline_user_args(), "-s" in engine_args or "--script" in engine_args)


## The world these user arguments ask for; with none, the valley for the game and the town for a
## script run (G8, #1098), but the valley for any `--mission=` but the farmhouse (#1125: the story's
## missions are only in the valley; the farmhouse is in both).
static func world_for(user_args: PackedStringArray, script_run: bool) -> StringName:
	var valley_mission := false
	for a in user_args:
		if a.begins_with("--world="):
			var w := StringName(a.substr(8))
			if w in WORLDS:
				return w
			push_error("Settings: no world %s (town or valley)" % w)
		elif a.begins_with("--mission=") and a != "--mission=farmhouse":
			valley_mission = true
	return &"town" if script_run and not valley_mission else &"valley"


## The world the next load builds (the running scene keeps what it has: reload it to change).
## False, and nothing changed, for a name that isn't one.
func set_world(w: StringName) -> bool:
	if not w in WORLDS:
		return false
	world = w
	return true


## Physics on its own thread from the next start on (`ENGINE_PATH`); this run keeps what it has.
func set_physics_thread(on: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(ENGINE_PATH)
	cfg.set_value("physics", "3d/run_on_separate_thread", on)
	cfg.save(ENGINE_PATH)
	print("Physics thread %s from the next start (this run: %s)" % ["on" if on else "off", "on" if physics_thread else "off"])


## The renderer on its own thread from the next start on (`ENGINE_PATH`); this run keeps what it has.
func set_render_thread(on: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(ENGINE_PATH)
	# Godot's keys: 1 is "Safe" (drawn on the main thread, the default), 2 "Separate".
	cfg.set_value("rendering", "driver/threads/thread_model", THREAD_MODEL_SEPARATE if on else 1)
	cfg.save(ENGINE_PATH)
	print("Render thread %s from the next start (this run: %s)" % ["on" if on else "off", "on" if render_thread else "off"])


## A script run (`-s`) that got the render thread from `ENGINE_PATH` quits at once. The tools
## await `frame_post_draw` and read the viewport's texture: with the thread, Godot posts that signal
## a frame late (deferred from the render thread) and the read waits for the frame drawing then,
## so the image isn't the frame the tool set up. Godot's `--render-thread separate` on the command
## line leaves the project setting alone, so a run that asks for the thread by name goes on.
func _refuse_render_thread() -> void:
	if not render_thread or not ("-s" in OS.get_cmdline_args() or "--script" in OS.get_cmdline_args()):
		return
	if int(ProjectSettings.get_setting(THREAD_MODEL_KEY, 1)) != THREAD_MODEL_SEPARATE:
		return
	push_error("The render thread is on in %s (Settings.render_thread): the tools read the drawn frame and need it off. "
			% ProjectSettings.globalize_path(ENGINE_PATH)
			+ "Run with Godot's --render-thread safe, or ask for the thread by name with --render-thread separate.")
	get_tree().quit(1)


## The master output never clips and carries no sub-bass: a hard limiter just under full scale,
## and a cut below ~40 Hz (nothing small can play it anyway). Loud, deep moments (the shotgun, a
## building coming down) at full scale made a monitor's built-in speakers drop out and blank the
## screen with them.
func _protect_speakers() -> void:
	var master := AudioServer.get_bus_index(&"Master")
	for i in AudioServer.get_bus_effect_count(master):
		if AudioServer.get_bus_effect(master, i) is AudioEffectHardLimiter:
			return
	var cut := AudioEffectHighPassFilter.new()
	cut.cutoff_hz = 40.0
	AudioServer.add_bus_effect(master, cut)
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.5
	limiter.pre_gain_db = -3.0
	AudioServer.add_bus_effect(master, limiter)


func reset_to_defaults() -> void:
	internal_resolution = RESOLUTION_PRESETS[0]
	integer_scaling = false
	finish = false
	mosaic = false
	mouse_sensitivity = 0.1
	stick_look_speed = 150.0
	touch_look_sensitivity = 0.25
	invert_y = false
	for k: StringName in COMFORT:
		set(k, 1.0)
	fov = FOV_DEFAULT
	_apply_volume()
	pixel_shading = false
	texels_per_meter = 32.0
	reduced_gore = false
	tile_look = &"square"
	quantise_once = false
	surface_blocks = false
	real_look = true
	probe_mosaic = false
	probe_texels = 384.0
	probe_cell = 0.5
	probe_bands = 0.0
	probe_soft = PROBE_SOFT
	_look_before_probe = {}
	_apply_quantise()
	_apply_texels()
	_apply_tiles()
	changed.emit()


## `path`: tests read a file of their own, never the player's.
func load_from_disk(path := PATH) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		# No file (a first run, CI, the tools): the look the command line asked for still takes
		# its shaders and textures (--blocks, --quantise-once and --probe-mosaic only set switches).
		_apply_quantise()
		_apply_texels()
		_apply_tiles()
		return
	internal_resolution = cfg.get_value("video", "internal_resolution", internal_resolution)
	var look_version := int(cfg.get_value("video", "look_version", 1))
	integer_scaling = cfg.get_value("video", "integer_scaling", integer_scaling)
	mouse_sensitivity = cfg.get_value("controls", "mouse_sensitivity", mouse_sensitivity)
	stick_look_speed = cfg.get_value("controls", "stick_look_speed", stick_look_speed)
	touch_look_sensitivity = cfg.get_value("controls", "touch_look_sensitivity", touch_look_sensitivity)
	invert_y = cfg.get_value("controls", "invert_y", invert_y)
	for k: StringName in COMFORT:
		set(k, clampf(float(cfg.get_value("comfort", String(k), get(k))), 0.0, 1.0))
	fov = clampf(float(cfg.get_value("video", "fov", fov)), FOV_MIN, FOV_MAX)
	_apply_volume()
	pixel_shading = cfg.get_value("video", "pixel_shading", pixel_shading)
	texels_per_meter = cfg.get_value("video", "texels_per_meter", texels_per_meter)
	# Each step moves only what was the default then (2: 1280x720 and 64 texels; 3: 32 texels,
	# the painting's square size, 2026-10-02; 4: native).
	if look_version < 2 and internal_resolution == Vector2i(640, 360):
		internal_resolution = Vector2i(1280, 720)
	if look_version < 4 and internal_resolution == Vector2i(1280, 720):
		internal_resolution = NATIVE
	finish = cfg.get_value("video", "finish", finish)
	mosaic = cfg.get_value("video", "mosaic", mosaic)
	# A new key: the old "fire_flipbooks" was saved off with every setting while off was the default.
	set_fire_flipbooks(bool(cfg.get_value("video", "flipbook_fire", fire_flipbooks)), false)
	# 5: the screen mosaic, and the finish's softening (the default till then) off under it.
	if look_version < 5:
		finish = false
		mosaic = true
	# 6: no screen filter (the mosaic off), whatever was saved.
	if look_version < 6:
		mosaic = false
	if (look_version < 2 and is_equal_approx(texels_per_meter, 40.0)) \
			or (look_version < 3 and is_equal_approx(texels_per_meter, 64.0)):
		texels_per_meter = PixelArt.DENSITY_PRESETS[0][0]
	reduced_gore = cfg.get_value("content", "reduced_gore", reduced_gore)
	_people_threads_file = bool(cfg.get_value("performance", "people_threads", PEOPLE_THREADS))
	people_threads = _people_threads_file
	_people_bands_file = bool(cfg.get_value("performance", "people_bands", PEOPLE_BANDS))
	people_bands = _people_bands_file
	tile_look = StringName(cfg.get_value("video", "tile_look", tile_look))
	if not tile_look in TILE_LOOKS:
		tile_look = &"square"
	# A look asked for on the command line wins over the file's.
	var asked := OS.get_cmdline_user_args()
	if not ("--blocks" in asked or "--quantise-once" in asked or "--probe-mosaic" in asked):
		quantise_once = cfg.get_value("video", "quantise_once", quantise_once)
		surface_blocks = cfg.get_value("video", "surface_blocks", surface_blocks)
	real_look = bool(cfg.get_value("video", "real_look", real_look))
	set_sun_dust(StringName(cfg.get_value("video", "sun_dust", String(sun_dust))), false)
	# 7: the real look the default (#641): saved off while the painted look was the default.
	if look_version < 7:
		real_look = true
	# 8: the plain start goes to the valley under the real look and its sky (G8, #1098, Sean
	# 2026-11-19): a file that had it off is moved back on once.
	if look_version < 8:
		real_look = true
	_apply_quantise()
	_apply_texels()
	_apply_tiles()
	changed.emit()


func save_to_disk(path := PATH) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "internal_resolution", internal_resolution)
	cfg.set_value("video", "look_version", LOOK_VERSION)
	cfg.set_value("video", "integer_scaling", integer_scaling)
	cfg.set_value("video", "finish", finish)
	cfg.set_value("video", "mosaic", mosaic)
	cfg.set_value("video", "flipbook_fire", fire_flipbooks)
	cfg.set_value("video", "pixel_shading", pixel_shading)
	cfg.set_value("video", "texels_per_meter", texels_per_meter)
	cfg.set_value("video", "tile_look", String(tile_look))
	cfg.set_value("video", "quantise_once", quantise_once)
	cfg.set_value("video", "surface_blocks", surface_blocks)
	cfg.set_value("video", "real_look", real_look)
	cfg.set_value("video", "sun_dust", String(sun_dust))
	cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("controls", "stick_look_speed", stick_look_speed)
	cfg.set_value("controls", "touch_look_sensitivity", touch_look_sensitivity)
	cfg.set_value("controls", "invert_y", invert_y)
	for k: StringName in COMFORT:
		cfg.set_value("comfort", String(k), get(k))
	cfg.set_value("video", "fov", fov)
	cfg.set_value("content", "reduced_gore", reduced_gore)
	cfg.set_value("performance", "people_threads", _people_threads_file)
	cfg.set_value("performance", "people_bands", _people_bands_file)
	cfg.save(path)


func set_internal_resolution(resolution: Vector2i) -> void:
	internal_resolution = NATIVE if resolution == NATIVE else Vector2i(maxi(resolution.x, 64), maxi(resolution.y, 36))
	_changed()


## The size the 3D actually renders at in a window this big.
func render_size(window: Vector2) -> Vector2i:
	if internal_resolution == NATIVE:
		return Vector2i(maxi(int(window.x), 64), maxi(int(window.y), 36))
	return internal_resolution


func cycle_internal_resolution() -> void:
	var i := RESOLUTION_PRESETS.find(internal_resolution)
	set_internal_resolution(RESOLUTION_PRESETS[(i + 1) % RESOLUTION_PRESETS.size()])


func set_integer_scaling(on: bool) -> void:
	integer_scaling = on
	_changed()


func set_finish(on: bool) -> void:
	finish = on
	_apply_tiles()
	_changed()


func set_mosaic(on: bool) -> void:
	mosaic = on
	_changed()


## The real look on or off (RealLook follows on its next frame, no reload: the world's shaders are
## recompiled, the viewport and environment changed and put back). The texel grid's squares,
## ragged tiles, seams and the screen mosaic are off under it.
func set_real_look(on: bool) -> void:
	real_look = on
	_apply_quantise()
	_apply_tiles()
	_changed()


## RoomLight on or off (it follows on its next frame). Not saved.
func set_room_light(on: bool) -> void:
	room_light = on


## The period grade by name ("" none): LightLooks re-picks the light at once. Not saved.
func set_period_grade(grade: String) -> void:
	period_grade = "" if grade == "none" else grade
	if is_inside_tree():
		LightLooks.regrade(get_tree())
	changed.emit()


## Dust in the sunlight indoors: full, low or off (SunShafts follows on its next frame).
func set_sun_dust(level: StringName, save := true) -> void:
	sun_dust = level if level in SUN_DUST else &"full"
	if save:
		_changed()


## The simulated fire's flipbooks on or off (FireFX.flipbooks; burning members change over as
## FireFX next refreshes them). Loaded by path: naming FireFX here would compile the fire's
## scripts with this autoload.
func set_fire_flipbooks(on: bool, save := true) -> void:
	fire_flipbooks = on
	load("res://src/fire/fire_fx.gd").flipbooks = on
	if save:
		_changed()


## V: the probe mosaic trial on or off. It looks as meant over the quantise-once textures and
## not over the surface blocks, so turning it on turns those on and these off (the scene reloads);
## off puts back the look you had before it (so V, M and neither can be compared in turn).
func set_probe_mosaic(on: bool) -> void:
	if on == probe_mosaic:
		_changed()
		return
	probe_mosaic = on
	if on:
		_look_before_probe = {"quantise_once": quantise_once, "surface_blocks": surface_blocks}
		if surface_blocks or not quantise_once:
			surface_blocks = false
			set_quantise_once(true)
			return
	elif not _look_before_probe.is_empty():
		var was := _look_before_probe
		_look_before_probe = {}
		if was["quantise_once"] != quantise_once or was["surface_blocks"] != surface_blocks:
			surface_blocks = was["surface_blocks"]
			set_quantise_once(was["quantise_once"])
			return
	_apply_tiles()
	_changed()


## Whether the probe mosaic is drawn: the trial's setting, unless the surface-blocks look is on.
func probe_active() -> bool:
	return probe_mosaic and not surface_blocks and not real_look


## Whether the screen mosaic is drawn: the setting, unless the surface-blocks look is on (it has
## no screen pass) or the probe mosaic trial is (it takes the screen mosaic's place).
func mosaic_active() -> bool:
	return mosaic and not surface_blocks and not probe_active() and not real_look


func cycle_texel_density() -> void:
	var presets := PixelArt.DENSITY_PRESETS
	var i := 0
	for j in presets.size():
		if is_equal_approx(presets[j][0], texels_per_meter):
			i = j
	texels_per_meter = presets[(i + 1) % presets.size()][0]
	_apply_texels()
	_changed()


## One line describing the current look, e.g. "1280×720 · texels 32/m smoothed · tiles square · shading off".
func look_description() -> String:
	var res := "native" if internal_resolution == NATIVE else "%d×%d" % [internal_resolution.x, internal_resolution.y]
	return "%s · texels %d/m %s · tiles %s · mosaic %s · finish %s · shading %s%s" % [res, int(texels_per_meter),
			"smoothed" if PixelArt.use_mipmaps else "crisp", tile_look, "on" if mosaic_active() else "off", "on" if finish else "off",
			"on" if pixel_shading else "off", (" · quantise once" if quantise_once else "") + (" · surface blocks" if surface_blocks else "")
			+ (" · real" if real_look else "")] \
			+ (" · probe mosaic %d texels, %.2f m" % [int(probe_texels), probe_cell] if probe_active() else "")


func set_tile_look(look: StringName) -> void:
	tile_look = look if look in TILE_LOOKS else &"square"
	_apply_tiles()
	_changed()


func cycle_tile_look() -> void:
	set_tile_look(TILE_LOOKS[(TILE_LOOKS.find(tile_look) + 1) % TILE_LOOKS.size()])


## The shader globals every tiled material reads (src/render/tiles.gdshaderinc) for this look.
func tile_globals() -> Dictionary:
	if real_look:
		# The real look: none of the texel grid's own drawing (the shaders' REAL_LOOK paths do the rest).
		return {&"tile_light": 0.0, &"tile_ragged": 0.0, &"tile_gradient": 0.0, &"min_square_px": 0.0,
				&"block_soft": 0.0, &"light_bands": 0.0, &"seam_px": 0.0}
	return {&"tile_light": 1.0 if surface_blocks else (0.0 if tile_look == &"off" or quantise_once else 1.0),
			&"tile_ragged": TILE_RAGGED if tile_look == &"ragged" and not surface_blocks else 0.0,
			&"tile_gradient": FINISH_GRADIENT if finish and not surface_blocks else 0.0,
			&"min_square_px": BOLD_MIN_SQUARE_PX if surface_blocks else 0.0 if quantise_once else MIN_SQUARE_PX,
			&"block_soft": BLOCK_SOFT if surface_blocks else (probe_soft if probe_active() else 0.0),
			&"light_bands": LIGHT_BANDS if surface_blocks else 0.0,
			&"seam_px": BOLD_SEAM_PX if surface_blocks else 0.0}


## The tile globals for the look in force, set now (RealLook, as it turns on and off).
func apply_tile_globals() -> void:
	_apply_tiles()


func _apply_tiles() -> void:
	var g := tile_globals()
	for k: StringName in g:
		RenderingServer.global_shader_parameter_set(k, g[k])


func _apply_texels() -> void:
	var mip := true
	for p in PixelArt.DENSITY_PRESETS:
		if is_equal_approx(p[0], texels_per_meter):
			mip = p[1]
	# The smooth set has four times the texels (reduce.py SMOOTH_TEXELS): laid at four times the
	# density, the paintings cover the same metres.
	# The bold set (M) is cut at PixelArt.BOLD_TEXELS a metre and laid at it, crisp.
	if surface_blocks:
		PixelArt.set_density(PixelArt.BOLD_TEXELS, false)
		return
	PixelArt.set_density(texels_per_meter * (4.0 if quantise_once else 1.0), mip)


## I: the quantise-once look on or off. The world's materials take their textures when they are
## built, so the running scene reloads (a few seconds; you start again at the spawn).
func set_quantise_once(on: bool) -> void:
	quantise_once = on
	_apply_quantise()
	_apply_texels()
	_apply_tiles()
	_changed()
	if is_inside_tree() and get_tree().current_scene != null:
		GameReset.reload_scene(get_tree(), "the look's reload")  # (#671)


## M: the surface-blocks look on or off; the scene reloads (the materials take their shader when
## they are built).
func set_surface_blocks(on: bool) -> void:
	surface_blocks = on
	_apply_quantise()
	_apply_texels()
	_apply_tiles()
	_changed()
	if is_inside_tree() and get_tree().current_scene != null:
		GameReset.reload_scene(get_tree(), "the look's reload")  # (#671)


## What the look sets before any material is built: the smooth texture sets and the mosaic's knobs.
func _apply_quantise() -> void:
	PixelArt.reset_for_look()
	PixelArt.blocks = surface_blocks
	PixelArt.bold = surface_blocks
	PixelArt.smooth = quantise_once
	PixelArt.real = real_look
	PeopleBodies.smooth_paint = quantise_once
	DepthMosaic.tuning = QUANTISE_TUNING.duplicate() if quantise_once else {}


## Set one of the comfort dials (`COMFORT`), 0..1; saved.
func set_comfort(key: StringName, value: float) -> void:
	assert(key in COMFORT, "not a comfort setting: %s" % key)
	set(key, clampf(value, 0.0, 1.0))
	if key == &"master_volume":
		_apply_volume()
	_changed()


## Set the field of view (degrees vertical, FOV_MIN..FOV_MAX); saved. The player's camera follows.
func set_fov(degrees: float) -> void:
	fov = clampf(degrees, FOV_MIN, FOV_MAX)
	_changed()


## Degrees across for a vertical field of view at a screen's aspect (width / height).
static func fov_across(vertical: float, aspect := 16.0 / 9.0) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(vertical) * 0.5) * aspect))


## The master volume on the Master bus (0: muted).
func _apply_volume() -> void:
	var master := AudioServer.get_bus_index(&"Master")
	AudioServer.set_bus_mute(master, master_volume <= 0.001)
	AudioServer.set_bus_volume_db(master, linear_to_db(maxf(master_volume, 0.001)))


func set_reduced_gore(on: bool) -> void:
	reduced_gore = on
	_changed()


func set_pixel_shading(on: bool) -> void:
	pixel_shading = on
	_changed()


func _changed() -> void:
	if autosave:
		save_to_disk()
	changed.emit()
