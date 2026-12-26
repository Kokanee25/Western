extends RefCounted
## tools/loads_sum.gd's work (#2209), loaded at run time (the structures need the autoloads): each
## building's loads summed and hashed, so two runs (main's and a branch's) can be held to each other to
## the last digit.

const SpecBuilding := preload("res://src/structures/spec_building.gd")
## The kinds a member of each is broken in turn (the middle one by id of those at rest as rows).
const BREAK_KINDS: Array[StringName] = [&"board", &"stud", &"floor_board", &"joist", &"roof_board", &"rafter", &"post", &"plate", &"beam"]
const RECORD_FIELDS: Array[StringName] = [&"member_id", &"row", &"weight", &"extra_load", &"extra_points", &"supported_by",
		&"support_rows", &"support_at", &"grounded", &"upright", &"origin", &"compression", &"c_capacity", &"c_mode", &"bending", &"b_capacity",
		&"weak_given", &"weak_t", &"geo", &"masonry"]


static func deterministic() -> void:
	World.deterministic = true


## A table of an analysis (id -> number or name) as "its sum, a hash of every entry": the entries in
## the order of their ids, each number to the bit.
static func digest(table: Dictionary) -> String:
	var ids := table.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var sum := 0.0
	var bytes := PackedByteArray()
	for id: StringName in ids:
		var v: Variant = table[id]
		bytes.append_array(String(id).to_utf8_buffer())
		if v is float or v is int:
			sum += float(v)
			var at := bytes.size()
			bytes.resize(at + 8)
			bytes.encode_double(at, float(v))
		else:
			bytes.append_array(String(v).to_utf8_buffer())
	return "%.9f #%08x" % [sum, hash(bytes) & 0xffffffff]


static func line(a: StructuralAnalysis) -> String:
	var falling: Array = a.falling.duplicate()
	falling.sort()
	return "load %s | utilisation %s | critical_t %s | mode %s | ground %.9f | falling %d #%08x" % [digest(a.load),
			digest(a.utilisation), digest(a.critical_t), digest(a.mode), a.ground_load, falling.size(), hash(falling) & 0xffffffff]


static func _record(r: LoadRecord) -> Dictionary:
	var out := {}
	for f in RECORD_FIELDS:
		var v: Variant = r.get(f)
		out[f] = v.duplicate() if v is Array or v is Dictionary else v
	return out


static func _rest(b: Structure) -> int:
	if b.sleep == null:
		b.sleep = StructureSleep.new(b)
	b.sleep.sleep_now(StructureSleep.pins_of(b))
	return b.sleep.asleep_n()


## One spec: built under `parent`, analysed from the top, rested, each row's record held to its member's
## (where a record can be taken from a row), then a member of each of BREAK_KINDS broken in it resting,
## the settle's update after each. Lines of text.
static func run(parent: Node, spec: String) -> Array[String]:
	var out: Array[String] = []
	var b := SpecBuilding.new()
	b.spec_path = "res://config/buildings/%s.json" % spec
	b.structure_id = StringName(spec + "_sum")
	parent.add_child(b)
	for i in 3:
		await parent.get_tree().physics_frame
	var t0 := Time.get_ticks_msec()
	var a := b.start_analysis(true)
	a.advance(a.left())
	out.append("%s: %d members, from the top (%d ms): %s" % [spec, b.member_count(), Time.get_ticks_msec() - t0, line(a)])
	if b.member_count() == 0:
		return out  # (not one building's spec: the homestead's is a yard of them)
	var by_kind := {}
	for m in b.get_members():
		if not by_kind.has(m.kind):
			by_kind[m.kind] = []
		(by_kind[m.kind] as Array).append(String(m.member_id))
	var asleep := _rest(b)
	# A row's record against its member's, field for field.
	var rows := b.sleep.rows
	var from_rows := {}
	var can := LoadRecord.new().has_method(&"take_row")
	if can:
		for row in rows.size():
			if rows.asleep[row] == 1:
				var r := LoadRecord.new()
				r.call(&"take_row", rows, row, b.tuning, b)
				from_rows[rows.ids[row]] = _record(r)
	b.get_members()
	var differ := 0
	var first := ""
	for id: StringName in from_rows:
		var r := LoadRecord.new()
		r.take(b.get_member(id), b.tuning, b)
		var of_member := _record(r)
		var of_row: Dictionary = from_rows[id]
		for f in RECORD_FIELDS:
			if of_member[f] != of_row[f]:
				differ += 1
				if first == "":
					first = "%s.%s: the member's %s, the row's %s" % [id, f, of_member[f], of_row[f]]
	if can:
		out.append("  %d rows' records against their members': %d fields differ%s" % [from_rows.size(), differ, (" (" + first + ")") if first != "" else ""])
	asleep = _rest(b)
	StructureSleep.whole_wakes.clear()
	# What to break, chosen before anything is (the same members whatever the settles make).
	var to_break: Array = []
	for kind in BREAK_KINDS:
		var ids: Array = by_kind.get(kind, [])
		ids.sort()
		var resting: Array = ids.filter(func(id: String) -> bool: return b.members.get(StringName(id)) == null)
		if not resting.is_empty():
			to_break.append([kind, StringName(resting[resting.size() / 2])])
	for e: Array in to_break:
		var kind: StringName = e[0]
		var id: StringName = e[1]
		var m := b.get_member(id)
		if m.broken:
			out.append("  a %s (%s): fell with an earlier one" % [kind, id])
			continue
		var before := b.sleep.asleep_n()
		var t1 := Time.get_ticks_usec()
		var went := b.break_member(m)
		var us := Time.get_ticks_usec() - t1
		var broken := 0
		for am: StructureMember in b.members.values():
			if am.broken:
				broken += 1
		out.append("  a %s broken at rest (%s): %d broke or fell, %d members made (%d broken in all), %d µs: %s" % [kind, id,
				went.size(), before - b.sleep.asleep_n(), broken, us, line(b.last_analysis)])
	out.append("  %d rows at rest before, %d after; made whole at once: %s" % [asleep, b.sleep.asleep_n(), StructureSleep.whole_wakes])
	StructureSleep.whole_wakes.clear()
	b.free()
	return out
