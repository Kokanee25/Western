extends RefCounted
## A small piece of the room opposite the counter, only visible to the
## reflected camera. Reuse the original sash. Give the glass a view outside.
const Cabinet := preload("res://experiments/saloon_realism/variant/cabinet.gd")
const SKY := preload("res://experiments/saloon_realism/variant/street.gdshader")
const LAYER := 8
const CONTROL := 32
var mesh := Cabinet.Batch.new()
var material := ShaderMaterial.new()
var model: MeshInstance3D
var original_wall: Array[MeshInstance3D] = []
var mask := 0
var camera: Camera3D
var observer: Camera3D
var viewport: SubViewport
var size: Vector2i


func _tone(tint: String, style: float) -> Color:
	var c := Color(tint).srgb_to_linear()
	c.a = style
	return c


func _block(x: float,y: float,z: float,w: float,h: float,d: float,tint: String,
		style := 1.0, slope := 0.0) -> void:
	var u := Vector3.RIGHT*w
	var v := Vector3.UP*h
	var r := Vector3(0,slope,d)
	var p := Vector3(x,y,z)-(u+v+r)*0.5
	var c := _tone(tint,style)
	mesh.face(p,p+r,p+r+v,p+v,c)
	mesh.face(p+u,p+u+v,p+u+v+r,p+u+r,c)
	mesh.face(p,p+u,p+u+r,p+r,c)
	mesh.face(p+v,p+v+r,p+v+u+r,p+v+u,c)
	mesh.face(p,p+v,p+v+u,p+u,c)
	mesh.face(p+r,p+r+u,p+r+u+v,p+r+v,c)


func _lathe(x: float,y: float,z: float,profile: Array,tint: String,style := 1.0) -> void:
	var p := Vector3(x,y,z)
	var c := _tone(tint,style)
	for i in 28:
		var a := Vector3(sin(i*TAU/28),0,cos(i*TAU/28))
		var b := Vector3(sin((i+1)*TAU/28),0,cos((i+1)*TAU/28))
		for j in range(1,profile.size()):
			var left: Vector2 = profile[j-1]
			var right: Vector2 = profile[j]
			var lo := p+Vector3.UP*left.y
			var hi := p+Vector3.UP*right.y
			mesh.face(lo+a*left.x,lo+b*left.x,hi+b*right.x,hi+a*right.x,c)


func _outside() -> void:
	# The distant sky is seen through the window and between two roofs.
	_block(37,3,10,0.1,22,52,"ffffff",0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1827
	for ridge in 2:
		var p := Vector3(31.0-5*ridge,2,-12)
		for i in 192:
			var z := p.z+0.25
			var y := 2.92-0.73*ridge+0.64*sin(0.84*z+ridge)+0.33*sin(z*2.41)+rng.randf_range(-0.15,0.15)
			var q := Vector3(p.x,y,z)
			mesh.face(Vector3(p.x,-1,p.z),Vector3(q.x,-1,q.z),q,p,
					_tone("897d7c" if ridge==0 else "575566",0.25))
			p = q
	_block(19,-0.12,10,22,0.1,28,"c19063",0.25)
	# False fronts, overhangs, fascia, coloured window lights and posts.
	for row: Array in [[17.2,6.96,4.65,3.52],[16.6,12.42,4.1,2.81],[19.4,17.03,4.0,4.8]]:
		var x: float = row[0]
		var z: float = row[1]
		var w: float = row[2]
		var h: float = row[3]
		_block(x,h/2,z,0.2,h,w,"754432",0.25)
		for y in [h-0.06,h-0.25,2.47]:
			_block(x-0.14,y,z,0.34,0.085,w+0.1,"432923",0.25)
		_block(x-0.72,2.4,z,1.32,0.095,w,"41251e",0.25)
		for i in 4:
			var post := z+(float(i)/3-0.5)*(w-0.18)
			_block(x-1.28,1.17,post,0.092,2.35,0.092,"503222",0.25)
			if i == 3:
				continue
			var centre := post+(w-0.18)/6.0
			_block(x-0.13,1.4,centre,0.10,1.48,0.93,"302527",0.25)
			_block(x-0.19,1.4,centre,0.02,1.32,0.79,"ffa558",0.50)
			_block(x-0.22,1.4,centre,0.05,1.4,0.052,"402415",0.25)
			_block(x-0.22,1.47,centre,0.05,0.056,0.84,"402415",0.25)
	# Porch handrail, posts and the hanging edge of the awning.
	_block(8.88,2.97,9.74,0.12,0.19,6.0,"52321d",0.25)
	for post in [8.55,10.41,12.27]:
		_block(8.87,1.45,post,0.129,2.90,0.129,"513322",0.25)
		for y in [0.94,2.45,2.79]:
			_block(8.87,y,post,0.20,0.075,0.20,"362622",0.25)
		for direction in [-1,1]:
			_block(8.87,2.64,post+direction*0.223,0.079,0.089,0.452,"56301c",0.25,0.45*direction)
	_block(8.87,0.97,9.74,0.13,0.094,6.0,"392719",0.25)


func _interior(plan: Dictionary) -> void:
	# The mirror sees a return wall and a real opening around the existing sash.
	for span: Array in [[0.0,8.91],[10.57,13.62]]:
		_block(7.32,2.2,(span[0]+span[1])/2.0,0.11,4.4,span[1]-span[0],"656152")
	_block(7.32,0.50,9.74,0.11,1.01,1.69,"79452b")
	_block(7.32,3.56,9.74,0.11,1.54,1.69,"656152")
	for z in [8.84,10.64]:
		_block(7.01,1.91,z,0.103,1.97,0.145,"492719")
		_block(6.95,1.91,z,0.028,1.98,0.027,"b1804a")
	_block(6.98,0.988,9.74,0.271,0.067,2.08,"985b38")
	_block(7.01,2.87,9.74,0.21,0.14,2.08,"713922")
	# The rolled shade and pull cord break up the top of the opening.
	_block(6.93,2.64,9.74,0.014,0.36,1.68,"55634a")
	_block(6.93,2.45,9.74,0.033,0.029,1.71,"b48351")
	_block(6.92,2.277,9.74,0.009,0.34,0.01,"ad8554")
	_lathe(6.92,2.096,9.74,[Vector2(0.024,0),Vector2(0.008,0.065)],"e8b474")
	for n in 88:
		var z := 0.02+n*0.155
		_block(7.18,0.45,z,0.04,0.90,0.151,"6b3723")
		if z < 8.76 or z>10.72:
			_block(7.24,1.91,z,0.029,1.79,0.011,"635341")
	# Different sizes, subjects and hanging heights on the return wall.
	for frame: Array in [[4.12,1.84,1.24],[7.34,1.86,0.96],[11.97,1.72,0.79]]:
		var z: float = frame[0]
		var y: float = frame[1]
		var s: float = frame[2]
		for edge: Array in [[0,1.07,0.82,"452b1f"],[0.026,1.01,0.76,"be8747"],[0.041,0.96,0.71,"523322"]]:
			_block(7.18-edge[0],y,z,0.04,edge[2]*s,edge[1]*s,edge[3])
		var w := 0.445*s
		var h := 0.321*s
		var art := _tone("ffffff",0.75)
		mesh.face(Vector3(7.1,y-h,z-w),Vector3(7.1,y-h,z+w),Vector3(7.1,y+h,z+w),
				Vector3(7.1,y+h,z-w),art,Vector2.ZERO)
	_block(4.86,3.81,6.89,5.1,0.1,13.7,"472515")
	for i in 9:
		_block(4.86,3.67,0.55+i*1.54,5.1,0.18,0.14,"67371e")
	for item: Dictionary in plan.furniture:
		if item.kit != "card_table" or item.at[0] > 7.0:
			continue
		var x: float = item.at[0]
		var z: float = item.at[1]
		_lathe(x,0,z,[Vector2(0.3,0.04),Vector2(0.08,0.16),Vector2(0.08,0.56),
				Vector2(0.23,0.68),Vector2(0.60,0.705),Vector2(0.60,0.77),Vector2(0.001,0.77)],"8e532c")
		for side in [-1,1]:
			for offset in [-0.18,0.18]:
				_block(x+offset,0.59,z+side*1.02,0.039,1.18,0.044,"75391c")
			for y in [0.56,0.91,1.01,1.15]:
				_block(x,y,z+side*1.02,0.39,0.056,0.033,"93532e")
			_block(x,0.5,z+side*0.84,0.41,0.05,0.42,"793e22")
			for offset in [-0.18,0.18]:
				_block(x+offset,0.24,z+side*0.67,0.039,0.48,0.044,"75391c")
	for z in [6.867,10.222]:
		_block(3.4,3.38,z,0.017,0.8,0.017,"624528")
		_lathe(3.4,2.625,z,[Vector2(0.016,0),Vector2(0.13,0.082),Vector2(0.124,0.17),
				Vector2(0.054,0.22),Vector2(0.053,0.32)],"ba8240")
		_lathe(3.4,2.625,z,[Vector2(0.079,0.21),Vector2(0.178,0.304),Vector2(0.15,0.388),
				Vector2(0.098,0.437),Vector2(0.043,0.45)],"ffcf89",0.5)
		_lathe(3.4,2.625,z,[Vector2(0.223,0.346),Vector2(0.22,0.365),
				Vector2(0.092,0.462),Vector2(0.019,0.49)],"b57730")


func build(plan: Dictionary) -> void:
	_interior(plan)
	_outside()
	material.shader = SKY
	material.set_shader_parameter("oak",load(Cabinet.OAK+"rough.jpg"))
	model = MeshInstance3D.new()
	model.mesh = mesh.build(material)
	model.layers = LAYER
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.extra_cull_margin = 0.5
	mesh = null


func install(stage: Node3D, main: Camera3D, reflected: Camera3D, window: Material) -> void:
	camera = main
	observer = reflected
	viewport = observer.get_viewport() as SubViewport
	size = viewport.size
	mask = camera.cull_mask
	assert(observer.cull_mask == 3)
	for child in stage.get_children():
		if child is MeshInstance3D:
			var x: float = child.position.x
			if is_equal_approx(x,7.32) or is_equal_approx(x,4.82) or child.material_override == window:
				assert(child.layers == 1)
				original_wall.append(child)
	assert(original_wall.size() == 72+5+1)
	stage.add_child(model)
	camera.cull_mask = mask & ~LAYER
	apply(false,21.5)


func apply(on: bool, hour: float) -> void:
	material.set_shader_parameter("hour",hour)
	model.visible = on
	for wall in original_wall:
		wall.layers = CONTROL if on else 1
	observer.cull_mask = 3|LAYER if on else 3
	var expected := size*2 if on else size
	if viewport.size != expected:
		viewport.size = expected
	assert((camera.cull_mask & LAYER) == 0 and (observer.cull_mask & 4) == 0)
	assert((observer.cull_mask & CONTROL) == 0)


func restore() -> void:
	apply(false,21.5)
	camera.cull_mask = mask
	model.free()
	assert(viewport.size == size and observer.cull_mask == 3)
	for wall in original_wall:
		assert(wall.layers == 1)
