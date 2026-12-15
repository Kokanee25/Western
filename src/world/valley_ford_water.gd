class_name ValleyFordWater
extends MeshInstance3D
## Water at Salt Creek's fords (#1873: "North, past the ford" and a blind player saw a dip with a
## rock, no water). The creek's bed is carved in the bake and tinted on the ground (ValleyMarks), but
## nothing in it was wet. Here a shallow strip of water lies in the bed along the creek each side of
## every road that fords it (valley.json's `crosses` naming Salt Creek; the arroyo's fords stay dry):
## `REACH` m up and down the creek, its surface `DEPTH` over the bed's middle and never rising
## downstream, its edges and ends fading out (vertex alpha) so the banks and the gravel take it.
## One mesh for all of them; no body (you wade it: ankle deep). The look is a plain material, dark
## and glossy, for the art lane to replace.

## How far up and down the creek from the crossing (m), the step along it, the water's half-width
## (m: the creek is "about 2-4 m wide" at low water) and its depth over the bed's middle.
const REACH := 45.0
const STEP := 1.5
const HALF := 1.8
const DEPTH := 0.22
## The water's colour (its alpha the most it's seen through).
const COLOUR := Color(0.16, 0.19, 0.17, 0.82)

## Each ford's water: {road, at (Vector2, the crossing), y (the surface there)}.
var fords: Array[Dictionary] = []


## Every Salt Creek ford's water from the plan over the terrain (`height(x, z)` callable).
static func build(layout: ValleyLayout, height: Callable) -> ValleyFordWater:
	var w := ValleyFordWater.new()
	w.name = "FordWater"
	var line := layout.water_line("creek")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for f: Dictionary in ValleyMarks.fords(layout):
		if not "Salt Creek" in String(f.what) or line.size() < 2:
			continue
		var y := w._strip(st, line, f.at, height)
		w.fords.append({"road": f.road, "at": f.at, "y": y})
		any = true
	if any:
		st.generate_normals()
		w.mesh = st.commit()
		w.material_override = _material()
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return w


## Arc length along `line` of the point nearest `c`.
static func along_of(line: PackedVector2Array, c: Vector2) -> float:
	var best := INF
	var at := 0.0
	var run := 0.0
	for i in line.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(c, line[i], line[i + 1])
		if q.distance_to(c) < best:
			best = q.distance_to(c)
			at = run + line[i].distance_to(q)
		run += line[i].distance_to(line[i + 1])
	return at


## The point and the way downstream at arc length `s` along `line`.
static func point_at(line: PackedVector2Array, s: float) -> Array:
	var run := 0.0
	for i in line.size() - 1:
		var l := line[i].distance_to(line[i + 1])
		if s <= run + l or i == line.size() - 2:
			var d := (line[i + 1] - line[i]).normalized()
			return [line[i] + d * clampf(s - run, 0.0, l), d]
		run += l
	return [line[0], Vector2.RIGHT]


## One ford's strip; its surface's height at the crossing.
func _strip(st: SurfaceTool, line: PackedVector2Array, at: Vector2, height: Callable) -> float:
	var s0 := along_of(line, at)
	var n := int(ceil(REACH * 2.0 / STEP))
	var rows: Array = []
	for k in n + 1:
		var s := s0 - REACH + k * STEP
		var pd := point_at(line, s)
		rows.append([pd[0], pd[1], float(height.call((pd[0] as Vector2).x, (pd[0] as Vector2).y)) + DEPTH, s - s0])
	# Never rising downstream (water lies level or falls): from the top down, each no higher than the last.
	for k in range(1, rows.size()):
		rows[k][2] = minf(float(rows[k][2]), float(rows[k - 1][2]))
	var across := [-1.0, -0.6, 0.0, 0.6, 1.0]
	var edge_a := [0.0, 1.0, 1.0, 1.0, 0.0]
	var y_at := 0.0
	var best := INF
	for k in rows.size():
		if absf(float(rows[k][3])) < best:
			best = absf(float(rows[k][3]))
			y_at = float(rows[k][2])
	for k in rows.size() - 1:
		for j in across.size() - 1:
			var quad := [[k, j], [k + 1, j], [k + 1, j + 1], [k, j], [k + 1, j + 1], [k, j + 1]]
			for q: Array in quad:
				var r: Array = rows[q[0]]
				var c: Vector2 = r[0]
				var d: Vector2 = r[1]
				var side := Vector2(-d.y, d.x)
				var p := c + side * HALF * float(across[q[1]])
				var end_fade := clampf((REACH - absf(float(r[3]))) / (REACH * 0.35), 0.0, 1.0)
				var col := COLOUR
				col.a *= float(edge_a[q[1]]) * end_fade
				st.set_color(col)
				st.add_vertex(Vector3(p.x, float(r[2]), p.y))
	return y_at


static func _material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.06
	m.metallic_specular = 0.7
	return m
