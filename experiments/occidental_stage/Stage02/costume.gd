extends RefCounted
const Silk=preload("silk.gd")
var fit
var glove_roll
var leg_roll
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
uniform vec3 skin_color : source_color;
uniform float garter;
uniform float knee_at;
uniform float ankle_at;
uniform float ease;
uniform float palm_at;
uniform int mode = 0;
varying vec2 chart;
void vertex(){
	chart = mode==0 ? UV2 : UV;
	float x = chart.y - edge;
	if(mode<2 && chart.y>0. && x>=0.){
		float pleats = .5+.5*cos(x*430.+chart.x*7.);
		float support = mode==0 ? 1.-smoothstep(palm_at,palm_at+.07,chart.y) : 1.;
		VERTEX+=NORMAL*(ease+.003*exp(-x*27.)*pleats)*smoothstep(0.,.01,x)*support;
	}
}
void fragment(){
	float d=chart.y-edge;
	bool fitted=mode<2;
	vec3 base=skin_color;
	if(mode==0) base=texture(skin_tex,UV).rgb;
	bool covered=(chart.y>0. && d>=0.) || !fitted;
	if(mode==1)base*=1.-.125*exp(-pow(abs(chart.y-knee_at)*15.,2.))-.095*exp(-pow(abs(chart.y-ankle_at)*22.,2.));
	float a=chart.x*6.283185;
	float t=fitted?d:chart.y*.66;
	float border=.030+.004*cos(a*12.);
	float scallop=abs(sin(a*9.+t*104.));
	float ribs=.5+.5*cos(a*45.);
	bool glove=(mode==0 || mode==2);
	vec3 silk=glove?vec3(.423,.038,.092):vec3(.131,.081,.102);
	silk*=.87+.13*ribs;
	if(!glove && fitted) silk+=vec3(.095,.061,.049)*smoothstep(.046,.09,t);
	float trim=1.-smoothstep(.0012,.0027,abs(t-.006));
	trim=max(trim,1.-smoothstep(.0007,.002,abs(t-border)));
	trim=max(trim,step(.89,scallop)*step(.012,t)*step(t,.022)*.68);
	if(t<border) silk*=.43;
	// Only one embroidered cuff. The finger stalls are plain silk.
	if(mode==0){
		float plain=smoothstep(palm_at-.025,palm_at+.055,edge);
		trim*=1.-plain;
		silk=mix(silk,vec3(.398,.033,.085),plain);
	}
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
	if(mode==1 && chart.y<garter-.003){
		ALBEDO=chart.y>garter-.012||abs(chart.y-(garter-.04))<.002?vec3(.52,.21,.06):vec3(.045,.012,.023);
		ROUGHNESS=.42;
	}
}
"""
	var m=ShaderMaterial.new()
	m.shader=code
	m.set_shader_parameter("mode",kind)
	m.set_shader_parameter("garter",fit.garter)
	m.set_shader_parameter("skin_color",Color(fit.cfg.leg_color))
	m.set_shader_parameter("knee_at",fit.lengths.thigh_l)
	m.set_shader_parameter("ankle_at",fit.lengths.thigh_l+fit.lengths.shin_l)
	m.set_shader_parameter("ease",fit.ease)
	m.set_shader_parameter("palm_at",fit.cuff+fit.lengths.forearm_l)
	if texture:m.set_shader_parameter("skin_tex",texture)
	return m

func tailor(root,body):
	fit=root.fit
	var arrays=body.mesh.surface_get_arrays(0)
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
		skin.albedo_color=Color(fit.cfg.leg_color)
		skin.roughness=.68
		toe.material_override=skin
		root.add_child(toe)
		toes.append(toe)
	hose=fabric(1)
	leg.material_override=hose
	glove_roll=make_roll(root,2)
	leg_roll=make_roll(root,3)
	for i in PROFILE.size()-1:
		var a=PROFILE[i]
		var b=PROFILE[i+1]
		var count=ceili((b[0]-a[0])/.012)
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
		var p=hip+a*d
		var t=smoothstep(thigh*.84,thigh*1.16,d)
		p=p.lerp(knee+b*(d-thigh),t)
		var t2=smoothstep(heel-.064,heel+.064,d)
		p=p.lerp(ankle+c*(d-heel),t2)
		var tangent=a.lerp(b,t).lerp(c,t2).normalized()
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
				var bare=smoothstep(station(1.016),station(1.067),edge)
				var shorten=maxf(d-station(1.022),0.)*.49*bare
				points.append(p-c*shorten+q*width[i]*cos(angle)+n*depth[i]*sin(angle))
				norm.append(v)
	if render:
		var n=front.back()
		var spread=smoothstep(station(1.016),station(1.068),edge)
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
		hose.set_shader_parameter("edge",edge)
	var k=clampi(arc.bsearch(edge),1,arc.size()-1)
	var mix=clampf((edge-arc[k-1])/(arc[k]-arc[k-1]),0.,1.)
	var p=center[k-1].lerp(center[k],mix)
	var x=axes[k-1].lerp(axes[k],mix).normalized()
	var y=front[k-1].lerp(front[k],mix).normalized()
	var r=Vector2(lerpf(width[k-1],width[k],mix),lerpf(depth[k-1],depth[k],mix))
	var progress=(edge-fit.garter)/(fit.leg_total-fit.garter)
	var outward=Vector3(.64,.36,-.86).lerp(Vector3(.27,.65,-1.),smoothstep(.05,.37,progress))
	var angle=atan2(y.dot(outward),x.dot(outward))
	return rim(leg_roll,p,x,y,r,angle,progress,render)

# The profile is a dimensionless pattern parameterized by a reference leg.
func station(u):
	var thigh=fit.lengths.thigh_l
	var shin=fit.lengths.shin_l
	if u<=.42:return u/.42*thigh
	if u<=.852:return thigh+(u-.42)/.432*shin
	return thigh+shin+(u-.852)/.231*fit.foot

func glove_edge(shoulder,elbow,wrist,dir,twist,g,render):
	var d=g*fit.glove_length
	sleeve.set_shader_parameter("edge",d+.0001)
	var along=d-fit.cuff
	var arm=(wrist-elbow).normalized()
	var upper=(elbow-shoulder).normalized()
	var centerline=elbow+upper*minf(0.,along)+arm*clampf(along,0.,fit.lengths.forearm_l)+dir*maxf(0.,along-fit.lengths.forearm_l)
	var tangent=upper.lerp(arm,smoothstep(-.024,.024,along)).normalized()
	var hand=smoothstep(fit.lengths.forearm_l-.012,fit.lengths.forearm_l+.04,along)
	tangent=tangent.lerp(dir,hand).normalized()
	var x=(Basis(tangent,twist*hand)*Basis(Quaternion(Vector3.DOWN,tangent)))*Vector3.RIGHT
	var y=x.cross(tangent).normalized()
	var r=fit.section(d)*(1.-.60*smoothstep(.81,1.,g))
	var shift=fit.section(d,true)
	centerline+=x*shift.x+y*shift.y
	var angle=atan2(y.dot(Vector3.FORWARD),x.dot(Vector3.FORWARD))
	return rim(glove_roll,centerline,x,y,r*.95,angle,g,render)

func make_roll(root,kind):
	var m=MeshInstance3D.new()
	m.material_override=fabric(kind)
	root.add_child(m)
	return m

# The same ellipse drives the gathered fabric and its attachment to the free cloth.
func rim(node,p,x,y,r,angle,u,render):
	var radius=(.0035+.0045*smoothstep(0.,.3,u))*(1.-smoothstep(.92,1.,u))
	if node==glove_roll:radius*=1.-.85*smoothstep(.67,.91,u)
	var z=x.cross(y).normalized()
	var h=(x*cos(angle)+y*sin(angle)).normalized()
	var anchor=p+x*cos(angle)*r.x+y*sin(angle)*r.y+h*(radius+fit.ease)
	if not render:return anchor
	node.visible=u<(.91 if node==glove_roll else 1.)
	if not node.visible:return anchor
	var points=PackedVector3Array()
	var norms=PackedVector3Array()
	var uv=PackedVector2Array()
	var indices=PackedInt32Array()
	const M=40
	const J=10
	for i in M:
		var theta=i*TAU/M
		var radial=x*cos(theta)+y*sin(theta)
		var offset=sin(theta*6.+u*13.)*.0019+.002*cos(theta*3.-u*8.)
		var mid=p+x*cos(theta)*r.x+y*sin(theta)*r.y+radial*fit.ease+z*offset
		for j in J:
			var a=TAU*j/J
			var normal=radial*cos(a)+z*sin(a)
			points.append(mid+normal*radius*(.93+.07*cos(theta*9.)))
			norms.append(normal)
			uv.append(Vector2(i*1./M,.048+.025*sin(a)))
			var v=i*J+j
			var w=i*J+(j+1)%J
			indices.append_array([v,w,(v+J)%(M*J),w,(w+J)%(M*J),(v+J)%(M*J)])
	Silk.set_surface(node,points,norms,uv,indices)
	return anchor
