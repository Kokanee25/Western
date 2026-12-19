extends Node3D
var brass
var oak
var burgundy
var ember
var black
var lamp
var floor_mat
var flock
var gold
var seat
var light
var shadow

func mat(code,rough=.62,metal=0.):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(code)
	m.roughness=rough
	m.metallic=metal
	return m

func put(m,at,material):
	var v=MeshInstance3D.new()
	v.mesh=m
	v.position=at
	v.material_override=material
	add_child(v)
	return v

func block(at,size,material):
	var m=BoxMesh.new()
	m.size=size
	return put(m,at,material)

func ball(at,size,material):
	var m=SphereMesh.new()
	m.radial_segments=20
	m.rings=10
	var v=put(m,at,material)
	v.scale=size
	return v

func rod(a,b,r,material,upper=1.):
	var m=CylinderMesh.new()
	m.height=a.distance_to(b)
	m.radial_segments=16
	m.top_radius=r*upper
	m.bottom_radius=r
	var v=put(m,(a+b)*.5,material)
	v.basis=Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	return v

func glow(at,c,power,r):
	var l=OmniLight3D.new()
	l.position=at
	l.light_color=Color(c)
	l.light_energy=power
	l.omni_range=r
	l.omni_attenuation=1.4
	add_child(l)

func lampstand(x):
	var z=.65
	for k in 3:
		rod(Vector3(x,k*.04,z),Vector3(x,k*.04+.043,z),.14-k*.033,brass)
	rod(Vector3(x,.1,z),Vector3(x,1.34,z),.026,brass,.6)
	for y in [.24,.95,1.15,1.26]:
		ball(Vector3(x,y,z),Vector3(.085,.10,.085),brass)
	for d in [-1,0,1]:
		var a=Vector3(x+d*.135,1.34-abs(d)*.12,z)
		rod(Vector3(x,1.08,z),a,.011,brass)
		rod(a,a+Vector3.UP*.045,.035,brass,1.5)
		ball(a+Vector3.UP*.105,Vector3(.086,.142,.086),lamp)
		glow(a+Vector3.UP*.11,"ffae59",.085,.56)

func build(cam):
	oak=mat("421f14",.41)
	brass=mat("bc833e",.31,.59)
	burgundy=mat("4d1025",.87)
	black=mat("170e16")
	lamp=mat("fff0ce")
	lamp.emission_enabled=true
	lamp.emission=Color("ffcd80")
	lamp.emission_energy_multiplier=3.
	var rng=RandomNumberGenerator.new()
	rng.seed=1882
	for i in range(-15,16):
		var board=mat(Color("4a281f").lightened(rng.randf_range(-.07,.03)),.43)
		block(Vector3(i*.183,-.028,0),Vector3(.181,.055,6),board)
		for j in [-1.,.55]:
			rod(Vector3(i*.183+.064,-.005,j),Vector3(i*.183+.064,.0004,j),.004,black)
	block(Vector3(0,1.45,1.53),Vector3(15,3,.15),black)
	for i in range(-36,37):
		var w=.146
		var v=rod(Vector3(i*w,.02,1.34+.045*cos(i*1.32)),Vector3(i*w*.94,3,1.34+.045*cos(i*1.32)),.10,mat(Color("420f21").darkened(.095*cos(i*2)),.95))
		v.scale.z=1.42
	for s in [-1,1]:
		for j in 8:
			var a=Vector3(s*(1.39+j*.1),.0,.64+.05*sin(j*2.))
			var b=Vector3(s*(1.5+j*.079),.95,.47+.055*sin(j*2.))
			rod(a,b,.103,burgundy,.8)
			rod(b,Vector3(s*(.82+j*.155),2.8,.52+.08*sin(j*2.)),.085,burgundy,1.6)
		for y in [.9,.94,.98]:
			rod(Vector3(s*1.42,y,.355),Vector3(s*2.2,y-.05,.355),.017,brass)
		lampstand(s*1.14)
	# Upholstered salon chair with turned front legs and nailhead trim.
	var velvet=mat("173e40",.71)
	for x in [-.24,.24]:
		for z in [-.205,.21]:
			var a=Vector3(x*1.15,0,z*1.21)
			var b=Vector3(x,.455,z)
			rod(a,b,.021,oak,1.56)
			for y in [.065,.15,.83,.9]:
				ball(a.lerp(b,y),Vector3(.066,.051,.066),brass if y==.15 else oak)
		rod(Vector3(x,.45,.21),Vector3(x,1.06,.31),.026,oak)
		ball(Vector3(x,1.07,.31),Vector3(.08,.105,.08),brass)
	for y in [.412,.44]:
		block(Vector3(0,y,0),Vector3(.545,.025,.46),oak)
	ball(Vector3(0,.48,0),Vector3(.645,.135,.59),velvet)
	ball(Vector3(0,.88,.287),Vector3(.56,.59,.11),oak)
	ball(Vector3(0,.88,.25),Vector3(.52,.54,.13),velvet)
	for i in 36:
		var a=i*TAU/36
		ball(Vector3(.311*cos(a),.475,.28*sin(a)),Vector3.ONE*.014,brass)
	# Soft contact under the chair.
	var s=Shader.new()
	s.code="shader_type spatial; render_mode unshaded; void fragment(){ ALBEDO=vec3(.006,.003,.005); ALPHA=.79*(1.-smoothstep(.12,.5,length(UV-.5))); }"
	shadow=ShaderMaterial.new()
	shadow.shader=s
	var plane=PlaneMesh.new()
	plane.size=Vector2(1.66,1.44)
	put(plane,Vector3(0,.001,0),shadow)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("21101a")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fee6e9")
	env.ambient_light_energy=.32
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.95
	cam.environment=env
	var key=SpotLight3D.new()
	add_child(key)
	key.position=Vector3(-1.55,2.94,-2.25)
	key.look_at(Vector3(0,.81,-.24))
	key.light_energy=1.73
	key.light_color=Color("ffe4ce")
	key.spot_angle=32.
	key.spot_attenuation=1.6
	key.spot_range=5.
	key.shadow_enabled=true
	key.shadow_bias=.075
	key.shadow_normal_bias=1.6
	key.shadow_blur=2.
	glow(Vector3(.54,1.86,.48),"ffb965",.62,2.6)
	glow(Vector3(1.14,1.2,-1.05),"adcfff",.44,2.2)
	glow(Vector3(.79,.49,-1.36),"ffd8bb",.43,1.68)
	glow(Vector3(-.63,.28,.84),"ff6b37",.38,1.65)
