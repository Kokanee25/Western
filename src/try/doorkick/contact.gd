extends RefCounted
## `try doorkick on` (#2091): part of ChatGPT's "Door Kick 08" (the Studio's `experiment/door-kick`,
## DoorKick/DoorKick08/contact.gd; made by ChatGPT), ported: its numbers and method kept, its capture, trailer
## cameras and measurements' printing left out. A layer over the game's own DoorKick (which still
## decides the hold, the bar's snap and the way in); driven by TryDoorKick (`g`).

# Evaluate the right leg in the same skin space used by the renderer.
var leg
var skin
var samples=[]
var leaf
var last_tick=-1
var lock=0.
var closest=999.
var raw_closest=999.

func setup(g):
	leaf=g.leaf
	leg=g.p.body.legs[1]
	var mi=leg._skel.get_child(0)
	skin=mi.skin
	var a=mi.mesh.surface_get_arrays(0)
	var unique={}
	for i in a[Mesh.ARRAY_VERTEX].size():
		var v=a[Mesh.ARRAY_VERTEX][i]
		if unique.has(v):continue
		unique[v]=true
		var bits=[]
		for j in 4:
			var w=a[Mesh.ARRAY_WEIGHTS][4*i+j]
			if w>0.:bits.append([a[Mesh.ARRAY_BONES][4*i+j],w])
		samples.append([v,bits])

func measure(g,adjust):
	if last_tick==Engine.get_physics_frames():return
	last_tick=Engine.get_physics_frames()
	var lift=g.p.shove.leg()
	# PlayerBody writes the original hip offset on every physics tick.
	leg.pose()
	if lift.y<.3:
		lock=0.
		return
	var basis=g.act.shack.global_basis
	var angle=deg_to_rad(leaf.deg)
	var normal=basis*(-leaf.shut_dir*sin(angle)+leaf.open_dir*cos(angle))
	var forward=-g.p.global_basis.z
	var cross=normal.dot(forward)
	if cross<.15 or not is_instance_valid(leaf.kick.planks[0].m):return
	var part=leaf.kick.planks[0].m
	var axes=part.global_basis.inverse()*normal
	var outer=part.global_position-normal*(.5*axes.abs().dot(part.size))
	var bones=[]
	for j in 3:
		bones.append(leg._skel.get_bone_global_pose(j)*skin.get_bind_pose(j))
	var smallest=999.
	var joint=leg._skel.global_transform
	var local_n=joint.basis.transposed()*normal
	var plane=(outer-joint.origin).dot(normal)
	var u_axis=basis*leaf.dir_at(leaf.deg)
	var origin=g.act.shack.global_transform*leaf.hinge
	origin.y=g.act.shack.global_position.y+leaf.y0
	for point in samples:
		var v=Vector3.ZERO
		for pair in point[1]:
			v+=(bones[pair[0]]*point[0])*pair[1]
		var gap=plane-v.dot(local_n)
		if gap>=smallest:continue
		var at=joint*v-origin
		smallest=minf(smallest,gap+g.boards.depth(at.dot(u_axis),at.y))
	var push=0.
	if adjust and cross>.72 and absf((g.p.global_position-g.act.hideout._shack_door(0.)).dot(basis.x))<.42:
		if g.p.shove.phase()==&"contact" and (not leaf.kick.burst or leaf.deg<7.) and g.p.shove.last.has("door"):
			lock=clampf((smallest-.0025)/cross,-.18,.21)
		elif g.p.shove.phase()==&"drive" and not leaf.kick.burst:
			lock=.078*smoothstep(.3,1.,lift.y)
		push=clampf(minf(lock*lift.y, (smallest-.0025)/cross),-.18,.21)
		leg.global_position+=forward*push
	var after=smallest-push*cross
	raw_closest=minf(smallest,raw_closest)
	closest=minf(after,closest)
