extends TestCase
## TEMPORARY (#1284, PR #1402): CI's shard 8 replayed on CI's runner. test_no_justice_shack_walk failed
## there only, in run 2, only after shard 8's earlier files (card_play, coach, composure, gun_feel,
## light_looks), and never here. Named to run first in its shard's process, it runs those files as the
## runner does (each from GameReset's clean statics), then the walk with its diagnostic; the walk's
## failures are its own. Out again with the diagnostic once the cause is found.

const BEFORE := ["test_card_play.gd", "test_coach.gd", "test_composure.gd", "test_gun_feel.gd", "test_light_looks.gd"]


func _file(file: String) -> PackedStringArray:
	GameReset.clear_statics()
	Engine.max_physics_steps_per_frame = ProjectSettings.get_setting("physics/common/max_physics_steps_per_frame", 8)
	var script := load("res://tests/%s" % file) as GDScript
	var case: TestCase = script.new()
	case.name = file.get_basename()
	get_tree().root.add_child(case)
	var out: PackedStringArray = []
	var seen: Array[String] = []
	for m in script.get_script_method_list():
		var n: String = m.name
		if not n.begins_with("test_") or seen.has(n):
			continue
		seen.append(n)
		case.current_test = "%s::%s" % [file.get_basename(), n]
		case.failures.clear()
		await case.before_each()
		await case.call(n)
		await case.after_each()
		out.append_array(case.failures)
	await case.after_all()
	case.queue_free()
	await get_tree().process_frame
	print("  #1284 replay: %s done (%d failed)" % [file, out.size()])
	return out


func test_shard_8_replayed() -> void:
	for f: String in BEFORE:
		await _file(f)
	var walk := await _file("test_no_justice_shack_walk.gd")
	for f: String in walk:
		check(false, f)
