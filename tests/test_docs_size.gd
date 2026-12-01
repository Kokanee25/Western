extends TestCase
## The working notes stay small (Sean, 2026-11-14): every session pays for CLAUDE.md on every turn,
## and the lane files on each read. CLAUDE.md grew to 117 KB once; these limits keep it from happening again.

## Hard ceilings, above the targets (30 KB, 10 KB) sessions keep to, so one session's lines on a file already
## near its target can't turn main red for everyone (it did, build 4602).
const CLAUDE_MAX := 32 * 1024
const LANE_MAX := 12 * 1024


func _size(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return -1
	var n := f.get_length()
	f.close()
	return n


func test_claude_md_under_its_ceiling() -> void:
	var n := _size("res://CLAUDE.md")
	check(n > 0, "CLAUDE.md is readable")
	check(n <= CLAUDE_MAX, "CLAUDE.md is %d bytes, over %d: trim your own stale lines" % [n, CLAUDE_MAX])


func test_each_lane_file_under_its_ceiling() -> void:
	var dir := DirAccess.open("res://docs/lanes")
	check(dir != null, "docs/lanes exists")
	if dir == null:
		return
	for name in dir.get_files():
		if not name.ends_with(".md"):
			continue
		var n := _size("res://docs/lanes/" + name)
		check(n <= LANE_MAX, "docs/lanes/%s is %d bytes, over %d: trim your own stale lines" % [name, n, LANE_MAX])


## The big reference docs are split by section (#1328): an index at the old path, a file a section.
const INDEX_MAX := 8 * 1024
const SECTION_MAX := 80 * 1024  # the props section of PARTS is the biggest (~69 KB); split it before it grows


func _check_split(index: String, dir: String) -> void:
	var n := _size("res://docs/" + index)
	check(n > 0 and n <= INDEX_MAX, "docs/%s is %d bytes, over %d: sections belong in docs/%s/" % [index, n, INDEX_MAX, dir])
	var d := DirAccess.open("res://docs/" + dir)
	check(d != null, "docs/%s exists" % dir)
	if d == null:
		return
	var text := FileAccess.get_file_as_string("res://docs/" + index)
	for name in d.get_files():
		if not name.ends_with(".md"):
			continue
		var size := _size("res://docs/%s/%s" % [dir, name])
		check(size <= SECTION_MAX, "docs/%s/%s is %d bytes, over %d: split it" % [dir, name, size, SECTION_MAX])
		check(text.contains("(%s/%s)" % [dir, name]), "docs/%s doesn't list %s/%s" % [index, dir, name])


func test_layout_is_an_index_and_a_file_a_section() -> void:
	_check_split("LAYOUT.md", "layout")


func test_parts_is_an_index_and_a_file_a_section() -> void:
	_check_split("PARTS.md", "parts")
