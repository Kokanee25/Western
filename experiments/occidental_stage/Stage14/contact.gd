extends RefCounted
# Top surface in table coordinates. Sample the posed, dressed character
# once. Rasterize full triangles so the nose and the boot toes survive.
const N=241
const M=101
const DX=.009
var height=PackedFloat32Array()
var raw=PackedFloat32Array()
var samples=0
var peak=0.
var face_peak=0.

func table_y(x:float,z:float)->float:
	if absf(z)>.384 or absf(x)>.989:return .06
	if absf(z)>.351 or x<-.885 or x>.956:return .746
	var cushion=1.-pow((x-.747)/.226,2.)-pow(z/.206,2.)
	var pad=.816+clampf((x-.414)*.253,0.,.134)
	if cushion>0.:pad=maxf(pad,.936+.069*sqrt(cushion)+.15*(x-.747))
	return pad

func paint(pts:PackedVector3Array,faces:PackedInt32Array):
	for n in range(0,faces.size(),3):
		var a=pts[faces[n]]
		var b=pts[faces[n+1]]
		var c=pts[faces[n+2]]
		var u=b-a
		var v=c-a
		var det=u.x*v.z-u.z*v.x
		if absf(det)<.00000001:continue
		var x0=maxi(0,ceili(minf(a.x,minf(b.x,c.x))/DX)+120)
		var x1=mini(N-1,floori(maxf(a.x,maxf(b.x,c.x))/DX)+120)
		var z0=maxi(0,ceili(minf(a.z,minf(b.z,c.z))/DX)+50)
		var z1=mini(M-1,floori(maxf(a.z,maxf(b.z,c.z))/DX)+50)
		for j in range(z0,z1+1):
			var z=(j-50)*DX-a.z
			for i in range(x0,x1+1):
				var x=(i-120)*DX-a.x
				var bu=(x*v.z-z*v.x)/det
				var bv=(z*u.x-x*u.z)/det
				if bu>=-.00001 and bv>=-.00001 and bu+bv<=1.00001:
					var y=a.y+bu*u.y+bv*v.y
					var k=j*N+i
					raw[k]=maxf(raw[k],y)
					peak=maxf(y,peak)
					if i>185:face_peak=maxf(face_peak,y)
					samples+=1

func prepare(patient):
	raw.resize(N*M)
	for j in M:
		for i in N:raw[j*N+i]=table_y((i-120)*DX,(j-50)*DX)
	for m in patient.parts:
		var data=m.mesh.surface_get_arrays(0)
		var points=data[Mesh.ARRAY_VERTEX]
		var bones=data[Mesh.ARRAY_BONES]
		var weights=data[Mesh.ARRAY_WEIGHTS]
		var stride=int(bones.size()/points.size())
		var skin=m.skin
		var transform=[]
		for k in skin.get_bind_count():
			var id=patient.sk.find_bone(skin.get_bind_name(k))
			if id<0:id=skin.get_bind_bone(k)
			transform.append(patient.sk.global_transform*patient.sk.get_bone_global_pose(id)*skin.get_bind_pose(k))
		var posed=PackedVector3Array()
		posed.resize(points.size())
		for k in points.size():
			var p=Vector3.ZERO
			for j in stride:
				var slot=k*stride+j
				if weights[slot]>0.:p+=(transform[bones[slot]]*points[k])*weights[slot]
			posed[k]=p
		paint(posed,data[Mesh.ARRAY_INDEX])
	height=raw.duplicate()
	# Wider support at steep contours bridges each particle footprint.
	for j in range(2,M-2):
		for i in range(2,N-2):
			var k=j*N+i
			var y=raw[k]
			for dz in range(-2,3):
				for dx in range(-2,3):
					y=maxf(y,raw[k+dz*N+dx]-.002*(dx*dx+dz*dz))
			height[k]=y+.013
	# Limit how steeply fabric can fall beside a high point on the body.
	for j in M:
		for i in range(1,N):
			var k=j*N+i
			height[k]=maxf(height[k],height[k-1]-.011)
		for i in range(N-2,-1,-1):
			var k=j*N+i
			height[k]=maxf(height[k],height[k+1]-.011)
	for i in N:
		for j in range(1,M):
			var k=j*N+i
			height[k]=maxf(height[k],height[k-N]-.011)
		for j in range(M-2,-1,-1):
			var k=j*N+i
			height[k]=maxf(height[k],height[k+N]-.011)
	print("CONTACT triangles sampled ",samples," top ",peak," face ",face_peak)

func surface(x:float,z:float)->float:
	var i=x/DX+120.
	var j=z/DX+50.
	if i<1. or i>=N-2 or j<1. or j>=M-2:return .06
	var k=int(j)*N+int(i)
	var u=i-int(i)
	return lerpf(lerpf(height[k],height[k+1],u),lerpf(height[k+N],height[k+N+1],u),j-int(j))

func clearance(pts:PackedVector3Array,faces:PackedInt32Array):
	var top=PackedFloat32Array()
	top.resize(N*M)
	# Use the same rasterizer on the final sheet, independently of the
	# padding applied to the height field during simulation.
	var original=raw
	raw=top
	paint(pts,faces)
	var sheet_map=raw
	raw=original
	var report={"covered":0,"tested":0,"worst_mm":1000.,"face_mm":1000.}
	for j in range(12,89):
		for i in range(9,227):
			var k=j*N+i
			if raw[k]<.839 or raw[k]<=table_y((i-120)*DX,(j-50)*DX)+.006:continue
			var gap=(sheet_map[k]-raw[k])*1000.
			report.tested+=1
			if gap>=0.:report.covered+=1
			report.worst_mm=minf(report.worst_mm,gap)
			if i>185:report.face_mm=minf(report.face_mm,gap)
	return report
