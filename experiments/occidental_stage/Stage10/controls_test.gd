extends SceneTree

func _initialize():
	call_deferred("exercise")

func press(scene,code):
	var key=InputEventKey.new()
	key.pressed=true
	key.keycode=code
	scene._unhandled_key_input(key)

func exercise():
	var scene=load("res://stage.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	var ok=not scene.auto_next and not scene.pull and scene.shirt.pearls.size()==5
	var cord=scene.shirt.loops[0]
	ok=ok and scene.shirt.loops.size()==5 and cord.mesh.get_surface_count()==1
	var first=scene.shirt.pearls[0][0]
	press(scene,KEY_2)
	ok=ok and scene.pull and not scene.auto_next and not is_instance_valid(first) and not is_instance_valid(cord)
	press(scene,KEY_SPACE)
	press(scene,KEY_RIGHT)
	press(scene,KEY_RIGHT)
	ok=ok and scene.tick==2 and scene.frozen and scene.moment>0.
	var cloth=scene.shirt.verts.duplicate()
	var view=scene.cam.transform
	var motion=InputEventMouseMotion.new()
	motion.relative=Vector2(50,-16)
	motion.button_mask=MOUSE_BUTTON_MASK_LEFT
	scene._unhandled_input(motion)
	ok=ok and scene.manual and view!=scene.cam.transform
	var wheel=InputEventMouseButton.new()
	wheel.pressed=true
	wheel.button_index=MOUSE_BUTTON_WHEEL_UP
	scene._unhandled_input(wheel)
	ok=ok and scene.zoom<1. and cloth==scene.shirt.verts
	press(scene,KEY_C)
	ok=ok and scene.detail and not scene.manual
	press(scene,KEY_S)
	press(scene,KEY_R)
	ok=ok and scene.slow and not scene.frozen and scene.tick==0 and scene.pull
	press(scene,KEY_1)
	ok=ok and not scene.pull and not scene.auto_next and scene.shirt.pearls.size()==5
	press(scene,KEY_A)
	scene.tick=scene.frames+1
	scene.elapsed=scene.frames*scene.DT+1.
	scene._process(0.)
	ok=ok and scene.auto_next and scene.pull and scene.tick==0
	print("CONTROLS PASS" if ok else "CONTROLS FAIL")
	quit(0 if ok else 1)
