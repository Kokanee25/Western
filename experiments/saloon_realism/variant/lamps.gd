extends RefCounted
## A removable, paused visual study. All dimensions below are millimetres.
## Original meshes, shard groups, light drivers and collision remain in place.
const METAL := preload("res://experiments/saloon_realism/variant/turned_metal.gdshader")
const PRESSED := preload("res://experiments/saloon_realism/variant/pressed_metal.gdshader")
const FLAME := preload("res://experiments/saloon_realism/variant/wick.gdshader")
const GLASS := preload("res://experiments/saloon_realism/variant/lamp_glass.gdshader")
const CONTACT := preload("res://experiments/saloon_realism/variant/lamp_contact.gdshader")
const TYPES := [&"oil_lamp", &"hanging_lamp", &"hanging_lamp_shaded", &"reflector_lamp"]
var _meshes := {}
var _materials := {}
var _hidden := []
var _pressed := []
var _roots := []
var counts := {}
var faults: Array[String] = []


func _alloy(kind := "gold") -> ShaderMaterial:
	if _materials.has(kind):
		return _materials[kind]
	var mat := ShaderMaterial.new()
	mat.shader = METAL
	var spec: Array = {
		"gold": ["d8ac63",0.23,0.85], "bead": ["e5be79",0.18,0.92],
		"bronze": ["79502c",0.35,0.78], "gallery": ["c99250",0.32,0.82],
		"wheel": ["deaf64",0.27,0.88], "wick": ["231c17",0.65,0.12],
		"silver": ["73726e",0.42,0.84]
	}[kind]
	mat.set_shader_parameter("alloy",Color(spec[0]))
	mat.set_shader_parameter("finish",spec[1])
	mat.set_shader_parameter("metal",spec[2])
	mat.set_shader_parameter("knurl",kind=="wheel")
	mat.set_shader_parameter("pierced",kind=="gallery")
	mat.set_shader_parameter("font",kind=="gold")
	_materials[kind] = mat
	return mat


func _make_mesh(key: String, path: Array, n: int) -> ArrayMesh:
	# A wall lamp and a hanging lamp both name their trim Rim, but their
	# oil reservoirs have different heights. Cache by profile as well.
	var mesh_id := [key,path,n]
	if _meshes.has(mesh_id):
		return _meshes[mesh_id]
	var points := PackedVector2Array()
	for row: Array in path:
		points.append(Vector2(row[0],row[1]))
	var pos := PackedVector3Array()
	var norms := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in points.size():
		var p := points[j]
		var prev := (p-points[maxi(j-1,0)]).normalized()
		var next := (points[mini(j+1,points.size()-1)]-p).normalized()
		var tangent := (prev+next).normalized()
		for s in n+1:
			var a := TAU*float(s)/n
			var r := Vector3(cos(a),0,sin(a))
			var v := r*p.x+Vector3.UP*p.y
			if key=="Flame":
				v.z *= 0.67
				v.x += 3.8*pow(p.y/52.0,2.4)-1.1*sin(p.y*0.103)
			pos.append(v*0.001)
			norms.append((r*tangent.y-Vector3.UP*tangent.x).normalized())
			uv.append(Vector2(float(s)/n,p.y))
			if j>0 and s>0:
				var b := pos.size()-1
				idx.append_array(PackedInt32Array([b-n-2,b-n-1,b, b-n-2,b,b-1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pos
	arrays[Mesh.ARRAY_NORMAL]=norms
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	_meshes[mesh_id]=mesh
	return mesh


func _part(parent: Node3D, key: String, path: Array, mat: Material, n:=80) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name=key
	node.mesh=_make_mesh(key,path,n)
	node.material_override=mat
	# Preserve the original lamp's exclusion from its own point light shadows.
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func _base(root: Node3D) -> void:
	if not _materials.has("Contact"):
		var shade := ShaderMaterial.new()
		shade.shader=CONTACT
		_materials["Contact"]=shade
	_part(root,"Contact",[[95,0.32],[0,0.32]],_materials["Contact"],48)
	# A weighted foot with two rolled edges, a narrow pedestal and a rounded oil font.
	_part(root,"Foot",[[0,0],[64,0],[67,0.2],[69,1],[70,2.5],[70,4],[69.4,5.5],[68,6.2],
		[66,6.6],[66,8],[65.6,9],[64,10],[58,11],[56,12],[54,14],[51,16],[46,18],
		[39,20],[34,22],[31,24],[29,26],[28,28],[28,29],[29,30],[29.5,31],[29,32],
		[26,33],[23,34],[22,36],[22,41],[23,43],[26,45],[27,46],[27,48],[25,49],
		[23,50],[23,51],[28,53],[33,55],[43,58],[51,62],[56,66],[60,71],[62,76],
		[63,81],[63,85],[62.8,87],[61.9,88],[61.8,91],[62.5,92],[61,98],
		[58,103],[54,107],[49,110],[42,113],[35,115],[27,116.5],[24,117.5],
		[23,119],[23,121],[22,122],[0,122]],_alloy(),112)
	_part(root,"Beading",[[62.2,87.6],[63.1,87.8],[63.6,88.5],[63.6,90],[63,90.8],[62,91.1]],_alloy("bead"),112)
	_part(root,"Reed",[[65.3,6.9],[66.7,7.2],[67,8],[66.8,8.9],[65.2,9.3]],_alloy("bead"),112)
	_part(root,"Ferrule",[[22,117],[25,118],[25,120],[24,121],[21,122],[21,126],
		[24,127],[25,128],[25,130],[24,131],[19,132],[19,136],[30,138],[31,139],
		[32,140],[32,142],[31,143],[29,143],[29,142],[0,140]],_alloy("bronze"))
	_part(root,"Gallery",[[30,141],[31,142],[31,152],[30,153]],_alloy("gallery"),96)
	_part(root,"GalleryLip",[[29,151.8],[31,152],[32.5,153],[32.5,154],[31,155.2],[29,155.6],[28,155],[27,154]],_alloy("bead"))
	_part(root,"Burner",[[0,141],[17,141],[19,145],[20,150],[20,153],[19,157],[16,160],[13,162],
		[11,163],[10,165],[10,167],[9,168],[0,168]],_alloy("bronze"))
	_part(root,"WickTube",[[6,166],[8,167],[8,171],[7.8,172],[7,173],[0,173]],_alloy("bead"),48).scale.z=0.49
	# Curved retaining clips, shaped to follow the base of the glass.
	for i in 4:
		var clip := _part(root,"Clip",[[1.6,0],[1.65,1],[1.5,23],[1,25],[0,26]],_alloy("gold"),12)
		var turn := Basis(Vector3.UP,i*PI*0.5+0.4)
		clip.position=turn*Vector3(0,0.152,0.029)
		clip.basis=turn*Basis(Vector3.RIGHT,0.17)*Basis.from_scale(Vector3(1.85,1,0.52))
	var cap := _part(root,"Filler",[[10,0],[10,3],[9,4],[8,5],[9,6],[10.5,6.5],[10.5,11],[10,11.5],[7,12],[0,12]],_alloy("wheel"),64)
	cap.position=Vector3(-0.032,0.1075,0.024)
	cap.rotation.z=0.32
	var shaft := _part(root,"Spindle",[[1.5,0],[1.7,39],[1.5,41],[0,42]],_alloy("bronze"),16)
	shaft.position=Vector3(0,0.132,0)
	shaft.basis=Basis(Vector3.UP,0.93)*Basis(Vector3.RIGHT,PI/2)
	var wheel := _part(root,"Adjuster",[[0,0],[9.6,0],[10,0.4],[10,3.4],[9.4,4],[7.5,4],
		[7.2,3.5],[6.8,3.1],[3.5,3.1],[3,4],[2,4.9],[0,4.9]],_alloy("wheel"),64)
	wheel.basis=shaft.basis
	wheel.position=shaft.position+shaft.basis.y*0.041


func _glass(root: Node3D, low: float, top: float, wick: float, lit: bool) -> void:
	var key := "Chimney%d" % int(top)
	var glass_key := key+str(lit)
	if not _materials.has(glass_key):
		var m := ShaderMaterial.new()
		m.shader=GLASS
		m.set_shader_parameter("glow",1.0 if lit else 0.0)
		m.set_shader_parameter("burner",wick*0.001)
		m.set_shader_parameter("lip",top*0.001)
		m.render_priority=2
		_materials[glass_key]=m
	var path := []
	for q: Array in [[27.5,0],[28,2],[28.2,12],[29,17],[31,22],[35,28],[39,34],[42,40],[44,46],
			[45.2,53],[45.5,60],[45,68],[43.5,77],[41,85],[37.5,93],[34,100],[30.5,107],
			[27.6,114],[25.3,121],[23.5,130],[22.5,139],[22,152],[22,176],[22.5,193],
			[23.3,205],[24.4,214],[25,219],[25.4,222],[25.9,223],[25.8,224.1],[25,224.8],
			[24,225],[23.2,224.4],[23.1,223.3],[23.5,222.6],[23,220]]:
		path.append([q[0],low+float(q[1])*(top-low)/225.0])
	_part(root,key,path,_materials[glass_key],96)
	var tip := _part(root,"Char",[[4.9,-8],[5.4,-1],[5,1.2],[4,1.8],[0,1.8]],_alloy("wick"),24)
	tip.position.y=wick*0.001
	tip.scale.z=0.43
	if lit:
		if not _materials.has("Flame"):
			var fire := ShaderMaterial.new()
			fire.shader=FLAME
			fire.render_priority=1
			_materials["Flame"]=fire
		var tongue := _part(root,"Flame",[[4,0],[6,2],[7,5],[8.1,10],[8.3,15],[7.6,21],[6,27],
			[4.2,33],[2.7,39],[1.1,47],[0,52]],_materials["Flame"],32)
		tongue.position.y=tip.position.y


func _fixture(model: Node3D, root: Node3D, kind: StringName) -> void:
	var wall := kind==&"reflector_lamp"
	for label in ["Font","Burner","Chain","Bracket","Bell","Frame","Shade"]:
		var part := model.get_node_or_null(label) as MeshInstance3D
		if not part or not part.visible:
			continue
		var atlas := part.material_override as StandardMaterial3D
		if not atlas or not atlas.albedo_texture or not atlas.roughness_texture:
			continue
		var worn := ShaderMaterial.new()
		worn.shader=PRESSED
		worn.set_shader_parameter("pigment",atlas.albedo_texture)
		worn.set_shader_parameter("orm",atlas.roughness_texture)
		worn.set_shader_parameter("wall",wall)
		worn.set_shader_parameter("enamel",label=="Shade")
		worn.set_shader_parameter("frame",label in ["Frame","Chain","Bracket"])
		worn.set_shader_parameter("reservoir",label=="Font")
		# The room's underlying material pass checks the identity of every
		# override. Share the mesh and hide its original draw for the study.
		var face := MeshInstance3D.new()
		face.name="Worn"+label
		face.mesh=part.mesh
		face.transform=part.transform
		face.layers=part.layers
		face.cast_shadow=part.cast_shadow
		face.material_override=worn
		face.visible=false
		root.add_child(face)
		_pressed.append([part,face])
	# The original burner has an open top. Seat the wick inside that opening.
	var bridge := _part(root,"WickSeat",[[26,-18],[27,-16],[26,-13],[22,-11],[14,-10],
		[11,-9],[10,-7],[9,-4],[8,-3],[0,-3]],_alloy("bronze"),48)
	bridge.position.y=0.215 if wall else 0.284
	var band := _part(root,"Band",[[31,143],[32,144],[32,150],[31,151]],_alloy("gallery"),72)
	band.position.y=0.053 if wall else 0.124
	if wall:
		_part(root,"Rim",[[57,87],[58.4,88],[59,90],[58.5,92],[57,93]],_alloy("bead"))
	else:
		_part(root,"Rim",[[72,211],[75,212],[76,214],[75,216],[72,217]],_alloy("bead"))
		_part(root,"LowerRim",[[59,154],[61,155],[62,157],[61,159]],_alloy("bronze"))
	# Keep the actual reflector and enamel shade meshes. Give the inner
	# surfaces their own materials without modifying the shared atlases.
	for label in ["Reflector","ShadeInner"]:
		var src := model.get_node_or_null(label) as MeshInstance3D
		if not src or not src.visible:
			continue
		var face := MeshInstance3D.new()
		face.mesh=src.mesh
		face.transform=src.transform
		face.cast_shadow=src.cast_shadow
		face.layers=src.layers
		if label=="Reflector":
			face.material_override=_alloy("silver")
		elif src.material_override is StandardMaterial3D:
			var enamel := src.material_override.duplicate() as StandardMaterial3D
			enamel.albedo_color*=Color(0.51,0.53,0.56)
			face.material_override=enamel
		else:
			continue
		_hidden.append([src,true])
		src.visible=false
		root.add_child(face)


func install(model: Node3D, kind: StringName, lit: bool, tongue: MeshInstance3D=null) -> Node3D:
	var shell := model.get_node_or_null("Chimney") as MeshInstance3D
	if not kind in TYPES or not shell or not shell.is_visible_in_tree():
		faults.append("Missing visible chimney for "+String(kind))
		return null
	for node: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if node==shell or kind==&"oil_lamp" and node.visible:
			_hidden.append([node,node.visible])
			node.visible=false
	if tongue and tongue.visible:
		_hidden.append([tongue,true])
		tongue.visible=false
	var root := Node3D.new()
	root.name="LampStudy05"
	model.add_child(root)
	_roots.append(root)
	if kind!=&"oil_lamp":
		_fixture(model,root,kind)
	match kind:
		&"oil_lamp":
			_base(root)
			_glass(root,154,380,176,lit)
		&"reflector_lamp":
			_glass(root,198,430,215,lit)
		_:
			_glass(root,268,500,284,lit)
	counts[kind]=int(counts.get(kind,0))+1
	return root


## Call after installing the study fixtures. These materials belong only to
## this instance, never to the imported models or the game's lighting rig.
func set_handled(enabled: bool) -> void:
	for entry: Array in _pressed:
		entry[0].visible=not enabled
		entry[1].visible=enabled
	for key: String in _materials:
		var finish := _materials[key] as ShaderMaterial
		if finish.shader==GLASS or (finish.shader==METAL and key not in ["silver","wick"]):
			finish.set_shader_parameter("handled",enabled)


func restore() -> void:
	set_handled(false)
	_pressed.clear()
	for root: Node3D in _roots:
		root.free()
	_roots.clear()
	for entry: Array in _hidden:
		entry[0].visible=entry[1]
	_hidden.clear()
	counts.clear()
