extends Node3D
const Grip=preload("grip.gd")
const Swatch=preload("panel.gd")
const Hand=preload("study_hand.gd")
var g=Grip.new()
var cloth=Swatch.new()
var hand=Hand.new()
var models: Array=[]
var surfaces: Array=[]
var clock:=0.0
var manual:=false
var wool: ShaderMaterial
var target:=Vector3.ZERO
var record:=false
var frame_id:=0
var colors:=["414744","27312e","995832","353335","c4aa80","ead6b1","582822","b99050","211c19"]
func _ready() -> void:
	if not cloth.load_fixture(g):
		push_error("Generate the validated fixture with python3 make_fixture.py first")
		get_tree().quit(1)
		return
	record="--record" in OS.get_cmdline_user_args()
	manual="--manual" in OS.get_cmdline_user_args()
	if record:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://out"))
	var camera:=Camera3D.new()
	add_child(camera)
	camera.position=Vector3(-.034,.021,.411)
	camera.look_at(Vector3(-.034,-.012,0))
	camera.fov=31.4
	var light:=DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees=Vector3(-44,-32,0)
	light.shadow_enabled=true
	light.light_energy=1.6
	light.directional_shadow_max_distance=2
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("161c1e")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("dce8ff")
	env.ambient_light_energy=.38
	camera.environment=env

func _unhandled_input(e: InputEvent) -> void:
	if not manual:
		return
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:
			target=Vector3.ZERO
			g.begin(1,Vector3(-.22,-.05,.39),true,0)
		else:
			g.release()
	if e is InputEventMouseMotion and g.phase=="hold":
		target=(target+Vector3(e.relative.x,-e.relative.y,0)*.00022).limit_length(.038)
		target.z=.018

func _process(dt: float) -> void:
	var h:=1.0/24 if record else minf(dt,.05)
	if not manual:
		if clock==0:
			g.begin(1,Vector3(-.22,-.05,.39),true,0)
		var a:=smoothstep(1.62,2.39,clock)
		var b:=smoothstep(2.6,3.55,clock)
		var c:=smoothstep(3.6,4.21,clock)
		target=Vector3(-.029*a+.055*b-.037*c,.014*a-.023*b+.012*c,.027*a)
		if clock>=4.35:
			g.release()
	g.step(h,1,target)
	cloth.deform(g,not record)
	hand.track(g,cloth)
	draw_study()
	clock+=h
	frame_id+=1
	if clock>=5.6 and not manual:
		if record:
			print("frames=",frame_id," pad target gap m=",hand.min_gap," .. ",hand.max_gap)
			get_tree().quit()
		clock=0

func tube(path: Array) -> void:
	var pts: Array=path[1]
	var rr: Array=path[2]
	var aspect: float=path[3]
	var v:=PackedVector3Array()
	var ids:=PackedInt32Array()
	var a:=Vector3.ZERO
	var count:=16
	for i in pts.size():
		var axis: Vector3=(pts[mini(i+1,pts.size()-1)]-pts[maxi(i-1,0)]).normalized()
		if i==0:
			a=axis.cross(Vector3.BACK).normalized()
			if a.length()<.1:
				a=Vector3.RIGHT
		a=a.slide(axis).normalized()
		var b:=axis.cross(a)
		for j in count:
			var t:=TAU*j/count
			v.append(pts[i]+(a*cos(t)+b*sin(t)*aspect)*float(rr[i]))
			if i>0:
				var k: int=(i-1)*count+j
				var l: int=(i-1)*count+(j+1)%count
				ids.append_array(PackedInt32Array([k,l,k+count,l,l+count,k+count]))
	for j in range(1,count-1):
		var k: int=(pts.size()-1)*count
		ids.append_array(PackedInt32Array([0,j+1,j,k,k+j,k+j+1]))
	surfaces.append([path[0],v,ids])

func band(mat: int,rows: Array) -> void:
	var v:=PackedVector3Array()
	var ids:=PackedInt32Array()
	for row in rows:
		for x in [row[0],row[1]]:
			v.append(Vector3(x,row[2],row[3]-1.47*x*x))
		var i:=v.size()-4
		if i>=0:
			ids.append_array(PackedInt32Array([i,i+1,i+2,i+1,i+3,i+2]))
	surfaces.append([mat,v,ids])

func draw_study() -> void:
	surfaces=[[0,cloth.posed,cloth.indices]]
	band(5,[[.022,.039,-.104,.004],[-.025,.096,.16,.006]])
	band(6,[[.029,.03,-.078,.008],[.022,.036,-.067,.009],[.017,.046,.061,.012],[.026,.04,.09,.012],[.016,.051,.114,.015],[.018,.048,.15,.014]])
	band(1,[[.022,.031,-.115,.005],[-.015,.016,.008,.007],[-.042,.004,.078,.009],[-.023,-.003,.1,.011],[-.037,-.006,.105,.012],[-.023,-.012,.158,.012]])
	band(1,[[.03,.04,-.115,.005],[.049,.085,.008,.008],[.062,.111,.078,.011],[.071,.09,.1,.011],[.075,.109,.105,.012],[.084,.098,.158,.012]])
	for y in [-.102,-.168]:
		tube([7,[Vector3(.029,y,-.008),Vector3(.029,y,.001),Vector3(.029,y,.005),Vector3(.029,y,.006)],[.008,.010,.009,.006],1])
		tube([8,[Vector3(.029,y,.006),Vector3(.029,y,.0065)],[.006,.005],1])
	for edge in [[Vector3(.022,-.115,.005),Vector3(-.015,.008,.007),Vector3(-.042,.078,.009),Vector3(-.023,.100,.011)],[Vector3(.04,-.115,.005),Vector3(.085,.008,.008),Vector3(.111,.078,.011),Vector3(.09,.10,.011)]]:
		var line: Array=[]
		for point in edge:
			line.append(point+Vector3(0,0,-1.47*point.x*point.x+.00065))
		tube([0,line,[.0008,.001,.001,.001],1])
	for path in hand.paths:
		tube(path)
	if record:
		var f:=FileAccess.open("res://out/%04d.dat"%frame_id,FileAccess.WRITE)
		f.store_32(surfaces.size())
		for s in surfaces:
			f.store_32(s[0])
			f.store_32(s[1].size())
			f.store_32(s[2].size())
			f.store_buffer(s[1].to_byte_array())
			f.store_buffer(s[2].to_byte_array())
		f.close()
		return
	for i in surfaces.size():
		var s: Array=surfaces[i]
		if i==models.size():
			var node:=MeshInstance3D.new()
			add_child(node)
			var mat:=StandardMaterial3D.new()
			mat.albedo_color=Color(colors[s[0]])
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			node.material_override=mat
			models.append(node)
		if i==0:
			update_wool(models[i])
			continue
		var arrays: Array=[]
		arrays.resize(Mesh.ARRAY_MAX)
		var v: PackedVector3Array=s[1]
		var ix: PackedInt32Array=s[2].duplicate()
		var ns:=PackedVector3Array()
		ns.resize(v.size())
		for j in range(0,ix.size(),3):
			var a:=ix[j]
			var b:=ix[j+1]
			var c:=ix[j+2]
			var n:=(v[b]-v[a]).cross(v[c]-v[a])
			ns[a]+=n
			ns[b]+=n
			ns[c]+=n
			ix[j+1]=c
			ix[j+2]=b
		for j in ns.size():
			ns[j]=ns[j].normalized()
		arrays[Mesh.ARRAY_VERTEX]=v
		arrays[Mesh.ARRAY_NORMAL]=ns
		arrays[Mesh.ARRAY_INDEX]=ix
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		models[i].mesh=mesh

func update_wool(node: MeshInstance3D) -> void:
	if not wool:
		wool=ShaderMaterial.new()
		wool.shader=preload("wool.gdshader")
		var channels:=PackedFloat32Array()
		channels.resize(cloth.base.size()*4)
		var morph:=PackedVector3Array()
		morph.resize(cloth.base.size())
		for j in cloth.ids.size():
			var i: int=cloth.ids[j]
			morph[i]=cloth.delta[i]
			for k in 4:
				channels[4*i+k]=cloth.factors[j][k]
		var arrays: Array=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=cloth.base
		arrays[Mesh.ARRAY_CUSTOM1]=morph.to_byte_array().to_float32_array()
		arrays[Mesh.ARRAY_CUSTOM2]=channels
		var idx: PackedInt32Array=cloth.indices.duplicate()
		for j in range(0,idx.size(),3):
			var a:=idx[j+1]
			idx[j+1]=idx[j+2]
			idx[j+2]=a
		arrays[Mesh.ARRAY_INDEX]=idx
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},(Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT))
		node.mesh=mesh
		node.extra_cull_margin=.15
		node.material_override=wool
		wool.set_shader_parameter("gather_origin",cloth.origin)
		wool.set_shader_parameter("recovery_s",g.material.recovery_s)
	wool.set_shader_parameter("amount",g.amount)
	wool.set_shader_parameter("pull",g.pull)
	wool.set_shader_parameter("lag",g.velocity.x*.007)
	wool.set_shader_parameter("tension_amp",g.material.wrinkle_m*g.pull.length()/g.region.max_pull_m)
	wool.set_shader_parameter("recovery_age",g.age if g.phase=="recover" else -1.)
	wool.set_shader_parameter("recover_start",g.start_amount)
