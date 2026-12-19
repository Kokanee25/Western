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
const DIGITS=["thumb","little","ring","index","middle"]
var digit_ids=PackedInt32Array()
var tips=PackedFloat32Array()
var tracks=PackedVector3Array()
var spine=PackedVector3Array()

# Follow the central finger inside the glove. The polar seam remains
# inside that finger, away from the webs, as the stalls turn inward.
func fit_spine(wrist):
	spine.clear()
	spine.append(wrist)
	for j in 3:spine.append(sk.get_bone_global_pose(fit.ids["finger_middle_l_"+str(j)]).origin)
	var end=Vector3.ZERO
	var count=0
	for i in distal:
		if digit_ids[i]==4 and (world[i]-base).dot(along)>tips[4]-.009:
			end+=world[i]
			count+=1
	if count:spine.append(end/count)

func centre(p):
	for j in range(1,spine.size()):
		var a=spine[j-1]
		var run=spine[j]-a
		var t=(p-a).dot(along)/maxf(.001,run.dot(along))
		if t<=1.:return a+run*maxf(0.,t)
	return spine[-1]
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
	digit_ids.resize(source.size())
	digit_ids.fill(-1)
	tips.resize(DIGITS.size())
	tracks.resize(DIGITS.size())
	for i in distal:
		var best=0.
		for n in per:
			var slot=source[i]*per+n
			if weights[slot]<=best:continue
			best=weights[slot]
			var name=fit.bind_names[bones[slot]]
			digit_ids[i]=DIGITS.find(name.get_slice("_",1)) if name.begins_with("finger_") else -1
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
	var slices=37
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
	fit_contours(bins)
	tips.fill(0.)
	for i in distal:
		var digit=digit_ids[i]
		if digit>=0:tips[digit]=maxf(tips[digit],(world[i]-base).dot(axis))
	for k in DIGITS.size():
		var tag="finger_"+DIGITS[k]+"_l_"
		var p=sk.get_bone_global_pose(fit.ids[tag+"0"]).origin
		var q=sk.get_bone_global_pose(fit.ids[tag+"2"]).origin
		var path=q-p
		tracks[k]=path.slide(axis)/maxf(.02,path.dot(axis))
	fit_spine(wrist)
	return end

# Radius of the convex hand contour along radial samples. Project the
# posed vertices into adjacent slices. A thumb on one side only adds
# cloth where the thumb actually is. The forearm still uses the ellipse.
const DIRECTIONS=32
var contour=PackedFloat32Array()
var rays=[]
var broad=Vector3.RIGHT

func fit_contours(bins):
	if rays.is_empty():
		for j in DIRECTIONS:rays.append(Vector2.from_angle(TAU*j/DIRECTIONS))
	contour.resize(bins.size()*DIRECTIONS)
	var index=sk.get_bone_global_pose(fit.ids.finger_index_l_0).origin
	var little=sk.get_bone_global_pose(fit.ids.finger_little_l_0).origin
	broad=(index-little).slide(along).normalized()
	for i in bins.size():
		if i*extent/(bins.size()-1)<throat-.036:continue
		var bound=bounds[i]
		var c=Vector2(bound.x,bound.y)
		var polygon=PackedVector2Array(bins[i])
		# Small core keeps the sampling origin inside the hull at the tips.
		for j in range(0,DIRECTIONS,4):
			polygon.append(c+rays[j]*.005)
		var hull=Geometry2D.convex_hull(polygon)
		for j in DIRECTIONS:contour[i*DIRECTIONS+j]=.125
		for k in hull.size()-1:
			var a=hull[k]-c
			var n=(hull[k+1]-hull[k]).orthogonal().normalized()
			if n.dot(a)<0.:n=-n
			var support=n.dot(a)+.0031
			for j in DIRECTIONS:
				var alignment=n.dot(rays[j])
				if alignment<.04:continue
				var slot=i*DIRECTIONS+j
				contour[slot]=minf(contour[slot],support/alignment)

func radius_at(d,j):
	var t=clampf(d/extent,0.,1.)*(bounds.size()-1)
	var k=mini(int(t),bounds.size()-2)
	return lerpf(contour[k*DIRECTIONS+j],contour[(k+1)*DIRECTIONS+j],t-k)

func at_angle(d,direction):
	var t=fposmod(direction.angle()/TAU,1.)*DIRECTIONS
	var k=int(t)%DIRECTIONS
	return lerpf(radius_at(d,k),radius_at(d,(k+1)%DIRECTIONS),t-floor(t))

func section(d):
	var t=clampf(d/extent,0.,1.)*(bounds.size()-1)
	var k=mini(int(t),bounds.size()-2)
	return bounds[k].lerp(bounds[k+1],t-k)
