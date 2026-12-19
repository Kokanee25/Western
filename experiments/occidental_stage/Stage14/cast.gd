extends Node3D
var sk:Skeleton3D
var face:MeshInstance3D
var parts=[]
var rest={}
var ids={}
var shapes={}
var worst_reach=0.
var bone_error=0.
const LIFT=1.88
const RELEASE=5.20

func load_actor(folder,actor):
	var base=folder+"/people/"+actor
	var doc=GLTFDocument.new()
	var state=GLTFState.new()
	if doc.append_from_file(base+".glb",state)!=OK:return false
	var figure=doc.generate_scene(state)
	add_child(figure)
	sk=figure.find_children("*","Skeleton3D",true,false)[0]
	for i in sk.get_bone_count():
		var tag=sk.get_bone_name(i)
		ids[tag]=i
		rest[tag]=sk.get_bone_global_rest(i)
	for m in figure.find_children("*","MeshInstance3D",true,false):
		if m.name not in ["body_skin","body_head"]:
			m.visible=false
			continue
		var img=Image.load_from_file(base+("_head.png" if m.name=="body_head" else "_skin.png"))
		if not img:return false
		img.generate_mipmaps()
		var mat=StandardMaterial3D.new()
		mat.albedo_texture=ImageTexture.create_from_image(img)
		mat.roughness=.87
		mat.metallic_specular=.28
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		m.material_override=mat
		parts.append(m)
		if m.name=="body_head":face=m
	for i in face.mesh.get_blend_shape_count():
		shapes[face.mesh.get_blend_shape_name(i)]=i
	return true

func expression(tag,value):
	if shapes.has(tag):face.set_blend_shape_value(shapes[tag],value)

func set_joint(tag,at,rot):
	sk.set_bone_global_pose(ids[tag],Transform3D(rot*rest[tag].basis,at))

func lay_out():
	# Facing up, the raised end of the table supports the neck.
	basis=Basis(Vector3.FORWARD,Vector3.RIGHT,Vector3.DOWN)
	position=Vector3(-.945,.951,0.)
	var pivot=Vector3(0.,1.298,0.)
	var support=Basis(Vector3.RIGHT,-.255)
	var tr=Transform3D(support,pivot-support*pivot)
	for tag in ["chest","neck","head"]:
		sk.set_bone_global_pose(ids[tag],tr*rest[tag])
	expression("blink_l",1.)
	expression("blink_r",1.)
	expression("lips_apart",.07)

func ramp(t,a,b):
	return smoothstep(a,b,t)

func cue(t,a,b,c,d):
	return ramp(t,a,b)-ramp(t,c,d)

func place_bone(tag,next,start,end):
	var aim=Quaternion((rest[next].origin-rest[tag].origin).normalized(),(end-start).normalized())
	set_joint(tag,start,Basis(aim))

func arm(side,shoulder,goal,direction,pole,curl):
	var upper="upper_arm_"+side
	var fore="forearm_"+side
	var hand="hand_"+side
	var sign=1. if side=="r" else -1.
	var palm=rest["finger_middle_"+side+"_0"].origin-rest[hand].origin
	var rot=Basis(direction,sign*(-.22-.48*curl))*Basis(Quaternion(palm.normalized(),direction))
	# First pose the fingers so we can solve for the actual pinch offset.
	set_joint(hand,rest[hand].origin,rot)
	for digit in ["thumb","index","middle","ring","little"]:
		var key="finger_"+digit+"_"+side+"_"
		for j in 3:
			var id=ids[key+str(j)]
			var amount=(.25+1.14*curl)*([.54,1.06,.62][j] if digit!="thumb" else .2)
			var bend=Basis(Vector3.BACK,-sign*amount)*sk.get_bone_rest(id).basis
			sk.set_bone_pose_rotation(id,bend.orthonormalized().get_rotation_quaternion())
	var thumb="finger_thumb_"+side+"_"
	var a=sk.get_bone_global_pose(ids[thumb+"0"])
	var b=sk.get_bone_global_pose(ids[thumb+"2"]).origin
	var index=sk.get_bone_global_pose(ids["finger_index_"+side+"_2"]).origin
	a.basis=Basis.IDENTITY.slerp(Basis(Quaternion((b-a.origin).normalized(),(index-a.origin).normalized())),.90*curl)*a.basis
	sk.set_bone_global_pose(ids[thumb+"0"],a)
	var pad=index.lerp(sk.get_bone_global_pose(ids[thumb+"2"]).origin,.43)
	var reach=goal-(pad-rest[hand].origin)-shoulder
	var len1=rest[upper].origin.distance_to(rest[fore].origin)
	var len2=rest[fore].origin.distance_to(rest[hand].origin)
	var axis=reach.normalized()
	var d=clampf(reach.length(),absf(len1-len2)+.002,len1+len2-.001)
	var along=(len1*len1-len2*len2+d*d)/(2.*d)
	var elbow=shoulder+axis*along+pole.slide(axis).normalized()*sqrt(maxf(.0,len1*len1-along*along))
	var wrist=shoulder+axis*d
	place_bone(upper,fore,shoulder,elbow)
	place_bone(fore,hand,elbow,wrist)
	set_joint(hand,wrist,rot)
	index=sk.get_bone_global_pose(ids["finger_index_"+side+"_2"]).origin
	pad=index.lerp(sk.get_bone_global_pose(ids[thumb+"2"]).origin,.43)
	if curl>.99:worst_reach=maxf(worst_reach,pad.distance_to(goal))
	bone_error=maxf(bone_error,maxf(absf(elbow.distance_to(shoulder)-len1),absf(wrist.distance_to(elbow)-len2)))
	return global_transform*pad

func perform(t,grips):
	basis=Basis(Vector3.UP,PI*.5)
	position=Vector3(1.177,0.,0.)
	var bend=cue(t,.30,1.61,1.96,4.71)
	var bow=ramp(t,5.82,6.77)
	var pull=ramp(t,LIFT,4.85)
	var pelvis=rest.pelvis.origin+Vector3(.0,-.033*bend,.014*bend+.065*pull+.025*bow)
	set_joint("pelvis",pelvis,Basis.IDENTITY)
	for side in ["r","l"]:
		var key="thigh_"+side
		place_bone(key,"shin_"+side,pelvis+rest[key].origin-rest.pelvis.origin,rest["shin_"+side].origin)
		sk.set_bone_global_pose(ids["foot_"+side],rest["foot_"+side])
	var lean=Basis(Vector3.RIGHT,-.092-.625*bend-.044*bow)*Basis(Vector3.BACK,.022*sin(1.8*t))
	var waist=pelvis+rest.abdomen.origin-rest.pelvis.origin
	set_joint("abdomen",waist,lean)
	var chest=waist+lean*(rest.chest.origin-rest.abdomen.origin)+Vector3.UP*.003*sin(2.2*t)
	set_joint("chest",chest,lean)
	var neck=chest+lean*(rest.neck.origin-rest.chest.origin)
	var gaze=Basis(Vector3.UP,-.065+.095*sin(t*.79))*Basis(Vector3.RIGHT,-.43-.39*bend-.18*pull-.105*bow)
	var throat=lean.slerp(gaze,.48)
	set_joint("neck",neck,throat)
	set_joint("head",neck+throat*(rest.head.origin-rest.neck.origin),gaze)
	var blink=0.
	for at in [.29,2.47,4.12,5.51,6.72]:blink+=cue(t,at,at+.075,at+.108,at+.206)
	expression("blink_l",blink)
	expression("blink_r",blink)
	expression("look_down",.38+.18*pull)
	expression("brows_down",.27)
	var pins=[]
	for i in 2:
		var side="r" if i==0 else "l"
		var sign=1. if i==0 else -1.
		var s=chest+lean*(rest["upper_arm_"+side].origin-rest.chest.origin)
		var touch=ramp(t,.32+.10*i,1.63+.08*i)
		var relax=ramp(t,RELEASE+.09*i,6.51+.19*i)
		var reach=touch*(1.-relax)
		var curl=cue(t,1.42+.09*i,1.82,RELEASE-.04,RELEASE+.24)
		var pinch=grips[i]
		var goal=pinch.lerp(Vector3(.593,1.427,-sign*.274),ramp(t,LIFT,3.55))
		goal=goal.lerp(Vector3(.999,1.234,-sign*.254),ramp(t,3.06,4.96))
		goal.y+=.033*sign*sin(pull*PI)+.038*cue(t,5.2,5.5,5.62,6.1)
		goal=to_local(goal)
		var rest_goal=Vector3(sign*(.265+.029*bow),.775,-.123+.033*bow)
		goal=rest_goal.lerp(goal,reach)
		var sweep=sin(touch*PI)+sin(relax*PI)
		goal+=Vector3(sign*.115,.151,-.13)*sweep
		var lift=cue(t,2.05,3.35,5.27,6.20)
		var aim=Vector3(sign*.09,-1.,-.2).lerp(Vector3(-.046*sign,-.53+.61*lift,-.92),reach).normalized()
		var pole=Vector3(.54*sign,-.91,.58)
		pins.append(arm(side,s,goal,aim,pole,curl))
	return pins
