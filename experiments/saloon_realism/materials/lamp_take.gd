extends "res://experiments/saloon_realism/materials/take.gd"
## Paused comparison only. Shares the dressed run 560 setup, leaves all
## game files in place and restores every draw before unpausing the scene.
const Lamps := preload("res://experiments/saloon_realism/variant/lamps.gd")
var revision := Lamps.new()


func _apply_revision() -> void:
	for lamp: Node in b.get_tree().get_nodes_in_group(&"oil_lamps"):
		if not b.is_ancestor_of(lamp) or not lamp.get("show_mesh") or lamp.get("broken"):
			continue
		var model := lamp.get_node_or_null("Model") as Node3D
		if model and model.is_visible_in_tree():
			revision.install(model,&"oil_lamp",bool(lamp.get("lit")),lamp.get("_flame"))
	for part: Node in b.get_tree().get_nodes_in_group(&"glass_props"):
		if not b.is_ancestor_of(part) or part.get("broken"):
			continue
		var kind: StringName=part.get("kit_id")
		if not kind in Lamps.TYPES:
			continue
		var model := part.get("model") as Node3D
		if model and model.is_visible_in_tree():
			var chimney := model.get_node_or_null("Chimney") as MeshInstance3D
			if not chimney or not chimney.material_override is ShaderMaterial:
				faults.append("No controlled lamp glass for "+String(kind))
				continue
			var glass := chimney.material_override as ShaderMaterial
			var glow: Variant=glass.get_shader_parameter("glow")
			revision.install(model,kind,glow!=null and float(glow)>0.5)
	if "--handled" in OS.get_cmdline_user_args():
		revision.set_handled(true)
	if int(revision.counts.get(&"oil_lamp",0))<2:
		faults.append("Missing counter lamps")
	faults.append_array(revision.faults)


func _capture_series(key: String, h: float, view: Array) -> void:
	_look(view)
	await _settle(24)
	paused=true
	var light := Rig.new()
	light.collect(b,rl._rooms.get(b))
	var initial := light.inventory()
	var label := "balanced" if h==21.5 else ("wick" if h==17.6 else "base")
	var edits := light.apply(label,h)
	surface.isolate(b)
	await _draw(150 if h==12.0 else 40)
	var lit := light.inventory()
	var original := _signature()
	var pose := cam.global_transform
	var fov := cam.fov
	surface.timber(b)
	surface.furniture(b)
	surface.fittings(b)
	var tray := Deal.arrange(b)
	for mesh: MeshInstance3D in tray.find_children("*","MeshInstance3D",true,false):
		surface._metal(mesh)
	var row := {"lighting":label,"light_edits":edits,"states":{},"restored":false,
			"placed":tray.get_meta("placed"),"pieces":tray.get_meta("pieces")}
	row["handled"]="--handled" in OS.get_cmdline_user_args()
	report.views[key]=row
	var dressed := _signature()
	for state in ["dressed","lamps","reset"]:
		if state=="lamps":
			_apply_revision()
		if state=="reset":
			revision.restore()
		await _draw(36)
		var id: String=state+"--"+key
		_picture(id)
		row.states[state]=revision.counts.duplicate()
		if not surface.held() or not light.held() or light.inventory()!=lit:
			faults.append("Lamp setup drift "+id)
		if cam.global_transform!=pose or cam.fov!=fov or _signature()!=dressed:
			faults.append("Camera or physics drift "+id)
		if report.rosters[id]!=report.rosters["dressed--"+key]:
			faults.append("Cast drift "+id)
	surface.restore()
	tray.free()
	surface.reunite()
	await _draw(3)
	light.restore()
	row.restored=original==_signature() and initial==light.inventory() and surface.edits.is_empty() \
			and b.find_children("LampStudy05","Node3D",true,false).is_empty()
	if not row.restored:
		faults.append("Lamp reset "+key)
	paused=false
	say("Lamp trial %s %s restored=%s faults=%d" % [key,row.states.lamps,row.restored,faults.size()])
