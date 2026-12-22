class_name TrainView
extends Node3D
## The train drawn as boxes on trucks, and the same boxes as moving solids (docs/briefs/train.md,
## steps 1 and 2; the models are step 3). Each car's two trucks stand on the track at their own
## distance, so the car's body is the chord between them and swings through a bend as a real one
## does; the trucks turn under it.
##
## The drawn cars (`bodies`) are placed every frame between ticks (`place(frac)`), so they move
## smoothly at any frame rate; the solids (`solids`, an AnimatableBody3D a car on the world's layer)
## are placed on the physics tick (`place_solids()`), so they shove crates and men, carry whoever
## stands on them (the player rides, crosses car to car, jumps off) and stop bullets. The shapes of
## both come from one list (TrainCars), so what you see is what you stand on.
## A child of the TrackLine (its space).

var sim: TrainSim
var track: TrackLine
var bodies: Array[Node3D] = []
var solids: Array[AnimatableBody3D] = []
var trucks: Array[Node3D] = []  # two a car
## Make the solids (off for the headless scenario tests that only draw).
var with_solids := true
## Draw the models (step 3: the Blender engine and tender, the cars of boards; TrainModels), or
## step 2's boxes.
var models := true
var models_by_car: Array[Node3D] = []

var _mats := {}


func _mat(colour: Color) -> StandardMaterial3D:
	var key := colour.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = colour
		m.roughness = 0.85
		m.cull_mode = BaseMaterial3D.CULL_DISABLED  # the pilot's hull is wound by hand
		_mats[key] = m
	return _mats[key]


func setup(on_track: TrackLine, train_sim: TrainSim) -> void:
	track = on_track
	sim = train_sim
	for c in get_children():
		c.free()
	bodies.clear()
	solids.clear()
	trucks.clear()
	models_by_car.clear()
	_forget_places()
	var t := sim.tuning
	for i in sim.cars.size():
		var car: Dictionary = sim.cars[i]
		var body := Node3D.new()
		body.name = String(car.name).capitalize().replace(" ", "")
		add_child(body)
		bodies.append(body)
		var solid: AnimatableBody3D = null
		if with_solids:
			solid = AnimatableBody3D.new()
			solid.name = body.name + "Solid"
			solid.sync_to_physics = true
			solid.collision_layer = Layers.WORLD
			solid.collision_mask = 0
			solid.set_meta(&"train_car", i)
			solid.set_meta(&"surface", &"metal" if car.kind in [&"engine", &"tender"] else &"wood")
			add_child(solid)
			solids.append(solid)
		for sh: Dictionary in TrainCars.shapes(car, t):
			if sh.has("ladder"):
				if solid:
					var ladder := Ladder.new()
					ladder.height = sh.height
					ladder.position = sh.at
					ladder.rotation.y = 0.0 if sh.facing > 0.0 else PI
					solid.add_child(ladder)
				continue
			if sh.get("drawn", true) and not models:
				_draw_shape(body, sh)
			if solid and sh.solid:
				_solid_shape(solid, sh)
		if models:
			var m := TrainModels.car(car, t)
			body.add_child(m)
			models_by_car.append(m)
		for w in 2:
			var truck := Node3D.new()
			truck.name = "%sTruck%d" % [body.name, w]
			add_child(truck)
			if not models:
				_draw_shape(truck, TrainCars.truck_shape(t))
			elif car.kind != &"engine":  # the engine's wheels are its own (EngineModel)
				truck.add_child(TrainModels.truck(t))
			trucks.append(truck)


func _draw_shape(parent: Node3D, sh: Dictionary) -> void:
	var mi := MeshInstance3D.new()
	if sh.has("hull"):
		mi.mesh = _hull_mesh(sh.hull)
	elif sh.has("cylinder"):
		var cyl := CylinderMesh.new()
		cyl.top_radius = sh.radius
		cyl.bottom_radius = sh.radius
		cyl.height = sh.height
		mi.mesh = cyl
		mi.rotation_degrees = Vector3(90, 0, 0)
	else:
		var b := BoxMesh.new()
		b.size = sh.size
		mi.mesh = b
	mi.material_override = _mat(sh.colour)
	if not sh.has("hull"):
		mi.position = sh.at
	parent.add_child(mi)


func _solid_shape(solid: AnimatableBody3D, sh: Dictionary) -> void:
	_solid_shape_into(solid, sh)


## A shape of TrainCars' list on any body (a wreck's section too).
func _solid_shape_into(solid: CollisionObject3D, sh: Dictionary) -> void:
	var cs := CollisionShape3D.new()
	if sh.has("hull"):
		var cp := ConvexPolygonShape3D.new()
		cp.points = sh.hull
		cs.shape = cp
	elif sh.has("cylinder"):
		var c := CylinderShape3D.new()
		c.radius = sh.radius
		c.height = sh.height
		cs.shape = c
		cs.rotation_degrees = Vector3(0, 0, 90) if sh.get("axis", "z") == "x" else Vector3(90, 0, 0)
		cs.position = sh.at
	else:
		var b := BoxShape3D.new()
		b.size = sh.size
		cs.shape = b
		if sh.has("basis"):
			cs.basis = sh.basis
		cs.position = sh.at
	if sh.get("wheel", false):
		cs.set_meta(&"wheel", true)
	if sh.has("part"):
		cs.set_meta(&"part", sh.part)
	solid.add_child(cs)


## A convex hull of eight points (a box's corners in the order TrainCars gives them) as a mesh.
func _hull_mesh(p: PackedVector3Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Corners: 0..3 the front face (-x low, +x low, -x high, +x high), 4..7 the back face.
	for q in [[0, 1, 3, 2], [5, 4, 6, 7], [4, 0, 2, 6], [1, 5, 7, 3], [2, 3, 7, 6], [4, 5, 1, 0]]:
		st.add_vertex(p[q[0]])
		st.add_vertex(p[q[1]])
		st.add_vertex(p[q[2]])
		st.add_vertex(p[q[0]])
		st.add_vertex(p[q[2]])
		st.add_vertex(p[q[3]])
	st.generate_normals()
	return st.commit()


## Where car i's body stands (between its trucks) with the train `frac` of the way through the tick.
## The tick's place (frac 1) and the drawn one are each kept till its trucks move: the solids, the
## lookout, the drawing and the sound all ask for the same few (#2160).
func car_transform(i: int, frac := 1.0) -> Transform3D:
	return _at[_place_of(i, frac)]


# Two places a car (the tick's, the drawn one's): its trucks' distances, their frames, the body's.
var _s0 := PackedFloat64Array()
var _s1 := PackedFloat64Array()
var _f0: Array[Transform3D] = []
var _f1: Array[Transform3D] = []
var _at: Array[Transform3D] = []


func _forget_places() -> void:
	var n := sim.cars.size() * 2
	for a: Array in [_f0, _f1, _at]:
		a.resize(n)
	_s0.resize(n)
	_s1.resize(n)
	_s0.fill(NAN)  # (never equal: worked out the first time)
	_s1.fill(NAN)


## The kept place of car i at `frac`, worked out if its trucks have moved since.
func _place_of(i: int, frac: float) -> int:
	var k := i * 2 + (0 if frac == 1.0 else 1)
	var s0 := sim.truck_s(i, 0, frac)
	var s1 := sim.truck_s(i, 1, frac)
	if s0 != _s0[k] or s1 != _s1[k]:
		_s0[k] = s0
		_s1[k] = s1
		var f0 := track.transform_at(s0)
		var f1 := track.transform_at(s1)
		_f0[k] = f0
		_f1[k] = f1
		var fwd := (f0.origin - f1.origin).normalized()
		var up := (f0.basis.y + f1.basis.y).normalized()
		_at[k] = Transform3D(Basis.looking_at(fwd, up), (f0.origin + f1.origin) * 0.5)
	return k


## Stand every drawn car on the track, `frac` of the way from a tick ago to now; turn the wheels
## and rods by the distance each has come.
func place(frac := 1.0) -> void:
	for i in sim.cars.size():
		var k := _place_of(i, frac)
		var s0 := _s0[k]
		trucks[i * 2].transform = _f0[k]
		trucks[i * 2 + 1].transform = _f1[k]
		bodies[i].transform = _at[k]
		if models:
			TrainModels.roll(models_by_car[i], s0, sim)
			for w in 2:
				TrainModels.roll_truck(trucks[i * 2 + w], s0)


var _night := -1.0
var _clock: DayCycle


## The lamps (the coach's, the headlight) by the clock, the train moving or standing.
func _process(_delta: float) -> void:
	if not models or not is_inside_tree():
		return
	if _clock == null or not is_instance_valid(_clock):
		_clock = get_tree().root.find_child("DayCycle", true, false) as DayCycle
		if _clock == null:
			return
	var night := 1.0 - clampf(_clock.get_daylight() * 2.0, 0.0, 1.0)
	if absf(night - _night) > 0.02:
		_night = night
		TrainModels.set_night(self, night)


## Ticks the solids have stood where they are.
var _stood := 0
var _solid_x := PackedFloat64Array()  # where the cars were when they were last placed


## The solids where the cars are now (on the physics tick). `teleport` (the train put somewhere
## else, Train.place): moved there, not driven there. A kinematic body moved by its transform is
## driven to it over the next tick, so a car put back 70 m "moved" at 4,300 m/s for one tick and
## threw whoever stood on it with that speed as he left it (#624, the lab's 8 at the engine): so
## the body is made static for the move (Jolt sets a static body's place outright) and kinematic
## again after, with no speed.
func place_solids(teleport := false) -> void:
	# Standing still: one more tick after the last move (so a driven body's speed goes to none), then
	# there's nothing to place (#2160: it stands at the depot most of the day).
	if teleport or sim.x != _solid_x:
		_stood = 0
		_solid_x = sim.x.duplicate()
	elif _stood > 1:
		return
	else:
		_stood += 1
	for i in solids.size():
		var b := solids[i]
		if not teleport:
			b.transform = car_transform(i, 1.0)
			continue
		var rid := b.get_rid()
		PhysicsServer3D.body_set_mode(rid, PhysicsServer3D.BODY_MODE_STATIC)
		b.sync_to_physics = false
		b.transform = car_transform(i, 1.0)
		PhysicsServer3D.body_set_state(rid, PhysicsServer3D.BODY_STATE_TRANSFORM, b.global_transform)
		PhysicsServer3D.body_set_mode(rid, PhysicsServer3D.BODY_MODE_KINEMATIC)
		b.sync_to_physics = true
