extends RefCounted
## A reversible visual insert for the isolated service study. All dimensions
## below use the kit's axes in metres. Local +Z is the front of the cabinet.
const KIT := "res://assets/props/kit/back_bar.json"
const OAK := "res://assets/textures/scans/oak_veneer_01/"
const FINISH := preload("res://experiments/saloon_realism/variant/cabinet.gdshader")
const WALNUT := Color(0.61,0.40,0.31)
const DARK := Color(0.32,0.19,0.15)
const HONEY := Color(0.95,0.71,0.54,0.52)
const BRASS := Color(1.0,0.98,0.92,0.0)
var panes := 0
var plane_x := 0.0


class Batch:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()

	func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tone: Color,
			origin := Vector2.ZERO, rotate := false) -> void:
		var i := vertices.size()
		var n := (b-a).cross(d-a).normalized()
		var u := (Vector2.UP if rotate else Vector2.RIGHT) * a.distance_to(b)
		var v := (Vector2.RIGHT if rotate else Vector2.DOWN) * a.distance_to(d)
		vertices.append_array([a,b,c,d])
		uv.append_array([origin, origin+u, origin+u+v, origin+v])
		for corner in 4:
			normals.append(n)
			colors.append(tone)
		indices.append_array([i,i+2,i+1, i,i+3,i+2])

	func build(surf: Material) -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0,surf)
		return mesh


var wood := Batch.new()
var backing := Batch.new()
var mirrors := Batch.new()


func _xyz(at: Array) -> Vector3:
	return Vector3(at[0],at[1],at[2])


func _box(at: Vector3, size: Vector3, tone: Color, bevel := 0.002, rear := false) -> void:
	var batch := backing if rear else wood
	var w := Vector3.RIGHT * size.x
	var h := Vector3.UP * size.y
	var depth := Vector3.BACK * (size.z-bevel)
	var base := at-size/2
	var p := base+depth
	var shift := Vector2(at.y + at.z*7, at.x+at.z)
	var horizontal := size.x > size.y
	batch.face(base,base+h,base+w+h,base+w,tone,shift,horizontal)
	batch.face(base,p,p+h,base+h,tone,shift)
	batch.face(base+w,base+w+h,p+w+h,p+w,tone,shift,true)
	batch.face(base,base+w,p+w,p,tone,shift,true)
	batch.face(base+h,p+h,p+w+h,base+w+h,tone,shift)
	var corners := [p,p+w,p+w+h,p+h]
	var inset := [Vector3(1,1,1),Vector3(-1,1,1),Vector3(-1,-1,1),Vector3(1,-1,1)]
	var lip := []
	for k in 4:
		lip.append(corners[k] + inset[k]*bevel)
	batch.face(lip[0],lip[1],lip[2],lip[3],tone,shift,horizontal)
	if bevel > 0:
		for i in 4:
			var j := (i+1)%4
			batch.face(corners[i],corners[j],lip[j],lip[i],HONEY if tone==WALNUT else tone,shift,true)


func _turn(x: float, z: float, profile: Array, tone: Color, grooves := false) -> void:
	var count := 64 if grooves else 32
	var old: Array[Vector3] = []
	for i in range(count+1):
		var a := TAU*i/count
		var r := 1.0 - (0.082 * (1.0-cos(16*a)) if grooves else 0.0)
		var row: Array[Vector3] = []
		for pair: Array in profile:
			var radius: float = pair[1]*r
			row.append(Vector3(x+sin(a)*radius,pair[0],z+cos(a)*radius))
		if i > 0:
			for k in range(row.size()-1):
				wood.face(old[k],row[k],row[k+1],old[k+1],tone,Vector2(x+0.064*a,old[k].y))
		old = row


func _column(x: float) -> void:
	var z := -0.118
	for y in [1.034,2.70]:
		_box(Vector3(x,y,z),Vector3(0.159,0.088,0.187),WALNUT,0.009)
	_turn(x,z,[[1.073,0.079],[1.089,0.079],[1.097,0.064],[1.106,0.061],[1.116,0.073],
			[1.129,0.073],[1.138,0.064],[1.165,0.057],[1.203,0.067],[1.228,0.064],
			[1.257,0.050],[1.286,0.046],[1.299,0.054],[1.31,0.061],[1.325,0.061]],HONEY)
	_turn(x,z,[[1.318,0.057],[1.337,0.068],[1.54,0.067],[2.16,0.059],[2.386,0.058],
			[2.412,0.050]],WALNUT,true)
	_turn(x,z,[[2.40,0.056],[2.41,0.060],[2.425,0.059],[2.438,0.046],[2.456,0.047],
			[2.493,0.065],[2.519,0.068],[2.546,0.054],[2.582,0.051],[2.61,0.071],
			[2.622,0.077],[2.644,0.073],[2.663,0.079]],HONEY)
	for y in [1.316,2.417]:
		_turn(x,z,[[y-0.007,0.059],[y-0.004,0.064],[y+0.004,0.064],[y+0.007,0.059]],BRASS)


func _mirror(part: Dictionary) -> void:
	var dim := _xyz(part["size"])
	var at := _xyz(part.at) + Vector3.BACK * dim.z/2
	var points := PackedVector2Array()
	var first := mirrors.vertices.size()
	for p: Array in part.draw.outline:
		var v := Vector2(p[0],p[1])
		points.append(v)
		mirrors.vertices.append(at+Vector3(v.x,v.y,0))
		mirrors.normals.append(Vector3.BACK)
		mirrors.colors.append(Color.WHITE)
		mirrors.uv.append(Vector2(v.x/dim.x+0.5,v.y/dim.y+0.5))
	for i in Geometry2D.triangulate_polygon(points):
		mirrors.indices.append(first+i)


func _arch(part: Dictionary) -> void:
	# Sweep the face profile over the jambs and round the kit's spring line.
	# The inner and outer arcs follow the frame's cut outline exactly.
	var center := _xyz(part.at)
	var outline: Array = part.draw.outline
	var n := int(outline.size()/2)
	var profile := [[0.0,-0.202],[0.0,-0.173],[0.089,-0.165],[0.165,-0.166],
			[0.235,-0.174],[0.34,-0.174],[0.48,-0.157],[0.625,-0.156],
			[0.73,-0.165],[0.83,-0.162],[0.91,-0.15],[1.0,-0.153],[1.0,-0.2]]
	var old: Array[Vector3] = []
	var length := 0.0
	for i in n:
		var inner := _point(outline[1+i])
		var outer := _point(outline[(2*n-i)%(2*n)])
		var row: Array[Vector3] = []
		for pair: Array in profile:
			var v := inner.lerp(outer,pair[0])
			row.append(Vector3(center.x+v.x,center.y+v.y,pair[1]))
		if i > 0:
			for j in range(row.size()-1):
				var tone := BRASS if j in [1,2] else (HONEY if j in [5,6,9] else DARK)
				wood.face(old[j],row[j],row[j+1],old[j+1],tone,Vector2(length,0.02*j),true)
			length += old[0].distance_to(row[0])
		old = row
	_box(Vector3(center.x,2.617,-0.146),Vector3(0.091,0.132,0.052),WALNUT,0.011)
	_box(Vector3(center.x,2.615,-0.118),Vector3(0.036,0.067,0.014),BRASS,0.006)


func _point(v: Array) -> Vector2:
	return Vector2(v[0],v[1])

func _shelf(at: Vector3, dim: Vector3) -> void:
	var face := at.z + dim.z*0.5
	_box(at,dim,WALNUT,0.004)
	_box(Vector3(at.x,at.y-0.019,face-0.017),Vector3(dim.x-0.018,0.016,0.036),DARK,0.003)
	_box(Vector3(at.x,at.y+0.006,face),Vector3(dim.x,0.008,0.008),BRASS,0.002)
	_box(Vector3(at.x,at.y-0.011,face),Vector3(dim.x,0.007,0.009),HONEY,0.002)
	# Low retaining rail with four turned stanchions, clear of the bottle feet.
	_box(Vector3(at.x,at.y+0.045,face-0.005),Vector3(0.963,0.007,0.007),BRASS)
	for offset in [-0.473,-0.159,0.159,0.473]:
		_turn(at.x+offset,face-0.005,[[at.y+0.015,0.009],[at.y+0.022,0.009],
				[at.y+0.027,0.005],[at.y+0.044,0.005],[at.y+0.05,0.008],
				[at.y+0.055,0.005],[at.y+0.056,0.001]],BRASS)


func _bracket(at: Vector3) -> void:
	var profile := [[-0.09,-0.058],[-0.081,-0.043],[-0.069,-0.041],[-0.064,-0.052],
			[-0.054,-0.052],[-0.039,-0.035],[-0.027,-0.004],[0.006,0.031],
			[0.035,0.044],[0.043,0.046],[0.039,0.061],[0.043,0.075],
			[0.053,0.083],[0.062,0.088],[0.069,0.084],[0.078,0.075]]
	var w := Vector3.RIGHT*0.016
	var last := at-Vector3(0,0.09,0.087)
	for p: Array in profile:
		var end := at+Vector3(0,p[0],p[1])
		var back := at+Vector3(0,p[0],-0.089)
		var prev := at+Vector3(0,last.y-at.y,-0.089)
		wood.face(last-w,last+w,end+w,end-w,HONEY)
		wood.face(last+w,prev+w,back+w,end+w,WALNUT)
		wood.face(last-w,end-w,back-w,prev-w,WALNUT)
		last = end


func _base(parts: Dictionary) -> void:
	_box(Vector3(0,0.47,-0.007),Vector3(2.49,0.94,0.43),DARK,0.004)
	var panel: Dictionary = parts["panel%d"]
	for i in int(panel.repeat.count):
		var pos := _xyz(panel.at) + _xyz(panel.repeat.step)*i
		_box(pos,_xyz(panel["size"]),WALNUT,0.006)
		_box(pos+Vector3.BACK*0.011,Vector3(0.435,0.583,0.026),DARK,0.007)
		_box(pos+Vector3.BACK*0.025,Vector3(0.401,0.552,0.035),WALNUT,0.016)
		var pull := pos+Vector3(0,0.175,0.051)
		_box(pull,Vector3(0.09,0.03,0.019),BRASS,0.006)
		_box(pull+Vector3(0,-0.014,0.012),Vector3(0.061,0.022,0.022),BRASS,0.005)
	_box(Vector3(0,0.073,0.21),Vector3(2.498,0.13,0.095),WALNUT,0.008)
	_box(Vector3(0,0.885,0.218),Vector3(2.498,0.135,0.073),WALNUT,0.007)
	_box(Vector3(0,0.935,0.246),Vector3(2.498,0.029,0.049),HONEY,0.005)
	var size := _xyz(parts.counter["size"])
	size.x = 2.50
	_box(_xyz(parts.counter.at),size,WALNUT,0.006)
	_box(Vector3(0,0.966,0.285),Vector3(2.498,0.007,0.006),BRASS,0.002)


func _mill(parts: Dictionary) -> void:
	_base(parts)
	_box(Vector3(0,1.87,-0.215),Vector3(2.498,1.76,0.02),DARK,0.002,true)
	for i in 2:
		_mirror(parts["mirror%d"%i])
		_arch(parts["frame%d"%i])
	for i in 3:
		_column(parts["column%d"%i].at[0])
	for i in 4:
		var shelf: Dictionary = parts["shelf%d"%i]
		_shelf(_xyz(shelf.at),_xyz(shelf["size"]))
		for j in 2:
			_bracket(_xyz(parts["bracket%d_%d"%[i,j]].at))
	# Routed crown, with a run of projecting dentils beneath the cyma.
	for band in [[2.672,0.055,-0.059,HONEY],[2.721,0.055,-0.029,WALNUT],
			[2.748,0.014,0.005,BRASS],[2.826,0.145,-0.005,WALNUT],
			[2.917,0.046,0.04,DARK],[2.94,0.022,0.055,HONEY],
			[2.981,0.062,0.07,WALNUT],[3.025,0.037,0.091,HONEY],
			[3.058,0.034,0.115,WALNUT]]:
		var front: float = band[2]
		_box(Vector3(0,band[0],(front-0.2)/2),Vector3(2.5,band[1],front+0.2),
				band[3],minf(0.007,band[1]*0.32))
	for i in 42:
		_box(Vector3(2.5*((i+0.5)/42.0-0.5),2.87,0.011),Vector3(0.036,0.05,0.038),HONEY)


func install(parent: Node3D, plan: Dictionary, silver: Material) -> void:
	assert(panes == 0)
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KIT))
	var parts := {}
	for part: Dictionary in spec.members:
		parts[part.id] = part
	_mill(parts)
	var mat := ShaderMaterial.new()
	mat.shader = FINISH
	mat.set_shader_parameter("oak",load(OAK+"albedo.jpg"))
	mat.set_shader_parameter("pore",load(OAK+"rough.jpg"))
	var meshes := [wood.build(mat),backing.build(mat),mirrors.build(silver)]
	var cabinet := Node3D.new()
	cabinet.name = "BackBarStudy"
	parent.add_child(cabinet)
	for fixture: Dictionary in plan.fixtures:
		if fixture.kit != "back_bar":
			continue
		var turn := Basis(Vector3.UP,deg_to_rad(fixture.facing))
		var origin: Array = fixture.at
		var step: Array = fixture.repeat.step
		for i in int(fixture.repeat.count):
			var at := Vector3(origin[0]+i*step[0],0,origin[1]+i*step[1])
			for key in ["mirror0","mirror1"]:
				var part: Dictionary = parts[key]
				var face := at+turn*(_xyz(part.at)+Vector3.BACK*float(part["size"][2])/2)
				assert(panes == 0 or is_equal_approx(plane_x,face.x))
				plane_x = face.x
				panes += 1
			for k in 3:
				var item := MeshInstance3D.new()
				item.mesh = meshes[k]
				item.transform = Transform3D(turn,at)
				item.layers = 1 if k == 0 else 4
				if k == 2:
					item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				cabinet.add_child(item)
	assert(panes == 8)
	wood = null
	backing = null
	mirrors = null
