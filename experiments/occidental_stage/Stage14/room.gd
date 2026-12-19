extends Node3D
var base
var library={}
var oak
var trim
var brass
var deep
var wall
var glass
var amber

func color(code,rough=.7,metal=0.):
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(code)
	mat.roughness=rough
	mat.metallic=metal
	mat.metallic_specular=.29
	return mat

func texture(path,code="ffffff"):
	var key=path+code
	if library.has(key):return library[key]
	var m=color(code)
	var pic=Image.load_from_file(base+"/"+path+".png")
	if pic:
		pic.generate_mipmaps()
		m.albedo_texture=ImageTexture.create_from_image(pic)
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	library[key]=m
	return m

func mesh_at(shape,at,mat):
	var piece=MeshInstance3D.new()
	piece.mesh=shape
	piece.material_override=mat
	piece.position=at
	add_child(piece)
	return piece

func box(at,size,mat):
	var geom=BoxMesh.new()
	geom.size=size
	return mesh_at(geom,at,mat)

func cylinder(at,r,h,mat):
	var geom=CylinderMesh.new()
	geom.top_radius=r
	geom.bottom_radius=r
	geom.height=h
	geom.radial_segments=20
	return mesh_at(geom,at,mat)

func prop(name,at,angle=0.,variant=""):
	var src=base+"/props/models/"+name+".glb"
	var gl=GLTFDocument.new()
	var state=GLTFState.new()
	if gl.append_from_file(src,state)!=OK:return null
	var obj=gl.generate_scene(state)
	add_child(obj)
	obj.position=at
	obj.rotation.y=angle
	var mat=texture("props/models/"+name+("_paint" if name=="doctors_bag" else "_albedo"))
	for m in obj.find_children("*","MeshInstance3D",true,false):
		var tag=String(m.name)
		m.material_override=mat
		if name=="medicine_bottles":
			m.visible=tag in ["CorkPanel","LiquidPanel","GlassPanel","LabelPanel"+variant]
			if tag.begins_with("Label"):m.material_override=texture("props/models/medicine_labels_albedo")
			if tag.begins_with("Glass"):m.material_override=glass
		if name=="reflector_lamp" and tag=="Chimney":m.material_override=glass
	return obj

func table():
	var spec=JSON.parse_string(FileAccess.get_file_as_string(base+"/props/kit/examining_table.json"))
	for part in spec.members:
		if part.look.begins_with("pbr"):continue
		var at=Vector3(part.at[0]*1.08,part.at[1],part.at[2]*1.25)
		var dim=Vector3(part.size[0]*1.08,part.size[1],part.size[2]*1.25)
		box(at,dim,oak)
		if part.id.begins_with("leg"):
			box(at+Vector3.UP*.176,dim+Vector3(.017,-.68,.017),deep)
			box(at-Vector3.UP*.31,dim+Vector3(.012,-.69,.012),deep)
	var pad=prop("examining_table",Vector3.ZERO)
	pad.scale=Vector3(1.08,1.,1.25)
	var cushion=SphereMesh.new()
	cushion.radius=.226
	cushion.height=.137
	var pillow=mesh_at(cushion,Vector3(.747,.936,0.),color("a4977e"))
	pillow.scale.z=.91
	pillow.rotation.z=.15
	prop("washset",Vector3(-.44,.184,0.),.39)

func cupboard():
	var center=Vector3(-1.26,0.,-1.427)
	box(center+Vector3(0.,.404,0.),Vector3(1.72,.808,.54),deep)
	box(center+Vector3(0.,.84,0.),Vector3(1.81,.064,.62),oak)
	for i in 4:
		for j in 3:
			var p=center+Vector3(-.636+i*.424,.194+j*.24,.284)
			box(p,Vector3(.405,.215,.04),oak)
			box(p+Vector3(0.,.009,.025),Vector3(.112,.057,.009),brass)
			box(p+Vector3(0.,.009,.032),Vector3(.088,.033,.006),color("c7b58b"))
			cylinder(p+Vector3(0.,-.051,.048),.018,.039,brass).rotation.x=PI*.5
	for s in [-1.,1.]:
		box(center+Vector3(.832*s,1.49,-.137),Vector3(.06,1.29,.302),oak)
	box(center+Vector3(0.,1.48,-.279),Vector3(1.70,1.21,.034),deep)
	for j in 4:
		box(center+Vector3(0.,1.132+.316*j,-.145),Vector3(1.72,.03,.33),oak)
	var cork=color("98704a")
	for row in 3:
		for i in 12:
			if (row==0 and i in [1,7]) or (row==2 and i>8):continue
			var p=center+Vector3(-.72+.13*i,1.147+.316*row,-.107)
			var h=.112+.046*(.5+.5*sin(i*2.4+row*5.))
			var r=.038+.005*cos(i*3.+row)
			var bottle=amber if (i+row)%3!=2 else color("254441",.22,.24)
			cylinder(p+Vector3.UP*h*.5,r,h,bottle)
			var shoulder=SphereMesh.new()
			shoulder.radius=r
			shoulder.height=1.28*r
			mesh_at(shoulder,p+Vector3.UP*h,bottle)
			cylinder(p+Vector3.UP*(h+.029),.018,.04,bottle)
			cylinder(p+Vector3.UP*(h+.053),.016,.019,cork)
			cylinder(p+Vector3.UP*(h*.50),r+.0008,.061,color("d3bb93"))
			box(p+Vector3(0.,h*.50,r+.001),Vector3(.041,.007,.003),deep)
	prop("doctors_bag",center+Vector3(-.44,.88,.1),-.09)
	prop("instrument_tray",center+Vector3(.39,.882,.104),.18)

func room():
	var floorboards=texture("textures/floor","9c8068")
	for i in range(-13,16):
		box(Vector3(0.,-.037,i*.216),Vector3(8.,.074,.214),floorboards)
	box(Vector3(0.,1.6,-1.87),Vector3(7.,3.2,.09),wall)
	box(Vector3(0.,.49,-1.799),Vector3(7.,.98,.027),trim)
	for i in range(-24,25):
		box(Vector3(i*.145,1.6,-1.84),Vector3(.144,3.2,.10),wall)
		box(Vector3(i*.145,.492,-1.776),Vector3(.143,.984,.042),trim)
	for h in [.115,.966,1.025,2.71]:
		box(Vector3(0.,h,-1.74),Vector3(7.,.046,.117),trim)
	for s in [-1.,1.]:
		box(Vector3(3.18*s,1.5,.0),Vector3(.09,3.2,6.4),wall)
		box(Vector3(3.1*s,.52,0.),Vector3(.1,1.04,6.4),trim)
		box(Vector3(3.1*s,1.07,0.),Vector3(.14,.044,6.4),trim)
		for j in range(-12,14):
			box(Vector3(3.04*s,.50,.213*j),Vector3(.027,.978,.208),trim)
		box(Vector3(3.024*s,.12,0.),Vector3(.06,.139,6.4),deep)
		box(Vector3(3.024*s,1.02,0.),Vector3(.072,.06,6.4),oak)
	# Light from the frosted window and a lamp by the doctor's washstand.
	var pane=color("94b8c6")
	pane.emission_enabled=true
	pane.emission=Color("9ec6dd")
	pane.emission_energy_multiplier=.32
	var origin=Vector3(.398,1.834,-1.718)
	box(origin,Vector3(1.055,1.41,.034),pane)
	for x in [-.542,0.,.542]:
		box(origin+Vector3(x,0.,.045),Vector3(.038 if x==0. else .079,1.52,.092),trim)
	for y in [-.72,-.24,.24,.72]:
		box(origin+Vector3(0.,y,.05),Vector3(1.154,.039 if absf(y)<.5 else .07,.084),trim)
	box(origin+Vector3(0.,-.773,.09),Vector3(1.27,.065,.249),oak)
	var cloth=color("d0c3a2")
	for s in [-1.,1.]:
		for k in 6:
			cylinder(origin+Vector3(s*(.44+k*.045),.04,.169+.028*sin(k*2.5)),.037,1.57,cloth)
	var desk=Vector3(1.963,.81,-1.42)
	box(desk,Vector3(1.365,.065,.57),oak)
	for k in [-.6,.6]:
		for z in [-.212,.212]:box(desk+Vector3(k,-.41,z),Vector3(.061,.82,.061),oak)
	prop("washset",desk+Vector3(.28,.045,.04),-.44)
	prop("medical_books",desk+Vector3(-.34,.046,.03),.11)
	for i in 3:
		prop("medicine_bottles",desk+Vector3(-.21+.125*i,.041,-.11),.10*i,str(i))
	prop("reflector_lamp",Vector3(1.54,1.46,-1.71))
	var bulb=SphereMesh.new()
	bulb.radius=.017
	bulb.height=.072
	var flame=color("ffd19c")
	flame.emission_enabled=true
	flame.emission=Color("ffb360")
	flame.emission_energy_multiplier=3.
	mesh_at(bulb,Vector3(1.54,1.735,-1.564),flame)
	cupboard()

func build(folder,cam):
	base=folder
	oak=texture("textures/woods/int_oak","b6956e")
	deep=texture("textures/woods/dark_oak","a18b73")
	trim=color("395954")
	brass=color("c08c41",.32,.62)
	wall=color("a99e82")
	amber=color("4b2416",.19,.19)
	glass=color("99bbc0",.16)
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color.a=.31
	room()
	table()
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("3a312b")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c6d4df")
	env.ambient_light_energy=.35
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.88
	cam.environment=env
	var key=SpotLight3D.new()
	add_child(key)
	key.position=Vector3(-1.90,3.12,1.72)
	key.look_at(Vector3(.15,.92,0.))
	key.light_energy=1.12
	key.light_color=Color("ffdfba")
	key.spot_angle=39.
	key.spot_attenuation=1.21
	key.spot_range=6.
	key.shadow_enabled=true
	key.shadow_bias=.21
	key.shadow_normal_bias=1.93
	key.shadow_blur=1.3
	for info in [[Vector3(.34,2.12,-1.15),"a6daf8",.65,3.35],[Vector3(1.52,1.72,-1.43),"ffad58",.58,1.65],[Vector3(.84,1.39,1.71),"fdd6ad",.29,2.57]]:
		var light=OmniLight3D.new()
		add_child(light)
		light.position=info[0]
		light.light_color=Color(info[1])
		light.light_energy=info[2]
		light.omni_range=info[3]
		light.omni_attenuation=1.52
