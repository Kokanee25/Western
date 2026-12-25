extends RefCounted
## Temporary material overrides on existing saloon draw nodes. Keep the scan shader's
## vertex code, samplers, nails, damage layers, in-game traffic and board coordinates.
const WOOD := "res://src/render/scan_wood.gdshader"
const GLASS := "res://src/props/bottle_glass.gdshader"
const CHIMNEY := "res://src/props/chimney_glass.gdshader"
const ROOT := "res://experiments/saloon_realism/variant/"
var programs := {}
var materials := {}
var edits: Array = []
var detached: Array = []
var counts := {}
var faults: Array[String] = []


func _patch(original: ShaderMaterial, group: String, anchor: String, fragment: String) -> ShaderMaterial:
	var key := [original, group]
	if materials.has(key):
		return materials[key]
	var source := original.shader.code
	if source.count(anchor) != 1:
		faults.append("Unexpected shader interface " + group)
		return original
	var program_key := [original.shader, group]
	if not programs.has(program_key):
		var program := Shader.new()
		program.code = source.replace(anchor, fragment + "\n" + anchor)
		programs[program_key] = program
	var mat := ShaderMaterial.new()
	mat.shader = programs[program_key]
	mat.render_priority = original.render_priority
	for u: Dictionary in original.shader.get_shader_uniform_list():
		var value: Variant = original.get_shader_parameter(u.name)
		if value != null:
			mat.set_shader_parameter(u.name, value)
	materials[key] = mat
	return mat


func _put(node: GeometryInstance3D, material: Material, group: String) -> void:
	if material == null or node.material_override == material:
		return
	edits.append([node, node.material_override, material])
	node.material_override = material
	counts[group] = int(counts.get(group, 0)) + 1


func timber(building: Node3D) -> void:
	# Internal draw nodes include both mesh batches and instanced boards.
	var draws: Array = building.get("_batches").values()
	for part: Node in building.get("kit_props"):
		if is_instance_valid(part) and part.get("kit_id") in [&"bar", &"back_bar"]:
			draws.append_array(part.get("_batches").values())
	for draw: GeometryInstance3D in draws:
		if not is_instance_valid(draw) or not draw.is_visible_in_tree():
			continue
		var mat := draw.material_override as ShaderMaterial
		if mat and mat.shader and mat.shader.resource_path == WOOD:
			_put(draw, wood_finish(mat), "timber")


func wood_finish(original: ShaderMaterial) -> ShaderMaterial:
	# Work in metres. Filter the rubbed arris by its projected footprint so it
	# does not become a bright line at a distance. The bar has its own finish.
	return _patch(original, "timber", "// The wear context's masks in false colour", """
	float sc_px = max(fwidth(v_m.y), 0.0002);
	float sc_d = 0.5 * v_width * max(0.0, 1.0 - abs(v_across));
	float sc_edge = 1.0 - smoothstep(0.0008, 0.004 + sc_px, sc_d);
	float sc_end = min(abs(v_m.x), abs(v_length - v_m.x));
	float sc_joint = 1.0 - smoothstep(0.0, 0.009 + sc_px, min(sc_end, sc_d));
	float sc_bar = float(abs(v_role - 1.0) < 0.1 || abs(v_role - 7.0) < 0.1);
	float sc_signal = texture(big_noise, vec2(v_m.x * 0.9 + v_seed, v_m.y * 6.0)).r;
	float sc_field = texture(big_noise, v_world.xz * 0.53 + v_world.y * vec2(0.14,0.41)).r;
	float sc_hand = max(max(ugloss, urub), max(fwear, tr));
	float sc_grain = dot(texture(albedo_a, uva).rgb - texture(albedo_a, uva, 2.6).rgb, vec3(0.64));
	float sc_pore = clamp(sc_grain, -0.19, 0.17);
	if (!raw_cut && nail < 0.5 && pcov < 0.35 && face < 0.5) {
		float sc_knock = smoothstep(0.32, 0.68, sc_signal + 0.25 * sc_hand);
		float sc_rub = sc_edge * sc_knock * (1.0 - smoothstep(0.005, 0.024, sc_px));
		float sc_age = clamp((sc_field - 0.5) * 0.40 + (v_seed - 0.5) * 0.19, -0.22, 0.21);
		vec3 sc_oil = mix(vec3(0.96,0.92,0.89), vec3(0.84,0.73,0.62), sc_bar);
		ALBEDO *= sc_oil * (1.0 + sc_age + sc_pore * (1.05 + sc_bar));
		ALBEDO *= 1.0 - sc_joint * (1.0 - sc_knock) * 0.40;
		ALBEDO = clamp(mix(ALBEDO, ALBEDO * vec3(1.35,1.24,1.11) + vec3(0.033,0.016,0.006), sc_rub), 0.0, 1.0);
		ROUGHNESS = clamp(ROUGHNESS + 0.09 * (sc_signal - 0.5) - 0.11 * sc_hand - 0.09 * sc_bar + 0.16 * sc_rub, 0.28, 0.97);
		NORMAL_MAP.xy = clamp((NORMAL_MAP.xy - 0.5) * (1.17 + 0.16 * sc_bar) + 0.5, vec2(0.02), vec2(0.98));
		CLEARCOAT *= 1.0 - 0.6 * sc_rub;
	}
	""")


func held() -> bool:
	for e: Array in edits:
		if not is_instance_valid(e[0]) or e[0].material_override != e[2]:
			return false
	return true


func restore() -> void:
	for i in range(edits.size() - 1, -1, -1):
		var e: Array = edits[i]
		if not is_instance_valid(e[0]):
			faults.append("Lost draw node")
			continue
		e[0].material_override = e[1]
		if e[0].material_override != e[1]:
			faults.append("Restore failed")
	edits.clear()
	counts.clear()


func isolate(building: Node3D) -> void:
	# Let just these intact props draw their own batches. A cell can contain
	# neighbours outside the saloon. No override may ever land on a shared cell.
	for part: Node in building.get("kit_props"):
		if is_instance_valid(part) and part.get("kit_id") in [&"chair", &"card_table", &"bar", &"bar_stool"]:
			_separate(part)
	for part: Node in building.get_tree().get_nodes_in_group(&"glass_props"):
		if building.is_ancestor_of(part) and String(part.get("kit_id")).contains("lamp"):
			_separate(part)


func _separate(part: Node) -> void:
	var batch: Variant = part.get("_prop_batch")
	if is_instance_valid(batch) and batch.has(part):
		batch.leave(part)
		detached.append([batch, part])


func reunite() -> void:
	for entry: Array in detached:
		if is_instance_valid(entry[0]) and is_instance_valid(entry[1]):
			entry[0].join(entry[1])
			if not entry[0].has(entry[1]):
				faults.append("Prop batch restoration")
	detached.clear()


func joinery(kind: String, felt: bool) -> ShaderMaterial:
	var key := [kind, felt]
	if not materials.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = load(ROOT + "joinery.gdshader")
		var oak := "res://assets/textures/scans/oak_veneer_01/"
		mat.set_shader_parameter("oak", load(oak + "albedo.jpg"))
		mat.set_shader_parameter("oak_rough", load(oak + "rough.jpg"))
		mat.set_shader_parameter("baize", felt)
		mat.set_shader_parameter("table", kind == "card_table")
		materials[key] = mat
	return materials[key]


func furniture(building: Node3D) -> void:
	for part: Node in building.get("kit_props"):
		if not is_instance_valid(part) or not part.get("kit_id") in [&"chair", &"card_table"]:
			continue
		for draw: MeshInstance3D in part.call("batch_nodes"):
			if not draw.is_visible_in_tree() or not draw.material_override:
				continue
			var name := draw.material_override.resource_name
			if name in ["dark_wood", "mid_wood", "felt"]:
				var kind := String(part.get("kit_id"))
				_put(draw, joinery(kind, name == "felt"), "baize" if name == "felt" else kind)


func glass_finish(original: ShaderMaterial) -> ShaderMaterial:
	# Preserve two-sided glass and the original variant tint. The thicker wall at
	# grazing angles absorbs more light. Keep the middle optically clear.
	return _patch(original, "glass", "METALLIC = 0.0;", """
	float sc_f = pow(1.0 - facing, 4.0);
	vec3 sc_body = pow(max(tint.rgb, vec3(0.025)), vec3(1.0 + 1.8 * rim));
	ALBEDO = mix(sc_body, vec3(0.82,0.87,0.81), 0.65 * sc_f);
	ALPHA = clamp(tint.a * 0.78 + (1.0 - tint.a * 0.78) * (0.57 * rim + 0.43 * sc_f), 0.06, 1.0);
	ROUGHNESS = 0.092 + 0.038 * rim;
	SPECULAR = 0.54;
	""")


func chimney_finish(original: ShaderMaterial) -> ShaderMaterial:
	# Both sides of the chimney draw. Keep most of each wall clear and narrow
	# the luminous area towards the wick. Keep the real glow switch, flame
	# height, bloom controls and the unlit material's response.
	return _patch(original, "chimney", "ALPHA = mix(0.16", """
	float sc_height = clamp((off.y + 0.016) / 0.048, 0.0, 1.0);
	float sc_width = mix(0.0125, 0.0038, sc_height);
	float sc_radius = length(off.xz) / sc_width;
	float sc_wick = exp(-sc_radius * sc_radius - pow(abs(off.y) / 0.023, 2.0));
	float sc_halo = sqrt(flame);
	float sc_fresnel = edge * rim;
	float sc_glint = pow(max(0.0, 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)))), 6.0);
	vec3 sc_amber = vec3(0.90, 0.39, 0.10) * (0.29 + 0.85 * heat + sc_halo);
	vec3 sc_reflect = vec3(0.94, 0.81, 0.56) * (0.13 * sc_fresnel + 1.2 * sc_glint);
	vec3 sc_core = vec3(1.0, 0.76, 0.39) * sc_wick * (2.0 + bloom * 2.1);
	ALBEDO = mix(clear, sc_amber + sc_reflect + sc_core, glow);
	lit_alpha = 0.027 + 0.078 * heat + 0.23 * sc_halo + 1.4 * sc_wick + 0.48 * sc_fresnel + 0.32 * sc_glint;
	""")


func _metal(draw: MeshInstance3D) -> void:
	var src := draw.material_override
	if not src or not draw.is_visible_in_tree():
		return
	if src is ShaderMaterial:
		var sm := src as ShaderMaterial
		if sm.shader and sm.shader.resource_path == GLASS:
			_put(draw, glass_finish(sm), "glass")
		elif sm.shader and sm.shader.resource_path == CHIMNEY:
			_put(draw, chimney_finish(sm), "chimney")
		elif src.resource_name in ["brass", "lamp_brass"]:
			var m := sm.duplicate() as ShaderMaterial
			m.set_shader_parameter("metallic", 0.68)
			m.set_shader_parameter("roughness", 0.32)
			_put(draw, m, "brass")
	elif src is StandardMaterial3D and src.resource_name in ["pbr_hanging_lamp", "pbr_bar_rails", "pbr_wall_lamp", "pbr_table_lamp"]:
		# Retain the baked ORM channels. Lift the darks of the oxidised brass
		# with a little diffuse response, keeping the highlights narrow.
		var m := src.duplicate() as StandardMaterial3D
		m.metallic *= 0.77
		m.roughness *= 0.76
		m.albedo_color *= Color(0.94, 0.85, 0.71)
		_put(draw, m, "brass")


func fittings(building: Node3D) -> void:
	for lamp: Node in building.get_tree().get_nodes_in_group(&"oil_lamps"):
		if building.is_ancestor_of(lamp) and lamp.get("show_mesh"):
			for draw: MeshInstance3D in lamp.find_children("*", "MeshInstance3D", true, false):
				_metal(draw)
	for part: Node in building.get_tree().get_nodes_in_group(&"glass_props"):
		if building.is_ancestor_of(part):
			for draw: MeshInstance3D in part.call("batch_nodes"):
				_metal(draw)
	for part: Node in building.get("kit_props"):
		if is_instance_valid(part) and part.get("kit_id") in [&"bar", &"bar_stool"]:
			for draw: MeshInstance3D in part.call("batch_nodes"):
				_metal(draw)
