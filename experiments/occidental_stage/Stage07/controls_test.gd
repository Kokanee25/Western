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
	ok=ok and scene.view==6
	press(scene,KEY_C)
	ok=ok and scene.view==7
	press(scene,KEY_C)
	ok=ok and scene.view==0
	press(scene,KEY_P)
	ok=ok and scene.view==6 and scene.paused
	press(scene,KEY_T)
	ok=ok and scene.view==7 and scene.paused
	press(scene,KEY_C)
	var last=-1.
	for i in scene.clip_end+1:
		var time=scene.acting.action(i*scene.DT)
		ok=ok and time>=last-.000001 and (last<0. or time-last<=scene.DT+.000001)
		last=time
	ok=ok and absf(last-940.*scene.DT)<.000001 and scene.acting.shapes.size()==11
	var actor=scene.acting
	actor.expression(3.8,actor.action(3.8))
	ok=ok and actor.face.get_blend_shape_value(actor.shapes.smile)>.59
	actor.expression(.75,.75)
	ok=ok and actor.face.get_blend_shape_value(actor.shapes.blink_l)>.95
	actor.expression(0.,0.)
	ok=ok and actor.face.get_blend_shape_value(actor.shapes.blink_l)==0.
	press(scene,KEY_R)
	ok=ok and scene.view==0 and scene.tick==0 and not scene.paused
	print("ORBIT AND STEP PASS" if ok else "ORBIT AND STEP FAIL")
	quit(0 if ok else 1)
