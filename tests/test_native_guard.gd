extends TestCase
## The plain stop (#1328): a missing native plugin stops a headless or dev run with one line, the
## web build and `--no-native` keep the fallback, and tools/setup.sh pins the Godot CI pins.

var NO_ARGS := PackedStringArray()


func test_a_headless_run_without_the_plugin_stops() -> void:
	check(NativeGuard.must_stop(false, NO_ARGS, true, false, false), "headless, no plugin: stop")


func test_a_debug_or_dev_run_without_the_plugin_stops() -> void:
	check(NativeGuard.must_stop(false, NO_ARGS, false, true, false), "debug build, no plugin: stop")
	check(NativeGuard.must_stop(false, PackedStringArray(["--dev-bridge"]), false, false, false), "dev bridge, no plugin: stop")


func test_the_plugin_loaded_never_stops() -> void:
	check(not NativeGuard.must_stop(true, NO_ARGS, true, true, false), "plugin loaded: go on")


func test_the_web_build_and_the_flag_keep_the_fallback() -> void:
	check(not NativeGuard.must_stop(false, NO_ARGS, false, true, true), "web: no plugin, fallback")
	check(not NativeGuard.must_stop(false, PackedStringArray(["--no-native"]), true, true, false), "--no-native: fallback")


func test_a_player_release_export_is_not_stopped() -> void:
	check(not NativeGuard.must_stop(false, NO_ARGS, false, false, false), "release desktop run: the smoke test guards the export")


func test_the_line_names_the_script() -> void:
	check_eq(NativeGuard.LINE, "native plugin not built: run tools/setup.sh", "the one plain line")
	check(FileAccess.file_exists("res://tools/setup.sh"), "tools/setup.sh exists")


func test_setup_pins_the_godot_version_ci_pins() -> void:
	var setup := FileAccess.get_file_as_string("res://tools/setup.sh")
	var build := FileAccess.get_file_as_string("res://.github/workflows/build.yml")
	var rx := RegEx.create_from_string("GODOT_VERSION[:=] ?\"([0-9.]+)\"")
	var a := rx.search(setup)
	var b := rx.search(build)
	check(a != null and b != null, "both name a version")
	if a != null and b != null:
		check_eq(a.get_string(1), b.get_string(1), "setup.sh and build.yml agree on Godot's version")
