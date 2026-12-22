extends TestCase
## A MetaHuman's wet eyes (#2127 step 2): his eye, eyeshade and tear line shaders in the one MetaHuman
## path (body_skin.gdshaderinc), the dials HumanBody hands them, and the glint in his eyes (EyeCatch),
## which only his eyes see and only a light that really reaches him from in front gives. (The MetaHuman
## himself is private, never in this repo: the last test runs only where he's laid in.)

const INC := "res://src/bodies/shaders/body_skin.gdshaderinc"
const SHADERS := {"eyes": "body_eye_mh", "eyeshade": "body_eyeshade_mh", "tearline": "body_tearline_mh"}
const EYES := Vector3(0.0, 1.65, 0.0)
const FRONT := Vector3.FORWARD

var world: Node3D


func before_each() -> void:
	world = Node3D.new()
	add_child(world)


func after_each() -> void:
	world.queue_free()
	await physics_frames(1)


func test_every_eye_dial_is_a_uniform_and_has_a_value() -> void:
	var names := []
	for line in FileAccess.get_file_as_string(INC).split("\n"):
		if line.strip_edges().begins_with("uniform "):
			var head := line.strip_edges().split(":")[0].split("=")[0].strip_edges().trim_suffix(";")
			names.append(StringName(head.get_slice(" ", head.get_slice_count(" ") - 1)))
	for shape: String in HumanBody.MH_EYE_DIALS:
		for k: StringName in HumanBody.MH_EYE_DIALS[shape]:
			check(names.has(k), "the shader has %s's %s" % [shape, k])
			check(HumanBody.mh_eye.has(k), "HumanBody.mh_eye has %s" % k)


func test_the_eyes_are_the_one_metahuman_path() -> void:
	for shape: String in SHADERS:
		var code := FileAccess.get_file_as_string("res://src/bodies/shaders/%s.gdshader" % SHADERS[shape])
		check(INC in code, "%s is drawn by the shared include (his wounds too)" % shape)
	var own := FileAccess.get_file_as_string("res://src/bodies/shaders/body_eye_mh.gdshader")
	var engine := FileAccess.get_file_as_string("res://src/bodies/shaders/body_eye_mh_engine.gdshader")
	check("#define MH_EYE_LIGHT" in own, "the game's eye has its own light")
	check(not "#define MH_EYE_LIGHT" in engine, "the judge's before is Godot's")
	var shade := FileAccess.get_file_as_string("res://src/bodies/shaders/body_eyeshade_mh.gdshader")
	check("blend_mul" in shade and "shadows_disabled" in shade, "the lids' shadow only darkens")
	check(float(HumanBody.mh_eye[&"wet"]) > 0.0, "on by default")


func test_the_glint_is_the_eyes_alone_and_never_above_the_brim() -> void:
	var tn := FaceLifeTuning.new()
	var l := EyeCatch.make()
	world.add_child(l)
	check_eq(l.light_cull_mask, Layers.VIS_EYES, "only his eyes see it, never his skin")
	check(not l.shadow_enabled, "no shadow to pay for")
	EyeCatch.place(l, EYES, EYES + Vector3(0.1, 1.2, -0.5), FRONT, Color.WHITE, 1.0, tn)
	var d := l.global_position - EYES
	check(l.visible, "a lamp over his head shows in his eyes")
	check_near(d.length(), EyeCatch.STAND_OFF, 0.001, "just in front of them")
	check(rad_to_deg(asin(d.y / d.length())) < tn.catch_rise_max + 0.1, "brought down under the brim")
	check(d.z < 0.0, "in front of him")
	EyeCatch.place(l, EYES, EYES + Vector3(0, 2, 0), FRONT, Color.WHITE, 1.0, tn)
	check((l.global_position - EYES).dot(FRONT) > 0.0, "straight overhead: the way he faces")
	EyeCatch.place(l, EYES, EYES + Vector3(0, 0, -1), FRONT, Color.WHITE, 0.0, tn)
	check(not l.visible, "no light on him, no glint")


func test_a_lamp_in_front_glints_and_one_behind_a_wall_or_unlit_doesnt() -> void:
	var man := HumanBody.new()
	world.add_child(man)
	await physics_frames(3)
	var eye_catch := EyeCatch.new()
	eye_catch.tuning = FaceLifeTuning.new()
	var eyes := man.global_position + EYES
	check(eye_catch.source_for(man, eyes, FRONT).is_empty(), "nothing lights him: no glint")
	var lamp := OilLamp.new()
	lamp.lit_from_hour = 0
	lamp.lit_until_hour = 24
	lamp.position = Vector3(0.3, 1.5, -1.5)
	world.add_child(lamp)
	await physics_frames(3)
	lamp.set_lit(true)
	SightLight._cache.clear()
	var got := eye_catch.source_for(man, eyes, FRONT)
	check(not got.is_empty() and (got.at as Vector3).distance_to(lamp.light_position()) < 0.01, "the lamp in front of him: %s" % got)
	check(eye_catch.source_for(man, eyes, -FRONT).is_empty(), "his back to it: none")
	lamp.set_lit(false)
	SightLight._cache.clear()
	check(eye_catch.source_for(man, eyes, FRONT).is_empty(), "put out: none")
	lamp.set_lit(true)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4, 4, 0.1)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0, 1.5, -0.8)
	world.add_child(wall)
	await physics_frames(2)
	SightLight._cache.clear()
	check(eye_catch.source_for(man, eyes, FRONT).is_empty(), "a wall between: none")
	SightLight._cache.clear()


func test_the_metahumans_overlays_are_on_his_eyes_alone_and_follow_his_lids() -> void:
	var model := StringName("private/%s_lod1" % PeopleBodies._cast_data().get("build", ""))
	if not PeopleBodies.has_model(model) or not ResourceLoader.exists(PeopleBodies.PATH % (String(PeopleBodies.glb_of(model)) + "_eyes")):
		return  # (not laid in here)
	var man := HumanBody.new()
	man.body_model = model
	world.add_child(man)
	await physics_frames(2)
	for shape: String in PeopleBodies.MH_EYE_OVERLAYS:
		var mi := man.skin_meshes.get(shape + "/head") as MeshInstance3D
		check(mi != null, "he has his %s" % shape)
		if mi == null:
			continue
		check_eq(mi.layers, Layers.VIS_EYES, "no blood decal paints it")
		check(mi.find_blend_shape_by_name(&"blink_l") >= 0, "it blinks with him")
