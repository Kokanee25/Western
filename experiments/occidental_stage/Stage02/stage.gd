extends Node3D
var rig
var sk:Skeleton3D
var ids={}
var rest={}
var cam=Camera3D.new()
var actor
var fit=preload("fit.gd").new()
var variant=false
var profile="res://dancer.json"
var inspect_only=false
var offset_max=[0.,0.]
var bone_error=0.
var last_wrist=Vector3.ZERO
var wrist_step=0.
var startup_error=""
var min_clearance=1.
var near_frame=0
var near_id=""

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
var shot_list=[65,105,131,150,175,193,206,221,246,490,553,604,650,682,715,907]
var clip_end=940
func build():
	var base=ProjectSettings.globalize_path("res://assets/people/"+actor)
	if not FileAccess.file_exists(base+".glb"):
		base=ProjectSettings.globalize_path("res://../Kett04Game/assets/people/"+actor)
	var doc=GLTFDocument.new()
	var state=GLTFState.new()
	if doc.append_from_file(base+".glb",state)!=OK:
		push_error("Missing local Western model "+base)
		return "Missing GLB"
	rig=doc.generate_scene(state)
	add_child(rig)
	var rigs=rig.find_children("*","Skeleton3D",true,false)
	if rigs.size()!=1:return "Expected one skeleton"
	sk=rigs[0]
	for mesh in rig.find_children("*","MeshInstance3D",true,false):
		if mesh.name!=fit.cfg.body_mesh and not "head" in mesh.name:
			mesh.visible=false
			continue
		var img=Image.load_from_file(base+("_head.png" if "head" in mesh.name else "_skin.png"))
		if not img:return "Missing texture for "+mesh.name
		img.generate_mipmaps()
		var mat=StandardMaterial3D.new()
		mat.albedo_texture=ImageTexture.create_from_image(img)
		mat.roughness=.84
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mesh.material_override=mat
		if mesh.name==fit.cfg.body_mesh:body=mesh
	var error=fit.measure(sk,body,variant)
	ids=fit.ids
	rest=fit.rest
	return error

func _ready():
	var args=OS.get_cmdline_user_args()
	record="film" in args
	sample="sample" in args
	testing="test" in args
	variant="variant" in args
	inspect_only="measure" in args
	for v in args:
		if v.begins_with("profile="):profile=v.trim_prefix("profile=")
	startup_error=fit.load_profile(profile)
	if startup_error=="":
		actor=fit.cfg.actor
		startup_error=build()
	if startup_error!="" or inspect_only:
		for unused in [cam,glove,stocking,theatre,dress.leg]:unused.free()
	if startup_error!="":
		push_error(startup_error)
		set_process(false)
		get_tree().quit(2)
		return
	if inspect_only:
		set_process(false)
		get_tree().quit()
		return
	add_child(cam)
	add_child(theatre)
	theatre.build(cam)
	dress.tailor(self,body)
	add_child(glove)
	add_child(stocking)
	glove.setup(false,dress.fabric(2),fit)
	stocking.setup(true,dress.fabric(3),fit)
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
	var elbow=joint(shoulder,wrist,pole,fit.lengths["upper_arm_"+side],fit.lengths["forearm_"+side])
	var rot=Basis(dir.normalized(),twist)*orient(fit.palm[side],dir)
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

func close_thumb(hold):
	var thumb=sk.get_bone_global_pose(ids.finger_thumb_r_2).origin
	var index=sk.get_bone_global_pose(ids.finger_index_r_2).origin
	var root_thumb=sk.get_bone_global_pose(ids.finger_thumb_r_0)
	var close=Basis.IDENTITY.slerp(orient(thumb-root_thumb.origin,index-root_thumb.origin),.93*hold)
	root_thumb.basis=close*root_thumb.basis
	sk.set_bone_global_pose(ids.finger_thumb_r_0,root_thumb)
	thumb=sk.get_bone_global_pose(ids.finger_thumb_r_2).origin
	return thumb.lerp(index,.56)

func f(a,b,t):
	return smoothstep(a,b,t)

func arc(t,keys):
	for i in range(1,keys.size()):
		if t<=keys[i][0]:
			return keys[i-1][1].lerp(keys[i][1],f(keys[i-1][0],keys[i][0],t))
	return keys[-1][1]

func pose(t,render):
	var g=.15*f(1.32,1.92,t)+.39*f(2.,2.78,t)+.46*f(2.97,3.81,t)
	var ankle_beat=(fit.lengths.thigh_l+fit.lengths.shin_l-fit.garter)/(fit.leg_total-fit.garter)
	var knee_beat=(fit.lengths.thigh_l-fit.garter)/(fit.leg_total-fit.garter)
	var s=knee_beat*f(8.06,8.93,t)+(ankle_beat-knee_beat-.075)*f(9.02,10.03,t)+.12*f(10.19,10.84,t)+(1.-ankle_beat-.045)*f(11.,11.73,t)
	var up=f(5.83,7.56,t)-f(12.1,14.43,t)
	var bow=f(13.87,14.72,t)-f(14.78,15.655,t)
	var lean=.09+.20*bow+.145*f(.3,1.27,t)-.19*f(3.44,4.37,t)+.175*up+.39*s*(1.-f(11.7,12.45,t))
	var turn=.16*(f(.23,1.3,t)-f(2.,3.82,t))+.22*(f(6.6,8.,t)-f(9.,11.7,t))
	var breath=sin(t*2.3)*.005
	var chest=Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,-lean)
	var base=fit.seat
	var ref=fit.origin
	var root=(ref.thigh_l+ref.thigh_r)*.5
	var belly=base+ref.abdomen-root
	var rib=belly+chest*(ref.chest-ref.abdomen+Vector3.UP*breath)
	var neck=rib+chest*(ref.neck-ref.chest)
	var look=(f(.41,1.46,t)-f(3.44,4.61,t))+(f(6.03,7.7,t)-f(11.78,12.6,t))
	var glance=.32*look-.20*g*(1.-f(5.,6.,t))-.48*s*(1.-f(13.,14.,t))
	var head=Basis(Vector3.UP,glance)*Basis(Vector3.RIGHT,-.39*look-.03-.245*bow)*Basis(Vector3.BACK,.09*sin(1.41*t))
	set_pose("pelvis",base+ref.pelvis-root,Basis.IDENTITY)
	set_pose("abdomen",belly,chest)
	set_pose("chest",rib,chest)
	set_pose("neck",neck,chest.slerp(head,.6))
	set_pose("head",neck+chest.slerp(head,.6)*(ref.head-ref.neck),head)
	var left=rib+chest*(ref.upper_arm_l-ref.chest)
	var right=rib+chest*(ref.upper_arm_r-ref.chest)
	var hip=base+ref.thigh_l-root
	var rh=base+ref.thigh_r-root
	var boot=Vector3(.17,.06,-.48)
	var rk=joint(rh,boot,Vector3(.17,0,-1),fit.lengths.thigh_r,fit.lengths.shin_r)
	limb("thigh_r","shin_r","foot_r",rh,rk,boot,Basis(Vector3.UP,-.15))
	var lift_leg=up*(.71+.29*f(8.15,9.32,t))
	var knee=hip+Vector3(lerpf(-.14,-.13,up),lerpf(-.29,.82,lift_leg),-1.).normalized()*fit.lengths.thigh_l
	var ankle=knee+Vector3(-.07,-1.,-.22).lerp(Vector3(.85,-.33,-.48),up).normalized()*fit.lengths.shin_l
	var floor_slope=clampf((ankle.y-.013)/fit.foot,.04,.57)
	var foot_rest=Vector3(-.15,0,-1.).normalized()*sqrt(1.-floor_slope*floor_slope)+Vector3.DOWN*floor_slope
	var toe=ankle+foot_rest.lerp(Vector3(.66,-.47,-.59),up).normalized()*fit.foot
	limb("thigh_l","shin_l","foot_l",hip,knee,ankle,orient(Vector3.FORWARD,toe-ankle))
	var stocking_edge=lerpf(fit.garter,fit.leg_total+.001,s)
	var se=dress.shape(hip,knee,ankle,toe,stocking_edge,render)
	# Left elbow sweeps inward for the presentation and retreats as the fingers clear.
	var lift=f(.04,1.02,t)-f(3.99,5.82,t)
	var elbow=left+Vector3(-.29,-.39,-.95).normalized()*fit.lengths.upper_arm_l
	var finger=Vector3(.98,.13+.24*sin(t*1.4),-.16).normalized()
	var wrist=elbow+finger*fit.lengths.forearm_l
	wrist.x-=.082*g
	elbow=joint(left,wrist,Vector3(-1,-.8,.35),fit.lengths.upper_arm_l,fit.lengths.forearm_l)
	finger=(wrist-elbow).normalized()
	var lw=Vector3(-.203,.689,-.26).lerp(Vector3(-.30,.585,-.086),f(4.9,6.4,t)).lerp(wrist,lift)
	var ldir=Vector3(.13,-.29,-1).lerp(finger,lift).normalized()
	var le=hand("l",left,lw,ldir,Vector3(-1,-.8,.35),-.56*lift,.13*(1.-lift))
	var ge=dress.glove_edge(left,le,lw,ldir,-.56*lift,g,render)
	var ga=ge+Vector3(.005+.131*g,.003+.079*g,-.008-.112*g-.046*sin(PI*g))
	var sa=se+Vector3(.005+.05*s,.003+.058*s,-.006-.042*s)
	# Pinch, pause at the wrist or heel, carry the free cloth, wind up and flick.
	var gp=arc(t,[[0.,Vector3(.17,.604,-.48)],[1.21,ga],[3.81,ga],[4.28,Vector3(.298,1.18,-.52)],[4.56,Vector3(.153,1.045,-.54)],[4.92,Vector3(.655,1.29,-.411)],[5.73,Vector3(.44,.88,-.33)],[6.51,Vector3(.155,.623,-.48)]])
	var sp=arc(t,[[6.51,Vector3(.155,.623,-.48)],[7.94,sa],[11.73,sa],[12.32,Vector3(.41,1.065,-.575)],[12.65,Vector3(.234,.986,-.524)],[13.06,Vector3(.70,1.257,-.433)],[14.,Vector3(.43,.836,-.395)],[15.,Vector3(.15,.625,-.473)]])
	var pinch=gp if t<6.51 else sp
	var hold=(f(.92,1.28,t)-f(4.76,4.98,t))+(f(7.42,8.05,t)-f(12.89,13.11,t))
	var aiming=Vector3(-.83,-.26,-.47).lerp(Vector3(.97,.22,-.3),f(3.68,4.94,t)-f(5.,6.34,t)+f(11.4,12.99,t)-f(13.23,14.63,t)).normalized()
	# Pass the palm around the presented fingertips instead of through them.
	var passage=f(.86,1.64,t)-f(3.17,3.85,t)
	aiming=aiming.lerp(Vector3(-.95,-.21,.21),passage).normalized()
	var turnhand=f(8.74,11.12,t)-f(12.1,12.69,t)
	aiming=aiming.lerp(Vector3(.34,-.81,-.63),turnhand).normalized()
	var twist=-.43-.69*turnhand-.17*passage
	var position_in_palm=(ref.finger_index_r_0-ref.hand_r).lerp(ref.finger_thumb_r_2-ref.hand_r,.5)
	var grip_offset=Basis(aiming,twist)*orient(fit.palm.r,aiming)*position_in_palm
	var rw=pinch-grip_offset
	# Solve to the pinch point formed by the posed fingers, not an assumed palm offset.
	var hand_axis=Vector3(1.,-.78,.30)
	var spread=.2+hold*1.22
	var desired=pinch
	if hold>0.:
		hand("r",right,rw,aiming,hand_axis,twist,spread)
		var first=close_thumb(hold)
		rw+=(desired-first)*hold
	var excess=right.distance_to(rw)-(fit.arm_total-.001)
	if hold>.995:max_reach[int(t>6.5)]=maxf(excess,max_reach[int(t>6.5)])
	if excess>0.:
		rw=right+(rw-right).normalized()*(fit.arm_total-.001)
	var re=hand("r",right,rw,aiming,hand_axis,twist,spread)
	pinch=desired.lerp(close_thumb(hold),hold)
	if hold>.995:
		var act=int(t>6.5)
		offset_max[act]=maxf(offset_max[act],pinch.distance_to(desired))
		var thumb=sk.get_bone_global_pose(ids.finger_thumb_r_2).origin
		var index=sk.get_bone_global_pose(ids.finger_index_r_2).origin
		gaps[act]=maxf(gaps[act],thumb.distance_to(index))
	if testing:
		if t>.8 and t<4.1:clearance(t)
		if t>0.:wrist_step=maxf(wrist_step,last_wrist.distance_to(rw))
		last_wrist=rw
		for seg in [[le,lw,fit.lengths.forearm_l],[left,le,fit.lengths.upper_arm_l],[right,re,fit.lengths.upper_arm_r],[re,rw,fit.lengths.forearm_r],[hip,knee,fit.lengths.thigh_l],[knee,ankle,fit.lengths.shin_l]]:
			bone_error=maxf(bone_error,absf(seg[0].distance_to(seg[1])-seg[2]))
	var velocity=((pinch-prev_hand)/DT).limit_length(3.4)
	prev_hand=pinch
	var proxies=[[hip,knee,fit.thigh_radius],[knee,ankle,fit.calf_radius],[ankle,ankle.lerp(toe,.844),fit.foot*.143],[rh,rk,fit.thigh_radius],[rk,boot,fit.calf_radius],[rib,belly,right.distance_to(left)*.39],[le,lw,fit.elbow_radius],[lw,lw+ldir*fit.hand_length*.8,fit.wrist_radius]]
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
		glove.draw_cloth(finger_contacts(g))
		stocking.draw_cloth()
		camera(t)

# Sample the two hands at the finger joints and on the metacarpals.
func clearance(t):
	var clouds=[]
	for side in ["l","r"]:
		var pts=[]
		var wrist=sk.get_bone_global_pose(ids["hand_"+side]).origin
		pts.append(wrist)
		for digit in ["index","middle","ring","little","thumb"]:
			var base="finger_"+digit+"_"+side+"_"
			var last=wrist
			for j in 3:
				var p=sk.get_bone_global_pose(ids[base+str(j)]).origin
				pts.append((last+p)*.5)
				pts.append(p)
				last=p
		clouds.append(pts)
	for i in clouds[0].size():
		for j in clouds[1].size():
			var d=clouds[0][i].distance_to(clouds[1][j])
			if d<min_clearance:
				min_clearance=d
				near_frame=roundi(t*60)
				near_id=str(i,",",j)

# Each finger stall comes free separately. Use actual posed joints and the
# last weighted vertex of that digit to locate the remaining contact.
func finger_contacts(g):
	var result=[]
	if g<.68 or glove.free_age>.11:return result
	var edge=g*fit.glove_length
	var base=fit.cuff+fit.lengths.forearm_l
	var forward=(fit.origin.finger_middle_l_2-fit.origin.hand_l).normalized()
	for digit in ["index","middle","ring","little","thumb"]:
		var key="finger_"+digit+"_l_"
		var root=fit.origin[key+"0"]
		var end=fit.stalls.get(digit,fit.glove_length)
		var start=base+(root-fit.origin.hand_l).dot(forward)
		var at=clampf((edge-start)/maxf(.001,end-start),0.,1.)
		var knuckle=sk.get_bone_global_pose(ids[key+"0"]).origin
		var middle=sk.get_bone_global_pose(ids[key+"1"]).origin
		var tip=sk.get_bone_global_pose(ids[key+"2"]).origin
		var length_to_tip=(fit.origin[key+"2"]-fit.origin.hand_l).dot(forward)
		tip+=(tip-middle).normalized()*maxf(.004,end-base-length_to_tip)
		var point=knuckle.lerp(tip,at)
		var influence=f(start-.018,start+.014,edge)*(1.-f(end-.003,end+.012,edge))
		result.append([point,influence])
	return result

func camera(t):
	var eye=Vector3(1.09,1.13,-3.25)
	var at=Vector3(.015,.793,-.22)
	var angle=33.-2.*f(0.,1.11,t)
	if view==2 or (view==0 and t>1.12 and t<4.24):
		eye=Vector3(-.33+.31*f(1.12,4.24,t),1.26,-1.58)
		at=Vector3(-.03,.976,-.405)
		angle=28.
	elif view==3 or (view==0 and t>7.79 and t<11.96):
		eye=Vector3(1.48-1.85*f(8.1,10.26,t),1.43-.33*f(8.1,10.,t),-1.58-.12*f(8.3,10.,t))
		at=Vector3(.05+.12*f(8.6,11.7,t),.673,-.405)
		angle=29.+3.*f(8.,10.,t)
	elif view==0 and (t>4.24 and t<6.6 or t>11.96):
		eye=Vector3(.35,1.17,-3.58)
		at=Vector3(.505,.705,-.20)
		angle=34.
	cam.position=eye
	cam.look_at(at)
	cam.fov=angle

func stats():
	if testing:print("Nearest hand samples ",min_clearance," m, frame ",near_frame," samples ",near_id)
	if testing:print("Max grip miss ",offset_max," bone length error ",bone_error," wrist step ",wrist_step)
	print("Unreachable pinch (m) ",max_reach," finger pad span (m) ",gaps," lowest cloth (m) ",lowest if testing else "see test")
	for cloth in [glove,stocking]:
		print("Garment ",cloth.stocking," release ",cloth.detached," free ",cloth.free," rest ",cloth.rest," step ",cloth.peak_step," release step ",cloth.release_step," peak excess per segment ",cloth.error_max," center ",cloth.pos[11])

func run():
	if record:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://take"))
	for i in clip_end+1:
		var draw=(record and i%2==0 and (not "hands" in OS.get_cmdline_user_args() or (i>=174 and i<=250))) or (sample and i in shot_list)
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
		var ok=min_clearance>.027 and bone_error<.0001 and wrist_step<.07 and offset_max.max()<.001 and not invalid and lowest>=0. and max_reach.max()<.005 and gaps.max()<.035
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
