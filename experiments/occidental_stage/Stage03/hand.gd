extends RefCounted
# A welded copy of the posed hand. Its wrist boundary is sewn to the sleeve's last row.
var skin
var sk
var verts
var weights
var bones
var per
var binds=[]
var use=[]
var source=[]
var tris=PackedInt32Array()
var boundary=[]
var world=PackedVector3Array()
var distal=[]
var fit
var base
var along
var side
var up
var tip
var throat
var extent
var bounds=[]
var skin_ids=[]
var body_ids=PackedInt32Array()

func faces():
	var out=PackedVector3Array()
	for i in body_ids:out.append(world[i])
	return out

func setup(root,body):
	fit=root.fit
	sk=root.sk
	skin=body.skin
	var arr=body.mesh.surface_get_arrays(0)
	verts=arr[Mesh.ARRAY_VERTEX]
	weights=arr[Mesh.ARRAY_WEIGHTS]
	bones=arr[Mesh.ARRAY_BONES]
	var idx=arr[Mesh.ARRAY_INDEX]
	per=int(bones.size()/verts.size())
	for k in skin.get_bind_count():
		var tag=fit.bind_names[k]
		binds.append(fit.ids[tag] if fit.ids.has(tag) else sk.find_bone(tag))
	var welded={}
	var remap={}
	var palm_at=fit.cuff+fit.lengths.forearm_l
	var used={}
	for i in verts.size():
		var d=fit.stations[i]
		if d<fit.cuff-.028:continue
		var key=Vector3i((verts[i]*10000.).round())
		if not welded.has(key):
			welded[key]=source.size()
			source.append(i)
			for j in per:
				if weights[i*per+j]>0.:used[bones[i*per+j]]=true
		remap[i]=welded[key]
	var edges={}
	var adjacency={}
	for i in range(0,idx.size(),3):
		if not remap.has(idx[i]) or not remap.has(idx[i+1]) or not remap.has(idx[i+2]):continue
		var a=remap[idx[i]]
		var b=remap[idx[i+1]]
		var c=remap[idx[i+2]]
		if a==b or b==c or c==a:continue
		body_ids.append_array([a,b,c])
		if minf(fit.stations[source[a]],minf(fit.stations[source[b]],fit.stations[source[c]]))<palm_at-.028:continue
		for e in [Vector2i(a,b),Vector2i(b,c),Vector2i(c,a)]:
			if edges.has(Vector2i(e.y,e.x)):edges.erase(Vector2i(e.y,e.x))
			else:edges[e]=true
		tris.append_array([a,b,c])
	for e in edges:adjacency[e.x]=e.y
	var loops=[]
	while not adjacency.is_empty():
		var v=adjacency.keys()[0]
		var loop=[]
		while adjacency.has(v):
			loop.append(v)
			var before=v
			v=adjacency[v]
			adjacency.erase(before)
		if loop.size()>=3:loops.append(loop)
	loops.sort_custom(func(a,b):return fit.stations[source[a[0]]]<fit.stations[source[b[0]]])
	if loops.is_empty():return false
	boundary=loops.pop_front()
	for hole in loops:
		for i in range(1,hole.size()-1):
			tris.append_array([hole[0],hole[i+1],hole[i]])
	var active={}
	for i in tris:active[i]=true
	distal=active.keys()
	use=used.keys()
	world.resize(source.size())
	skin_ids.resize(source.size())
	var j=0
	for i in distal:
		skin_ids[i]=j
		j+=1
	throat=fit.lengths.forearm_l-.058
	print("Sewn wrist vertices ",boundary.size()," hand triangles ",tris.size()/3," repaired loops ",loops.size())
	return boundary.size()>=8

func pose(elbow,wrist,axis):
	base=elbow+axis*.024
	along=axis
	tip=wrist+axis*fit.hand_length
	extent=throat+fit.hand_length+.04
	var mats=[]
	mats.resize(binds.size())
	for k in use:mats[k]=sk.get_bone_global_pose(binds[k])*skin.get_bind_pose(k)
	for i in source.size():
		var v=source[i]
		var p=Vector3.ZERO
		for j in per:
			var b=v*per+j
			if weights[b]>0.:p+=(mats[bones[b]]*verts[v])*weights[b]
		world[i]=p
	# Stable axes in the local cross-section. Angle zero faces the audience.
	side=(Vector3.FORWARD-along*along.dot(Vector3.FORWARD)).normalized()
	up=side.cross(along)
	var slices=23
	var bins=[]
	for k in slices:bins.append([])
	var end=0.
	for i in world.size():
		var v=world[i]-base
		var t=v.dot(axis)
		if t<-.025:continue
		end=maxf(end,t)
		var k=clampi(roundi(t/extent*(slices-1)),0,slices-1)
		var r=Vector2(v.dot(side),v.dot(up))
		for j in range(maxi(0,k-1),mini(k+2,slices)):bins[j].append(r)
	extent=maxf(extent,end+.005)
	bounds.clear()
	for k in slices:
		var lo=Vector2(-.012,-.012)
		var hi=Vector2(.012,.012)
		for p in bins[k]:
			lo=lo.min(p)
			hi=hi.max(p)
		var center=(lo+hi)*.5
		var size=(hi-lo)*.5
		var scale=1.
		for p in bins[k]:scale=maxf(scale,((p-center)/size).length())
		var r=size*scale+Vector2.ONE*.004
		bounds.append(Vector4(center.x,center.y,r.x,r.y))
	return end

func section(d):
	var t=clampf(d/extent,0.,1.)*(bounds.size()-1)
	var k=mini(int(t),bounds.size()-2)
	return bounds[k].lerp(bounds[k+1],t-k)
