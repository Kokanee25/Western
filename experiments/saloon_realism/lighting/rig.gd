extends RefCounted
## Direct interventions on the settled light field, in the paused lab only.
## No changes to logical lamp state, clock, shared materials, grade or exposure.
const DAY := ["bounce", "fill", "windows"]
const EVENING := ["reach", "wick", "bar", "bar_falloff", "wheel", "wheel_falloff", "shade", "bar_shade"]
const PANS := ["base", "shade", "balanced"]
var groups := {"foot": [], "bar": [], "wheel": [], "near": [], "overhead": [],
		"bounce": [], "windows": [], "probe": []}
var edits: Array = []
var night_floor := 0.0


func collect(building: Node3D, room_data: Variant) -> void:
	for lamp: Node in building.get_tree().get_nodes_in_group(&"oil_lamps"):
		if not building.is_ancestor_of(lamp):
			continue
		var light := lamp.get(&"_light") as OmniLight3D
		if not light:
			continue
		var id := String(lamp.get_meta(&"dress_id", ""))
		var p := building.to_local((lamp as Node3D).global_position)
		if id.begins_with("foot_"):
			groups.foot.append(light)
		elif lamp.get_meta(&"on_bar", false):
			groups.bar.append(light)
			if absf(p.z - 9.65) < 0.05:
				groups.near.append(light)
		elif id == "hanging_lamp_5":
			groups.overhead.append(light)
		elif absf(p.y - 5.635) < 0.06 and Vector2(p.x, p.z).distance_to(Vector2(9.39, 9.14)) < 0.8:
			groups.wheel.append(light)
	if room_data == null:
		return
	for zone: Variant in room_data.zones:
		if is_instance_valid(zone.probe) and zone.probe.name == &"InteriorAmbient":
			groups.probe.append(zone.probe)
			night_floor = maxf(0.0, zone.night)
	for spot: SpotLight3D in room_data.day_spots:
		if is_instance_valid(spot) and spot.is_visible_in_tree():
			groups.bounce.append(spot)
	for opening: Dictionary in room_data.openings:
		var spot := opening.get("spot") as SpotLight3D
		if opening.kind == &"window" and spot and spot.is_visible_in_tree():
			groups.windows.append(spot)


func inventory() -> Dictionary:
	var info := {}
	for key: String in groups:
		var rows := []
		for node: Node in groups[key]:
			if node is ReflectionProbe:
				rows.append({"ambient": node.ambient_color_energy, "night": night_floor})
			elif node is OmniLight3D:
				rows.append({"reach": node.omni_range, "falloff": node.omni_attenuation,
						"energy": node.light_energy, "shadow": node.shadow_enabled, "lit": node.is_visible_in_tree()})
			else:
				rows.append({"energy": node.get(&"light_energy")})
		info[key] = rows
	return info


static func cases(at_hour: float) -> Array:
	var labels := ["base"]
	if at_hour >= 17.0:
		labels.append_array(EVENING)
	if at_hour < 18.0:
		labels.append_array(DAY)
	else:
		labels.append("night_fill")
	labels.append_array(["balanced", "restrained", "reset"])
	return labels


func _change(node: Node, field: StringName, value: Variant) -> void:
	edits.append([node, field, node.get(field), value])
	node.set(field, value)


func _scale(group: String, field: StringName, factor: float) -> void:
	for node: Node in groups[group]:
		_change(node, field, float(node.get(field)) * factor)


func _set_group(group: String, field: StringName, value: Variant) -> void:
	for node: Node in groups[group]:
		_change(node, field, value)


func apply(label: String, at_hour: float) -> int:
	assert(edits.is_empty())
	var combined := label in ["balanced", "restrained"]
	var bold := label == "balanced"
	if at_hour >= 17.0:
		if label == "reach" or combined:
			_scale("foot", &"omni_range", 0.43 if bold or not combined else 0.63)
		if label == "wick" or combined:
			_scale("foot", &"light_energy", 0.22 if bold or not combined else 0.45)
		if label == "bar" or combined:
			_scale("bar", &"light_energy", 0.30 if bold or not combined else 0.50)
		if label == "bar_falloff" or bold:
			_set_group("bar", &"omni_attenuation", 1.35)
		if label == "wheel" or combined:
			_scale("wheel", &"omni_range", 1.48 if bold or not combined else 1.30)
		if label == "wheel_falloff" or bold:
			_set_group("wheel", &"omni_attenuation", 1.55)
		if label == "shade" or combined:
			_set_group("overhead", &"shadow_enabled", true)
		if label == "bar_shade" or bold:
			_set_group("near", &"shadow_enabled", true)
	if at_hour < 18.0:
		if label == "bounce" or combined:
			_scale("bounce", &"light_energy", 1.75 if bold or not combined else 1.35)
		if label == "windows" or bold:
			_scale("windows", &"light_energy", 0.72)
		if label == "fill" or combined:
			for probe: ReflectionProbe in groups.probe:
				var daylight := maxf(0.0, probe.ambient_color_energy - night_floor)
				_change(probe, &"ambient_color_energy", night_floor + daylight * (0.60 if bold or not combined else 0.82))
	elif label == "night_fill" or combined:
		_scale("probe", &"ambient_color_energy", 1.70 if bold or not combined else 1.30)
	return edits.size()


func held() -> bool:
	for edit: Array in edits:
		var value: Variant = edit[0].get(edit[1])
		if typeof(value) == TYPE_BOOL:
			if value != edit[3]:
				return false
		elif not is_equal_approx(value, edit[3]):
			return false
	return true


func restore() -> void:
	for i in range(edits.size() - 1, -1, -1):
		var edit: Array = edits[i]
		edit[0].set(edit[1], edit[2])
	edits.clear()
