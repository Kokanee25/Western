class_name NotebookPage
extends Control
## Harlan's notebook as he holds it open (#1886; Sean, 2026-12-11: "waaaaaay better" than #1847's
## beige panel). A pocket memorandum book of the 1880s, from the period's own: a Colorado farmer's
## 1881 pocket diary (Leroy S. Carpenter, Weld County; DPLA, public domain) and the stationers'
## "Memoranda" books of the day: limp leather boards, ruled pages with a printed head, written in
## pencil. The boards are the 1881 diary's: black pebble-grained leather gone brown at the wear,
## with a loop for the pencil. Drawn in code, opened across the lower view with the world dimmed (not blacked) round it.
##
## Why a spread held up close rather than a small book in drawn hands: the words have to be read at
## the Steam Deck's 1280x800, and a hand-held book at the bottom of the view is a third of that
## size; a pair of 2D hands would look cheaper than none. The book still comes up from below, as a
## man brings it out of his vest, and is put away the same way.
##
## The right page is today's: the day and the time off his watch pencilled at its head ("¼ past 10
## a.m."), the newest entry, and what's to do marked as a man marks it, "N.B." in the margin and
## underlined twice (Sean, #1903: B and D), so it's seen at a glance, then the entry's list if it has
## one. The left page holds the entries before it, oldest at the top; a "next" already gone by is
## fainter; only a list's items got are struck through, as a man crosses off what's done. Every surface takes notebook.gdshader (leather,
## paper, pencil grain), drawn on three child controls so each gets its own kind.

const HAND := preload("res://assets/fonts/CedarvilleCursive-Regular.ttf")
const PRINT := preload("res://assets/fonts/IMFellEnglishSC-Regular.ttf")
const PRINT_RM := preload("res://assets/fonts/IMFellEnglish-Regular.ttf")
const SHADER := preload("res://src/player/notebook.gdshader")

## The look's numbers, in page units (the page's height is 1000).
const PAGE_H_OF_VIEW := 0.78  ## of the view's height
const PAGE_ASPECT := 0.58  ## a page's width over its height (the 1881 diary's 3¼ x 5½ in.)
const BOARD := 28.0  ## the boards' overhang round the pages
const GUTTER := 14.0
const MARGIN := 62.0  ## the writing's margin each side (room left of the red rule for an N.B.)
const HEAD := 96.0  ## the printed head's band
const RULE := 46.0  ## ruled line to line
const HAND_SIZE := 40.0
const HEAD_SIZE := 46.0  ## the day, at the head of today's page
const TIME_SIZE := 36.0
const TILT_DEG := -1.2  ## held a touch askew
const OPEN_S := 0.3
const CLOSE_S := 0.22

const LEATHER := Color(0.17, 0.14, 0.12)
const PAPER := Color(0.9, 0.85, 0.73)
const PAPER_EDGE := Color(0.78, 0.72, 0.6)
const RULE_INK := Color(0.42, 0.52, 0.66, 0.28)
const MARGIN_INK := Color(0.74, 0.3, 0.26, 0.5)
const PRINT_INK := Color(0.17, 0.12, 0.09, 0.85)
const PENCIL := Color(0.3, 0.29, 0.29, 0.94)  ## graphite grey, not ink
const GILT := Color(0.84, 0.72, 0.45)

## What's written: the day and hour now, and the entries oldest first:
## [{day, part, text, next, list: [{text, done}]}]. `key`: the key that shuts it ("J").
var day := 1
var hour := 6.0
var entries: Array = []
var key := "J"

## 0 shut, 1 open: where the motion is. `opening`: which way it's going.
var shown := 0.0
var opening := false

var _dim: TextureRect
var _book: Control
var _leather: Control
var _paper: Control
var _ink: Control
var _pencil: Control
var _things: Control
var _hint: Label
var _u := 1.0
var _page := Vector2.ZERO
var _spread := Vector2.ZERO
var _rest_pos := Vector2.ZERO


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	# The world dimmed round the book, darker at the edges, not a black void.
	_dim = TextureRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.stretch_mode = TextureRect.STRETCH_SCALE
	_dim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var g := Gradient.new()
	g.set_color(0, Color(0.03, 0.02, 0.01, 0.46))
	g.set_color(1, Color(0.02, 0.015, 0.01, 0.78))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.62)
	tex.fill_to = Vector2(1.15, 1.15)
	tex.width = 128
	tex.height = 128
	_dim.texture = tex
	add_child(_dim)
	_book = Control.new()
	_book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book.draw.connect(_draw_shadow)
	add_child(_book)
	_leather = _surface(0, _draw_leather)
	_paper = _surface(1, _draw_paper)
	_ink = _surface(-1, _draw_ink)
	_pencil = _surface(2, _draw_pencil)
	_things = _surface(-1, _draw_things)
	_hint = Label.new()
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_font_override(&"font", PRINT_RM)
	_hint.add_theme_color_override(&"font_color", Color(0.86, 0.8, 0.68, 0.85))
	_hint.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.6))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_hint)


func _surface(kind: int, drawer: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if kind >= 0:
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter(&"kind", kind)
		m.set_shader_parameter(&"seed", 0.37 * kind)
		c.material = m
	c.draw.connect(drawer)
	_book.add_child(c)
	return c


func _ready() -> void:
	get_viewport().size_changed.connect(_layout)
	_layout()


## Bring it up (true) or put it away (false): a short motion, never a pop.
func set_open(on: bool) -> void:
	opening = on
	if on:
		visible = true
		_layout()
		redraw()
	set_process(true)


## Jump to the motion's end (tests; a load).
func settle() -> void:
	shown = 1.0 if opening else 0.0
	_place()


func _process(delta: float) -> void:
	var target := 1.0 if opening else 0.0
	if is_equal_approx(shown, target):
		set_process(false)
		return
	var step := delta / (OPEN_S if opening else CLOSE_S)
	shown = move_toward(shown, target, step)
	_place()


func _place() -> void:
	var t := shown
	# Up from below, slowing as it comes to hand (cubic out); straightening as it comes.
	var e := 1.0 - pow(1.0 - t, 3.0)
	var off := (1.0 - e) * (_spread.y * 0.75 + 40.0)
	_book.position = _rest_pos + Vector2(0.0, off)
	_book.rotation = deg_to_rad(lerpf(-5.0, TILT_DEG, e))
	_book.modulate.a = clampf(t * 2.5, 0.0, 1.0)
	_dim.modulate.a = e
	_hint.modulate.a = clampf((t - 0.6) / 0.4, 0.0, 1.0)
	visible = t > 0.0 or opening


## The sizes from the view's (1080p and the Steam Deck's 1280x800 alike).
func _layout() -> void:
	if not is_inside_tree():
		return
	var view := get_viewport_rect().size
	var ph := view.y * PAGE_H_OF_VIEW
	_u = ph / 1000.0
	var spread_w := (2.0 * PAGE_ASPECT * 1000.0 + GUTTER + 2.0 * BOARD) * _u
	if spread_w > view.x * 0.96:  # a narrow window: the book smaller, not cut
		_u *= view.x * 0.96 / spread_w
	_page = Vector2(PAGE_ASPECT * 1000.0, 1000.0) * _u
	_spread = Vector2(2.0 * _page.x + (GUTTER + 2.0 * BOARD) * _u, _page.y + 2.0 * BOARD * _u)
	_rest_pos = Vector2((view.x - _spread.x) * 0.5, view.y - _spread.y - view.y * 0.055)
	_book.size = _spread
	_book.pivot_offset = Vector2(_spread.x * 0.5, _spread.y)
	for c: Control in [_leather, _paper, _ink, _pencil, _things]:
		c.size = _spread
		if c.material:
			(c.material as ShaderMaterial).set_shader_parameter(&"px", _u)
	_hint.add_theme_font_size_override(&"font_size", maxi(14, int(view.y * 0.024)))
	_hint.text = "%s  shuts the book" % key
	_hint.size = Vector2(view.x * 0.4, view.y * 0.05)
	_hint.position = Vector2(_rest_pos.x + _spread.x - _hint.size.x, view.y - view.y * 0.05)
	_place()
	redraw()


func redraw() -> void:
	_rows = lay_out()  # once, for the pencil and the watch's page
	for c: Control in [_book, _leather, _paper, _ink, _pencil, _things]:
		c.queue_redraw()


func _left() -> Rect2:
	return Rect2(Vector2(BOARD, BOARD) * _u, _page)


func _right() -> Rect2:
	return Rect2(Vector2(BOARD + GUTTER, BOARD) * _u + Vector2(_page.x, 0.0), _page)


# --- The boards and the paper ------------------------------------------------------------------

func _draw_shadow() -> void:
	var u := _u
	for i in 4:  # soft, by a few widening passes
		var grow := (6.0 + i * 9.0) * u
		var r := Rect2(Vector2(-grow, -grow * 0.4) + Vector2(4, 14) * u, _spread + Vector2(grow * 2.0, grow * 1.4))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0.13)
		sb.set_corner_radius_all(int(grow + 10.0 * u))
		_book.draw_style_box(sb, r)


func _draw_leather() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = LEATHER
	sb.set_corner_radius_all(int(14.0 * _u))
	sb.border_color = LEATHER.darkened(0.35)
	sb.set_border_width_all(maxi(1, int(2.0 * _u)))
	_leather.draw_style_box(sb, Rect2(Vector2.ZERO, _spread))
	# The spine's fold down the middle.
	var mid := _spread.x * 0.5
	_leather.draw_rect(Rect2(mid - 5.0 * _u, 0, 10.0 * _u, _spread.y), LEATHER.darkened(0.3))
	# The corners rubbed pale where they ride in a pocket.
	var k := 26.0 * _u
	var pale := Color(LEATHER.lightened(0.28), 0.8)
	for cx: float in [0.0, _spread.x]:
		for cy: float in [0.0, _spread.y]:
			var sx := 1.0 if cx == 0.0 else -1.0
			var sy := 1.0 if cy == 0.0 else -1.0
			_leather.draw_colored_polygon(PackedVector2Array([Vector2(cx, cy) + Vector2(sx * 3.0, sy * 3.0) * _u,
					Vector2(cx + sx * k, cy + sy * 2.0 * _u), Vector2(cx + sx * 2.0 * _u, cy + sy * k)]), pale)
	# Blind-tooled rule round the board's edge, worn.
	var inset := 7.0 * _u
	_leather.draw_rect(Rect2(Vector2(inset, inset), _spread - Vector2(inset, inset) * 2.0), LEATHER.lightened(0.12), false, maxf(1.0, 1.4 * _u))


func _draw_paper() -> void:
	var u := _u
	# The page block's edges under each page (a fat little book), then the pages, each dipping a
	# little into the gutter as an open book's leaves do.
	for i in range(3, 0, -1):
		var o := float(i) * 2.4 * u
		var c := PAPER_EDGE.darkened(0.07 * i)
		_paper.draw_colored_polygon(_leaf(_left(), 0, Vector2(-o, o * 0.7)), c)
		_paper.draw_colored_polygon(_leaf(_right(), 1, Vector2(o, o * 0.7)), c)
	_paper.draw_colored_polygon(_leaf(_left(), 0), PAPER)
	_paper.draw_colored_polygon(_leaf(_right(), 1), PAPER.lightened(0.015))


## A page's outline: straight at its outer edge, its top and bottom bowing down toward the spine.
func _leaf(r: Rect2, side: int, off := Vector2.ZERO) -> PackedVector2Array:
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	var n := 12
	for i in n + 1:
		var f := float(i) / n
		var x := r.position.x + r.size.x * f
		var s := f if side == 0 else 1.0 - f  # 1 at the spine
		var dip := pow(s, 4.0) * 9.0 * _u
		top.append(Vector2(x, r.position.y + dip) + off)
		bottom.append(Vector2(x, r.end.y + dip * 0.6) + off)
	bottom.reverse()
	return top + bottom


func _draw_ink() -> void:
	var u := _u
	for side in 2:
		var r := _left() if side == 0 else _right()
		var spine_x := r.end.x if side == 0 else r.position.x
		var out_x := r.position.x if side == 0 else r.end.x
		# Age: the edges browned where the thumb and the air get at them.
		var age := Color(0.5, 0.36, 0.18, 0.2)
		var w := 30.0 * u
		_gradient(_ink, Rect2(r.position, Vector2(r.size.x, w)), age, 1)  # top
		_gradient(_ink, Rect2(Vector2(r.position.x, r.end.y - w), Vector2(r.size.x, w)), age, 3)  # bottom
		_gradient(_ink, Rect2(Vector2(out_x - (0.0 if side == 0 else w), r.position.y), Vector2(w, r.size.y)), age, 0 if side == 0 else 2)
		# The gutter's shade, where the page curves into the spine.
		var gw := 46.0 * u
		_gradient(_ink, Rect2(Vector2(spine_x - (gw if side == 0 else 0.0), r.position.y), Vector2(gw, r.size.y)),
				Color(0.18, 0.12, 0.06, 0.34), 2 if side == 0 else 0)
		# The rules, the margin and the printed head.
		var y := r.position.y + (HEAD + RULE) * u
		while y < r.end.y - 30.0 * u:
			_ink.draw_line(Vector2(r.position.x + 10.0 * u, y), Vector2(r.end.x - 10.0 * u, y), RULE_INK, maxf(1.0, 1.1 * u))
			y += RULE * u
		var mx := r.position.x + (MARGIN - 12.0) * u
		for dx: float in [0.0, 4.0]:  # the red double margin, as the 1881 diary's
			_ink.draw_line(Vector2(mx + dx * u, r.position.y + (HEAD - 16.0) * u), Vector2(mx + dx * u, r.end.y - 30.0 * u), MARGIN_INK, maxf(1.0, 1.0 * u))
		var head := "Memoranda."
		var hs := int(30.0 * u)
		var hw := PRINT.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, hs).x
		_ink.draw_string(PRINT, Vector2(r.position.x + (r.size.x - hw) * 0.5, r.position.y + 58.0 * u), head,
				HORIZONTAL_ALIGNMENT_LEFT, -1, hs, PRINT_INK)
		var ys := int(24.0 * u)
		var yw := PRINT_RM.get_string_size("1882.", HORIZONTAL_ALIGNMENT_LEFT, -1, ys).x
		var yx := r.end.x - 34.0 * u - yw if side == 1 else r.position.x + 34.0 * u
		_ink.draw_string(PRINT_RM, Vector2(yx, r.position.y + 58.0 * u), "1882.", HORIZONTAL_ALIGNMENT_LEFT, -1, ys, PRINT_INK)
		var hy := r.position.y + (HEAD - 16.0) * u
		_ink.draw_line(Vector2(r.position.x + 10.0 * u, hy), Vector2(r.end.x - 10.0 * u, hy), MARGIN_INK, maxf(1.0, 1.3 * u))
		_ink.draw_line(Vector2(r.position.x + 10.0 * u, hy + 5.0 * u), Vector2(r.end.x - 10.0 * u, hy + 5.0 * u), MARGIN_INK, maxf(1.0, 1.0 * u))


## His pencil, in its loop down the right board's edge: plain cedar, whittled to a point.
func _draw_things() -> void:
	var u := _u
	var x := _spread.x - 6.0 * u
	var w := 21.0 * u
	var y0 := _spread.y * 0.2
	var y1 := _spread.y * 0.8
	var cedar := Color(0.71, 0.53, 0.36)
	_things.draw_rect(Rect2(x + 3.0 * u, y0 + 6.0 * u, w, y1 - y0), Color(0, 0, 0, 0.25))  # its shadow
	_things.draw_rect(Rect2(x, y0, w, y1 - y0), cedar)
	_things.draw_rect(Rect2(x + w * 0.62, y0, w * 0.38, y1 - y0), cedar.darkened(0.18))  # a facet in shade
	_things.draw_rect(Rect2(x + w * 0.12, y0, w * 0.16, y1 - y0), cedar.lightened(0.12))
	# The whittled end (knife cuts, paler wood) and the lead.
	var tip := Vector2(x + w * 0.5, y0 - 46.0 * u)
	_things.draw_colored_polygon(PackedVector2Array([Vector2(x, y0), Vector2(x + w, y0), tip + Vector2(2.5 * u, 14.0 * u), tip + Vector2(-2.5 * u, 14.0 * u)]),
			Color(0.86, 0.74, 0.58))
	_things.draw_colored_polygon(PackedVector2Array([tip + Vector2(-2.5 * u, 14.0 * u), tip + Vector2(2.5 * u, 14.0 * u), tip]), Color(0.18, 0.18, 0.2))
	_things.draw_rect(Rect2(x, y1 - 3.0 * u, w, 3.0 * u), cedar.darkened(0.3))  # the cut end
	# The loop: a strap of the boards' leather across it.
	var ly := lerpf(y0, y1, 0.55)
	_things.draw_rect(Rect2(x - 8.0 * u, ly + 3.0 * u, w + 14.0 * u, 30.0 * u), Color(0, 0, 0, 0.3))
	_things.draw_rect(Rect2(x - 8.0 * u, ly, w + 12.0 * u, 30.0 * u), LEATHER.lightened(0.16))
	_things.draw_rect(Rect2(x - 8.0 * u, ly, w + 12.0 * u, 3.0 * u), LEATHER.lightened(0.32))


## A band shading from `c` at one side to nothing: side 0 from the left, 1 the top, 2 the right, 3 the bottom.
func _gradient(on: Control, r: Rect2, c: Color, side: int) -> void:
	var clear := Color(c, 0.0)
	var cols: PackedColorArray
	match side:
		0: cols = [c, clear, clear, c]
		1: cols = [c, c, clear, clear]
		2: cols = [clear, c, c, clear]
		_: cols = [clear, clear, c, c]
	on.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), cols)


# --- His pencil --------------------------------------------------------------------------------

## The lines as they're laid on today's page and the page before: [{page, row, text, size, kind}],
## kind "day", "time", "when", "text", "next", "gap", "done", "item", "past".
var _rows: Array = []


func _draw_pencil() -> void:
	var u := _u
	var marked := {}  # the pages whose to-do already has its N.B.
	for row: Dictionary in _rows:
		var r := _left() if int(row.page) == 0 else _right()
		var base := r.position.y + (HEAD + RULE * (int(row.row) + 1)) * u - 7.0 * u
		var size := int(float(row.size) * u)
		var jit := _jitter(String(row.text) + str(row.row))
		var x := r.position.x + (MARGIN + float(row.get("indent", 0.0))) * u + jit.x * u
		var col := PENCIL
		match String(row.kind):
			"when": col = Color(PENCIL, 0.62)
			"past", "done": col = Color(PENCIL, 0.55)
		var text := String(row.text)
		if String(row.kind) == "time":  # at the head line's far end
			x = r.end.x - MARGIN * u - _words_w(text, float(row.size)) * u
		var at := Vector2(x, base + jit.y * u)
		var w := hand(_pencil, text, at, size, col, hash(text + str(row.row)))
		if String(row.kind) == "done":
			_strike(at + Vector2(-4.0 * u, -size * 0.28), w + 8.0 * u, text)
		if String(row.kind) == "next":
			# Underlined twice, the second stroke shorter and looser, as a hand does it.
			var h := hash(text)
			_stroke(at + Vector2(-2.0 * u, 7.0 * u), at + Vector2(w + 3.0 * u, 6.0 * u + float(h % 3) * u), Color(PENCIL, 0.8), maxf(1.4, 2.0 * u), h)
			_stroke(at + Vector2(4.0 * u, 12.0 * u), at + Vector2(w * 0.94, 11.5 * u + float(h % 4) * 0.6 * u), Color(PENCIL, 0.6), maxf(1.2, 1.6 * u), h + 1)
			if not marked.has(int(row.page)):
				marked[int(row.page)] = true
				# In the margin, ended clear of the red rule.
				var nb_size := int(22.0 * u)
				var nb_w := hand(null, "N.B.", Vector2.ZERO, nb_size, PENCIL, 7)
				var nb_x := maxf(r.position.x + 3.0 * u, r.position.x + (MARGIN - 25.0) * u - nb_w)
				hand(_pencil, "N.B.", Vector2(nb_x, at.y - 2.0 * u), nb_size, Color(PENCIL, 0.95), 7)


## The time as he'd pencil it off his watch, to the nearest five minutes: "¼ past 10 a.m.",
## "½ past 3 p.m.", "20 to 7 p.m.", "noon".
static func pencil_time(hour: float) -> String:
	var mins := int(roundf(fposmod(hour, 24.0) * 12.0)) * 5
	var h := (mins / 60) % 24
	var m := mins % 60
	if m == 0 and h == 12:
		return "noon"
	if m == 0 and h == 0:
		return "midnight"
	var to := m > 30
	var hh := (h + 1) % 24 if to else h
	var ap := "a.m." if hh < 12 else "p.m."
	var h12 := hh % 12
	var hs := "12" if h12 == 0 else str(h12)
	var mm := 60 - m if to else m
	var part := {15: "¼", 30: "½"}.get(mm, str(mm)) as String
	if m == 0:
		return "%s %s" % [hs, ap]
	return "%s %s %s %s" % [part, "to" if to else "past", hs, ap]


## His hand: `text` written a letter at a time from `at` (its baseline's start), each letter a little
## its own (height, lean, pressure; now and then pressed twice), the whole line leaning forward and
## drifting off level (Sean, #1903: E, "a rougher hand"). Returns the width written. `seed` keeps a
## line the same from one drawing to the next. `on` null: measure only.
func hand(on: Control, text: String, at: Vector2, size: int, col: Color, seed: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var drift := rng.randf_range(-0.012, 0.012)  # the line's run off level
	var lean := 0.2 + rng.randf_range(-0.04, 0.05)  # a forward slant (a skew, radians)
	var pen := 0.0
	for i in text.length():
		var ch := text[i]
		var adv := HAND.get_char_size(ch.unicode_at(0), size).x
		if ch != " ":
			var s := rng.randf_range(0.93, 1.07)
			var rot := rng.randf_range(-0.05, 0.05) + drift
			var dy := pen * drift + rng.randf_range(-0.035, 0.035) * size
			var pressure := rng.randf_range(0.72, 1.0)
			var t := Transform2D(rot, Vector2(s, s * rng.randf_range(0.95, 1.06)), -lean, at + Vector2(pen, dy))
			var twice := rng.randf() < 0.22  # bore down on this one
			if on != null:
				on.draw_set_transform_matrix(t)
				on.draw_char(HAND, Vector2.ZERO, ch, size, Color(col, col.a * pressure))
				if twice:
					on.draw_char(HAND, Vector2(0.35, 0.25) * maxf(1.0, size / 30.0), ch, size, Color(col, col.a * 0.35))
		pen += adv * rng.randf_range(0.97, 1.03)
	if on != null:
		on.draw_set_transform_matrix(Transform2D.IDENTITY)
	return pen


func _jitter(s: String) -> Vector2:
	var h := hash(s)
	return Vector2(float(h % 7) - 3.0, float((h / 7) % 5) - 2.0) * 0.7


## A pencil line through, quick and not straight: out and a shorter stroke back over it.
func _strike(from: Vector2, w: float, s: String) -> void:
	var h := hash(s)
	var u := _u
	var rise := (float(h % 5) - 2.0) * 1.2 * u
	var pts := PackedVector2Array()
	for i in 7:
		var f := i / 6.0
		var wob := sin(f * 9.0 + float(h % 13)) * 1.3 * u
		pts.append(from + Vector2(w * f, rise * f + wob))
	_pencil.draw_polyline(pts, Color(PENCIL, 0.8), maxf(1.5, 2.4 * u), true)
	var back := PackedVector2Array()
	for i in 5:
		var f := 0.95 - i * 0.2
		back.append(from + Vector2(w * f, rise * f + 2.2 * u + sin(f * 7.0) * 1.0 * u))
	_pencil.draw_polyline(back, Color(PENCIL, 0.5), maxf(1.0, 1.5 * u), true)


## A stroke from `a` to `b` as a hand pulls it: bowed a little, wavering.
func _stroke(a: Vector2, b: Vector2, c: Color, t: float, seed: int) -> void:
	var pts := PackedVector2Array()
	var n := (b - a).normalized().orthogonal()
	for i in 9:
		var f := i / 8.0
		var off := sin(f * PI) * 2.5 * _u * (1.0 if seed % 2 == 0 else -1.0) + sin(f * 11.0 + seed) * 0.9 * _u
		pts.append(a.lerp(b, f) + n * off)
	_pencil.draw_polyline(pts, c, t, true)


## Where every pencilled line goes (and so what fits): today's page first, then the page before
## filled from the bottom up with what came before, the oldest dropped if it won't all go.
func lay_out() -> Array:
	var rows_per_page := int((1000.0 - HEAD - 40.0) / RULE) - 1
	var width := (PAGE_ASPECT * 1000.0 - 2.0 * MARGIN)
	# Today's: the day and the time by his watch on the head line, a line clear, the newest entry.
	var stamp := pencil_time(hour)
	var tsize := TIME_SIZE
	var head := Calendar.date_text(day) + "."  # (the date, not a day count: canon W10, #1832)
	# The date takes at most 60 % of the line (smaller if it must), the time the rest.
	var hsize := HEAD_SIZE * minf(1.0, width * 0.6 / maxf(_words_w(head, HEAD_SIZE), 1.0))
	var room := width - _words_w(head, hsize) - 30.0
	var tw := _words_w(stamp, tsize)
	if tw > room:
		tsize *= room / tw
	var today: Array = [{"text": head, "size": hsize, "kind": "day"}, {}]
	var time_row := {"text": stamp, "size": tsize, "kind": "time"}
	if entries.is_empty():
		today.append({"text": "Nothing written yet.", "size": HAND_SIZE, "kind": "text"})
	else:
		today.append_array(_entry_rows(entries[-1], width, true))
	var out: Array = []
	out.append(time_row)  # its page and row: the day's, set below
	if today.size() > rows_per_page:
		# Too long for one page: begun on the left page and carried over, as a man writes it; what
		# came before is on the leaves before (and what won't go on two pages is cut).
		# A list isn't split between pages: carried over whole from its blank line.
		var k := rows_per_page
		for g in today.size():
			if String((today[g] as Dictionary).get("kind", "")) == "gap" and g < k and today.size() - g <= rows_per_page:
				k = g + 1
		_place_rows(out, today.slice(0, k), 0)
		_place_rows(out, today.slice(k, k + rows_per_page), 1)
		time_row["page"] = 0
		time_row["row"] = 0
		return out
	_place_rows(out, today, 1)
	time_row["page"] = 1
	time_row["row"] = 0
	# The page before: the earlier entries, a blank line between, as many of the latest as fit.
	var before: Array = []
	for i in range(entries.size() - 2, -1, -1):
		var rows := _entry_rows(entries[i], width, false)
		if before.size() + rows.size() + (1 if not before.is_empty() else 0) > rows_per_page:
			break
		if not before.is_empty():
			rows.append({})
		before = rows + before
	_place_rows(out, before, 0)
	return out


## `rows` onto `page` from its first ruled line, blanks ({}) kept as a line clear.
func _place_rows(out: Array, rows: Array, page: int) -> void:
	for n in rows.size():
		var row: Dictionary = rows[n]
		if row.is_empty():
			continue
		row["page"] = page
		row["row"] = n
		out.append(row)


func _words_w(s: String, size: float) -> float:
	return HAND.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x


## An entry's lines, wrapped to the page: when, what happened, what's to do (fainter once it's gone
## by, `today` false, and never struck: crossed out, a hinge he never got read as got, #1879), and its list (each item
## struck when done).
func _entry_rows(e: Dictionary, width: float, today: bool) -> Array:
	var out: Array = []
	var when := "%s, %s." % [Calendar.short_date(int(e.get("day", 1))), String(e.get("part", ""))]
	if today and int(e.get("day", 1)) == day:  # written today: the day's at the head already
		when = String(e.get("part", "")).capitalize() + "."
	out.append({"text": when, "size": HAND_SIZE * 0.78, "kind": "when"})
	for line in _wrap(String(e.get("text", "")), width, HAND_SIZE):
		out.append({"text": line, "size": HAND_SIZE, "kind": "text"})
	var nx := String(e.get("next", ""))
	if nx != "":
		for line in _wrap(nx, width, HAND_SIZE):
			out.append({"text": line, "size": HAND_SIZE, "kind": "next" if today else "past"})
	if today and nx != "" and not (e.get("list", []) as Array).is_empty():
		out.append({"text": "", "size": HAND_SIZE, "kind": "gap"})
	for it: Variant in e.get("list", []):
		var item: Dictionary = it if it is Dictionary else {"text": String(it)}
		for line in _wrap("- " + String(item.get("text", "")), width - 20.0, HAND_SIZE):
			out.append({"text": line, "size": HAND_SIZE, "kind": "done" if bool(item.get("done", false)) else "item", "indent": 20.0})
	return out


## `s` broken into lines no wider than `width` (page units) at `size`.
func _wrap(s: String, width: float, size: float) -> PackedStringArray:
	var out: PackedStringArray = []
	var line := ""
	for word in s.split(" ", false):
		var trial := word if line == "" else line + " " + word
		if line != "" and _words_w(trial, size) > width:
			out.append(line)
			line = word
		else:
			line = trial
	if line != "":
		out.append(line)
	return out
