extends SceneTree

func _initialize():
	call_deferred("exercise")

func press(scene, code):
	var key=InputEventKey.new()
	key.pressed=true
	key.keycode=code
	scene._unhandled_key_input(key)

func exercise():
	var scene=load("res://stage.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	press(scene,KEY_G)
	press(scene,KEY_SPACE)
	var initial=scene.cam.transform
	var cloth=scene.glove.points.duplicate()
	var motion=InputEventMouseMotion.new()
	motion.relative=Vector2(60,-12)
	motion.button_mask=MOUSE_BUTTON_MASK_LEFT
	scene._unhandled_input(motion)
	var ok=scene.paused and scene.view==5 and initial!=scene.cam.transform
	var wheel=InputEventMouseButton.new()
	wheel.pressed=true
	wheel.button_index=MOUSE_BUTTON_WHEEL_UP
	var distance=scene.radius
	scene._unhandled_input(wheel)
	ok=ok and scene.radius<distance and scene.glove.points==cloth
	press(scene,KEY_RIGHT)
	press(scene,KEY_RIGHT)
	ok=ok and scene.tick==2 and scene.paused and scene.last_pose>0.
	press(scene,KEY_C)
	press(scene,KEY_R)
	ok=ok and scene.view==0 and scene.tick==0 and not scene.paused
	print("ORBIT AND STEP PASS" if ok else "ORBIT AND STEP FAIL")
	quit(0 if ok else 1)
