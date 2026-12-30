extends SceneTree
## The face lab (#2140, Sean 2026-12-21): the private cast's MetaHuman, built by the game's own
## HumanBody and drawn by its own MetaHuman materials under the real look with FSR2, as the game draws
## him, held still, at fixed framings and in fixed light, so a face change is judged close and at a
## distance on the same frame before and after. README.md beside this file; `face_lab.py` runs it and
## makes the contact sheet (one command), on lavapipe or on the GPU.
##
##   xvfb-run -a godot --path . --rendering-driver vulkan --fixed-fps 60 -s res://tools/characters/face_lab/face_lab.gd -- \
##       --out=DIR [--size=1280x720] [--lights=overhead,...] [--framings=eye,...] [--hats=on,off]
##       [--turn=DEG] [--runs="before:;after:mh_eye.cornea_coat=1.0"]
##
## Nothing here re-implements the game: the stage is the valley scene's own environment, sun, moon
## and clock (scenes/valley.tscn, without the valley built), the game's RealLook (FSR2, its dials) and
## LightLooks (its exposure by the sun); the man is a HumanBody cast as the game casts him
## (config/private_cast.json: its `near` level); the lamps are OilLamps with saloon B's lamp numbers
## (config/buildings/saloon_b.json `light.lamps`), hung as RealLook shades a hung lamp; the room's
## bounce is placed by RoomLight's own rule (its tuning, omni_window, the floor's albedo).
##
## --runs: each run NAME:dial=v,dial=v (`;` between runs), the man built afresh for each, every
## shot saved as DIR/NAME/<hat>_<light>_<framing>.png. Dials (put back after each run):
##   mh_eye.<k>, mh_skin.<k>, mh_hair.<k>   HumanBody's MetaHuman eye, skin and hair dials
##   scalp=0                             his scalp left off (before #2127 step 5: a hole under no hat)
##   mh_groom_density.<shape>, mh_groom_soften.<shape>, mh_groom_edge.<shape>   (brows, lashes, beard...)
##   mh=0                                a MetaHuman as before the Studio's materials (--mh=off's)
##   look.<address>                      any LookPreset address (real.exposure, env.ssil_intensity...)
##   face=0, face.<k>                    the light his face gets back (FaceLight, #2127 step 3) off; its numbers
##                                       (config/face_life.tres: face.fill_gain, face.rim_gain...)
##   source.<name>                       a light source's energy x this (bar_lamp, fill, overhead, bounce, sun,
##                                       door; room: the room's fill; catch: the catchlight)
##   sss.quality, sss.scale, sss.depth_scale  Godot's screen-space subsurface pass (project settings)
## Without --runs: one run, `now`. Two runs with no dials are the lab's own check (the same frame twice).
## His pose is held: stood, eyes open, his mind and idle stopped (his processing off), the lamps' flicker
## held at its mean, the clock and the clouds held, and every shot taken after the same number of frames at the same
## step of FSR2's jitter, so a run's shot is the same frame as the last run's.
## Untyped where it touches game classes: -s scripts compile before the autoloads exist.

## A framing -> [distance from his eyes (m), fov (degrees; 0: the player's, Settings.fov), the camera's
## height: "eyes" level with his eyes, "player" at the player's standing eye height (PlayerTuning)],
## aimed at his eyes' middle ("eye": at his right eye).
const FRAMINGS := {
	"eye": [0.5, 12.0, "eyes"],
	"face": [0.85, 30.0, "eyes"],
	"talk": [1.2, 0.0, "player"],     # the player at conversation distance (art_lab's 1.2 m) at the game's fov
	"3m": [3.0, 0.0, "player"],
	"6m": [6.0, 0.0, "player"],
}
## A light -> [the hour (DayCycle), the stage ("room": the bar room at night; "street": open ground), the
## sources lit]. Every source is a real one: an OilLamp, its bounce, the sun and sky.
const LIGHTS := {
	"overhead": [21.5, "room", ["overhead"]],                 # saloon B's hung lamp over the bar: the brim's shadow
	"bar_lamp": [21.5, "room", ["overhead", "bar_lamp"]],      # and a low lamp standing on the bar (#2138)
	"talk_fill": [21.5, "room", ["overhead", "fill"]],         # and a reflector lamp on the wall behind you (#2138's fill)
	"bounce": [21.5, "room", ["overhead", "bounce"]],          # and what the floor and bar give back (RoomLight's rule)
	# (#2127 step 3) a bar's lamp to his right and a reflector lamp on the wall behind him: what a rim comes from.
	"back_lamp": [21.5, "room", ["bar_lamp", "back"]],
	"noon": [12.0, "street", ["sun"]],
	"afternoon": [15.5, "street", ["sun"]],
	# (#2127, Sean) late-day light through a doorway 45 degrees to his left, level with his face (under his
	# brim); the room's fill from what it lets in; the lamps out.
	"door": [18.0, "room", ["door"]],
}
## (#2127) The doorway in the room's left wall (x = -4), 45 degrees off his front (its middle at z = -4), and
## the late-day light through it: a beam from the opening at his eye height, aimed at his face, the colour
## of low sun, its shadow soft; the bright street beyond the opening.
const DOOR := {"z": -4.0, "w": 1.1, "h": 2.2, "colour": Color(1.0, 0.8, 0.58), "energy": 6.0, "angle": 16.0}
## (#2127) The room's fill as the game's buildings give theirs (FalseFrontBuilding's interior probe, its
## ambient instead of the sky's): saloon B's fill colour (`light.fill`), its night fill from its lamps
## (RoomLight, ~0.07) and its day fill (`light.day_fill`).
const ROOM_FILL := {"colour": Color(0.62, 0.6, 0.57), "night": 0.07, "day": 0.32}
## (#2127) A catchlight: a light only his eyes see (Layers.VIS_EYES), at the light's low source (the door,
## the bar's lamp, the reflector), so his eyes catch it as the source would show in them; never his skin.
const CATCH := {"door": "door", "bar_lamp": "bar_lamp", "talk_fill": "fill", "back_lamp": "bar_lamp"}
## Its strength there, as the game's own catchlight (EyeCatch) would find it: x its tuning's gain.
const CATCH_STRENGTH := 1.4
## Where each lamp is, from his feet (he faces -Z; +X his right), and which of saloon B's kit it is.
## The hung lamp a metre over his head and a little in front (his brim shades his eyes from it); the bar's
## lamp on the bar's top in front of him and a little under a metre to his right, low; the reflector lamp on the wall 2.5 m
## behind you at saloon B's reflector height (1.7 m), a little to your right.
const LAMPS := {
	"overhead": {"at": Vector3(0.15, 2.75, -0.45), "hanging": true, "energy": 1.0},
	"bar_lamp": {"at": Vector3(0.9, 1.32, -0.6), "hanging": false, "energy": 1.0},
	"fill": {"at": Vector3(-0.4, 1.7, -3.7), "hanging": false, "energy": 1.2},   # saloon B's reflector lamp: 1.2, reach 7
	"back": {"at": Vector3(-1.3, 1.8, 1.3), "hanging": false, "energy": 1.2},   # the same, on the wall behind the bar
}
## The sun turned this far round from his front (degrees, + to his right): his face lit, not flat.
const SUN_OFF := {"noon": 20.0, "afternoon": 35.0}
## The bar: in front of him (its top 1.1 m, its front 0.9 m off), the room round him.
const BAR_TOP := 1.1
const ROOM := AABB(Vector3(-4.0, 0.0, -7.5), Vector3(8.0, 3.2, 9.0))
## Frames before a shot: the clock's look settled after a new light, FSR2's history after a framing;
## then on to the next frame at JITTER_PHASE's step (the same jitter in every shot).
const SETTLE_LIGHT := 90
const SETTLE_SHOT := 32
const JITTER_PHASE := 16

var out := "build/face_lab"
var size := Vector2i(1280, 720)
## (#2127, Sean: judge faces by a motivated key that gets under the brim and the room's fill) The door
## first; then the game's own lamps that reach under a brim (the bar's low lamp, the hung lamp with its
## bounce) and the street. `overhead` and `talk_fill` stay to be asked for: the hung lamp alone over a
## hat lights only what faces up past the brim (his nose tip, his cheekbones' tops), as it would.
var lights: Array = ["door", "bar_lamp", "bounce", "back_lamp", "noon", "afternoon"]
var framings: Array = ["eye", "face", "talk", "3m", "6m"]
var hats: Array = ["on", "off"]
var turn := 0.0
var runs: Array = []   # [[name, {dial: value}]]
## --no-glow: the environment's glow off (lavapipe only: there a MetaHuman material gives a non-finite
## light the glow spreads over his face; the GPU form keeps the game's glow). Said in index.json.
var no_glow := false
## --settle=0.25: that share of the settling frames (lavapipe, iterating only: a judged run keeps them all).
var settle := 1.0

var HB: GDScript
var _vp: SubViewport
var _world: Node3D
var _cam: Camera3D
var _clock: Node
var _room: Node3D
var _street: Node3D
var _sources := {}     # name -> Light3D (or an OilLamp's light)
var _lamps := {}       # name -> OilLamp
var _source_energy := {}
var _man: Node3D
var _index := []
## His face's numbers, held: a resource nothing holds is read afresh each time, a dial's change lost.
var _tn: Resource
var _face_light: RefCounted   # the game's FaceLight, stepped by the lab (his own mind is held still)
var _no_scalp := false  # `scalp=0`: his scalp left off this run
var _shapes := {}       # face shape -> weight, held on him this run (`shape.<name>`)


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--size="):
			var p := a.substr(7).split("x")
			size = Vector2i(int(p[0]), int(p[1]))
		elif a.begins_with("--lights="):
			lights = Array(a.substr(9).split(",", false))
		elif a.begins_with("--framings="):
			framings = Array(a.substr(11).split(",", false))
		elif a.begins_with("--hats="):
			hats = Array(a.substr(7).split(",", false))
		elif a == "--no-glow":
			no_glow = true
		elif a.begins_with("--settle="):
			settle = clampf(float(a.substr(9)), 0.05, 1.0)
		elif a.begins_with("--turn="):
			turn = float(a.substr(7))
		elif a.begins_with("--runs="):
			for part in a.substr(7).split(";", false):
				var parts := part.split(":", true, 1)
				var dials := {}
				for d in (parts[1] if parts.size() > 1 else "").split(",", false):
					var kv := d.split("=")
					if kv.size() == 2:
						dials[kv[0].strip_edges()] = float(kv[1])
				runs.append([parts[0].strip_edges(), dials])
	if runs.is_empty():
		runs = [["now", {}]]
	for l: String in lights:
		if not LIGHTS.has(l):
			push_error("face_lab: no light %s (%s)" % [l, ", ".join(LIGHTS.keys())])
			quit(1)
			return
	for f: String in framings:
		if not FRAMINGS.has(f):
			push_error("face_lab: no framing %s (%s)" % [f, ", ".join(FRAMINGS.keys())])
			quit(1)
			return
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	HB = load("res://src/bodies/human_body.gd")
	_tn = load("res://config/face_life.tres")
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.real_look = true
	var people = load("res://src/bodies/people_bodies.gd")
	var cast: Dictionary = people._cast_data()
	var build := "private/%s_%s" % [cast.get("build", ""), cast.get("near", "lod1")]
	if not people.has_model(StringName(build)):
		push_error("face_lab: the cast's man (%s) isn't laid in: tools/characters/fetch_private.sh --cast" % build)
		quit(1)
		return
	_stage()
	await process_frame
	var ids := {"on": _person_with_hat(people, true), "off": _person_with_hat(people, false)}
	print("face_lab: %s; hat on as %s, off as %s; %d runs x %d hats x %d lights x %d framings at %s" % [build,
			ids.on, ids.off, runs.size(), hats.size(), lights.size(), framings.size(), size])
	for r: Array in runs:
		var before := _set_dials(r[1])
		DirAccess.make_dir_recursive_absolute("%s/%s" % [out, r[0]])
		for hat: String in hats:
			await _build_man(StringName(ids[hat]))
			for l: String in lights:
				await _light(l, r[1])
				for f: String in framings:
					await _shoot(l, f)
					var path := "%s/%s/%s_%s_%s.png" % [out, r[0], hat, l, f]
					_vp.get_texture().get_image().save_png(path)
					_index.append({"run": r[0], "hat": hat, "light": l, "framing": f, "file": path.get_file(), "state": _state()})
					print("face_lab: wrote %s (%s)" % [path, _index[-1].state])
		_put_back(before)
	var meta := {"build": build, "size": [size.x, size.y], "runs": runs.map(func(r: Array) -> Dictionary: return {"name": r[0], "dials": r[1]}),
			"hats": hats, "lights": lights, "framings": framings, "turn": turn, "settle": settle, "shots": _index,
			"fsr": int(_vp.scaling_3d_mode) == Viewport.SCALING_3D_MODE_FSR2, "no_glow": no_glow,
			"renderer": RenderingServer.get_video_adapter_name()}
	FileAccess.open(out + "/index.json", FileAccess.WRITE).store_string(JSON.stringify(meta, " "))
	print("face_lab: done (%d shots; FSR2 %s)" % [_index.size(), meta.fsr])
	quit()


# --- the stage -------------------------------------------------------------------------------------

## As main.gd lays the game out: a holder with its GameViewport (the world in it) and, beside it,
## LightLooks and RealLook (which finds the viewport as its sibling and puts FSR2 on it).
func _stage() -> void:
	var holder := Node.new()
	holder.name = "FaceLab"
	root.add_child(holder)
	_vp = SubViewport.new()
	_vp.name = "GameViewport"
	_vp.size = size
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	holder.add_child(_vp)
	# The valley's own environment, sun, moon and clock, without the valley built (its script off) or
	# its player, guns and traces.
	_world = (load("res://scenes/valley.tscn") as PackedScene).instantiate()
	_world.set_script(null)
	for n: String in ["Player", "Ballistics", "ImpactEffects", "BulletTraces"]:
		var c := _world.get_node_or_null(NodePath(n))
		if c:
			_world.remove_child(c)
			c.free()
	_vp.add_child(_world)
	_clock = _world.get_node(^"DayCycle")
	_cam = Camera3D.new()
	_cam.name = "FaceLabCamera"
	_cam.far = 900.0
	_world.add_child(_cam)
	_cam.current = true
	var looks: Node = load("res://src/render/light_looks.gd").new()
	looks.name = "LightLooks"
	holder.add_child(looks)
	var real: Node = load("res://src/render/real_look.gd").new()
	real.name = "RealLook"
	# (The room has a roof now, so the game would open the eye and shade its lights as in a building: held at
	# what Sean judged the keys at, #2156.)
	real.dials.exposure_indoor = 0.0
	real.dials.ssao_light_indoor = 0.0
	holder.add_child(real)
	_room = _make_room()
	_world.add_child(_room)
	_street = _make_street()
	_world.add_child(_street)
	_solid(_room, _room)
	_solid(_street, _street)
	_sources["sun"] = _world.get_node(^"Sun")


## The bar room: plank floor, walls and ceiling (one box seen from inside), a bar in front of him,
## the three lamps (saloon B's numbers) and the hung lamp's bounce.
func _make_room() -> Node3D:
	var room := Node3D.new()
	room.name = "Room"
	var wood := StandardMaterial3D.new()
	wood.albedo_texture = load("res://assets/textures/floor.png")
	wood.uv1_triplanar = true
	wood.uv1_scale = Vector3(0.5, 0.5, 0.5)
	wood.roughness = 0.85
	var boards := MeshInstance3D.new()
	boards.name = "Floor"
	var pm := PlaneMesh.new()
	pm.size = Vector2(ROOM.size.x, ROOM.size.z)
	boards.mesh = pm
	boards.material_override = wood
	boards.position = Vector3(ROOM.get_center().x, 0.002, ROOM.get_center().z)
	room.add_child(boards)
	# Walls and ceiling: plain dark boards, so nothing behind his head draws the eye; solid slabs, so the
	# sun and sky reach in only by the doorway (#2127: the room had been one box seen from inside).
	var walls := StandardMaterial3D.new()
	walls.albedo_color = Color(0.2, 0.14, 0.1)
	walls.roughness = 0.9
	var lo := ROOM.position
	var hi := ROOM.end
	var t := 0.1
	var dz0: float = DOOR.z - DOOR.w * 0.5
	var dz1: float = DOOR.z + DOOR.w * 0.5
	for slab: AABB in [
			AABB(Vector3(lo.x, hi.y, lo.z - t), Vector3(hi.x - lo.x, t, hi.z - lo.z + 2 * t)),  # ceiling
			AABB(Vector3(lo.x - t, 0, lo.z - t), Vector3(hi.x - lo.x + 2 * t, hi.y, t)),  # the far wall
			AABB(Vector3(lo.x - t, 0, hi.z), Vector3(hi.x - lo.x + 2 * t, hi.y, t)),  # the wall behind you
			AABB(Vector3(hi.x, 0, lo.z), Vector3(t, hi.y, hi.z - lo.z)),  # his right
			AABB(Vector3(lo.x - t, 0, lo.z), Vector3(t, hi.y, dz0 - lo.z)),  # his left, beyond the door
			AABB(Vector3(lo.x - t, 0, dz1), Vector3(t, hi.y, hi.z - dz1)),  # his left, this side of it
			AABB(Vector3(lo.x - t, DOOR.h, dz0), Vector3(t, hi.y - DOOR.h, DOOR.w))]:  # over the door
		var w := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = slab.size
		w.mesh = bm
		w.material_override = walls
		w.position = slab.get_center()
		room.add_child(w)
	# The street beyond the doorway, bright in the late sun: what the light through it comes from.
	var outside := MeshInstance3D.new()
	outside.name = "Outside"
	var om := PlaneMesh.new()
	om.size = Vector2(6.0, 6.0)
	outside.mesh = om
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = Color(0.95, 0.78, 0.55)
	outside.material_override = lit
	outside.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	outside.transform = Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(lo.x - 2.5, 1.5, DOOR.z))
	room.add_child(outside)
	_outside = outside
	# The late light through the doorway: from the opening at his eye height, at his face.
	var key := SpotLight3D.new()
	key.name = "Door"
	key.light_color = DOOR.colour
	key.light_energy = DOOR.energy
	key.spot_angle = DOOR.angle
	key.spot_range = 10.0
	key.spot_attenuation = 1.0
	key.shadow_enabled = true
	key.light_size = 0.25
	key.position = Vector3(lo.x - 0.05, 1.62, DOOR.z)
	room.add_child(key)
	_sources["door"] = key
	_source_energy["door"] = DOOR.energy
	# The room's fill: an interior probe as a building's, in DayCycle's group (it sets the energy by the hour).
	var probe := ReflectionProbe.new()
	probe.name = "InteriorAmbient"
	probe.size = ROOM.size
	probe.position = ROOM.get_center()
	probe.interior = true
	probe.box_projection = true
	probe.intensity = 0.4
	probe.blend_distance = 0.3
	probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	probe.ambient_color = ROOM_FILL.colour
	probe.ambient_color_energy = ROOM_FILL.night
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.set_meta(&"night_ambient", ROOM_FILL.night)
	probe.set_meta(&"day_ambient", ROOM_FILL.day)
	probe.add_to_group(&"interior_ambient")
	room.add_child(probe)
	_probe = probe
	# The catchlight: only his eyes see it (moved to each light's low source in _light).
	var c: OmniLight3D = load("res://src/bodies/eye_catch.gd").make()
	c.visible = false
	_world.add_child(c)   # (the street has one too)
	_catch = c
	var bar := MeshInstance3D.new()
	var barm := BoxMesh.new()
	barm.size = Vector3(3.0, BAR_TOP, 0.6)
	bar.mesh = barm
	var dark := wood.duplicate() as StandardMaterial3D
	dark.albedo_color = Color(0.55, 0.42, 0.32)
	dark.roughness = 0.5
	bar.material_override = dark
	bar.position = Vector3(0.0, BAR_TOP * 0.5, -0.6)
	room.add_child(bar)
	# Saloon B's lamps: every lamp in the building falls off as its spec says (`falloff`), reaching
	# `reach` of its range at `energy` times its own (#1768).
	var spec_lamps: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://config/buildings/saloon_b.json")) as Dictionary) \
			.get("light", {}).get("lamps", {})
	for name: String in LAMPS:
		var d: Dictionary = LAMPS[name]
		var lamp = load("res://src/world/oil_lamp.gd").new()
		lamp.name = "Lamp_" + name
		lamp.hanging = d.hanging
		lamp.lit_from_hour = 0
		lamp.lit_until_hour = 24
		lamp.energy = 1.4 * float(d.energy) * float(spec_lamps.get("energy", 1.0))
		lamp.light_range = 7.0 * float(spec_lamps.get("reach", 1.0))
		lamp.attenuation = float(spec_lamps.get("falloff", lamp.attenuation))
		lamp.casts_shadows = true
		lamp.shadow_reach = 0.0
		if d.hanging:
			lamp.set_meta(&"lamp_group", &"hung")
		lamp.position = d.at
		room.add_child(lamp)
		_lamps[name] = lamp
	return room


## (#2127 step 3) What's drawn of a stage is solid too (Layers.WORLD), as the game's is: FaceLight and
## SightLight look along lines to find what lights him and what's before him.
func _solid(stage: Node3D, of: Node3D) -> void:
	for mi: MeshInstance3D in of.find_children("*", "MeshInstance3D", false, false):
		if mi.name == "Outside":
			continue
		var b := StaticBody3D.new()
		b.collision_layer = 1
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		var a := mi.mesh.get_aabb()
		box.size = a.size.max(Vector3(0.02, 0.02, 0.02))
		cs.shape = box
		cs.position = a.get_center() - Vector3(0, 0.01 if a.size.y < 0.02 else 0.0, 0)
		b.add_child(cs)
		b.position = mi.position
		stage.add_child(b)
		_solids.append([b, stage])
		# (RoomLight reads what a surface gives back off the mesh under its body.)
		mi.reparent(b)


## A stage's solids are in the world only while it's the one shown (the street's ground is the room's floor).
func _solids_for(stage: Node3D) -> void:
	for p: Array in _solids:
		var b: StaticBody3D = p[0]
		if p[1] == stage and b.get_parent() == null:
			stage.add_child(b)
		elif p[1] != stage and b.get_parent():
			b.get_parent().remove_child(b)


var _solids := []


## Open ground for the sun: a plain earth floor, nothing round him (the sun and sky alone).
func _make_street() -> Node3D:
	var street := Node3D.new()
	street.name = "Street"
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	g.mesh = pm
	var earth := StandardMaterial3D.new()
	earth.albedo_color = Color(0.5, 0.42, 0.33)
	earth.roughness = 0.95
	g.material_override = earth
	street.add_child(g)
	return street


var _outside: MeshInstance3D
var _probe: ReflectionProbe
var _catch: OmniLight3D


## The hung lamp's bounce as RoomLight casts one (its _bounce and _merge): a shadowless spot just off
## the floor under the lamp, facing up into the room, its colour the lamp's tinted by the boards, its
## energy the tuning's gain x a ray's share x the lamp's window at that distance x the boards' lightness.
func _make_bounce() -> void:
	if _sources.has("bounce"):
		return
	var lamp = _lamps.overhead
	var RL: Variant = load("res://src/render/room_light.gd")
	var tn = RL.tune()
	var at := Vector3(lamp.position.x, 0.0, lamp.position.z)
	var d: float = lamp.position.y
	var albedo: Variant = RL.material_albedo((_room.find_child("Floor", true, false) as MeshInstance3D).material_override, true)
	var a: Color = albedo if albedo is Color else Color(0.4, 0.3, 0.22)
	var lightness := a.linear_to_srgb().get_luminance()
	var hue := a / maxf(maxf(a.r, a.g), maxf(a.b, 0.001))
	var s := SpotLight3D.new()
	s.name = "Bounce"
	s.shadow_enabled = false
	s.light_specular = 0.0
	s.global_transform = Transform3D(Basis.looking_at(Vector3.UP, Vector3.FORWARD), at + Vector3.UP * tn.bounce_offset)
	s.light_color = Color.WHITE.lerp(Color(hue.r, hue.g, hue.b), tn.tint) * lamp.colour
	s.spot_angle = tn.bounce_spread
	s.spot_range = maxf(tn.bounce_reach_min, tn.bounce_reach * lamp.light_range)
	s.spot_attenuation = tn.bounce_attenuation
	s.spot_angle_attenuation = tn.bounce_angle_attenuation
	s.light_energy = tn.bounce_gain * RL.PATCH_SHARE * RL.omni_window(d, lamp.light_range) * lightness * lamp.energy
	_room.add_child(s)
	_sources["bounce"] = s
	_source_energy["bounce"] = s.light_energy
	print("face_lab: bounce off the floor %.3f (albedo %s, lightness %.2f)" % [s.light_energy, a, lightness])


## A light: its stage shown (the other hidden), its hour on the held clock, only its sources lit (each
## lamp held at its flicker's mean), the man turned to the sun if it's the sun's, then settled.
func _light(l: String, dials: Dictionary) -> void:
	var spec: Array = LIGHTS[l]
	var room: bool = spec[1] == "room"
	_room.visible = room
	_street.visible = not room
	_solids_for(_room if room else _street)
	if room:
		_make_bounce()
	_clock.set_held(true)
	_clock.set_time(float(spec[0]))
	for name: String in _lamps:
		var lamp = _lamps[name]
		var on: bool = room and name in spec[2]
		lamp.visible = on
		lamp.set_lit(on)
	if _sources.has("bounce"):
		_sources.bounce.visible = room and "bounce" in spec[2]
	var door_on: bool = room and "door" in spec[2]
	_sources.door.visible = door_on
	_sources.door.light_energy = float(_source_energy.door) * float(dials.get("source.door", 1.0))
	_sources.door.look_at(_eyes_mid(), Vector3.UP)
	# The room's fill by the hour (DayCycle sets the probe from these, as a building's), x source.room.
	var fill := float(dials.get("source.room", 1.0))
	_probe.set_meta(&"night_ambient", ROOM_FILL.night * fill)
	_probe.set_meta(&"day_ambient", ROOM_FILL.day * fill)
	# The catchlight at this light's low source, if it has one.
	var src: String = CATCH.get(l, "")
	# His front to the sun (SUN_OFF from it), else to the bar's front.
	var front := Vector3.FORWARD
	if not room:
		var sun: DirectionalLight3D = _sources.sun
		var to_sun := sun.global_basis.z
		to_sun.y = 0.0
		front = to_sun.normalized().rotated(Vector3.UP, deg_to_rad(float(SUN_OFF.get(l, 0.0))))
	_man.call(&"face", _man.global_position + front.rotated(Vector3.UP, deg_to_rad(-turn)) * 5.0)
	_man.call(&"_apply_pose", 0.0, true)
	for i in 6:
		await process_frame
	# The lamps' flicker held at its mean: their own processing off, their energy written every frame as
	# OilLamp's flicker writes it (so RealLook multiplies a hung lamp's by its night's `hung_energy` as in
	# the game), times a dial's source gain.
	_gains = {}
	for name: String in _lamps:
		var lamp = _lamps[name]
		lamp.process_mode = Node.PROCESS_MODE_DISABLED
		_gains[name] = float(dials.get("source." + name, 1.0))
		# (#2127) The lamps' shadow bias, to find what shades him (their shadow on or off is RealLook's,
		# by distance, every frame): lamp.bias, lamp.normal_bias.
		var ol: OmniLight3D = lamp.get(&"_light")
		if ol:
			if dials.has("lamp.bias"):
				ol.shadow_bias = float(dials["lamp.bias"])
			if dials.has("lamp.normal_bias"):
				ol.shadow_normal_bias = float(dials["lamp.normal_bias"])
	if not process_frame.is_connected(_hold_lamps):
		process_frame.connect(_hold_lamps)
	if _sources.has("bounce"):
		_sources.bounce.light_energy = float(_source_energy.bounce) * float(dials.get("source.bounce", 1.0))
	if no_glow:
		load("res://src/debug/look_preset.gd").set_value(self, "env.glow_enabled", false)
	for i in ceili(SETTLE_LIGHT * settle):
		await process_frame
	if dials.has("source.sun"):
		_sources.sun.light_energy *= float(dials["source.sun"])
	if not room:
		src = "sky"
	_catch.visible = false
	if src != "":
		# (The street's as EyeCatch gives the open sky: low ahead of him, a little to one side.)
		var tn: Resource = _tn
		var EC: GDScript = load("res://src/bodies/eye_catch.gd")
		var eyes := _eyes_mid()
		var ahead := front.rotated(Vector3.UP, deg_to_rad(-turn))
		var at: Vector3 = eyes + ahead.rotated(Vector3.UP, deg_to_rad(25.0)) * 10.0 + Vector3.UP * 3.0
		var colour: Color = tn.catch_sky_colour
		var strength: float = tn.catch_sky if src == "sky" else CATCH_STRENGTH
		if src == "door":
			at = _sources.door.global_position
			colour = DOOR.colour
		elif src != "sky":
			at = _lamps[src].light_position()
			colour = _lamps[src].colour
		EC.place(_catch, eyes, at, ahead, colour, strength * float(dials.get("source.catch", 1.0)), tn)


var _gains := {}


## Each lit lamp's energy at its flicker's mean, before RealLook's _process reads it (process_frame
## comes before every node's _process); and the clouds held where they start (RealSky's wind offset,
## which it moves each frame), as the clock is held.
func _hold_lamps() -> void:
	var sky := root.find_child("RealSky", true, false)
	if sky:
		sky.set(&"_wind", Vector2.ZERO)
	for name: String in _lamps:
		var lamp = _lamps[name]
		if lamp._light and lamp.lit:
			lamp._light.light_energy = lamp.energy * float(_gains.get(name, 1.0))


## The camera at a framing, then FSR2's history let settle, then on to the same step of its jitter.
func _shoot(l: String, f: String) -> void:
	var fr: Array = FRAMINGS[f]
	var eyes := _eyes()
	var aim: Vector3 = eyes[2] if f == "eye" else (eyes[0] + eyes[1]) * 0.5
	var fwd := -(_man.global_basis.z)
	fwd.y = 0.0
	fwd = fwd.normalized()
	var height: float = aim.y if fr[2] == "eyes" else _player_eye()
	var at := aim + fwd * float(fr[0])
	at.y = height
	_cam.global_position = at
	_cam.look_at(aim, Vector3.UP)
	await physics_frame   # (its lines are asked in a physics frame, as the game's are)
	_face(fwd)
	_cam.fov = float(fr[1]) if float(fr[1]) > 0.0 else float(root.get_node(^"Settings").fov)
	for i in ceili(SETTLE_SHOT * settle):
		await process_frame
	while Engine.get_frames_drawn() % JITTER_PHASE != 0:
		await process_frame
	await RenderingServer.frame_post_draw


## (#2127 step 3) The light his face gets back, found by the game's own FaceLight for where the camera is now.
func _face(front: Vector3) -> void:
	if _face_light == null:
		_face_light = load("res://src/bodies/face_light.gd").new()
		_face_light.tuning = _tn
	load("res://src/people/sight_light.gd")._cache.clear()
	_face_light.rest()
	_face_light.more.assign([_sources.door] if (_sources.door as Light3D).is_visible_in_tree() else [])   # (its doorway, as a window)
	_face_light.step(_man, _eyes_mid(), front, _cam.global_position, 100.0)


# --- the man ---------------------------------------------------------------------------------------

## A person id the cast gives a look with his hat on (its `hat` drawn) or off ([0, 0, 0, 0]): the first
## of face_lab_0, face_lab_1... (the same each run: a look is picked by the id's hash).
func _person_with_hat(people: Variant, hat: bool) -> String:
	for i in 500:
		var id := "face_lab_%d" % i
		var who: Dictionary = people.cast_of(StringName(id), &"outlaw")
		if who.is_empty():
			continue
		var h: Array = who.get("hat", [1, 1, 1])
		var has_hat: bool = h.size() < 4 or float(h[3]) > 0.0
		if has_hat == hat:
			return id
	return "face_lab_0"


## The man afresh (the dials are read as his materials are made): cast as the game casts him, stood,
## then still: his processing off (no mind, idle, sway, blink), the same pose every run.
func _build_man(id: StringName) -> void:
	if _man and is_instance_valid(_man):
		_man.queue_free()
		await process_frame
	_face_light = null   # (its lights are his: they went with him)
	_man = HB.new()
	_man.body_model = &"outlaw"
	_man.person_id = id
	_man.rng_seed = 7
	_man.face_life = false
	_man.has_gun = false
	_world.add_child(_man)
	_man.global_position = Vector3.ZERO
	_man.call(&"set_pose", &"stand")
	_man.call(&"face", Vector3(0, 0, -5))
	_man.call(&"_apply_pose", 0.0, true)
	for i in 8:
		await physics_frame
	_man.call(&"_apply_pose", 0.0, true)
	_man.process_mode = Node.PROCESS_MODE_DISABLED
	for m: MeshInstance3D in _man.find_children("*", "MeshInstance3D", true, false):
		for shape: String in _shapes:
			var at := m.find_blend_shape_by_name(StringName(shape)) if m.mesh else -1
			if at >= 0:
				m.set_blend_shape_value(at, _shapes[shape])
	if _no_scalp:
		for key: String in _man.skin_meshes:
			if key.begins_with("scalp/"):
				(_man.skin_meshes[key] as MeshInstance3D).visible = false
	print("face_lab: %s as %s (%s)" % [id, _man.get(&"body_model"), ", ".join((_man.get(&"skin_meshes") as Dictionary).keys())])


## His eyes now: [left, right, the one the eye framing looks at (his right)]: his model's report's eyes
## (`eyes`: body space at rest) carried by his head bone from its rest to its pose now.
## (#2127) The point between his eyes (the door's light aims at it).
func _eyes_mid() -> Vector3:
	if _man == null:
		return Vector3(0, 1.62, 0)
	var e := _eyes()
	return (e[0] + e[1]) * 0.5


func _eyes() -> Array:
	var rep: Dictionary = load("res://src/bodies/people_bodies.gd").report(_man.get(&"body_model"))
	var sk := _man.get(&"skeleton") as Skeleton3D
	var h := sk.find_bone("head")
	var carry := sk.get_bone_global_pose(h) * sk.get_bone_global_rest(h).affine_inverse()
	var e: Dictionary = rep.get("eyes", {"left": [-0.032, 1.655, -0.083], "right": [0.032, 1.655, -0.083]})
	var l := sk.global_transform * carry * Vector3(e.left[0], e.left[1], e.left[2])
	var r := sk.global_transform * carry * Vector3(e.right[0], e.right[1], e.right[2])
	return [l, r, r]


## The light as drawn now (in index.json with each shot): what a run's difference is made of.
func _state() -> String:
	var we := _world.get_node(^"WorldEnvironment") as WorldEnvironment
	var env := we.environment
	var cam_attr := we.camera_attributes as CameraAttributesPractical
	var parts := ["exposure x%.3f tonemap %.3f" % [cam_attr.exposure_multiplier if cam_attr else 1.0, env.tonemap_exposure],
			"ambient %.3f" % env.ambient_light_energy, "sun %.3f" % (_sources.sun as Light3D).light_energy]
	for name: String in _lamps:
		var lamp = _lamps[name]
		if lamp._light and lamp._light.is_visible_in_tree():
			parts.append("%s %.3f" % [name, lamp._light.light_energy])
	if _sources.has("bounce") and (_sources.bounce as Light3D).is_visible_in_tree():
		parts.append("bounce %.3f" % (_sources.bounce as Light3D).light_energy)
	if (_sources.door as Light3D).is_visible_in_tree():
		parts.append("door %.3f" % (_sources.door as Light3D).light_energy)
	if _room.visible:
		parts.append("room fill %.3f" % _probe.ambient_color_energy)
	for l: Variant in [_face_light.fill, _face_light.rim] if _face_light else []:
		if l and is_instance_valid(l) and l.is_visible_in_tree():
			parts.append("%s %.3f of %s from %s" % [l.name, l.light_energy, l.light_color.to_html(false),
					((l.global_position - _eyes_mid()) as Vector3).snapped(Vector3.ONE * 0.01)])
	if _catch.is_visible_in_tree():
		parts.append("catchlight %.3f (eyes only)" % _catch.light_energy)
	return ", ".join(parts)


func _player_eye() -> float:
	var t: Resource = load("res://config/player_tuning.tres")
	return float(t.get(&"stand_eye_height")) if t else 1.64


# --- dials -----------------------------------------------------------------------------------------

## A run's dials set (HumanBody's static dials, LookPreset addresses); what each was, to put back.
func _set_dials(dials: Dictionary) -> Dictionary:
	var before := {}
	for k: String in dials:
		var v: float = dials[k]
		if k == "mh":
			before[k] = HB.mh_studio_materials
			HB.mh_studio_materials = v > 0.0
		elif k == "scalp":
			before[k] = 1.0
			_no_scalp = v <= 0.0
		elif k.begins_with("look."):
			var lp: Variant = load("res://src/debug/look_preset.gd")
			before[k] = lp.get_value(self, k.substr(5))
			if not lp.set_value(self, k.substr(5), v):
				push_error("face_lab: no look address " + k.substr(5))
		elif k.begins_with("source.") or k.begins_with("lamp."):
			continue
		elif k.begins_with("shape."):
			before[k] = 0.0
			_shapes[k.substr(6)] = v   # laid on him as he's built (_build_man)
		elif k == "face" or k.begins_with("face."):
			var FL: GDScript = load("res://src/bodies/face_light.gd")
			if k == "face":
				before[k] = 1.0 if FL.enabled else 0.0
				FL.enabled = v > 0.0
			else:
				var tn := _tn
				before[k] = tn.get(k.substr(5))
				if before[k] == null:
					push_error("face_lab: no face light number " + k)
				else:
					tn.set(k.substr(5), v)
		elif k.begins_with("sss."):
			# Godot's own screen-space subsurface pass (#2127): its quality (0-3) and scale, the
			# project's settings, set on the RenderingServer for this run.
			before[k] = _sss_setting(k)
			_set_sss(k, v)
		else:
			var p := k.split(".", true, 1)
			var dict: Variant = HB.get(p[0]) if p.size() == 2 else null
			if not dict is Dictionary or not p[0].begins_with("mh_"):
				push_error("face_lab: no dial " + k)
				continue
			var key: Variant = StringName(p[1]) if p[0] in ["mh_eye", "mh_skin", "mh_hair"] else p[1]
			before[k] = (dict as Dictionary).get(key)
			(dict as Dictionary)[key] = v
	return before


func _put_back(before: Dictionary) -> void:
	for k: String in before:
		if k == "mh":
			HB.mh_studio_materials = before[k]
		elif k == "scalp":
			_no_scalp = false
		elif k.begins_with("shape."):
			_shapes.erase(k.substr(6))
		elif k == "face":
			load("res://src/bodies/face_light.gd").enabled = before[k] > 0.0
		elif k.begins_with("face."):
			if before[k] != null:
				_tn.set(k.substr(5), before[k])
		elif k.begins_with("look."):
			load("res://src/debug/look_preset.gd").set_value(self, k.substr(5), before[k])
		elif k.begins_with("sss."):
			_set_sss(k, before[k])
		else:
			var p := k.split(".", true, 1)
			var dict: Dictionary = HB.get(p[0])
			var key: Variant = StringName(p[1]) if p[0] in ["mh_eye", "mh_skin", "mh_hair"] else p[1]
			if before[k] == null:
				dict.erase(key)
			else:
				dict[key] = before[k]


const SSS_SETTINGS := {"sss.quality": "rendering/environment/subsurface_scattering/subsurface_scattering_quality",
		"sss.scale": "rendering/environment/subsurface_scattering/subsurface_scattering_scale",
		"sss.depth_scale": "rendering/environment/subsurface_scattering/subsurface_scattering_depth_scale"}


func _sss_setting(k: String) -> float:
	if not SSS_SETTINGS.has(k):
		push_error("face_lab: no dial " + k)
		return 0.0
	return float(ProjectSettings.get_setting(SSS_SETTINGS[k]))


func _set_sss(k: String, v: float) -> void:
	if not SSS_SETTINGS.has(k):
		return
	ProjectSettings.set_setting(SSS_SETTINGS[k], v)
	RenderingServer.sub_surface_scattering_set_quality(int(_sss_setting("sss.quality")) as RenderingServer.SubSurfaceScatteringQuality)
	RenderingServer.sub_surface_scattering_set_scale(_sss_setting("sss.scale"), _sss_setting("sss.depth_scale"))
