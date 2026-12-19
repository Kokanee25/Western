extends "rig.gd"
var cut=[]
var cache
var buffers=[null,null]
var frame_ids=[-1,-1]
var detail=false
var reference=false
var extract=false
var legacy_motion=false
var prior=false
const BYTE_COUNT=19210*12

func show_frame(t):
	if not cache:return
	var sample=clampf(t*30.,0.,LAST)
	var frame=floori(sample)
	for k in 2:
		var idx=mini(LAST,frame+k)
		var slot=idx%2
		if frame_ids[slot]!=idx:
			cache.seek(idx*BYTE_COUNT)
			var packed=cache.get_buffer(BYTE_COUNT)
			packed.resize(256*76*12)
			var image=Image.create_from_data(256,76,false,Image.FORMAT_RGBF,packed)
			if buffers[slot]==null:buffers[slot]=ImageTexture.create_from_image(image)
			else:buffers[slot].update(image)
			frame_ids[slot]=idx
		uniform_value("first_frame" if k==0 else "next_frame",buffers[slot])
	uniform_value("phase",sample-frame)

var theatre=preload("theatre.gd").new()
var elapsed=0.
var freeze=false
var slow=false
var manual=false
var orbit=0.
var dist=2.60
var pin=Vector3.ZERO
var tail=Vector3.ZERO
var velocity=Vector3.ZERO
var finite=true
var worst=0.
var coat_count=0
const LAST=210
const DURATION=7.

func model(path):
	var doc=GLTFDocument.new()
	var state=GLTFState.new()
	var asset=OS.get_environment("USERPROFILE")+"/projects/"+path
	var local=ProjectSettings.globalize_path("res://assets/"+path.get_file())
	if FileAccess.file_exists(local):asset=local
	if doc.append_from_file(asset,state)!=OK:return null
	var m=doc.generate_scene(state)
	add_child(m)
	return m

func dress(src,coat_sk):
	var a=src.mesh.surface_get_arrays(0)
	var pos=a[Mesh.ARRAY_VERTEX]
	var joint=a[Mesh.ARRAY_BONES]
	var weight=a[Mesh.ARRAY_WEIGHTS]
	var f=int(weight.size()/pos.size())
	var type=[]
	for k in src.skin.get_bind_count():
		var name=String(src.skin.get_bind_name(k))
		if name=="":name=coat_sk.get_bone_name(src.skin.get_bind_bone(k))
		var arm="arm" in name or "hand" in name
		type.append(Vector2(float(arm),float("forearm" in name or "hand" in name)))
	var uv=PackedVector2Array()
	for k in pos.size():
		var w=Vector2.ZERO
		for j in f:w+=type[joint[k*f+j]]*weight[k*f+j]
		uv.append(Vector2(clampf(w.x,0.,1.),w.y/maxf(.001,w.x)))
	a[Mesh.ARRAY_TEX_UV2]=uv
	a[Mesh.ARRAY_BONES]=null
	a[Mesh.ARRAY_WEIGHTS]=null
	var piece=MeshInstance3D.new()
	piece.mesh=ArrayMesh.new()
	piece.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	piece.extra_cull_margin=3.
	add_child(piece)
	var old=src.get_active_material(0)
	var mat=ShaderMaterial.new()
	mat.shader=preload("walnut.gdshader") if reference else preload("folds.gdshader")
	if not reference:mat.set_shader_parameter("base_vertex",coat_count)
	mat.set_shader_parameter("dye",old.albedo_color)
	mat.set_shader_parameter("nap",.79 if pos.size()>5000 else .50)
	if old.albedo_texture:mat.set_shader_parameter("wool",old.albedo_texture)
	piece.material_override=mat
	cut.append(mat)
	coat_count+=pos.size()
	print(src.name," vertices ",pos.size()," color ",old.albedo_color)

func _ready():
	var args=OS.get_cmdline_user_args()
	extract="export" in args
	prior="prior" in args
	detail="detail" in args
	reference=extract or "legacy" in args
	legacy_motion="legacy" in args
	if not reference:
		cache=FileAccess.open(ProjectSettings.globalize_path("res://../Stage12/wool.bin") if prior else "res://wool.bin",FileAccess.READ)
		if not cache or cache.get_length()!=BYTE_COUNT*(LAST+1):
			push_error("Missing jacket motion. Run Bake.ps1 in Stage13.")
			get_tree().quit(1)
			return
	rig=model("CoatReview32/Private/sean_metahuman_t1.glb")
	var coat=model("CoatReview33/C/Sack-T1.glb")
	if not rig or not coat:
		push_error("Expected sean_metahuman_t1.glb and Sack-T1.glb in assets or the original review folders")
		get_tree().quit(1)
		return
	sk=rig.find_children("*","Skeleton3D",true,false)[0]
	var other=coat.find_children("*","Skeleton3D",true,false)[0]
	for i in sk.get_bone_count():
		var tag=sk.get_bone_name(i)
		ids[tag]=i
		rest[tag]=sk.get_bone_global_rest(i)
		if other.find_bone(tag)<0 or not other.get_bone_global_rest(other.find_bone(tag)).is_equal_approx(rest[tag]):
			push_error("Bind mismatch "+tag)
			get_tree().quit(1)
			return
	print("Matched binds ",ids.size())
	for side in ["r","l"]:
		fit.palm[side]=(rest["finger_middle_"+side+"_0"].origin-rest["hand_"+side].origin).normalized()
		fit.lengths["upper_arm_"+side]=rest["upper_arm_"+side].origin.distance_to(rest["forearm_"+side].origin)
		fit.lengths["forearm_"+side]=rest["forearm_"+side].origin.distance_to(rest["hand_"+side].origin)
	for m in rig.find_children("*","MeshInstance3D",true,false):
		var mat=m.get_active_material(0)
		if m.name=="cloth_hair":m.visible=false
		if "hair_" in mat.resource_name or "lashes" in mat.resource_name:
			mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			mat.alpha_scissor_threshold=.35
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.metallic_specular=.23
		if m.name=="cloth_trousers":
			# Add ease at the hip, tapering to zero before the knee.
			var ar=m.mesh.surface_get_arrays(0)
			var points=ar[Mesh.ARRAY_VERTEX]
			for k in points.size():
				var hip=f(.56,.82,points[k].y)*(1.-f(.91,1.04,points[k].y))
				points[k].x*=1.+.062*hip
				points[k].z*=1.+.044*hip
			ar[Mesh.ARRAY_VERTEX]=points
			var copy=ArrayMesh.new()
			copy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
			copy.surface_set_material(0,mat)
			m.mesh=copy
	for m in coat.find_children("*","MeshInstance3D",true,false):dress(m,other)
	coat.free()
	add_child(cam)
	add_child(theatre)
	theatre.build(cam)
	for node in theatre.get_children():
		if node is SpotLight3D:node.light_energy=1.22
	if "film" in args or "sample" in args or "test" in args:
		set_process(false)
		call_deferred("capture")
	else:pose(0.,0.)

func uniform_value(tag,val):
	if not reference and tag not in ["first_frame","next_frame","phase"]:return
	for mat in cut:mat.set_shader_parameter(tag,val)

func pose(t,dt):
	show_frame(t)
	var turn=f(1.72,3.19,t)-f(4.63,6.3,t)
	var root=rest.chest.origin
	var rot=Basis(Vector3.UP,-.21*turn+.048*sin(1.87*t))*Basis(Vector3.RIGHT,.096*turn)
	var torso=Transform3D(rot,root-rot*root+Vector3(0.,-.025*turn,0.))
	for tag in ["abdomen","chest","neck"]:
		sk.set_bone_global_pose(ids[tag],torso*rest[tag])
	var gaze=Basis(Vector3.UP,.23*turn-.33*sin(2.37*t)*f(4.94,5.69,t))*Basis(Vector3.RIGHT,-.32*(f(.18,.82,t)-f(1.66,2.55,t))-.06)
	set_pose("head",torso*rest.head.origin,rot*gaze)
	uniform_value("body_pose",torso)
	uniform_value("time_s",t)
	for side in ["r","l"]:
		var r=side=="r"
		var sign=1. if r else -1.
		var suffix="right" if r else "left"
		var s=torso*rest["upper_arm_"+side].origin
		var hand_start=rest["hand_"+side].origin
		var w=arc(t,[[0.,hand_start],[.32,Vector3(.24*sign,.90,-.125)],[.98,Vector3(.116*sign,1.193,-.252)],[1.25,Vector3(.124*sign,1.216,-.268)],[1.90,Vector3(.282*sign,1.165,-.223)],[2.53,Vector3(.389*sign,.984,.051)],[3.32,Vector3(.237*sign,.926,.28)]])
		var direction=Vector3(.06*sign,-1.,-.13).lerp(Vector3(-.56*sign,.63,.18),f(.33,.99,t)).normalized()
		direction=direction.lerp(Vector3(-.52*sign,-.84,.23),f(1.34,2.38,t)).normalized()
		var back=f(2.45,3.39,t)-f(4.23,5.61,t)
		direction=direction.lerp(Vector3(-.86*sign,-.54,.0),back).normalized()
		if r:
			w=w.lerp(Vector3(.105,.895,.277),f(3.32,3.87,t))
			w=w.lerp(Vector3(.158,.946,.263),f(3.97,4.45,t))
			w=w.lerp(Vector3(.433,1.046,.169),f(4.54,5.33,t))
			w=w.lerp(Vector3(.25,.882,-.129),f(5.39,6.71,t))
		else:
			w=w.lerp(Vector3(-.109,.908,.283),f(3.34,3.82,t))
			w=w.lerp(Vector3(-.291,1.002,.173),f(3.84,4.19,t))
			w=w.lerp(Vector3(-.057,.924,.278),f(4.2,4.65,t))
			w=w.lerp(Vector3(-.338,.952,.19),f(4.7,5.46,t))
			w=w.lerp(Vector3(-.540,1.218,-.182),f(5.51,6.33,t))
			w=w.lerp(Vector3(-.444,1.13,-.23),f(6.38,7.,t))
			direction=direction.slerp(Vector3(.08,-.84,.53).normalized(),f(4.58,5.01,t))
			direction=direction.slerp(Vector3(-.92,.25,-.22).normalized(),f(5.01,5.83,t)).normalized()
		if r:
			direction=direction.slerp(Vector3(.39,-.87,.29).normalized(),f(4.32,4.94,t)*(1.-f(5.43,6.47,t))).normalized()
		var pole=Vector3(.63*sign,-1.,.53).lerp(Vector3(.73*sign,.03,1.16),f(1.39,2.75,t))
		pole=pole.lerp(Vector3(.38*sign,-1.,.6),f(4.68,6.,t))
		if not legacy_motion:
			# Let the upper arms lift away from the flanks before pulling
			# the lapels. Hold the hands on their original lapel targets.
			var lift=1.-f(1.61,2.42,t)
			w.x+=sign*.065*(1.-f(.28,.93,t))
			w.y+=.023*(1.-f(.28,.93,t))
			pole.x+=sign*lift*(1.34+.62*f(.38,.97,t))
			pole.z+=.50*lift*f(.38,.98,t)
		var len1=fit.lengths["upper_arm_"+side]
		var len2=fit.lengths["forearm_"+side]
		w=s+(w-s).limit_length(len1+len2-.0015)
		var hold=(f(.52,.97,t)-f(1.78,2.34,t))+(f(3.42,3.78,t)-f(4.,4.36,t) if r else f(4.26,4.66,t))
		var axis=(w-joint(s,w,pole,len1,len2)).normalized()
		var bend=axis.angle_to(direction)
		if bend>1.01:direction=axis.slerp(direction,1.01/bend).normalized()
		var e=hand(side,s,w,direction,pole,sign*(-.11-.91*hold),.23+.94*hold)
		var tip=sk.get_bone_global_pose(ids["finger_index_"+side+"_2"]).origin
		worst=maxf(worst,maxf(absf(s.distance_to(e)-len1),absf(e.distance_to(w)-len2)))
		if not tip.is_finite() or not e.is_finite():finite=false
		uniform_value(suffix+"_shoulder",s)
		uniform_value(suffix+"_elbow",e)
		uniform_value(suffix+"_wrist",w)
		uniform_value(suffix+"_tip",tip)
		for bone in ["upper_arm_","forearm_"]:
			var key=bone+side
			uniform_value(("upper_" if bone=="upper_arm_" else "lower_")+side,sk.get_bone_global_pose(ids[key])*rest[key].affine_inverse())
		if not r:pin=tip.lerp(sk.get_bone_global_pose(ids.finger_thumb_l_2).origin,.21)
	if dt==0.:
		tail=pin+Vector3.DOWN*.785
		velocity=Vector3.ZERO
	elif dt>0.:
		var old=tail
		tail+=velocity*dt+Vector3.DOWN*9.81*dt*dt
		tail=pin+(tail-pin).normalized()*.785
		velocity=((tail-old)/dt).limit_length(2.5)*exp(-2.16*dt)
	uniform_value("pin",pin)
	uniform_value("tail",tail)
	var angle=orbit if manual else .16*cos(1.41*t)-2.96*(f(2.,3.61,t)-f(4.91,6.19,t))
	var at=Vector3(-.16*f(5.26,6.26,t),1.24-.124*turn-.185*f(4.35,5.58,t),0.)
	cam.position=at+Basis(Vector3.UP,angle)*Vector3.FORWARD*(dist if manual else 2.23+.37*turn+.93*f(4.36,5.54,t))+Vector3.UP*.074
	if detail and not manual:
		var elbow=sk.get_bone_global_pose(ids.forearm_r).origin
		var shoulder=sk.get_bone_global_pose(ids.upper_arm_r).origin
		var target=shoulder.lerp(elbow,.26+.53*f(2.2,3.52,t))
		at=target.lerp(at,f(3.86,5.45,t))
		angle=-.64-1.80*(f(1.2,3.57,t)-f(4.13,5.75,t))
		cam.position=at+Basis(Vector3.UP,angle)*Vector3.FORWARD*(1.14+1.83*f(3.87,5.56,t))+Vector3.UP*.14
	cam.look_at(at)
	cam.fov=34.
	theatre.rotation.y=angle-.11*sin(t*1.6)

func capture():
	var args=OS.get_cmdline_user_args()
	var folder="take" if "film" in args else "work"
	var prefix=("old" if prior else "j")+("d" if detail else "")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://"+folder))
	for i in LAST+1:
		if detail and i>133:break
		pose(i/30.,0. if i==0 else 1./30.)
		if detail and i<35:continue
		if "film" in args or ("sample" in args and i in [36,45,53,59,64,69,72,75,77,79,81,83,85,87,89,91,94,97,104,112]):
			await RenderingServer.frame_post_draw
			if get_viewport().get_texture().get_image().save_jpg("res://%s/%s%04d.jpg"%[folder,prefix,i],.96)!=OK:
				get_tree().quit(1)
				return
	var ok=finite and worst<.0001 and ids.size()==57 and cut.size()==3 and coat_count==19210
	print("Arm error ",worst," coat points ",coat_count," finite ",finite)
	print("PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)

func _process(dt):
	if freeze:return
	var step=minf(dt,.06)*(.32 if slow else 1.)
	elapsed+=step
	if elapsed>7.6:
		elapsed=0.
		step=0.
	pose(minf(7.,elapsed),step)

func _unhandled_input(ev):
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.keycode:
			KEY_ESCAPE:get_tree().quit()
			KEY_SPACE:freeze=not freeze
			KEY_R:
				elapsed=0.
				pose(0.,0.)
			KEY_S:slow=not slow
			KEY_C:
				manual=false
				detail=not detail
				pose(minf(7.,elapsed),-1.)
			KEY_RIGHT:
				freeze=true
				elapsed=minf(7.,elapsed+1./30.)
				pose(elapsed,1./30.)
	if ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
		manual=true
		orbit-=ev.relative.x*.009
		pose(minf(7.,elapsed),-1.)
	if ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		manual=true
		dist=clampf(dist*(.9 if ev.button_index==MOUSE_BUTTON_WHEEL_UP else 1.11),.86,3.8)
		pose(minf(7.,elapsed),-1.)
