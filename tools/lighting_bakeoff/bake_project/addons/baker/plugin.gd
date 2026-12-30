@tool
extends EditorPlugin
## #1870: LightmapGI.bake isn't open to scripts and the lightmapper is only in editor builds, so this opens
## res://room.scn in the editor, bakes its LightmapGI through the editor's own bake dialog, writes what the
## game needs (room.exr is the atlas; data.bin its users and probes) and quits.

func _enter_tree() -> void:
	_go.call_deferred()


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _go() -> void:
	while EditorInterface.get_resource_filesystem().is_scanning():
		await _wait(0.2)
	await _wait(1.0)
	EditorInterface.open_scene_from_path("res://room.scn")
	await _wait(1.0)
	var top := EditorInterface.get_edited_scene_root()
	var lm := top.get_node_or_null(^"Lightmap") as LightmapGI if top else null
	if lm == null:
		return _end("no LightmapGI in room.scn", 1)
	EditorInterface.edit_node(lm)
	await _wait(0.5)
	var bake: Button = null
	for b: Node in EditorInterface.get_base_control().find_children("*", "Button", true, false):
		if (b as Button).text == "Bake Lightmaps":
			bake = b
	if bake == null:
		return _end("no Bake Lightmaps button", 1)
	var dialog: Node = null
	for c in bake.get_children(true):
		if c.has_signal(&"file_selected"):
			dialog = c
	if dialog == null or bake.disabled:
		return _end("can't bake: %s" % bake.tooltip_text, 1)
	var t := Time.get_ticks_msec()
	dialog.emit_signal(&"file_selected", "res://room.lmbake")
	var ms := Time.get_ticks_msec() - t
	var data := lm.light_data
	if data == null:
		return _end("the bake left no data", 1)
	var tex: Array = data.lightmap_textures
	var f := FileAccess.open("res://data.bin", FileAccess.WRITE)
	f.store_var({"users": data.get(&"user_data"), "probes": data.get(&"probe_data"), "sh": data.is_using_spherical_harmonics(),
			"layers": tex.map(func(x: TextureLayered) -> int: return x.get_layers()),
			"files": tex.map(func(x: TextureLayered) -> String: return x.resource_path.get_file()), "bake_ms": ms})
	f.close()
	_end("baked %d users in %.1f s: %s" % [data.get_user_count(), ms / 1000.0,
			tex.map(func(x: TextureLayered) -> String: return "%dx%dx%d" % [x.get_width(), x.get_height(), x.get_layers()])], 0)


func _end(what: String, code: int) -> void:
	print("BAKER " + what)
	get_tree().quit(code)
