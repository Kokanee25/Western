extends TestCase
func test_probe() -> void:
	var world := Node3D.new()
	add_child(world)
	var cam := Camera3D.new()
	world.add_child(cam)
	var w := ShaderWarmup.new()
	world.add_child(w)
	w.global_position = Vector3(0, 0, -2)
	w.build(world, cam)
	await process_frames(1)
	var warm := ShaderWarmup.draw_keys(world)
	var hit := Node3D.new()
	add_child(hit)
	ImpactEffects.burst(hit, Vector3.ZERO, Vector3.UP, Color(0.62, 0.5, 0.36), 10, 2.5, 0.045)
	await process_frames(1)
	for k in ShaderWarmup.draw_keys(hit):
		print("HIT ", k, " warmed=", warm.has(k))
	for k in warm:
		if k.begins_with("GPUParticles3D|BoxMesh"):
			print("WARM ", k)
	var a := ImpactEffects._mat(Color.RED)
	var b := ImpactEffects._mat(Color.BLUE)
	for p: Dictionary in a.get_property_list():
		if int(p.usage) & PROPERTY_USAGE_STORAGE and str(a.get(p.name)) != str(b.get(p.name)):
			print("DIFF ", p.name, " ", p.type)
	world.queue_free()
	hit.queue_free()
