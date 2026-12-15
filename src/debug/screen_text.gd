class_name ScreenText
extends Node
## What a player can read on the screen now (#1853, the mission critic's eyes): every piece of text the
## game draws that's visible this frame (a card, a prompt, a subtitle, a HUD line), with when it came
## up and how long it's been up; the words in the world that are in view and big enough to read (a
## sign, a note); and a log of the last ones gone, with how long each stayed and what drew over it.
## Only the screen: it never reads the game's own records (`events`), so a line said but not shown, or
## shown too briefly to read, is caught as a player would catch it.
##
## Made by the dev bridge (`read screen`); debug runs only. Its clock is game time the screen was live:
## it stops while the tree's paused (the critic's relay pauses between turns), so `up_s` is what a
## player watching without a break would have had. The bridge's own debug overlays (src/debug/,
## tools/) aren't the game's screen and are left out.

## How many gone lines the log keeps.
const LOG_MAX := 80
## Below this the text can't be seen (its own alpha times its parents').
const MIN_ALPHA := 0.08
## A line is `short` when it was up less than this plus a word's time a word (about 180 words a
## minute, read from a standing start): a hint for the critic, not a rule of the game.
const READ_LEAD_S := 0.5
const READ_WORD_S := 0.33
## Words in the world smaller than this many pixels high can't be read.
const MIN_WORLD_PX := 7.0
## Words in the world further than this aren't looked at (metres).
const MAX_WORLD_M := 60.0

## Game seconds the screen has been live (stops while paused).
var clock := 0.0
## Lines gone, oldest first: {text, from, at, shown_at, up_s, short, overlapped}.
var gone: Array[Dictionary] = []

var _nodes: Array[Node] = []          # the Label, RichTextLabel and Label3D nodes in the tree
var _up := {}                          # key -> the line as it is now (see _entry)


func _ready() -> void:
	# The clock is the game's: it stands still while the tree is paused (the bridge itself is ALWAYS).
	process_mode = Node.PROCESS_MODE_PAUSABLE
	get_tree().node_added.connect(_on_added)
	_collect(get_tree().root)


func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_on_added):
		get_tree().node_added.disconnect(_on_added)


func _collect(n: Node) -> void:
	_on_added(n)
	for c in n.get_children():
		_collect(c)


func _on_added(n: Node) -> void:
	if (n is Label or n is RichTextLabel or n is Label3D) and not _is_tooling(n):
		_nodes.append(n)


## The bridge's and the debug tools' own text (the overlay, the look panel, the bug recorder).
static func _is_tooling(n: Node) -> bool:
	var a := n
	while a != null:
		var s: Script = a.get_script()
		if s != null:
			var p := s.resource_path
			if p.begins_with("res://src/debug/") or p.begins_with("res://tools/"):
				return true
		a = a.get_parent()
	return false


func _physics_process(delta: float) -> void:
	clock += delta
	step(delta)


## One frame's look at the screen: lines that came up start, lines that went are logged, and the time
## each overlapped another is added up. (The tests call it with their own delta.)
func step(delta: float) -> void:
	var now := {}
	for line in visible_lines():
		now[line.key] = line
	for k: String in _up.keys():
		if not now.has(k):
			_end(k)
	for k: String in now:
		if not _up.has(k):
			var e: Dictionary = now[k]
			e["shown_at"] = snappedf(clock, 0.01)
			e["overlapped"] = {}
			_up[k] = e
		else:
			_up[k].rect = now[k].rect
	var keys := _up.keys()
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			var a: Dictionary = _up[keys[i]]
			var b: Dictionary = _up[keys[j]]
			if String(a.key).get_slice(":", 0) == String(b.key).get_slice(":", 0):
				continue  # (one label's own lines)
			if (a.rect as Rect2).intersects(b.rect as Rect2):
				a.overlapped[b.text] = float(a.overlapped.get(b.text, 0.0)) + delta
				b.overlapped[a.text] = float(b.overlapped.get(a.text, 0.0)) + delta


func _end(k: String) -> void:
	var e: Dictionary = _up[k]
	_up.erase(k)
	var up := clock - float(e.shown_at)
	gone.append({"text": e.text, "from": e.from, "at": e.at, "shown_at": e.shown_at, "up_s": snappedf(up, 0.01),
			"short": up < read_seconds(String(e.text)), "overlapped": _rounded(e.overlapped)})
	if gone.size() > LOG_MAX:
		gone = gone.slice(gone.size() - LOG_MAX)


static func _rounded(d: Dictionary) -> Dictionary:
	var out := {}
	for k: String in d:
		out[k] = snappedf(float(d[k]), 0.01)
	return out


## How long a reader needs for `text` (the `short` hint).
static func read_seconds(text: String) -> float:
	return READ_LEAD_S + READ_WORD_S * text.split(" ", false).size()


## The screen's text now: {t, size, text: [...], world: [...], log: the last `n` gone}.
func report(n := 20) -> Dictionary:
	var lines: Array = []
	for k: String in _up:
		var e: Dictionary = _up[k]
		var up := clock - float(e.shown_at)
		lines.append({"text": e.text, "from": e.from, "at": e.at, "px": e.px, "shown_at": e.shown_at,
				"up_s": snappedf(up, 0.01), "rect": _arr(e.rect), "overlapped": _rounded(e.overlapped)})
	lines.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.shown_at) < float(b.shown_at))
	var vp := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2.ZERO
	return {"t": snappedf(clock, 0.01), "size": [int(vp.x), int(vp.y)], "text": lines, "world": world_words(),
			"log": gone.slice(maxi(gone.size() - n, 0))}


static func _arr(r: Rect2) -> Array:
	return [roundi(r.position.x), roundi(r.position.y), roundi(r.size.x), roundi(r.size.y)]


# --- The screen's own text (Controls) ---------------------------------------------------------------

## Each Label and RichTextLabel a player can see now: {key, text, from, at, px, rect}.
func visible_lines() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var alive: Array[Node] = []
	for n in _nodes:
		if not is_instance_valid(n) or not n.is_inside_tree():
			continue
		alive.append(n)
		if n is Control:
			var e := _line_of(n as Control)
			if e.is_empty():
				continue
			# One label's lines each their own (#1873: the bottom lines are one label, so a line joining
			# it logged the block before as gone "short": the critic's 0.35 s that wasn't).
			var lines := String(e.text).split("\n", false)
			if lines.size() <= 1:
				out.append(e)
				continue
			for t: String in lines:
				t = t.strip_edges()
				if t == "":
					continue
				var one := e.duplicate()
				one.text = t
				one.key = "%d:%s" % [n.get_instance_id(), t]
				out.append(one)
	_nodes = alive
	return out


static func _text_of(c: Control) -> String:
	var t := ""
	var shown := -1
	if c is Label:
		t = (c as Label).text
		shown = (c as Label).visible_characters
	elif c is RichTextLabel:
		t = (c as RichTextLabel).get_parsed_text()
		shown = (c as RichTextLabel).visible_characters
	if shown >= 0 and shown < t.length():
		t = t.substr(0, shown)
	return t.strip_edges()


static func _line_of(c: Control) -> Dictionary:
	if not c.is_visible_in_tree():
		return {}
	var text := _text_of(c)
	if text == "":
		return {}
	var a := c.self_modulate.a * (c.get_theme_color(&"font_color").a if c is Label else c.get_theme_color(&"default_color").a)
	var p: Node = c
	while p != null:
		if p is CanvasItem:
			a *= (p as CanvasItem).modulate.a
		elif p is CanvasLayer and not (p as CanvasLayer).visible:
			return {}
		p = p.get_parent()
	if a < MIN_ALPHA:
		return {}
	var rect := text_rect(c)
	var screen := c.get_viewport_rect()
	if not screen.intersects(rect) or rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return {}
	var fs := c.get_theme_font_size(&"font_size" if c is Label else &"normal_font_size")
	var mid := rect.get_center().y / maxf(screen.size.y, 1.0)
	var at := "top" if mid < 0.33 else ("middle" if mid < 0.67 else "bottom")
	return {"key": "%d:%s" % [c.get_instance_id(), text], "text": text, "from": from_of(c), "at": at,
			"px": fs, "rect": rect}


## Where the words themselves sit (not the label's whole box: a subtitle's box spans 80% of the
## screen, its words the middle of it), in the screen's pixels.
static func text_rect(c: Control) -> Rect2:
	var box := c.get_global_rect()
	if c is RichTextLabel:
		var r := c as RichTextLabel
		return Rect2(box.position, Vector2(minf(r.get_content_width(), box.size.x), minf(r.get_content_height(), box.size.y)))
	var l := c as Label
	var font := l.get_theme_font(&"font")
	var fs := l.get_theme_font_size(&"font_size")
	var wrap := box.size.x if l.autowrap_mode != TextServer.AUTOWRAP_OFF else -1.0
	var size := font.get_multiline_string_size(_text_of(l), l.horizontal_alignment, wrap, fs) if font else box.size
	size.x = minf(size.x, box.size.x) if wrap > 0.0 else size.x
	var x := box.position.x
	match l.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER:
			x += (box.size.x - size.x) * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT:
			x += box.size.x - size.x
	var y := box.position.y
	match l.vertical_alignment:
		VERTICAL_ALIGNMENT_CENTER:
			y += (box.size.y - size.y) * 0.5
		VERTICAL_ALIGNMENT_BOTTOM:
			y += box.size.y - size.y
	return Rect2(Vector2(x, y), size)


## Which part of the game drew it: the nearest script above it (its file's name), and the node's own
## name when it was given one.
static func from_of(n: Node) -> String:
	var who := ""
	var a := n.get_parent()
	while a != null and who == "":
		var s: Script = a.get_script()
		if s != null and s.resource_path != "":
			who = s.resource_path.get_file().get_basename()
		a = a.get_parent()
	var own := String(n.name)
	if own.begins_with("@") or own == "":
		return who
	return "%s/%s" % [who, own] if who != "" else own


# --- Words in the world (Label3D) --------------------------------------------------------------------

## The Label3D words in view, near enough and big enough to read, not behind something solid:
## {text, from, m, px}.
func world_words() -> Array:
	var out: Array = []
	for n in _nodes:
		if not is_instance_valid(n) or not n is Label3D or not n.is_inside_tree():
			continue
		var l := n as Label3D
		if not l.is_visible_in_tree() or l.text.strip_edges() == "" or l.modulate.a < MIN_ALPHA:
			continue
		var cam := l.get_viewport().get_camera_3d()
		if cam == null or not cam.is_position_in_frustum(l.global_position):
			continue
		var m := cam.global_position.distance_to(l.global_position)
		if m > MAX_WORLD_M:
			continue
		var h := float(l.font_size) * l.pixel_size * l.global_transform.basis.get_scale().y
		var vp_h := float(l.get_viewport().get_visible_rect().size.y)
		var px := h / (2.0 * maxf(m, 0.05) * tan(deg_to_rad(cam.fov) * 0.5)) * vp_h
		if px < MIN_WORLD_PX:
			continue
		if _hidden(cam, l):
			continue
		out.append({"text": l.text.strip_edges(), "from": from_of(l), "m": snappedf(m, 0.1), "px": roundi(px)})
	return out


## Something solid between the eye and the words (they're on its face: a small margin).
static func _hidden(cam: Camera3D, l: Label3D) -> bool:
	var space := l.get_world_3d().direct_space_state if l.get_world_3d() else null
	if space == null:
		return false
	var from := cam.global_position
	var to := l.global_position
	var dir := (to - from)
	if dir.length() < 0.3:
		return false
	var q := PhysicsRayQueryParameters3D.create(from, to - dir.normalized() * 0.25)
	return not space.intersect_ray(q).is_empty()
