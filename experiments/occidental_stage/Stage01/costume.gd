extends RefCounted
const Silk=preload("silk.gd")
var sleeve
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

func fabric(kind:int,texture=null):
	var code=Shader.new()
	code.code="""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D skin_tex : source_color, filter_linear_mipmap;
uniform float edge = 0.;
uniform int mode = 0;
varying vec2 chart;
void vertex(){
	chart = mode==0 ? UV2 : UV;
	float x = chart.y - edge;
	if(mode<2 && chart.y>0. && x>=0.){
		float pleats = .5+.5*cos(x*430.+chart.x*7.);
		VERTEX+=NORMAL*(.0016+.003*exp(-x*27.)*pleats);
	}
}
void fragment(){
	float d=chart.y-edge;
	bool fitted=mode<2;
	vec3 base=vec3(.873,.592,.464);
	if(mode==0) base=texture(skin_tex,UV).rgb;
	bool covered=(chart.y>0. && d>=0.) || !fitted;
	if(mode==1)base*=1.-.125*exp(-pow(abs(chart.y-.43)*15.,2.))-.095*exp(-pow(abs(chart.y-.84)*22.,2.));
	float a=chart.x*6.283185;
	float t=fitted?d:chart.y*.66;
	float border=.030+.004*cos(a*12.);
	float scallop=abs(sin(a*9.+t*104.));
	float ribs=.5+.5*cos(a*45.);
	bool glove=(mode==0 || mode==2);
	vec3 silk=glove?vec3(.355,.023,.071):vec3(.131,.081,.102);
	silk*=.87+.13*ribs;
	if(!glove && fitted) silk+=vec3(.095,.061,.049)*smoothstep(.046,.09,t);
	float trim=1.-smoothstep(.0012,.0027,abs(t-.006));
	trim=max(trim,1.-smoothstep(.0007,.002,abs(t-border)));
	trim=max(trim,step(.89,scallop)*step(.012,t)*step(t,.022)*.68);
	if(t<border) silk*=.43;
	if(covered){
		ALBEDO=mix(silk,vec3(.79,.392,.095),trim);
		ROUGHNESS=mix(glove?.33:.49,.27,trim);
		METALLIC=.21+trim*.37;
		RIM=.33;
		RIM_TINT=.4;
	} else {
		ALBEDO=base;
		ROUGHNESS=.77;
	}
	if(mode==1 && chart.y<.247){
		ALBEDO=chart.y>.238||abs(chart.y-.21)<.002?vec3(.52,.21,.06):vec3(.045,.012,.023);
		ROUGHNESS=.42;
	}
}
"""
	var m=ShaderMaterial.new()
	m.shader=code
	m.set_shader_parameter("mode",kind)
	if texture:m.set_shader_parameter("skin_tex",texture)
	return m

func fit(root,body):
	var arrays=body.mesh.surface_get_arrays(0)
	var verts=arrays[Mesh.ARRAY_VERTEX]
	var joints=arrays[Mesh.ARRAY_BONES]
	var weights=arrays[Mesh.ARRAY_WEIGHTS]
	var old=arrays[Mesh.ARRAY_INDEX]
	var mask=PackedByteArray()
	var coord=PackedVector2Array()
	var per=int(joints.size()/verts.size())
	for i in verts.size():
		var v=verts[i]
		var best=-1.
		var bone=""
		for j in per:
			if weights[i*per+j]>best:
				best=weights[i*per+j]
				var bind=joints[i*per+j]
				bone=String(body.skin.get_bind_name(bind))
				if bone.is_empty():bone=root.sk.get_bone_name(body.skin.get_bind_bone(bind))
		var cut=bone in ["thigh_l","shin_l","foot_l"] and v.y<.72
		mask.append(1 if cut else 0)
		var hand=bone in ["upper_arm_l","forearm_l","hand_l"] or ("finger" in bone and "_l_" in bone)
		coord.append(Vector2(atan2(v.z,v.x+.23)/TAU+.5,1.21-v.y if hand else -1.))
	var triangles=PackedInt32Array()
	for i in range(0,old.size(),3):
		if mask[old[i]]+mask[old[i+1]]+mask[old[i+2]]==0:
			triangles.append_array([old[i],old[i+1],old[i+2]])
	print("Costume cut ",(old.size()-triangles.size())/3," triangles, ",coord.size()," fitted points")
	arrays[Mesh.ARRAY_INDEX]=triangles
	arrays[Mesh.ARRAY_TEX_UV2]=coord
	var fitted=ArrayMesh.new()
	fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per==8 else 0)
	sleeve=fabric(0,body.material_override.albedo_texture)
	body.mesh=fitted
	body.material_override=sleeve
	root.add_child(leg)
	for i in 5:
		var toe=MeshInstance3D.new()
		var sphere=SphereMesh.new()
		sphere.radial_segments=12
		sphere.rings=8
		toe.mesh=sphere
		var skin=StandardMaterial3D.new()
		skin.albedo_color=Color(.873,.592,.464)
		skin.roughness=.68
		toe.material_override=skin
		root.add_child(toe)
		toes.append(toe)
	hose=fabric(1)
	leg.material_override=hose
	for i in PROFILE.size()-1:
		var a=PROFILE[i]
		var b=PROFILE[i+1]
		var count=ceili((b[0]-a[0])/.012)
		for j in count:
			var u=float(j)/count
			arc.append(lerpf(a[0],b[0],u))
			width.append(lerpf(a[1],b[1],u))
			depth.append(lerpf(a[2],b[2],u))
			outer.append(lerpf(a[3],b[3],u))
	arc.append(1.083)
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
		var p=hip+a*d
		var t=smoothstep(.356,.484,d)
		p=p.lerp(knee+b*(d-.42),t)
		var t2=smoothstep(.79,.914,d)
		p=p.lerp(ankle+c*(d-.852),t2)
		var tangent=a.lerp(b,t).lerp(c,t2).normalized()
		q=Vector3.RIGHT.lerp(lateral,smoothstep(.28,.78,d))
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
				var bare=smoothstep(1.016,1.067,edge)
				var shorten=maxf(d-1.022,0.)*.49*bare
				points.append(p-c*shorten+q*width[i]*cos(angle)+n*depth[i]*sin(angle))
				norm.append(v)
	if render:
		var n=front.back()
		var spread=smoothstep(1.016,1.068,edge)
		for j in 5:
			var halfsize=[.0127,.010,.009,.008,.007][j]
			var offset=[.031,.009,-.009,-.025,-.039][j]
			var reach=[.205,.206,.201,.195,.188][j]
			var m=toes[j]
			m.visible=spread>.001
			m.position=ankle+c*(reach-.024*(1.-spread))+q*offset-n*.006
			m.basis=Basis(q,n,-c).scaled_local(Vector3(halfsize*2.,halfsize*1.92,.052-j*.003)*maxf(spread,.01))
		Silk.set_surface(leg,points,norm,tex,idx)
		hose.set_shader_parameter("edge",edge)
	var k=clampi(arc.bsearch(edge),1,arc.size()-1)
	var mix=clampf((edge-arc[k-1])/(arc[k]-arc[k-1]),0.,1.)
	var face=(front[k]*.67+axes[k]*.74).normalized()
	return center[k-1].lerp(center[k],mix)+face*(lerpf(depth[k-1],depth[k],mix)+.008)
