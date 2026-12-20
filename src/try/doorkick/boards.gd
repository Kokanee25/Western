extends RefCounted
## `try doorkick on` (#2091): part of ChatGPT's "Door Kick 08" (the Studio's `experiment/door-kick`,
## DoorKick/DoorKick08/boards.gd; made by ChatGPT), ported: its numbers and method kept, its capture, trailer
## cameras and measurements' printing left out. A layer over the game's own DoorKick (which still
## decides the hold, the bar's snap and the way in); driven by TryDoorKick (`g`).

# The four boards keep their original edges, width, grain and thickness.
# Local +X runs from the hinges to the latch. Local -Z points into the room.
const STEPS=80
const ROWS=49
const SLIP=[-.030,-.022,-.006,.032]
const ROLL=[.006,.024,.142,-.078]
const BOW=[.006,.010,.031,.021]
var parts=[]
var centers=[]
var originals=[]
var cache={}
var amount=0.
var key=-1
var count=0
var start_tick=-1
var old_set=0.
var target=0.
var grain
var pull
var pull_rest
var rest_meshes=[]

func setup(g):
	grain=load("res://src/structures/wood_fracture.gd")
	for p in g.leaf.kick.planks:
		var m=p.m
		g.act.shack.unbatch(m)
		parts.append(m)
		rest_meshes.append(m.drawn_node().mesh if m.drawn_node() else null)
		centers.append((p.u0+p.u1)*.5)
		originals.append(grid(m.size))
	for m in g.leaf.members:
		if m.get_meta(&"door_part","")==&"pull" or String(m.member_id).ends_with("/pull"):
			pull=m.drawn_node()
			pull_rest=pull.transform
	apply_shape(0)

# Subdivide along the length, with the same metre-based UVs as MemberMesh.
# No interior faces or separated strips. End caps share the same displacements.
func grid(size):
	var box=BoxMesh.new()
	box.size=size
	box.subdivide_height=ROWS-1
	var arrays=box.get_mesh_arrays()
	var uv=PackedVector2Array()
	var face=PackedVector2Array()
	for i in arrays[Mesh.ARRAY_VERTEX].size():
		var v=arrays[Mesh.ARRAY_VERTEX][i]+size*.5
		var n=arrays[Mesh.ARRAY_NORMAL][i].abs()
		var u=0 if n.y>.5 else 1
		var w=0 if n.z>.5 else 2
		uv.append(Vector2(v[u],v[w]))
		face.append(Vector2(size[u],size[w]))
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_TEX_UV2]=face
	arrays[Mesh.ARRAY_TANGENT]=null
	return arrays

# Horizontal sections stay rigid. At the two batten fixings there is no
# displacement. At boot height the loosened edges roll away from each other.
func section(i,y,k):
	var span=clampf((y-.22)/1.52,0.,1.)
	var flex=pow(sin(PI*span),2.)*k
	var below=1.-smoothstep(.74,1.0,y)
	var load_band=flex*(.65+.50*below)
	var vertical=flex*(.30+.86*below+.15*smoothstep(1.13,1.5,y))
	var tilt=vertical*ROLL[i]
	var center=Vector3(SLIP[i]*load_band,0.,-BOW[i]*vertical)
	return Transform3D(Basis(Vector3.UP,tilt),center)

func bent(i,k):
	var src=originals[i]
	var arrays=src.duplicate()
	var verts=PackedVector3Array()
	var norms=PackedVector3Array()
	for j in src[Mesh.ARRAY_VERTEX].size():
		var v=src[Mesh.ARRAY_VERTEX][j]
		var n=src[Mesh.ARRAY_NORMAL][j]
		var h=v.y+parts[i].size.y*.5
		var xf=section(i,h,k)
		verts.append(xf*v)
		var tangent=(section(i,h+.001,k)*v-section(i,h-.001,k)*v)*500.+Vector3.UP
		var normal=xf.basis*n
		if absf(n.y)<.5:normal.y=-normal.dot(tangent)
		norms.append(normal.normalized())
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=norms
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

## The port's: `n` more of the 81 shapes built ahead (a kick's ring runs through many in a few frames).
func warm(n):
	var k=0
	while n>0 and k<=STEPS:
		if not cache.has(k):
			shape(k)
			n-=1
		k+=1
	return cache.size()>STEPS

func shape(k):
	if not cache.has(k):
		var set_of_boards=[]
		for i in parts.size():set_of_boards.append(bent(i,k/float(STEPS)))
		cache[k]=set_of_boards

func apply_shape(next):
	if key==next:return
	key=next
	amount=key/float(STEPS)
	shape(key)
	for i in parts.size():
		if is_instance_valid(parts[i]) and not parts[i].broken:
			parts[i].drawn_node().mesh=cache[key][i]
	if is_instance_valid(pull):
		pull.transform=section(3,1.,amount)*pull_rest

# Depth at a boot vertex in the hinge frame. If it falls in an open seam
# it is its neighbours on the sole that land, not the gap between boards.
func depth(u,height):
	if amount==0.:return 0.
	for i in parts.size():
		var m=parts[i]
		var x=u-centers[i]
		if absf(x)>m.size.x*.5+.06:continue
		var xf=section(i,height,amount)
		var z=m.size.z*.5
		var local=(x-xf.origin.x-z*xf.basis.z.x)/xf.basis.x.x
		if absf(local)<=m.size.x*.5:
			return z-(xf*Vector3(local,0,z)).z
	return 1.

func step(g):
	var door=g.leaf.kick
	var tick=Engine.get_physics_frames()
	if count!=door.kicks:
		count=door.kicks
		start_tick=tick
		old_set=amount
		target=.80*pow(clampf(door.hold/.92,0.,1.),1.30)
		if door.burst:target=old_set*.83
	if start_tick<0:return
	var t=(tick-start_tick)/float(Engine.physics_ticks_per_second)
	var pulse=(.06+.21*target)*exp(-t*12.)*sin(37.*t)
	var q=lerpf(old_set,target,smoothstep(0.,.033,t))+pulse
	apply_shape(clampi(roundi(q*STEPS),0,STEPS))
	if t>=.44:
		start_tick=-1

func profile(height):
	var edges=[]
	var gaps=[]
	var bow=0.
	for i in parts.size():
		var m=parts[i]
		var xf=section(i,height,amount)
		var half=m.size.x*.5
		var thickness=m.size.z*.5
		var r=absf(xf.basis.z.x)*thickness
		var c=centers[i]+xf.origin.x
		edges.append(Vector2(c-half*xf.basis.x.x-r,c+half*xf.basis.x.x+r))
		bow=maxf(bow,-xf.origin.z+half*absf(xf.basis.x.z))
		if i>0:gaps.append(snappedf(1000.*(edges[i].x-edges[i-1].y),.1))
	return {"edges":edges,"seams_mm":gaps,"max_edge_in_mm":snappedf(1000.*bow,.1)}


## The boards' own meshes back (the switch off, or the leaf gone).
func restore():
	for i in parts.size():
		if is_instance_valid(parts[i]) and not parts[i].broken and rest_meshes[i]!=null:
			parts[i].drawn_node().mesh=rest_meshes[i]
	if is_instance_valid(pull):
		pull.transform=pull_rest
