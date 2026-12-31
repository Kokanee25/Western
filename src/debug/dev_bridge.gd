class_name DevBridge
extends Node
## Drive the running game from outside (docs/briefs/review-tools.md "The dev bridge"): a session,
## a script or the playtest agent sends one command a line and gets one JSON line back. Only in
## a debug build started with `--dev-bridge` (after `--` on Godot's command line); never in an
## exported release. Listens on 127.0.0.1:`--bridge-port=` (8737), and runs `--bridge-script=FILE`
## (one command a line, # comments) first. `tools/bridge.py` is the client; the commands are in
## HELP. Commands run one at a time in the order they came; one that takes game time (wait, walk,
## press) answers when it's done.

const PORT := 8737
const HELP := {
	"ping": "ping -> {ok}",
	"help": "help -> every command",
	"screenshot": "screenshot PATH -> the window as you see it, PNG",
	"camera": "camera X Y Z [TX TY TZ] [FOV] | camera player -> a free camera there looking at T, or back to your eyes",
	"goto": "goto X Y Z [YAW] | goto PLACE -> stand there (feet), facing YAW degrees (0 = north, -Z)",
	"look": "look TX TY TZ | look PERSON [PART] | look PLACE -> turn to face a point, a person (his chest, or PART: head, abdomen, pelvis, upper_arm_l...) or a place (eye height); at a person it says what stands in the line (and whether a ball goes through it) and which of him you can see",
	"ride": "ride [PLACE] -> \"ride there\" (#1120) from the tied horse you're at, as E and the list do: the fade, the clock on, you by your horse at PLACE's rail; answers the ride (or why not). Alone: what's offered from here and why not (goto horse_PLACE: by the horse there)",
	"turn": "turn DEGREES [PITCH] -> turn right by DEGREES, pitch up by PITCH",
	"walk": "walk X Z [run] | walk PLACE [run] | walk SPOT [run] | walk PERSON [run] -> walk there (SPOT: a folk spot, e.g. saloon_porch; `saloon_room`: the town's saloon room (`saloon` is its door); PERSON: within a shove's reach, facing his chest) (to a place or a point it routes round buildings, furniture and posts by the places, steps aside when caught; stops if stuck 4 s). It lets go in time to stop there and answers once you've stopped. A walk keeps your crouch; a run stands you up from it, as the run key does",
	"key": "key NAME [SECONDS] -> a keyboard key down and up (E, F12, Ctrl+8, Ctrl+Backspace...: Godot's key names; the test keys are Ctrl + a letter or digit since #1868), as typed: for the keys no action names (the labs')",
	"crawl": "crawl [on|off] -> down flat and crawl (as holding C), or back up when there's room; no word: on",
	"press": "press ACTION [SECONDS] -> hold an input action (fire, aim, cock, reload, holster, jump, crouch_toggle, shout, weapon_revolver...) then let go",
	"hold": "hold ACTION [STRENGTH] -> press without letting go (release lets go); STRENGTH 0..1 a part-pushed stick (a jog: move_forward 0.7 with run)",
	"loco_preset": "loco_preset NAME -> a locomotion experiment's dials (experiments/locomotion/presets/NAME.json: player, loco) for this run (#1961)",
	"loco_at": "loco_at -> where you are, your speed and your steps now (a film's route checked, #1961)",
	"loco": "loco [DIAL VALUE] -> a locomotion dial (config/locomotion.tres, e.g. arms_jog 0) set for this run; no words: every dial",
	"tend": "tend [PERSON] [SECONDS] -> press on a man's wound: crouch by him, look at where he bleeds worst and hold E (default 4 s; the nearest bleeding man within 3 m with none named). Answers his bleeding before and after",
	"release": "release [ACTION] -> let go of a held action (all of them with none named)",
	"shoot": "shoot [N] -> cock and fire the gun in hand N times (as the keys do)",
	"weapon": "weapon revolver|shotgun|rifle|dynamite|bucket|plunger|none -> take that out (none: put it away)",
	"shove": "shove -> a shove, as its key (V) does; answers what it did (a man, a prop, a wall, a miss)",
	"kick": "kick -> a kick, as its key (F) does; answers what it did",
	"wait": "wait SECONDS -> let game time pass",
	"time": "time HOUR -> set the clock",
	"building_point": "building_point ID X Y Z -> a point in a spec building's own space (its id contains ID) in the world's (for `camera`)",
	"wear_gain": "wear_gain G D S -> the wear layers 4-6 drawn this strong on every building (grime, damp, soot; #1556)",
	"wear_debug": "wear_debug N -> the buildings' wear layers in false colour (0 off, 1 all, 2 feet, 3 by a wall, 4 damp, 5 soot, 6 openings, 7 dust, 8 bands, 9 use; #1631)",
	"weather": "weather [storm|dust|clear|strike|flash] [in=H] [hours=H] [hard=0..1] [m=M] -> the weather (`try weather` on, #1825): bring a storm or a dust storm on (breaking `in` game hours from now, minus: under way), take what's planned away, a stroke on the town now, or a flash `m` metres off toward the peaks; answers what the sky's doing, the ford, the strikes and what's planned",
	"try": "try [NAME on|off] -> a try-out switch (Try, #2091: fps, doorkick, walks; ChatGPT's system in the game's place); answers every switch",
	"library": "library on|off -> people moved by the library clips (Settings.library_motion, LibraryMotion; issue #529); answers what each man near is on",
	"clock": "clock SCALE|on|off -> time runs at SCALE (1 = 45 min a day), or stops",
	"slow": "slow F -> the whole game runs at F of its speed (Engine.time_scale; 0.25 a quarter-speed film, 1 back; #1914)",
	"set": "set ADDRESS VALUE -> a look value (settings.X, global.X, env.X, day.X, hour; see LookPreset)",
	"get": "get ADDRESS -> read one",
	"preset": "preset FILE -> apply a look preset (JSON)",
	"spawn": "spawn outlaw|townsman X Y Z [YAW] -> a person there",
	"fall": "fall X Y Z [SPEED] [YAW] -> a man limp, lying flat there (his length along YAW), thrown down at SPEED m/s (3.5): a man falling onto something (#1921)",
	"cracks": "cracks X Y Z [R] -> the wood within R m (0.8) that's cracked: each member's cracks, split its length or not, its dress torn; the structures there; the card tables near, broken or not (#1954), and the chairs within R + 0.5 (#1962)",
	"gang": "gang -> the three riders come in from the west on their day",
	"fight": "fight [NAME] -> the gang (or one man) turn on you, as if you'd shot at them",
	"dynamite": "dynamite X Y Z [FUSE] [STICKS] -> a lit stick there (a bundle of STICKS)",
	"bundle": "bundle X Y Z [STICKS] -> a bundle set there, wired to the plunger (held by the piece within 0.4 m, else on the ground)",
	"plunge": "plunge [SPREAD] -> the plunger pushed home: every wired bundle goes (SPREAD physics ticks apart; default the dial)",
	"ignite": "ignite [X Y Z] -> set fire to the timber nearest the point (or what you look at)",
	"smoke": "smoke [X Y Z] -> each building's smoke (SmokeField): its box, how much, the thickest cell, drawn or not; with a point, how thick it is there",
	"read": "read frame|player|people|look|places|counts|fetch|news|regard|screen [N]|all -> what's going on (screen: only what a player can read now, ScreenText: each card, prompt, subtitle and HUD line with when it came up and how long it has been up, the words in the world in view and big enough to read, and the last N gone (20) with how long each stayed, `short` if that was under a reading's time, and what overlapped it; fetch: the valley's runners for help, the doctor's calls; news: TownNews' records and each man's version; regard: each man's opinions of Harlan and band, what they showed, the barks said; room: the saloon's mood and bits; folk: each valley person's state, block, spot and book)",
	"events": "events [N] -> the last N things that happened (shots, words, hits, deaths...)",
	"moment": "moment NAME [key=value...] -> start a showcase moment (config/moments/NAME.json; animated=0: pose to pose, hour=H); one running is taken back first",
	"moment_result": "moment_result [wait [S]] -> what the moment has done (wait: once it's over, up to S s, 40); a mission's too (the sheriff: -- --mission=sheriff)",
	"story": "story [clear] -> the story's facts so far (StoryState: sheriff.care ...); clear forgets them",
	"band": "band [hush] -> the band (#799, Band): its state, tune, clock and each part's gain, bus, place and man; hush stops it as a shot would",
	"sit": "sit [n|e|s|w] -> E by a free kit chair, as the key does (sits you in it); with a compass letter, put by that chair of the valley's card table first (#766; sat elsewhere, up and over to it); refused, why (taken, knocked over, crawling..., #1678)",
	"stand": "stand -> E sat: up out of the chair (something holding you there: says why)",
	"drink": "drink [bar|buy whiskey|beer|bottle|round|take|sip [N]|set|drop] -> #1292: bar: stood at the valley's bar facing the barkeep; buy: ask him (as E/G there); take: E at the glass he set you (looked at); sip: fire N times, waiting for each; set: E with it in hand; drop: let it fall; none: the report",
	"purse": "purse [CENTS] -> what's in Harlan's pocket (#1292); with CENTS, set it",
	"sleep": "sleep [bed] -> E at a bed (#1148, PlayerSleep): sleep till dawn and save to slot1. With `bed`: put by the nearest bed first. Answers the night (hours, day, hour, the save's size and time) or why it was refused",
	"save": "save [SLOT] -> save now without sleeping (SaveGame.save; default slot1): its size and time",
	"load": "load [SLOT] -> the game reloaded with that save on it (as Continue): answers, then the scene reloads; `state` after shows it",
	"continue": "continue -> the start's Continue (the save in slot1 loaded, as Enter on the card)",
	"newgame": "newgame -> the start's card answered with a new game (Space): the old save is kept",
	"saves": "saves [SLOT] -> the slot's head (day, hour, when written), the last load's report",
	"cards": "cards [wait N | guests | lift on|off | call | fold | raise [N] | mark S.. | draw [S..] | turn [S] | cheat [off] | accuse [MAN]] -> the card game at the valley's table (CardGame): its state, the hand, who's in, stacks, wins; wait: till N more hands are done (up to 180 s); sat there (#1294): lift your cards to read, call or check, fold, raise by N, mark slots 0-4 to throw at your draw, draw (the marked, or the slots given); turn: wait up to S s (30) for your bet or your draw; cheat: the cheat key held (#1483: off the bottom on your deal, a palm at your draw) till `cheat off`; accuse: G sat here, faced at MAN (else whoever you face), calls him a cheat: his answer (#1678); guests: stand-ins of the roster's card players (no brains) sat in its free chairs, so a game deals by day (photographs: saloon B at night crashes lavapipe, #1260)",
	"joe": "joe [here|wait|come|state] -> Joe, the companion (#843): here brings him in beside you (none yet), wait/come is your word to him (G looking at him), state what he's doing (the default)",
	"glove": "glove MAN [toss_to X Y Z] -> MAN (any man with a Skin_whole: a Studio man) takes off a long glove (#949, GloveAct): it's made from his skin and put on his left arm, drawn off by his right hand as real cloth and flicked away (toward X Y Z if given: not aimed, it lands where it lands); again while he's at it: its phase",
	"nod": "nod -> nod your head (the view down, up, down: HeadGesture's yes)",
	"shake": "shake -> shake your head (the view left, right, left: HeadGesture's no)",
	"world": "world [town|valley] -> which world is loaded (Settings.world; docs/briefs/valley-plan.md G1); with a name, that world loaded instead: it answers, then the scene reloads (tools/bridge.py waits for it and goes on)",
	"notebook": "notebook [open|shut|write ID.. [DAY HOUR]|list ITEM;~DONE;..] -> Harlan's notebook (#1886): open or shut it (with its motion and sound, as J), write those entries of config/notebook.json now (at DAY HOUR; default the clock's), or give the newest entry a list (items split by ;, a leading ~ struck: a sample of #1850's shopping list for the look); answers what's written, oldest first, and open or not",
	"pause": "pause [on|off] -> the game stood still (the tree paused, as the quit menu does) or let go; no word: on. The bridge still answers; `read screen`'s clock stops with it (the critic's relay pauses between turns, #1853)",
	"quit": "quit -> close the game",
}

var port := PORT
var script_path := ""
## Where the labs' own commands are found: each <dir>/<lab>/bridge.gd (a BridgeLab).
var labs_dir := "res://experiments"
var main: Node
var street: Node
var player: Player

var _server: TCPServer
var _peers: Array[StreamPeerTCP] = []
var _buffers := {}  # peer -> String
var _queue: Array[Dictionary] = []  # {line, peer}
var _busy := false
var _events: Array[Dictionary] = []
var _free_camera: Camera3D
var _held := {}  # action -> true
var _was_awake := true
var _lab_commands := {}  # command -> the BridgeLab that answers it
var _labs := {}  # lab (its folder) -> its commands, or why it wasn't loaded
## What a player can read on screen (#1853): `read screen`.
var screen_text: ScreenText


## Add a bridge to the game if this run asked for one (and it's a debug build).
static func maybe_start(main_node: Node) -> DevBridge:
	var args := OS.get_cmdline_user_args() + OS.get_cmdline_args()
	if not "--dev-bridge" in args or not OS.is_debug_build():
		return null
	var b := DevBridge.new()
	b.name = "DevBridge"
	if live != null and is_instance_valid(live):
		live.rebind(main_node)  # a reload's new scene: the same bridge, its port and connections kept
		return live
	b.main = main_node
	for a in args:
		if a.begins_with("--bridge-port="):
			b.port = int(a.get_slice("=", 1))
		elif a.begins_with("--bridge-script="):
			b.script_path = a.get_slice("=", 1)
	# Under the root, not the scene (#1865: the hideout's retry, Enter, reloads the scene and the bridge
	# went with it: ~15 s with nothing listening while the valley was built again). It outlives every
	# reload (a retry, Backspace, a load, `world`): its connections stay open, what's sent meanwhile waits
	# for the new scene (`ping` answers at once, `loading`), and its log and `read screen` run on.
	main_node.get_tree().root.add_child.call_deferred(b)
	live = b
	return b


## The bridge the game runs (null in the tests, which make their own).
static var live: DevBridge


## The scene was reloaded under it: the new scene's world, player and events.
func rebind(main_node: Node) -> void:
	_unhook()
	main = main_node
	street = World.root(main)
	player = main.find_child("Player", true, false) as Player
	_was_awake = true
	_free_camera = null
	_arm_player.call_deferred()
	_listen_to_events()
	_log("bridge", "the scene was loaded again (%s); the bridge kept its connections" % (String(street.name) if street else "no world"))


## Between scenes: the old one freed, the new one not yet up (commands wait; only `ping` answers).
func between_scenes() -> bool:
	return main == null or not is_instance_valid(main) or not main.is_inside_tree()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if main == null:
		main = get_parent()
	street = World.root(main)  # the old town's street, or the valley (Settings.world)
	player = main.find_child("Player", true, false) as Player
	Settings.autosave = false  # a bridge run never writes the player's settings file
	# Drawn slowly (lavapipe: about a frame a second), the game would only get 8 physics steps a
	# frame and its clock would crawl; let it catch up so game time keeps near real time. But not
	# when a tick costs its own 1/60 s: then catching up never ends (CatchUp, #1117).
	Engine.max_physics_steps_per_frame = CatchUp.most
	_arm_player.call_deferred()
	_listen_to_events()
	_load_labs()
	_size_headless_screen()
	screen_text = ScreenText.new()
	screen_text.name = "ScreenText"
	add_child(screen_text)
	_server = TCPServer.new()
	var err := _server.listen(port, "127.0.0.1")
	print("[bridge] %s on 127.0.0.1:%d" % ["listening" if err == OK else "can't listen (%s)" % error_string(err), port])
	if script_path != "":
		for line in FileAccess.get_file_as_string(script_path).split("\n"):
			_queue.append({"line": line, "peer": null})


func _exit_tree() -> void:
	if live == self:
		live = null
	_unhook()
	if _server:
		_server.stop()
	for p in _peers:
		p.disconnect_from_host()


## A headless run's window is a 64 px stand-in whatever `--resolution` says (#1865: No Justice's ride
## cards, centred and word-wrapped to it, fell off it after their first layout and `read screen` logged
## them up 0.02 s while they stayed their 5). Sized as the run asked (the player's 960x540 by default),
## the screen's text lies where a player's would.
func _size_headless_screen() -> void:
	if DisplayServer.get_name() != "headless" or live != self:
		return  # (a test's own bridge leaves the tests' window be)
	get_tree().root.size = headless_size(OS.get_cmdline_args() + OS.get_cmdline_user_args())


static func headless_size(args: PackedStringArray) -> Vector2i:
	var at := args.find("--resolution")
	var want := args[at + 1] if at >= 0 and at + 1 < args.size() else ""
	for a in args:
		if a.begins_with("--resolution="):
			want = a.get_slice("=", 1)
	var wh := want.split("x")
	if wh.size() == 2 and wh[0].is_valid_int() and wh[1].is_valid_int() and int(wh[0]) >= 320 and int(wh[1]) >= 200:
		return Vector2i(int(wh[0]), int(wh[1]))
	return Vector2i(960, 540)


## The guns answer the bridge's presses without a captured mouse.
func _arm_player() -> void:
	if player:
		for w in player.weapons:
			w.needs_captured_mouse = false
		if player.shove:
			player.shove.landed.connect(_on_shove_landed)
	# The key help starts hidden (press debug_help for it): it'd cover every screenshot.
	var overlay := main.get_node_or_null(^"DebugOverlay")
	if overlay and "_help" in overlay:
		overlay._help.visible = false
		overlay._help_timer = -1.0


func _process(_delta: float) -> void:
	_catch_up()
	if _server and _server.is_connection_available():
		var p := _server.take_connection()
		p.set_no_delay(true)
		_peers.append(p)
		_buffers[p] = ""
	for p in _peers.duplicate():
		p.poll()
		if p.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_peers.erase(p)
			_buffers.erase(p)
			continue
		var n: int = p.get_available_bytes()
		if n > 0:
			_buffers[p] += p.get_utf8_string(n)
			var text: String = _buffers[p]
			while "\n" in text:
				var i := text.find("\n")
				_queue.append({"line": text.substr(0, i), "peer": p})
				text = text.substr(i + 1)
			_buffers[p] = text
	if between_scenes():
		_answer_pings_between()
	elif not _busy and not _queue.is_empty():
		_run_next()
	# Your own blackouts aren't an event the game sends: watched here so the log says so.
	if player and player.wounds and player.wounds.physiology:
		var awake: bool = player.wounds.physiology.is_conscious()
		if awake != _was_awake:
			_log("you", "you came round (at %s)" % [_arr(player.global_position)] if awake else "you blacked out")
			_was_awake = awake


## While the scene's being loaded again: a `ping` is answered at once, with `loading` (so a client
## can tell the game's busy, not gone); everything else waits its turn for the new scene.
func _answer_pings_between() -> void:
	for job: Dictionary in _queue.duplicate():
		if String(job.line).strip_edges().to_lower() != "ping":
			continue
		_queue.erase(job)
		var text := JSON.stringify({"ok": true, "cmd": "ping", "loading": true, "t": snappedf(_game_seconds(), 0.01)})
		if job.peer != null:
			(job.peer as StreamPeerTCP).put_data((text + "\n").to_utf8_buffer())


func _run_next() -> void:
	_busy = true
	while not _queue.is_empty() and not between_scenes():
		var job: Dictionary = _queue.pop_front()
		var line := String(job.line).strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		var reply = {}
		var words := line.split(" ", false)
		var cmd := words[0].to_lower()
		# Every command starts in the physics frame: what it asks of the world (goto's footing, a
		# lab's setup, look's line) it asks by the query rule (World.space).
		await get_tree().physics_frame
		if HELP.has(cmd):
			reply = await call("_cmd_" + cmd, Array(words.slice(1)))
		elif _lab_commands.has(cmd):
			reply = await (_lab_commands[cmd] as BridgeLab).call("_cmd_" + cmd, Array(words.slice(1)))
		else:
			reply = {"ok": false, "error": "no such command: %s (try help)" % cmd}
		if not reply is Dictionary:
			reply = {"ok": false, "error": "%s answered %s, not a Dictionary" % [cmd, type_string(typeof(reply))]}
		if not reply.has("ok"):
			reply["ok"] = true
		reply["cmd"] = line
		reply["t"] = snappedf(_game_seconds(), 0.01)
		var text := JSON.stringify(reply)
		if job.peer != null:
			(job.peer as StreamPeerTCP).put_data((text + "\n").to_utf8_buffer())
		else:
			print("[bridge] " + text)
	_busy = false


func _game_seconds() -> float:
	return float(Engine.get_physics_frames()) / float(Engine.physics_ticks_per_second)


func _physics_frames(n: int) -> void:
	for i in maxi(n, 1):
		await get_tree().physics_frame


## After a key goes down or up: two drawn frames, so what reads keys in _process (the guns, the
## dynamite's throw) has seen it before the next command turns you round. Drawn slowly, many physics
## ticks pass in one frame, so waiting on ticks alone isn't enough.
func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await _physics_frames(2)


func _seconds(s: float) -> void:
	await _physics_frames(int(ceil(s * Engine.physics_ticks_per_second)))


## The next frame's catch-up limit from the last frame's ticks (the bug report's ring).
func _catch_up() -> void:
	if _rec == null:
		_rec = get_tree().root.find_child("BugRecorder", true, false) as BugRecorder
	if _rec and _rec.perf_on:
		var row: Dictionary = _rec.perf.last_frame()
		if not row.is_empty():
			CatchUp.after_frame(float(row.physics_ms), int(row.ticks))


var _rec: BugRecorder


# -- Commands ------------------------------------------------------------------------------------

func _cmd_ping(_a: Array) -> Dictionary:
	return {"ok": true}


func _cmd_help(_a: Array) -> Dictionary:
	var lines: Array = HELP.values()
	for cmd: String in _lab_commands:
		lines.append("%s (%s)" % [(_lab_commands[cmd] as BridgeLab).commands()[cmd], _lab_commands[cmd].name])
	return {"commands": lines, "labs": _labs}


func _cmd_quit(_a: Array) -> Dictionary:
	(func() -> void: GameQuit.quit(get_tree())).call_deferred()  # its work waited for first (#435)
	return {"ok": true}


func _cmd_world(a: Array) -> Dictionary:
	var here := {"world": String(Settings.world), "loaded": String(street.name) if street else "",
			"worlds": Array(Settings.WORLDS).map(func(w: StringName) -> String: return String(w))}
	if player:
		here["at"] = _arr(player.global_position)
	if a.is_empty():
		return here
	var want := StringName(String(a[0]).to_lower())
	if not want in Settings.WORLDS:
		return {"ok": false, "error": "no world %s (town or valley)" % want}
	if want == Settings.world:
		return here
	Settings.set_world(want)
	# Answered first; the bridge outlives the reload (`maybe_start`): what's sent next waits for the new world.
	(func() -> void: GameReset.reload_scene(get_tree(), "the bridge's world")).call_deferred()
	return {"world": String(want), "was": here.world, "reloading": true}


func _cmd_screenshot(a: Array) -> Dictionary:
	if DisplayServer.get_name() == "headless":
		return {"ok": false, "error": "headless: nothing is drawn (run under xvfb with a renderer)"}
	var path: String = a[0] if a.size() > 0 else "user://bridge_shot.png"
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err := img.save_png(path)
	return {"ok": err == OK, "path": ProjectSettings.globalize_path(path), "size": [img.get_width(), img.get_height()]}


func _cmd_camera(a: Array) -> Dictionary:
	if a.size() == 1 and a[0] == "player":
		if _free_camera:
			_free_camera.queue_free()
			_free_camera = null
		player.camera.make_current()
		return {"camera": "player"}
	if a.size() < 3:
		return {"ok": false, "error": "camera X Y Z [TX TY TZ] [FOV]"}
	if _free_camera == null:
		_free_camera = Camera3D.new()
		_free_camera.name = "BridgeCamera"
		street.add_child(_free_camera)
		_free_camera.attributes = player.camera.attributes
		_free_camera.cull_mask = player.camera.cull_mask
		_free_camera.far = player.camera.far
		_free_camera.near = player.camera.near
		DepthMosaic.apply(_free_camera, Settings.mosaic, Settings.MOSAIC_K, Settings.MOSAIC_STEPS)
	var at := _vec(a, 0)
	_free_camera.global_position = at
	if a.size() >= 6:
		var target := _vec(a, 3)
		if not target.is_equal_approx(at):
			_free_camera.look_at(target, Vector3.UP if absf((target - at).normalized().y) < 0.99 else Vector3.FORWARD)
	_free_camera.fov = float(a[6]) if a.size() >= 7 else player.camera.fov
	_free_camera.make_current()
	return {"camera": "free", "at": _arr(_free_camera.global_position), "looking": _arr(-_free_camera.global_basis.z)}


func _cmd_goto(a: Array) -> Dictionary:
	var to: Vector3
	var yaw := NAN
	if a.size() >= 3:
		to = _vec(a, 0)
		if a.size() >= 4:
			yaw = float(a[3])
	elif a.size() >= 1 and _places().has(StringName(a[0])):
		to = _places().at(StringName(a[0]))
	else:
		return {"ok": false, "error": "goto X Y Z [YAW] | goto PLACE (read places)"}
	player.global_position = to
	player.velocity = Vector3.ZERO
	if not is_nan(yaw):
		player.rotation.y = deg_to_rad(-yaw)
	await _physics_frames(2)
	return {"at": _arr(player.global_position), "facing": _facing()}


func _cmd_ride(a: Array) -> Dictionary:
	var r := get_tree().get_first_node_in_group(&"ride_there") as RideThere
	if r == null:
		return {"ok": false, "error": "no riding here (the valley only)"}
	if a.is_empty():
		return r.report()
	if r.horse_here(float(r.data.get("reach_m", 2.8)) + 1.5, false) == null:
		return {"ok": false, "error": "no tied horse by you (goto horse_%s; `ride` alone says where yours is)" % r.horse_at, "report": r.report()}
	var why := r.ride(StringName(a[0]))
	if why != "":
		return {"ok": false, "refused": why}
	while r.state != &"idle":
		await get_tree().process_frame
	await _physics_frames(2)
	var out := r.last.duplicate()
	out["at"] = _arr(player.global_position)
	return out


func _cmd_look(a: Array) -> Dictionary:
	var target: Vector3
	if a.size() >= 3:
		target = _vec(a, 0)
	elif a.size() <= 2 and _person(a[0]) != null:
		var man := _person(a[0])
		if a.size() == 2 and not man.parts.has(StringName(a[1])):
			return {"ok": false, "error": "no part %s (head, neck, chest, abdomen, pelvis, upper_arm_l, thigh_r...)" % a[1]}
		target = (man.parts[StringName(a[1])] as Node3D).global_position if a.size() == 2 else _chest(man)
		if _free_camera:
			_free_camera.look_at(target)
		else:
			_face(target)
		await _physics_frames(1)
		var out := {"facing": _facing(), "pitch": snappedf(player.get_pitch_degrees(), 0.1)}
		out.merge(_line_to(man, target))
		return out
	elif a.size() == 1 and _places().has(StringName(a[0])):
		target = _places().at(StringName(a[0])) + Vector3.UP * 1.5
	else:
		return {"ok": false, "error": "look TX TY TZ | look PERSON | look PLACE"}
	if _free_camera:
		_free_camera.look_at(target)
	else:
		_face(target)
	await _physics_frames(1)
	return {"facing": _facing(), "pitch": snappedf(player.get_pitch_degrees(), 0.1)}


func _cmd_turn(a: Array) -> Dictionary:
	var yaw := float(a[0]) if a.size() > 0 else 0.0
	var pitch := float(a[1]) if a.size() > 1 else 0.0
	_set_view(player.rotation.y - deg_to_rad(yaw), player.get_pitch_degrees() + pitch)
	await _physics_frames(1)
	return {"facing": _facing(), "pitch": snappedf(player.get_pitch_degrees(), 0.1)}


## A spot of the valley folk's by name (config/valley_folk.json `spots`), its point; INF if none.
func _folk_spot(name: String) -> Vector3:
	var vf := get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
	if vf == null or vf.spot(name).is_empty():
		return Vector3.INF
	return vf.spot_point(vf.spot(name))[0]


func _cmd_walk(a: Array) -> Dictionary:
	if a.is_empty():
		return {"ok": false, "error": "walk X Z [run] | walk PLACE [run] | walk PERSON [run]"}
	var run := "run" in a
	if player.doors:
		player.doors.walk_opens = true  # (through a shut door on its way: a hand on it, #1883)
	var points: Array[Vector3] = []
	var place := StringName(a[0])
	# `saloon_room`: the town's saloon room, saloon B's bar room (#1230; #1194: `walk saloon` stops at saloon B's
	# door, 17 m short of the bar and the card table; the door it stays, test_valley_town walks to it).
	# (The set's places are the folk's own, not the valley's: routed by theirs.)
	var vf := get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
	var man: HumanBody = null
	if place == &"saloon_room" and vf != null and vf.places != null and vf.room_place() != &"":
		points = vf.places.route(World.space(player), player.global_position, vf.room_place(), [player.get_rid()])
		if points.is_empty():
			points = [vf.places.at(vf.room_place())]
	elif _places().has(place):
		points = _places().route(World.space(player), player.global_position, place, [player.get_rid()])
		if points.is_empty():
			# Off the places' links (#1095: `walk hideout`, 2 km out across open country, said "no way
			# there"): on to it as to a point, else straight at it.
			var at := _places().at(place)
			points = _places().route_to_point(World.space(player), player.global_position, at, [player.get_rid()])
			if points.is_empty():
				points = [at]
	elif _folk_spot(a[0]) != Vector3.INF:
		# A spot of the folk's (#1184: `walk saloon_porch` said "no way there": it's a spot, not a
		# place): to it as to a point, else straight at it.
		var at := _folk_spot(a[0])
		points = _places().route_to_point(World.space(player), player.global_position, at, [player.get_rid()])
		if points.is_empty():
			points = [at]
	elif _person(a[0]) != null:
		# Routed round what's in the way as a point is (#1095: `walk storekeeper` went straight at him
		# through the buildings: 215 s for 154 m, and stopped short).
		man = _person(a[0])
		var p := _lies(man)
		var near := p + (player.global_position - p).normalized() * 1.5
		near.y = player.global_position.y
		points = _places().route_to_point(World.space(player), player.global_position, near, [player.get_rid()])
		if points.is_empty():
			points = [near]
	elif a.size() >= 2 and a[0].is_valid_float():
		# Round what's in the way as a place's route is (the places' links, then on to the point):
		# straight at it, the D+ playtest's walks stopped on a chair or a post, often after 0 m.
		var point := Vector3(float(a[0]), player.global_position.y, float(a[1]))
		points = _places().route_to_point(World.space(player), player.global_position, point, [player.get_rid()])
	if points.is_empty():
		return {"ok": false, "error": "no way there"}
	var start := player.global_position
	var arrived := true
	if run:
		_act(true, &"run")
	# Stuck on a leg (#1194's merge: from the crossroads to lane_n6 the leg up onto the hotel's walk cut
	# its end steps' corner and caught on the fascia): once, plan the way again from where you are and
	# go on by that.
	var replanned := false
	var leg_i := 0
	while leg_i < points.size():
		var target: Vector3 = points[leg_i]
		leg_i += 1
		var last_leg: bool = leg_i == points.size()
		var limit := _game_seconds() + Vector2(target.x - player.global_position.x, target.z - player.global_position.z).length() / 0.8 + 4.0
		var stuck_since := _game_seconds()
		var last := player.global_position
		# Caught on a chair's leg or a post's corner: step off to one side for a moment, then the
		# other, before giving up (the D+ playtest's walks stopped there after 0 m).
		var side_until := -1.0
		var side := 1.0
		var next_side := 0.8
		var best := INF  # the nearest he's come to the target, and when
		var best_at := _game_seconds()
		while true:
			var flat := Vector2(target.x - player.global_position.x, target.z - player.global_position.z)
			# On the last leg let go in time to stop there: running, you carry on ~1.3 m after
			# letting go (the D+ playtest slid on past "arrived").
			var v := player.get_horizontal_speed()
			var stop := maxf(0.5, v * v / (2.0 * maxf(player.tuning.ground_decel, 0.1))) if last_leg else 0.5
			if flat.length() < stop:
				# A short last leg after a run (down a walk's end flight into an alley, #737): ease off
				# to a walk and steer on in, not let go and slide on past.
				if last_leg and run and flat.length() > 0.5 and v > player.tuning.walk_speed + 0.3:
					_act(false, &"run")
				else:
					break
			var now := _game_seconds()
			if flat.length() < best - 0.3:
				best = flat.length()
				best_at = now
			# (Not nearer in 3 s: the sidesteps move him, so a corner holds him till the leg's time is up.)
			if not replanned and (now - stuck_since > 2.5 or now - best_at > 3.0) and not _knocked_out():
				replanned = true
				var again := _replan(place, man, points[-1])
				if not again.is_empty():
					points = again
					leg_i = 0
					break
			if now > limit or now - stuck_since > 4.0 or _knocked_out():
				arrived = false
				break
			if now - stuck_since > next_side and side_until < now:
				side_until = now + 0.5
				side = -side
				next_side += 1.0
			var yaw := atan2(-flat.x, -flat.y) + (deg_to_rad(70.0) * side if now < side_until else 0.0)
			_set_view(yaw, player.get_pitch_degrees())
			_act(true, &"move_forward")
			await get_tree().physics_frame
			if player.global_position.distance_to(last) > 0.3:
				last = player.global_position
				stuck_since = _game_seconds()
				next_side = 0.8
		if not arrived:
			break
	_act(false, &"move_forward")
	_act(false, &"run")
	if arrived and man != null and is_instance_valid(man):
		await _close_in(man)
	await _physics_frames(10)
	var settle := _game_seconds() + 3.0
	while player.get_horizontal_speed() > 0.1 and _game_seconds() < settle and not _knocked_out():
		await get_tree().physics_frame  # answered once you've stopped, where you've stopped
	if _knocked_out():
		return {"arrived": false, "knocked_out": true, "at": _arr(player.global_position)}
	return {"arrived": arrived, "at": _arr(player.global_position), "walked_m": snappedf(start.distance_to(player.global_position), 0.1),
			"facing": _facing(), "legs": points.size(), "crouching": player.is_crouching,
			"slowed": player.wounds.slow_why if player.wounds else "", "carrying": player.carry != null and player.carry.carrying()}


## The way from where you stand to a walk's end (`_cmd_walk`'s replan): a place by the places' route,
## anything else as a point. Empty if there's none.
func _replan(place: StringName, man: HumanBody, end: Vector3) -> Array[Vector3]:
	var from := player.global_position
	var out: Array[Vector3] = []
	if man == null and _places().has(place):
		out = _places().route(World.space(player), from, place, [player.get_rid()])
	if out.is_empty():
		out = _places().route_to_point(World.space(player), from, end, [player.get_rid()])
	return out


## The last of `walk PERSON` (#1194: it stopped 1.5-2 m off, past a shove's reach, and shoves went at
## nothing): on in at a walk till he's within reach (SHOVE_NEAR, body to body), then face his chest.
const SHOVE_NEAR := 0.85


func _close_in(man: HumanBody) -> void:
	var until := _game_seconds() + 3.0
	var last := player.global_position
	var still := _game_seconds()
	while _game_seconds() < until and not _knocked_out() and is_instance_valid(man):
		var p := _lies(man)
		var flat := Vector2(p.x - player.global_position.x, p.z - player.global_position.z)
		if flat.length() < SHOVE_NEAR:
			break
		_set_view(atan2(-flat.x, -flat.y), player.get_pitch_degrees())
		_act(true, &"move_forward")
		await get_tree().physics_frame
		if player.global_position.distance_to(last) > 0.05:
			last = player.global_position
			still = _game_seconds()
		elif _game_seconds() - still > 0.6:
			break  # against him or something between: as near as you'll get
	_act(false, &"move_forward")
	if is_instance_valid(man):
		var chest := _lies(man) + Vector3.UP * 1.2
		var to := chest - player.camera.global_position
		var flat := Vector2(to.x, to.z)
		_set_view(atan2(-flat.x, -flat.y), rad_to_deg(atan2(to.y, flat.length())))


func _cmd_key(a: Array) -> Dictionary:
	if a.is_empty():
		return {"ok": false, "error": "key NAME"}
	# `Ctrl+K`: the test keys are Ctrl + a letter since #1868.
	var name := String(a[0])
	var ctrl := name.to_lower().begins_with("ctrl+")
	if ctrl:
		name = name.substr(5)
	var code := OS.find_keycode_from_string(name)
	if code == KEY_NONE:
		return {"ok": false, "error": "no key %s" % a[0]}
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.ctrl_pressed = ctrl
		ev.pressed = down
		Input.parse_input_event(ev)
		await _settle()
		if down:
			await _seconds(float(a[1]) if a.size() > 1 else 0.1)
	return {"key": ("Ctrl+" if ctrl else "") + OS.get_keycode_string(code)}


func _cmd_crawl(a: Array) -> Dictionary:
	player.force_crawl = a.is_empty() or String(a[0]) != "off"
	await _seconds(0.6)
	return {"crawling": player.is_crawling, "crouching": player.is_crouching, "at": _arr(player.global_position)}


func _cmd_press(a: Array) -> Dictionary:
	if a.is_empty() or not InputMap.has_action(StringName(a[0])):
		return {"ok": false, "error": "no action %s" % (a[0] if a.size() > 0 else "")}
	var action := StringName(a[0])
	# Why it won't do anything, as the screen says it (#607: out of cartridges, the gun put away).
	var w := player.weapon if player else null
	var why := w.why_not(action) if w != null and w.armed and action in [&"reload", &"fire", &"aim", &"cock", &"hammer"] else ""
	_act(true, action)
	await _settle()
	await _seconds(float(a[1]) if a.size() > 1 else 0.1)
	_act(false, action)
	await _settle()
	var out := {"action": String(action), "weapon": _weapon_line()}
	if why != "":
		out["why"] = why
	return out


## Press on a man's wound (#1095: the game says "hold E on his wound" and the bridge had no way):
## crouch by him, look at his bleeding part (else his belly), hold E (`shove`) for S seconds.
func _cmd_tend(a: Array) -> Dictionary:
	var man: HumanBody = null
	var secs := 4.0
	for x: String in a:
		if x.is_valid_float():
			secs = float(x)
		elif _person(x) != null:
			man = _person(x)
	if man == null:
		var best := 3.0
		for n in get_tree().get_nodes_in_group(&"people"):
			var h := n as HumanBody
			if h != null and h.physiology != null and h.physiology.alive and not h.physiology.bleeds.is_empty():
				var d := _lies(h).distance_to(player.global_position)
				if d < best:
					best = d
					man = h
	if man == null:
		return {"ok": false, "error": "tend [PERSON] [SECONDS]: nobody bleeding within 3 m"}
	# His worst outside bleed (#1966: the first one was pressed, a hand, while his thigh bled him out).
	var part := &"abdomen"
	var ph := man.physiology
	var worst: Dictionary = {}
	for b: Dictionary in ph.bleeds:
		if b.get("kind", &"ooze") != &"internal" and not b.get(&"bandaged", false) \
				and (worst.is_empty() or ph.bleed_rate(b) > ph.bleed_rate(worst)):
			worst = b
	if worst.is_empty() and not ph.bleeds.is_empty():
		worst = ph.bleeds[0]
	if not worst.is_empty():
		part = StringName(worst.get("segment", part))
	if not man.parts.has(part):
		part = &"pelvis"
	if not player.is_crouching:
		_act(true, &"crouch_toggle")
		await _physics_frames(2)
		_act(false, &"crouch_toggle")
		await _seconds(0.4)
	_face((man.parts[part] as Node3D).global_position)
	await _physics_frames(1)
	var rate0 := man.physiology.total_bleed_rate()
	_act(true, &"interact")
	await _seconds(secs)
	_act(false, &"interact")
	await _settle()
	return {"tended": String(man.person_id), "part": String(part), "held_s": secs,
			"bleed_ml_s": [snappedf(rate0, 0.01), snappedf(man.physiology.total_bleed_rate(), 0.01)]}


func _cmd_hold(a: Array) -> Dictionary:
	if a.is_empty() or not InputMap.has_action(StringName(a[0])):
		return {"ok": false, "error": "no action"}
	_act(true, StringName(a[0]), clampf(float(a[1]), 0.0, 1.0) if a.size() > 1 else 1.0)
	_held[StringName(a[0])] = true
	await _settle()
	return {"holding": _held.keys().map(func(k): return String(k))}


## A locomotion dial for this run (#1927: film A hides the arms with `loco arms_walk 0` and its kin).
func _cmd_loco(a: Array) -> Dictionary:
	var k := LocomotionTuning.current()
	if a.size() < 2:
		var all := {}
		for p in k.get_property_list():
			if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
				all[p.name] = k.get(p.name)
		return all
	if not (a[0] in k):
		return {"ok": false, "error": "no dial %s" % a[0]}
	k.set(a[0], float(a[1]))
	return {"ok": true, a[0]: k.get(a[0])}


## A round-4 preset (#1961): the movement dials of the PlayerTuning and the LocomotionTuning it names, set for this run
## only (config/ is never touched). `loco_preset control` sets nothing.
func _cmd_loco_at(_a: Array) -> Dictionary:
	if player == null:
		return {"ok": false, "error": "no player"}
	var p := player.global_position
	return {"ok": true, "at": [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)],
			"speed": snappedf(player.get_horizontal_speed(), 0.01), "steps": snappedf(player.motion.steps, 0.01)}


func _cmd_loco_preset(a: Array) -> Dictionary:
	if a.is_empty() or player == null:
		return {"ok": false, "error": "loco_preset NAME"}
	if not FileAccess.file_exists("res://experiments/locomotion/presets/%s.json" % a[0]):
		return {"ok": false, "error": "no preset %s" % a[0]}
	return {"ok": true, "preset": a[0], "dials": LocoExperiment.apply(player, String(a[0]))}


func _cmd_release(a: Array) -> Dictionary:
	var which: Array = _held.keys() if a.is_empty() else [StringName(a[0])]
	for k in which:
		_act(false, k)
		_held.erase(k)
	await _settle()
	return {"holding": _held.keys().map(func(k): return String(k))}


## A shove or a kick, exactly (a `press` of its key at a frame a second is held for many ticks:
## every tap a kick). Answers when it's landed or come to nothing.
func _cmd_shove(_a: Array) -> Dictionary:
	return await _shove_move(&"shove")


func _cmd_kick(_a: Array) -> Dictionary:
	return await _shove_move(&"kick")


func _shove_move(kind: StringName) -> Dictionary:
	# (By its count, not `last`: a second miss is the same Dictionary as the first, #1116.)
	var before := player.shove.told
	player.shove.wants = kind
	var until := _game_seconds() + 2.0
	while player.shove.told == before and _game_seconds() < until:
		await get_tree().physics_frame
	if player.shove.told == before:
		var why := "still kicking" if player.shove.move != &"" else ("down on the stair" if player.shove.slipped() else "busy")
		return {"ok": false, "error": "it didn't start (%s)" % why}
	return {"did": _shove_words(player.shove.last)}


## What a shove or a kick did, in words (its event, `shove`/`kick`, and the commands' answer).
func _shove_words(i: Dictionary) -> String:
	var you := "you kicked" if i.get("move") == &"kick" else "you shoved"
	match i.get("what"):
		&"man":
			var how := {&"down": "went over", &"stagger": "staggered back", &"moved": "moved where they lay"}
			return "%s %s: %s (%.0f N*s, %.2f m/s given; a step catches %.2f)" % [you, i.get("who", "?"),
					how.get(i.get("result"), str(i.get("result"))), float(i.get("momentum", 0.0)),
					float(i.get("his_speed", 0.0)), float(i.get("catch", 0.0))]
		&"prop":
			return "%s a prop (%s): it %s" % [you, i.get("member", "?"), {&"broke": "broke", &"moved": "moved", &"held": "held"}.get(i.get("result"), str(i.get("result")))]
		&"thing":
			return "%s something loose: it %s" % [you, i.get("result", "?")]
		&"wall":
			if i.has("door"):  # (#1882: a door kicked: DoorKick's stage)
				var how := {&"burst": "it burst in", &"gave": "it gave", &"split": "a board split", &"held": "it held", &"open": "it's already in"}
				var hold := float((i.door as Dictionary).get("hold", 0.0))
				var left := "" if i.get("result") in [&"burst", &"open"] else (" (%s)" % ("barely" if hold < 0.3 else ("it's going" if hold < 0.7 else "near gone")))
				return "%s the door: %s%s" % [you, how.get(i.get("result"), str(i.get("result"))), left]
			if i.get("result") == &"broke":
				return "%s %s: it broke" % [you, i.get("member", "it")]
			return "%s something solid: it held%s" % [you, ", your foot hurts" if i.get("move") == &"kick" else ""]
		&"miss":
			return "%s at nothing: a miss (nothing within reach)" % you
		&"slip":
			return "you lost your footing on the stair: no kick"
		&"cant":
			return "you can't: %s" % ("your leg won't take a kick" if i.get("move") == &"kick" else "no arm to shove with")
	return str(i)


func _on_shove_landed(info: Dictionary) -> void:
	_log(String(info.get("move", "shove")), _shove_words(info))


func _cmd_shoot(a: Array) -> Dictionary:
	var n := int(a[0]) if a.size() > 0 else 1
	var w := player.weapon
	if w == null:
		return {"ok": false, "error": "nothing in hand (weapon revolver)"}
	var fired := 0
	var clicked := 0  # the hammer fell and nothing went off: an empty or spent chamber, or a misfire
	for i in n:
		var before := _shots
		if w is Winchester73Viewmodel:
			# The rifle: at half cock thumb the hammer back; down, work the lever (Q's tap).
			var rtries := 0
			while not _cocked(w) and rtries < 6:
				var rstate := (w as Winchester73Viewmodel).state
				if rstate.lever_open or not rstate.ready():
					await _seconds(0.3)  # the lever still going home
					rtries += 1
					continue
				var half := rstate.hammer == Winchester73State.Hammer.HALF_COCK
				_act(true, &"hammer" if half else &"cock")
				await _settle()
				_act(false, &"hammer" if half else &"cock")
				await _seconds(0.6)
				rtries += 1
		elif w is RevolverViewmodel or w is ShotgunViewmodel:
			# Thumb the hammer back till it's cocked (a press while the gun's still coming up or
			# recoiling doesn't take).
			var tries := 0
			while not _cocked(w) and tries < 6:
				_act(true, &"cock")
				await _settle()
				_act(false, &"cock")
				await _settle()
				await _seconds(0.3)
				tries += 1
		_act(true, &"fire")
		await _settle()
		_act(false, &"fire")
		# The shot is told a moment after the trigger (the gun's own frame): wait for it.
		var until := _game_seconds() + 2.0
		while _shots == before and _game_seconds() < until:
			await get_tree().physics_frame
		if _shots > before:
			fired += 1
		else:
			clicked += 1
		await _seconds(0.4)
	var out := {"fired": fired, "clicked": clicked, "weapon": _weapon_line()}
	if fired == 0 and w.why_not_usable() != "":
		out["why"] = "you can't hold the gun: %s" % w.why_not_usable()
	elif fired == 0 and not w.drawn:
		out["why"] = "the gun's put away (weapon revolver)"
	elif fired == 0 and w.why_not(&"fire") != "":
		out["why"] = w.why_not(&"fire")
	return out


func _knocked_out() -> bool:
	return player.wounds != null and player.wounds.physiology != null and not player.wounds.physiology.is_conscious()


func _cocked(w: WeaponViewmodel) -> bool:
	if w is RevolverViewmodel:
		return (w as RevolverViewmodel).state.hammer == RevolverState.Hammer.FULL_COCK
	if w is ShotgunViewmodel:
		return (w as ShotgunViewmodel).state.cocked_hammers.has(true)
	if w is Winchester73Viewmodel:
		var rs := (w as Winchester73Viewmodel).state
		return rs.hammer == Winchester73State.Hammer.FULL_COCK and not rs.lever_open and rs.ready()
	return true


func _cmd_weapon(a: Array) -> Dictionary:
	var want: String = a[0] if a.size() > 0 else ""
	if want == "none":
		if player.weapon and player.weapon.has_method("put_away"):
			player.weapon.put_away()
		await _seconds(0.8)
		return {"weapon": _weapon_line()}
	var w: WeaponViewmodel = {"revolver": player.revolver(), "shotgun": player.shotgun(), "rifle": player.rifle(), "dynamite": player.dynamite(), "bucket": player.bucket(), "plunger": player.plunger()}.get(want)
	if w == null:
		return {"ok": false, "error": "weapon revolver|shotgun|rifle|dynamite|bucket|plunger|none"}
	player.select_weapon(w)
	var until := _game_seconds() + 4.0
	while _game_seconds() < until and not (player.weapon == w and w.drawn):
		await get_tree().physics_frame
	await _seconds(0.5)
	var ok := player.weapon == w and w.drawn
	var out := {"ok": ok, "weapon": _weapon_line()}
	if not ok and w.why_not_usable() != "":
		out["why"] = "you can't hold it: %s" % w.why_not_usable()
	return out


func _cmd_wait(a: Array) -> Dictionary:
	await _seconds(float(a[0]) if a.size() > 0 else 1.0)
	return {}


func _cmd_time(a: Array) -> Dictionary:
	var clock := _clock()
	if clock == null or a.is_empty():
		return {"ok": false, "error": "time HOUR"}
	clock.set_time(float(a[0]))
	await _physics_frames(2)
	return {"clock": clock.get_clock_text()}


func _cmd_building_point(a: Array) -> Dictionary:
	if a.size() < 4:
		return {"ok": false, "error": "building_point ID X Y Z"}
	for b in WearContext._buildings(get_tree().root):
		if String(b.get(&"structure_id")).contains(String(a[0])):
			var p := (b as Node3D).to_global(_vec(a, 1))
			return {"building": String(b.get(&"structure_id")), "at": [p.x, p.y, p.z]}
	return {"ok": false, "error": "no building " + String(a[0])}


func _cmd_wear_gain(a: Array) -> Dictionary:
	var g := Vector3(float(a[0]) if a.size() > 0 else 1.0, float(a[1]) if a.size() > 1 else 1.0, float(a[2]) if a.size() > 2 else 1.0)
	return {"wear_gain": [g.x, g.y, g.z], "materials": WearContext.set_gain(get_tree(), g)}


func _cmd_wear_debug(a: Array) -> Dictionary:
	var n := WearContext.set_debug(get_tree(), int(a[0]) if not a.is_empty() else 0)
	await get_tree().process_frame
	return {"wear_debug": WearContext.debug_layer, "materials": n}


func _cmd_try(a: Array) -> Dictionary:
	if a.size() >= 2 and not Try.set_on(StringName(String(a[0])), String(a[1]) == "on"):
		return {"error": "no such switch: %s (%s)" % [a[0], ", ".join(Try.SWITCHES.keys())]}
	await _physics_frames(2)
	return {"try": Try.state()}


func _cmd_weather(a: Array) -> Dictionary:
	var w := TryWeather.current
	if w == null:
		return {"error": "no weather here: `try weather on`, in the valley"}
	var o := {"in": 0.0, "hours": 0.0, "hard": 1.0, "m": 700.0}
	for s: Variant in a.slice(1):
		var kv := String(s).split("=")
		if kv.size() == 2 and o.has(kv[0]):
			o[kv[0]] = float(kv[1])
	match String(a[0]) if a.size() > 0 else "":
		"storm":
			w.force(WeatherPlan.STORM, o["in"], o.hours, o.hard)
		"dust":
			w.force(WeatherPlan.DUST, o["in"], o.hours, o.hard)
		"clear":
			w.clear()
		"strike":
			w._strike("asked", w.strikes.size(), w.hours, false)
		"flash":
			w.throw(w.ears() + w.peaks() * float(o.m), true)
	await _physics_frames(8)
	return {"weather": w.report()}


func _cmd_library(a: Array) -> Dictionary:
	if not a.is_empty():
		Settings.library_motion = String(a[0]) == "on"
	await _physics_frames(2)
	var on := {}
	for p: Node in get_tree().get_nodes_in_group(&"people"):
		if p is HumanBody and p._lib != null:
			on[String((p as HumanBody).person_id)] = String(p._lib.move)
	return {"library_motion": Settings.library_motion, "moves": on}


func _cmd_slow(a: Array) -> Dictionary:
	Engine.time_scale = clampf(float(a[0]) if a.size() > 0 else 1.0, 0.05, 4.0)
	return {"time_scale": Engine.time_scale}


func _cmd_clock(a: Array) -> Dictionary:
	var clock := _clock()
	var s: String = a[0] if a.size() > 0 else "on"
	clock.set_time_scale(0.0 if s == "off" else 1.0 if s == "on" else float(s))
	return {"clock": clock.get_clock_text(), "scale": clock.time_scale}


func _cmd_set(a: Array) -> Dictionary:
	if a.size() < 2:
		return {"ok": false, "error": "set ADDRESS VALUE"}
	var raw := " ".join(PackedStringArray(a.slice(1)))
	var parsed: Variant = JSON.parse_string(raw)
	var value: Variant = raw if parsed == null else parsed
	var ok := LookPreset.set_value(get_tree(), a[0], value)
	await _physics_frames(2)
	return {"ok": ok, "value": LookPreset.plain(LookPreset.get_value(get_tree(), a[0]))}


func _cmd_get(a: Array) -> Dictionary:
	if a.is_empty():
		return {"ok": false, "error": "get ADDRESS"}
	var v: Variant = LookPreset.get_value(get_tree(), a[0])
	return {"ok": v != null, "value": LookPreset.plain(v)}


func _cmd_preset(a: Array) -> Dictionary:
	if a.is_empty() or not FileAccess.file_exists(a[0]):
		return {"ok": false, "error": "preset FILE (no such file)"}
	var missed := LookPreset.apply(get_tree(), LookPreset.load_file(a[0]))
	await _physics_frames(2)
	return {"missed": Array(missed)}


func _cmd_spawn(a: Array) -> Dictionary:
	if a.size() < 4:
		return {"ok": false, "error": "spawn outlaw|townsman X Y Z [YAW]"}
	var man := HumanBody.new()
	_spawned += 1
	man.rng_seed = 500 + _spawned
	var kind: String = a[0]
	man.person_id = StringName("%s%d" % [kind, _spawned])
	man.name = String(man.person_id).capitalize()
	if kind == "townsman":
		man.has_gun = false
		var cb := CivilianBrain.new()
		cb.name = "Brain"
		man.add_child(cb)
	else:
		var ob := OutlawBrain.new()
		ob.name = "Brain"
		man.add_child(ob)
	man.enter(street, _vec(a, 1), deg_to_rad(-float(a[4])) if a.size() >= 5 else 0.0)
	if kind == "townsman":
		(man.get_node(^"Brain") as CivilianBrain).post = man.global_position
	await _physics_frames(3)
	return {"person": String(man.person_id)}


## #1921's film: a man falling or thrown onto wood (a card table) without a fight to put him there. A man
## (no mind) stood in at the point, laid flat and limp, every part moving down at SPEED.
func _cmd_fall(a: Array) -> Dictionary:
	if a.size() < 3:
		return {"ok": false, "error": "fall X Y Z [SPEED] [YAW]"}
	var man := HumanBody.new()
	_spawned += 1
	man.rng_seed = 500 + _spawned
	man.person_id = StringName("fallen%d" % _spawned)
	man.name = String(man.person_id).capitalize()
	man.has_gun = false
	var at := _vec(a, 0)
	var yaw := deg_to_rad(-float(a[4])) if a.size() >= 5 else 0.0
	man.enter(street, at, yaw)
	await _physics_frames(2)
	man.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI * 0.5), at)
	await _physics_frames(1)
	man.go_limp()
	var speed := float(a[3]) if a.size() >= 4 else 3.5
	for rb: Variant in man.parts.values():
		(rb as RigidBody3D).linear_velocity = Vector3(0.0, -speed, 0.0)
	return {"person": String(man.person_id)}


## #1954: what the wood near a point took (a man onto a card table, a kicked door), read without drawing it.
func _cmd_cracks(a: Array) -> Dictionary:
	if a.size() < 3:
		return {"ok": false, "error": "cracks X Y Z [R]"}
	var at := _vec(a, 0)
	var radius := float(a[3]) if a.size() >= 4 else 0.8
	var q := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	q.shape = sphere
	q.transform = Transform3D(Basis(), at)
	q.collide_with_areas = false
	var out := []
	var seen := {}
	var found := []
	var others := {}
	for hit: Dictionary in World.space(player).intersect_shape(q, 256):
		var c: Object = hit.get("collider")
		if c is StructureMember:
			found.append(c)
		elif c is Structure:
			# (members at rest are drawn and held by their structure)
			for m: StructureMember in (c as Structure).members.values():
				if m.global_position.distance_to(at) <= radius + 0.6:
					found.append(m)
	for m: StructureMember in found:
		if seen.has(m) or not WoodFracture.cracked(m):
			continue
		seen[m] = true
		out.append({"id": String(m.member_id), "cracks": (WoodFracture.on(m).get("list", []) as Array).size(),
				"split": WoodFracture.split_at(m) > -INF, "torn": DressTear.torn(m), "broken": m.broken})
	var names := {}
	for m: StructureMember in found:
		var sp := m.get_parent() as Node3D
		names[String(m.member_id).get_slice("/", 0)] = _arr(sp.global_position) if sp else []
	var chairs := {}
	for t in get_tree().root.find_children("*", "KitProp", true, false):
		var kp := t as KitProp
		var table := String(kp.name).contains("CardTable")
		if (table or String(kp.name).contains("Chair")) and kp.global_position.distance_to(at) < radius + (2.0 if table else 0.5):
			var broken := 0
			var cr := 0
			for m: StructureMember in kp.members.values():
				broken += int(m.broken)
				cr += int(WoodFracture.cracked(m))
			(others if table else chairs)[String(kp.name)] = {"at": _arr(kp.global_position), "yaw": snappedf(rad_to_deg(kp.global_rotation.y), 0.1), "loose": kp.loose,
					"broken": broken, "cracked": cr}
	return {"cracked": out, "near": found.size(), "of": names, "tables": others, "chairs": chairs}


var _moment: Moment


func _cmd_moment(a: Array) -> Dictionary:
	if a.is_empty():
		return {"ok": false, "error": "moment NAME [key=value...]"}
	if _moment != null and is_instance_valid(_moment):
		_moment.reset()
		await _physics_frames(3)
	var opts := {}
	for w: String in a.slice(1):
		if "=" in w:
			opts[w.get_slice("=", 0)] = w.get_slice("=", 1)
	_moment = Moment.start_named(StringName(a[0]), street, _town(), opts)
	if _moment == null:
		return {"ok": false, "error": "no moment %s (config/moments/)" % a[0]}
	_moment.finished.connect(func(m: Moment) -> void: _log("moment", "%s: %s" % [m.moment_name, m.state]))
	await _physics_frames(3)
	return _moment.result()


func _cmd_band(a: Array) -> Dictionary:
	var b := get_tree().get_first_node_in_group(&"band") as Band
	if b == null:
		return {"ok": false, "error": "no band here (the valley's, config/band.json; -- --no-band leaves it out)"}
	if a.size() > 0 and a[0] == "hush":
		b.hush(&"bridge")
	return b.report()


func _cmd_story(a: Array) -> Dictionary:
	if a.size() > 0 and a[0] == "clear":
		StoryState.clear()
	return StoryState.to_dict()


## E by a free chair (PlayerSeat.use, as the key); `sit n`: by the valley's card table's north chair
## first, facing it.
func _cmd_sit(a: Array) -> Dictionary:
	var folk := get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
	var chair: KitProp = null
	if a.size() > 0:
		chair = folk.props.get("chair_" + String(a[0])) if folk else null
		if chair == null:
			return {"ok": false, "error": "no chair_%s (the valley's card table: n, e, s, w)" % a[0]}
		if player.seat.seated():
			# (#1678: `sit X` sat stood you up where you were instead of taking you to X.)
			if player.seat.chair == chair:
				var here := player.seat.report()
				here["did"] = "already sat in it"
				return here
			player.seat.stand()
			await _physics_frames(3)
		var behind := Seating.spot(chair) - chair.global_basis.z * 0.5
		player.global_position = behind
		player.velocity = Vector3.ZERO
		var to := chair.global_basis.z
		player.rotation.y = atan2(-to.x, -to.z)
		await _physics_frames(2)
	# Why it won't, asked before E (#1678: every refusal read "no free chair by you").
	var why := player.seat.why_not(chair)
	var did := player.seat.use() if why == "" or player.seat.seated() else &""
	await _settle()
	var out := player.seat.report()
	out["did"] = String(did) if did != &"" else "nothing: " + (why if why != "" else player.seat.why_not(chair))
	return out


func _cmd_sleep(a: Array) -> Dictionary:
	if not a.is_empty() and String(a[0]) == "bed":
		var best: Node3D = null
		for n: Node in get_tree().get_nodes_in_group(&"beds"):
			if best == null or (n as Node3D).global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position):
				best = n as Node3D
		if best == null:
			return {"ok": false, "error": "no bed in the world"}
		var off := best.global_basis.z
		off.y = 0.0
		var at := player.clear_spot_near(best.global_position + off.normalized() * 1.0 - Vector3.UP * 0.5, 1.5)
		player.global_position = at
		player.velocity = Vector3.ZERO
		var to := best.global_position - at
		player.rotation.y = atan2(-to.x, -to.z)
		await _physics_frames(3)
		# (No room by it, and he's been put past the wall, over the yard: down he goes now and not as he wakes, and it's
		# no fall of his. Played blind, #2292: "You land hard: foot broken", three mornings.)
		for i in 60:
			if player.is_on_floor():
				break
			player.velocity.y = maxf(player.velocity.y, -2.0)
			player._air_top = player.global_position.y
			await _physics_frames(1)
	var slept: bool = await player.sleep.sleep()
	var out := player.sleep.report()
	out["slept"] = slept
	return out


func _cmd_save(a: Array) -> Dictionary:
	var r := SaveGame.save(get_tree(), String(a[0]) if not a.is_empty() else "slot1")
	r["head"] = SaveGame.head(String(a[0]) if not a.is_empty() else "slot1")
	return r


func _cmd_load(a: Array) -> Dictionary:
	var slot := String(a[0]) if not a.is_empty() else "slot1"
	var head := SaveGame.head(slot)
	if head.is_empty():
		return {"ok": false, "error": "no save in %s" % slot}
	# Answered first: the reload frees this bridge with the scene (as `world`).
	(func() -> void: SaveGame.load_slot(get_tree(), slot)).call_deferred()
	return {"loading": slot, "head": head, "reloading": true}


func _cmd_continue(_a: Array) -> Dictionary:
	var card := get_tree().root.find_child("ContinueCard", true, false) as ContinueCard
	if card:
		(func() -> void: card.choose(true)).call_deferred()
		return {"continue": "the card's", "head": card.head, "reloading": true}
	return await _cmd_load([])


func _cmd_newgame(_a: Array) -> Dictionary:
	var card := get_tree().root.find_child("ContinueCard", true, false) as ContinueCard
	if card == null:
		return {"ok": false, "error": "no Continue card up (start with --game-args=--continue-card and a save in slot1)"}
	card.choose(false)
	return {"newgame": true, "save_kept": not SaveGame.head("slot1").is_empty()}


func _cmd_saves(a: Array) -> Dictionary:
	var slot := String(a[0]) if not a.is_empty() else "slot1"
	return {"slot": slot, "head": SaveGame.head(slot), "last_load": SaveGame.last_load.duplicate(),
			"card_up": get_tree().root.find_child("ContinueCard", true, false) != null}


## #1292: the bar, the glass, the drink (PlayerDrink, BarService).
func _cmd_drink(a: Array) -> Dictionary:
	var dr := player.drink
	var what := String(a[0]) if a.size() > 0 else ""
	await get_tree().physics_frame  # (its look round and the barkeep's answer ask the physics space)
	var out := {}
	match what:
		"bar":
			var bar := get_tree().get_first_node_in_group(&"bars")
			if bar == null:
				return {"ok": false, "error": "no bar with a barkeep in this world"}
			var at: Array = bar.call(&"customer_spot")
			if at.is_empty():
				return {"ok": false, "error": "no barkeep at his bar"}
			player.global_position = at[0]
			player.velocity = Vector3.ZERO
			var to: Vector3 = (at[1] as Vector3) - (at[0] as Vector3)
			player.rotation.y = atan2(-to.x, -to.z)
			await _physics_frames(3)
			out["at_bar"] = dr.bar_here() != null
		"buy":
			out = dr.order(StringName(a[1] if a.size() > 1 else "whiskey"))
			await _physics_frames(2)
		"take":
			for i in 60 * 6:  # (he's pouring it: as you'd stand and watch him)
				if not get_tree().get_nodes_in_group(&"served_glasses").any(func(n: Node) -> bool: return n.has_meta(&"pouring")):
					break
				await get_tree().physics_frame
			var v := dr.vessel_here()
			if v == null:
				# Look at the nearest of yours first, one with a drink in it before an empty.
				var near: GlassProp = null
				var near_d := INF
				for n in get_tree().get_nodes_in_group(&"served_glasses"):
					var g := n as GlassProp
					if g == null or g.broken or g.has_meta(&"pouring") or not g.has_meta(&"served_to") or g.get_meta(&"served_to") != player:
						continue
					var gd := g.global_position.distance_to(player.global_position)
					if gd < 2.0 and gd + (10.0 if g.litres_in() <= 0.001 else 0.0) < near_d:
						near_d = gd + (10.0 if g.litres_in() <= 0.001 else 0.0)
						near = g
				if near != null:
					_look_at_point(near.global_position + Vector3.UP * 0.04)
					await _physics_frames(2)
					v = dr.vessel_here()
			out["took"] = dr.take(v) if v != null else false
		"sip":
			var n := int(a[1]) if a.size() > 1 else 1
			var done := 0
			for i in n:
				if not dr.sip():
					break
				done += 1
				for k in 240:
					await get_tree().physics_frame
					if dr._sip_t < 0.0:
						break
			out["sips"] = done
		"set":
			out["set"] = dr.set_down()
		"drop":
			dr.drop()
			out["dropped"] = true
	var r := dr.report()
	r.merge(out, true)
	r["purse"] = player.purse.cents
	return r


func _cmd_purse(a: Array) -> Dictionary:
	if a.size() > 0 and String(a[0]).is_valid_int():
		player.purse.cents = int(a[0])
	return {"cents": player.purse.cents, "money": PlayerPurse.money(player.purse.cents), "log": player.purse.log.slice(-8)}


func _look_at_point(p: Vector3) -> void:
	var to := p - player.camera.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	var pitch := rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()))
	var was := player.input_enabled
	player.input_enabled = true
	player.add_look(Vector2(0.0, pitch - player.get_pitch_degrees()), false)
	player.input_enabled = was


func _cmd_stand(_a: Array) -> Dictionary:
	if not player.seat.seated():
		return {"ok": false, "error": "you're not sat down"}
	player.seat.use()
	await _settle()
	var out := player.seat.report()
	out["did"] = String(player.seat.last)
	out["at"] = _arr(player.global_position)
	return out


func _cmd_cards(a: Array) -> Dictionary:
	var g := get_tree().get_first_node_in_group(&"card_game") as CardGame
	if g == null:
		return {"ok": false, "error": "no card game (the valley: -- --world=valley, at night)"}
	var verb := String(a[0]) if a.size() > 0 else ""
	var did: Variant = null
	match verb:
		"guests":
			var folk := get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
			var ids := [&"earl", &"drifter", &"earl"]
			var k := 0
			for c: KitProp in g.chairs:
				if c.seated != null or folk == null:
					continue
				var man := folk._make(folk._person(ids[k % ids.size()]))
				man.person_id = StringName("guest_%d" % k)
				man.name = "Guest%d" % k
				man.rng_seed += 100 + k
				k += 1
				get_tree().current_scene.add_child(man)
				man.global_position = Seating.spot(c) - c.global_basis.z * 0.4
				for i in 300:
					if Seating.sit_step(man, c, 1.0 / 60.0):
						break
					await get_tree().physics_frame
			did = k
		"lift":
			if player.cards:
				player.cards.force_lift = a.size() < 2 or a[1] != "off"
			await _physics_frames(30)
		"cheat":
			# #1483: the cheat key held (your deal: off the bottom; your draw: a palm) till `cheat off`.
			if player.cards:
				player.cards.force_cheat = a.size() < 2 or a[1] != "off"
			g.you_cheating = player.cards.force_cheat if player.cards else a.size() < 2 or a[1] != "off"
			did = "cheat %s" % ("on" if g.you_cheating else "off")
		"accuse":
			# #1678: G sat at the table, faced at MAN (or whoever you face): calls him a cheat (CardGame.accuse).
			if not player.seat.seated() or not g.chairs.has(player.seat.chair):
				return {"ok": false, "error": "sit at the card table first (sit n|e|s|w): a cheat's called from your chair"}
			if a.size() > 1:
				var man := _person(a[1])
				if man == null:
					return {"ok": false, "error": "no %s here" % a[1]}
				_face(_chest(man))
				await _physics_frames(2)
			var before := g.last_accused.duplicate()
			await _cmd_press(["shout"])
			await _physics_frames(2)
			did = g.last_accused if g.last_accused != before else "nobody answered (no man awake at the table, or called within accuse_gap_s)"
		"call":
			did = g.you_call()
		"fold":
			did = g.you_fold()
		"raise":
			did = g.you_raise(int(a[1]) if a.size() > 1 else -1)
		"mark":
			did = []
			for x in a.slice(1):
				(did as Array).append(g.you_mark(int(x)))
		"draw":
			did = g.you_draw(a.slice(1).map(func(x: Variant) -> int: return int(x)) if a.size() > 1 else null)
		"turn":
			var ticks := 0
			var most := (float(a[1]) if a.size() > 1 else 30.0) * Engine.physics_ticks_per_second
			while not (g.your_turn() or g.you_drawing) and g.state != &"stopped" and ticks < most:
				await get_tree().physics_frame
				ticks += 1
	if did != null:
		var r := g.report()
		r["did"] = did
		r["your_cards"] = g.your_cards().map(func(c: int) -> String: return Poker.label(c, true))
		return r
	if a.size() > 1 and a[0] == "wait":
		var want := g.hands + int(a[1])
		var ticks := 0
		while g.hands < want and g.state != &"stopped" and ticks < 180 * Engine.physics_ticks_per_second:
			await get_tree().physics_frame
			ticks += 1
	return g.report()


## A nod (pitch) or a shake (yaw): three swings of 12 degrees, a tenth of a second each, back level.
func _cmd_joe(a: Array) -> Dictionary:
	var what := String(a[0]) if a.size() > 0 else "state"
	var man: HumanBody = null
	for n: Node in get_tree().get_nodes_in_group(&"companions"):
		man = n as HumanBody
	if what == "here" and man == null:
		man = CompanionBrain.spawn_beside(player)
		await _physics_frames(10)
	if man == null:
		return {"error": "no Joe: 'joe here' brings him in (or -- --joe)"}
	var b := man.get_node(^"Brain") as CompanionBrain
	var said := ""
	if what in ["wait", "come"] and (what == "wait") == (b.wait_at == Vector3.INF):
		said = b.told(player)
	return {"said": said, "at": [snappedf(man.global_position.x, 0.1), snappedf(man.global_position.z, 0.1)],
		"from_you_m": snappedf(CompanionBrain._flat(man.global_position, player.global_position), 0.1), "waiting": b.wait_at != Vector3.INF,
		"conscious": man.physiology.is_conscious(), "alive": man.physiology.alive, "in_your_line": b.in_your_line(),
		"doing": b.describe(), "stats": b.stats}


var _gloves := {}  # person -> GloveAct


func _cmd_glove(a: Array) -> Dictionary:
	if a.is_empty():
		return {"ok": false, "error": "glove MAN [toss_to X Y Z]"}
	var man := _person(a[0])
	if man == null:
		return {"ok": false, "error": "no one called %s ('read people')" % a[0]}
	var act := _gloves.get(man) as GloveAct
	if act != null and is_instance_valid(act) and not act.done:
		return {"person": a[0], "phase": act.phase, "t": snappedf(act.t, 0.01)}
	act = GloveAct.put_on(man, street, "l")
	if act == null:
		return {"ok": false, "error": "%s has no Skin_whole to make a glove from (a Studio man has)" % a[0]}
	if a.size() >= 5 and a[1] == "toss_to":
		act.toss_to = _vec(a, 2)
	_gloves[man] = act
	await _physics_frames(2)  # (worn a moment before he starts)
	act.begin()
	return {"person": a[0], "phase": act.phase, "glove": act.glove.report.get("points", 0),
			"toss_to": _arr(act.toss_to) if act.toss_to.is_finite() else "out to his right",
			"off_after_s": snappedf(float(act.tune.draw_at) + float(act.tune.draw), 0.1)}


func _cmd_nod(_a: Array) -> Dictionary:
	return await _head(Vector2(0.0, -1.0))


func _cmd_shake(_a: Array) -> Dictionary:
	return await _head(Vector2(1.0, 0.0))


func _head(axis: Vector2) -> Dictionary:
	var yaw0 := player.rotation.y
	var pitch0 := player.get_pitch_degrees()
	for k: float in [0.5, 1.0, 0.5, 0.0, -0.5, -1.0, -0.5, 0.0, 0.5, 1.0, 0.5, 0.0]:
		_set_view(yaw0 - deg_to_rad(axis.x * 12.0 * k), pitch0 + axis.y * 12.0 * k)
		await _physics_frames(3)
	return {"facing": _facing(), "pitch": snappedf(player.get_pitch_degrees(), 0.1)}


func _cmd_moment_result(a: Array) -> Dictionary:
	if _moment == null or not is_instance_valid(_moment) or _moment.is_queued_for_deletion():
		_moment = get_tree().get_first_node_in_group(&"moment") as Moment
		for m in get_tree().get_nodes_in_group(&"moment"):
			if not (m as Node).is_queued_for_deletion():
				_moment = m as Moment
	if _moment == null or not is_instance_valid(_moment):
		return {"ok": false, "error": "no moment running (moment NAME)"}
	# An act over that started the next (`next_act`: the camp's hideout, the hideout's cabin): that one now
	# (#1530's playtest: moment_result still read the camp with the hideout on).
	while _moment.done and _moment.get(&"next_act") is Moment and is_instance_valid(_moment.get(&"next_act")):
		_moment = _moment.get(&"next_act") as Moment
	if a.size() > 0 and a[0] == "wait":
		var limit := float(a[1]) if a.size() > 1 else 40.0
		var ticks := 0
		while not _moment.done and ticks < int(limit * Engine.physics_ticks_per_second):
			await get_tree().physics_frame
			ticks += 1
	return _moment.result()


func _cmd_gang(_a: Array) -> Dictionary:
	var town := _town()
	if town == null:
		return {"ok": false, "error": "no TownLife"}
	if town.gang.is_empty() or town.gang.all(func(g): return not is_instance_valid(g)):
		town.bring_gang()
	await _physics_frames(3)
	return {"gang": town.gang.filter(func(g): return is_instance_valid(g)).map(func(g): return String(g.person_id))}


func _cmd_fight(a: Array) -> Dictionary:
	var town := _town()
	if town and (town.gang.is_empty() or town.gang.all(func(g): return not is_instance_valid(g))):
		town.bring_gang()
		await _physics_frames(3)
	var who: Array = []
	if a.size() > 0:
		var p := _person(a[0])
		if p:
			who = [p]
	elif town:
		who = town.gang.filter(func(g): return is_instance_valid(g))
	var turned: Array = []
	for man: HumanBody in who:
		var brain := man.get_node_or_null(^"Brain") as OutlawBrain
		if brain and brain.relations:
			brain.relations.provoke(player)
			turned.append(String(man.person_id))
	await _physics_frames(2)
	return {"ok": not turned.is_empty(), "turned": turned}


func _cmd_dynamite(a: Array) -> Dictionary:
	if a.size() < 3:
		return {"ok": false, "error": "dynamite X Y Z [FUSE] [STICKS]"}
	var s := DynamiteStick.make(street, _vec(a, 0), Vector3.ZERO, float(a[3]) if a.size() > 3 else -1.0, int(a[4]) if a.size() > 4 else 1)
	s.light()
	return {"fuse": snappedf(s.fuse_left, 0.1), "sticks": s.sticks, "kg": snappedf(s.kg, 0.01)}


func _cmd_bundle(a: Array) -> Dictionary:
	if a.size() < 3:
		return {"ok": false, "error": "bundle X Y Z [STICKS]"}
	var at := _vec(a, 0)
	var s := DynamiteStick.make(street, at, Vector3.ZERO, Blast.t().plant_fuse_seconds, int(a[3]) if a.size() > 3 else Blast.t().bundle_sticks)
	var on: Object = null
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.4
	q.shape = ball
	q.transform = Transform3D(Basis(), at)
	q.collision_mask = Layers.WORLD
	var best := INF
	for h in World.space(street).intersect_shape(q, 16):
		var c: Object = h.collider
		if c is StructureMember and (c as StructureMember).global_position.distance_to(at) < best:
			best = (c as StructureMember).global_position.distance_to(at)
			on = c
	if on:
		s.stick_to(on)
	else:
		s.planted = true  # set on the ground: it lies there
	s.wire()
	return {"sticks": s.sticks, "kg": snappedf(s.kg, 0.01), "on": String((on as Node).name) if on else "ground",
		"wired": DynamiteStick.bundles_set(get_tree()).size()}


func _cmd_plunge(a: Array) -> Dictionary:
	var spread := int(a[0]) if a.size() > 0 else -1
	var at := player.global_position if player else Vector3.ZERO
	var n := DynamiteStick.fire_wired(get_tree(), at, spread)
	await _physics_frames(maxi(n * maxi(spread, 1), 1) + 2)
	return {"fired": n}


func _cmd_smoke(a: Array) -> Dictionary:
	var fire := FireSystem.find(get_tree())
	if fire == null:
		return {"ok": false, "error": "no FireSystem"}
	if a.size() >= 3:
		return {"at": _vec(a, 0), "smoke": snappedf(fire.smoke_at(_vec(a, 0)), 0.001)}
	var out: Array = []
	for f: SmokeField in fire.find_children("*", "SmokeField", false, false):
		var bytes: PackedByteArray = f.grid.call(&"bytes", 1.0)
		var most := 0
		for b in bytes:
			most = maxi(most, b)
		out.append({"structure": String(f.structure.structure_id) if f.structure else "", "box": [f.origin, f.box().end],
			"cells": [f.dims.x, f.dims.y, f.dims.z], "total": snappedf(f.total(), 0.01), "thickest": snappedf(most / 255.0, 0.01),
			"burning_vents": f._vents.size(), "drawn": f._fog != null})
	return {"available": SmokeField.available(), "fields": out}


func _cmd_ignite(a: Array) -> Dictionary:
	var fire := FireSystem.find(get_tree())
	if fire == null:
		return {"ok": false, "error": "no FireSystem"}
	var m: StructureMember
	if a.size() >= 3:
		var at := _vec(a, 0)
		var best := 3.0
		for n in street.find_children("*", "StructureMember", true, false):
			var sm := n as StructureMember
			if sm.broken or sm.burning:
				continue
			var d: float = sm.world_aabb().get_center().distance_to(at)
			if d < best:
				best = d
				m = sm
	else:
		var hit := _look_hit()
		m = hit.get("collider") as StructureMember
	if m == null:
		return {"ok": false, "error": "no timber there"}
	fire.ignite(m)
	return {"member": String(m.member_id)}


func _cmd_read(a: Array) -> Dictionary:
	var what: String = a[0] if a.size() > 0 else "all"
	var out := {}
	if what in ["frame", "all"]:
		out["frame"] = _frame()
	if what in ["player", "all"]:
		out["player"] = _player_state()
	if what in ["people", "all"]:
		out["people"] = _people()
	if what in ["look", "all"]:
		out["look"] = _looking_at()
	if what == "screen":
		out["screen"] = screen_text.report(int(a[1]) if a.size() > 1 else 20)
	if what == "places":
		var ps := {}
		for n: StringName in _places().points:
			ps[String(n)] = _arr(_places().points[n])
		out["places"] = ps
	if what in ["counts", "all"]:
		out["counts"] = _counts()
	if what == "fetch":
		var vf := get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
		out["fetch"] = vf.fetch.report() if vf != null and vf.fetch != null else {}
	if what == "news":
		var vf := get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
		out["news"] = vf.news.report() if vf != null and vf.news != null else {}
	if what == "regard":
		var vf := get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
		out["regard"] = vf.regard.report() if vf != null and vf.regard != null else {}
		out["barks"] = vf.barks.log.slice(-30) if vf != null and vf.barks != null else []
	if what == "folk":
		var vf := get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
		out["folk"] = vf.report() if vf != null else {}
	if what == "room":
		var vf := get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
		out["room"] = vf.room.report() if vf != null and vf.room != null else {}
	if out.is_empty():
		return {"ok": false, "error": "read frame|player|people|look|places|counts|fetch|news|regard|room|folk|screen [N]|all"}
	return out


func _cmd_notebook(a: Array) -> Dictionary:
	var nb := player.notebook if player != null else null
	if nb == null:
		return {"ok": false, "error": "no notebook (the player has none)"}
	var word := String(a[0]) if a.size() > 0 else ""
	var clock := get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	match word:
		"open", "shut", "close":
			if nb.open != (word == "open"):
				nb.toggle()
		"write":
			var ids: Array = a.slice(1)
			var day := clock.day if clock else 1
			var hour := clock.time_of_day if clock else 8.0
			if ids.size() >= 3 and String(ids[-1]).is_valid_float() and String(ids[-2]).is_valid_int():
				day = int(ids[-2])
				hour = float(ids[-1])
				ids = ids.slice(0, ids.size() - 2)
			for id: String in ids:
				StoryState.set_fact(Notebook.FACT + id, true, day, hour)
		"list":
			var w := Notebook.written(nb._data)
			if w.is_empty():
				return {"ok": false, "error": "nothing written to hang a list on"}
			var items: Array = []
			for it: String in " ".join(PackedStringArray(a.slice(1))).split(";", false):
				var t := it.strip_edges()
				items.append({"text": t.trim_prefix("~"), "done": t.begins_with("~")})
			for e: Dictionary in nb._data.get("entries", []):
				if String(e.id) == String(w[0].id):
					e["list"] = items
	if nb.open:
		nb._fill()
	return {"open": nb.open, "entries": nb.page_entries()}


func _cmd_pause(a: Array) -> Dictionary:
	var on := a.is_empty() or String(a[0]).to_lower() in ["on", "1", "true", "yes"]
	get_tree().paused = on
	return {"paused": on, "screen_t": snappedf(screen_text.clock, 0.01)}


func _cmd_events(a: Array) -> Dictionary:
	var n := int(a[0]) if a.size() > 0 else 20
	return {"events": _events.slice(maxi(_events.size() - n, 0))}


# -- The labs' own commands (docs/briefs/labs.md) ------------------------------------------------

## Each lab folder's bridge.gd, if it has one: a BridgeLab child answering the commands it names.
## A name the bridge or an earlier lab (by folder name) already answers is refused, and said so.
func _load_labs() -> void:
	if not DirAccess.dir_exists_absolute(labs_dir):
		return
	var folders := DirAccess.get_directories_at(labs_dir)
	folders.sort()
	for folder in folders:
		var path := labs_dir.path_join(folder).path_join("bridge.gd")
		if not ResourceLoader.exists(path):
			continue
		var script := load(path) as GDScript
		var lab: Variant = script.new() if script and script.can_instantiate() else null
		if not lab is BridgeLab:
			_labs[folder] = "not loaded: %s isn't a BridgeLab" % path
			push_warning("[bridge] " + _labs[folder])
			if lab is Object and not lab is RefCounted:
				(lab as Object).free()
			continue
		lab.name = folder
		lab.bridge = self
		var mine: Array = []
		var refused: Array = []
		for cmd: String in (lab as BridgeLab).commands():
			if HELP.has(cmd) or _lab_commands.has(cmd) or not lab.has_method("_cmd_" + cmd):
				refused.append(cmd)
			else:
				mine.append(cmd)
		if not refused.is_empty():
			push_warning("[bridge] %s: commands not added (taken, or no _cmd_ method): %s" % [folder, ", ".join(refused)])
		for cmd: String in mine:
			_lab_commands[cmd] = lab
		_labs[folder] = mine if refused.is_empty() else {"commands": mine, "refused": refused}
		add_child(lab)
		print("[bridge] lab %s: %s" % [folder, ", ".join(mine)])


# -- What's going on -----------------------------------------------------------------------------

var _shots := 0
var _spawned := 0


func _listen_to_events() -> void:
	_hook(Events.shot_fired, func(_o: Vector3, _d: Vector3, shooter: Node) -> void:
		if shooter == player:
			_shots += 1
		_log("shot", "%s fired" % _who(shooter)))
	_hook(Events.spoke, func(who: Node, text: String) -> void: _log("said", "%s: \"%s\"" % [_who(who), text]))
	_hook(Events.overheard, func(who: Node, text: String, info: Dictionary) -> void:
		_log("overheard", "%s: \"%s\" (clarity %.2f%s)" % [_who(who), text, float(info.get("clarity", 0.0)),
				", " + String(info.get("delivery")) if String(info.get("delivery", "")) != "" else ""]))
	_hook(Events.person_left, func(who: Node, why: StringName) -> void:
		_log("left", "%s left town (%s)" % [_who(who), "his day done, while you were out" if why == &"day_done" else "rode out"]))
	# What the screen told you (a wound, the gun you can't hold, coming round): #595's gun lost without a word.
	_hook_screen.call_deferred()
	_hook(Events.body_hit, func(info: Dictionary) -> void:
		if info.get("kind") == &"blast":  # what the blast did to him, not a "hit" in the chest (#488)
			_log("hit", "%s caught by the blast: %s" % [_who(info.get("person")), ", ".join(info.get("harm", []))])
			return
		if info.get("kind") == &"blow" and not info.has("pushed"):  # a fall, a knock: not a "hit" before any shot (#1248)
			_log("knock", "%s took a knock on the %s: %s" % [_who(info.get("person")), info.get("segment", "?"), ", ".join(info.get("harm", []))])
			return
		var how := " (graze)" if info.get("graze", false) else (" (a push: %s)" % info.pushed if info.has("pushed") else "")
		_log("hit", "%s hit in the %s%s" % [_who(info.get("person")), info.get("segment", "?"), how]))
	_hook(Events.person_fell, func(p: Node, conscious: bool) -> void: _log("fell", "%s went down%s" % [_who(p), "" if conscious else ", out cold"]))
	_hook(Events.person_died, func(p: Node, cause: StringName) -> void: _log("died", "%s died (%s)" % [_who(p), cause]))
	_hook(Events.person_surrendered, func(p: Node) -> void:
		var awake := not (p is HumanBody) or (p as HumanBody).physiology.is_conscious()
		_log("surrendered", ("%s gave up" if awake else "%s taken, out cold") % _who(p)))  # (#2083: never "gave up" out cold)
	# Your "Drop it!" (or calling a man out) was only on the screen: the D+ playtest's shouts read as
	# doing nothing. It's a threat that frightens, not an order (OutlawBrain._on_shouted).
	_hook(Events.shouted, func(who: Node, kind: StringName) -> void:
		_log("shout", "%s shouted %s" % [_who(who), "\"Drop it!\"" if kind == &"drop_it" else "a man out" if kind == &"call_out" else String(kind)]))
	_hook(Events.hat_shot, func(p: Node, s: Node, _at: Vector3) -> void: _log("hat", "%s shot %s's hat off" % [_who(s), _who(p)]))
	_hook(Events.exploded, func(at: Vector3, kg: float) -> void: _log("blast", "%.2f kg went off at %s" % [kg, _arr(at)]))
	_hook(Events.callout, func(s: Node, kind: StringName, about: Node, _at: Vector3) -> void:
		_log("callout", "%s called %s%s" % [_who(s), kind, " (%s)" % _who(about) if about else ""]))
	# What broke, named by what it's part of (#1095: "20 pieces of timber broke" for one shot said
	# nothing true: it was a kit prop gone loose, falling whole as one body, each member counted).
	# The breaker's watch (the town gate's fault 5, #1167: one shot into the sky once logged 214
	# timbers of a walk broken, not reproduced): the last shot and what it struck, and where you stood,
	# logged once with any break of `BIG_BREAK` members or more.
	_hook(Events.shot_fired, func(o: Vector3, d: Vector3, sh: Node) -> void:
		_last_shot = {"t": _game_seconds(), "from": _arr(o), "dir": _arr(d), "by": _who(sh), "hit": ""})
	_hook(Events.bullet_hit, func(info: Dictionary) -> void:
		if not _last_shot.is_empty() and String(_last_shot.hit) == "":
			_last_shot.hit = "%s%s at %s" % [_who(info.get("collider")), " member " + String(info.member_id) if info.get("member_id", &"") != &"" else "", _arr(info.get("position", Vector3.ZERO))])
	_hook(Events.member_broken, func(id: StringName) -> void:
		var whole := _whose_member(id)
		if not _events.is_empty() and _events[-1].kind == "broke" and float(_events[-1].t) > _game_seconds() - 1.0:
			_events[-1].count += 1
			var by: Dictionary = _events[-1].by
			by[whole] = int(by.get(whole, 0)) + 1
		else:
			_log("broke", "")
			_events[-1]["count"] = 1
			_events[-1]["by"] = {whole: 1}
		_events[-1].text = _broke_text(_events[-1].by)
		if int(_events[-1].count) == BIG_BREAK:
			var at := "you at %s yaw %.0f pitch %.1f" % [_arr(player.global_position), rad_to_deg(player.rotation.y), player.get_pitch_degrees()] if player != null and is_instance_valid(player) else ""
			var shot := "the last shot %.1f s before: %s from %s along %s, hit %s" % [_game_seconds() - float(_last_shot.t), _last_shot.by, _last_shot.from, _last_shot.dir, _last_shot.hit if _last_shot.hit != "" else "nothing"] if not _last_shot.is_empty() else "no shot"
			_log("big_break", "%d+ members broke (%s among them): %s; %s" % [BIG_BREAK, id, shot, at]))
	_hook(Events.near_miss, func(p: Node, s: Node, d: float, _at: Vector3, _sp: float, _tu: bool) -> void:
		if p == player:
			_log("near_miss", "a round from %s passed %.1f m from you" % [_who(s), d]))


func _hook_screen() -> void:
	if player != null and is_instance_valid(player) and player.wounds != null:
		_hook(player.wounds.shown, func(text: String) -> void: _log("screen", text.replace("\n", " / ")))


## A break this big is logged with its breaker (`big_break`).
const BIG_BREAK := 20
var _last_shot := {}


## The events' line for what broke: "Raid_barrel went loose (fell whole)", "Building_doctor: 2
## members broke".
static func _broke_text(by: Dictionary) -> String:
	var parts: PackedStringArray = []
	for w: String in by:
		if w.ends_with(LOOSE):
			parts.append("%s went loose (fell whole)" % w.trim_suffix(LOOSE))
		else:
			parts.append("%s: %d member%s broke" % [w, by[w], "" if int(by[w]) == 1 else "s"])
	return "; ".join(parts)
const LOOSE := "#loose"


## What a broken member belongs to (a building, a kit prop: its node's name, marked LOOSE if it's a
## kit prop gone loose whole), for the events (#1095); its id's first part if no structure has it.
func _whose_member(id: StringName) -> String:
	var any := ""
	for n: Node in get_tree().get_nodes_in_group(&"structures"):
		var st := n as Structure
		if st == null or not st.members.has(id):
			continue
		var m := st.members[id] as StructureMember
		var named := String(st.name) + (LOOSE if st is KitProp and (st as KitProp).loose else "")
		if m != null and is_instance_valid(m) and m.broken:
			return named  # (kit props share their members' ids: the one that's broken)
		if any == "":
			any = named
	return any if any != "" else String(id).get_slice("/", 0)


func _log(kind: String, text: String) -> void:
	_events.append({"t": snappedf(_game_seconds(), 0.1), "kind": kind, "text": text})
	if _events.size() > 300:
		_events.pop_front()


func _who(n: Variant) -> String:
	if n == null or not is_instance_valid(n):
		return "someone"
	if n == player:
		return "you"
	if n is HumanBody:
		return String((n as HumanBody).person_id)
	return String((n as Node).name)


func _frame() -> Dictionary:
	var fps := maxf(Engine.get_frames_per_second(), 1.0)
	# The frame's own process and physics, the last second's means (the bug report's ring; Godot's
	# TIME_PROCESS / TIME_PHYSICS_PROCESS are a second's worst frame and worst single tick, #435).
	var rec := get_tree().root.find_child("BugRecorder", true, false) as BugRecorder
	var sec: Dictionary = rec.perf.last_second() if rec and rec.perf_on else {}
	return {"fps": fps, "frame_ms": snappedf(1000.0 / fps, 0.1),
		"process_ms": snappedf(float(sec.get("process_ms", 0.0)), 0.01),
		"physics_ms": snappedf(float(sec.get("physics_ms", 0.0)), 0.01),
		"ticks": snappedf(float(sec.get("ticks", 0.0)), 0.01),
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"render_cpu_ms": snappedf(float(sec.get("render_cpu_ms", 0.0)), 0.01),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		# Frames drawn since the start: under Movie Maker one a film frame, so a film's clock (#1855).
		"drawn": Engine.get_frames_drawn(),
		"clock": _clock().get_clock_text() if _clock() else ""}


func _player_state() -> Dictionary:
	var w := player.wounds
	var out := {"at": _arr(player.global_position), "facing": _facing(), "pitch": snappedf(player.get_pitch_degrees(), 0.1),
		"crouching": player.is_crouching, "crawling": player.is_crawling, "weapon": _weapon_line(), "movement": String(player.movement),
		"speed": snappedf(player.get_horizontal_speed(), 0.01), "motion": player.motion.describe()}
	if player.seat:
		out["seat"] = player.seat.report()
	if player.carry:
		out["carry"] = player.carry.report()
	if player.give_way:
		out["give_way"] = player.give_way.describe()  # #1939: men stepping aside, contact, counts
	if player.knock:
		out["knock"] = player.knock.report()
		out["sleep"] = player.sleep.report()
	if player.drink:
		out["drink"] = player.drink.report()
		out["purse"] = player.purse.cents
	if w and w.physiology:
		out["blood_ml"] = int(w.physiology.blood_ml)
		out["alive"] = w.physiology.alive
		out["conscious"] = w.physiology.is_conscious()
		out["wounds"] = w.physiology.wounds
		out["how"] = w.physiology.describe()
	return out


func _people() -> Array:
	var out := []
	for n in get_tree().get_nodes_in_group(&"people"):
		var man := n as HumanBody
		if man == null or not is_instance_valid(man) or man.physiology == null:
			continue
		var at := _lies(man)
		var rel := at - player.global_position
		var e := {"name": String(man.person_id), "model": String(man.body_model), "at": _arr(at), "distance_m": snappedf(rel.length(), 0.1),
			"bearing": _bearing(rel), "alive": man.physiology.alive, "conscious": man.physiology.is_conscious(),
			# Armed is a gun on him, in his hand or his holster (#607: `has_gun` is whether he was given
			# one, so men who'd dropped theirs to give up still read armed).
			"armed": man.held_gun != null, "wounds": man.wounds.size()}
		# Every injury (blows and bruises too, not only holes: #1125's "0 wounds" was a bruised man) and his blood.
		if man.physiology.wounds > man.wounds.size() or man.physiology.blood_ml < man.physiology.tuning.blood_ml:
			e["injuries"] = man.physiology.wounds
			e["blood_ml"] = int(man.physiology.blood_ml)
		var brain := man.get_node_or_null(^"Brain")
		if brain is OutlawBrain:
			e["mood"] = OutlawBrain.Mood.keys()[brain.mood].to_lower()
			if man.physiology.alive and not man.physiology.is_conscious() and brain.mood != OutlawBrain.Mood.DEAD:
				e["mood"] += ", out cold"  # a man who gave up and then fainted (the D+ playtest's Brody)
			e["tactic"] = OutlawBrain.Tactic.keys()[brain.tactic].to_lower()
			if brain.arrested_by != null:
				e["arrested"] = "following" if brain.follow else "waiting"
			if brain.relations:
				e["toward_you"] = Relations.Stance.keys()[brain.relations.stance(player)].to_lower()
			# What he has of you (#1125: "spotted" called at 100 m): sees you, his sight's reach on you as you're lit.
			if brain.senses and brain.senses.known.has(player):
				e["sees_you"] = brain.senses.sees(player)
				e["sight_on_you_m"] = snappedf(brain.senses.range_to(player), 0.1)
		elif brain is CivilianBrain:
			e["mood"] = CivilianBrain.Mood.keys()[brain.mood].to_lower()
			if brain.reaction != null and brain.reaction.describe() != "":
				e["reaction"] = brain.reaction.describe()
		out.append(e)
	out.sort_custom(func(x, y) -> bool: return x.distance_m < y.distance_m)
	return out


func _looking_at() -> Dictionary:
	var hit := _look_hit()
	if hit.is_empty():
		return {"what": "nothing within 80 m (sky)"}
	var c: Object = hit.collider
	var d := snappedf((hit.position as Vector3).distance_to(_view_camera().global_position), 0.1)
	var out := {"distance_m": d}
	if c is StructureMember:
		var m := c as StructureMember
		var s := m.get_parent()
		while s and not s is Structure:
			s = s.get_parent()
		out["what"] = "%s %s of %s" % [m.wood, m.kind, (s as Structure).structure_id if s else "?"]
		out["member"] = String(m.member_id)
		out["burning"] = m.burning
	else:
		var n := c as Node
		var man: Node = n
		while man and not man is HumanBody:
			man = man.get_parent()
		if man:
			out["what"] = "%s (person)" % (man as HumanBody).person_id
		else:
			out["what"] = String(n.name) if n else "?"
	return out


func _counts() -> Dictionary:
	var fire := FireSystem.find(get_tree())
	var burning := 0
	var broken := 0
	for s in street.find_children("*", "StructureMember", true, false):
		if s.broken:
			broken += 1
		if s.burning:
			burning += 1
	return {"members_broken": broken, "members_burning": burning, "people": get_tree().get_nodes_in_group(&"people").size(),
		"fire": fire != null}


func _weapon_line() -> String:
	var w := player.weapon
	if w == null:
		return "none"
	var kind := "revolver" if w is RevolverViewmodel else "shotgun" if w is ShotgunViewmodel else "rifle" if w is Winchester73Viewmodel else "dynamite" if w is DynamiteViewmodel else "bucket" if w is BucketViewmodel else "plunger" if w is PlungerViewmodel else "?"
	var drawn := w.drawn
	var loads := ""
	if "state" in w and w.state and w.state.has_method("to_dict"):
		var st: Dictionary = w.state.to_dict()
		if st.has("chambers"):
			loads = ", %d loaded, %d on the belt" % [(st.chambers as Array).count(1), int(st.get("belt", 0))]
		elif st.has("tube"):
			loads = ", %d in the tube, chamber %s, %d on the belt%s" % [int(st.tube), ["empty", "loaded", "spent", "dud"][int(st.chamber)],
					(w as Winchester73Viewmodel).state.belt(), ", lever open" if st.lever_open else ""]
		elif st.has("barrels"):
			loads = ", %d loaded, %d cocked%s" % [(st.barrels as Array).count(1), (st.cocked as Array).count(true), ", open" if st.open else ""]
		if st.has("hammer"):
			loads += ", hammer %s" % ["down", "half cock", "cocked"][int(st.hammer)]
	if w is BucketViewmodel:
		loads = ", %.0f l of water%s" % [(w as BucketViewmodel).litres, ", filling" if (w as BucketViewmodel).filling > 0.0 else ""]
	var why := w.why_not_usable()
	if why != "" and why != "your hands are pressing on a wound":
		loads += " (you can't hold it: %s)" % why
	# Whether the sights are up (#607: nothing said so; `hold aim` holds them, `release aim` lets go).
	return "%s %s%s" % [kind, ("in hand, aimed" if w.aiming else "in hand") if drawn else "put away", loads]


# -- Helpers -------------------------------------------------------------------------------------

func _vec(a: Array, i: int) -> Vector3:
	return Vector3(float(a[i]), float(a[i + 1]), float(a[i + 2]))


func _arr(v: Vector3) -> Array:
	return [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]


## Degrees: 0 = north (-Z, toward the saloon side), 90 = east (+X).
func _facing() -> float:
	var f := -player.global_basis.z
	return snappedf(fposmod(rad_to_deg(atan2(f.x, -f.z)), 360.0), 1.0)


## Where a point is from where you face: "ahead", "12° right", "behind".
func _bearing(rel: Vector3) -> String:
	var f := -player.global_basis.z
	var ang := rad_to_deg(Vector2(f.x, f.z).angle_to(Vector2(rel.x, rel.z)))
	if absf(ang) < 8.0:
		return "ahead"
	if absf(ang) > 150.0:
		return "behind"
	return "%d° %s" % [int(absf(ang)), "right" if ang > 0.0 else "left"]


## Press or let go of an action as a key would: through the input events (Input.action_press
## from a physics callback isn't "just pressed" to the guns, which read their keys in _process).
func _act(down: bool, action: StringName, strength := 1.0) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = down
	ev.strength = strength if down else 0.0
	Input.parse_input_event(ev)


func _set_view(yaw: float, pitch_degrees: float) -> void:
	# The body feels the turn as if you'd made it (the gun lags it, you lean into it at speed).
	player.motion.looked(Vector2(rad_to_deg(angle_difference(yaw, player.rotation.y)), 0.0))
	player.rotation.y = yaw
	var delta := pitch_degrees - player.get_pitch_degrees()
	var was := player.input_enabled
	player.input_enabled = true
	player.add_look(Vector2(0.0, delta))
	player.input_enabled = was


func _face(target: Vector3) -> void:
	var eye := player.camera.global_position
	var to := target - eye
	_set_view(atan2(-to.x, -to.z), rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length())))


func _view_camera() -> Camera3D:
	return _free_camera if _free_camera else player.camera


func _look_hit() -> Dictionary:
	var cam := _view_camera()
	var from := cam.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * 80.0)
	q.exclude = [player.get_rid()]
	q.collide_with_areas = false
	return World.space(cam).intersect_ray(q)


## What a real player would see along the sights: what's first in the line to `aim` on him (a post,
## a batwing: his ball stops there as yours does) and which of his parts there's a clear line to
## (#595: the D+ playtest aimed at men's middles behind posts while they shot at its head).
func _line_to(man: HumanBody, aim: Vector3) -> Dictionary:
	var cam := _view_camera()
	var from := cam.global_position
	var space := World.space(cam)
	var passed: Array = []
	var first := _first_on(space, from, aim, man, passed, true)
	var out := {}
	if first != "":
		out["in_the_way"] = first
	if not passed.is_empty():
		out["a_ball_goes_through"] = passed  # (#607: a batwing called "in the way", and balls went through it)
	# The ball leaves the barrel, not your eye: from the hip it's a hand's width under it, and a bar
	# your eye clears it may not (#607: crouched behind the bar, "clear", and a dozen shots into its
	# frieze). Aimed, the barrel's at your eye.
	var w := player.weapon
	if w != null and w.drawn and w.get(&"model") != null and (w.get(&"model") as Node).get(&"muzzle") != null:
		var mz: Vector3 = ((w.get(&"model") as Node).get(&"muzzle") as Node3D).global_position
		var from_barrel := _first_on(space, mz, aim, man, [], true)
		if from_barrel != first:
			var sight := (aim - from).normalized()
			var off := (mz - from) - sight * (mz - from).dot(sight)
			out["from_the_barrel"] = "%s (the barrel %.0f cm off your line of sight%s)" % [from_barrel if from_barrel != "" else "clear",
					off.length() * 100.0, ", aimed" if w.aiming else ", from the hip: aim and it's at your eye"]
	var clear: Array = []
	for sid: StringName in [&"head", &"neck", &"chest", &"abdomen", &"pelvis", &"upper_arm_r", &"upper_arm_l", &"thigh_r", &"thigh_l"]:
		if man.parts.has(sid) and _first_on(space, from, (man.parts[sid] as Node3D).global_position, man) == "":
			clear.append(String(sid))
	out["clear_to"] = clear
	return out


## The first thing a ball would meet from `from` to `to` short of `man` ("" if it's him or nothing).
## `through`: carry on past what a ball goes through (listing it in `passed`); otherwise it's what
## your eyes meet (`clear_to`: #607, a part behind a wall board a ball goes through isn't "clear").
func _first_on(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, man: HumanBody, passed: Array = [], skip := false) -> String:
	var ex: Array[RID] = [player.get_rid()]
	for _i in 8:
		var q := PhysicsRayQueryParameters3D.create(from, to + (to - from).normalized() * 0.3, Layers.BULLETS)
		PartsSync.along(q.from, q.to)
		q.exclude = ex
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return ""
		var c: Object = hit.collider
		var d := snappedf((hit.position as Vector3).distance_to(from), 0.1)
		var who: Variant = c.get_meta(&"human_body") if c.has_meta(&"human_body") else null
		if who == man or (c.has_meta(&"hat_of") and c.get_meta(&"hat_of") == man):
			return ""
		if c is StructureMember:
			var m := c as StructureMember
			if m.kind == &"glass":
				ex.append(m.get_rid())  # (a ball goes through a pane)
				continue
			var through := _ball_through(m, hit.position, (to - from).normalized())
			var what := "%s %s at %.1f m (%s)" % [m.wood, m.kind, d, through]
			if skip and through.begins_with("a ball goes through"):
				passed.append(what)
				ex.append(m.get_rid())
				continue
			return what
		if who is HumanBody:
			return "%s at %.1f m" % [(who as HumanBody).person_id, d]
		return "%s at %.1f m" % [String((c as Node).name) if c is Node else "something", d]
	return ""


## Whether a revolver ball goes through `m` on this line, as Ballistics charges it (each solid stretch
## its thickness times the wood's resistance, against the ball's energy at the muzzle): the third
## playtest's `look` called a batwing "in the way" and its balls went through it.
func _ball_through(m: StructureMember, at: Vector3, dir: Vector3) -> String:
	var bt: BallisticsTuning = load("res://config/ballistics.tres")
	var rt: RevolverTuning = load("res://config/revolver.tres")
	var runs := m.solid_runs(at, dir)
	var thick := 0.0
	for i in range(0, runs.size(), 2):
		thick += runs[i + 1] - runs[i]
	if runs.is_empty():
		thick = m.exit_distance(at, dir)
	var cost := thick * 100.0 * float(bt.resistance_by_wood.get(m.wood, bt.default_resistance))
	var energy := 0.5 * rt.bullet_mass * rt.muzzle_velocity * rt.muzzle_velocity
	return "a ball goes through its %.0f cm" % (thick * 100.0) if cost < energy * 0.8 else "stops a ball: %.0f cm of it" % (thick * 100.0)


func _chest(man: HumanBody) -> Vector3:
	var chest := man.parts.get(&"chest") as Node3D
	return chest.global_position if chest else man.global_position + Vector3.UP * 1.3


func _person(name: String) -> HumanBody:
	for n in get_tree().get_nodes_in_group(&"people"):
		if n is HumanBody and String((n as HumanBody).person_id).to_lower() == name.to_lower():
			return n
	return null


## Where a man is: his root while he stands; limp, his pelvis (the root stays where he went limp,
## #562: `read people` gave a dead man's spawn point for where he lay).
static func _lies(man: HumanBody) -> Vector3:
	var pelvis := man.parts.get(&"pelvis") as Node3D
	if man.limp and pelvis != null and is_instance_valid(pelvis):
		return pelvis.global_position
	return man.global_position


func _town() -> TownLife:
	return street.get_node_or_null(^"TownLife") as TownLife


func _places() -> Waypoints:
	if street is ValleyWorld:
		return (street as ValleyWorld).places()  # the valley's places (G4: ValleyMarkers)
	var t := _town()
	return t.places if t else Waypoints.test_street()


func _clock() -> DayCycle:
	return street.find_child("DayCycle", true, false) as DayCycle

## Events this connects to, let go of when it leaves the tree: they're lambdas, and a lambda isn't
## disconnected when its node is freed (the next event would call into a freed node).
var _hooks: Array = []


func _hook(sig: Signal, f: Callable) -> void:
	sig.connect(f)
	_hooks.append([sig, f])


func _unhook() -> void:
	for h: Array in _hooks:
		var sig := h[0] as Signal
		if is_instance_valid(sig.get_object()) and sig.is_connected(h[1]):  # (a reload freed the old player's)
			sig.disconnect(h[1])
	_hooks.clear()
