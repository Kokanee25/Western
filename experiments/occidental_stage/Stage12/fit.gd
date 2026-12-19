extends RefCounted
## Calibration works in skeleton space (metres). No writes to the source GLB.
var cfg:Dictionary
var ids={}
var names={}
var rest={}
var origin={}
var lengths={}
var palm={}
var elbow_radius:float
var wrist_radius:float
var calf_radius:float
var thigh_radius:float
var foot:float
var cuff:float
var glove_length:float
var hand_length:float
var stalls={}
var garter:float
var ease:float
var bind_names=[]
var stations=PackedFloat32Array()
var angles=PackedFloat32Array()
var cuts=PackedByteArray()
var sections=[]
var offsets=[]
var seat=Vector3(0,.609,0)
var leg_total:float
var arm_total:float
var summary={}
const SLICES=48

func load_profile(path):
	var file=FileAccess.open(path,FileAccess.READ)
	if not file:return "Cannot open "+path
	var data=JSON.parse_string(file.get_as_text())
	if not data is Dictionary:return "Invalid profile JSON"
	for k in ["actor","body_mesh","bone_map","arm_cuff_above_elbow","garter_fraction","foot_scale","fit_ease_mm","leg_color"]:
		if not data.has(k):return "Missing profile setting "+k
	if not data.bone_map is Dictionary or not String(data.actor).is_valid_identifier():return "Invalid rig settings"
	for key in ["arm_cuff_above_elbow","garter_fraction","foot_scale","fit_ease_mm"]:
		if typeof(data[key]) not in [TYPE_INT,TYPE_FLOAT]:return "Expected a number for "+key
	if data.garter_fraction<.53 or data.garter_fraction>.73 or data.arm_cuff_above_elbow<0. or data.arm_cuff_above_elbow>.38 or data.foot_scale<.6 or data.foot_scale>1.15 or data.fit_ease_mm<0. or data.fit_ease_mm>10.:
		return "Fit settings out of range"
	cfg=data
	ease=cfg.fit_ease_mm*.001
	return ""

func measure(sk,body,variant):
	var tags=["pelvis","abdomen","chest","neck","head"]
	for side in ["l","r"]:
		for tag in ["upper_arm","forearm","hand","thigh","shin","foot"]:
			tags.append(tag+"_"+side)
		for digit in ["index","middle","ring","little","thumb"]:
			for k in 3:tags.append("finger_%s_%s_%d"%[digit,side,k])
	for tag in tags:
		var name=String(cfg.bone_map.get(tag,tag))
		var i=sk.find_bone(name)
		if i<0 or names.has(name):return "Missing or duplicate bone "+name
		ids[tag]=i
		names[name]=tag
	if body==null or body.skin==null or body.mesh.get_surface_count()!=1:return "Expected one skinned body surface"
	if not sk.global_transform.is_equal_approx(Transform3D.IDENTITY) or not body.global_transform.is_equal_approx(Transform3D.IDENTITY):
		return "Normalize the GLB root and body transforms first"
	if variant:
		# In-memory proportions fixture. Original inverse binds stay intact on purpose.
		for side in ["l","r"]:
			var factors={"forearm":1.08,"hand":.94,"shin":1.06,"foot":.94,"upper_arm":.96}
			for segment in factors:
				var factor=factors[segment]
				var i=ids[segment+"_"+side]
				var x=sk.get_bone_rest(i)
				if segment=="upper_arm":x.origin.x*=factor
				else:x.origin*=factor
				sk.set_bone_rest(i,x)
		sk.reset_bone_poses()
	for tag in tags:
		rest[tag]=sk.get_bone_global_rest(ids[tag])
		origin[tag]=rest[tag].origin
	for side in ["l","r"]:
		for chain in [["upper_arm","forearm","hand"],["thigh","shin","foot"]]:
			for j in 2:
				var key=chain[j]+"_"+side
				var n=origin[key].distance_to(origin[chain[j+1]+"_"+side])
				if n<.12 or n>.75:return "Unsupported bone length for "+key
				lengths[key]=n
		palm[side]=(origin["finger_middle_"+side+"_0"]-origin["hand_"+side]).normalized()
	arm_total=lengths.upper_arm_r+lengths.forearm_r
	cuff=lengths.upper_arm_l*cfg.arm_cuff_above_elbow
	garter=lengths.thigh_l*cfg.garter_fraction
	for k in body.skin.get_bind_count():
		var name=String(body.skin.get_bind_name(k))
		if name.is_empty():name=sk.get_bone_name(body.skin.get_bind_bone(k))
		if sk.find_bone(name)<0:return "Unresolved skin bind "+name
		bind_names.append(names.get(name,name))
	var a=body.mesh.surface_get_arrays(0)
	if a[Mesh.ARRAY_INDEX]==null or a[Mesh.ARRAY_WEIGHTS]==null:return "Expected indexed, weighted body geometry"
	var verts=a[Mesh.ARRAY_VERTEX]
	var bones=a[Mesh.ARRAY_BONES]
	var weights=a[Mesh.ARRAY_WEIGHTS]
	var per=int(bones.size()/verts.size())
	var mats=[]
	for k in bind_names.size():
		var name=bind_names[k]
		var id=ids[name] if ids.has(name) else sk.find_bone(name)
		mats.append(sk.get_bone_global_rest(id)*body.skin.get_bind_pose(k))
	var fore=(origin.hand_l-origin.forearm_l).normalized()
	var upper=(origin.forearm_l-origin.upper_arm_l).normalized()
	var leg=(origin.shin_l-origin.thigh_l).normalized()
	var shin=(origin.foot_l-origin.shin_l).normalized()
	var fingers=(origin.finger_middle_l_2-origin.hand_l).normalized()
	var hand=[]
	var boot=[]
	var calf=[]
	var thigh=[]
	var radial=[]
	var fore_len=lengths.forearm_l
	var seam=lengths.thigh_l*.42
	for i in verts.size():
		var tag=""
		var v=Vector3.ZERO
		var peak=0.
		for j in per:
			var k=i*per+j
			if weights[k]<=0.:continue
			v+=(mats[bones[k]]*verts[i])*weights[k]
			if weights[k]>peak:
				tag=bind_names[bones[k]]
				peak=weights[k]
		var d=-1.
		var r=Vector3.ZERO
		if tag in ["upper_arm_l","forearm_l","hand_l"] or ("finger_" in tag and "_l_" in tag):
			var h=(v-origin.forearm_l).dot(fore)
			var axis=fore
			var zero=origin.forearm_l
			var start=cuff
			if h<0.:axis=upper
			elif h>=fore_len:
				zero=origin.hand_l
				start+=fore_len
				axis=fingers
			var t=(v-zero).dot(axis)
			d=start+t
			r=v-zero-axis*t
			if tag.begins_with("finger_"):
				hand.append(d-cuff-fore_len)
				var digit=tag.get_slice("_",1)
				stalls[digit]=maxf(stalls.get(digit,0.),d)
		stations.append(d)
		angles.append(atan2(r.z,r.x)/TAU+.5)
		radial.append(r)
		var cut=false
		if tag in ["thigh_l","shin_l","foot_l"]:
			var u=(v-origin.thigh_l).dot(leg)
			cut=tag!="thigh_l" or u>seam
			if absf(u-garter)<.025:thigh.append((v-origin.thigh_l-u*leg).length())
			var z=(v-origin.shin_l).dot(shin)
			if z>.19*lengths.shin_l and z<.5*lengths.shin_l:
				calf.append(absf((v-origin.shin_l-z*shin).x))
			if tag=="foot_l":boot.append((v-origin.foot_l).dot(Vector3.FORWARD))
		cuts.append(1 if cut else 0)
	if hand.size()<12 or calf.size()<12 or thigh.size()<12 or boot.size()<12:
		return "Insufficient weighted points for hand, thigh, calf or foot"
	hand.sort()
	boot.sort()
	calf.sort()
	thigh.sort()
	hand_length=hand.back()+.003
	glove_length=cuff+fore_len+hand_length
	foot=boot.back()*cfg.foot_scale
	leg_total=lengths.thigh_l+lengths.shin_l+foot
	thigh_radius=thigh[int(.89*thigh.size())]
	calf_radius=calf[int(.98*calf.size())]
	if hand_length<.09 or hand_length>.32 or foot<.14 or foot>.36:return "Check hand direction and foot scale"
	# Estimate each sleeve section from nearby weighted vertices, including the thumb.
	var buckets=[]
	for j in SLICES:buckets.append([])
	for i in stations.size():
		if stations[i]<0.:continue
		var m=roundi(stations[i]/glove_length*(SLICES-1))
		for j in range(maxi(0,m-1),mini(m+2,SLICES)):buckets[j].append(radial[i])
	for j in SLICES:
		var lo=Vector2(-.007,-.007)
		var hi=-lo
		for v in buckets[j]:
			lo=lo.min(Vector2(v.x,-v.z))
			hi=hi.max(Vector2(v.x,-v.z))
		offsets.append((lo+hi)*.5)
		sections.append((hi-lo)*.5)
	# Smooth the measured contour, especially at the base of the thumb.
	for field in [sections,offsets]:
		var initial=field.duplicate()
		for j in range(1,SLICES-1):
			field[j]=initial[j]*.5+(initial[j-1]+initial[j+1])*.25
	elbow_radius=maxf(section(cuff+.065).x,section(cuff+.065).y)
	wrist_radius=maxf(section(cuff+fore_len-.014).x,section(cuff+fore_len-.014).y)
	summary={"model":cfg.actor,"changed_proportions":variant,"lengths_m":lengths,"hand_m":hand_length,"foot_m":foot,"glove_m":glove_length,"stocking_m":leg_total-garter,"calf_radius_m":calf_radius,"thigh_radius_m":thigh_radius,"forearm_radius_m":elbow_radius,"wrist_radius_m":wrist_radius}
	print("FIT ",JSON.stringify(summary))
	return ""

func section(dist,offset=false):
	var u=clampf(dist/glove_length,0.,1.)*(SLICES-1)
	var i=mini(int(u),SLICES-2)
	var field=offsets if offset else sections
	return field[i].lerp(field[i+1],u-i)
