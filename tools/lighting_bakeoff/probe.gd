extends SceneTree
## #1870: where the sun and moon stand in a building's own space by the hour, its lit lamps, its openings.
##   godot --headless --path . -s res://tools/lighting_bakeoff/probe.gd -- --lot=undertaker
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var lot := "undertaker"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lot="):
			lot = a.substr(6)
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.set_world(&"valley")
	load("res://src/world/valley_region.gd").set_from(lot + ",30")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 30:
		await physics_frame
	var valley: Node3D = main.find_child("Valley", true, false)
	var b: Node3D = valley.get(&"buildings").get(lot)
	var clock = valley.find_child("DayCycle", true, false)
	clock.set_physics_process(false)
	for h: float in []:
		clock.set_time(h)
		await process_frame
		var s: Vector3 = b.global_basis.inverse() * -clock.sun.global_basis.z
		var m: Vector3 = b.global_basis.inverse() * -clock.moon.global_basis.z
		print("PROBE %s h%.1f sun(e%.2f) light goes %s; moon(e%.3f) %s" % [lot, h, clock.sun.light_energy if clock.sun.visible else 0.0, s.snappedf(0.01), clock.moon.light_energy if clock.moon.visible else 0.0, m.snappedf(0.01)])
	clock.set_time(21.5 if lot == "saloon" else 14.0)
	await process_frame
	for n in b.find_children("*", "OilLamp", true, false):
		print("PROBE lamp %s lit %s at %s energy %.2f reach %.1f shadows %s" % [n.get_parent().name, n.shines(), b.to_local(n.light_position()).snappedf(0.01), n.energy, n.light_range, n.casts_shadows])
	# The +x wall (the alley's, the side street's): how much of it the sun or moon reaches, by the hour, along it.
	var space: PhysicsDirectSpaceState3D = b.get_world_3d().direct_space_state
	for h: float in [13, 14, 15, 16, 17, 0, 1, 2, 3, 4]:
		clock.set_time(h)
		await process_frame
		var src = clock.sun if h > 6.0 else clock.moon
		var l: Vector3 = -src.global_basis.z
		var row := ""
		for y: float in [1.5, 2.5, 3.5, 6.5]:
			for z: float in [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.9, 11.0]:
				var p: Vector3 = b.to_global(Vector3(b.width + 0.35, y, z))
				var q := PhysicsRayQueryParameters3D.create(p, p - l * 60.0)
				row += "." if space.intersect_ray(q).is_empty() else "#"
			row += " "
		var lit := 0
		for n in b.find_children("*", "OilLamp", true, false):
			if n.shines():
				lit += 1
		print("PROBE %s h%.1f +x wall reached (y 1.5 2.5 3.5 6.5; z 1..6 7.9 11): %s lamps lit %d" % [lot, h, row, lit])
	print("PROBE members %d; structures %d; people %d" % [b.get_members().size(), get_nodes_in_group(&"structures").size(), get_nodes_in_group(&"people").size()])
	quit()
