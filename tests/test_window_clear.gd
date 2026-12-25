extends TestCase
## Nothing is hung across a window (#2163, the barber's shop): a framed photo hung over the shop's side window
## stood a centimetre in front of the light that window gives the room (RoomLight), and a sliver of its frame's
## shadow lay across the whole shop as a hairline. It read as a fault of the light and was hunted as one. A
## picture over a window is wrong before any light is drawn, so it is checked where it is written: each
## building's spec, each thing it places whose kit hangs on nails, against that wall's ground-floor windows
## (the clear opening; upstairs windows are not checked yet: a thing's height is from the ground floor).

const SPECS := "res://config/buildings"
const KITS := "res://assets/props/kit"
const SLACK := 0.02

static var _boxes := {}


func test_nothing_is_hung_across_a_window() -> void:
	var read := 0
	for f: String in DirAccess.get_files_at(SPECS):
		if not f.ends_with(".json"):
			continue
		var spec: Variant = JSON.parse_string(FileAccess.get_file_as_string(SPECS + "/" + f))
		if not spec is Dictionary or not (spec as Dictionary).get("walls") is Array:
			continue
		read += 1
		var over := crossings(spec)
		check(over.is_empty(), "%s: nothing hung crosses a window: %s" % [f, ", ".join(over)])
	check(read >= 10, "the buildings' specs were read (%d)" % read)


func test_a_photo_over_a_window_is_found() -> void:
	# The barber's waiting wall as it stood: the railway photo over the side window, the mule print beside it.
	var spec := {
		"walls": [{"id": "yard", "line": [[0.0, 0.0], [0.0, 12.19]], "openings": [
			{"type": "window", "level": "ground", "at": 3.5, "width": 0.91, "height": 1.42, "sill": 1.0}]}],
		"dressing": {"batches": {"B1": [
			{"id": "print_2", "kit": "mule_print", "at": [0.16, 1.55, 2.4]},
			{"id": "print_3", "kit": "railway_photo", "at": [0.16, 1.55, 3.2]}]}},
	}
	var over := crossings(spec)
	check(over.size() == 1 and over[0].begins_with("print_3"), "the photo over the window is named, the print beside it is not: %s" % [over])
	(spec.dressing.batches.B1[1] as Dictionary)["at"] = [0.16, 1.55, 5.0]
	check(crossings(spec).is_empty(), "moved along the wall it is clear")
	(spec.dressing.batches.B1[1] as Dictionary)["at"] = [0.16, 2.9, 3.2]
	check(crossings(spec).is_empty(), "hung above the window's head it is clear")


## The things a spec hangs across a ground-floor window of the wall they hang on: "id (kit) over wall's window at N".
static func crossings(spec: Dictionary) -> Array[String]:
	var hung: Array[Dictionary] = []
	for part: String in ["dressing", "furniture", "fixtures"]:
		_hung(spec.get(part), hung)
	var out: Array[String] = []
	for w: Variant in spec.get("walls", []):
		if not w is Dictionary or not (w as Dictionary).get("line") is Array:
			continue
		var line: Array = w.line
		var a := Vector2(float(line[0][0]), float(line[0][1]))
		var b := Vector2(float(line[1][0]), float(line[1][1]))
		var along := (b - a).normalized()
		for o: Variant in (w as Dictionary).get("openings", []):
			if not o is Dictionary or o.get("type") != "window" or o.get("level", "ground") != "ground":
				continue
			var mid := float(o.at)
			var half := float(o.width) * 0.5
			var sill := float(o.get("sill", 0.9))
			for it: Dictionary in hung:
				var at: Array = it.at
				var p := Vector2(float(at[0]), float(at[2])) - a
				var t := p.dot(along)
				if absf(p.cross(along)) > 0.3 or t < 0.0 or t > a.distance_to(b) or float(at[1]) > 3.2:
					continue
				var box: AABB = _box(str(it.kit))
				# (More than a finger's breadth over the clear opening: a thing hung beside the casing touches its line.)
				if t + box.end.x > mid - half + SLACK and t + box.position.x < mid + half - SLACK \
						and float(at[1]) + box.end.y > sill + SLACK and float(at[1]) + box.position.y < sill + float(o.height) - SLACK:
					out.append("%s (%s) over %s's window at %s" % [it.get("id", "?"), it.kit, w.get("id", "?"), o.at])
	return out


## Every placed thing under `v` whose kit hangs on nails.
static func _hung(v: Variant, out: Array[Dictionary]) -> void:
	if v is Dictionary:
		var d: Dictionary = v
		if d.get("kit") is String and d.get("at") is Array and (d.at as Array).size() == 3 and _box(d.kit).has_volume():
			out.append(d)
		for k: Variant in d:
			_hung(d[k], out)
	elif v is Array:
		for x: Variant in v:
			_hung(x, out)


## A hung kit's box in its own frame (its members' sizes); no volume for a kit that stands or has no file.
static func _box(kit: String) -> AABB:
	if _boxes.has(kit):
		return _boxes[kit]
	var box := AABB()
	var path := "%s/%s.json" % [KITS, kit]
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if d is Dictionary and (d as Dictionary).get("hangs") is Dictionary:
		var first := true
		for m: Variant in (d as Dictionary).get("members", []):
			if not m is Dictionary or not (m as Dictionary).get("size") is Array:
				continue
			var s: Array = m.size
			var at: Array = m.get("at", [0.0, 0.0, 0.0])
			var size := Vector3(float(s[0]), float(s[1]), float(s[2]))
			var mb := AABB(Vector3(float(at[0]), float(at[1]), float(at[2])) - size * 0.5, size)
			box = mb if first else box.merge(mb)
			first = false
	_boxes[kit] = box
	return box
