extends RefCounted
## Intact display meshes for the local counter. Each kit keeps its given
## dimensions, foot origin and +Z front. No colliders or breakable nodes.
const SIDES := 48
const FILLS := [0.49,0.71,0.37,0.63,0.55,0.29]
var _library := {}


# Profile columns are radius / half-width, height / height, superellipse power.
# The pushed-up bottom meets the shelf on a rounded annular bearing surface.
func _body(kit: String, variant_id: int) -> Array:
	var phase := float(variant_id % 3 - 1)
	var outline: Array
	match kit:
		"gin_case_bottle":
			outline = [[0.81,0.045,7],[0.88,0.32,7],[0.966,0.693,7],
				[1,0.774,7],[0.979,0.788,7],[0.92,0.80,6],[0.60,0.824,3.8],
				[0.38,0.842,2.4],[0.325,0.856],[0.31,0.925]]
		"bitters_bottle":
			outline = [[1,0.045,9],[1,0.064,9],[0.968,0.078,9],[0.968,0.71,9],
				[0.995,0.723,9],[0.995,0.742,9],[0.963,0.759,8],[0.61,0.805,5],
				[0.391,0.825,2.5],[0.325,0.842],[0.31,0.925]]
		"liquor_flask":
			outline = [[0.951,0.045,2.6],[0.97,0.24,2.6],[0.972,0.526,2.6],
				[1,0.592,2.6],[0.99,0.635,2.6],[0.911,0.694,2.5],[0.673,0.753,2.3],
				[0.407,0.793],[0.288,0.839],[0.249,0.925]]
		"beer_bottle":
			outline = [[1,0.045],[0.977,0.16],[0.977,0.522+phase*0.024],
				[0.94,0.578+phase*0.024],[0.795,0.64],[0.557,0.685],
				[0.418,0.735],[0.361,0.805],[0.309,0.90],[0.312,0.925]]
		"ginger_beer_bottle":
			outline = [[1,0.045],[0.977,0.128],[0.98,0.61],[0.983,0.712],
				[0.947,0.75],[0.51,0.828],[0.392,0.851],[0.355,0.875],[0.347,0.925]]
		"decanter":
			outline = [[0.97,0.045],[0.952,0.062],[0.87,0.076],[0.851,0.092],
				[0.878,0.118],[0.967,0.176],[1,0.246],[1,0.445],[0.982,0.49],
				[0.902,0.536],[0.64,0.586],[0.312,0.639],[0.226,0.67],
				[0.212,0.705],[0.263,0.714],[0.264,0.729],[0.222,0.74],
				[0.236,0.815],[0.33,0.845],[0.333,0.86],[0.294,0.868],
				[0.168,0.868],[0.156,0.809]]
		_:
			var h := (0.599 if kit == "liquor_quart_flint" else 0.636) + phase*0.062
			outline = [[1,0.045],[0.981,0.13],[0.983,h-0.042],[0.989,h],
				[0.971,h+0.026],[0.911,h+0.053],[0.764,h+0.076],[0.445,h+0.111],
				[0.328,h+0.134],[0.299,h+0.151],[0.265,0.925]]
	var heel: float = outline[0][0]
	var power := 2.0 if outline[0].size() == 2 else float(outline[0][2])
	var path := [[0,0.048],[heel*0.42,0.032],[heel*0.75,0.007,power],
			[heel*0.857,0,power],[heel*0.941,0,power],[heel*0.988,0.015,power]]
	path.append_array(outline)
	if kit != "decanter":
		var lip: float = outline.back()[0]
		if kit == "beer_bottle":
			path.append_array([[lip*1.23,0.934],[lip*1.34,0.95],[lip*1.29,0.963],
					[lip*1.11,0.971],[lip*0.72,0.971],[lip*0.71,0.915]])
		else:
			path.append_array([[lip*1.17,0.929],[lip*1.2,0.94],[lip*1.1,0.945],
				[lip*1.196,0.958],[lip*1.19,0.971],[lip*1.134,0.976],
				[lip*0.74,0.976],[lip*0.725,0.932]])
	return path


func _row(row: Array) -> Vector3:
	return Vector3(row[0],row[1],2 if row.size() == 2 else row[2])


func _at(path: Array, height: float) -> Array:
	for j in range(1,path.size()):
		var lo := _row(path[j-1])
		var hi := _row(path[j])
		if lo.y <= height and height <= hi.y and hi.y > lo.y:
			var v := lo.lerp(hi,(height-lo.y)/(hi.y-lo.y))
			return [v.x,height,v.z]
	assert(false, "Unsupported fill height")
	return []


func _slice(path: Array, bottom: float, top: float) -> Array:
	var result := [_at(path,bottom)]
	for point: Array in path:
		if point[1] > bottom and point[1] < top:
			result.append(point.duplicate())
	result.append(_at(path,top))
	return result


func _contents(path: Array, height: float) -> Array:
	var result := [[0,0.068],[0.38,0.058],[0.655,0.037]]
	for sample: Array in _slice(path,0.049,height):
		sample[0] *= 0.932
		result.append(sample)
	var top := _row(result.back())
	# Meniscus climbing the inner wall, flat at the centre.
	result.append_array([[top.x*0.987,height+0.004,top.z],[top.x*0.933,height,top.z],
			[top.x*0.79,height-0.003,top.z],[0,height-0.003]])
	return result


func _surface(kit: String, part: String, path: Array, size: Vector3, variant_id: int) -> ArrayMesh:
	var paper := part == "Paper"
	var fluted := kit == "decanter" and part == "Glass"
	var n := 96 if fluted else SIDES
	var steps := n
	if paper:
		steps = 10 if kit in ["bitters_bottle","gin_case_bottle"] else 14
		if kit == "liquor_flask":
			steps = 12
	var cols := steps+1
	var points := PackedVector3Array()
	var uv := PackedVector2Array()
	var normals := PackedVector3Array()
	var tri := PackedInt32Array()
	var seed_value := 1.381*variant_id
	for j in path.size():
		var line := _row(path[j])
		var h := line.y
		var wrap := smoothstep(0.73,0.85,h) if kit == "liquor_flask" else 0.0
		var half_width := size.x*0.5
		var half_depth := lerpf(size.z,size.x,wrap)*0.5
		for i in cols:
			var u := float(i)/steps
			var a := TAU*(u-0.5)*steps/n
			var c := cos(a)
			var s := sin(a)
			var radius := line.x/pow(pow(absf(c),line.z)+pow(absf(s),line.z),1.0/line.z)
			# Hand-worked shoulders and a faint side seam. Keep the four
			# cardinal tangencies exact to preserve the nominal envelope.
			var wave := sin(3*a+seed_value+11*h) + 0.42*sin(7*a-6*h)
			radius *= 1.0 - 0.0038*(1.45-wave)*pow(sin(2*a),2)
			if fluted:
				var relief := smoothstep(0.08,0.19,h)*(1.0-smoothstep(0.49,0.62,h))
				radius *= 1.0-relief*0.029*(1.0-cos(16*a))
			var lift := 0.0
			if paper:
				lift = 0.00035 + 0.00007*sin(4*a+seed_value)*sin(51*h)
			var pos := Vector3((radius*half_width+lift)*s,h*size.y,(radius*half_depth+lift)*c)
			points.append(pos)
			if paper:
				var v := inverse_lerp(path.back()[1],path.front()[1],h)
				uv.append(Vector2(pos.x,v))
			else:
				uv.append(Vector2(u,h))
		if paper:
			var left := points[j*cols].x
			var right := points[j*cols+steps].x
			for i in cols:
				var k := j*cols+i
				uv[k].x = inverse_lerp(left,right,uv[k].x)
	for j in path.size():
		for i in cols:
			var k := j*cols+i
			var prev := k-1 if i>0 else (k if paper else k+steps-1)
			var next := k+1 if i<steps else (k if paper else k-steps+1)
			var side := points[next]-points[prev]
			var down := points[k]-points[k-cols] if j>0 else Vector3.ZERO
			var up := points[k+cols]-points[k] if j+1<path.size() else Vector3.ZERO
			var normal := side.cross(up.normalized()+down.normalized()).normalized()
			if normal == Vector3.ZERO:
				normal = Vector3.DOWN if j==0 else Vector3.UP
			normals.append(normal)
			if j==0 or i==0:
				continue
			if path[j-1][0] != 0:
				tri.append_array(PackedInt32Array([k-cols-1,k,k-cols]))
			if path[j][0] != 0:
				tri.append_array(PackedInt32Array([k-cols-1,k-1,k]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = tri
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func _profiles(kit: String, v: int, size: Vector3) -> Dictionary:
	var path := _body(kit,v)
	var parts := {}
	var stone := kit == "ginger_beer_bottle"
	if stone:
		var dip := path.find([0.98,0.61])
		parts.Stone = path.slice(0,dip+1)
		parts.Seal = path.slice(dip)
	else:
		parts.Glass = path
		parts.Liquid = _contents(path,0.396 if kit == "decanter" else FILLS[v])
	if kit == "decanter":
		parts.Stopper = [[0,0.813],[0.136,0.813],[0.168,0.872],[0.295,0.88],
			[0.318,0.891],[0.221,0.905],[0.233,0.912],[0.413,0.943],
			[0.454,0.955],[0.443,0.97],[0.381,0.986],[0.23,1],[0,1]]
		return parts
	var lip: float = _at(path,0.925)[0]
	var plug := lip*0.76
	var wax := not stone and kit != "beer_bottle" and v in [0,2,5]
	var top := 0.993 if wax else 1.0
	parts.Cork = [[0,0.902],[plug*0.94,0.902],[plug,0.973],
			[plug*1.044,top-0.004],[plug*0.98,top],[0,top]]
	if wax:
		parts.Seal = [[lip*1.058,0.866],[lip*1.087,0.88],[lip*1.068,0.917],
				[lip*1.274,0.93],[lip*1.247,0.975],[lip*0.947,0.987],
				[lip*0.877,0.995],[lip*0.794,1],[0,1]]
		parts.Accent = [[lip*1.07,0.892],[lip*1.095,0.895],
				[lip*1.093,0.904],[lip*1.065,0.907]]
	elif kit == "beer_bottle":
		parts.Accent = [[lip*1.04,0.91],[lip*1.102,0.912],
				[lip*1.101,0.917],[lip*1.036,0.919]]
	elif not stone and v == 3:
		parts.Seal = [[lip*1.04,0.875],[lip*1.041,0.879],[lip*1.025,0.915],[lip,0.917]]
	var label_width := size.x*0.79
	var centre := 0.337 + 0.024 * (v%3-1)
	if kit == "liquor_flask":
		centre = 0.317
		label_width = size.x * 0.69
	if kit == "beer_bottle":
		centre = 0.307
	if kit in ["gin_case_bottle","bitters_bottle"]:
		centre = 0.413
		label_width *= 0.88
	var half := label_width*0.625/size.y
	parts.Paper = _slice(path,centre-half,centre+half)
	return parts


func build(kit: String, index: int, size: Vector3, mats: Dictionary) -> Node3D:
	assert(size.x > 0 and size.y > 0 and size.z > 0)
	var v := posmod(index,FILLS.size())
	var key := [kit,v,size]
	if not _library.has(key):
		var meshes := {}
		var profiles := _profiles(kit,v,size)
		for name: String in profiles:
			meshes[name] = _surface(kit,name,profiles[name],size,v)
		_library[key] = meshes
	var model := Node3D.new()
	model.name = kit
	for name: String in _library[key]:
		var draw := MeshInstance3D.new()
		draw.name = name
		draw.mesh = _library[key][name]
		draw.material_override = mats["glass" if name == "Stopper" else name.to_lower()]
		if name in ["Glass","Stopper"]:
			draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.add_child(draw)
	return model
