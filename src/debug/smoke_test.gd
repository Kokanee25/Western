class_name SmokeTest
extends Node
## The exported builds' smoke test (docs/briefs/automated-checks.md, item 5): `-- --smoke-test` on
## any build, a release export included. 30 s of the street with things happening (the gang rides
## in, a stick goes off out of the way, a member's set alight, a shot), every engine and script
## error counted, then one line and quit: "[smoke] ok ..." with exit 0, or "[smoke] FAILED ..."
## with exit 1; `--smoke-out=FILE` writes the same lines there too (a Windows export's console
## output may not reach the shell that started it). CI runs it on each export on its own runner
## (.github/workflows/build.yml, smoke). Drawn, the clock starts at the first frame on screen (in
## software Vulkan on a CI runner the first takes ~50 s of shader compiling), and each event waits
## for a few frames after the last, so no effect's first draw is left for the frame it quits on.
## On the desktop it fails without the native plugin (an export once shipped without it).
## A plain start is the valley (G8, #1098); `-- --world=town` the old street. With a mission (any
## `--mission=` the Missions table names): then it fails if the mission never started; with
## `--missions` (the table on), if it started nothing. The nightly runs those legs (#863, #1390,
## .github/workflows/nightly.yml, smoke).

const SECONDS := 30.0
const EVENTS := ["gang", "blast", "fire", "shot"]
const AT := [2.0, 8.0, 12.0, 16.0]  # seconds from the start
const FRAMES_BETWEEN := 3  # frames drawn after an event before the next, and before the end

class Catcher:
	extends Logger
	var errors: PackedStringArray = []
	var _m := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _bt: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_m.lock()
		if errors.size() < 20:
			errors.append("%s (%s:%d in %s)" % [rationale if rationale != "" else code, file, line, function])
		_m.unlock()

var main: Node
var _catcher := Catcher.new()
var _start := -1
var _frames := 0
var _next := 0  # the next event in EVENTS
var _last_event_frame := 0
var _first_frame_s := 0.0
var _launched := 0
var _due: Array[String] = []  # events chosen this frame, done on the next physics tick (the query rule)
var _mem_thread: Thread
var _mem_stop := false
var _peak_mb := 0  # the most resident and swapped at once the watcher saw


static func maybe_start(main_node: Node) -> SmokeTest:
	if not "--smoke-test" in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		return null
	var s := SmokeTest.new()
	s.name = "SmokeTest"
	s.main = main_node
	main_node.add_child(s)
	return s


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	OS.add_logger(_catcher)
	_launched = Time.get_ticks_msec()
	if DisplayServer.get_name() == "headless":
		_start = _launched
	else:
		RenderingServer.frame_post_draw.connect(_first_frame, CONNECT_ONE_SHOT)
	Settings.autosave = false
	# The process's memory every MEM_EVERY s on stderr (unbuffered: it's there when a runner is killed for
	# memory, #1788), from a thread, since a drawn start blocks for minutes compiling shaders.
	if OS.get_name() == "Linux":
		_mem_thread = Thread.new()
		_mem_thread.start(_watch_memory)
	print("[smoke] %s on %s, %s" % [load("res://src/debug/debug_overlay.gd").build_label(),
			OS.get_name(), RenderingServer.get_current_rendering_method()])


const MEM_EVERY := 10.0


## The process's resident memory now, at its peak and swapped out, in MB, from /proc/self/status (Linux; zeros
## elsewhere).
static func rss_mb() -> Vector3i:
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	if f == null:
		return Vector3i.ZERO
	var now := 0
	var peak := 0
	var swap := 0
	while not f.eof_reached():  # (a /proc file says its length is 0: read it a line at a time)
		var l := f.get_line()
		if l.begins_with("VmRSS:"):
			now = int(l.split(":")[1].strip_edges().split(" ")[0]) / 1024
		elif l.begins_with("VmHWM:"):
			peak = int(l.split(":")[1].strip_edges().split(" ")[0]) / 1024
		elif l.begins_with("VmSwap:"):
			swap = int(l.split(":")[1].strip_edges().split(" ")[0]) / 1024
	return Vector3i(now, peak, swap)


func _watch_memory() -> void:
	var t0 := Time.get_ticks_msec()
	while not _mem_stop:
		var m := rss_mb()
		_peak_mb = maxi(_peak_mb, m.x + m.z)
		printerr("[smoke] memory at %.0f s: %d MB (peak %d MB, swapped %d MB)" % [(Time.get_ticks_msec() - t0) / 1000.0,
				m.x, m.y, m.z])
		var until := Time.get_ticks_msec() + int(MEM_EVERY * 1000.0)
		while not _mem_stop and Time.get_ticks_msec() < until:
			OS.delay_msec(200)


func _exit_tree() -> void:
	if _mem_thread:
		_mem_stop = true
		_mem_thread.wait_to_finish()
		_mem_thread = null


func _first_frame() -> void:
	_start = Time.get_ticks_msec()
	_first_frame_s = (_start - _launched) / 1000.0


func _process(_delta: float) -> void:
	if _start < 0:
		return
	_frames += 1
	var t := (Time.get_ticks_msec() - _start) / 1000.0
	var street := World.root(main)  # the town's street, or the valley (Settings.world)
	if street == null:
		return
	var settled := _frames - _last_event_frame >= FRAMES_BETWEEN
	if _next < EVENTS.size():
		if t > AT[_next] and settled:
			_due.append(EVENTS[_next])
			_next += 1
			_last_event_frame = _frames
	elif t >= SECONDS and settled:
		_finish(street, t)


## Each event in the physics frame, as the game's own deeds are: a stick, a fire or a shot asks the
## physics where it is, and with physics on its own thread it can only ask there (World.space).
func _physics_process(_delta: float) -> void:
	if _due.is_empty():
		return
	var street := World.root(main)  # the town's street, or the valley (Settings.world)
	for what in _due:
		_event(street, what)
	_due.clear()


func _event(street: Node, what: String) -> void:
	match what:
		"gang":
			var town := street.get_node_or_null(^"TownLife")
			if town:
				town.bring_gang()
		"blast":
			var at := Vector3(40.0, 0.2, 25.0)  # out on the range, away from everyone
			var ground := street.get_node_or_null(^"Ground")
			var player := street.get_node_or_null(^"Player") as Node3D
			if ground and player:  # the valley: on the dirt 30 m from wherever you are
				at = player.global_position + Vector3(30.0, 0.0, 0.0)
				at.y = ground.height_at(at.x, at.z) + 0.2
			Blast.detonate(street, at, 0.2)
		"fire":
			var members := street.find_children("*", "StructureMember", true, false)
			var fire := FireSystem.find(get_tree())
			if fire and not members.is_empty():
				fire.ignite(members[members.size() / 2])
		"shot":
			var ballistics := street.find_child("Ballistics", true, false) as Ballistics
			if ballistics:
				ballistics.fire(Vector3(30.0, 1.5, 20.0), Vector3(1, 0, 0), 274.0, 0.0165, 0.0115)


func _finish(street: Node, t: float) -> void:
	set_process(false)
	OS.remove_logger(_catcher)
	var people := get_tree().get_nodes_in_group(&"people").size()
	var problems := PackedStringArray(_catcher.errors)
	# (the valley at dawn, the sheriff's mission: two about; the town's street: the gang and more)
	if people < (3 if Settings.world == &"town" else 1 if ValleyFolk.folk_default else 0):
		problems.append("only %d people in the %s" % [people, "street" if Settings.world == &"town" else "valley"])
	var mission := mission_arg()
	if mission != "" and not mission_started(street):
		problems.append("the mission %s never started" % mission)
	# `--missions` (#1390): the Missions table on, a plain start brings the road.
	var table := "--missions" in OS.get_cmdline_user_args() and not "--no-missions" in OS.get_cmdline_user_args()
	if table and mission == "":
		mission = ",".join(table_started(street))
		if mission == "":
			problems.append("the Missions table started nothing")
	if street.get_node_or_null(^"Player") == null:
		problems.append("no player")
	if DisplayServer.get_name() == "headless" and _frames < 10:  # it asks only that it runs
		problems.append("only %d frames in %.0f s" % [_frames, t])
	if OS.has_feature("pc") and not ClassDB.class_exists(&"VoxelMember"):
		problems.append("the native plugin isn't loaded (addons/saltcreek_native: is its library beside the game?)")
	var lines := PackedStringArray()
	if problems.is_empty():
		lines.append("[smoke] ok: %.0f s, %d frames, %d people, %d nodes, native plugin %s%s" % [t, _frames, people,
				Performance.get_monitor(Performance.OBJECT_NODE_COUNT), "loaded" if ClassDB.class_exists(&"VoxelMember") else "none (web)",
				", first frame after %.0f s" % _first_frame_s if _first_frame_s > 0.0 else ""]
				+ (", world %s" % Settings.world if Settings.world != &"town" else "")
				+ (", mission %s" % mission if mission != "" else "")
				+ _memory_note())
	else:
		lines.append("[smoke] FAILED" + _memory_note() + ":")
		for p in problems:
			lines.append("[smoke]   " + p)
	for l in lines:
		print(l)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--smoke-out="):
			var f := FileAccess.open(a.substr(12), FileAccess.WRITE)
			if f:
				f.store_string("\n".join(lines) + "\n")
				f.close()
	GameQuit.quit(get_tree(), 0 if problems.is_empty() else 1)  # its work waited for first (#435)


## The peak memory and the renderer's, for the verdict line (#1788: a shader that grew the drawn smoke's peak past
## the runner's 16 GB killed the runner with nothing said).
func _memory_note() -> String:
	var m := rss_mb()
	var video := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	if m.y == 0:
		return ", video memory %.0f MB" % video
	return ", memory peak %d MB (resident %d, with swap %d; video %.0f MB)" % [maxi(m.y, _peak_mb), m.y, _peak_mb, video]


## `--mission=NAME` on the command line, or "".
static func mission_arg() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mission="):
			return a.substr(10)
	return ""


## Is a mission under way: a moment of its (the sheriff's, No Law's) or the coach cut; or an act the
## valley started by its own set-up, not a moment (No Law's night: the clock and you in the saloon,
## the murder at its hour, after the smoke's 30 s).
func mission_started(street: Node) -> bool:
	if not get_tree().get_nodes_in_group(&"moment").is_empty() \
			or not street.find_children("*", "CoachCut", true, false).is_empty():
		return true
	for id: StringName in table_started(street):
		var how := String(Missions.act(id).get("start", "moment"))
		if how != "moment" and how != "own":
			return true
	return false


## The acts the valley's Missions table started (ValleyWorld.missions_started), by id.
static func table_started(street: Node) -> PackedStringArray:
	var out := PackedStringArray()
	if street is ValleyWorld:
		for s: Array in (street as ValleyWorld).missions_started:
			out.append(String(s[2]))
	return out
