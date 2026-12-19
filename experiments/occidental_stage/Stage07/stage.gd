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

const Silk=preload("wrap.gd")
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
var shot_list=[486,499,508,525,544,561,576,594,615,637,652,660,671,686,696,709,713,717,721,728,740,759,779,801]
var sock_focus=false
var leg_target=Vector3.ZERO
var locked=[]
var tension_samples=[]
var toe_span=0.
var heel_bend=0.
var inspect_leg=false
var clearance_only=false
var quick=false
var gauge=false
var rear=false
var clip=false
var last_ga=Vector3.ZERO
var last_sa=Vector3.ZERO
var acting=preload("performance.gd").new()
var clip_end=958
var portrait=false
var hold_points=[]
var hold_rotation=[]
var toss_bend=0.
var toss_height=0.
var orbit=Vector2(.24,.57)
var radius=.53
var tracking=Vector3.ZERO
var closeup=false
var last_pose=0.
var inspect_all=false
var skin_crossings=0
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
		elif "head" in mesh.name:acting.bind(mesh)
	var error=fit.measure(sk,body,variant)
	ids=fit.ids
	rest=fit.rest
	return error

func _ready():
	var args=OS.get_cmdline_user_args()
	record="film" in args
	sample="sample" in args
	testing="test" in args
	clearance_only="clearance" in args
	quick="quick" in args
	gauge="gauge" in args
	rear="reverse" in args
	closeup="detail" in args
	portrait="portrait" in args
	inspect_all="dense" in args
	sock_focus="hose" in args
	clip="clip" in args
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
	if not dress.tailor(self,body):
		push_error("Unable to join the wrist loop")
		get_tree().quit(3)
		return
	add_child(glove)
	add_child(stocking)
	glove.name="Glove"
	stocking.name="Stocking"
	glove.setup(false,dress)
	stocking.setup(true,dress)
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

func pose(now,render):
	last_pose=now
	var t=acting.action(now)
	var frame_id=roundi(now*60)
	var beat=acting.press(now)
	var flick=acting.flick(t)
	acting.expression(now,t)
	var probe=testing and not clearance_only and not gauge and ((frame_id>=(0 if inspect_all else 188) and frame_id<=247) or frame_id in [0,10,25,42,54,70,89,101,122,132,141,146,150,155,166,176,496,509,533,551,569,594,617,638,658,677,696,707,715,721])
	if testing and (inspect_all or sock_focus) and frame_id>=477 and frame_id<=722:
		probe=true
	var full=render or probe or gauge
	var g=.15*f(1.32,1.92,t)+.39*f(2.,2.78,t)+.46*f(2.97,3.81,t)
	var ankle_beat=(fit.lengths.thigh_l+fit.lengths.shin_l-fit.garter)/(fit.leg_total-fit.garter)
	var knee_beat=(fit.lengths.thigh_l-fit.garter)/(fit.leg_total-fit.garter)
	var pull=f(7.82,8.18,t)
	var snag=acting.cue(t,10.21,10.56,10.59,10.89)
	var s=knee_beat*f(8.09,8.96,t)+(ankle_beat-knee_beat-.079)*f(9.02,10.08,t)
	s+=.057*f(10.10,10.43,t)+.082*f(10.56,10.94,t)
	s+=(1.-ankle_beat-.125)*f(10.99,11.51,t)+.065*f(11.54,11.73,t)
	if testing and t>=10.43 and t<=10.56:
		locked.append(s)
		tension_samples.append(snag)
	var up=f(5.83,7.56,t)-f(12.1,14.43,t)
	var bow=f(13.87,14.72,t)-f(14.78,15.655,t)
	var lean=.09-.047*acting.cue(t,3.87,4.26,4.40,4.84)+.20*bow+.145*f(.3,1.27,t)-.19*f(3.44,4.37,t)+.175*up+.39*s*(1.-f(11.7,12.45,t))
	var turn=.115*acting.cue(t,3.89,4.45,4.52,4.94)-.095*acting.cue(t,4.60,5.02,5.25,6.19)+.16*(f(.23,1.3,t)-f(2.,3.82,t))+.22*(f(6.6,8.,t)-f(9.,11.7,t))
	var breath=sin(t*2.3)*.005+.004*beat
	var chest=Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,-lean)
	var base=fit.seat
	var ref=fit.origin
	var root=(ref.thigh_l+ref.thigh_r)*.5
	var belly=base+ref.abdomen-root
	var rib=belly+chest*(ref.chest-ref.abdomen+Vector3.UP*breath)
	var neck=rib+chest*(ref.neck-ref.chest)
	var look=(f(.41,1.46,t)-f(3.44,4.61,t))+(f(6.03,7.7,t)-f(11.78,12.6,t))
	var glance=.32*look-.20*g*(1.-f(5.,6.,t))-.48*s*(1.-f(13.,14.,t))
	var head=acting.head_rotation(now,t,look,glance,bow)
	set_pose("pelvis",base+ref.pelvis-root,Basis.IDENTITY)
	set_pose("abdomen",belly,chest)
	set_pose("chest",rib,chest)
	set_pose("neck",neck,chest.slerp(head,.6))
	set_pose("head",neck+chest.slerp(head,.6)*(ref.head-ref.neck),head)
	var left=rib+chest*(ref.upper_arm_l-ref.chest)
	var right=rib+chest*(ref.upper_arm_r-ref.chest)
	right+=Vector3(.006,.010,-.005)*beat+Vector3(.013,.015,-.021)*flick
	left-=Vector3(.004,.011,-.002)*beat
	var hip=base+ref.thigh_l-root
	var rh=base+ref.thigh_r-root
	var boot=Vector3(.17,.06,-.48)
	var rk=joint(rh,boot,Vector3(.17,0,-1),fit.lengths.thigh_r,fit.lengths.shin_r)
	limb("thigh_r","shin_r","foot_r",rh,rk,boot,Basis(Vector3.UP,-.15))
	var lift_leg=up*(.71+.29*f(8.15,9.32,t))
	var knee=hip+Vector3(lerpf(-.14,-.13,up),lerpf(-.29,.82,lift_leg),-1.).normalized()*fit.lengths.thigh_l
	var heel_lift=f(9.94,11.49,t)-f(11.96,12.95,t)
	var shin_dir=Vector3(.85,-.33,-.48).lerp(Vector3(.91,-.107,-.35),heel_lift)
	var ankle=knee+Vector3(-.07,-1.,-.22).lerp(shin_dir,up).normalized()*fit.lengths.shin_l
	var floor_slope=clampf((ankle.y-.013)/fit.foot,.04,.57)
	var foot_rest=Vector3(-.15,0,-1.).normalized()*sqrt(1.-floor_slope*floor_slope)+Vector3.DOWN*floor_slope
	# Flex to present the heel, then point the foot through the closing welt.
	var flex=acting.cue(t,9.38,10.47,10.54,11.27)
	var extend_toes=acting.cue(t,11.16,11.72,11.86,12.4)
	var toe_dir=Vector3(.66,-.40,-.59).lerp(Vector3(.78,-.27,-.48),heel_lift)
	toe_dir.y+=.42*flex-.105*extend_toes
	var toe=ankle+foot_rest.lerp(toe_dir,up).normalized()*fit.foot
	limb("thigh_l","shin_l","foot_l",hip,knee,ankle,orient(Vector3.FORWARD,toe-ankle))
	var stocking_edge=lerpf(fit.garter,fit.leg_total+.001,s)
	dress.shape(hip,knee,ankle,toe,stocking_edge,render or probe)
	# Left elbow sweeps inward for the presentation and retreats as the fingers clear.
	var lift=f(.04,1.02,t)-f(3.99,5.82,t)
	var elbow=left+Vector3(-.29,-.39,-.95).normalized()*fit.lengths.upper_arm_l
	var finger=Vector3(.98,.13+.24*sin(t*1.4),-.16).normalized()
	var wrist=elbow+finger*fit.lengths.forearm_l
	wrist.x-=.082*g
	wrist+=Vector3(-.007,.006,.006)*beat
	var flourish=acting.cue(t,3.825,4.30,4.49,5.49)
	wrist+=Vector3(-.064,.058,-.018)*flourish
	elbow=joint(left,wrist,Vector3(-1,-.8,.35),fit.lengths.upper_arm_l,fit.lengths.forearm_l)
	finger=(wrist-elbow).normalized()
	var lw=Vector3(-.203,.689,-.26).lerp(Vector3(-.30,.585,-.086),f(4.9,6.4,t)).lerp(wrist,lift)
	var ldir=Vector3(.13,-.29,-1).lerp(finger,lift).normalized()
	if lift<1.:ldir=ldir.lerp((lw-joint(left,lw,Vector3(-1,-.8,.35),fit.lengths.upper_arm_l,fit.lengths.forearm_l)).normalized(),1.-lift).normalized()
	# The palm blooms only after the last fingertip has cleared.
	ldir=ldir.lerp(Vector3(.77,.54,-.23).normalized(),.65*flourish).normalized()
	var le=hand("l",left,lw,ldir,Vector3(-1,-.8,.35),-.56*lift+.53*flourish,.13*(1.-lift)+.065*flourish)
	# Once free, the shorter fingers relax first. Use the measured
	# lengths on this rig to time the stagger and let the palm open again.
	if t>3.46 and t<4.63:
		var roll=clampf((g-.635)/.365,0.,1.)
		var travel=(fit.hand_length+.050)*smoothstep(.0,1.,roll)-.034
		for digit in ["little","ring","index","middle"]:
			var length=fit.stalls[digit]-fit.cuff-fit.lengths.forearm_l
			var freed=f(length+.003,length+.028,travel)
			var curl=freed*(1.-f(3.98,4.63,t))*{"little":.50,"ring":.35,"index":.13,"middle":.23}[digit]
			for j in 3:
				var bone=ids["finger_"+digit+"_l_"+str(j)]
				var q=Quaternion(Vector3.BACK,curl*[.44,.93,.47][j])
				sk.set_bone_pose_rotation(bone,q*sk.get_bone_pose_rotation(bone))
	if t<4.16:
		# Relax the knuckles slightly to give the glove room between digits.
		var across=(sk.get_bone_global_pose(ids.finger_index_l_0).origin-sk.get_bone_global_pose(ids.finger_little_l_0).origin).slide(ldir).normalized()
		var fan=1.-.89*f(3.29,3.44,t)-.11*f(3.77,4.16,t)
		for digit in ["index","middle","ring","little"]:
			var k=ids["finger_"+digit+"_l_0"]
			var knuckle=sk.get_bone_global_pose(k)
			var pitch={"index":.035,"middle":.045,"ring":-.022,"little":-.135}[digit]
			knuckle.basis=Basis(ldir.cross(across),pitch*fan)*knuckle.basis
			sk.set_bone_global_pose(k,knuckle)
		# Bring the thumb alongside the palm to get the rolled sleeve over it.
		var tuck=.39*f(.14,.42,g)*(1.-f(3.805,4.16,t))
		var thumb_joint=sk.get_bone_global_pose(ids.finger_thumb_l_0)
		var tip=sk.get_bone_global_pose(ids.finger_thumb_l_2).origin
		thumb_joint.basis=Basis.IDENTITY.slerp(orient(tip-thumb_joint.origin,ldir),tuck)*thumb_joint.basis
		sk.set_bone_global_pose(ids.finger_thumb_l_0,thumb_joint)
		var hinge=sk.get_bone_global_pose(ids.finger_thumb_l_1)
		var pad=sk.get_bone_global_pose(ids.finger_thumb_l_2).origin
		hinge.basis=Basis.IDENTITY.slerp(orient(pad-hinge.origin,ldir),tuck*1.7)*hinge.basis
		sk.set_bone_global_pose(ids.finger_thumb_l_1,hinge)
	if not glove.off:
		glove.fixed_pose=lift>=.999999 and g>=.435
		dress.hand.pose(le,lw,ldir)
		last_ga=glove.prepare(g,full)
	if not stocking.off:last_sa=stocking.prepare(s,full,pull,snag)
	var ga=last_ga
	var sa=last_sa
	# Pinch, pause at the wrist or heel, carry the free cloth, wind up and flick.
	var gp=arc(t,[[0.,Vector3(.17,.604,-.48)],[1.21,ga],[3.81,ga],[4.24,Vector3(.297,1.23,-.465)],[4.52,Vector3(.209,1.069,-.505)],[4.95,Vector3(.631,1.29,-.392)],[5.30,Vector3(.524,1.146,-.388)],[5.83,Vector3(.412,.839,-.37)],[6.51,Vector3(.155,.623,-.48)]])
	var sp=arc(t,[[6.51,Vector3(.155,.623,-.48)],[7.94,sa],[11.73,sa],[12.32,Vector3(.41,1.065,-.575)],[12.65,Vector3(.234,.986,-.524)],[13.06,Vector3(.70,1.257,-.433)],[14.,Vector3(.43,.836,-.395)],[15.,Vector3(.15,.625,-.473)]])
	var pinch=gp if t<6.51 else sp
	var hold=(f(.92,1.28,t)-f(4.76,4.98,t))+(f(7.42,8.05,t)-f(12.89,13.11,t))
	var aiming=Vector3(-.83,-.26,-.47).lerp(Vector3(.97,.22,-.3),f(3.68,4.94,t)-f(5.,6.34,t)+f(11.4,12.99,t)-f(13.23,14.63,t)).normalized()
	# Pass the palm around the presented fingertips instead of through them.
	var passage=f(.86,1.38,t)-f(2.65,3.58,t)
	aiming=aiming.lerp(Vector3(-.95,-.21,.21),passage).normalized()
	var turnhand=f(8.31,10.92,t)-f(12.1,12.69,t)
	aiming=aiming.lerp(Vector3(.34+.37*heel_lift,-.81,-.63),turnhand).normalized()
	# Roll around the pinch, then unwind through a short wrist snap.
	var draw_back=acting.cue(t,4.13,4.54,4.59,4.85)
	var twist=-.43-.69*turnhand-.17*passage+.23*beat-.29*draw_back+.36*flick
	aiming=aiming.rotated(Vector3.BACK,.13*beat-.23*draw_back+.24*flick)
	var position_in_palm=(ref.finger_index_r_0-ref.hand_r).lerp(ref.finger_thumb_r_2-ref.hand_r,.5)
	var grip_offset=Basis(aiming,twist)*orient(fit.palm.r,aiming)*position_in_palm
	var rw=pinch-grip_offset
	# Solve to the pinch point formed by the posed fingers, not an assumed palm offset.
	var hand_axis=Vector3(1.,-.78,.30)
	var spread=.2+hold*1.22-.10*flick*(1.-hold)
	# Iterate from the desired pinch so pronating the hand does not
	# move the cuff. Ease out of the bent wrist into the follow-through.
	var settle=acting.cue(t,3.87,4.18,5.76,6.39)+acting.cue(t,8.35,9.31,11.91,12.44)
	if settle>0.:
		var preferred=aiming
		var limit=lerpf(.84,.55,flick)+.09*snag
		for j in 5:
			var pole=joint(right,rw,hand_axis,fit.lengths.upper_arm_r,fit.lengths.forearm_r)
			var fore=(rw-pole).normalized()
			var bend=fore.angle_to(preferred)
			var relaxed=fore.slerp(preferred,minf(1.,limit/maxf(.001,bend)))
			aiming=preferred.slerp(relaxed,settle).normalized()
			var base_offset=Basis(aiming,twist)*orient(fit.palm.r,aiming)*position_in_palm
			hand("r",right,rw,aiming,hand_axis,twist,spread)
			var tip_offset=close_thumb(hold)-rw
			rw=rw.lerp(pinch-base_offset.lerp(tip_offset,hold),.68)
		rw=pinch-Basis(aiming,twist)*orient(fit.palm.r,aiming)*position_in_palm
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
		if t>=9.31 and t<=11.91:heel_bend=maxf(heel_bend,rad_to_deg(aiming.angle_to(rw-re)))
		if t>.8 and t<4.1:clearance(now)
		if t>=4.18 and t<=5.76:toss_bend=maxf(toss_bend,rad_to_deg(aiming.angle_to(rw-re)))
		if t>=4.82 and t<5.65 and glove.off:toss_height=maxf(toss_height,glove.drift.pos[0].y)
		if frame_id>=210 and frame_id<=216:
			hold_points.append(g)
			hold_rotation.append(twist)
		if t>0.:wrist_step=maxf(wrist_step,last_wrist.distance_to(rw))
		last_wrist=rw
		for seg in [[le,lw,fit.lengths.forearm_l],[left,le,fit.lengths.upper_arm_l],[right,re,fit.lengths.upper_arm_r],[re,rw,fit.lengths.forearm_r],[hip,knee,fit.lengths.thigh_l],[knee,ankle,fit.lengths.shin_l]]:
			bone_error=maxf(bone_error,absf(seg[0].distance_to(seg[1])-seg[2]))
	var velocity=((pinch-prev_hand)/DT).limit_length(3.4)
	prev_hand=pinch
	var proxies=[[hip,knee,fit.thigh_radius],[knee,ankle,fit.calf_radius],[ankle,ankle.lerp(toe,.844),fit.foot*.143],[rh,rk,fit.thigh_radius],[rk,boot,fit.calf_radius],[rib,belly,right.distance_to(left)*.39],[le,lw,fit.elbow_radius],[lw,lw+ldir*fit.hand_length*.8,fit.wrist_radius]]
	glove.drive(DT,pinch,t>=4.82,velocity,proxies,render)
	stocking.drive(DT,pinch,t>=12.97,velocity+Vector3(.63,.28,-1.45),proxies,render or (probe and frame_id>=477))
	if testing:
		for cloth in [stocking,glove]:
			for point in cloth.drift.pos:
				if not point.is_finite():invalid=true
				lowest=minf(lowest,point.y)
	if probe:
		if frame_id<=247:
			glove.crossings(dress.hand.faces(),frame_id)
			if inspect_all or "both" in OS.get_cmdline_user_args():
				var n=glove.skin_hits(frame_id)
				if n<0:invalid=true
				skin_crossings+=maxi(0,n)
		else:
			stocking.crossings(dress.leg_faces(),frame_id)
			if frame_id>=703:
				var span=0.
				for j in stocking.M/2:
					span=maxf(span,stocking.points[j].distance_to(stocking.points[j+stocking.M/2]))
				if frame_id==722:toe_span=span
				print("WELT ",frame_id," ",span," turn ",s," flex ",flex)
	if render:
		tracking=pinch.lerp(lw+ldir*fit.hand_length*.66,.45)
		var along_leg=knee.lerp(ankle,f(8.94,10.47,t)).lerp(toe,f(10.65,11.66,t))
		leg_target=along_leg.lerp(pinch,.43)
		leg_target.y-=.087*f(11.79,12.34,t)
		if t>6.55:tracking=leg_target
		camera(now)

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

func camera(now):
	var t=acting.action(now)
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
	if view==0 and t<6.6:
		if t<1.17:
			eye=Vector3(.49-.23*f(0.,1.17,t),1.29,-1.98)
			at=Vector3(0.,1.067,-.22)
			angle=34.-4.*f(0.,1.17,t)
		elif t>=2.51 and t<4.63:
			var push=f(2.51,3.69,t)-f(3.78,4.63,t)
			eye=Vector3(.18-.29*f(2.51,4.63,t),1.24,-1.82+.17*push)
			at=Vector3(.015+.047*f(3.84,4.60,t),1.137,-.24)
			angle=31.
		elif t>=4.63:
			var out=f(4.63,5.51,t)
			eye=Vector3(.35,1.23,-2.61-.77*out)
			at=Vector3(.222+.202*out,.958-.191*out,-.17)
			angle=33.
	if portrait or view==6:
		var open=f(4.26,5.25,t)
		eye=Vector3(-.32+.64*f(.0,5.29,t),1.27,-1.91-.91*open)
		at=Vector3(.026+.28*open,1.097-.145*open,-.253)
		angle=33.+3.*open
	if (portrait or view==6) and t>6.5:
		var reach=f(7.62,10.19,t)-.4*f(12.,12.64,t)
		eye=Vector3(1.12-1.53*reach,1.18-.07*reach,-2.32-.57*f(12.01,13.08,t))
		at=Vector3(.068+.147*reach+.16*f(12.08,13.25,t),.813+.077*reach-.12*f(12.2,13.58,t),-.304)
		angle=38.-4.*reach+4.*f(12.,13.16,t)
	if rear or view==4:
		if t<6.:
			at=Vector3(-.132+.22*f(1.5,3.86,t),.99,-.46)
			eye=Vector3(-.36,1.76,-.244)
			angle=42.
		else:
			at=leg_target
			eye=at+Vector3(-.62,-.17,-.65)
			angle=34.
	if inspect_leg or view==7:
		at=leg_target
		var approach=f(8.47,10.65,t)
		var yaw=.74-.98*approach+.48*f(10.7,11.83,t)
		var height=.35+.22*f(9.1,10.34,t)-.26*f(11.68,12.26,t)
		var distance=.74+.12*approach+.19*f(11.78,12.4,t)
		eye=at+Vector3(sin(yaw),height,-cos(yaw)).normalized()*distance
		angle=31.
	if closeup or view==5:
		at=tracking
		eye=at+Basis(Vector3.UP,orbit.x)*Basis(Vector3.RIGHT,orbit.y)*Vector3.FORWARD*radius
		angle=32.
	cam.position=eye
	cam.look_at(at)
	cam.fov=angle

func stats():
	if testing:print("Nearest hand samples ",min_clearance," m, frame ",near_frame," samples ",near_id)
	if testing:print("Max grip miss ",offset_max," bone length error ",bone_error," wrist step ",wrist_step)
	print("Unreachable pinch (m) ",max_reach," finger pad span (m) ",gaps," lowest cloth (m) ",lowest if testing else "see test")
	for cloth in [glove,stocking]:
		print(cloth.name," skew ",cloth.max_skew," min cuff radius ",cloth.radius_min," max grip speed/frame ",cloth.peak_speed," rest ",cloth.drift.rest," release ",cloth.drift.release_step," gap ",cloth.max_gap," tests ",cloth.probes," hits ",cloth.total_cross," tube+join ",cloth.trunk_cross)

# Calipers across opposing vertices of the same material row, projected
# perpendicular to the arm. Independent of camera and image resolution.
func measure_section(i):
	var peak=0.
	var avg=0.
	var area=0.
	for row in glove.rows+1:
		var width=0.
		var cross=0.
		for j in glove.M:
			var begin=row*glove.M
			var a=glove.points[begin+j]-dress.hand.base
			var b=glove.points[begin+(j+1)%glove.M]-dress.hand.base
			var d=glove.points[begin+(j+glove.M/2)%glove.M]-dress.hand.base-a
			width=maxf(width,d.slide(dress.hand.along).length())
			cross+=a.cross(b).dot(dress.hand.along)
		avg+=width
		peak=maxf(peak,width)
		area=maxf(area,absf(cross)*.5)
	print("CALIPER ",i," ",peak*1000.," ",avg*1000./(glove.rows+1)," ",area*10000.)

func run():
	var args_render=OS.get_cmdline_user_args()
	var review=record and "review" in args_render
	if record:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://take"))
	for i in clip_end+1:
		if sample and i>801:break
		if sample and i>0 and i<720 and not i in shot_list:continue
		if sock_focus and not sample and i>0 and i<476:continue
		if sock_focus and not sample and i>722:break
		if sock_focus and quick and i!=0 and not i in shot_list and not i in [722,723]:continue
		if (gauge or ((rear or closeup) and clip and "glove" in args_render)) and i>268:break
		if gauge and i>0 and (i<150 or i%2==1 or i>246):continue
		if clearance_only and i!=0 and (i<128 or i>246):continue
		if "release" in args_render and i>0 and (i<193 or i>232):continue
		if quick and not sock_focus and "release" not in args_render and not i in [0,70,166,190,191,192,193,194,195,196,197,198,199,200,201,207,211,215,218,221,225,229,237,243,247,496,509,533,551,569,594,617,638,658,677,696,707,715,721]:continue
		var refresh="patch" not in args_render or (i>=452 and i<=804)
		var draw=(record and refresh and (closeup or i%2==0) and (not "glove" in args_render or i<=420) and (not clip or (i>=66 and i<=268) or (i>=486 and i<=744))) or (sample and i in shot_list)
		var details=review and not variant and refresh and i>=474 and i<=750
		if record and variant:
			draw=i in shot_list
			details=false
		var acting_take=review and not variant and refresh and i>=408 and i<=858 and i%2==0
		inspect_leg=sample and "leg" in args_render
		pose(i*DT,draw or details or acting_take)
		if acting_take:
			portrait=true
			camera(i*DT)
			await RenderingServer.frame_post_draw
			if get_viewport().get_texture().get_image().save_jpg("res://take/p%04d.jpg"%i,.96)!=OK:
				get_tree().quit(1)
				return
			portrait=false
			camera(i*DT)
		if (gauge and i>0) or (inspect_all and i>=150 and i<=246 and i%2==0):measure_section(i)
		if details:
			inspect_leg=true
			camera(i*DT)
			await RenderingServer.frame_post_draw
			var detail=get_viewport().get_texture().get_image()
			if detail.save_jpg("res://take/d%04d.jpg"%i,.96)!=OK:
				get_tree().quit(1)
				return
			inspect_leg=false
			if draw:
				rear=true
				camera(i*DT)
				await RenderingServer.frame_post_draw
				var reverse_image=get_viewport().get_texture().get_image()
				if reverse_image.save_jpg("res://take/r%04d.jpg"%int(i/2),.96)!=OK:
					get_tree().quit(1)
					return
				rear=false
				camera(i*DT)
		if draw:
			await RenderingServer.frame_post_draw
			var image=get_viewport().get_texture().get_image()
			var result=image.save_jpg("res://take/v%04d.jpg"%i if record and variant else ("res://take/"+("d" if closeup else ("r" if rear else "f"))+"%04d.jpg"%(i if closeup else int(i/2))) if record else ("res://"+("d" if closeup else ("r" if rear else "f"))+"%04d.jpg"%i),.96)
			if result!=OK:
				push_error("Frame write failed")
				get_tree().quit(1)
				return
	if clearance_only:
		print("CLEARANCE ",min_clearance," frame ",near_frame," samples ",near_id)
		get_tree().quit(0 if min_clearance>.027 else 1)
		return
	if sock_focus:
		stats()
		print("Leg reverse total ",stocking.reverse_total)
		get_tree().quit(0 if stocking.total_cross==0 and stocking.reverse_total==0 else 1)
		return
	if quick or gauge:
		get_tree().quit()
		return
	stats()
	if testing:
		if inspect_all:print("Reverse crossings ",skin_crossings)
		print("Peak wrist angle during display and toss (degrees) ",toss_bend," released cuff height (m) ",toss_height)
		var catch_ok=hold_points.size()==7 and hold_points.max()-hold_points.min()<.000001 and hold_rotation.max()-hold_rotation.min()>.008
		print("Knuckle hold ",hold_points," wrist ",hold_rotation," moving ",catch_ok)
		var ok=catch_ok and skin_crossings==0 and min_clearance>.027 and bone_error<.0001 and wrist_step<.07 and offset_max.max()<.001 and not invalid and lowest>=0. and max_reach.max()<.005 and gaps.max()<.035
		for cloth in [glove,stocking]:
			ok=ok and cloth.off and cloth.drift.free and cloth.drift.sleeping and cloth.topology_ok and cloth.max_skew>.04 and cloth.positive==cloth.probes and cloth.probes>=12 and cloth.peak_speed<.03 and cloth.total_cross==0 and cloth.max_gap<.001
		var resisted=locked.size()>=7 and locked.max()-locked.min()<.000001 and tension_samples.max()-tension_samples.min()>.12
		print("Heel catch ",resisted," wrist degrees ",heel_bend," final opening m ",toe_span," reverse hits ",stocking.reverse_total," probes ",stocking.reverse_count)
		if inspect_all:ok=ok and resisted and stocking.reverse_count==246 and toe_span>.008 and toe_span<.049
		ok=ok and stocking.reverse_total==0 and stocking.reverse_count==stocking.probes
		print("PASS" if ok else "FAIL")
		get_tree().quit(0 if ok else 1)
	else:get_tree().quit()

func _process(delta):
	if paused:return
	target+=minf(delta,.08)*speed
	while tick*DT<=target:
		pose(tick*DT,(tick+1)*DT>target or tick==clip_end)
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
			target=0. if event.keycode==KEY_1 else 6.48
			while tick*DT<target:
				pose(tick*DT,false)
				tick+=1
			paused=false
		KEY_S:speed=.33 if speed==1. else 1.
		KEY_C:
			view=(view+1)%8
			camera(last_pose)
		KEY_T:
			view=7
			camera(last_pose)
		KEY_P:
			view=6
			camera(last_pose)
		KEY_G:
			view=5
			orbit=Vector2(.24,.57)
			radius=.53
			camera(last_pose)
		KEY_RIGHT:
			paused=true
			if tick>clip_end:restart()
			pose(tick*DT,true)
			target=tick*DT
			tick+=1

func _unhandled_input(event):
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		view=5
		orbit.x-=event.relative.x*.008
		orbit.y=clampf(orbit.y+event.relative.y*.008,-1.45,1.45)
		camera(last_pose)
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		view=5
		radius=clampf(radius*(.91 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.10),.18,1.7)
		camera(last_pose)
