class_name FreeLog
extends Object
## TEMPORARY (#1284, PR #1402's CI-only red: Joe freed in the cabin's run 2): every free in src says,
## for a watched man, where from (the stack at the request, not at the frame's end). No dependencies.

static var ids: Dictionary = {}


static func note(n: Variant, why: String) -> void:
	if ids.is_empty() or not (n is Node) or not is_instance_valid(n):
		return
	var pid: Variant = (n as Node).get(&"person_id")
	if pid == null or not ids.has(StringName(pid)):
		return
	var st := get_stack().slice(1, 14).map(func(f: Dictionary) -> String: return "%s:%d %s" % [String(f.source).get_file(), f.line, f.function])
	print("  #1284 FREELOG f%d %s %s: %s" % [Engine.get_physics_frames(), (n as Node).name, why, " < ".join(st)])
