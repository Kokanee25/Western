extends SceneTree
func _initialize():call_deferred("check")
func key(scene,code):
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	scene._unhandled_input(e)
func check():
	var scene=load("res://stage.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	var ok=scene.cache!=null and scene.frame_ids==[0,1]
	key(scene,KEY_SPACE)
	key(scene,KEY_C)
	key(scene,KEY_RIGHT)
	ok=ok and scene.detail and scene.freeze and scene.frame_ids==[2,1]
	var cam=scene.cam.transform
	var move=InputEventMouseMotion.new()
	move.relative=Vector2(35,0)
	move.button_mask=MOUSE_BUTTON_MASK_LEFT
	scene._unhandled_input(move)
	ok=ok and scene.manual and scene.cam.transform!=cam
	var wheel=InputEventMouseButton.new()
	wheel.button_index=MOUSE_BUTTON_WHEEL_UP
	wheel.pressed=true
	scene._unhandled_input(wheel)
	ok=ok and scene.dist<2.6
	key(scene,KEY_C)
	key(scene,KEY_S)
	ok=ok and scene.slow and not scene.manual
	scene.pose(7.,0.)
	ok=ok and scene.frame_ids[0]==210
	key(scene,KEY_R)
	ok=ok and scene.frame_ids==[0,1] and scene.elapsed==0.
	print("CONTROLS PASS" if ok else "CONTROLS FAIL")
	quit(0 if ok else 1)
