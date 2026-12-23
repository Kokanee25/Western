extends TestCase
## A MetaHuman's hair (#2127 step 5): its own light (two highlights, body_skin.gdshaderinc under
## MH_GROOM_LIGHT) and what's under his hat (#2133): his hair and scalp, hidden while he wears it and
## shown when it comes off, however it does. (The MetaHuman himself is private, never in this repo: the
## last tests run only where he's laid in.)

const INC := "res://src/bodies/shaders/body_skin.gdshaderinc"

var world: Node3D


func before_each() -> void:
	world = Node3D.new()
	add_child(world)


func after_each() -> void:
	world.queue_free()
	await physics_frames(1)


func test_every_hair_dial_is_a_uniform_at_the_same_value() -> void:
	var inc := FileAccess.get_file_as_string(INC)
	for k: StringName in HumanBody.MH_HAIR_DIALS:
		check(HumanBody.mh_hair.has(k), "HumanBody.mh_hair has %s" % k)
		var at := inc.find("uniform float %s = " % k)
		check(at >= 0, "the shader has %s" % k)
		if at >= 0:
			check_near(inc.substr(at).get_slice("= ", 1).to_float(), float(HumanBody.mh_hair[k]), 0.0001, "%s the same in both" % k)
	check(float(HumanBody.mh_hair[&"light"]) > 0.0, "on by default")
	check(float(HumanBody.mh_hair[&"beard"]) < 1.0, "his beard shines less than his hair")


func test_his_hair_is_the_one_metahuman_path() -> void:
	var own := FileAccess.get_file_as_string("res://src/bodies/shaders/body_groom_mh.gdshader")
	var engine := FileAccess.get_file_as_string("res://src/bodies/shaders/body_groom_mh_engine.gdshader")
	check(INC in own and INC in engine, "drawn by the shared include (his wounds too)")
	check("#define MH_GROOM_LIGHT" in own, "the game's hair has its own light")
	check(not "#define MH_GROOM_LIGHT" in engine, "the judge's before is Godot's")


func test_a_hat_hides_his_hair_and_scalp_till_it_comes_off() -> void:
	var man := await _metahuman(true)
	if man == null:
		return  # (not laid in here)
	check(man.skin_meshes.has("hair/head") and man.skin_meshes.has("scalp/head"), "his hair and scalp are made with him")
	_shown(man, false, "under his hat")
	man._unmerge()
	_shown(man, false, "hurt, his hat still on")
	Funeral._hat(man, false)
	_shown(man, true, "his hat in his hand")
	Funeral._hat(man, true)
	_shown(man, false, "his hat back on")
	check(man.knock_hat_off(Vector3.UP) != null, "his hat knocked off")
	_shown(man, true, "his hat knocked off")


func test_a_man_who_goes_hatless_has_his_whole_head() -> void:
	var man := await _metahuman(false)
	if man == null:
		return  # (not laid in here)
	check(man._under_hat.is_empty(), "nothing waits under a hat he hasn't got")
	check(man.skin_meshes.has("scalp/head"), "his scalp is on")
	man._unmerge()
	_shown(man, true, "no hat")


func _metahuman(hat: bool) -> HumanBody:
	var model := StringName("private/%s_lod1" % PeopleBodies._cast_data().get("build", ""))
	if not PeopleBodies.has_model(model) or not ResourceLoader.exists(PeopleBodies.PATH % (String(PeopleBodies.glb_of(model)) + "_scalp")):
		return null
	var man := HumanBody.new()
	man.body_model = model
	if not hat:
		man.hat_color.a = 0.0
	world.add_child(man)
	await physics_frames(2)
	return man


func _shown(man: HumanBody, want: bool, when: String) -> void:
	for key in ["hair/head", "scalp/head"]:
		var mi := man.skin_meshes.get(key) as MeshInstance3D
		if mi:
			check_eq(mi.visible, want, "%s: %s" % [when, key])
