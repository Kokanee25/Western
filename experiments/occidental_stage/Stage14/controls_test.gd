extends SceneTree

func _initialize():
	call_deferred("exercise")

func press(scene,code):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=code
	scene._unhandled_input(event)

func exercise():
	var scene=load("res://stage.tscn").instantiate()
	root.add_child(scene)
	press(scene,KEY_SPACE)
	scene._process(.09)
	var ok=scene.paused and scene.frame==0
	press(scene,KEY_RIGHT)
	press(scene,KEY_C)
	press(scene,KEY_I)
	press(scene,KEY_S)
	ok=ok and scene.frame==1 and scene.state_label.visible and scene.detail and scene.slow
	press(scene,KEY_S)
	press(scene,KEY_SPACE)
	for i in 132:scene._process(.083)
	var first=scene.sheet
	var held=first.mesh
	var count=first.ticks
	ok=ok and scene.frame==300 and first.pos.is_empty() and not scene.is_processing()
	press(scene,KEY_C)
	press(scene,KEY_RIGHT)
	scene._process(.08)
	ok=ok and not scene.detail and first.mesh==held and first.ticks==count
	press(scene,KEY_R)
	ok=ok and not is_instance_valid(first) and scene.is_processing() and scene.sheet.ticks==0 and scene.frame==0
	press(scene,KEY_I)
	for i in 132:scene._process(.083)
	ok=ok and scene.sheet.ticks==count and scene.sheet.pos.is_empty() and not scene.state_label.visible
	print("Buttons and clock ",ok)
	var a=scene.sheet.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var b=held.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var delta=0.
	for i in a.size():delta=maxf(delta,a[i].distance_to(b[i]))
	print("Replay maximum displacement in mm ",delta*1000.)
	ok=ok and a==b
	print("Controls, static hold and replay geometry ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
