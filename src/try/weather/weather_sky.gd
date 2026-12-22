class_name WeatherSky
extends Node3D
## The weather as it's seen (`try weather`, #1825): nothing laid over the picture, all of it in the world.
## - The sky's own (RealSky's hooks: the cloud over town, the head building over the peaks, how thick, the dust).
## - Each flash a real light: a DirectionalLight3D from where the stroke is, blue-white, its strokes' flicker,
##   casting the buildings' shadows; the sky it lights lifts the ambient; the channel itself a mesh in the world.
## - Rain as streaks falling round you, lit by whatever light there is, stopped by the roofs (a height field over
##   the town: GPUParticlesCollisionHeightField3D), each with its splash; the far rain is the air thickened.
## - Dust as the air itself (a volume of the engine's fog, thick enough that sight ends at `dust_sight_m`, none of it
##   in the rooms), with the grit going by on the wind.

const BOLT := "res://src/try/weather/bolt.gdshader"
const RAIN := "res://src/try/weather/rain.gdshader"
const GRIT := "res://src/try/weather/grit.gdshader"
const DUST := "res://src/try/weather/dust.gdshader"
const RAIN_MAX := 9000
const RAIN_BOX := 15.0
const FALL := 8.5
## The rain farther off than single drops are made: cards of many.
const SHEETS := 460
const SHEET_BOX := 34.0
const GRIT_MAX := 2600
## A far bolt sorts between RealSky's clouds and its far land; one nearer than `BOLT_NEAR` (m) before the land.
const SORT_BOLT := 925.0
const SORT_BOLT_NEAR := 850.0
const BOLT_NEAR := 4000.0
## Contrast's gone at `DARK_AT / sight` of extinction a metre (Koschmieder: 2% of it left at sight's end is 3.9; at
## 3.0 a man's shape is just lost).
const DARK_AT := 3.0
const ROOMS := 6

var w: TryWeather
var light: DirectionalLight3D
## Flashes alight: {f, t (s since), mesh (its bolt), mat}.
var _alight: Array[Dictionary] = []
var _rain: GPUParticles3D
var _splash: GPUParticles3D
var _sheets: GPUParticles3D
var _sheets_mat: ParticleProcessMaterial
var _rain_mat: ParticleProcessMaterial
var _field: GPUParticlesCollisionHeightField3D
var _grit: GPUParticles3D
var _grit_mat: ParticleProcessMaterial
var _dust: FogVolume
var _dust_mat: ShaderMaterial
var _drift := Vector3.ZERO
var _rooms_at := Vector3(0, -9999, 0)
var _room_boxes: Array = []
var _rooms_read := false
var _base := {}
var _wrote := {}
var _warm := 3
var _sent := -1.0
var _mirrored := false


func _ready() -> void:
	process_priority = 102  # after RealSky has set the hour's own light
	light = DirectionalLight3D.new()
	light.name = "Flash"
	light.light_color = w.tuning.flash_colour
	light.shadow_enabled = true
	# (More than the sun's: from low and far off, the ground's own bumps shadowed it in rings.)
	light.shadow_bias = 0.12
	light.shadow_normal_bias = 3.0
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	light.directional_shadow_max_distance = 110.0
	light.light_volumetric_fog_energy = 0.6
	light.light_angular_distance = 0.0
	light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	light.light_energy = 0.0
	light.visible = false
	add_child(light)
	# All of it made now, hidden or still, so its shaders are built as the switch goes on (at a load, behind the
	# card), not as the first storm breaks. With the switch off none of it's there (ShaderWarmup.SKIP_SHADERS).
	_make_rain()
	_make_grit()
	_make_dust()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.UP]:
		st.set_color(Color.BLACK)
		st.set_uv(Vector2.ZERO)
		st.add_vertex(p)
	_bolt_mesh(st).visible = false
	w.flashed.connect(_on_flash)


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(&"weather_wet", 0.0)
	RenderingServer.global_shader_parameter_set(&"weather_flash", Vector3.ZERO)
	var env := _env()
	if env != null:
		for k: String in _wrote:
			if env.get(k) == _wrote[k]:
				env.set(k, _base[k])
	var rs := _real_sky()
	if rs != null:
		rs.weather_off()


func _real_sky() -> RealSky:
	return get_tree().get_first_node_in_group(&"real_sky") as RealSky if is_inside_tree() else null


func _env() -> Environment:
	var dc := w.clock() if w.is_inside_tree() else null
	return dc.world_environment.environment if dc != null and dc.world_environment != null else null


func _process(delta: float) -> void:
	var t := Prof.start()
	var env := _env()
	var cam := get_viewport().get_camera_3d()
	if env == null or cam == null:
		return
	var n := w.now
	var rs := _real_sky()
	if rs != null:
		rs.set_coverage(float(n.cover))
		rs.cell = float(n.cell)
		var p := w.peaks() * float(n.cell_m)
		rs.cell_off = Vector2(p.x, p.z)
		rs.gloom = smoothstep(0.75, 1.0, float(n.cover)) * (1.0 if float(n.dust) < 0.05 else 0.0)
		rs.murk = float(n.dust)
		rs.murk_colour = w.tuning.dust_colour
	if absf(float(n.wet) - _sent) > 0.004:
		_sent = float(n.wet)
		RenderingServer.global_shader_parameter_set(&"weather_wet", _sent)
	_air(env, rs, cam)
	_flash(delta, env, cam, rs)
	_rainfall(cam)
	_blow(cam)
	Prof.stop(&"weather_sky", t)


# --- The air ------------------------------------------------------------------------------------------

## What the hour's own code last set `k` to (it's read again whenever it isn't what was written here).
func _own(env: Environment, k: String) -> Variant:
	var v: Variant = env.get(k)
	if not _wrote.has(k) or v != _wrote[k]:
		_base[k] = v
	return _base[k]


func _put(env: Environment, k: String, v: Variant) -> void:
	env.set(k, v)
	_wrote[k] = env.get(k)


func _air(env: Environment, rs: RealSky, cam: Camera3D) -> void:
	var dust := float(w.now.dust)
	var rain := float(w.now.rain)
	# Rain: a mile or so of sight at its hardest. Dust: DARK_AT over the sight it leaves.
	var thick := DARK_AT / w.tuning.dust_sight_m * dust
	_put(env, "volumetric_fog_density", float(_own(env, "volumetric_fog_density")) + rain * 0.00012)
	_put(env, "fog_density", float(_own(env, "fog_density")) + rain * 0.00003 + (0.0 if env.volumetric_fog_enabled else thick))
	_put(env, "volumetric_fog_sky_affect", lerpf(float(_own(env, "volumetric_fog_sky_affect")), 1.0, smoothstep(0.0, 0.2, dust)))
	_dust_air(thick, rs, cam)


func _make_dust() -> void:
	_dust = FogVolume.new()
	_dust.name = "Dust"
	_dust.visible = false
	_dust.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	_dust.size = Vector3(120.0, 70.0, 120.0)
	_dust_mat = ShaderMaterial.new()
	_dust_mat.shader = load(DUST)
	var n := FastNoiseLite.new()
	n.seed = 7
	n.frequency = 0.06
	var im: Array[Image] = n.get_seamless_image_3d(32, 32, 32)
	var tx := ImageTexture3D.new()
	tx.create(im[0].get_format(), 32, 32, 32, false, im)
	_dust_mat.set_shader_parameter(&"shape", tx)
	_dust.material = _dust_mat
	add_child(_dust)


## The dust: one volume round your eye, none of it in the nearest rooms (dust.gdshader).
func _dust_air(thick: float, rs: RealSky, cam: Camera3D) -> void:
	if thick <= 0.0:
		_dust.visible = false
		return
	if not _rooms_read:
		_rooms_read = true
		for p: ReflectionProbe in w.valley.find_children("*", "ReflectionProbe", true, false):
			if p.interior:
				_room_boxes.append([p.global_transform, p.size])
	_dust.visible = true
	_dust.global_position = cam.global_position
	_dust_mat.set_shader_parameter(&"thick", thick)
	_dust_mat.set_shader_parameter(&"dust", w.tuning.dust_colour)
	if rs != null:
		_dust_mat.set_shader_parameter(&"glow", rs.murk_light())
	_drift += -w.peaks() * float(w.now.wind) * get_process_delta_time()
	_dust_mat.set_shader_parameter(&"drift", _drift)
	if cam.global_position.distance_to(_rooms_at) < 4.0:
		return
	_rooms_at = cam.global_position
	_room_boxes.sort_custom(func(x: Array, y: Array) -> bool:
		return (x[0] as Transform3D).origin.distance_squared_to(_rooms_at) < (y[0] as Transform3D).origin.distance_squared_to(_rooms_at))
	var frames := []
	var halves := PackedVector3Array()
	for i in ROOMS:
		var on := i < _room_boxes.size()
		frames.append(Projection((_room_boxes[i][0] as Transform3D).affine_inverse()) if on else Projection.IDENTITY)
		halves.append((_room_boxes[i][1] as Vector3) * 0.5 if on else Vector3.ZERO)
	_dust_mat.set_shader_parameter(&"room_in", frames)
	_dust_mat.set_shader_parameter(&"room_half", halves)
	_dust_mat.set_shader_parameter(&"rooms", mini(_room_boxes.size(), ROOMS))


# --- Lightning ----------------------------------------------------------------------------------------

func _on_flash(f: Dictionary) -> void:
	_alight.append({"f": f, "t": 0.0, "mesh": null, "mat": null})


## How bright a flash is `t` seconds in: each stroke's rise is at once and its fall quick, the last one's current
## runs on a while.
func lit(strokes: Array, t: float) -> float:
	var v := 0.0
	for i in strokes.size():
		var dt := t - float(strokes[i][0])
		if dt < 0.0:
			continue
		v += float(strokes[i][1]) * exp(-dt / w.tuning.stroke_fade_s)
		if i == strokes.size() - 1:
			v += 0.35 * exp(-dt / 0.12)
	return minf(v, 1.2)


func _flash(delta: float, env: Environment, cam: Camera3D, rs: RealSky) -> void:
	var best := 0.0
	var total := 0.0
	var who := {}
	for a: Dictionary in _alight.duplicate():
		var f: Dictionary = a.f
		var v := lit(f.strokes, a.t)
		a.t += delta
		var last := float((f.strokes as Array)[(f.strokes as Array).size() - 1][0])
		if a.t > last + 0.7:
			if a.mesh != null:
				(a.mesh as Node).queue_free()
			_alight.erase(a)
			continue
		if a.mesh == null and f.ground:
			_bolt(a, cam)
		var near := w.tuning.flash_near_m
		var m := float(f.m)
		var here := v * near * near / (near * near + m * m) * (1.0 if f.ground else 0.35)
		if a.mat != null:
			var seen := exp(-m * (0.00006 + float(w.now.rain) * 0.00003))
			(a.mat as ShaderMaterial).set_shader_parameter(&"light", Vector3(w.tuning.flash_cloud_colour.r, w.tuning.flash_cloud_colour.g, w.tuning.flash_cloud_colour.b) * v * w.tuning.bolt_glow * seen)
		total += here
		if here > best:
			best = here
			who = f
	if _warm > 0:
		# (Its shadow pipelines made on the first frames, not at the first flash.)
		_warm -= 1
		light.visible = true
		light.light_energy = 0.0005
		return
	light.visible = best > 0.002
	SightLight.flash_lux = 4000.0 * total if total > 0.05 else 0.0
	if best > 0.002:
		var foot: Vector3 = who.at
		var e := cam.global_position
		# From the part of the channel that lights you most: about as high as it's far, up to the cloud.
		var d := Vector2(foot.x - e.x, foot.z - e.z).length()
		var from := Vector3(foot.x, foot.y + clampf(d * 0.75 + 25.0, 40.0, 1500.0), foot.z) if who.ground else foot + Vector3.UP * 500.0
		DayCycle._aim(light, (from - e).normalized())
		light.light_energy = w.tuning.flash_energy * best
	if total > 0.002:
		# The lit cloud's own light on everything (under the sky: the rooms' ambient is their own).
		var lift := w.tuning.flash_energy * total * 0.16
		var had := env.ambient_light_energy
		var c := w.tuning.flash_colour
		env.ambient_light_energy = had + lift
		env.ambient_light_sky_contribution = had / (had + lift)
		env.ambient_light_color = c
	if total > 0.002 or _mirrored:
		_mirrored = total > 0.002
		var cc := w.tuning.flash_cloud_colour
		RenderingServer.global_shader_parameter_set(&"weather_flash", Vector3(cc.r, cc.g, cc.b)
				* (total * w.tuning.flash_energy * w.tuning.flash_cloud if _mirrored else 0.0))
	if rs != null:
		rs.flash(Vector2((who.at as Vector3).x, (who.at as Vector3).z) if not who.is_empty() else Vector2.ZERO, total * w.tuning.flash_energy * w.tuning.flash_cloud,
				w.tuning.flash_cloud_colour)


## The channel as a mesh: ribbons turned to the eye along its path, never thinner than it can be seen at its distance.
func _bolt(a: Dictionary, cam: Camera3D) -> void:
	var eye := cam.global_position
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paths: Array = a.f.path
	for k in paths.size():
		var pts := _fine(paths[k], eye)
		var thin := 1.0 if k == 0 else 0.5
		var bright := 1.0 if k == 0 else 0.3
		var side := Vector3.ZERO
		var before := []
		for i in pts.size():
			var p := pts[i]
			var way := pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]
			side = way.cross(p - eye).normalized()
			var wide := maxf(0.10, p.distance_to(eye) * 0.0046) * thin * (1.0 - 0.6 * float(i) / pts.size() * (0.0 if k == 0 else 1.0))
			var row := [p - side * wide, p + side * wide]
			if not before.is_empty():
				for c: Array in [[before[0], 0.0], [before[1], 1.0], [row[1], 1.0], [before[0], 0.0], [row[1], 1.0], [row[0], 0.0]]:
					st.set_color(Color(bright, 0, 0))
					st.set_uv(Vector2(c[1], 0.0))
					st.add_vertex(c[0])
			before = row
	a.mesh = _bolt_mesh(st)
	if float(a.f.m) < BOLT_NEAR:
		(a.mesh as MeshInstance3D).sorting_offset = -SORT_BOLT_NEAR
	a.mat = (a.mesh as MeshInstance3D).material_override


## `pts` cut finer where it's near you: no piece longer than a sixtieth of its distance, each kink with its own.
func _fine(pts: PackedVector3Array, eye: Vector3) -> PackedVector3Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash(pts[0])
	for _pass in 6:
		var next := PackedVector3Array()
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			next.append(a)
			var long := a.distance_to(b)
			if long > maxf(((a + b) * 0.5).distance_to(eye) / 60.0, 0.6):
				next.append((a + b) * 0.5 + Vector3(r.randfn(0.0, 1.0), r.randfn(0.0, 0.35), r.randfn(0.0, 1.0)) * long * 0.13)
		next.append(pts[pts.size() - 1])
		if next.size() == pts.size():
			break
		pts = next
	return pts


func _bolt_mesh(st: SurfaceTool) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	m.custom_aabb = AABB(Vector3(-40000, -3000, -40000), Vector3(80000, 9000, 80000))
	m.sorting_use_aabb_center = false
	m.sorting_offset = -SORT_BOLT
	m.layers = Layers.VIS_AIR
	var mat := ShaderMaterial.new()
	mat.shader = load(BOLT)
	m.material_override = mat
	add_child(m)
	return m


# --- Rain ---------------------------------------------------------------------------------------------

func _rainfall(cam: Camera3D) -> void:
	var rain := float(w.now.rain)
	if rain < 0.2:
		_rain.emitting = false
		_sheets.emitting = false
		return
	_rain.emitting = true
	_rain.amount_ratio = clampf(pow(rain / 55.0, 0.6), 0.08, 1.0)
	var blow := -w.peaks() * float(w.now.wind) * 0.55
	var v := blow + Vector3.DOWN * FALL
	_rain_mat.direction = v.normalized()
	_rain_mat.initial_velocity_min = v.length() * 0.9
	_rain_mat.initial_velocity_max = v.length() * 1.1
	_sheets.emitting = true
	_sheets.amount_ratio = _rain.amount_ratio
	_sheets_mat.direction = _rain_mat.direction
	_sheets_mat.initial_velocity_min = v.length()
	_sheets_mat.initial_velocity_max = v.length() * 1.1
	_sheets.global_position = cam.global_position + Vector3.UP * 13.0 - blow * (13.0 / FALL)
	# Born over your head, up the wind, so it's round you as it falls.
	var at := cam.global_position + Vector3.UP * 9.0 - blow * (9.0 / FALL)
	_rain.global_position = at
	# (The height field's taken again only when you've gone a way: each take draws the roofs once.)
	var cell := Vector3(snappedf(cam.global_position.x, 8.0), cam.global_position.y, snappedf(cam.global_position.z, 8.0))
	if Vector2(cell.x - _field.global_position.x, cell.z - _field.global_position.z).length() > 7.0 \
			or absf(cell.y - _field.global_position.y) > 6.0:
		_field.global_position = cell


func _make_rain() -> void:
	_field = GPUParticlesCollisionHeightField3D.new()
	_field.size = Vector3(76.0, 40.0, 76.0)
	_field.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_1024
	_field.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	_field.heightfield_mask = 0xFFFFF & ~(Layers.VIS_AIR | Layers.VIS_HELD | Layers.VIS_BODY | Layers.VIS_WALLS | Layers.VIS_INSIDE)
	add_child(_field)
	_field.global_position = Vector3(0, -9999, 0)
	_rain_mat = ParticleProcessMaterial.new()
	_rain_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_rain_mat.emission_box_extents = Vector3(RAIN_BOX, 1.6, RAIN_BOX)
	_rain_mat.gravity = Vector3.ZERO
	_rain_mat.spread = 2.0
	_rain_mat.scale_min = 0.7
	_rain_mat.scale_max = 1.25
	_rain_mat.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	_rain_mat.sub_emitter_mode = ParticleProcessMaterial.SUB_EMITTER_AT_COLLISION
	_rain_mat.sub_emitter_amount_at_collision = 1
	_splash = GPUParticles3D.new()
	_splash.name = "Splash"
	_splash.emitting = false
	_splash.amount = 1600
	_splash.lifetime = 0.16
	_splash.fixed_fps = 0
	_splash.visibility_aabb = AABB(Vector3(-60, -60, -60), Vector3(120, 120, 120))
	_splash.layers = Layers.VIS_AIR
	_splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := ParticleProcessMaterial.new()
	sm.gravity = Vector3(0, -5.0, 0)
	sm.direction = Vector3.UP
	sm.spread = 40.0
	sm.initial_velocity_min = 0.4
	sm.initial_velocity_max = 1.1
	_splash.process_material = sm
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.05)
	q.material = _streak(0.7)
	(q.material as ShaderMaterial).set_shader_parameter(&"width", 0.035)
	_splash.draw_pass_1 = q
	_splash.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD
	add_child(_splash)
	_rain = GPUParticles3D.new()
	_rain.emitting = false
	_rain.name = "Rain"
	_rain.amount = RAIN_MAX
	_rain.lifetime = 1.9
	_rain.fixed_fps = 0
	_rain.local_coords = false
	_rain.process_material = _rain_mat
	_rain.visibility_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))
	_rain.layers = Layers.VIS_AIR
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	_rain.collision_base_size = 0.02
	var r := QuadMesh.new()
	r.size = Vector2(0.009, 0.32)  # (8.5 m/s for a thirtieth of a second)
	r.material = _streak(0.95)
	_rain.draw_pass_1 = r
	add_child(_rain)
	_rain.sub_emitter = _rain.get_path_to(_splash)
	_sheets_mat = _rain_mat.duplicate()
	_sheets_mat.sub_emitter_mode = ParticleProcessMaterial.SUB_EMITTER_DISABLED
	_sheets_mat.emission_box_extents = Vector3(SHEET_BOX, 2.0, SHEET_BOX)
	_sheets = GPUParticles3D.new()
	_sheets.emitting = false
	_sheets.name = "Sheets"
	_sheets.amount = SHEETS
	_sheets.lifetime = 2.1
	_sheets.fixed_fps = 0
	_sheets.local_coords = false
	_sheets.process_material = _sheets_mat
	_sheets.visibility_aabb = AABB(Vector3(-60, -50, -60), Vector3(120, 100, 120))
	_sheets.layers = Layers.VIS_AIR
	_sheets.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheets.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	_sheets.collision_base_size = 0.5
	var s := QuadMesh.new()
	s.size = Vector2(6.0, 5.0)
	var sheet := _streak(1.0)
	sheet.set_shader_parameter(&"drops", 60.0)
	sheet.set_shader_parameter(&"near_far", Vector2(10.0, 17.0))
	s.material = sheet
	_sheets.draw_pass_1 = s
	add_child(_sheets)


func _streak(seen: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(RAIN)
	m.set_shader_parameter(&"seen", seen)
	return m


# --- The grit -----------------------------------------------------------------------------------------

func _blow(cam: Camera3D) -> void:
	var dust := float(w.now.dust)
	if dust < 0.03:
		_grit.emitting = false
		return
	_grit.emitting = true
	_grit.amount_ratio = clampf(dust, 0.05, 1.0)
	var way := -w.peaks()
	_grit_mat.direction = way
	_grit_mat.initial_velocity_min = float(w.now.wind) * 0.5
	_grit_mat.initial_velocity_max = float(w.now.wind)
	_grit.global_position = cam.global_position - way * 6.0 + Vector3.UP * 0.4


func _make_grit() -> void:
	_grit_mat = ParticleProcessMaterial.new()
	_grit_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_grit_mat.emission_box_extents = Vector3(9.0, 2.2, 9.0)
	_grit_mat.gravity = Vector3(0, -0.6, 0)
	_grit_mat.spread = 7.0
	_grit_mat.turbulence_enabled = true
	_grit_mat.turbulence_noise_strength = 1.6
	_grit_mat.turbulence_noise_scale = 3.0
	_grit_mat.scale_min = 0.5
	_grit_mat.scale_max = 1.6
	_grit = GPUParticles3D.new()
	_grit.emitting = false
	_grit.name = "Grit"
	_grit.amount = GRIT_MAX
	_grit.lifetime = 0.9
	_grit.local_coords = false
	_grit.process_material = _grit_mat
	_grit.visibility_aabb = AABB(Vector3(-30, -10, -30), Vector3(60, 20, 60))
	_grit.layers = Layers.VIS_AIR
	_grit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grit.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	var q := QuadMesh.new()
	q.size = Vector2(0.007, 0.09)
	var m := ShaderMaterial.new()
	m.shader = load(GRIT)
	m.set_shader_parameter(&"colour", w.tuning.dust_colour)
	q.material = m
	_grit.draw_pass_1 = q
	add_child(_grit)
