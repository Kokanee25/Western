extends "rig.gd"

const DT=1./60.
const Shirt=preload("shirt.gd")
var theatre=preload("theatre.gd").new()
var shirt
var pull=false
var testing=false
var frames=0
var orbit=0.
var pitch=.0
var zoom=1.
var elapsed=0.
var tick=0
var frozen=false
var slow=false
var manual=false
var auto_next=false
var detail=false
var arms=[]
var carry=Vector3.ZERO
var hands=[]
var shapes={}
var miss=0.
var reach=0.
var travel=0.
var max_bone=0.
var last=[]
var moment=0.
var crown=PackedVector3Array()
var clearance=[]
var button_gap=0.
var max_adjust=0.
var targets=[]
var loop_gap=0.
var fastening_ok=true
var opened=0
var peak_clearance=-1.
var catch_size=0
var min_y=10.
var max_y=-10.
var peak_wrist=0.
var peak_side=""
var peak_goal=0.


func _ready():
	var args=OS.get_cmdline_user_args()
	variant="variant" in args
	if not ("baseline" in args or variant):
		clearance=JSON.parse_string(FileAccess.get_file_as_string("res://clearance.json"))
		if clearance.size()!=301:
			push_error("Invalid hand clearance bake")
			get_tree().quit(1)
			return
	testing="test" in args
	detail="detail" in args
	pull="pull" in args
	var error=fit.load_profile(profile)
	if error=="":
		actor=fit.cfg.actor
		error=build()
	if error!="":
		push_error(error)
		get_tree().quit(1)
		return
	add_child(cam)
	add_child(theatre)
	theatre.build(cam)
	for i in face.mesh.get_blend_shape_count():
		shapes[String(face.mesh.get_blend_shape_name(i))]=i
	start(pull)
	if testing and pull:measure_crown()
	if "film" in args or "sample" in args or testing:
		set_process(false)
		call_deferred("capture")
	else:pose(0.,true)

func start(mode):
	if is_instance_valid(shirt):
		for pair in shirt.pearls:
			for bead in pair:bead.free()
		shirt.free()
	pull=mode
	shirt=Shirt.new()
	add_child(shirt)
	shirt.name="Pullover" if pull else "Blouse"
	shirt.build(self,pull)
	frames=516 if pull else 612
	tick=0
	elapsed=0.
	last.clear()
	frozen=false

func cue(t,a,b,c,d):
	return f(a,b,t)-f(c,d,t)

func shape(key,v):
	if shapes.has(key):face.set_blend_shape_value(shapes[key],clampf(v,0.,1.))

func look(t,down,show):
	var blink=0.
	var beats=[.6,2.08,3.27,4.61,6.08,7.92] if pull else [.71,2.29,4.11,5.93,7.52,9.75]
	for at in beats:blink+=cue(t-at,.0,.061,.088,.18)
	shape("blink_l",blink)
	shape("blink_r",blink)
	shape("look_down",down*.42)
	shape("look_up",.13*shirt.raised*(1.-shirt.swing))
	shape("look_left",.34*show if not pull else 0.)
	shape("look_right",.34*show if pull else 0.)
	shape("smile",.18+.39*show+.28*cue(t,3.1,4.3,4.4,5.1))
	shape("smile_r",.19*(1.-down))
	shape("brows_up",.08+.21*show)
	shape("lips_apart",.06+.075*down)

func arm_target(t,i):
	var side=1. if i==0 else -1.
	var relaxed=Vector3(.266*side,-.406,-.129)
	var point=relaxed
	var grip=0.
	var point_dir=Vector3(side*.18,-.96,-.22)
	var pole=Vector3(.52*side,-1.,.64)
	if not pull:
		# One hand steadies the facing and the other works the pearl.
		for n in Shirt.TIMES.size():
			var at=Shirt.TIMES[n]
			if t>=4.76:break
			var begin=.18 if n==0 else Shirt.TIMES[n-1]+.207
			var approach=f(begin+.055*i,at-.16+.04*i,t)
			if approach<=0.:continue
			var k=Shirt.BUTTON_ROWS[n]
			var edge=0 if i==0 else Shirt.N
			var button=shirt.place(edge,k)
			var across=(shirt.place(edge+int(side),k)-button).normalized()
			var up=(shirt.place(edge,k+1)-button).normalized()
			var facing=up.cross(across)*side
			var peel=cue(t,at-.108,at+.015,at+.11,at+.24)
			if i==0:
				button+=across*.017+facing*.019+up*.003
			else:
				button+=across*.014+facing*(.019+.014*peel)+up*.004
			var lift=sin(approach*PI)
			point=point.lerp(button,approach)+Vector3(.029*side,.003,-.041)*lift
			grip=maxf(grip,cue(t,at-.29,at-.095,at+.137,at+.333))
		var work=cue(t,.1,.95,4.29,5.11)
		var pitch_hand=.17+.10*side+.10*sin(8.*t)
		point_dir=point_dir.lerp(Vector3(-.83*side,pitch_hand,.39),work).normalized()
		pole=pole.lerp(Vector3(.66*side,-1.25,-.17),work)
		point=point.lerp(Vector3(.309*side,.027,-.219),f(4.22,4.75,t))
		point=point.lerp(Vector3(.465*side,-.083,-.034),f(4.82,5.56,t))
		point=point.lerp(Vector3(.262*side,-.213,.284),f(5.55,6.23,t))
		var back=cue(t,5.86,6.42,7.57,8.16)
		point_dir=point_dir.lerp(Vector3(-.87*side,-.48,.16),back).normalized()
		pole=pole.lerp(Vector3(.90*side,.04,1.1),f(4.34,5.51,t))
		pole=pole.lerp(Vector3(.28*side,-.77,1.23),f(7.04,7.89,t))
		if i==0:
			point=point.lerp(Vector3(-.018,-.18,.253),f(6.13,6.67,t))
			point=point.lerp(Vector3(.094,-.199,.264),f(6.78,7.26,t))
			point=point.lerp(Vector3(.41,-.082,.086),f(7.34,7.99,t))
			point=point.lerp(Vector3(.237,-.095,-.181),f(8.03,8.94,t))
			point_dir=point_dir.lerp(Vector3(-.78,-.55,-.34),f(7.76,8.98,t)).normalized()
			grip+=cue(t,6.25,6.59,6.89,7.15)
		else:
			point=point.lerp(Vector3(-.052,-.202,.259),f(6.25,6.65,t))
			point=point.lerp(Vector3(-.299,-.269,.158),f(6.62,6.94,t))
			point=point.lerp(Vector3(.026,-.207,.268),f(6.95,7.34,t))
			point=point.lerp(Vector3(-.44,-.155,.211),f(7.39,8.13,t))
			point=point.lerp(Vector3(-.569,.155,-.14),f(8.13,8.98,t))
			point=point.lerp(Vector3(-.43,.078,-.262),f(9.,10.14,t))
			point_dir=point_dir.lerp(Vector3(-.78,.21,-.42),f(7.66,8.72,t)).normalized()
			grip+=f(7.05,7.32,t)
	else:
		var hem=shirt.place(7 if i==0 else 57,0)
		var gather=f(.24,1.21,t)
		point=point.lerp(hem,gather)
		grip=f(.94,1.30,t)
		point_dir=point_dir.lerp(Vector3(-.86*side,-.38,.19),gather).normalized()
		var stretch=f(1.20,3.45,t)
		point_dir=point_dir.lerp(Vector3(-.33*side,.76,.41),stretch).normalized()
		pole=pole.lerp(Vector3(.46*side,-1.,.13),f(.48,1.4,t))
		pole=pole.lerp(Vector3(.57*side,-.57,-.64),f(1.54,2.95,t))
		pole=pole.lerp(Vector3(side,-.51,-.62),f(3.13,4.41,t))
		# Carry the opening forward past the face, then withdraw one hand.
		point=point.lerp(Vector3(side*.20,.485,-.465),shirt.swing)
		if i==1:
			point=point.lerp(Vector3(-.433,.19,-.25),f(5.60,6.21,t))
			point=point.lerp(Vector3(-.28,-.153,-.176),f(5.96,6.88,t))
			grip*=1.-f(5.38,5.61,t)
			point_dir=point_dir.slerp(Vector3(-.5,.18,-.84).normalized(),f(5.40,6.06,t))
			point_dir=point_dir.slerp(Vector3(-.4,-.79,-.68).normalized(),f(6.06,6.73,t)).normalized()
		else:
			point=point.lerp(Vector3(.414,.29,-.327),f(5.48,6.27,t))
			point=point.lerp(Vector3(.567,.11,-.15),f(6.31,7.27,t))
			point=point.lerp(Vector3(.45,.066,-.27),f(7.29,8.57,t))
			point_dir=point_dir.lerp(Vector3(.72,.24,-.64),f(5.25,6.56,t)).normalized()
		pole=pole.lerp(Vector3(.48*side,-1.,.41),f(5.22,6.39,t))
	return [point,point_dir,pole,clampf(grip,0.,1.)]

func pinch(side,hold):
	var tag="finger_thumb_"+side+"_"
	var root=sk.get_bone_global_pose(ids[tag+"0"])
	var thumb=sk.get_bone_global_pose(ids[tag+"2"]).origin
	var index=sk.get_bone_global_pose(ids["finger_index_"+side+"_2"]).origin
	root.basis=Basis.IDENTITY.slerp(orient(thumb-root.origin,index-root.origin),.94*hold)*root.basis
	sk.set_bone_global_pose(ids[tag+"0"],root)
	var tip=sk.get_bone_global_pose(ids[tag+"2"]).origin
	var center=tip.lerp(index,.57)
	if not pull:
		# Account for the distal phalanges beyond the last joints. Lead
		# with the index finger while the thumb supports the pearl.
		var work=cue(moment,.42,1.02,4.32,4.88)
		var basis=sk.get_bone_global_pose(ids["hand_"+side]).basis.orthonormalized()
		var normal=basis.x*(1. if side=="r" else -1.)
		center+=work*(.026*basis.y-.010*normal)
	return center

func working_fingers(side,amount,hold):
	# Let the lower three fingers curl independently toward the palm.
	# Their knuckles retain the lengths and spacing of the skinned hand.
	if amount<=0.:return
	var palm=sk.get_bone_global_pose(ids["hand_"+side]).basis.orthonormalized()
	var out=palm.x*(1. if side=="r" else -1.)
	var forward=palm.y
	for n in 3:
		var prefix="finger_"+["middle","ring","little"][n]+"_"+side+"_"
		var bend=.08+.052*n+.14*hold
		var down=.42+.10*n
		for k in 3:
			var id=ids[prefix+str(k)]
			var bone=sk.get_bone_global_pose(id)
			var bind=sk.get_bone_rest(id)
			var vec=bone.basis*(bind.basis.inverse()*bind.origin)
			if k<2:vec=sk.get_bone_global_pose(ids[prefix+str(k+1)]).origin-bone.origin
			var curl=bend-[0.,1.36,2.19][k]-(.13+.19*hold)*k
			var target=forward*cos(curl)+out*sin(curl)-palm.z*down
			var aim=Basis.IDENTITY.slerp(orient(vec,target),amount)
			bone.basis=aim*bone.basis
			sk.set_bone_global_pose(id,bone)

func solve_arm(t,i,root):
	var side="r" if i==0 else "l"
	var sign=1. if i==0 else -1.
	var a=arm_target(t,i)
	var goal=root*a[0]
	var dir=(root.basis*a[1]).normalized()
	var pole=root.basis*a[2]
	var hold=a[3]
	var s=root*(fit.origin["upper_arm_"+side]-fit.origin.chest)
	s+=root.basis*Vector3(.012*sign,-.028,.017)*cue(t,4.55,5.35,6.,6.67) if not pull else Vector3.UP*.035*cue(t,2.04,3.72,5.68,6.19)
	var wrist=goal-dir*.116
	var twist=sign*(-.32+.43*hold)
	var curl=.20+1.11*hold
	if not pull:
		var task=cue(t,.24,1.,4.33,5.17)
		twist-=sign*task*(1.90+.078*sign+.13*sin(t*8.4))
		curl-=.54*task*hold
	var e
	var pad
	var bend_limit=.91
	for it in 6:
		e=hand(side,s,wrist,dir,pole,twist,curl)
		pad=pinch(side,hold)
		var delta=goal-pad
		wrist+=delta*.85
		var fore=(wrist-e).normalized()
		var bend=fore.angle_to(dir)
		if bend>bend_limit and it<4:dir=fore.slerp(dir,bend_limit/bend).normalized()
	# Keep the solved wrist orientation. Move the anchor forward by the
	# measured skin clearance and reconstruct the elbow at full bone length.
	# The same correction applies when stepping frame by frame or replaying.
	var offset=Vector3.ZERO
	if not pull and not clearance.is_empty() and t<5.34:
		var adjust=float(clearance[mini(300,roundi(t/DT))][i])*(1.-f(5.,5.34,t))
		# Separate the palms on the approach to the first button.
		var fan=cue(t,.83,1.01,1.12,1.28)
		offset=root.basis*Vector3(sign*.014*fan,0.,-adjust-.003*fan)
		goal+=offset
		wrist+=offset
		max_adjust=maxf(max_adjust,adjust)
	var max_length=fit.lengths["upper_arm_"+side]+fit.lengths["forearm_"+side]-.0011
	var extra=wrist.distance_to(s)-max_length
	if extra>0.:wrist=s+(wrist-s).normalized()*max_length
	e=hand(side,s,wrist,dir,pole,twist,curl)
	pad=pinch(side,hold)
	if not pull:working_fingers(side,cue(t,.57,.99,4.24,4.81),hold)
	var inverse=root.affine_inverse()
	arms.append([inverse*s,inverse*e,inverse*wrist,inverse*(wrist+dir*.185)])
	hands.append(inverse*pad)
	# Retain the original button cue separately from the corrected wrist.
	if testing and not pull:targets.append(pad-offset)
	if testing:
		if hold>.98:
			miss=maxf(miss,goal.distance_to(pad))
			reach=maxf(reach,extra)
		if last.size()==2 and last[i].distance_to(wrist)>travel:
			travel=last[i].distance_to(wrist)
			peak_wrist=t
			peak_side=side
			peak_goal=goal.distance_to(wrist)
			if travel>.044:print("WRIST ",t," ",side," ",travel," ",last[i]," ",wrist," ",dir," goal ",a[0])
		max_bone=maxf(max_bone,absf(s.distance_to(e)-fit.lengths["upper_arm_"+side]))
		max_bone=maxf(max_bone,absf(e.distance_to(wrist)-fit.lengths["forearm_"+side]))

func pose(t,render):
	moment=t
	shirt.step_at(t)
	var o=fit.origin
	var down=cue(t,.31,.94,3.17,4.2) if not pull else cue(t,.31,1.,1.77,2.74)
	var show=cue(t,8.22,8.93,9.33,10.08) if not pull else cue(t,6.23,6.94,7.44,8.43)
	var shrug=cue(t,4.55,5.37,6.1,6.93) if not pull else cue(t,2.14,3.19,4.86,5.32)
	if not pull:down*=1.-.78*cue(t,1.90,2.19,2.28,2.63)
	var shift=.035*sin(.93*t)
	var offset=Vector3(shift,-.017-.014*shrug,.018*cos(1.3*t))
	set_pose("pelvis",o.pelvis+offset,Basis.IDENTITY)
	for side in ["l","r"]:
		var hip=o["thigh_"+side]+offset
		var toe=o["foot_"+side]+(Vector3(-.054,0.,.085) if side=="l" else Vector3(.035,0.,-.072))
		var knee=joint(hip,toe,Vector3(.13 if side=="r" else -.13,0.,-1.),fit.lengths["thigh_"+side],fit.lengths["shin_"+side])
		limb("thigh_"+side,"shin_"+side,"foot_"+side,hip,knee,toe,Basis(Vector3.UP,.16 if side=="r" else -.18))
	var yaw=.12*sin(1.2*t)-.23*shrug+.11*show
	if not pull:yaw+=.092*sin(3.12*t)*cue(t,.1,1.,4.58,5.41)
	var rot=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-.052*down+.067*shrug)*Basis(Vector3.BACK,.036*sin(1.8*t))
	var belly=o.abdomen+offset
	var chest=belly+rot*(o.chest-o.abdomen)+Vector3.UP*.004*sin(t*2.61)
	var root=Transform3D(rot,chest)
	set_pose("abdomen",belly,rot)
	set_pose("chest",chest,rot)
	var neck=root*(o.neck-o.chest)
	var head=Basis(Vector3.UP,.08*sin(1.7*t)+(.38 if not pull else -.38)*show)*Basis(Vector3.RIGHT,-.46*down-.038-.105*show+.13*shrug)*Basis(Vector3.BACK,.10*sin(1.57*t))
	var throat=rot.slerp(head,.53)
	set_pose("neck",neck,throat)
	set_pose("head",neck+throat*(o.head-o.neck),head)
	look(t,down,show)
	arms.clear()
	hands.clear()
	targets.clear()
	for i in 2:solve_arm(t,i,root)
	carry=hands[0 if pull else 1]
	last=[root*arms[0][2],root*arms[1][2]]
	shirt.update(root,DT,render)
	if render:
		if testing:check_pose(t,root)
		camera()

func camera():
	var t=moment
	var wide=cue(t,4.58,5.73,7.35,8.9) if not pull else cue(t,1.44,3.21,5.73,7.36)
	var angle=.18*cos(t*.97)
	if not pull:angle-=2.53*cue(t,4.27,6.46,6.96,8.63)
	var at=Vector3(0.,1.335-.151*wide,.0)
	if pull:at.y=1.273+.258*wide
	var finish=f(7.48,8.62,t) if not pull else f(5.61,6.53,t)
	at.y-=.20*finish
	at.x+=(-.105 if not pull else .105)*finish
	var distance=1.94+.31*wide+.55*finish
	if not pull:
		var close=cue(t,.35,1.17,3.96,4.99)
		distance-=.345*close+.27*wide
		at.y+=close*(.037-.072*f(1.18,4.18,t))
		angle+=.16*sin(t*1.26)*close
	if detail:
		angle=0.
		distance=1.80+.38*wide+.51*finish
		if not pull:
			var tight=1.-f(4.38,5.22,t)
			angle=-.18*tight-2.95*cue(t,4.42,6.10,7.36,8.49)
			distance=lerpf(distance-.44*wide,1.03,tight)
			at.y=lerpf(at.y,1.345-.238*f(.99,4.18,t),tight)
	if manual:
		angle=orbit
		distance=2.07*zoom
		at.y=1.29+(.19*wide if pull else -.08*wide)
	var v=Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,pitch if manual else .065)*Vector3.FORWARD
	cam.position=at+v*distance
	# Rotate the set with the audience line to keep the wings and lamps
	# behind the performer during the rear three-quarter turn.
	theatre.rotation.y=angle if manual else angle-.14*sin(t*.67)
	cam.look_at(at)
	cam.fov=34.

func measure_crown():
	# Store the actual head and hair silhouette in the head bone frame.
	var skin=face.skin
	var poses=[]
	for k in skin.get_bind_count():
		var bone=sk.find_bone(skin.get_bind_name(k))
		if bone<0:bone=skin.get_bind_bone(k)
		poses.append(sk.get_bone_global_pose(bone)*skin.get_bind_pose(k))
	var inv=sk.get_bone_global_pose(ids.head).affine_inverse()
	for surface in face.mesh.get_surface_count():
		var data=face.mesh.surface_get_arrays(surface)
		var points=data[Mesh.ARRAY_VERTEX]
		var weights=data[Mesh.ARRAY_WEIGHTS]
		var bones=data[Mesh.ARRAY_BONES]
		var n=int(weights.size()/points.size())
		for k in points.size():
			var v=Vector3.ZERO
			for j in n:
				var slot=n*k+j
				if weights[slot]>0.:v+=(poses[bones[slot]]*points[k])*weights[slot]
			crown.append(inv*v)

func check_pose(t,root):
	var low=INF
	var high=-INF
	for p in shirt.verts:
		low=minf(low,p.y)
		high=maxf(high,p.y)
	min_y=minf(min_y,low)
	max_y=maxf(max_y,high)
	if pull:
		if t>=1.21:
			shirt.pin_error=maxf(shirt.pin_error,shirt.verts[shirt.cell(7,0)].distance_to(root*hands[0]))
		if t>=1.21 and t<=5.45:
			shirt.pin_error=maxf(shirt.pin_error,shirt.verts[shirt.cell(57,0)].distance_to(root*hands[1]))
		if t>4.65 and t<4.83 and not crown.is_empty():
			var hair=-INF
			for p in sk.get_bone_global_pose(ids.head)*crown:hair=maxf(hair,p.y)
			var bottom=INF
			for j in Shirt.N:bottom=minf(bottom,shirt.verts[shirt.cell(j,0)].y)
			peak_clearance=maxf(peak_clearance,bottom-hair)
			shirt.neck_clear=peak_clearance>.012
	else:
		for i in 5:
			if roundi(t/DT)==roundi(Shirt.TIMES[i]/DT):
				catch_size+=1
				button_gap=maxf(button_gap,shirt.pearls[i][1].position.distance_to(targets[0]))
				loop_gap=maxf(loop_gap,shirt.verts[shirt.cell(Shirt.N,Shirt.BUTTON_ROWS[i])].distance_to(targets[1]))
			var row=Shirt.BUTTON_ROWS[i]
			var gap=shirt.verts[shirt.cell(0,row)].distance_to(shirt.verts[shirt.cell(Shirt.N,row)])
			if t<Shirt.TIMES[i]-.22 and gap>.012:fastening_ok=false
			if roundi(t/DT)==roundi((Shirt.TIMES[i]+.32)/DT):
				print("FRONT ",i+1," separated ",gap)
				if gap>.020:opened+=1
		if t>=6.62 and t<=6.86:
			var first=shirt.sleeves[1][Shirt.L][0]
			shirt.pin_error=maxf(shirt.pin_error,shirt.verts[first].distance_to(root*hands[0]))
		if t>=7.34:
			var cuff=shirt.sleeves[0][Shirt.L][0]
			shirt.pin_error=maxf(shirt.pin_error,shirt.verts[cuff].distance_to(root*hands[1]))

func capture():
	var args=OS.get_cmdline_user_args()
	var sample="sample" in args
	var film="film" in args
	var shots=[0,49,72,78,89,112,129,161,176,199,244,257,274,309,351,392,419,446,478,548] if not pull else [0,71,96,135,166,193,215,236,259,283,302,321,341,370,409,451]
	var name="p" if pull else "b"
	if detail:name+="d"
	if "insert" in args:frames=284
	var folder="work" if sample else "take"
	if sample or film:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://"+folder))
	for i in frames+1:
		var draw=(film and (i%2==0 or "insert" in args)) or (sample and i in shots)
		pose(i*DT,draw or (testing and not sample))
		if draw:
			await RenderingServer.frame_post_draw
			var path="res://%s/%s%04d.jpg"%[folder,name,i if sample or "insert" in args else int(i/2)]
			if get_viewport().get_texture().get_image().save_jpg(path,.96)!=OK:
				push_error("Cannot save "+path)
				get_tree().quit(1)
				return
	print("METRICS ",name," miss ",miss," unreachable ",reach," bone ",max_bone," step ",travel," height ",min_y," ",max_y," edge ",shirt.peak_edge," hair clear ",shirt.neck_clear," buttons ",catch_size)
	print("PEAK ",shirt.peak_time," edge ",shirt.peak_pair," UV ",shirt.uv[shirt.peak_pair.x]," ",shirt.uv[shirt.peak_pair.y])
	print("WRIST PEAK ",peak_side," ",peak_wrist," ",peak_goal)
	print("GRIP max pin error ",shirt.pin_error, " m, pre-correction cue gap ",button_gap," m, best hem clearance ",peak_clearance if pull else "n/a")
	if not pull:print("FASTENINGS correction ",max_adjust," closed ",fastening_ok," released ",opened," loop side ",loop_gap)
	var ok=shirt.pin_error<.001 and button_gap<.016 and shirt.topology and shirt.finite and max_bone<.0001 and miss<.006 and travel<.065 and min_y>0. and (shirt.neck_clear if pull else catch_size==5 and opened==5 and fastening_ok and loop_gap<.042)
	if testing and not sample:print("PASS" if ok else "FAIL")
	get_tree().quit(1 if testing and not sample and not ok else 0)

func _process(delta):
	if frozen:return
	elapsed+=minf(delta,.08)*(.34 if slow else 1.)
	while tick<=frames and tick*DT<=elapsed:
		pose(tick*DT,(tick+1)*DT>elapsed or tick==frames)
		tick+=1
	if elapsed>frames*DT+.72:start(not pull if auto_next else pull)

func _unhandled_key_input(event):
	if not event.pressed or event.echo:return
	match event.keycode:
		KEY_ESCAPE:get_tree().quit()
		KEY_1,KEY_2:
			auto_next=false
			start(event.keycode==KEY_2)
		KEY_A:auto_next=true
		KEY_R:start(pull)
		KEY_S:slow=not slow
		KEY_SPACE:frozen=not frozen
		KEY_C:
			manual=false
			detail=not detail
			camera()
		KEY_RIGHT:
			frozen=true
			if tick<=frames:
				elapsed=tick*DT
				pose(elapsed,true)
				tick+=1

func _unhandled_input(event):
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		manual=true
		orbit-=event.relative.x*.008
		pitch=clampf(pitch+event.relative.y*.008,-1.4,1.4)
		camera()
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		manual=true
		zoom=clampf(zoom*(.90 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.11),.35,2.1)
		camera()
