extends "res://experiments/saloon_realism/variant/cabinet.gd"
## Loose visual assembly for the service study. Axis X along the bar, +Z toward customers.
const TOP := preload("res://experiments/saloon_realism/variant/polish.gdshader")
const BAR_KIT := "res://assets/props/kit/bar.json"
const CURL := Color(0.82,0.53,0.37,0.73)
const EDGE := Color(0.43,0.23,0.15)
var slab := Batch.new()
var sections := 0


func _rail(start: Vector3, along: Vector3, radius: float, tone: Color, steps:=24) -> void:
	var up := Vector3.UP
	if absf(along.normalized().y) > 0.95:
		up = Vector3.RIGHT
	var side := along.normalized().cross(up)
	for j in steps:
		var a := TAU*j/steps
		var b := TAU*(j+1)/steps
		var v := start + radius*(up*cos(a)+side*sin(a))
		var w := start + radius*(up*cos(b)+side*sin(b))
		wood.face(v,w,w+along,v+along,tone)
		if tone == BRASS:
			wood.face(start,w,v,v,tone)
			wood.face(start+along,v+along,w+along,w+along,tone)


func _sleeve(finish: Material, step: Vector3) -> ArrayMesh:
	# Centre the ferrule on the joint between the two 2.9 m rails.
	assert(step.is_equal_approx(Vector3.LEFT*3.0))
	wood = Batch.new()
	var mid := step*0.5+Vector3(0,0.16,0.5)
	_rail(mid-Vector3.RIGHT*0.05,Vector3.RIGHT*0.10,0.026,BRASS,48)
	for offset in [-0.03,0.0,0.03]:
		_rail(mid+Vector3.RIGHT*(offset-0.004),Vector3.RIGHT*0.008,0.030,BRASS)
	return wood.build(finish)


func _bead(at: Vector3, w: float, h: float, dz: float, tone: Color) -> void:
	for s in [-1,1]:
		_box(at+Vector3.RIGHT*s*w/2,Vector3(0.014,h+0.014,dz),tone,0.003)
		_box(at+Vector3.UP*s*h/2,Vector3(w-0.014,0.014,dz),tone,0.003)


func _panel(x: float) -> void:
	_box(Vector3(x,0.49,0.249),Vector3(0.465,0.52,0.036),EDGE)
	_bead(Vector3(x,0.49,0.275),0.428,0.49,0.025,CURL)
	_bead(Vector3(x,0.49,0.274),0.38,0.442,0.018,DARK)
	_box(Vector3(x,0.49,0.27),Vector3(0.363,0.423,0.037),WALNUT,0.015)
	_box(Vector3(x,0.875,0.252),Vector3(0.457,0.15,0.045),DARK)
	_bead(Vector3(x,0.875,0.276),0.416,0.109,0.024,HONEY)
	_box(Vector3(x,0.875,0.271),Vector3(0.373,0.072,0.029),EDGE,0.01)
	# Flush four-point brass escutcheon, burnished boss in the centre.
	var c := Vector3(x,0.875,0.287)
	for i in 4:
		var a := TAU*i/4
		var b := a+PI/4
		var d := a+PI/2
		wood.face(c,c+Vector3(0.088*cos(a),0.029*sin(a),0),
			c+Vector3(0.019*cos(b),0.012*sin(b),0),c+Vector3(0.088*cos(d),0.029*sin(d),0),BRASS)


func _console(x: float) -> void:
	_box(Vector3(x,0.59,0.27),Vector3(0.117,0.88,0.079),WALNUT,0.008)
	for offset in range(-2,3):
		_rail(Vector3(x+offset*0.017,0.286,0.308), Vector3.UP*0.499,0.006,CURL,12)
	for y in [0.223,0.818]:
		_box(Vector3(x,y,0.292),Vector3(0.119,0.088,0.06),EDGE,0.006)
		for side in [-1,1]:
			_box(Vector3(x,y+0.046*side,0.294),Vector3(0.12,0.013,0.069),HONEY)
	# Carved S-curve, terminating under the rolled front edge.
	var arc := PackedVector2Array([Vector2(0.305,0.855),Vector2(0.326,0.872),
		Vector2(0.329,0.899),Vector2(0.322,0.921),Vector2(0.337,0.954),
		Vector2(0.374,0.972),Vector2(0.409,0.976),Vector2(0.429,0.994),
		Vector2(0.431,1.017),Vector2(0.415,1.031),Vector2(0.305,1.031)])
	for i in range(arc.size()-1):
		var a := Vector3(x-0.034,arc[i].y,arc[i].x)
		var b := Vector3(x-0.034,arc[i+1].y,arc[i+1].x)
		var wide := Vector3.RIGHT*0.068
		wood.face(a,a+wide,b+wide,b,CURL)
		for j in 2:
			var left := Vector3(x-0.034,arc[i].y,0.301)
			var right := Vector3(x-0.034,arc[i+1].y,0.301)
			if j == 0:
				wood.face(left,a,b,right,WALNUT)
			else:
				wood.face(left+wide,right+wide,b+wide,a+wide,WALNUT)


func _body(kit: Dictionary) -> void:
	_box(Vector3(0,0.512,0),Vector3(2.995,1.024,0.478),DARK)
	for m: Dictionary in kit.members:
		var at := _xyz(m.at)
		var size := _xyz(m["size"])
		match m.id:
			"end_l","end_r","plinth","back","shelf","rail_low","rail_mid","frieze":
				_box(at,size,WALNUT,0.004)
			"pilaster%d","panel%d","rail_bracket%d":
				for i in int(m.repeat.count):
					var x := at.x + float(m.repeat.step[0])*i
					if m.id == "panel%d":
						_panel(x)
					elif m.id == "pilaster%d":
						_console(x)
					else:
						_rail(Vector3(x,0.16,0.305),Vector3.BACK*0.195,0.013,BRASS)
						_rail(Vector3(x,0.16,0.301),Vector3.BACK*0.024,0.04,BRASS)
						_rail(Vector3(x-0.016,0.16,0.5),Vector3.RIGHT*0.032,0.032,BRASS)
			"foot_rail":
				_rail(at-Vector3.RIGHT*size.x/2, Vector3.RIGHT*size.x, size.y/2, BRASS,48)
				for s in [-1,1]:
					_rail(Vector3(s*1.441-0.017,0.16,0.5), Vector3.RIGHT*0.034,0.029,BRASS)
	for y in [0.065,0.145,0.787,0.957,1.01]:
		_box(Vector3(0,y,0.3),Vector3(2.998,0.018,0.027),CURL,0.004)
	_rail(Vector3(-1.499,1.013,0.318),Vector3.RIGHT*2.998,0.0045,BRASS)
	_box(Vector3(0,1.015,0.09),Vector3(2.998,0.03,0.698),EDGE,0.005)


func _countertop(left: float, right: float) -> void:
	# Section ends meet at the join. Keep the 70 mm overhang on the exposed ends.
	slab = Batch.new()
	var run := Vector3.RIGHT*(right-left)
	var rear := Vector3(left,1.095,-0.34)
	var nose := Vector3(left,1.095,0.4675)
	slab.face(rear,nose,nose+run,rear+run,WALNUT)
	var previous := nose
	for i in range(1,25):
		var t := PI*i/24.0
		var p := Vector3(left,1.0625+0.0325*cos(t),0.4675+0.0325*sin(t))
		slab.face(previous,p,p+run,previous+run,WALNUT)
		var u := Vector3(left,1.0625,0.4675)
		slab.face(u,previous,p,p,WALNUT)
		slab.face(u+run,p+run,previous+run,previous+run,WALNUT)
		previous = p
	var foot := rear-Vector3.UP*0.065
	slab.face(foot,foot+run,previous+run,previous,WALNUT)
	slab.face(foot,rear,rear+run,foot+run,WALNUT)
	slab.face(foot,previous,nose,rear,WALNUT)
	slab.face(foot+run,rear+run,nose+run,previous+run,WALNUT)


func build(parent: Node3D, plan: Dictionary) -> void:
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BAR_KIT))
	_body(spec)
	var finish := ShaderMaterial.new()
	finish.shader = FINISH
	finish.set_shader_parameter("oak",load(OAK+"albedo.jpg"))
	finish.set_shader_parameter("pore",load(OAK+"rough.jpg"))
	var panels := wood.build(finish)
	for fixture: Dictionary in plan.fixtures:
		if fixture.kit != "bar":
			continue
		var turn := Basis(Vector3.UP,deg_to_rad(fixture.facing))
		var step: Array = fixture.repeat.step
		var count := int(fixture.repeat.count)
		var sleeve := _sleeve(finish, turn.inverse()*Vector3(step[0],0,step[1]))
		for i in count:
			var at := Vector3(fixture.at[0]+i*step[0],0,fixture.at[1]+i*step[1])
			_countertop(-1.57 if i == count-1 else -1.50,1.57 if i == 0 else 1.50)
			var mat := ShaderMaterial.new()
			mat.shader = TOP
			mat.set_shader_parameter("oak",load(OAK+"albedo.jpg"))
			mat.set_shader_parameter("grain",load(OAK+"rough.jpg"))
			mat.set_shader_parameter("board_seed",0.42*i)
			var parts := [panels,slab.build(mat)]
			if i < count-1:
				parts.append(sleeve)
			for mesh in parts:
				var item := MeshInstance3D.new()
				item.mesh = mesh
				item.transform = Transform3D(turn,at)
				parent.add_child(item)
			sections += 1
