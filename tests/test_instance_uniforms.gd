extends TestCase
## The shader instance-variable buffer (#1260, InstanceUniforms): every instance whose material has
## an `instance uniform` takes 16 slots of a buffer the compatibility renderer caps at 4,096, so the
## drawn valley at night (596 window panes and 199 lamp chimneys, 12,832 slots) overflowed and lavapipe
## crashed. Instance uniforms are kept for the few things that change while drawn; a room must stay
## under 80 % of the buffer, so a dressing batch that would push it past fails here.

const Lab := preload("res://experiments/building_lab/lab.gd")

## The only shaders that may declare instance uniforms, and why: each is a handful at a time.
const ALLOWED := {
	"res://src/fire/flipbook.gdshaderinc": "a burning member's fire (FireFX, pooled)",
	"res://src/fire/fire_sheet.gdshader": "a burning member's fire (FireFX, pooled)",
	"res://src/fire/smoke_sheet.gdshader": "a smoke column, a few in the valley",
	"res://src/bodies/shaders/held_cloth.gdshader": "the sleeve in your hands",
	"res://src/props/playing_card.gdshader": "a single card in play (decks are MultiMesh custom data)",
}
const LIMIT := 0.8


func test_only_the_listed_shaders_have_instance_uniforms() -> void:
	var found := []
	for path in _shaders("res://src"):
		var f := FileAccess.open(path, FileAccess.READ)
		for line in f.get_as_text().split("\n"):
			var l := line.strip_edges()
			if not l.begins_with("//") and l.begins_with("instance uniform"):
				found.append(path)
				break
	for p: String in found:
		check(ALLOWED.has(p), "%s declares an instance uniform: 16 slots an instance it's on; use a shared material, vertex colour or MultiMesh custom data, or list it here with why (#1260)" % p)
	check(found.size() > 0, "the scan finds the fire's (%d)" % found.size())


func test_a_lamp_and_a_pane_take_no_slots() -> void:
	var lamp := OilLamp.new()
	add_child(lamp)
	await physics_frames(1)
	lamp.set_lit(true)
	var chimney := lamp._chimney
	check(InstanceUniforms.instance_shader(chimney) == null, "a lit lamp's chimney takes no slots")
	check(float((chimney.material_override as ShaderMaterial).get_shader_parameter(&"glow")) == 1.0, "lit, it glows")
	var lit_mat := chimney.material_override
	lamp.set_lit(false)
	var out: Variant = (chimney.material_override as ShaderMaterial).get_shader_parameter(&"glow")
	check(out == null or float(out) == 0.0, "out, it doesn't")
	lamp.set_lit(true)
	check(chimney.material_override == lit_mat, "every lit chimney like it shares one material")
	lamp.queue_free()
	var a := SashWindow.pane_material(Vector3(0.2, 0.3, 0.002))
	check(a == SashWindow.pane_material(Vector3(0.2, 0.3, 0.002)), "panes one size share a material")
	check(a != SashWindow.pane_material(Vector3(0.25, 0.3, 0.002)), "another size has its own")
	check(a.get_shader_parameter(&"half_size") == Vector3(0.2, 0.3, 0.002), "its dust measured from its own edges")


func test_saloon_b_stays_under_80_percent_of_the_buffer() -> void:
	Lab.spec_path = "res://config/buildings/saloon_b.json"
	var lab := Lab.new()
	add_child(lab)
	Lab.spec_path = ""
	await physics_frames(3)
	var c := InstanceUniforms.census(get_tree().root)
	var lamps := get_tree().get_nodes_in_group(&"oil_lamps").size()
	var panes := 0
	for mi in lab.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).material_override as ShaderMaterial
		if m and m.shader and m.shader.resource_path.ends_with("window_glass.gdshader"):
			panes += 1
	print("  saloon B: %d lamps, %d panes; %s" % [lamps, panes, InstanceUniforms.line(c)])
	check(panes > 20, "the room has its windows' panes to count (%d)" % panes)
	check(int(c.slots) <= int(InstanceUniforms.HARD_SLOTS * LIMIT),
			"saloon B uses %d of %d slots, over %d%% (%s)" % [c.slots, InstanceUniforms.HARD_SLOTS, int(LIMIT * 100), c.by])
	lab.queue_free()
	await physics_frames(2)


func _shaders(dir: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gdshader") or f.ends_with(".gdshaderinc"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_shaders(dir.path_join(d)))
	return out
