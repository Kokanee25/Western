class_name SignArt
## Painted sign boards (the texture factory's sign_* textures: an image model's lettering on
## weathered boards, cut to tiles; assets/textures/textures.json gives each board's size). A board
## is laid on once, not tiled, on the texel grid (lit tile by tile), at the size it was painted or
## scaled to fit.

## Which board a false front's sign text gets.
const BOARDS := {
	"SALOON": &"sign_saloon",
	"DRY GOODS": &"sign_dry_goods",
	"GENERAL STORE": &"sign_general_store",
	"JAIL": &"sign_jail",
	"LIVERY": &"sign_livery",
}
## The boards painted on R1's wood (Sean, 2026-10-25, #402), taken over BOARDS where they're painted.
const R1_BOARDS := {
	"SALOON": &"sign_saloon_r1",
	"LIVERY": &"sign_livery_r1",
	"EATING HOUSE": &"sign_eating_house",
}
const INDEX_PATH := "res://assets/textures/textures.json"

static var _index := {}
static var _textures := {}


## The painted board for a sign's text: R1's where it's painted, else the older one, else &"".
static func board_id(text: String) -> StringName:
	var t := text.to_upper()
	var r1: StringName = R1_BOARDS.get(t, &"")
	if r1 != &"" and board_size(r1) != Vector2.ZERO:
		return r1
	return BOARDS.get(t, &"")


## The painted board's size in metres (as painted), or zero if there's no such board.
static func board_size(id: StringName) -> Vector2:
	if _index.is_empty() and FileAccess.file_exists(INDEX_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(INDEX_PATH))
		_index = parsed if parsed is Dictionary else {}
	var e: Dictionary = _index.get(String(id), {})
	if e.is_empty() or not ResourceLoader.exists(PixelArt.FACTORY_PATH % id):
		return Vector2.ZERO
	return Vector2(e.metres[0], e.metres[1])


## A board of `size` (metres) facing +Z with the painting laid on its front once (a box with
## UVs in metres: MemberMesh). Null if there's no such board.
static func board(id: StringName, size: Vector2, thick := 0.025) -> MeshInstance3D:
	if board_size(id) == Vector2.ZERO:
		return null
	var mi := MeshInstance3D.new()
	mi.name = "SignBoard"
	mi.mesh = _box(Vector3(size.x, size.y, thick))
	mi.material_override = _material(id, size)
	return mi


## A box with the picture laid across x and up y on every face, in metres (MemberMesh runs u
## along the longest side, which turns a tall board's picture on its side).
static func _box(size: Vector3) -> ArrayMesh:
	var src := BoxMesh.new()
	src.size = size
	var arrays := src.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs := PackedVector2Array()
	var face := PackedVector2Array()
	# v runs down the board, as the picture's rows do (the texture stays as imported, compressed).
	for v in verts:
		uvs.append(Vector2(v.x + size.x * 0.5, size.y * 0.5 - v.y))
		face.append(Vector2(size.x, size.y))
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = face
	arrays[Mesh.ARRAY_TANGENT] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## The board's material: its picture once across `size` metres, one texel a tile (not tracked by
## PixelArt: F7's texel size mustn't stretch it).
static func _material(id: StringName, size: Vector2) -> ShaderMaterial:
	var key := "%s:%s" % [id, size]
	if _textures.has(key):
		return _textures[key]
	# The imported texture itself (VRAM-compressed, its mipmaps made on import): never read back
	# and flipped, which kept a full-size copy of every board in memory (#287).
	var tex := load(PixelArt.FACTORY_PATH % id) as Texture2D
	var m := ShaderMaterial.new()
	m.shader = PixelArt.grid_shader()
	m.set_shader_parameter(&"albedo_tex", tex)
	m.set_shader_parameter(&"tint", Color.WHITE)
	m.set_shader_parameter(&"roughness", 0.9)
	m.set_shader_parameter(&"texels_per_meter", float(tex.get_width()) / size.x)
	m.set_shader_parameter(&"use_mipmaps", true)
	# The lettering stays as painted however far off (no bigger far squares).
	m.set_shader_parameter(&"fixed_squares", true)
	_textures[key] = m
	return m


## A sign-writer's letters for `text` painted by the factory (kind `lettering`, `letters_<text>`:
## the ink alone, alpha where there's none), or null where none are painted.
static func letters(text: String) -> Texture2D:
	var path := PixelArt.FACTORY_PATH % ("letters_" + text.to_lower().replace(" ", "_"))
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Hang the painted board for `text` on a false front's sign member (FalseFrontBuilding calls it):
## as big as fits the front above the porch roof, kept to the board's shape, a hand's width
## proud of the boards. False if there's no painted board for that text (the lettered label stays).
static func hang(building: FalseFrontBuilding, sign: Node3D, text: String) -> bool:
	var id: StringName = board_id(text)
	var painted := board_size(id)
	if painted == Vector2.ZERO:
		return false
	# The room on the false front: its width less a margin, from the porch roof to the cornice.
	var room := Vector2(building.width - 0.6, building.front_height - 0.75 - building.sign_room_bottom())
	var k := minf(room.x / painted.x, room.y / painted.y)
	var size := painted * k
	var mi := board(id, size)
	# The plain board behind stays a member (bullets, fire) but isn't drawn: the painted one shows.
	for c in sign.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).visible = false
	sign.add_child(mi)
	# The sign member is centred on the front at its own height; the board goes centred in the room.
	var centre_y := building.sign_room_bottom() + room.y * 0.5
	mi.global_transform = Transform3D(building.global_basis.rotated(building.global_basis.y.normalized(), PI),
			building.to_global(Vector3(building.width * 0.5, centre_y, -0.075)))
	return true


static var _masks := {}


## A line of type as a mask (white, its ink in the alpha) for a shader to paint with (#2312: an awning's words, in
## the cloth's own shader): the type `size` texels, cut close, with its mipmaps. Drawn by the text server on the CPU,
## so it's there headless too.
static func type_mask(text: String, font: Font, size: int) -> Texture2D:
	var key := "%s/%s/%d" % [text, font.resource_path, size]
	if _masks.has(key):
		return _masks[key]
	var ts := TextServerManager.get_primary_interface()
	var line := TextLine.new()
	line.add_string(text, font, size)
	var fix := Vector2i(size, 0)
	var placed := []  # [the glyph's picture, where it goes (from the line's start, its baseline)]
	var pen := 0.0
	var box := Rect2()
	for g: Dictionary in ts.shaped_text_get_glyphs(line.get_rid()):
		var rid: RID = g.font_rid
		if rid.is_valid() and int(g.index) != 0:
			ts.font_render_glyph(rid, fix, g.index)
			var sheet: int = ts.font_get_glyph_texture_idx(rid, fix, g.index)
			var at := ts.font_get_glyph_uv_rect(rid, fix, g.index)
			if sheet >= 0 and at.size.x >= 1.0:
				var picture := ts.font_get_texture_image(rid, fix, sheet).get_region(Rect2i(at))
				picture.convert(Image.FORMAT_LA8)
				var to := Vector2(pen, 0.0) + (g.offset as Vector2) + ts.font_get_glyph_offset(rid, fix, g.index)
				placed.append([picture, to])
				box = Rect2(to, at.size) if placed.size() == 1 else box.merge(Rect2(to, at.size))
		pen += float(g.advance)
	if placed.is_empty():
		_masks[key] = null
		return null
	var out := Image.create_empty(int(ceilf(box.size.x)) + 4, int(ceilf(box.size.y)) + 4, false, Image.FORMAT_LA8)
	for e: Array in placed:
		var picture: Image = e[0]
		out.blend_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()), Vector2i(((e[1] as Vector2) - box.position).round()) + Vector2i(2, 2))
	out.generate_mipmaps()
	_masks[key] = ImageTexture.create_from_image(out)
	return _masks[key]
