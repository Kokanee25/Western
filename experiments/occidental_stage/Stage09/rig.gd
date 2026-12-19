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
var face
var body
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
		elif "head" in mesh.name:face=mesh
	var error=fit.measure(sk,body,variant)
	ids=fit.ids
	rest=fit.rest
	return error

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

func f(a,b,t):
	return smoothstep(a,b,t)

func arc(t,keys):
	for i in range(1,keys.size()):
		if t<=keys[i][0]:
			return keys[i-1][1].lerp(keys[i][1],f(keys[i-1][0],keys[i][0],t))
	return keys[-1][1]
