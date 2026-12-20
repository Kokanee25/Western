extends RefCounted
## `try doorkick on` (#2091): part of ChatGPT's "Door Kick 08" (the Studio's `experiment/door-kick`,
## DoorKick/DoorKick08/timber.gd; made by ChatGPT), ported: its numbers and method kept, its capture, trailer
## cameras and measurements' printing left out. A layer over the game's own DoorKick (which still
## decides the hold, the bar's snap and the way in); driven by TryDoorKick (`g`).

# A close-up pass for this leaf only. The game still decides if and where
# the bar snaps. Keep its two actual rubble bodies and give them room to fly.
var door
var root
var rng=RandomNumberGenerator.new()
var cut
var count=0
var flakes=[]
var scars=[]
var tones=[]
var bar
var face
var flight=[]
var least_space=1.
var splinters=[]
var previous=0
var weathering
var stop

func setup(g):
	door=g.leaf.kick
	root=g.world
	previous=Engine.get_physics_frames()
	rng.seed=74529
	bar=door.bar
	if bar:g.act.shack.unbatch(bar)
	face=g.act.shack.global_basis.z
	# Recessed hinge-side doorstop across the daylight gap behind the jamb.
	stop=MeshInstance3D.new()
	stop.mesh=BoxMesh.new()
	stop.mesh.size=Vector3(.196,1.98,.05)
	var wood=door.planks[0].m.drawn_material()
	stop.material_override=wood
	g.act.shack.add_child(stop)
	stop.position=g.leaf.hinge+Vector3(.135,0.,-.037)
	stop.position.y=g.leaf.y0+.98
	for c in ["180f0a","774729","c4894e","f0c488","a87344","5a3923"]:
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color.html(c)
		mat.roughness=.95
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		tones.append(mat)
	for i in 10:splinters.append(shard())
	if bar:
		weathering=load("res://src/try/doorkick/weathering.gd").new()
		weathering.setup(g,self)

func tri(st,a,b,c):
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func shard():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a=Vector3(-.5,-.14,.02)
	var b=Vector3(.5,.25,0.)
	var edge=[Vector3(-.23,-.45,-.25),Vector3(.16,.28,-.43),Vector3(.21,.52,.2),Vector3(-.14,-.3,.42)]
	for j in 4:
		var v=edge[j]*rng.randf_range(.68,1.2)
		edge[j]=v
	for j in 4:
		tri(st,a,edge[j],edge[(j+1)%4])
		tri(st,b,edge[(j+1)%4],edge[j])
	st.generate_normals()
	return st.commit()

func chips(where,n,burst):
	for i in n:
		var piece=MeshInstance3D.new()
		piece.mesh=splinters[rng.randi_range(0,9)]
		piece.material_override=tones[rng.randi_range(1,5)]
		root.add_child(piece)
		var long=burst and i<16
		var length=rng.randf_range(.105,.29) if long else rng.randf_range(.012,.083)
		var thick=length*rng.randf_range(.06,.19)
		piece.scale=Vector3(length,thick,thick*.65)
		piece.global_position=where+Vector3(rng.randf_range(-.055,.055),rng.randf_range(-.028,.028),.012)
		piece.rotation=Vector3(0,rng.randf_range(-.3,.3),rng.randf_range(-.35,.35))
		var velocity=Vector3(rng.randf_range(-3.9,4.5),rng.randf_range(-2.7,3.25),rng.randf_range(3.,8.3))
		if long:velocity+=Vector3(0.,.7,2.1)
		if not burst:velocity*=.31
		var spin=Vector3(rng.randf_range(-21.,21.),rng.randf_range(-18.,18.),rng.randf_range(-15.,15.))
		flakes.append([piece,velocity,spin,0.])

# Torn fibres with a dark cleft and broken, raised edges attached to the timber.
func split(m,start,along,across,length,width,seed_id):
	var noise=RandomNumberGenerator.new()
	noise.seed=seed_id
	var points=[]
	var normal=along.cross(across).normalized()
	if normal.z<0:normal=-normal
	for j in 17:
		var t=j/16.
		var offset=noise.randf_range(-.6,.6)*width
		var p=start+along*length*t+across*(offset+width*sin(t*9.))
		var w=width*(.15+.85*sin(t*PI))*noise.randf_range(.62,1.4)
		points.append([p-across*w*.48,p+across*w*.48,p+across*w*1.2+normal*w*.64,p-across*w*.98+normal*w*.32])
	for side in 3:
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var left=[0,1,3][side]
		var right=[1,2,0][side]
		for j in 16:
			var a=points[j]
			var b=points[j+1]
			tri(st,a[left],b[left],b[right])
			tri(st,a[left],b[right],a[right])
		st.generate_normals()
		var node=MeshInstance3D.new()
		node.mesh=st.commit()
		node.material_override=tones[[0,3,1][side]]
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.add_child(node)
		scars.append(node)

func damage():
	for old in scars:
		if is_instance_valid(old):old.queue_free()
	scars.clear()
	if count<2:return
	var f=minf(1.,(count-1)/3.)
	var seed_at=door._bar_cut if not is_nan(door._bar_cut) else -.14
	if not door.burst and is_instance_valid(bar):
		var a=Vector3(seed_at,0.,bar.size.z*.5+.002)
		var u=bar.size.y
		split(bar,a+Vector3(.03,-.48*u,0),Vector3(-.54,1.,0.),Vector3(1.,.12,0.),u*f,.010*f,54)
		split(bar,a,Vector3(1.,.071,0.),Vector3.UP,.36*f,.008*f,58)
		split(bar,a,Vector3(-1.,-.05,0.),Vector3.DOWN,.21*f,.006*f,68)
		if count>=4:split(bar,a+Vector3(.035,-.02,0),Vector3(1.,-.055,0.),Vector3.UP,.155,.004,82)
		cut=bar.global_transform*a
		chips(cut,2*count,false)

func step(g):
	var tick=Engine.get_physics_frames()
	var dt=(tick-previous)/float(Engine.physics_ticks_per_second)
	previous=tick
	for i in range(flakes.size()-1,-1,-1):
		var bit=flakes[i]
		bit[3]+=dt
		bit[1].y-=9.81*dt
		bit[0].global_position+=bit[1]*dt
		bit[0].rotation+=bit[2]*dt
		if bit[0].global_position.y<g.act.shack.global_position.y+g.leaf.y0 or bit[3]>.94:
			bit[0].queue_free()
			flakes.remove_at(i)
	if not flight.is_empty():advance(g,tick)
	if weathering:weathering.step(dt)
	if door.kicks==count:return
	count=door.kicks
	if weathering:weathering.hit(count,door.burst)
	if not door.burst:
		damage()
		return
	if cut==null:
		chips(door.face_point(.99,door.hold_v())+face*.06,18,true)
		return
	for rb in door._made:
		var side=1. if rb.global_position.x>cut.x else -1.
		var v=Vector3(side*2.85,1.5 if side<0 else -.85,12.3 if side<0 else 8.6)
		var spin=Vector3(-1.9,5.,-4.9 if side<0 else 5.4)
		rb.freeze=true
		flight.append([rb,tick,v,spin,rb.global_transform,rb.find_children("*","MeshInstance3D",true,false)[0].get_aabb()])
	advance(g,tick)
	chips(cut,86,true)

# The game's fragments ignore their parent leaf in physics. For the first
# 150 ms separate every fragment's oriented bounds from the inside face,
# then hand the moving pieces back to the rigid-body solver.
func advance(g,tick):
	var angle=deg_to_rad(g.leaf.deg)
	var normal=g.act.shack.global_basis*(-g.leaf.shut_dir*sin(angle)+g.leaf.open_dir*cos(angle))
	var hinge=g.act.shack.global_transform*g.leaf.hinge
	for i in range(flight.size()-1,-1,-1):
		var data=flight[i]
		var rb=data[0]
		var t=(tick-data[1])/float(Engine.physics_ticks_per_second)
		var v=data[2]
		var spin=data[3]
		var xf=data[4]
		xf.origin+=v*t+Vector3.DOWN*4.905*t*t
		xf.basis=Basis(spin.normalized(),spin.length()*t)*xf.basis
		var low=INF
		for j in 8:
			low=minf(low,normal.dot(xf*data[5].get_endpoint(j)-hinge))
		# The Z-brace stands 20 mm proud of the hinge axis.
		var gap=.024
		if low<gap:xf.origin+=normal*(gap-low)
		least_space=minf(least_space,maxf(low,gap)-.02)
		rb.global_transform=xf
		if t>=.15:
			rb.freeze=false
			rb.linear_velocity=v+Vector3.DOWN*9.81*t
			rb.angular_velocity=spin
			flight.remove_at(i)


func free_all():
	for old in scars:
		if is_instance_valid(old):old.queue_free()
	for bit in flakes:
		if is_instance_valid(bit[0]):bit[0].queue_free()
	for data in flight:
		if is_instance_valid(data[0]):data[0].freeze=false
	if is_instance_valid(stop):stop.queue_free()
	if weathering:weathering.free_all()
