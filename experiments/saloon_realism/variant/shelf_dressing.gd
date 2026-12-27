extends RefCounted
## One placement per physical bottle, in the back bar's frame. Each row is a
## shelf, ordered from the far end of the room towards the stock camera.
## A slot is [offset along shelf in mm, depth from wall in mm, label yaw].
## The lower rows leave the brackets above them free. Pairs at the front
## suggest bottles recently returned to the shelf, with reserve stock behind.
const LOWER := [
	[[-296,317,80],[-201,252,51],[-86,302,111],[208,273,76]],
	[[-291,252,124],[-196,326,93],[-86,297,42],[61,254,-11],[151,331,103],[278,320,88]],
	[[-239,255,35],[55,314,87],[164,266,143],[272,326,98]],
	[[-301,329,67],[-190,303,85],[-90,249,33],[25,263,127],[186,339,73],[282,271,106]],
	[[-282,249,96],[-196,331,56],[-75,301,113],[28,253,-41],[122,334,77],[287,268,105]],
	[[-301,293,122],[-186,256,55],[138,320,82],[252,268,113]],
	[[-294,307,124],[-182,293,78],[-54,259,76],[128,334,78],[240,299,68]],
	[[-272,314,105],[-165,268,17],[-56,315,59],[38,246,118],[288,327,71]]
]
const UPPER := [
	[[-340,334,142],[-214,265,56],[-88,317,110],[113,298,83],[209,253,180],[312,330,73]],
	[[-262,266,73],[-130,318,106],[41,256,93],[318,307,45]],
	[[-342,317,99],[-238,258,145],[-72,296,80],[178,334,58],[278,263,85]],
	[[-282,261,113],[-169,332,65],[101,282,100],[231,331,91],[333,266,31]],
	[[-332,274,98],[-229,321,66],[9,315,83],[147,249,126]],
	[[-318,326,73],[-216,260,155],[-99,328,84],[40,273,105],[224,333,66],[329,252,116]],
	[[-299,265,19],[-199,332,71],[237,278,98]],
	[[-341,256,64],[-237,320,80],[-122,262,112],[-15,336,215],[100,280,74],[233,318,98],[335,259,38]]
]

var _stock: Array[Node3D] = []
var _before: Array[Transform3D] = []
var _after: Array[Transform3D] = []
var _radii := {}
var _counts: Array[int] = []
var _tightest := INF
var _margin := INF


func _footprint(bottle: Node3D) -> float:
	# Circumscribe the entire mesh including wax, label and stopper, so a
	# turn cannot bring a square bottle corner into contact with a neighbour.
	var radius := 0.0
	for part: MeshInstance3D in bottle.get_children():
		if not _radii.has(part.mesh):
			assert(part.transform == Transform3D.IDENTITY)
			var r := 0.0
			for p: Vector3 in part.mesh.get_faces():
				r = maxf(r,p.x*p.x+p.z*p.z)
			_radii[part.mesh] = sqrt(r)
		radius = maxf(radius,_radii[part.mesh])
	assert(radius > 0.03 and radius < 0.064)
	return radius


func _place(indices: Array[int], rows: Array, lower: bool) -> void:
	indices.sort_custom(func(a: int,b: int) -> bool: return _before[a].origin.z < _before[b].origin.z)
	var cursor := 0
	for bay in rows.size():
		# Cabinet centres are 2.5 m apart with bays at +/-585 mm.
		var centre := 3.15 + floori(bay/2.0)*2.5 + (-0.585 if bay%2 == 0 else 0.585)
		var occupied: Array[Vector3] = []
		_counts.append(rows[bay].size())
		for slot: Array in rows[bay]:
			var i := indices[cursor]
			cursor += 1
			var radius := _footprint(_stock[i])
			var offset := float(slot[0])*0.001
			var x := float(slot[1])*0.001
			var p := Vector3(x,_before[i].origin.y,centre+offset)
			_after[i] = Transform3D(Basis(Vector3.UP,deg_to_rad(slot[2])),p)
			# Mirror at 181 mm, inside rail post at 401 mm. The nearest
			# bracket starts 369 mm from centre, arch opening at 435 mm.
			var width := 0.369 if lower else 0.435
			var edge := minf(minf(x-0.181,0.401-x),width-absf(offset))-radius
			_margin = minf(_margin,edge)
			for other in occupied:
				var spacing := Vector2(x-other.x,offset-other.z).length()-radius-other.y
				_tightest = minf(_tightest,spacing)
			occupied.append(Vector3(x,radius,offset))
	assert(cursor == indices.size())


func prepare(bottles_new: Node3D) -> void:
	assert(_stock.is_empty() and bottles_new.get_child_count() == 83)
	var low: Array[int] = []
	var high: Array[int] = []
	for bottle: Node3D in bottles_new.get_children():
		var i := _stock.size()
		_stock.append(bottle)
		_before.append(bottle.transform)
		_after.append(bottle.transform)
		if is_equal_approx(bottle.position.y,1.465):
			low.append(i)
		elif is_equal_approx(bottle.position.y,1.965):
			high.append(i)
	assert(low.size() == 40 and high.size() == 40)
	_place(low,LOWER,true)
	_place(high,UPPER,false)
	_radii.clear()
	assert(_margin > 0.005 and _tightest > 0.005)
	apply(false)


func apply(enabled: bool) -> void:
	assert(_stock.size() == 83)
	var moved := 0
	for i in _stock.size():
		var target := _after[i] if enabled else _before[i]
		_stock[i].transform = target
		assert(_stock[i].transform.is_equal_approx(target))
		assert(_stock[i].position.y == _before[i].origin.y)
		if not _stock[i].position.is_equal_approx(_before[i].origin):
			moved += 1
	assert(moved == (80 if enabled else 0))


func report() -> Dictionary:
	return {"shelf_counts":_counts.duplicate(), "shelved":80, "fixed":3,
		"minimum_bottle_gap_mm":snappedf(_tightest*1000.0,0.01),
		"minimum_cabinet_gap_mm":snappedf(_margin*1000.0,0.01)}
