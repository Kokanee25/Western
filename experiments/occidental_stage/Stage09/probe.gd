extends SceneTree
func _initialize():call_deferred("test")
func test():
	var s=load("res://stage.tscn").instantiate()
	root.add_child(s)
	s.set_process(false)
	s.pose(1.23,true)
	for side in ["r","l"]:
		var wrist=s.sk.get_bone_global_pose(s.ids["hand_"+side])
		print(side," ",wrist," palm ",s.fit.palm[side])
		for finger in ["index","middle","ring","little","thumb"]:
			var row=[]
			for seg in 3:
				var tag="finger_"+finger+"_"+side+"_"+str(seg)
				var p=s.sk.get_bone_global_pose(s.ids[tag])
				row.append(((p.origin-s.shirt.pearls[0][1].position)*1000.).round())
			print(finger,row)
	quit()
