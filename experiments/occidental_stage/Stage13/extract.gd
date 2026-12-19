extends SceneTree
# Export precisely the buffers and transforms used by Godot. No GLB writes.
var out
func _initialize():call_deferred("run")
func buf(b):
	out.store_32(b.size())
	out.store_buffer(b)
func run():
	var s=load("res://stage.tscn").instantiate()
	root.add_child(s)
	s.set_process(false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://work"))
	var subframe="midpoint" in OS.get_cmdline_user_args()
	out=FileAccess.open("res://work/midpoint.bin" if subframe else "res://work/poses.bin",FileAccess.WRITE)
	var cloth=[]
	for m in s.get_children():
		if not m is MeshInstance3D:continue
		var data=m.mesh.surface_get_arrays(0)
		buf(data[Mesh.ARRAY_VERTEX].to_byte_array())
		buf(data[Mesh.ARRAY_INDEX].to_byte_array())
		buf(data[Mesh.ARRAY_TEX_UV2].to_byte_array())
		print("COAT section ",data[Mesh.ARRAY_VERTEX].size())
	for tag in ["cloth_shirt","body_skin","cloth_vest"]:
		var m=s.rig.find_child(tag,true,false)
		var data=m.mesh.surface_get_arrays(0)
		for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_INDEX,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
			buf(data[slot].to_byte_array())
		var bindings=[]
		for k in m.skin.get_bind_count():
			var i=s.sk.find_bone(m.skin.get_bind_name(k))
			if i<0:i=m.skin.get_bind_bone(k)
			bindings.append([i,m.skin.get_bind_pose(k)])
		cloth.append(bindings)
	for tick in 211:
		s.pose((tick+(.5 if subframe and tick<210 else 0.))/30.,0. if tick==0 else 1./30.)
		var matrices=PackedVector3Array()
		for k in ["upper_r","lower_r","upper_l","lower_l","body_pose"]:
			var x=s.cut[0].get_shader_parameter(k)
			matrices.append_array([x.basis.x,x.basis.y,x.basis.z,x.origin])
		buf(matrices.to_byte_array())
		var points=PackedVector3Array()
		for key in ["right_shoulder","right_elbow","right_wrist","right_tip","left_shoulder","left_elbow","left_wrist","left_tip","pin","tail"]:
			points.append(s.cut[0].get_shader_parameter(key))
		buf(points.to_byte_array())
		for binds in cloth:
			var mat=PackedVector3Array()
			for b in binds:
				var x=s.sk.get_bone_global_pose(b[0])*b[1]
				mat.append_array([x.basis.x,x.basis.y,x.basis.z,x.origin])
			buf(mat.to_byte_array())
	out.close()
	print("POSES PASS")
	quit()
