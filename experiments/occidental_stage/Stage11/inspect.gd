extends SceneTree
func _initialize():call_deferred("go")
func go():
	for path in ["CoatReview32/Private/sean_metahuman_t1.glb","CoatReview33/C/Sack-T1.glb"]:
		var doc=GLTFDocument.new()
		var state=GLTFState.new()
		doc.append_from_file(OS.get_environment("USERPROFILE")+"/projects/"+path,state)
		var obj=doc.generate_scene(state)
		root.add_child(obj)
		var sk=obj.find_children("*","Skeleton3D",true,false)[0]
		print(path," ",sk.global_transform)
		for i in sk.get_bone_count():
			var tag=sk.get_bone_name(i)
			if not ("finger" in tag or tag.ends_with("_l")):print(tag," ",sk.get_bone_global_rest(i).origin)
		for m in obj.find_children("*","MeshInstance3D",true,false):
			print(m.name," ",m.mesh.get_surface_count()," ",m.get_aabb())
	quit()
