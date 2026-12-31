extends TestCase
## ChatGPT's hotel props that passed the review. Part B (#2178; experiments/prop_lab/hotel_extras/README.md, written by its
## integrate.py from ChatGPT's hand-over): the extras of days 11 to 61. Each loads as a kit of its own drawn from its own
## meshes, its maps out of the GLB and small enough for the valley's memory; the furniture stands, the wall pieces hang, one ball
## breaks a board and not the piece; the clocks keep the town's time; the bath holds water; the glass shatters and the silver
## doesn't; a man sits in the dining chair and is dropped on it; the plan and the dressing name only what's in the kit.
## (Part A's props add their ids to these lists.)

const FLOOR := [&"hotel_safe", &"ore_cabinet", &"parlour_mantel", &"mantel_clock", &"parlour_rug", &"square_piano",
	&"hotel_piano_stool", &"parlour_palm", &"dining_chair", &"china_cabinet", &"tall_clock", &"stair_runner_step", &"polish_box", &"bed_linen",
	&"bedside_cabinet", &"hotel_screen", &"hotel_trunk", &"copper_bath"]
const WALL := [&"hotel_tariff", &"service_annunciator", &"velvet_curtains"]
const METAL := [&"brass_spittoon", &"fire_irons", &"fire_screen", &"bronze_ornaments", &"coal_scuttle", &"silver_tea_service", &"covered_dish", &"cake_stand",
	&"silver_soup_tureen", &"wine_cooler", &"napkin_ring", &"door_furniture", &"dressing_pair", &"warming_pan", &"ice_pitcher", &"sewing_case", &"gladstone_bag", &"hat_case"]
const GLASS := [&"silver_castor", &"wine_goblet", &"fruit_compote", &"porcelain_group", &"hotel_bedside_lamp", &"inkstand", &"cut_decanter", &"scent_bottle",
	&"toilette_boxes", &"wash_set", &"hotel_chamber_pot"]
const HUNG_GLASS := [&"bracket_lamp"]
## Days 30 to 61 (Sean, #2223).
const LATER_FLOOR := [
	&"box_mill", &"icebox", &"meat_safe", &"mouse_trap", &"carpet_beater", &"cleaning_pail", &"laundry_hamper", &"linen_cart", &"washboard",
	&"snow_shovel", &"linen_trolley", &"cellar_rack", &"marked_deck", &"card_shim", &"dinner_wagon", &"breakfast_tray", &"mail_pigeonholes",
	&"found_drawer", &"boot_scraper", &"west_scraper", &"closed_umbrella", &"entrance_mat", &"backgammon", &"chess_endgame", &"folding_fan",
	&"silk_parasol", &"field_camera", &"plate_case", &"staff_chest", &"sample_case", &"flask_book", &"private_memo", &"share_certificate",
	&"silver_sample", &"salt_creek_gazette", &"bribery_envelope", &"hidden_letters", &"private_accounts", &"double_charge", &"unfinished_letter", &"room_slate",
	&"debt_ledger", &"intercepted_mail", &"laundry_contract", &"prayer_book_map", &"mayors_linen", &"mayors_portrait", &"sheriffs_iou",
	&"balcony_prints", &"cipher_register", &"ransom_demand", &"sealed_packets", &"true_register", &"saloon_tab", &"telegram_rack", &"tuttle_case",
	&"correspondence", &"secret_writing_box", &"rail_timetable", &"telegrams", &"book_safe", &"fiddler_drawer", &"newspaper_stand",
	&"confiscated_rings", &"maids_journal", &"hymnal_manual", &"paris_stereographs", &"aristotles_masterpiece", &"fruits_of_philosophy", &"kama_sutra",
	&"perfumed_garden", &"social_freedom", &"art_of_seduction", &"bachelors_companion", &"conjugal_happiness", &"marriage_chamber", &"secret_paris",
	&"denver_directory", &"every_husband", &"madame_florence", &"matrimonial_exercises", &"salesman_confessions", &"french_leaflet",
	&"mahogany_travel_case", &"plain_wrap_receipt", &"private_catalogue", &"scarlet_case", &"lacquer_tray", &"physicians_case",
	&"repair_basket", &"butcher_block", &"folded_sheets", &"feather_duster", &"patched_quilt", &"escape_savings", &"dinner_menus", &"champagne_crate",
	&"shipping_labels", &"cigar_box", &"playing_cards", &"brass_stereoscope", &"draped_corset", &"dressing_robe", &"drummers_catalogue",
	&"unpacked_shirt", &"agricultural_front", &"withheld_ticket"]
const LATER_WALL := [
	&"key_cupboard", &"bell_pull", &"damaged_fastener", &"claim_map", &"landscape_eye", &"observation_panel", &"house_rules", &"crooked_landscape",
	&"growth_jamb", &"parlour_rules", &"notice_gentlemen",
	&"hanging_mallard", &"work_apron", &"mouse_hole", &"hotel_sign", &"door_chain", &"torn_portiere"]
const LATER_METAL := [
	&"copper_pots", &"roasting_pan", &"kitchen_scales", &"clothes_wringer", &"flat_iron", &"mud_boots", &"corkscrew", &"loaded_dice", &"silver_tray",
	&"postal_scale", &"sealing_wax", &"letter_opener", &"hidden_tin", &"master_keys", &"tuttle_checks", &"hatpins", &"smoking_cap", &"shaving_roll",
	&"tuttle_watch", &"calling_case", &"portrait_miniature", &"crank_massager", &"lacquer_pipe",
	&"boot_jack", &"fur_boots", &"watch_lantern", &"meat_cleaver", &"laundry_soap", &"tucked_savings", &"bread_basket", &"cigar_cutter",
	&"crooked_faro", &"sleeve_holdout", &"under_table_revolver", &"opera_glasses", &"railway_tickets"]
const LATER_GLASS := [
	&"preserving_jars", &"champagne", &"match_safe", &"breakfast_egg_cup", &"butter_dome", &"bedside_teeth", &"staff_meal", &"discretion_jar",
	&"vigour_tonic", &"laudanum_script", &"opium_lamp",
	&"cruet_pair", &"rouged_coupes"]
const LATER_HUNG_GLASS := [
	&"coach_lantern"]
## Structures, whose parts matter; every other one is a simple body or dressing (Sean, 2026-12-23: the cheapest kind that breaks for real).
const STRUCTURES := [&"dining_chair", &"square_piano", &"ore_cabinet", &"china_cabinet", &"copper_bath", &"dinner_wagon", &"field_camera"]
const ALL := FLOOR + WALL + METAL + GLASS + HUNG_GLASS + LATER_FLOOR + LATER_WALL + LATER_METAL + LATER_GLASS + LATER_HUNG_GLASS

var world: Node3D
var ballistics: Ballistics


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	var ground := StaticBody3D.new()
	ground.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(120, 1, 40)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	world.add_child(ground)
	ballistics = Ballistics.new()
	world.add_child(ballistics)
	await physics_frames(1)


func after_each() -> void:
	world.queue_free()
	await physics_frames(2)


func _place(id: StringName, at := Vector3.ZERO) -> KitProp:
	var p := PropKit.spawn(id)
	world.add_child(p)
	p.global_position = at
	await physics_frames(KitProp.SETTLE_FRAMES + 4)
	return p


func _m(p: KitProp, id: String) -> StructureMember:
	return p.get_member(StringName("%s/%s" % [p.structure_id, id]))


func _broken(p: KitProp) -> Array:
	return p.get_members().filter(func(m: StructureMember) -> bool: return m.broken).map(func(m: StructureMember) -> String: return String(m.member_id).get_slice("/", 1))


func _fire(from: Vector3, to: Vector3) -> void:
	var t: RevolverTuning = load("res://config/revolver.tres")
	ballistics.fire(from, (to - from).normalized(), t.muzzle_velocity, t.bullet_mass, t.bullet_diameter)
	await physics_frames(6)


## A plank wall for the hung things, its face at z -10.
func _wall() -> void:
	var wall := Structure.new()
	wall.structure_id = &"hotel_wall"
	world.add_child(wall)
	for i in 27:
		wall.add_member("stud%d" % i, &"stud", &"framing", Vector3(0.05, 4.0, 0.1), Vector3(-8.0 + 2.0 * i, 2.0, -10.07))
	for i in 26:
		wall.add_member("board%d" % i, &"board", &"framing", Vector3(53.0, 0.15, 0.02), Vector3(18.0, 0.075 + 0.15 * i, -10.01))
	wall.infer_supports()


func test_each_loads_as_its_own_kit_drawn_from_its_model() -> void:
	for id: StringName in ALL:
		var def := PropKit.definition(id)
		check(not def.is_empty() and def.id == String(id) and bool(def.get("in_game", false)), "%s: its own kit file, in the game" % id)
		for ext in ["albedo", "orm"]:
			var imp := FileAccess.get_file_as_string("res://assets/props/models/%s_%s.png.import" % [id, ext])
			check(imp.contains("compress/mode=2") and imp.contains("mipmaps/generate=true"), "%s_%s: VRAM-compressed with mipmaps" % [id, ext])
		check(FileAccess.get_file_as_bytes("res://assets/props/models/%s.glb" % id).size() < 1_000_000, "%s.glb: geometry only (its maps outside it)" % id)
		check(PropModels.pbr(String(id)).albedo_texture != null, "%s: its albedo on its look" % id)
		check(PropModels.pbr(String(id)).albedo_texture.get_width() <= 1024, "%s: its maps small enough for the valley's memory" % id)
		if def.kind != "members":
			for part: String in def.looks:
				check(PropKit.model_part(String(id), part) != null, "%s: its part %s is in the model" % [id, part])
			continue
		for spec: Dictionary in def.members:
			check(spec.has("role"), "%s/%s: a role for mending" % [id, spec.id])
			var draw: Dictionary = spec.get("draw", {})
			if draw.get("shape", "") != "mesh":
				continue
			var part := PropKit.model_part(String(draw.model), String(draw.part))
			check(part != null, "%s/%s: its part is in the model" % [id, spec.id])
			for d: Dictionary in spec.get("dress", []):
				check(PropKit.model_part(String(d.draw.model), String(d.draw.part)) != null, "%s/%s: its dress %s is in the model" % [id, spec.id, d.draw.part])
			if part == null:
				continue
			var box := AABB(PropKit.vec(spec.at) - PropKit.vec(spec.size) * 0.5, PropKit.vec(spec.size))
			check(part.get_aabb().grow(0.05).encloses(box) or box.intersection(part.get_aabb()).get_volume() > box.get_volume() * 0.7,
					"%s/%s: its mesh is where its box is" % [id, spec.id])


## Each is the kind it says (docs/briefs/chatgpt-assets.md): a structure only where its parts matter; a simple body or dressing one box
## (the mantel's three round its opening, its iron plates beside), drawn from one mesh every copy shares.
func test_each_is_the_cheapest_kind_that_breaks() -> void:
	for id: StringName in ALL:
		var def := PropKit.definition(id)
		check_eq(def.breaks_as == "structure", id in STRUCTURES, "%s: a %s" % [id, def.breaks_as])
		if def.kind != "members" or id in STRUCTURES:
			continue
		check((def.members as Array).size() == 1 or id == &"parlour_mantel", "%s: one box" % id)
	var a := await _place(&"bedside_cabinet")
	var b := await _place(&"bedside_cabinet", Vector3(3, 0, 0))
	check(a.get_members()[0].drawn_mesh() == b.get_members()[0].drawn_mesh(), "two cabinets draw one mesh")
	check(a.batch_nodes()[0].mesh == b.batch_nodes()[0].mesh and a._shadow.mesh == b._shadow.mesh, "and one batch and shadow (Structure.shared_mesh)")
	var m := b.get_members()[0]
	await _fire(m.global_position + Vector3(0, 0, 3), m.global_position)
	await physics_frames(10)
	check(b.get_members()[0].drawn_mesh() != a.get_members()[0].drawn_mesh(), "holed, one has its own")
	check(b.batch_nodes().is_empty() or b.batch_nodes()[0].mesh != a.batch_nodes()[0].mesh, "its batch too")
	check(a.get_members()[0].voxels == null and a.get_members()[0].holes.is_empty(), "and the other's whole")


func test_they_stand_and_hang() -> void:
	var x := -50.0
	var z := 0.0
	for id: StringName in FLOOR + LATER_FLOOR:
		var p := await _place(id, Vector3(x, 0, z))
		x += 3.0
		if x > 50.0:
			x = -50.0
			z += 3.5
		await physics_frames(20)
		var fell := p.settle()
		print("  %s: %d members, %.1f kg, %d batches" % [id, p.member_count(), p.mass(), p.batch_count()])
		check(fell.is_empty() and not p.loose and _broken(p).is_empty(), "%s stands (%s)" % [id, fell])
	_wall()
	x = -6.0
	for id: StringName in WALL + LATER_WALL:
		var p := await _place(id, Vector3(x, 1.8, -10.0))
		x += 2.3
		check(p.hung() and not p.loose, "%s hangs on its nails" % id)
	for id: StringName in HUNG_GLASS + LATER_HUNG_GLASS:
		var g := PropKit.make(id) as GlassProp
		world.add_child(g)
		var nail := PropKit.vec(g.definition.hangs.nails[0])
		g.global_position = Vector3(x, 1.7, -10.0 - nail.z + 0.01)
		await physics_frames(40)
		check(not g.broken and is_equal_approx(g.body.global_position.y, g.global_position.y), "%s hangs on its nail" % id)


## A ball through a board of each piece from its front: it holes or breaks that board, never the whole piece.
func test_one_ball_breaks_a_board_not_the_piece() -> void:
	var x := -40.0
	var aim := {&"ore_cabinet": "foot", &"parlour_mantel": "head", &"square_piano": "fallboard", &"dining_chair": "seat_rail_left", &"china_cabinet": "foot",
			&"tall_clock": "body", &"bedside_cabinet": "body", &"hotel_screen": "body", &"hotel_trunk": "body", &"copper_bath": "side_0", &"polish_box": "body",
			&"hotel_safe": "body", &"dinner_wagon": "deck_2", &"field_camera": "camera", &"icebox": "body", &"mail_pigeonholes": "body",
			&"linen_cart": "body", &"cellar_rack": "body", &"meat_safe": "body"}
	for id: StringName in aim:
		var p := await _place(id, Vector3(x, 0, 6.0))
		x += 4.0
		var m := _m(p, aim[id])
		await _fire(m.global_position + Vector3(0, 0.01, 3.0), m.global_position + Vector3(0, 0.01, 0))
		WoodFracture.finish()
		await physics_frames(10)
		var hit := p.get_members().filter(func(m: StructureMember) -> bool: return m.broken or not m.holes.is_empty() or m.voxels != null).size()
		var broken := _broken(p)
		print("  %s shot: %d members hit, broken %s, loose %s" % [id, hit, broken, p.loose])
		check(hit >= 1, "%s: the ball holes %s" % [id, aim[id]])
		check(not p.loose and broken.size() <= 4, "%s: one ball breaks a board or two, not the piece" % id)


func test_the_clocks_keep_the_towns_time() -> void:
	for id: StringName in [&"mantel_clock", &"tall_clock"]:
		var p := await _place(id, Vector3(0, 0, 3.0 if id == &"tall_clock" else 0.0))
		var clocks := p.find_children("*", "WallClock", true, false)
		check_eq(clocks.size(), 1, "%s: its works" % id)
		if clocks.is_empty():
			continue
		var c := clocks[0] as WallClock
		c.show_time(4.5)
		check_near(c.shown_angles().x, 135.0, 0.5, "%s: half past four, the hour hand" % id)
		check_near(c.shown_angles().y, 180.0, 0.5, "%s: and the minute hand" % id)
		var centre := PropKit.vec(p.definition.clock.centre)
		var hand := PropKit.model_part(String(id), "Minute").get_aabb()
		check(absf(hand.position.y - centre.y) < 0.03 and hand.end.y > centre.y + 0.03, "%s: the minute hand turns about the dial's middle" % id)


func test_the_bath_holds_water_and_leaks_when_holed() -> void:
	var p := await _place(&"copper_bath")
	var c := p.contents
	check(c != null and c.liquid == &"water", "the bath holds water")
	if c == null:
		return
	check_near(c.litres, 150.0, 1.0, "as filled")
	check(c.capacity > c.litres, "room to the brim (%.0f l)" % c.capacity)
	var at := _m(p, "side_0").global_position
	at.y = 0.12
	await _fire(at + Vector3(0, 0, 2.0), at)
	var before := c.litres
	await physics_frames(60)
	print("  the bath shot low: %d leaks, %.2f l run out" % [c.leaks.size(), before - c.litres])
	check(c.leaks.size() >= 1 and c.litres < before, "a hole low in it leaks")


func test_glass_shatters_and_silver_does_not() -> void:
	var x := -55.0
	for id: StringName in GLASS + METAL + LATER_GLASS + LATER_METAL:
		var p := PropKit.make(id) as GlassProp
		check(p != null and (p is LooseProp) == (id in METAL + LATER_METAL), "%s: the kind it should be" % id)
		if p == null:
			continue
		world.add_child(p)
		p.global_position = Vector3(x, 0.02, 3.0)
		x += 1.3
		await physics_frames(40)
		check(not p.broken and absf(p.body.global_position.y) < 0.1, "%s lies where it's put" % id)
		var hit := PropKit.vec(p.definition.hit.at) if p.definition.has("hit") else Vector3.UP * PropKit.vec(p.definition.size).y * 0.5
		await _fire(p.body.global_transform * hit + Vector3(0, 0, 2.0), p.body.global_transform * hit)
		check(p.broken == (id in GLASS + LATER_GLASS), "%s: %s" % [id, "a ball shatters it" if id in GLASS + LATER_GLASS else "a ball knocks it, no more"])


func test_a_man_in_the_dining_chair_and_dropped_on_it() -> void:
	var c := await _place(&"dining_chair", Vector3(0, 0, 3.0))
	var sitter := HumanBody.new()
	world.add_child(sitter)
	sitter.set_pose(&"sit_back")
	await physics_frames(10)
	check(c.sit(sitter), "a man sits in the dining chair")
	await physics_frames(60)
	check(not c.loose and _broken(c).is_empty(), "it holds him")
	c.leave()
	sitter.queue_free()
	c.queue_free()
	await physics_frames(2)
	var kicked := await _place(&"dining_chair", Vector3(6.0, 0, 3.0))
	var leg := _m(kicked, "foreleg_left")
	var kick := kicked.take_blow(leg, leg.global_position + Vector3(0, 0, 0.03), Vector3(0, 0, -48.0))
	await physics_frames(60)
	print("  kicked at a foreleg (48 N·s): %s, broken %s, loose %s" % [kick, _broken(kicked), kicked.loose])
	check(kick != &"", "a boot moves it or breaks the leg")
	for speed: float in [3.0, 6.0]:
		var here := Node3D.new()
		world.add_child(here)
		var p := PropKit.spawn(&"dining_chair")
		here.add_child(p)
		p.global_position = Vector3(-6.0, 0, 6.0)
		await physics_frames(5)
		var man := HumanBody.new()
		man.rng_seed = 7
		here.add_child(man)
		man.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(-6.0, 3, 6.0))
		await physics_frames(1)
		var pelvis := (man.parts[&"pelvis"] as Node3D).global_position
		man.global_position += Vector3(-6.0 - pelvis.x, 0.95 - pelvis.y, 6.0 - pelvis.z)
		man.go_limp()
		for rb: Variant in man.parts.values():
			(rb as RigidBody3D).linear_velocity = Vector3(0.0, -speed, 0.0)
		await physics_frames(150)
		WoodFracture.finish()
		var broke := _broken(p)
		print("  a man onto the dining chair at %.0f m/s: broke %s, went over %s" % [speed, broke, p.loose])
		if speed > 5.0:
			check(p.loose or not broke.is_empty(), "thrown down on it, it goes over or breaks")
		here.queue_free()
		await physics_frames(2)


## Every extra is in the plan, and every entry of the dressing (built or waiting) is a kit of its own at a place inside the building.
func test_the_plan_and_the_dressing_name_them() -> void:
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/props/building_plans/hotel.json"))
	var planned := {}
	for room: Dictionary in plan.rooms:
		for p: Dictionary in room.props:
			planned[StringName(p.get("kit", ""))] = true
	for id: StringName in ALL:
		check(planned.has(id), "%s is in the hotel's plan" % id)
	var dressing: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://experiments/building_lab/hotel/dressing.json"))
	var ids := {}
	for list: Variant in dressing.batches.values() + dressing.get("waiting", {}).values():
		if not list is Array:
			continue
		for e: Dictionary in PropDressing.expand(list):
			check(not ids.has(e.id), "%s: one place an id" % e.id)
			ids[e.id] = true
			check(not PropKit.definition(StringName(e.kit)).is_empty(), "%s: %s is in the kit" % [e.id, e.kit])
