extends TestCase
## The undertaker's props (#1181; tools/props/undertaker.py): each standing kit prop stands where it's put,
## weighs something and is handed out by name; the hung ones (tool rack, wreath, harness) are files with their
## nails; the lantern hangs by its hook and carries its light (#1474); the whole batch's bodies are counted (the
## valley is near Jolt's limit); the baked ones (#1474) find every part they draw.

const STANDING := [&"coffin_hex", &"coffin_hex_open", &"coffin_lid", &"coffin_rect", &"coffin_child", &"coffin_pine", &"trestles", &"trestles_short", &"bier",
		&"workbench", &"glue_pot", &"plank_stack", &"embalming_table", &"zinc_pail", &"cooling_board", &"sheeted_board",
		&"embalming_pump", &"carboy", &"fluids_shelf", &"shroud_shelf", &"ice_bin", &"corpse_cooler", &"coffin_rack",
		&"safety_coffin", &"posing_stand", &"posing_chair", &"hearse", &"sawdust_wet", &"sawdust_pale", &"rags", &"mop_pail",
		&"melt_sawdust", &"shavings", &"lids_leaning", &"flower_stand", &"mourning_card",
		&"price_board", &"linen_pile", &"coffin_half", &"boards_leaning", &"coffin_carcass",
		&"shavings_drift", &"saw_horse", &"broom", &"coffin_bench",
		&"candle_stand", &"settee", &"catalogue_stand", &"card_case", &"casket_open", &"floor_drain", &"plank_slide", &"coffin_hex_upright", &"coffin_rect_upright", &"coffin_pine_upright", &"trap_irons"]
const HUNG := [&"tool_rack", &"hair_wreath", &"crape_mirror", &"harness_rack", &"ice_tools", &"linen_shelf", &"handle_board", &"clamp_rack",
		&"drapes_drawn_wide", &"drapes_drawn_short", &"drapes_tied_wide", &"drapes_tied_narrow", &"crepe_swag", &"funeral_wreath",
		&"cellar_vent", &"water_pipe", &"trap_hoist"]
var world: Node3D


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20, 1, 20)
	cs.shape = box
	floor_body.add_child(cs)
	floor_body.position = Vector3(0, -0.5, 0)
	world.add_child(floor_body)


func after_each() -> void:
	world.queue_free()
	await physics_frames(2)


func test_each_standing_prop_stands_weighs_and_is_handed_out() -> void:
	for id: StringName in STANDING:
		var p := PropKit.spawn(id)
		world.add_child(p)
		await physics_frames(KitProp.SETTLE_FRAMES + 2)
		var st := p.settle()
		check(st.is_empty(), "%s stands: nothing breaks or falls (%s)" % [id, st.slice(0, 4)])
		check(not p.loose, "%s stands on its feet (footed %s, feet %d, members %d, c %s, hull %s)" % [id, p._footed, p._feet.size(), p.get_members().size(), p.centre_of_weight(), p.footprint()])
		check(p.mass() > 0.3, "%s weighs something (%.1f kg)" % [id, p.mass()])
		check(PropLibrary.spawn(id) is KitProp, "PropLibrary hands out %s by name" % id)
		p.queue_free()
		await physics_frames(2)


func test_the_hung_props_are_on_nails_and_their_files_load() -> void:
	for id: StringName in HUNG:
		var def := PropKit.definition(id)
		check(not def.is_empty() and def.members.size() > 0, "%s loads with members" % id)
		check(def.has("hangs") and not (def.hangs.nails as Array).is_empty(), "%s hangs on a nail" % id)
		# (#1794) A nail holds only what it goes through: one in front of the member (the drapes' pole
		# 10 cm off the wall) holds nothing, and the prop falls as it's placed.
		var p := PropKit.make(id)
		add_child(p)
		for n: Variant in def.get("hangs", {}).get("nails", []):
			var at := PropKit.vec(n)
			check(p.get_members().any(func(m: StructureMember) -> bool: return m.structure_aabb().grow(0.01).has_point(at)),
					"%s's nail at %s goes into a member" % [id, at])
		p.free()


func test_the_batch_is_few_bodies_and_every_look_is_known() -> void:
	var bodies := 0
	for id: StringName in STANDING + HUNG:
		var def := PropKit.definition(id)
		bodies += (def.members as Array).size()
		for m: Dictionary in def.members:
			var look := String(m.get("look", def.get("look", "")))
			check(not look.begins_with("prop:") or look.get_slice(":", 1) in [
					"iron", "plate_iron", "brass", "tin", "canvas", "leather", "hide_dark", "ebony", "straw", "burl", "ivory", "dark_wood", "mid_wood", "dung", "hide_pale", "hide", "mirror"],
					"%s.%s: look %s is one the kit knows" % [id, m.id, look])
	check(bodies < 520, "the batch is %d members, under 520 (the valley's room)" % bodies)


## #1794: a dressing's candle shows its lamp's own flame (`flame`) at its wick, lit day and night; the rest of a dressing
## lamp keeps its flame hidden (its prop draws its own).
func test_a_candle_shows_its_flame_at_its_wick() -> void:
	var placed := PropDressing.place(world, [
			{"id": "c", "kit": "candle_stand", "at": [0, 0, 0], "facing": 0, "light": 1.35, "flame": 0.5, "lit": [0, 24], "energy": 0.28, "reach": 2.2, "shadows": false},
			{"id": "l", "kit": "oil_lamp", "at": [2, 0, 0], "facing": 0, "light": 0.2}], 0.0)
	await physics_frames(2)
	var lamp := (placed.c as Node).find_child("Light", false, false) as OilLamp
	check(lamp != null and lamp.lit, "the candle has its light, lit (%s)" % lamp)
	var fl := lamp.get(&"_flame") as MeshInstance3D
	check(fl != null and fl.visible and absf(fl.scale.x - 0.5) < 0.001, "its flame is shown at half size")
	var wick := 1.35 + fl.position.y
	check(absf(wick - (1.22 + 0.3)) < 0.02, "the flame stands on the wick (%.3f)" % wick)
	var other := (placed.l as Node).find_child("Light", false, false) as OilLamp
	check(not (other.get(&"_flame") as MeshInstance3D).visible, "a lamp without `flame` keeps its own hidden")


func test_the_lantern_hangs_by_its_hook_and_burns_its_light() -> void:
	var def := PropKit.definition(&"iron_lantern")
	check(def.get("kind") == "shatters" and def.has("hangs") and def.hangs.has("hook"), "the lantern hangs by a hook (a GlassProp)")
	check(float(def.get("light_height", 0.0)) > 0.05, "it has a flame's height")
	var p := PropKit.make(&"iron_lantern")
	check(p is GlassProp, "it is made a GlassProp")
	world.add_child(p)
	await physics_frames(2)
	var chimney := p.find_child("Chimney", true, false) as MeshInstance3D
	check(chimney != null, "its glass globe is drawn from its model")
	# #1477: GlassProp lights only a part named Chimney (the globe was "Globe" and never glowed): a lamp given to it
	# takes this one as its chimney.
	check(chimney != null and p._chimney_mesh() == chimney, "its globe is the chimney its lamp lights")
	p.queue_free()


func test_the_baked_props_draw_every_part_from_their_models() -> void:
	# #1474: a member's mesh draw names a part its model has (a missing one would draw nothing); the hung ones too (#1503).
	for id: StringName in STANDING + HUNG:
		var def := PropKit.definition(id)
		for m: Dictionary in def.members:
			var draws: Array = [m.get("draw", {})]
			for d: Dictionary in m.get("dress", []):
				draws.append(d.get("draw", {}))
			for dr: Dictionary in draws:
				if String(dr.get("shape", "")) != "mesh":
					continue
				var path := "res://assets/props/models/%s.glb" % dr.model
				check(ResourceLoader.exists(path), "%s.%s: its model %s is there" % [id, m.id, dr.model])
				check(PropKit.model_part(String(dr.model), String(dr.part)) != null, "%s.%s: %s has the part %s" % [id, m.id, dr.model, dr.part])


func test_turned_members_are_drawn_where_they_stand() -> void:
	# #1477: a lathe draw is placed in the prop's space at its `at`; without one, U1's jars, bottles and carboys were drawn
	# round the prop's origin, under the floor (the critic's empty shelves). Each turned member's mesh sits on its member.
	for id: StringName in STANDING + HUNG:
		var def := PropKit.definition(id)
		var draws := 0
		for m: Dictionary in def.members:
			if String(m.get("draw", {}).get("shape", "")) == "lathe":
				draws += 1
		if draws == 0:
			continue
		var p := PropKit.spawn(id)
		world.add_child(p)
		for m: StructureMember in p.get_members():
			var mi := m.drawn_node() as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			var spec: Dictionary = {}
			for d: Dictionary in def.members:
				if "%s/%s" % [p.structure_id, d.id] == String(m.member_id):
					spec = d
			if String(spec.get("draw", {}).get("shape", "")) != "lathe" or spec.draw.has("rot"):
				continue
			var off := (mi.transform * mi.get_aabb()).get_center()
			check(off.length() < m.size.length(), "%s.%s is drawn on its member (its mesh %.2f m off)" % [id, spec.id, off.length()])
		p.queue_free()
		await physics_frames(1)


func test_the_ice_and_the_melt_are_see_through_and_the_bench_has_its_tools() -> void:
	# #1511 (U8): four rounds of an opaque block read "opaque boxes": each block is clear glass (its edges melted round) round
	# a milky core; the melt's water and its damp rim see-through (an opaque pool read "a decal"); the bench's tools baked
	# on its top (U1's were dress boxes in the prop's space at y 0.05: on the floor under it).
	var shells := 0
	for m: Dictionary in PropKit.definition(&"ice_bin").members:
		for d: Dictionary in m.get("dress", []):
			if String(d.get("look", "")) == "glass:ice_shell" and String(d.get("draw", {}).get("shape", "")) == "mesh":
				shells += 1
	check(shells == 5, "each of the five blocks is a clear glass block round its core (%d)" % shells)
	# #1517 (U9): the opaque core read "a bar of soap in glass": the core is glass too, milky, thinning at its outline.
	var milky := 0
	for m: Dictionary in PropKit.definition(&"ice_bin").members:
		if String(m.get("look", "")) == "glass:ice_milk" and String(m.get("draw", {}).get("shape", "")) == "mesh":
			milky += 1
	check(milky == 5, "each block's heart is milky glass, not an opaque core (%d)" % milky)
	check(PropModels.TINTED_GLASS_EDGE["ice_milk"] < 0.0, "the milky heart thins toward its outline, fading into the clear rim")
	# #1517: the half-made coffin draws its own fresh-planed box (coffin_pine's is the stock's).
	for m: Dictionary in PropKit.definition(&"coffin_half").members:
		var mdl := String(m.get("draw", {}).get("model", ""))
		check(mdl == "coffin_half", "the half-made coffin's %s is its own bake (%s)" % [m.get("id", "?"), mdl])
		check(PropKit.model_part("coffin_half", String(m.get("draw", {}).get("part", ""))) != null, "its part %s is in the bake" % m.get("id", "?"))
	var looks: Array = []
	for d: Dictionary in PropKit.definition(&"melt_sawdust").members[0].get("dress", []):
		looks.append(String(d.get("look", "")))
	check("glass:meltwater" in looks and "glass:damp" in looks, "the melt's water and its damp rim are see-through (%s)" % [looks])
	for part: String in ["Board", "Plane", "Square", "Mallet", "Offcuts"]:
		var mesh := PropKit.model_part("bench_tools", part)
		check(mesh != null and mesh.get_aabb().position.y > 0.85, "the bench's %s lies on its top (0.86), not under it" % part)
	# #1520: the tool rack is baked tools on the wall boards, not boxes drawn on a dark board ("a dark poster").
	var rack: Dictionary = PropKit.definition(&"tool_rack").members[0]
	check(String(rack.get("draw", {}).get("model", "")) == "tool_rack", "the tool rack's rail is its bake")
	for d: Dictionary in rack.get("dress", []):
		check(String(d.get("draw", {}).get("shape", "")) == "mesh", "the rack's %s is baked, not a drawn box" % d.get("draw", {}).get("part", "?"))
	var saws := PropKit.model_part("tool_rack", "Steel")
	check(saws != null and saws.get_aabb().size.y > 0.5, "its saws hang down the wall (%.2f m)" % (saws.get_aabb().size.y if saws else 0.0))
	# #1520: the carcass in the workroom's middle: its bottom and both sides, no foot yet, its own bake (#1552: its head on,
	# U12's critic read the open end "a crate frame").
	var carcass: Array = PropKit.definition(&"coffin_carcass").members
	check(carcass.size() == 6, "the carcass is its bottom, four side boards and its head (%d)" % carcass.size())
	# #1552: the bench's frame is its own bake (art's framing read "bark"), and a child's coffin stands on its top.
	for m: Dictionary in PropKit.definition(&"workbench").members:
		if String(m.get("id", "")) == "vise_jaw":
			continue   # the vise's jaw is the kit's oak
		check(String(m.get("draw", {}).get("model", "")) == "bench_tools", "the bench's %s is baked" % m.get("id", "?"))
	for d: Dictionary in PropKit.definition(&"coffin_bench").members[0].get("dress", []):
		check(PropKit.model_part("coffin_bench", String(d.get("draw", {}).get("part", ""))) != null, "the bench's coffin's %s is in its bake" % d.get("draw", {}).get("part", "?"))
	for m: Dictionary in carcass:
		check(PropKit.model_part("coffin_carcass", String(m.get("draw", {}).get("part", ""))) != null, "the carcass's %s is in its bake" % m.get("id", "?"))
