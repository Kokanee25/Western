class_name StreetGlass
extends RefCounted
## A building's panes as old glass seen from the street (#2305, art's; src/render/street_glass.gdshader): for a spec
## whose `materials.glass.look` is "street" (saloon B first; the other fronts keep the town's pane until #2304).
## Every pane of the building takes the street pane's material (one a pane size, as SashWindow.pane_material) and
## goes onto Layers.VIS_GLASS alone, and the building's indoor probes leave that layer out of their reflections,
## so a pane never mirrors the dim room it stands in the wall of: it mirrors the street it faces (StreetMirror, a
## probe only the panes take, one a front: `mirrors`), or the sky where the spec names none.
## `materials.glass` may set the shader's dials: `wave`, `mirror`, `clear_alpha`, `film`, `edges`, `bottom`.

const SHADER := "res://src/render/street_glass.gdshader"
const DIALS := ["wave", "mirror", "clear_alpha", "film", "edges", "bottom", "reach"]

static var _mats := {}


static func material(half: Vector3, dials: Dictionary) -> ShaderMaterial:
	var k := "%s/%d" % [Vector3i((half * 10000.0).round()), dials.hash()]
	if not _mats.has(k):
		var m := ShaderMaterial.new()
		m.shader = load(SHADER)
		m.set_shader_parameter(&"half_size", half)
		for d: String in DIALS:
			if dials.has(d):
				m.set_shader_parameter(d, float(dials[d]))
		m.resource_name = "street pane %s" % k
		_mats[k] = m
	return _mats[k]


## Dresses `b`'s panes (its members of kind `glass`) and takes its probes off them. Returns how many.
static func dress(b: Structure, dials: Dictionary) -> int:
	var n := 0
	for m: StructureMember in b.get_members():
		if m.kind != &"glass":
			continue
		var mi := m.drawn_node()
		if mi == null:
			continue
		mi.material_override = material(m.size * 0.5, dials)
		mi.layers = Layers.VIS_GLASS
		n += 1
	for c in b.get_children():
		if c is ReflectionProbe:
			# (a pane's mesh is on VIS_WALLS as every member's is: the rooms' probes leave that out too; a wall's
			# and a floor's are on the world's layer as well and keep them)
			(c as ReflectionProbe).reflection_mask &= ~(Layers.VIS_GLASS | Layers.VIS_WALLS)
	# What they mirror instead: the street each front faces (`mirrors`: [{box [cx, cy, cz, sx, sy, sz], eye [x, y, z]}],
	# the building's metres: the box holds that front's panes and reaches the fronts opposite, the eye the point
	# out in the street it is taken from).
	var k := 0
	for mr: Dictionary in dials.get("mirrors", []):
		var bx: Array = mr.box
		var e: Array = mr.eye
		var p := StreetMirror.make("StreetMirror%d" % k, Vector3(float(bx[0]), float(bx[1]), float(bx[2])), Vector3(float(bx[3]), float(bx[4]), float(bx[5])),
				Vector3(float(e[0]), float(e[1]), float(e[2])))
		p.set_meta(&"street_front", true)  # (what a rebuild frees)
		b.add_child(p)
		k += 1
	return n
