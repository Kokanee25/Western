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
	var steer=pole.slide(axis).normalized()
	if directions.has(side):
		var prior=directions[side].slide(axis).normalized()
		var delta=prior.signed_angle_to(steer,axis)
		steer=prior.rotated(axis,clampf(delta,-.119,.119))
	directions[side]=steer
	var elbow=shoulder+axis*along+steer*sqrt(maxf(.0,len1*len1-along*along))
	var wrist=shoulder+axis*d
	place_bone(upper,fore,shoulder,elbow)
	place_bone(fore,hand,elbow,wrist)
	set_joint(hand,wrist,rot)
	index=sk.get_bone_global_pose(ids["finger_index_"+side+"_2"]).origin
	pad=index.lerp(sk.get_bone_global_pose(ids[thumb+"2"]).origin,.43)
	if curl>.99:worst_reach=maxf(worst_reach,pad.distance_to(goal))
	bone_error=maxf(bone_error,maxf(absf(elbow.distance_to(shoulder)-len1),absf(wrist.distance_to(elbow)-len2)))
	return global_transform*pad

# Check the moving arm segments against the closest head post, finial
# and crossrail. World coordinates include the cot's preview transform.
var directions={}
var last_joints={}
var elbow_delta=0.
var elbow_frame=0
var rail_gap=10.
var closest_frame=-1
var closest_part=""

func check_rail(frame):
	var x=.951*1.155
	var z=-.416*.97
	var post=Vector3(x,.154+1.05*1.203,z)
	var bar=Vector3(x,.154+.99*1.203,z)
	for side in ["l","r"]:
		var chain=["upper_arm_"+side,"forearm_"+side,"hand_"+side,"finger_middle_"+side+"_2"]
		for i in 3:
			var a=global_transform*sk.get_bone_global_pose(ids[chain[i]]).origin
			var b=global_transform*sk.get_bone_global_pose(ids[chain[i+1]]).origin
			var radius=[.072,.057,.048][i]
			if i==1:
				var delta=a.distance_to(last_joints.get(side,a))
				if delta>elbow_delta:
					elbow_delta=delta
					elbow_frame=frame
				last_joints[side]=a
			for segment in [[post,post+Vector3.DOWN*1.2,.017],[bar,bar+Vector3.BACK*.81,.016]]:
				var q=Geometry3D.get_closest_points_between_segments(a,b,segment[0],segment[1])
				var gap=q[0].distance_to(q[1])-radius-segment[2]
				gap=minf(gap,Geometry3D.get_closest_point_to_segment(post,a,b).distance_to(post)-radius-.032)
				if gap<rail_gap:
					rail_gap=gap
					closest_frame=frame
					closest_part=chain[i]

func perform(t,grips):
	# Root faces across the cot. One lateral step lets the leading hand
	# carry the hem to the pillow without stretching the arms.
	basis=Basis(Vector3.UP,PI)
	var pull=ramp(t,LIFT,4.91)
	var shift=ramp(t,2.14,4.88)
	var bend=cue(t,.36,1.72,5.33,6.99)
	var lift=cue(t,1.89,3.20,3.74,5.17)
	var bow=ramp(t,6.45,7.61)
	var travel=.285*shift-.109*ramp(t,5.24,6.18)
	position=Vector3(.306+travel,.154,-.621)
	var pelvis=rest.pelvis.origin+Vector3(.018*bend-.030*shift,-.054*bend-.016*sin(PI*shift),.021*bend)
	set_joint("pelvis",pelvis,Basis.IDENTITY)
	for side in ["r","l"]:
		var lead=side=="l"
		var step=ramp(t,2.03,3.36) if lead else ramp(t,3.37,4.95)
		var stride=Vector3(travel-.285*step+(-.058 if lead else .058),.045*sin(PI*step),-.03 if lead else .025)
		var key="thigh_"+side
		var hip=pelvis+rest[key].origin-rest.pelvis.origin
		var foot=rest["foot_"+side].origin+stride
		var reach=foot-hip
		var upper=rest[key].origin.distance_to(rest["shin_"+side].origin)
		var lower=rest["shin_"+side].origin.distance_to(rest["foot_"+side].origin)
		var along=(upper*upper-lower*lower+reach.length_squared())/(2.*reach.length())
		var knee=hip+reach.normalized()*along+Vector3.FORWARD.slide(reach.normalized()).normalized()*sqrt(maxf(0.,upper*upper-along*along))
		place_bone(key,"shin_"+side,hip,knee)
		place_bone("shin_"+side,"foot_"+side,knee,foot)
		set_joint("foot_"+side,foot,Basis.IDENTITY)
	var turn=.264*bend-.26*pull+.095
	var lean=Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,-.08-.713*bend+.33*lift-.12*bow)*Basis(Vector3.BACK,-.09*bend+.014*sin(1.8*t))
	var waist=pelvis+rest.abdomen.origin-rest.pelvis.origin
	set_joint("abdomen",waist,lean)
	var chest=waist+lean*(rest.chest.origin-rest.abdomen.origin)+Vector3.UP*.003*sin(2.2*t)
	set_joint("chest",chest,lean)
	var neck=chest+lean*(rest.neck.origin-rest.chest.origin)
	var gaze=Basis(Vector3.UP,.205*bend+.184*pull+.115+.059*bow)*Basis(Vector3.RIGHT,-.56-.61*bend+.36*lift-.23*bow)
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
		var goal=pinch.lerp(Vector3(.595-.064*sign,1.464-.009*sign,-.044-sign*.199),ramp(t,LIFT,3.49))
		goal=goal.lerp(Vector3(.971-.003*sign,1.209-.023*sign,-.035-sign*.191),ramp(t,3.13,5.11))
		goal.y+=.078*cue(t,5.2,5.49,5.64,6.16)
		goal.x-=(.135*i+.181*(1.-i))*cue(t,5.2,5.63,5.86,6.56)
		goal.z+=.189*(1.-i)*cue(t,5.24,5.66,5.98,6.5)
		goal=to_local(goal)
		var rest_goal=Vector3(sign*(.246+.012*bow)-.02*shift,.769,-.059)
		goal=rest_goal.lerp(goal,reach)
		var sweep=sin(touch*PI)+sin(relax*PI)
		goal+=Vector3(sign*.048+.08*i*sin(relax*PI),.175-.078*relax,-.041)*sweep
		var forward=Vector3(-.40-.47*sign-.39*i*pull,-.61+.59*lift+.21*(1.-i)*pull,-.86).normalized()
		var aim=Vector3(sign*.09,-1.,-.2).lerp(forward,reach).normalized()
		var pole=Vector3(.62*sign,-.93,.8)
		var reach_pole=Vector3(1.04,-.40,.11-.36*pull+.12*lift) if i==0 else Vector3(-.52+.60*pull,.61,.24)
		pole=pole.lerp(reach_pole,ramp(reach,.06,.89))
		if i==1:
			pole=pole.lerp(Vector3(-.48,.18,.62),cue(t,5.34,5.99,6.18,6.97))
		else:
			pole=pole.lerp(Vector3(.91,-.31,-.79),cue(t,5.36,5.69,6.04,6.54))
		pins.append(arm(side,s,goal,aim,pole,curl))
	return pins
