extends SceneTree
# Store the deformed geometry in chest space for the offline contact pass.
# Run once with "baseline" and again after baking with "verify".
func _initialize():call_deferred("measure")

func block(file,buf):
	file.store_32(buf.size())
	file.store_buffer(buf)

func measure():
	var s=load("res://stage.tscn").instantiate()
	root.add_child(s)
	s.set_process(false)
	var base="baseline" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://work"))
	var file=FileAccess.open("res://work/"+("before" if base else "after")+".bin",FileAccess.WRITE)
	var skin=s.body.skin
	var a=s.body.mesh.surface_get_arrays(0)
	var pts=a[Mesh.ARRAY_VERTEX]
	var indices=a[Mesh.ARRAY_INDEX]
	var weights=a[Mesh.ARRAY_WEIGHTS]
	var bones=a[Mesh.ARRAY_BONES]
	var count=int(bones.size()/pts.size())
	var joint=[]
	for k in skin.get_bind_count():joint.append(s.sk.find_bone(s.fit.bind_names[k]))
	var referenced={}
	for k in indices:referenced[k]=true
	var subsets=[]
	for side in ["r","l"]:
		var map={}
		var used=PackedInt32Array()
		var facets=PackedInt32Array()
		for k in referenced:
			for j in count:
				var slot=k*count+j
				var tag=s.fit.bind_names[bones[slot]]
				if weights[slot]>.01 and (tag=="hand_"+side or (tag.begins_with("finger_") and ("_"+side+"_") in tag)):
					map[k]=used.size()
					used.append(k)
					break
		for i in range(0,indices.size(),3):
			if map.has(indices[i]) and map.has(indices[i+1]) and map.has(indices[i+2]):
				for j in 3:facets.append(map[indices[i+j]])
		print(side," hand vertices ",used.size()," faces ",facets.size()/3)
		subsets.append(used)
		block(file,facets.to_byte_array())
	block(file,s.shirt.idx.to_byte_array())
	block(file,s.shirt.loops[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].to_byte_array())
	for tick in range(0,301):
		s.pose(tick*s.DT,true)
		var inv=Transform3D(s.sk.get_bone_global_pose(s.ids.chest).basis*s.rest.chest.basis.inverse(),s.sk.get_bone_global_pose(s.ids.chest).origin).affine_inverse()
		var matrices=[]
		for k in joint.size():matrices.append(inv*s.sk.get_bone_global_pose(joint[k])*skin.get_bind_pose(k))
		for used in subsets:
			var hand=PackedVector3Array()
			for k in used:
				var p=Vector3.ZERO
				for j in count:
					var slot=k*count+j
					if weights[slot]>0.:p+=(matrices[bones[slot]]*pts[k])*weights[slot]
				hand.append(p)
			block(file,hand.to_byte_array())
		block(file,(inv*s.shirt.verts).to_byte_array())
		var cords=PackedVector3Array()
		var pearls=PackedVector3Array()
		for i in 5:
			cords.append_array(s.shirt.loops[i].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
			for item in s.shirt.pearls[i]:pearls.append(item.position)
		block(file,(inv*cords).to_byte_array())
		block(file,(inv*pearls).to_byte_array())
	file.close()
	print("DUMP PASS")
	quit()
