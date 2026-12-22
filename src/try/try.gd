class_name Try
## The try-out switches (#2091, Sean 2026-12-19): ChatGPT's lab work brought in under `src/try/`, each
## system behind its own switch, all off unless asked for. With a switch off the game runs its own code
## and nothing under `src/try/` is loaded for that system; with it on, the try version takes the game's
## place (never both). Wounds, their records, the lines (Speech.say) and the save stay the game's.
##
## Turned on by: the options' "Try" boxes (kept in FILE), the dev bridge (`try fps on`), the command
## line (`-- --try=fps,doorkick`, `--try=all`), or a `try.cfg` beside the executable (a build made
## for Sean with a switch already on). Tests set them with `Try.set_on(name, on, false)`.

## Each switch: what the options box says. The order is Sean's (the first-person view first).
const SWITCHES := {
	&"fps": "First person: ChatGPT's hands and arms, the Colt's hand-over, the thumb's return, the sleeves",
	&"doorkick": "The door kick: Kett's barred door (Door Kick 08)",
	&"walks": "Walks and runs: a gait a man (five walks, five runs)",
	&"gore": "Gore: a bruise that ages (red, blue-black, green, yellow, gone in a week)",
	&"weather": "The weather: summer thunderstorms, dust storms, the creek in flood",
	&"brawl": "The brawl: fists, the grab and the throw (holster your gun; left/right mouse)",
}
## Not in yet (#2091's sort, docs/layout/src-try.md): the rest of the gore, falls, clothing.
const FILE := "user://try.cfg"
## Beside the executable: the switches a build starts with (CI writes it for a try build).
const BUILD_FILE := "try.cfg"

static var _on := {}
static var _loaded := false
## Called with (name, on) after a switch changes (the systems that must swap something live).
static var _listeners: Array[Callable] = []


static func on(switch: StringName) -> bool:
	if not _loaded:
		_load()
	return _on.get(switch, false)


static func any() -> bool:
	if not _loaded:
		_load()
	return true in _on.values()


## `save`: kept for the next run (the options and the bridge; tests pass false).
static func set_on(switch: StringName, value: bool, save := true) -> bool:
	if not SWITCHES.has(switch):
		return false
	if not _loaded:
		_load()
	if _on.get(switch, false) == value:
		return true
	_on[switch] = value
	if save:
		var cfg := ConfigFile.new()
		for k: StringName in SWITCHES:
			cfg.set_value("try", String(k), bool(_on.get(k, false)))
		cfg.save(FILE)
	for l: Callable in _listeners.duplicate():
		if l.is_valid():
			l.call(switch, value)
		else:
			_listeners.erase(l)
	return true


static func listen(l: Callable) -> void:
	if not l in _listeners:
		_listeners.append(l)


## Every switch off, nothing saved (the tests).
static func all_off() -> void:
	for k: StringName in SWITCHES:
		set_on(k, false, false)


static func state() -> Dictionary:
	var out := {}
	for k: StringName in SWITCHES:
		out[String(k)] = on(k)
	return out


static func _load() -> void:
	_loaded = true
	_on = {}
	var args := OS.get_cmdline_user_args()
	# The tests and the tools never read the player's file: only what the command line asks for.
	var plain := not ("--no-try-file" in args or DisplayServer.get_name() == "headless")
	if plain:
		_read(OS.get_executable_path().get_base_dir().path_join(BUILD_FILE))
		_read(FILE)
	for a: String in args:
		if a.begins_with("--try="):
			for n: String in a.substr(6).split(",", false):
				if n == "all":
					for k: StringName in SWITCHES:
						_on[k] = true
				elif n == "none":
					_on = {}
				elif SWITCHES.has(StringName(n)):
					_on[StringName(n)] = true


static func _read(path: String) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	for k: StringName in SWITCHES:
		if cfg.has_section_key("try", String(k)):
			_on[k] = bool(cfg.get_value("try", String(k)))
