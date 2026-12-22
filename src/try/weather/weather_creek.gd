class_name WeatherCreek
extends Node3D
## Salt Creek in flood (`try weather`, #1825): the brown water a storm on the high ground sends down, along the
## creek from above the west ford to the canyon's head. How deep it is comes from the plan (`WeatherPlan.creek`);
## the banks are the valley's own (a sheet as wide as the channel, cut to the water's edge by the ground it runs
## between), so it spreads as it rises and leaves the fords as it falls. In it you're slowed and carried (wade
## it to the knee; over `ford_closed_m` it has your feet and you go where it goes), and a ride that would cross
## a closed ford goes round by the nearest bridge.

const STEP := 5.0
const SHADER := "res://src/try/weather/flood.gdshader"
## Upstream and downstream ends (x along the creek's line).
const FROM_X := -1000.0
const TO_X := 1030.0
## A man in fast water: how much of his own walk he keeps at the closed depth.
const WADE_KEEPS := 0.35

var w: TryWeather
## Each Salt Creek ford: {road, at, y} (ValleyFordWater's).
var fords: Array = []
## The creek's line in that stretch, each point's bed and the channel's half-width there: [Vector2, bed y, half].
var rows: Array = []
var mesh: MeshInstance3D
var _mat: ShaderMaterial
var _run := 0.0


func _ready() -> void:
	process_physics_priority = -1  # before the player's own step: the push is this tick's
	if w.valley == null or w.valley.markers == null:
		return
	var fw: ValleyFordWater = w.valley.markers.ford_water
	if fw != null:
		fords = fw.fords
	_lay(w.valley.layout)


func closed() -> bool:
	return w.water >= w.tuning.ford_closed_m


## The ford nearest town, for the talk.
func near_town() -> Vector3:
	var best := Vector3.ZERO
	var best_m := INF
	for f: Dictionary in fords:
		var a: Vector2 = f.at
		if a.length() < best_m:
			best_m = a.length()
			best = Vector3(a.x, float(f.y), a.y)
	return best


func _lay(layout: ValleyLayout) -> void:
	var line := layout.water_line("creek")
	var data: Array = ((layout.data.get("water", {}) as Dictionary).get("creek", {}) as Dictionary).get("line", [])
	if line.size() < 2:
		return
	var long := 0.0
	for i in line.size() - 1:
		long += line[i].distance_to(line[i + 1])
	var s := 0.0
	var last := INF
	while s < long:
		var pd := ValleyFordWater.point_at(line, s)
		var p: Vector2 = pd[0]
		s += STEP
		if p.x < FROM_X or p.x > TO_X:
			continue
		# (Never rising downstream: the bake's bed is rough, the water isn't.)
		last = minf(last, w.ground(p.x, p.y))
		rows.append([p, last, _half_at(data, p), pd[1]])


## The channel's half-width at `p`, from the plan's vertices either side.
static func _half_at(data: Array, p: Vector2) -> float:
	for i in data.size() - 1:
		var a := Vector2(data[i][0], data[i][1])
		var b := Vector2(data[i + 1][0], data[i + 1][1])
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		if q.distance_to(p) < 0.5:
			return lerpf(float(data[i][3]), float(data[i + 1][3]), a.distance_to(q) / maxf(a.distance_to(b), 0.01))
	return 10.0


## Its sheet, at the bed's own level (lifted to the water's by moving the node). Made at the first flood.
func _build() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := [-1.0, -0.6, -0.25, 0.0, 0.25, 0.6, 1.0]
	for k in rows.size():
		var r: Array = rows[k]
		var d: Vector2 = r[3]
		if k > 0 and k < rows.size() - 1:
			d = ((rows[k + 1][0] as Vector2) - (rows[k - 1][0] as Vector2)).normalized()
		var side := Vector2(-d.y, d.x)
		for a: float in across:
			var p: Vector2 = (r[0] as Vector2) + side * float(r[2]) * 1.05 * a
			st.set_normal(Vector3.UP)
			st.set_tangent(Plane(Vector3(d.x, 0.0, d.y), 1.0))
			st.set_uv(Vector2(a * float(r[2]), k * STEP))
			st.add_vertex(Vector3(p.x, float(r[1]), p.y))
	var n := across.size()
	for k in rows.size() - 1:
		for j in n - 1:
			for q: int in [k * n + j, (k + 1) * n + j, (k + 1) * n + j + 1, k * n + j, (k + 1) * n + j + 1, k * n + j + 1]:
				st.add_index(q)
	mesh = MeshInstance3D.new()
	mesh.name = "Flood"
	mesh.mesh = st.commit()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = load(SHADER)
	mesh.material_override = _mat
	add_child(mesh)


func _process(delta: float) -> void:
	var up := w.water > w.tuning.low_water_m + 0.04
	if up and mesh == null and not rows.is_empty() and DisplayServer.get_name() != "headless":
		_build()
	if mesh == null:
		return
	mesh.visible = up
	if up:
		mesh.position.y = w.water
		_run += current(w.water) * delta
		_mat.set_shader_parameter(&"run", _run)
		_mat.set_shader_parameter(&"rough_water", clampf(inverse_lerp(0.3, 1.4, w.water), 0.0, 1.0))


## How fast it runs (m/s) at `depth`: as the square root, from the two depths the tuning gives.
func current(depth: float) -> float:
	return w.tuning.current_low + (w.tuning.current_metre - w.tuning.current_low) \
			* sqrt(maxf(depth - w.tuning.low_water_m, 0.0) / (1.0 - w.tuning.low_water_m))


## The water at (x, z): {deep (m over the ground there), y (its surface), way (downstream, flat), mid (0 the edge .. 1
## the middle)}; {} on dry land.
func at(p: Vector3) -> Dictionary:
	var here := Vector2(p.x, p.z)
	var best := -1
	var best_m := INF
	for i in rows.size():
		var m := (rows[i][0] as Vector2).distance_squared_to(here)
		if m < best_m:
			best_m = m
			best = i
	if best < 0 or sqrt(best_m) > float(rows[best][2]) + STEP:
		return {}
	var y := float(rows[best][1]) + w.water
	var deep := y - w.ground(p.x, p.z)
	if deep <= 0.0:
		return {}
	var d: Vector2 = rows[best][3]
	return {"deep": deep, "y": y, "way": Vector3(d.x, 0.0, d.y), "mid": clampf(deep / w.water, 0.0, 1.0)}


func _physics_process(delta: float) -> void:
	if w.water <= w.tuning.low_water_m + 0.04:
		return
	var you := get_tree().get_first_node_in_group(&"player") as Player
	if you != null and you.is_inside_tree():
		carry(you, delta)


## You in it: your walk slowed by how deep you are, and the current on you by the same.
func carry(you: Player, _delta: float) -> void:
	var p := you.global_position
	var here := at(p)
	if here.is_empty() or p.y > float(here.y) - 0.15:
		return  # (dry, or over it: the bridge)
	var deep := minf(float(here.y) - p.y, 1.8)
	var hold := clampf(inverse_lerp(0.15, w.tuning.ford_closed_m, deep), 0.0, 1.0)
	var walk := Vector3(you.velocity.x, 0.0, you.velocity.z)
	you.pushed((here.way as Vector3) * current(deep) * lerpf(0.25, 1.0, hold) * float(here.mid)
			- walk * hold * (1.0 - WADE_KEEPS))


## The metres of a ride from `from` to `to` (`m` its way over the fords): with the creek between and the fords
## closed, round by whichever bridge is shortest.
func way(from: Vector3, to: Vector3, m: float, winding: float) -> float:
	if not closed() or w.valley == null or not between(from, to):
		return m
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	var best := INF
	for br: Dictionary in w.valley.layout.data.get("bridges", []):
		# (The wagon bridges over the creek; the trestle's the railway's, the overpass no water.)
		if br.has("at") and (br.get("road", "") != "" or String(br.id) == "bridge_t") and String(br.id) in ["bridge_a", "bridge_t"]:
			var c := ValleyLayout.xz(br.at)
			best = minf(best, a.distance_to(c) + c.distance_to(b))
	return maxf(m, best * winding) if best < INF else m


## The creek runs between them (the straight way crosses it an odd number of times).
func between(from: Vector3, to: Vector3) -> bool:
	var line := w.valley.layout.water_line("creek")
	var n := 0
	for i in line.size() - 1:
		if Geometry2D.segment_intersects_segment(Vector2(from.x, from.z), Vector2(to.x, to.z), line[i], line[i + 1]) != null:
			n += 1
	return n % 2 == 1
