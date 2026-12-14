extends RefCounted
## Static reference adapter for the generated, prevalidated, tightly packed GLB only.
var data: Dictionary
var base:=PackedVector3Array()
var delta:=PackedVector3Array()
var posed:=PackedVector3Array()
var ids:=PackedInt32Array()
var indices:=PackedInt32Array()
var factors:=PackedVector4Array()
var origin:=Vector3.ZERO
var source: Dictionary
var raw: PackedByteArray
var start: int
var probes:=PackedInt32Array()

func offset(i: int) -> int:
	var a: Dictionary=source.accessors[i]
	return start+int(source.bufferViews[a.bufferView].get("byteOffset",0))+int(a.get("byteOffset",0))

func vectors(i: int) -> PackedVector3Array:
	var j:=offset(i)
	return raw.slice(j,j+12*int(source.accessors[i].count)).to_vector3_array()

func load_fixture(grip, stem: String="res://private/wool_test") -> bool:
	data=JSON.parse_string(FileAccess.get_file_as_string(stem+".grip.json"))
	if data.get("version")!="1.0.0" or data.get("rig_id")!="fixture_static":
		return false
	if FileAccess.get_sha256(stem+".glb")!=data.glb.sha256 or FileAccess.get_sha256(stem+".grip.bin")!=data.masks.sha256:
		return false
	raw=FileAccess.get_file_as_bytes(stem+".glb")
	var size:=raw.decode_u32(12)
	source=JSON.parse_string(raw.slice(20,20+size).get_string_from_utf8())
	start=28+size
	var r: Dictionary=data.regions[0]
	var a: Dictionary=r.anchor
	var mesh: Dictionary=source.meshes[source.nodes[a.node].mesh]
	var s: Dictionary=mesh.primitives[a.primitive]
	base=vectors(s.attributes.POSITION)
	posed=base.duplicate()
	delta=vectors(s.targets[mesh.extras.targetNames.find(r.shapes.gather)].POSITION)
	var j:=offset(s.indices)
	for i in int(source.accessors[s.indices].count):
		indices.append(raw.decode_u16(j+2*i))
	for i in 3:
		if indices[3*int(a.triangle)+i]!=a.corners[i]:
			return false
	var masks:=FileAccess.get_file_as_bytes(stem+".grip.bin")
	for k in range(0,masks.size(),12):
		var id:=masks.decode_u32(k)
		var core:=masks[k+4]/255.0
		var free:=masks[k+5]/255.0*(1-masks[k+8]/255.0)*(1-masks[k+9]/255.0)
		ids.append(id)
		factors.append(Vector4(maxf(core,free),masks[k+7]/255.0*(1-core),masks[k+6]/255.0,masks[k+11]/255.0))
	for i in a.corners:
		probes.append(ids.find(int(i)))
	for finger in 5:
		var ix: int=(62+(3 if finger==4 else 8-5*finger))*111+37+(3 if finger==4 else -3)
		for diff in [0,1,-1,111,-111]:
			probes.append(ids.find(ix+diff))
	if probes.has(-1):
		return false
	raw.clear()
	if not grip.bind(r,data.materials["0"],base):
		return false
	origin=grip.frame.origin
	return true

func deform(g, probes_only: bool=false) -> void:
	var pull: Vector3=g.pull
	var amount: float=g.amount
	var tension: float=pull.length()/float(g.region.max_pull_m)
	var amp: float=g.material.wrinkle_m*tension
	var lag: float=g.velocity.x*0.007
	for index in (probes.size() if probes_only else ids.size()):
		var j:=probes[index] if probes_only else index
		var i:=ids[j]
		var f:=factors[j]
		var p:=base[i]-origin
		var k:=amount
		if g.phase=="recover":
			k=g.start_amount*.22*(1.0-smoothstep(0.0,float(g.material.recovery_s)*(1.0+f.w),float(g.age)))
		var fold: float=f.y*(amp*sin(p.y*260+p.x*90+pull.x*65)+lag*sin(p.x*104-p.y*83))
		posed[i]=base[i]+delta[i]*k+pull*f.x+Vector3(0,0,fold)
	if not g.sample_frame(posed):
		g.cancel("degenerate")
