extends TestCase
## A man's lighter levels (#889, MetaHumans at town scale): PeopleBodies cuts them from his own GLB
## when it loads him: one groom card in N kept (thin_cards), each mesh's triangles simplified by
## Godot's own simplifier (simplified), his vertices untouched so his weights, UVs and blend shapes
## carry over. (The MetaHuman himself is private, never in this repo: these test the cuts alone.)


## Quads standing apart, each two triangles over four vertices of its own: a groom's cards.
func _cards(n: int) -> PackedInt32Array:
	var tris := PackedInt32Array()
	for c in n:
		var v := c * 4
		tris.append_array([v, v + 1, v + 2, v, v + 2, v + 3])
	return tris


func test_one_card_in_n_is_kept_whole() -> void:
	var tris := _cards(7)
	var kept := PeopleBodies.thin_cards(tris, 28, 3)
	check_eq(kept.size(), 3 * 6, "cards 0, 3 and 6 of seven kept, both triangles of each")
	check_eq(Array(kept.slice(0, 6)), [0, 1, 2, 0, 2, 3], "the first card is the first kept")
	check_eq(int(kept[6]), 12, "the next kept is the fourth card (vertices 12-15)")
	check_eq(PeopleBodies.thin_cards(tris, 28, 1), tris, "every card kept at one in one")


func test_a_card_split_by_its_own_vertices_stays_one_card() -> void:
	# A strip of two quads sharing an edge is one card, not two.
	var tris := PackedInt32Array([0, 1, 2, 0, 2, 3, 3, 2, 4, 3, 4, 5, 6, 7, 8, 6, 8, 9])
	var kept := PeopleBodies.thin_cards(tris, 10, 2)
	check_eq(kept.size(), 12, "the strip (four triangles) kept, the lone quad after it dropped")


func test_simplified_keeps_about_the_share_asked_on_the_same_vertices() -> void:
	var s := SphereMesh.new()
	s.radial_segments = 64
	s.rings = 32
	var arr := s.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var tris: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var cut := PeopleBodies.simplified(verts, arr[Mesh.ARRAY_NORMAL], arr[Mesh.ARRAY_TEX_UV], tris, 0.25)
	var share := float(cut.size()) / tris.size()
	check(share > 0.12 and share < 0.5, "about a quarter of the triangles kept (%.2f)" % share)
	var top := 0
	for i in cut:
		top = maxi(top, i)
	check(top < verts.size(), "every index one of his own vertices")
	check_eq(PeopleBodies.simplified(verts, arr[Mesh.ARRAY_NORMAL], arr[Mesh.ARRAY_TEX_UV], tris, 1.0), tris,
			"keep 1: as he is")


func test_a_man_without_levels_is_drawn_from_his_own_glb() -> void:
	check_eq(PeopleBodies.glb_of(&"doctor_s2_talking"), &"doctor_s2_talking", "no lod in his report: his own")
	check(PeopleBodies.has_model(&"doctor_s2_talking"), "the doctor still found")
	check(not PeopleBodies.has_model(&"private/nobody"), "a private man not laid in: none (the game falls back)")


func test_a_cast_man_is_the_private_level_only_when_laid_in() -> void:
	# config/private_cast.json (#933, #1282): every man is played by the private man's lod1 once
	# it's laid in (tools/characters/fetch_private.sh) and the cast is on; without his files, or
	# with the cast off, his own Studio man. The women (and the player) always keep their own.
	var c := PeopleBodies._cast_data()
	check(c.get("people", {}).has("townsman"), "the townsman is cast")
	check(bool(c.get("everyone", false)), "everyone else is cast too")
	check(not bool(c.get("release", true)), "off in release builds until the encryption (#1176)")
	var was_on: bool = c.get("on", true)
	PeopleBodies.cast_suspended = false
	c["on"] = false
	check_eq(PeopleBodies.cast_model(&"townsman", &"storekeeper_s1_talking"), &"storekeeper_s1_talking",
			"the cast off: his own man, laid in or not")
	c["on"] = true
	var level := StringName("private/%s_%s" % [c.build, c.near])
	var laid := PeopleBodies.has_model(level)
	check_eq(PeopleBodies.cast_model(&"townsman", &"storekeeper_s1_talking"), level if laid else &"storekeeper_s1_talking",
			"laid in: his level; not: his own man")
	# Every man is T1 (#2092): the named cast and a mission's men too, one build for all.
	for who: Array in [[&"kett_man_1", &"outlaw"], [&"baron", &"bold_cowboy_painterly_lit_rodin"], [&"doctor", &"doctor_s2_talking"],
			[&"joe", &"young_drifter_s3_talking"], [&"dying_sheriff", &"sean_s3_talking"], [&"pianist", &"heavy_factory"]]:
		check_eq(PeopleBodies.cast_model(who[0], who[1]), level if laid else who[1], "%s is T1 when he's laid in" % who[0])
	check_eq(PeopleBodies.cast_model(&"landlady", &"widow_s6_talking"), &"widow_s6_talking", "the women keep theirs")
	check_eq(PeopleBodies.cast_model(&"player", &"outlaw"), &"outlaw", "the player keeps his")
	check_eq(PeopleBodies.cast_model(&"x", level), level, "a private man stays himself")
	# The same man the same look every time; the looks differ between men.
	check_eq(PeopleBodies.cast_of(&"doctor", &"doctor_s2_talking"), PeopleBodies.cast_of(&"doctor", &"doctor_s2_talking"),
			"a man's look is stable")
	var seen := {}
	for id: String in ["barkeep", "miner", "earl", "doctor", "smith", "cody", "joe", "drifter", "rancher", "fiddler"]:
		seen[str(PeopleBodies.cast_of(StringName(id), &"outlaw"))] = true
	check(seen.size() >= 4, "ten men wear at least four looks (%d)" % seen.size())
	# One man (#2092, Sean 2026-12-19): the cast's build is T1 and no look names another (k1, c1 dropped) or
	# touches his head or hair (no skin tint, nothing `off`); a look only tints T1's own clothes.
	check_eq(String(c.build), "sean_metahuman_t1", "the cast is T1")
	for look: Dictionary in c.get("looks", []):
		check(not look.has("build"), "no look on another build (%s)" % look.get("outfit", ""))
		for k: String in look:
			check(k in ["outfit", "hat", "vest", "shirt", "trousers"], "a look only tints his clothes (%s: %s)" % [look.get("outfit", ""), k])
	# Every man in the valley is cast but the women (their models kept).
	var folk: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://config/valley_folk.json"))
	for p: Dictionary in (folk as Dictionary).get("people", []):
		var model := String(p.get("model", ""))
		var woman := model.begins_with("widow") or model.begins_with("working_girl")
		check_eq(PeopleBodies.cast_of(StringName(p.get("id", "")), StringName(model)).is_empty(), woman,
				"%s (%s): %s" % [p.get("id", ""), model, "keeps hers" if woman else "is cast"])
	var man := HumanBody.new()
	man.body_model = &"storekeeper_s1_talking"
	man.hat_color = Color(0, 0, 0, 0)
	PeopleBodies.cast_dress(man, &"townsman")
	check_eq(man.hat_color.a, 0.0, "a man playing his own model isn't re-dressed")
	man.body_model = level
	PeopleBodies.cast_dress(man, &"townsman")
	check(man.hat_color.a > 0.0, "a private man gets his cast hat")
	PeopleBodies.cast_dress(man, &"loudmouth")
	check_eq(man.hat_color.a, 0.0, "the loudmouth goes bareheaded")
	man.free()
	c["on"] = was_on
	PeopleBodies.cast_suspended = true




func test_a_persons_own_metahuman_waits_for_his_files() -> void:
	# A person's own MetaHuman (#2130, config/private_cast.json `people`: a `build`, no `look`): until his
	# build is laid in he's cast as if he had no entry, T1 for a man (#2092's stand-in) and her own model
	# for a woman, never T1 on a woman.
	var real: Variant = PeopleBodies._cast
	var c := (PeopleBodies._cast_data() as Dictionary).duplicate(true)
	c["people"] = {"joe": {"build": "nobody_mh"}, "saloon_girl": {"build": "nobody_else_mh"}}
	PeopleBodies._cast = c
	PeopleBodies.cast_suspended = false
	var t1 := StringName("private/%s_%s" % [c.build, c.near])
	var standin: StringName = t1 if PeopleBodies.has_model(t1) else &"outlaw"
	var look_build := StringName("private/%s_%s" % [PeopleBodies._with_look({}, &"joe").get("build", c.build), c.near])
	if PeopleBodies.has_model(look_build):
		standin = look_build
	check_eq(PeopleBodies.cast_model(&"joe", &"outlaw"), standin, "Joe without his files: T1 (or his own man), as today")
	check_eq(PeopleBodies.cast_of(&"joe", &"outlaw"), PeopleBodies._with_look({}, &"joe"), "and T1's look over him")
	check_eq(PeopleBodies.cast_model(&"saloon_girl", &"widow_s6_talking"), &"widow_s6_talking",
			"a woman without her files keeps her own model, never T1")
	check(PeopleBodies.cast_of(&"saloon_girl", &"widow_s6_talking").is_empty(), "and isn't re-dressed")
	# The real cast names the trailers' men (Joe, the barkeep, Kett) and each is fetched by --cast.
	var people: Dictionary = (real as Dictionary).get("people", {})
	for id: String in ["joe", "barkeep", "kett"]:
		check(PeopleBodies._own_build(people.get(id, {})), "%s has his own MetaHuman named" % id)
		check_eq(String(people.get(id, {}).get("build", "")), id + "_mh", "%s's build is frozen/%s_mh/" % [id, id])
	PeopleBodies._cast = real
	PeopleBodies.cast_suspended = true


func test_two_metahumans_side_by_side() -> void:
	# Two people, each his own MetaHuman (#2130): Joe played by one laid-in build, the doctor by the
	# cast's T1, both built in one scene with their own models. Needs two private builds laid in
	# (tools/characters/fetch_private.sh; never in this repo, #692): without them it says so.
	var laid: Array[String] = []
	for b: String in ["sean_metahuman_t1", "sean_metahuman_s3", "sean_metahuman_k1", "sean_metahuman_c1"]:
		if PeopleBodies.has_model(StringName("private/%s_lod1" % b)):
			laid.append(b)
	if laid.size() < 2:
		print("    (two MetaHumans not laid in here (%s): the side-by-side load is skipped)" % [laid])
		return
	var real: Variant = PeopleBodies._cast
	var c := (PeopleBodies._cast_data() as Dictionary).duplicate(true)
	c["build"] = laid[0]
	c["looks"] = []
	c["people"] = {"joe": {"build": laid[1]}}
	PeopleBodies._cast = c
	PeopleBodies.cast_suspended = false
	var world := Node3D.new()
	add_child(world)
	var men := {}
	for id: StringName in [&"joe", &"doctor"]:
		var man := HumanBody.new()
		man.has_gun = false
		man.person_id = id
		man.body_model = &"doctor_s2_talking"
		world.add_child(man)
		man.global_position = Vector3(1.0 if id == &"joe" else -1.0, 0.0, 0.0)
		men[id] = man
	await physics_frames(2)
	check_eq(men[&"joe"].body_model, StringName("private/%s_lod1" % laid[1]), "Joe is his own MetaHuman")
	check_eq(men[&"doctor"].body_model, StringName("private/%s_lod1" % laid[0]), "the doctor is T1")
	for id: StringName in men:
		var man: HumanBody = men[id]
		check(man.skin_meshes.size() > 10, "%s built, %d pieces" % [id, man.skin_meshes.size()])
	world.free()
	PeopleBodies._cast = real
	PeopleBodies.cast_suspended = true
