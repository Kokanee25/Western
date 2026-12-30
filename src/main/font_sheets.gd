class_name FontSheets
extends Node
## With the renderer on its own thread (Settings.render_thread), each sheet of letters drawn again
## from a copy of its own a moment after new letters go on it (#1783). Godot 4.7.2's text server
## writes the next letters into the very Image it has just queued for the render thread: now and then
## that thread finds it empty ("p_image->is_empty()"), drops the update, and those letters stay blank
## until another new one goes on the sheet. Settings adds this only with the thread on.

const EVERY := 0.1
const FONTS := "res://assets/fonts"

var sent := 0
var _fonts: Array[FontFile] = []
var _seen := {}  # [font, size] -> how many letters it had when last sent
var _in := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for f: String in ResourceLoader.list_directory(FONTS):
		if f.get_extension() == "ttf":
			_fonts.append(load(FONTS.path_join(f)))
	if ThemeDB.fallback_font is FontFile:
		_fonts.append(ThemeDB.fallback_font)


func _process(delta: float) -> void:
	_in -= delta
	if _in > 0.0:
		return
	_in = EVERY
	var ts := TextServerManager.get_primary_interface()
	for f in _fonts:
		for r: RID in f.get_rids():
			for size: Vector2i in ts.font_get_size_cache_list(r):
				var letters := ts.font_get_glyph_list(r, size)
				var key := [r, size]
				if letters.size() == int(_seen.get(key, 0)):
					continue
				_seen[key] = letters.size()
				_send(ts, r, size, letters)


func _send(ts: TextServer, r: RID, size: Vector2i, letters: PackedInt32Array) -> void:
	var done := {}
	for g in letters:
		var t := ts.font_get_glyph_texture_idx(r, size, g)
		if t < 0 or done.has(t):
			continue
		done[t] = true
		var sheet := ts.font_get_glyph_texture_rid(r, size, g)
		if sheet.is_valid():
			RenderingServer.texture_2d_update(sheet, ts.font_get_texture_image(r, size, t).duplicate() as Image, 0)
			sent += 1
