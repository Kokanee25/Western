extends MeshInstance3D
## Rolled garment with a folded cross-section. The hand controls the cuff.
## The opposite end follows the wearer until clear, then swings under gravity.
const N=22
const SIDES=12
var pos=PackedVector3Array()
var prev=PackedVector3Array()
var length_m:float
var stocking:bool
var deployed=0.
var free=false
var detached=false
var sleeping=false
var still=0.
var peak_step=0.
var release_step=0.
var frames=0
var width=.034

var floor_y=.012
var obstacles=[]
var elapsed=0.
var rest=0.
var error_max=0.
var idx=PackedInt32Array()
var uv=PackedVector2Array()
var tips=[]

func setup(leg:bool,mat):
	stocking=leg
	length_m=.78 if leg else .52
	width=.045 if leg else .034
	material_override=mat
	if not leg:
		for i in 5:
			var f=MeshInstance3D.new()
			var m=SphereMesh.new()
			m.radial_segments=10
			m.rings=6
			f.mesh=m
			f.material_override=mat
			add_child(f)
			tips.append(f)
	for i in N+1:
		for j in SIDES:
			uv.append(Vector2(float(j)/SIDES,i*1./N))
			if i==N:continue
			var a=i*SIDES+j
			var b=i*SIDES+(j+1)%SIDES
			idx.append_array([a,a+SIDES,b,b,a+SIDES,b+SIDES])
	reset()

func reset():
	pos.clear()
	prev.clear()
	visible=false
	sleeping=false
	detached=false
	free=false
	still=0.
	elapsed=0.
	rest=0.
	error_max=0.
	peak_step=0.
	frames=0
	deployed=0.

func simulate(dt:float,grip:Vector3,edge:Vector3,amount:float,off:bool,toss:bool,velocity:Vector3):
	if sleeping or amount<=0.:return
	elapsed+=dt
	if pos.is_empty():
		for i in N+1:
			pos.append(grip.lerp(edge,i*1./N))
		prev=pos.duplicate()
	visible=true
	var old=pos.duplicate()
	if off and not detached:
		detached=true
		# Leave the end where the last fold was, with the velocity from the last tick.
		release_step=0.
	if toss and not free:
		free=true
		for i in N+1:
			var v=(pos[i]-prev[i])/dt
			prev[i]=pos[i]-v.lerp(velocity,lerpf(.94,.31,float(i)/N))*dt
	deployed=maxf(deployed,amount)
	var extent=length_m*deployed
	if not detached:extent=maxf(extent,grip.distance_to(edge)*1.025)
	var seg=extent/N
	var speed=0.
	for i in N+1:
		var dv=(pos[i]-prev[i]).limit_length(dt*4.6)
		prev[i]=pos[i]
		pos[i]+=dv*exp(-dt*(2.2 if free else 3.8))+Vector3.DOWN*9.81*dt*dt
	for k in 14:
		if not free:pos[0]=grip
		if not detached:pos[N]=edge
		for j in N:
			var i=j if k%2==0 else N-1-j
			var d=pos[i+1]-pos[i]
			var l=d.length()
			if l<.000001:continue
			var c=d*((l-seg)/l)
			var a=i==0 and not free
			var b=i==N-1 and not detached
			if not a:pos[i]+=c*(1. if b else .5)
			if not b:pos[i+1]-=c*(1. if a else .5)
		for i in range(1,N):
			var d=(pos[i+1]+pos[i-1])*.5-pos[i]
			if d.length_squared()>seg*seg*.008:
				pos[i]+=d*.085
		if k%3==0 or k==13:
			for i in range(1 if not free else 0,N+1 if detached else N):
				var p=pos[i]
				if p.y<floor_y:
					p.y=floor_y
					p.x=lerpf(p.x,prev[i].x,.4)
					p.z=lerpf(p.z,prev[i].z,.4)
				for c in obstacles:
					var delta=p-Geometry3D.get_closest_point_to_segment(p,c[0],c[1])
					if delta.length_squared()<c[2]*c[2]:
						p+=delta.normalized()*(c[2]-delta.length())
				pos[i]=p
	# Spread the correction at the two attachment points over adjacent folds.
	for i in range(1,5):
		var weight=1.-i/5.
		if not free:pos[i]+=(grip-pos[0])*weight
		if not detached:pos[N-i]+=(edge-pos[N])*weight
	if not free:pos[0]=grip
	if not detached:pos[N]=edge
	for i in N+1:
		var ds=pos[i].distance_to(old[i])
		speed=maxf(speed,ds/dt)
		if off and release_step==0. and i==N:release_step=ds
		if frames>0:peak_step=maxf(peak_step,ds)
		if i>0 and deployed>.3:
			error_max=maxf(error_max,pos[i].distance_to(pos[i-1])-seg)
	frames+=1
	if free:
		still=still+dt if speed<.045 else 0.
		if still>.26:
			sleeping=true
			rest=elapsed

func draw_cloth():
	if pos.is_empty():return
	var points=PackedVector3Array()
	var normals=PackedVector3Array()
	var across=Vector3.RIGHT
	for i in N+1:
		var u=float(i)/N
		var tangent=(pos[mini(i+1,N)]-pos[maxi(i-1,0)]).normalized()
		if tangent.is_zero_approx():tangent=Vector3.DOWN
		if i==0:
			across=Vector3.FORWARD.cross(tangent).normalized()
			if across.is_zero_approx():across=Vector3.RIGHT
		across=(across-tangent*across.dot(tangent)).normalized()
		if across.is_zero_approx():across=tangent.cross(Vector3.UP).normalized()
		var axis=across.rotated(tangent,u*2.45+.45*sin(u*8))
		var normal=tangent.cross(axis)
		if not stocking and i==N-3:
			for j in 5:
				var f=tips[j]
				f.visible=detached
				if not detached:continue
				var end=pos[N]+axis*(j-1.5)*.019
				var start=pos[i]+axis*(j-1.5)*.013
				if j==4:
					start=pos[N-5]+axis*.015
					end=pos[N-3]+axis*.058
				end.y=maxf(end.y,.012)
				var line=end-start
				f.position=(start+end)*.5
				f.basis=Basis(Quaternion(Vector3.UP,line.normalized())).scaled_local(Vector3(.019,line.length()+.013,.014))
		var w=width*(.41+.59*smoothstep(0.,.19,u))*(1.-.78*smoothstep(.82,1.,u))
		if not stocking and detached:w*=1.-.94*smoothstep(.87,.98,u)
		w*=.45+.55*smoothstep(.0,.22,deployed)
		for j in SIDES:
			var a=TAU*j/SIDES
			var wave=sin(3.*a+u*9.)*.25+.08*sin(a*4.-u*14.)
			var v=axis*cos(a)+normal*(.35*sin(a)+wave)
			var p=pos[i]+v*w
			p.y=maxf(.002,p.y)
			points.append(p)
			normals.append((axis*cos(a)*.37+normal*(sin(a)+wave)).normalized())
	set_surface(self,points,normals,uv,idx)

static func set_surface(node,points,normals,tex,indices):
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=points
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_TEX_UV]=tex
	a[Mesh.ARRAY_INDEX]=indices
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	node.mesh=m
