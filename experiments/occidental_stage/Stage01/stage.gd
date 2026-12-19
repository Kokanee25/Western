extends Node3D
var rig
var sk:Skeleton3D
var ids={}
var rest={}
var cam=Camera3D.new()
var actor="working_girl_s3_talking"

const Silk=preload("silk.gd")
const Costume=preload("costume.gd")
const Theatre=preload("theatre.gd")
const DT=1./60.
var body
var theatre=Theatre.new()
var dress=Costume.new()
var glove=Silk.new()
var stocking=Silk.new()
var tick=0
var speed=1.
var paused=false
var view=0
var record=false
var sample=false
var testing=false
var target=0.
var prev_hand=Vector3.ZERO
var max_reach=[0.,0.]
var gaps=[0.,0.]
var lowest=1.
var invalid=false
var shot_list=[10,65,108,150,193,221,246,272,311,375,437,490,553,604,650,682,715,770,826,907,685]
var clip_end=940
func build():
	var base=ProjectSettings.globalize_path("res://assets/people/"+actor)
	if not FileAccess.file_exists(base+".glb"):
		base=ProjectSettings.globalize_path("res://../Kett04Game/assets/people/"+actor)
	var doc=GLTFDocument.new()
	var state=GLTFState.new()
	if doc.append_from_file(base+".glb",state)!=OK:
		push_error("Missing local Western model "+base)
		get_tree().quit(2)
		return
	rig=doc.generate_scene(state)
	add_child(rig)
	sk=rig.find_children("*","Skeleton3D",true,false)[0]
	for mesh in rig.find_children("*","MeshInstance3D",true,false):
		var img=Image.load_from_file(base+("_head.png" if "head" in mesh.name else "_skin.png"))
		img.generate_mipmaps()
		var mat=StandardMaterial3D.new()
		mat.albedo_texture=ImageTexture.create_from_image(img)
		mat.roughness=.84
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mesh.material_override=mat
		if 'skin' in mesh.name:body=mesh
	for i in sk.get_bone_count():
		var tag=String(sk.get_bone_name(i))
		ids[tag]=i
		rest[tag]=sk.get_bone_global_rest(i)

func _ready():
	var args=OS.get_cmdline_user_args()
	record="film" in args
	sample="sample" in args
	testing="test" in args
	build()
	if not sk:return
	add_child(cam)
	add_child(theatre)
	theatre.build(cam)
	dress.fit(self,body)
	add_child(glove)
	add_child(stocking)
	glove.setup(false,dress.fabric(2))
	stocking.setup(true,dress.fabric(3))
	if record or sample or testing:
		set_process(false)
		call_deferred("run")
	else:
		pose(0.,true)

func orient(a,b):
	return Basis(Quaternion(a.normalized(),b.normalized()))

func set_pose(tag,p,b):
	sk.set_bone_global_pose(ids[tag],Transform3D(b*rest[tag].basis,p))

func joint(a,b,pole,ab,bc):
	var r=b-a
	var d=clampf(r.length(),absf(ab-bc)+.001,ab+bc-.001)
	var dir=r.normalized()
	var u=(ab*ab-bc*bc+d*d)/(2.*d)
	var bend=(pole-dir*dir.dot(pole)).normalized()
	return a+dir*u+bend*sqrt(maxf(ab*ab-u*u,0.))

func limb(prox,mid,end,a,b,c,rot):
	set_pose(prox,a,orient(rest[mid].origin-rest[prox].origin,b-a))
	set_pose(mid,b,orient(rest[end].origin-rest[mid].origin,c-b))
	set_pose(end,c,rot)

func hand(side,shoulder,wrist,dir,pole,twist,curl):
	var elbow=joint(shoulder,wrist,pole,.311,.260)
	var rot=Basis(dir.normalized(),twist)*orient(Vector3.DOWN,dir)
	limb("upper_arm_"+side,"forearm_"+side,"hand_"+side,shoulder,elbow,wrist,rot)
	var sign=1. if side=="l" else -1.
	for finger in ["index","middle","ring","little","thumb"]:
		var base="finger_"+finger+"_"+side+"_"
		for i in 3:
			var bone=ids[base+str(i)]
			var bind=sk.get_bone_rest(bone)
			var flex=curl*([.54,1.16,.67][i] if finger!="thumb" else .22)
			var basis=Basis(Vector3.BACK,sign*flex)*bind.basis
			sk.set_bone_pose_rotation(bone,basis.orthonormalized().get_rotation_quaternion())
	return elbow

func f(a,b,t):
	return smoothstep(a,b,t)

func arc(t,keys):
	for i in range(1,keys.size()):
		if t<=keys[i][0]:
			return keys[i-1][1].lerp(keys[i][1],f(keys[i-1][0],keys[i][0],t))
	return keys[-1][1]

func pose(t,render):
	var g=.15*f(1.32,1.92,t)+.39*f(2.,2.78,t)+.46*f(2.97,3.81,t)
	var s=.27*f(8.06,8.93,t)+.40*f(9.02,10.03,t)+.14*f(10.19,10.84,t)+.19*f(11.,11.73,t)
	var up=f(5.83,7.56,t)-f(12.1,14.43,t)
	var bow=f(13.87,14.72,t)-f(14.78,15.655,t)
	var lean=.09+.20*bow+.145*f(.3,1.27,t)-.19*f(3.44,4.37,t)+.175*up+.39*s*(1.-f(11.7,12.45,t))
	var turn=.16*(f(.23,1.3,t)-f(2.,3.82,t))+.22*(f(6.6,8.,t)-f(9.,11.7,t))
	var breath=sin(t*2.3)*.005
	var chest=Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,-lean)
	var base=Vector3(0,.609,0)
	var belly=base+Vector3.UP*.10
	var rib=belly+chest*Vector3.UP*(.19+breath)
	var neck=rib+chest*Vector3(0,.28,.005)
	var look=(f(.41,1.46,t)-f(3.44,4.61,t))+(f(6.03,7.7,t)-f(11.78,12.6,t))
	var glance=.32*look-.20*g*(1.-f(5.,6.,t))-.48*s*(1.-f(13.,14.,t))
	var head=Basis(Vector3.UP,glance)*Basis(Vector3.RIGHT,-.39*look-.03-.245*bow)*Basis(Vector3.BACK,.09*sin(1.41*t))
	set_pose("pelvis",base+Vector3.LEFT*.07,Basis.IDENTITY)
	set_pose("abdomen",belly,chest)
	set_pose("chest",rib,chest)
	set_pose("neck",neck,chest.slerp(head,.6))
	set_pose("head",neck+chest.slerp(head,.6)*Vector3(0,.14,-.005),head)
	var left=rib+chest*Vector3(-.20,.24,0)
	var right=rib+chest*Vector3(.20,.24,0)
	var hip=base+Vector3.LEFT*.095
	var rh=base+Vector3.RIGHT*.095
	var boot=Vector3(.17,.06,-.48)
	var rk=joint(rh,boot,Vector3(.17,0,-1),.42,.432)
	limb("thigh_r","shin_r","foot_r",rh,rk,boot,Basis(Vector3.UP,-.15))
	var knee=hip+Vector3(lerpf(-.14,-.13,up),lerpf(-.29,.82,up),-1.).normalized()*.42
	var ankle=knee+Vector3(-.07,-1.,-.22).lerp(Vector3(.85,-.33,-.48),up).normalized()*.432
	var toe=ankle+Vector3(-.15,-.228,-1.).lerp(Vector3(.66,-.47,-.59),up).normalized()*.231
	limb("thigh_l","shin_l","foot_l",hip,knee,ankle,orient(Vector3.FORWARD,toe-ankle))
	var stocking_edge=.25+s*.835
	var se=dress.shape(hip,knee,ankle,toe,stocking_edge,render)
	# Left elbow sweeps inward for the presentation and retreats as the fingers clear.
	var lift=f(.04,1.02,t)-f(3.99,5.82,t)
	var elbow=left+Vector3(-.29,-.39,-.95).normalized()*.311
	var finger=Vector3(.98,.13+.24*sin(t*1.4),-.16).normalized()
	var wrist=elbow+finger*.26
	wrist.x-=.082*g
	elbow=joint(left,wrist,Vector3(-1,-.8,.35),.311,.260)
	finger=(wrist-elbow).normalized()
	var lw=Vector3(-.203,.689,-.26).lerp(Vector3(-.30,.585,-.086),f(4.9,6.4,t)).lerp(wrist,lift)
	var ldir=Vector3(.13,-.29,-1).lerp(finger,lift).normalized()
	var le=hand("l",left,lw,ldir,Vector3(-1,-.8,.35),-.56*lift,.13*(1.-lift))
	var ge=wrist+finger*lerpf(-.303,.199,g)
	ge+=Vector3.FORWARD*(.044-.024*f(.69,1.,g))+Vector3.UP*.018
	dress.sleeve.set_shader_parameter("edge",.047+g*.519)
	var ga=ge+Vector3(.016+.108*g,.01+.065*g,-.02-.068*g)
	var sa=se+Vector3(.012+.043*s,.01+.042*s,-.012-.021*s)
	# Pinch, pause at the wrist or heel, carry the free cloth, wind up and flick.
	var gp=arc(t,[[0.,Vector3(.17,.604,-.48)],[1.21,ga],[3.81,ga],[4.28,Vector3(.298,1.18,-.52)],[4.56,Vector3(.153,1.045,-.54)],[4.92,Vector3(.655,1.29,-.411)],[5.73,Vector3(.44,.88,-.33)],[6.51,Vector3(.155,.623,-.48)]])
	var sp=arc(t,[[6.51,Vector3(.155,.623,-.48)],[7.94,sa],[11.73,sa],[12.32,Vector3(.41,1.065,-.575)],[12.65,Vector3(.234,.986,-.524)],[13.06,Vector3(.70,1.257,-.433)],[14.,Vector3(.43,.836,-.395)],[15.,Vector3(.15,.625,-.473)]])
	var pinch=gp if t<6.51 else sp
	var hold=(f(.92,1.36,t)-f(4.76,4.98,t))+(f(7.42,8.05,t)-f(12.89,13.11,t))
	var aiming=Vector3(-.83,-.26,-.47).lerp(Vector3(.97,.22,-.3),f(3.68,4.94,t)-f(5.,6.34,t)+f(11.4,12.99,t)-f(13.23,14.63,t)).normalized()
	var turnhand=f(8.74,11.12,t)-f(12.1,12.69,t)
	aiming=aiming.lerp(Vector3(.34,-.81,-.63),turnhand).normalized()
	var twist=-.43-.69*turnhand
	var position_in_palm=Vector3(-.034,-.094,-.032)
	var grip_offset=Basis(aiming,twist)*orient(Vector3.DOWN,aiming)*position_in_palm
	var rw=pinch-grip_offset
	var excess=right.distance_to(rw)-.569
	if hold>.95 and excess>0 and tick==0 and int(round(t*60))%4==0:print("reach ",t," ",excess)
	if hold>.95:max_reach[int(t>6.5)]=maxf(excess,max_reach[int(t>6.5)])
	if excess>0.:
		rw=right+(rw-right).normalized()*.569
		pinch=rw+grip_offset
	var re=hand("r",right,rw,aiming,Vector3(1.,-.78,.30),twist,.2+hold*1.22)
	# Anchor the cuff between the final thumb and finger joints after the IK pass.
	var thumb=sk.get_bone_global_pose(ids.finger_thumb_r_2).origin
	var index=sk.get_bone_global_pose(ids.finger_index_r_2).origin
	var root_thumb=sk.get_bone_global_pose(ids.finger_thumb_r_0)
	var close=Basis.IDENTITY.slerp(orient(thumb-root_thumb.origin,index-root_thumb.origin),.86*hold)
	root_thumb.basis=close*root_thumb.basis
	sk.set_bone_global_pose(ids.finger_thumb_r_0,root_thumb)
	thumb=sk.get_bone_global_pose(ids.finger_thumb_r_2).origin
	pinch=pinch.lerp(thumb.lerp(index,.56),hold)
	if hold>.995:gaps[int(t>6.5)]=maxf(gaps[int(t>6.5)],thumb.distance_to(index))
	var velocity=((pinch-prev_hand)/DT).limit_length(3.4)
	prev_hand=pinch
	var proxies=[[hip,knee,.082],[knee,ankle,.059],[ankle,ankle.lerp(toe,.844),.033],[rh,rk,.085],[rk,boot,.066],[rib,belly,.157],[le,lw,.041],[lw,lw+ldir*.157,.033]]
	glove.obstacles=proxies
	stocking.obstacles=proxies
	glove.simulate(DT,pinch,ge,g,t>=3.81,t>=4.82,velocity)
	stocking.simulate(DT,pinch,se,s,t>=11.73,t>=12.97,velocity+Vector3(.63,.28,-1.45))
	if testing:
		for cloth in [stocking,glove]:
			for point in cloth.pos:
				if not point.is_finite():invalid=true
				lowest=minf(lowest,point.y)
	if render:
		glove.draw_cloth()
		stocking.draw_cloth()
		camera(t)

func camera(t):
	var eye=Vector3(1.27,1.13,-3.25)
	var at=Vector3(.015,.793,-.22)
	var angle=33.-2.*f(0.,1.11,t)
	if view==2 or (view==0 and t>1.12 and t<4.24):
		eye=Vector3(-.33+.31*f(1.12,4.24,t),1.26,-1.58)
		at=Vector3(-.03,.976,-.405)
		angle=28.
	elif view==3 or (view==0 and t>7.79 and t<11.96):
		eye=Vector3(1.13-1.5*f(8.1,10.26,t),1.10,-1.75)
		at=Vector3(.05+.12*f(8.6,11.7,t),.673,-.405)
		angle=34.
	elif view==0 and (t>4.24 and t<6.6 or t>11.96):
		eye=Vector3(.35,1.17,-3.58)
		at=Vector3(.505,.705,-.20)
		angle=34.
	cam.position=eye
	cam.look_at(at)
	cam.fov=angle

func stats():
	print("Unreachable pinch (m) ",max_reach," finger pad span (m) ",gaps," lowest cloth (m) ",lowest if testing else "see test")
	for cloth in [glove,stocking]:
		print("Garment ",cloth.stocking," release ",cloth.detached," free ",cloth.free," rest ",cloth.rest," step ",cloth.peak_step," release step ",cloth.release_step," peak excess per segment ",cloth.error_max," center ",cloth.pos[11])

func run():
	if record:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://take"))
	for i in clip_end+1:
		var draw=(record and i%2==0) or (sample and i in shot_list)
		pose(i*DT,draw)
		if draw:
			await RenderingServer.frame_post_draw
			var image=get_viewport().get_texture().get_image()
			var result=image.save_jpg("res://take/f%04d.jpg"%int(i/2) if record else "res://frame%04d.jpg"%i,.96)
			if result!=OK:
				push_error("Frame write failed")
				get_tree().quit(1)
				return
	stats()
	if testing:
		var ok=not invalid and lowest>=0. and max_reach.max()<.005 and gaps.max()<.035
		for cloth in [glove,stocking]:
			ok=ok and cloth.free and cloth.detached and cloth.sleeping and cloth.peak_step<.085 and cloth.release_step<.02 and cloth.error_max<.03
		print("PASS" if ok else "FAIL")
		get_tree().quit(0 if ok else 1)
	else:get_tree().quit()

func _process(delta):
	if paused:return
	target+=minf(delta,.08)*speed
	while tick*DT<=target:
		pose(tick*DT,true)
		tick+=1
		if tick>clip_end:
			restart()
			break

func restart():
	tick=0
	target=0.
	glove.reset()
	stocking.reset()

func _unhandled_key_input(event):
	if not event.pressed or event.echo:return
	match event.keycode:
		KEY_ESCAPE:get_tree().quit()
		KEY_SPACE:paused=not paused
		KEY_R:
			restart()
			paused=false
		KEY_1,KEY_2:
			restart()
			target=0. if event.keycode==KEY_1 else 6.18
			while tick*DT<target:
				pose(tick*DT,false)
				tick+=1
			paused=false
		KEY_S:speed=.33 if speed==1. else 1.
		KEY_C:view=(view+1)%4
