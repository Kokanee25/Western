extends RefCounted
const Silk=preload("wrap.gd")
var fit
var hand=preload("hand.gd").new()
var hose
var leg=MeshInstance3D.new()
var idx=PackedInt32Array()
var tex=PackedVector2Array()
const K=32
const PROFILE=[
	# arc distance, half width, depth, offset towards the shin
	[.132,.080,.088,.0],[.17,.086,.096,.0],[.207,.083,.092,.0],
	[.23,.08,.09,.0],[.25,.075,.085,.0],[.315,.062,.07,.0],
	[.382,.052,.057,.003],[.415,.051,.055,.004],[.44,.048,.052,.0],
	[.49,.049,.054,-.004],[.57,.058,.065,-.013],[.615,.056,.062,-.014],
	[.68,.047,.051,-.012],[.752,.036,.04,-.006],[.798,.031,.035,-.004],
	[.826,.034,.039,-.004],[.86,.035,.049,-.005],[.891,.035,.051,.0],
	[.93,.036,.043,.006],[.98,.042,.032,.005],[1.013,.047,.026,.0],
	[1.043,.045,.022,-.003],[1.068,.032,.018,-.004],[1.08,.012,.012,-.004],[1.083,.001,.001,-.004]]
var toes=[]
var axes=[]
var center=[]
var front=[]
var outer=[]
var arc=[]
var depth=[]
var width=[]

func leg_material():
	var shader=Shader.new()
	shader.code="""
shader_type spatial;
render_mode cull_disabled;
uniform float garter;
uniform vec3 skin_color : source_color;
void fragment(){
	ALBEDO=skin_color;
	ROUGHNESS=.74;
	if(UV.y<garter-.003){
		ALBEDO=UV.y>garter-.012||abs(UV.y-(garter-.04))<.002?vec3(.52,.21,.06):vec3(.045,.012,.023);
		ROUGHNESS=.42;
	}
}
"""
	var m=ShaderMaterial.new()
	m.shader=shader
	m.set_shader_parameter("garter",fit.garter)
	m.set_shader_parameter("skin_color",Color(fit.cfg.leg_color))
	return m

# The source has split normals on both hands. Weld only the lighting
# normals in bind space and leave positions, UV seams and weights intact.
func soften_hands(arrays):
	var p=arrays[Mesh.ARRAY_VERTEX]
	var n=arrays[Mesh.ARRAY_NORMAL]
	var b=arrays[Mesh.ARRAY_BONES]
	var w=arrays[Mesh.ARRAY_WEIGHTS]
	var stride=int(b.size()/p.size())
	var totals={}
	var keys={}
	for i in p.size():
		for j in stride:
			var k=i*stride+j
			if w[k]<=0.:continue
			var tag=fit.bind_names[b[k]]
			if tag.begins_with("finger_") or tag.begins_with("hand_") or tag.begins_with("forearm_"):
				var key=Vector3i((p[i]*100000.).round())
				keys[i]=key
				totals[key]=totals.get(key,Vector3.ZERO)+n[i]
				break
	for i in keys:
		var avg=totals[keys[i]]
		if avg.length_squared()>.001:n[i]=avg.normalized()
	arrays[Mesh.ARRAY_NORMAL]=n

func tailor(root,body):
	fit=root.fit
	if not hand.setup(root,body):return false
	var arrays=body.mesh.surface_get_arrays(0)
	soften_hands(arrays)
	var verts=arrays[Mesh.ARRAY_VERTEX]
	var joints=arrays[Mesh.ARRAY_BONES]
	var old=arrays[Mesh.ARRAY_INDEX]
	var mask=fit.cuts
	var coord=PackedVector2Array()
	var per=int(joints.size()/verts.size())
	for i in verts.size():
		coord.append(Vector2(fit.angles[i],fit.stations[i]))
	var triangles=PackedInt32Array()
	for i in range(0,old.size(),3):
		if mask[old[i]]+mask[old[i+1]]+mask[old[i+2]]==0:
			triangles.append_array([old[i],old[i+1],old[i+2]])
	print("Costume cut ",(old.size()-triangles.size())/3," triangles, ",coord.size()," fitted points")
	arrays[Mesh.ARRAY_INDEX]=triangles
	arrays[Mesh.ARRAY_TEX_UV2]=coord
	var fitted=ArrayMesh.new()
	fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per==8 else 0)
	body.mesh=fitted
	root.add_child(leg)
	for i in 5:
		var toe=MeshInstance3D.new()
		var sphere=SphereMesh.new()
		sphere.radial_segments=12
		sphere.rings=8
		toe.mesh=sphere
		var skin=StandardMaterial3D.new()
		skin.albedo_color=Color(fit.cfg.leg_color)
		skin.roughness=.68
		toe.material_override=skin
		root.add_child(toe)
		toes.append(toe)
	hose=leg_material()
	leg.material_override=hose
	for i in PROFILE.size()-1:
		var a=PROFILE[i]
		var b=PROFILE[i+1]
		var count=ceili((b[0]-a[0])/.008)
		for j in count:
			var u=float(j)/count
			var at=lerpf(a[0],b[0],u)
			var size=lerpf(fit.thigh_radius/.087,fit.calf_radius/.058,smoothstep(.25,.55,at))
			size=lerpf(size,fit.foot/.231,smoothstep(.67,.87,at))
			arc.append(station(at))
			width.append(lerpf(a[1],b[1],u)*size)
			depth.append(lerpf(a[2],b[2],u)*size)
			outer.append(lerpf(a[3],b[3],u)*size)
	arc.append(fit.leg_total)
	width.append(.001)
	depth.append(.001)
	outer.append(0.)
	for i in arc.size():
		for k in K:
			tex.append(Vector2(float(k)/K,arc[i]))
			if i==arc.size()-1:continue
			var p=i*K+k
			var q=i*K+(k+1)%K
			idx.append_array([p,q,p+K,q,q+K,p+K])

	return true

func shape(hip,knee,ankle,toe,edge,render):
	# Round each joint over several slices and transport the cross-section along the bend.
	var points=PackedVector3Array()
	var norm=PackedVector3Array()
	center.clear()
	front.clear()
	axes.clear()
	var a=(knee-hip).normalized()
	var b=(ankle-knee).normalized()
	var c=(toe-ankle).normalized()
	var lateral=Vector3.RIGHT.lerp(Vector3(.54,0,.84),smoothstep(.0,.7,b.x)).normalized()
	if lateral.x<0:lateral=-lateral
	var q=Vector3.RIGHT
	for i in arc.size():
		var d=arc[i]
		var thigh=fit.lengths.thigh_l
		var heel=thigh+fit.lengths.shin_l
		# A circular fillet keeps the inside of a flexed knee from folding
		# back through itself. Use the same path for skin and both cloth layers.
		var bend=a.angle_to(b)
		var axis=a.cross(b).normalized()
		var radius=.112
		var run=radius*tan(bend*.5)
		var d0=d-thigh
		var p=hip+a*d
		var tangent=a
		if d0>=run:
			p=knee+b*d0
			tangent=b
		elif d0> -run and run>.00001:
			var turn=(d0+run)*bend/(2.*run)
			var normal=axis.cross(a)
			p=knee-a*run+radius*(sin(turn)*a+(1.-cos(turn))*normal)
			tangent=a.rotated(axis,turn)
		var t2=smoothstep(heel-.064,heel+.064,d)
		p=p.lerp(ankle+c*(d-heel),t2)
		tangent=tangent.lerp(c,t2).normalized()
		q=Vector3.RIGHT.lerp(lateral,smoothstep(thigh*.7,heel*.91,d))
		q=(q-tangent*q.dot(tangent)).normalized()
		var n=q.cross(tangent)
		p+=n*outer[i]
		center.append(p)
		axes.append(q)
		front.append(n)
		if render:
			for j in K:
				var angle=TAU*j/K
				var v=q*cos(angle)+n*sin(angle)
				var bare=1.
				var shorten=maxf(d-station(1.022),0.)*.49*bare
				points.append(p-c*shorten+q*width[i]*cos(angle)+n*depth[i]*sin(angle))
				norm.append(v)
	if render:
		var n=front.back()
		var spread=1.
		var shoe=fit.foot/.231
		for j in 5:
			var halfsize=[.0127,.010,.009,.008,.007][j]
			var offset=[.031,.009,-.009,-.025,-.039][j]
			var reach=[.205,.206,.201,.195,.188][j]
			var m=toes[j]
			m.visible=spread>.001
			m.position=ankle+(c*(reach-.024*(1.-spread))+q*offset-n*.006)*shoe
			m.basis=Basis(q,n,-c).scaled_local(Vector3(halfsize*2.,halfsize*1.92,.052-j*.003)*maxf(spread,.01)*shoe)
		Silk.set_surface(leg,points,norm,tex,idx)

# The profile is a dimensionless pattern parameterized by a reference leg.
func station(u):
	var thigh=fit.lengths.thigh_l
	var shin=fit.lengths.shin_l
	if u<=.42:return u/.42*thigh
	if u<=.852:return thigh+(u-.42)/.432*shin
	return thigh+shin+(u-.852)/.231*fit.foot


# Coordinates shared by the bare leg and the stocking. Extra length continues
# along the toe so the cuff can surround the foot until the last turn.
func leg_faces():
	var faces=leg.mesh.get_faces()
	for toe in toes:
		faces.append_array(toe.transform*toe.mesh.get_faces())
	return faces

func limb_frame(d):
	var s=d+fit.garter
	var k=clampi(arc.bsearch(s),1,arc.size()-1)
	var t=clampf((s-arc[k-1])/(arc[k]-arc[k-1]),0.,1.)
	var p=center[k-1].lerp(center[k],t)
	var x=axes[k-1].lerp(axes[k],t).normalized()
	var y=front[k-1].lerp(front[k],t).normalized()
	var w=lerpf(width[k-1],width[k],t)
	var h=lerpf(depth[k-1],depth[k],t)
	var ext=s-fit.leg_total
	if ext>0.:p+=y.cross(x)*ext
	var shoe=fit.foot/.231
	if ext>-.07:
		w=maxf(w,.053*shoe*(1.-.78*smoothstep(-.007,.018,ext)))
		h=maxf(h,.029*shoe*(1.-.66*smoothstep(-.007,.018,ext)))
	var outward=Vector3(.67,.4,-.82).lerp(Vector3(.26,.72,-1.),smoothstep(.02,.26,d))
	var angle=.52+1.50*smoothstep(.035,.31,d)-.45*smoothstep(.53,.78,d)
	return [p,x,y,Vector2(w,h),angle]
