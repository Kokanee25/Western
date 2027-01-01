class_name NativeGuard
extends RefCounted
## The plain stop (#1328): without the native plugin the game quietly falls back to its slower,
## heavier script versions, and the valley runs out of memory on its first frame. So a headless or
## dev run that needs the plugin (the valley, perf_bench, the bench tools) says so in one line and
## exits non-zero. The web build has no plugin and keeps its fallback (the platform says which); a
## job that legitimately runs without it passes `--no-native` (a structure's loads have no fallback,
## #2330: nothing that breaks a building runs so). A release desktop export for a
## player isn't stopped (the smoke test on every export checks the library is beside it).

const LINE := "native plugin not built: run tools/setup.sh"


## Whether this run must stop: the plugin is missing, and this is a desktop run that's headless or
## a debug build, and it hasn't asked for the fallback. Pure, so a test can try every case.
static func must_stop(plugin_loaded: bool, user_args: PackedStringArray, headless: bool, debug_build: bool, web: bool) -> bool:
	if plugin_loaded or web or "--no-native" in user_args:
		return false
	return headless or debug_build or "--dev-bridge" in user_args


## True when the run may go on. Otherwise prints the one line and quits with 1 (`tree` may be null
## in a test, which only gets the answer).
static func require(tree: SceneTree) -> bool:
	if not must_stop(ClassDB.class_exists(&"VoxelMember"), OS.get_cmdline_user_args(),
			DisplayServer.get_name() == "headless", OS.is_debug_build(), OS.has_feature("web")):
		return true
	printerr(LINE)
	print(LINE)
	if tree != null:
		tree.quit(1)
	return false
