class_name StreetFront
## A front's dress on the street (#2305, art's): what a house hangs out to be found by. A black and gilt
## board hung under the walk's beam, striped canvas awnings off the beam's bays, gilt words on the show
## windows' glass and a slate of the day's fare on the wall between them. A spec asks with `front.street`
## {sign, awnings, glass, slate} (each key's fields at its builder below); SpecBuilding calls `dress` once
## its finishes are laid.
##
## The sign's board and the slate are members of the building (a ball splinters them, they burn, they
## come down with the beam or the boards that hold them); what's drawn on each rides it, as a false
## front's painted letters do. A pane's words are the pane's child, shot out with it. An awning is
## canvas on an iron frame, hung on its beam alone (StreetAwning: it comes down with it, tears, burns, takes a ball).
## A spec without the key builds as it did.
##
## The words that have no painted board (the factory's `letters_<text>`) are set in IM Fell English, the
## notebook's type (cut from Fell's seventeenth-century punches, the look of an 1880s sign-writer's
## roman), a slate's in the notebook's hand.

const META := &"street_front"
## The band a hung board or a slate goes in: over every other (SpecBuilding's run 0 to 6), so it rests on what it touches.
const TOP_BAND := 7
const CANVAS := "res://src/render/awning_canvas.gdshader"
const BAR_LENGTHS := 8
const ARM_LENGTHS := 4
const TYPE := "res://assets/fonts/IMFellEnglishSC-Regular.ttf"
const HAND := "res://assets/fonts/CedarvilleCursive-Regular.ttf"
const BLACK := Color(0.035, 0.032, 0.03)
const GILT := Color(0.6, 0.45, 0.19)
const IRON := Color(0.06, 0.057, 0.055)
const SLATE := Color(0.075, 0.085, 0.09)
const PINE := Color(0.3, 0.215, 0.13)
const CHALK := Color(0.84, 0.83, 0.78, 0.9)
const PAPER := Color(0.36, 0.31, 0.21)
const INK := Color(0.07, 0.06, 0.055)
const BODY := "res://assets/fonts/IMFellEnglish-Regular.ttf"
const GOLD_LEAF := Color(2.3, 1.55, 0.45)  # (leaf in shade mirrors the bright street: over 1, as a mirror is)

static var _paint: StandardMaterial3D
static var _canvas := {}


## Hangs the front's dress on `b` as `spec` (its `front.street`) asks. Returns the nodes it made.
static func dress(b: Structure, spec: Dictionary) -> Array:
	var made: Array = []
	var out := PropKit._axis(String(spec.get("out", "-z")))
	if spec.has("sign"):
		made.append(_sign(b, spec.sign, out))
	for old: StreetAwning in ThinCloth.of(b).filter(func(c: Node) -> bool: return c is StreetAwning):
		(old.body if old.down and is_instance_valid(old.body) else old).queue_free()
	b.remove_meta(ThinCloth.META)
	var aw: Dictionary = spec.get("awnings", {})
	var beams: Array = aw.get("beams", [])
	for i in beams.size():
		made.append(_awning(b, aw, String(beams[i]), String((aw.get("words", []) as Array)[i]) if i < (aw.get("words", []) as Array).size() else "", out, i))
	reshade(b)  # (once they're in the world)
	made.append_array(_porch(b, spec.get("porch", {})))
	for g: Dictionary in spec.get("glass", []):
		made.append_array(_glass_words(b, g, out))
	if spec.has("slate"):
		made.append(_slate(b, spec.slate, out))
	for bill: Dictionary in spec.get("bills", []):
		made.append(_bill(b, bill, out))
	made = made.filter(func(n: Variant) -> bool: return n != null)
	for n: Node in made:
		if n.get_parent() == b:
			n.set_meta(META, true)  # (what a rebuild frees: the rest go with their members)
	return made


## The awnings on `b` cast as one: a shadow-only mesh of their cloths and iron ("AwningShade"). Each a caster of
## its own, it is drawn again in the pass of every lamp and window light that reaches the walk (three awnings: a
## hundred draws a frame while people move there). Made again when one's changed: one come loose or fallen is in it as it
## lies, and casts its own only while it moves (StreetAwning).
static func shade(b: Node3D) -> void:
	if b == null or not is_instance_valid(b):
		return
	b.remove_meta(&"reshade")
	var t := Prof.start()
	var old := b.get_node_or_null(^"AwningShade") as MeshInstance3D
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	var inv := b.global_transform.affine_inverse()
	var mine := ThinCloth.of(b).filter(func(c: Node) -> bool: return c is StreetAwning and c.is_inside_tree())
	# Every one's points as made, in the same order, and the triangles of what of it is still so; then the loose
	# cloths (so a tear adds its own triangles and no others are counted out again).
	for aw: StreetAwning in mine:
		idx.append_array(aw.cast_index(v.size()))
		v.append_array((inv * aw.global_transform) * aw.cast_now())
	for aw: StreetAwning in mine:
		if aw.loose_casts():
			var base := v.size()
			v.append_array(inv * aw.sheet.points)
			idx.append_array(aw.loose_index(base))
	if idx.is_empty():
		if old:
			old.visible = false
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if old == null:
		old = MeshInstance3D.new()
		old.name = "AwningShade"
		var mat := StandardMaterial3D.new()
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED  # (cloth: a shadow from either side)
		old.material_override = mat
		old.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		old.set_meta(META, true)
		b.add_child(old)
	old.mesh = mesh
	old.visible = true
	Prof.stop(&"canvas", t)


## That, before the next frame's drawn: once, however many of them changed.
static func reshade(b: Node3D) -> void:
	if b != null and is_instance_valid(b) and not b.has_meta(&"reshade"):
		b.set_meta(&"reshade", true)
		shade.call_deferred(b)


## The shade under the walk's roof (PorchShade): `porch` {under (the share of the open fill), blend (m), boxes
## [{low, high, turn}]}, each box's faces where the shade is whole (the wall's face, the deck's underside, the
## posts' line).
static func _porch(b: Structure, d: Dictionary) -> Array:
	var made: Array = []
	var boxes: Array = d.get("boxes", [])
	for i in boxes.size():
		var box: Dictionary = boxes[i]
		var lo: Array = box.get("low", [0, 0, 0])
		var hi: Array = box.get("high", [0, 0, 0])
		var p := PorchShade.make("PorchShade%d" % i, Vector3(lo[0], lo[1], lo[2]), Vector3(hi[0], hi[1], hi[2]),
				float(d.get("under", 0.3)), float(d.get("blend", 0.5)), float(box.get("turn", 0.0)))
		b.add_child(p)
		made.append(p)
	return made


## The frame things on a front are laid in: +x to the right as the street sees it, +z out at the street.
static func _facing(out: Vector3) -> Basis:
	return Basis(Vector3.UP.cross(out).normalized(), Vector3.UP, out.normalized())


static func _member(b: Structure, id: String) -> StructureMember:
	var m := b.get_member(StringName(id))
	return m if m else b.get_member(StringName("%s/%s" % [b.structure_id, id]))


## A hanging sign: `sign` {beam (the member it hangs under), text (its painted letters, SignArt.letters),
## size [w, h], drop (from the beam's underside to its top, on two iron straps), id}. A black board, a
## gilt moulding, the letters on both faces. The board is a member (trim, in the last band: it rests on
## the beam it touches and on nothing else), its own box not drawn; what's drawn rides it.
static func _sign(b: Structure, d: Dictionary, out: Vector3) -> Node3D:
	var beam := _member(b, String(d.get("beam", "")))
	var ink := SignArt.letters(String(d.get("text", "")))
	if beam == null or ink == null:
		push_warning("StreetFront: %s: no beam %s or no painted letters for \"%s\" (its sign left out)" % [b.structure_id, d.get("beam", ""), d.get("text", "")])
		return null
	var w := float((d.get("size", [2.3, 0.56]) as Array)[0])
	var h := float((d.get("size", [2.3, 0.56]) as Array)[1])
	var drop := float(d.get("drop", 0.05))
	var face := _facing(out)
	var t := 0.04
	var keep: int = b.get(&"band")
	b.set(&"band", TOP_BAND)
	var m := b.add_member(String(d.get("id", "street/sign")), &"trim", &"dark_trim", face.x.abs() * w + Vector3.UP * (h + drop) + out.abs() * t,
			beam.position + Vector3.DOWN * (beam.size.y * 0.5 + (h + drop) * 0.5))
	b.set(&"band", keep)
	(m.get_child(0) as MeshInstance3D).visible = false
	var node := Node3D.new()
	node.name = "HangingSign"
	node.transform = Transform3D(face, Vector3.DOWN * drop * 0.5)
	var fw := 0.04
	var proud := t + 0.02
	var boxes := [
		[Vector3(w, h, t), Vector3.ZERO, BLACK],
		[Vector3(w, fw, proud), Vector3(0, h * 0.5 - fw * 0.5, 0), GILT], [Vector3(w, fw, proud), Vector3(0, -h * 0.5 + fw * 0.5, 0), GILT],
		[Vector3(fw, h, proud), Vector3(w * 0.5 - fw * 0.5, 0, 0), GILT], [Vector3(fw, h, proud), Vector3(-w * 0.5 + fw * 0.5, 0, 0), GILT]]
	for sx: float in [-1.0, 1.0]:
		# A strap each side: flat iron down both faces of the board from an eye under the beam.
		boxes.append([Vector3(0.032, drop + 0.1, t + 0.012), Vector3(sx * (w * 0.5 - 0.3), h * 0.5 + drop * 0.5 - 0.05, 0), IRON])
	var board := MeshInstance3D.new()
	board.name = "Board"
	board.mesh = _boxes(boxes)
	board.material_override = _painted()
	# (no shadow of its own: it hangs in the porch roof's shade, and a caster is drawn in every lamp's pass)
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(board)
	# The letters, as FacadeArt paints a false front's (the ink alone, cut out), on both faces.
	var lw := minf(w - fw * 2.0 - 0.16, (h - fw * 2.0 - 0.1) * float(ink.get_width()) / float(ink.get_height()))
	var lh := lw * float(ink.get_height()) / float(ink.get_width())
	var lm := StandardMaterial3D.new()
	lm.albedo_texture = ink
	lm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	lm.alpha_scissor_threshold = 0.5
	lm.roughness = 0.7
	lm.metallic_specular = 0.4
	for side in 2:
		var q := QuadMesh.new()
		q.size = Vector2(lw, lh)
		var letters := MeshInstance3D.new()
		letters.name = "Letters%d" % side
		letters.mesh = q
		letters.material_override = lm
		letters.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		letters.transform = Transform3D(Basis(Vector3.UP, PI * side), Vector3(0, 0, (t * 0.5 + 0.003) * (1.0 - 2.0 * side)))
		node.add_child(letters)
	m.add_child(node)
	return node


## A canvas awning off a beam's bay: `awnings` {beams, words (one a beam, on its valance), out (how far
## it stands off the beam), drop (how far its front bar is under its head), valance, inset (each end
## short of the beam's, clear of the posts: it hangs on the beam alone), stripe [colour], ground
## [colour], stripe_m}. The cloth is laced along the beam's face, runs out over three iron arms to a
## front bar and hangs from it in a scalloped valance; it sags between its arms and its bars.
static func _awning(b: Structure, d: Dictionary, beam_id: String, words: String, out: Vector3, k: int) -> Node3D:
	var beam := _member(b, beam_id)
	if beam == null:
		push_warning("StreetFront: %s: no beam %s (its awning left out)" % [b.structure_id, beam_id])
		return null
	var face := _facing(out)
	var bx := absf(face.x.dot(beam.size))  # the beam's run
	var bd := absf(out.dot(beam.size))
	var bh := beam.size.y
	var length := bx - 2.0 * float(d.get("inset", 0.25))
	var reach := float(d.get("out", 1.25))
	var drop := float(d.get("drop", 0.6))
	var val := float(d.get("valance", 0.26))
	var node := StreetAwning.new()
	node.name = "Awning%d" % k
	node.transform = Transform3D(face, beam.position)
	# Its head on the beam's street face, its front bar out and down.
	var head := Vector3(0, bh * 0.5 - 0.07, bd * 0.5 + 0.014)
	var bar := head + Vector3(0, -drop, reach)
	var slope := head.distance_to(bar)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(beam_id) + 2305
	node.head = head
	node.bar = bar
	node.length = length
	node.slope = slope
	node.valance = val
	node.phase = rng.randf() * TAU
	var cols := maxi(int(length / 0.04), 24) + 1  # (a scallop is a foot: eight points draw its curve)
	var srows := 7
	var vrows := 5
	var pts: Array[PackedVector3Array] = []
	var uvs: Array[PackedVector2Array] = []
	var cols_c: Array[PackedColorArray] = []
	for j in srows + vrows:
		var row := PackedVector3Array()
		var ruv := PackedVector2Array()
		var rc := PackedColorArray()
		for i in cols:
			var x := length * i / (cols - 1)
			var v := slope * j / (srows - 1)
			if j < srows:
				rc.append(Color(0, 0, 0))
			else:
				# The hem scalloped (a foot a scallop), the valance in soft folds, deeper toward the hem.
				var t := float(j - srows + 1) / vrows
				v = slope + val * t * (1.0 - 0.3 * (1.0 - sqrt(absf(sin(x * PI / 0.305)))) * t)
				# (the band the words stand on: all but the top and the hem; the hem bound)
				rc.append(Color(1.0 if t > 0.15 and t < 0.95 else 0.0, t, 1.0 if t > 0.95 else 0.0))
			row.append(node.surface(x, v))
			ruv.append(Vector2(x, v))
		pts.append(row)
		uvs.append(ruv)
		cols_c.append(rc)
	# The iron: the head and front bars, an arm at each end and the middle, a knee under each to the beam's foot.
	# (the front bar and the arms in lengths end to end: what bends them, StreetAwning.bend, moves their points)
	var boxes := [[Vector3(length, 0.026, 0.026), head + Vector3(0, -0.014, 0), IRON]]
	for n in BAR_LENGTHS:
		var run := (length + 0.08) / BAR_LENGTHS
		boxes.append([Vector3(run, 0.03, 0.03), bar + Vector3((n + 0.5) * run - (length + 0.08) * 0.5, -0.016, 0), IRON])
	var dir := (bar - head).normalized()
	for ax in [-0.5, 0.0, 0.5]:
		var x: float = ax * (length - 0.03)
		for n in ARM_LENGTHS:
			boxes.append([Vector3(0.028, 0.028, slope / ARM_LENGTHS), Vector3(x, -0.085, 0) + head.lerp(bar, (n + 0.5) / ARM_LENGTHS), IRON, Basis(Vector3.RIGHT, dir.cross(Vector3.RIGHT), dir)])
		# (an eye at each end joins it to the bars, which the cloth's sag keeps it clear of)
		for end: Vector3 in [head + Vector3(0, -0.055, 0.012), bar + Vector3(0, -0.055, -0.004)]:
			boxes.append([Vector3(0.036, 0.09, 0.02), Vector3(x, 0, 0) + end, IRON])
		var knee_a := head.lerp(bar, 0.62) + Vector3(x, -0.085, 0)
		var knee_b := Vector3(x, -bh * 0.5 + 0.025, bd * 0.5 + 0.008)
		var kd := (knee_a - knee_b).normalized()
		boxes.append([Vector3(0.022, 0.022, knee_a.distance_to(knee_b)), (knee_a + knee_b) * 0.5, IRON, Basis(Vector3.RIGHT, kd.cross(Vector3.RIGHT), kd)])
	# (the iron is in the whole cloth's own mesh, marked by its colour's alpha: an awning is one draw; alone for when
	# the cloth's come loose. Its words are painted in the cloth's own shader: a hole or a tear goes through them.)
	var frame := _boxes(boxes)
	var mat := _canvas_material(d).duplicate() as ShaderMaterial
	if words != "":
		_paint_words(mat, words, load(TYPE), length, slope, val, d)
	node.hang(b, "awning/%d" % k, beam, _sheet(pts, uvs, cols_c, frame), _sheet([], [], [], frame), mat)
	b.add_child(node)
	return node


## A valance's words, painted on its band in the stripes' colour: the type drawn to a mask (`SignArt.type_mask`) and
## laid where it stands on the cloth.
static func _paint_words(mat: ShaderMaterial, words: String, type: Font, length: float, slope: float, val: float, d: Dictionary) -> void:
	var mask := SignArt.type_mask(words, type, 96)
	if mask == null:
		return
	var per := val * 0.46 / (0.68 * 96.0)  # m a texel (the capitals stand 0.68 of the type's size)
	if mask.get_width() * per > length * 0.8:
		per = length * 0.8 / mask.get_width()
	var size := Vector2(mask.get_width(), mask.get_height()) * per
	var mid := Vector2(length * 0.5, slope + val * 0.52)
	var stripe: Array = d.get("stripe", [0.2, 0.36, 0.27])
	mat.set_shader_parameter(&"words", mask)
	mat.set_shader_parameter(&"words_at", Vector4(mid.x - size.x * 0.5, mid.y - size.y * 0.5, size.x, size.y))
	mat.set_shader_parameter(&"ink", Color(float(stripe[0]) * 0.75, float(stripe[1]) * 0.75, float(stripe[2]) * 0.75))


## Gilt words on a window's glass: `glass` [{x [from, to], y [from, to] (the wall's box the panes are
## in, the building's metres), z [from, to], words (one a pane, as the street reads them), tall}]. Each
## word is its pane's child, a little off the glass: the pane shot out takes its word with it.
static func _glass_words(b: Structure, d: Dictionary, out: Vector3) -> Array:
	var face := _facing(out)
	var xr: Array = d.get("x", [0, 0])
	var yr: Array = d.get("y", [0, 0])
	var zr: Array = d.get("z", [-0.4, 0.4])
	var panes: Array = []
	for m: StructureMember in b.members_of_kind(&"glass"):
		var p := m.position
		if p.x > float(xr[0]) and p.x < float(xr[1]) and p.y > float(yr[0]) and p.y < float(yr[1]) and p.z > float(zr[0]) and p.z < float(zr[1]) \
				and m.transform.basis.is_equal_approx(Basis.IDENTITY):
			panes.append(m)
	panes.sort_custom(func(a: StructureMember, c: StructureMember) -> bool: return face.x.dot(a.position) < face.x.dot(c.position))
	var words: Array = d.get("words", [])
	var made: Array = []
	for i in mini(panes.size(), words.size()):
		var pane: StructureMember = panes[i]
		var pw := absf(face.x.dot(pane.size))
		var label := _words(String(words[i]), load(TYPE), float(d.get("tall", 0.15)), pw * 0.8, GOLD_LEAF)
		label.name = "GlassWords"
		# (on the panes' layer: lit by the street, not the room behind, whose indoor fill reaches to the glass)
		label.layers = Layers.VIS_GLASS
		label.transform = Transform3D(face, out * (absf(out.dot(pane.size)) * 0.5 + 0.004) + Vector3.UP * float(d.get("lift", 0.0)))
		pane.add_child(label)
		made.append(label)
	return made


## A slate of the day's fare: `slate` {wall, at (along the wall), y (its foot over the ground), size
## [w, h], title, lines, id}. A pine frame round a school slate, the fare chalked in a hand. A member
## (trim) on the wall's boards, its own box not drawn.
static func _slate(b: Structure, d: Dictionary, out: Vector3) -> Node3D:
	var wid := String(d.get("wall", "front"))
	var walls: Dictionary = b.get(&"walls")  # (SpecBuilding's own, asked for by name: it calls this class)
	if not walls.has(wid):
		return null
	var w := float((d.get("size", [0.46, 0.62]) as Array)[0])
	var h := float((d.get("size", [0.46, 0.62]) as Array)[1])
	var battens: bool = String(((walls[wid].spec as Dictionary).get("outside", {}) as Dictionary).get("siding", "")) == "vertical"
	# Its box on the boards' face (trim on boards: it rests on them); drawn standing on the battens' where
	# the wall is board and batten (a batten is only at a joint: there may be none behind it to rest on).
	var d0 := FalseFrontBuilding.BOARD_T
	var stand := 0.019 if battens else 0.0
	var keep: int = b.get(&"band")
	b.set(&"band", TOP_BAND)  # (over the wall's boards, whatever band they were laid in)
	var m: StructureMember = b.call(&"_wall_member", String(d.get("id", "%s/fare_slate" % wid)), &"trim", &"dark_trim", walls[wid].dict,
			float(d.at) - w * 0.5, float(d.at) + w * 0.5, float(d.y), float(d.y) + h, d0, d0 + 0.022)
	b.set(&"band", keep)
	(m.get_child(0) as MeshInstance3D).visible = false
	var node := Node3D.new()
	node.name = "FareSlate"
	node.transform = Transform3D(_facing(out), out * (stand - 0.011))
	var fw := 0.045
	var boxes := [[Vector3(w - fw, h - fw, 0.008), Vector3(0, 0, 0.006), SLATE],
		[Vector3(w, fw, 0.022), Vector3(0, h * 0.5 - fw * 0.5, 0.011), PINE], [Vector3(w, fw, 0.022), Vector3(0, -h * 0.5 + fw * 0.5, 0.011), PINE],
		[Vector3(fw, h - fw * 2.0, 0.022), Vector3(w * 0.5 - fw * 0.5, 0, 0.011), PINE], [Vector3(fw, h - fw * 2.0, 0.022), Vector3(-w * 0.5 + fw * 0.5, 0, 0.011), PINE]]
	var board := MeshInstance3D.new()
	board.name = "Slate"
	board.mesh = _boxes(boxes)
	board.material_override = _painted()
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # (a thumb off the wall)
	node.add_child(board)
	var text := String(d.get("title", ""))
	for l in d.get("lines", []):
		text += "\n" + String(l)
	var lines := 1 + (d.get("lines", []) as Array).size()
	var label := _words(text, load(HAND), (h - fw * 2.0 - 0.06) / lines * 0.62, w - fw * 2.0 - 0.04, CHALK)
	label.position = Vector3(0, 0, 0.013)
	node.add_child(label)
	m.add_child(node)
	return node


## A printed bill tacked to the wall: `bills` [{at [x, y, z] (its middle, on the wall's face, the building's
## space), size [w, h], tilt (degrees), head, lines}]. Letterpress on buff paper gone yellow, its head in the
## type's capitals. Paper: it rides the board behind it and goes when that board does; nothing to hit.
static func _bill(b: Structure, d: Dictionary, out: Vector3) -> Node3D:
	var a: Array = d.get("at", [0, 0, 0])
	var at := Vector3(a[0], a[1], a[2])
	var on: StructureMember = null
	for m: StructureMember in b.members_of_kind(&"board"):
		if AABB(m.position - m.size * 0.5, m.size).grow(0.03).has_point(at):
			on = m
			break
	if on == null:
		return null
	var w := float((d.get("size", [0.28, 0.4]) as Array)[0])
	var h := float((d.get("size", [0.28, 0.4]) as Array)[1])
	var node := Node3D.new()
	node.name = "Bill"
	node.transform = on.transform.affine_inverse() * Transform3D(_facing(out) * Basis(Vector3.BACK, deg_to_rad(float(d.get("tilt", 0.0)))), at)
	var paper := MeshInstance3D.new()
	paper.name = "Paper"
	# (four tacks, and the foot lifting off the wall a little)
	var tack := Vector3(0.006, 0.006, 0.003)
	# (three bands of it: the head sun-browned, the foot water-stained and curling off the wall)
	var boxes := [[Vector3(w, h * 0.34, 0.0012), Vector3(0, h * 0.33, 0.0008), PAPER * 0.88],
		[Vector3(w, h * 0.34, 0.0012), Vector3(0, 0, 0.0008), PAPER],
		[Vector3(w, h * 0.33, 0.0012), Vector3(0, -h * 0.332, 0.004), PAPER * 0.8, Basis(Vector3.RIGHT, 0.05)]]
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			boxes.append([tack, Vector3(sx * (w * 0.5 - 0.014), sy * (h * 0.5 - 0.014), 0.002), IRON])
	paper.mesh = _boxes(boxes)
	paper.material_override = _painted()
	paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(paper)
	var head := _words(String(d.get("head", "")), load(TYPE), h * 0.085, w * 0.84, INK)
	head.position = Vector3(0, h * 0.5 - h * 0.14, 0.0022)
	node.add_child(head)
	var lines: Array = d.get("lines", [])
	if not lines.is_empty():
		var body := _words("\n".join(PackedStringArray(lines)), load(BODY), h * 0.6 / (lines.size() * 1.75), w * 0.8, INK)
		body.name = "Body"
		body.position = Vector3(0, -h * 0.09, 0.0022)
		node.add_child(body)
	on.add_child(node)
	return node


## Words set flat, facing +z: capitals `tall` metres high (the type's caps stand ~0.68 of its size),
## made smaller to fit `fit` metres across. Lit as any painted thing is; cut out, never blended.
static func _words(text: String, font: Font, tall: float, fit: float, colour: Color) -> Label3D:
	var label := Label3D.new()
	label.name = "Words"
	label.text = text
	label.font = font
	label.font_size = 96
	label.pixel_size = tall / (0.68 * 96.0)
	var across := 0.0
	for line in text.split("\n"):
		across = maxf(across, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x)
	if across * label.pixel_size > fit:
		label.pixel_size = fit / across
	label.modulate = colour
	label.outline_size = 0
	label.shaded = true
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return label


## Painted wood and iron: one material, each box its own colour.
static func _painted() -> StandardMaterial3D:
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.vertex_color_use_as_albedo = true
		_paint.roughness = 0.62
		_paint.metallic_specular = 0.35
	return _paint


static func _canvas_material(d: Dictionary) -> ShaderMaterial:
	var key := d.hash()
	if not _canvas.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(CANVAS)
		m.set_shader_parameter(&"noise", MaterialLibrary.noise())
		for name: String in ["stripe", "ground", "band"]:
			if d.has(name):
				var c: Array = d[name]
				m.set_shader_parameter({"stripe": &"stripe_a", "ground": &"stripe_b", "band": &"band"}[name], Color(float(c[0]), float(c[1]), float(c[2])))
		for name: String in ["stripe_m", "fade", "through", "wind"]:
			if d.has(name):
				m.set_shader_parameter(StringName(name), float(d[name]))
		_canvas[key] = m
	return _canvas[key]


## Boxes as one mesh, each [size, middle, colour, basis (optional)]: flat faces, the colour on its vertices.
static func _boxes(list: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e: Array in list:
		var size: Vector3 = e[0]
		var xf := Transform3D(e[3] if e.size() > 3 else Basis(), e[1])
		st.set_color(e[2])
		for axis in 3:
			for sgn: float in [-1.0, 1.0]:
				var n := Vector3.ZERO
				n[axis] = sgn
				var u := Vector3.ZERO
				u[(axis + 1) % 3] = 1.0
				var v := n.cross(u)
				var c := n * size[axis] * 0.5
				var hu := u * size[(axis + 1) % 3] * 0.5
				var hv := v * size[(axis + 2) % 3] * 0.5
				# (u, v, n right-handed: p0 p1 p2 runs anticlockwise seen from outside; Godot's fronts are clockwise)
				var p := [c - hu - hv, c + hu - hv, c + hu + hv, c - hu + hv]
				for i: int in [0, 2, 1, 0, 3, 2]:
					st.set_normal(xf.basis * n)
					st.add_vertex(xf * (p[i] as Vector3))
	return st.commit()


## A cloth's grid as a mesh: rows from its head to its hem, each row along +x; its face (the side the
## rows' run and the columns' turn out to: up and out at the street) the front.
## `solid`: a mesh of plain triangles joined to it (an awning's iron), its colour's alpha 0 to say so.
static func _sheet(pts: Array[PackedVector3Array], uvs: Array[PackedVector2Array], colours: Array[PackedColorArray], solid: ArrayMesh = null) -> ArrayMesh:
	var rows := pts.size()
	var cols := pts[0].size() if rows > 0 else 0
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for j in rows:
		for i in cols:
			var tx := pts[j][mini(i + 1, cols - 1)] - pts[j][maxi(i - 1, 0)]
			var tv := pts[mini(j + 1, rows - 1)][i] - pts[maxi(j - 1, 0)][i]
			v.append(pts[j][i])
			n.append(tv.cross(tx).normalized())
			uv.append(uvs[j][i])
			col.append(colours[j][i])
	for j in rows - 1:
		for i in cols - 1:
			var a := j * cols + i
			var c := (j + 1) * cols + i
			idx.append_array([a, a + 1, c, a + 1, c + 1, c])
	if solid != null:
		var sa := solid.surface_get_arrays(0)
		var sv: PackedVector3Array = sa[Mesh.ARRAY_VERTEX]
		var sn: PackedVector3Array = sa[Mesh.ARRAY_NORMAL]
		var base := v.size()
		for i in sv.size():
			v.append(sv[i])
			n.append(sn[i])
			uv.append(Vector2.ZERO)
			col.append(Color(0, 0, 0, 0))
			idx.append(base + i)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = col
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
