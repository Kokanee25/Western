extends MeshInstance3D
# One open cuff, one continuous indexed fabric. The pattern coordinates never
# change. A moving U bend reverses the axial direction of the outer layer.
const M=32
const DROP=preload("drop.gd")
const COVER=preload("silk.gdshader")
var driver
var hand
var stocking
var hosiery=preload("stocking.gd").new()
var reverse_total=0
var reverse_count=0
var fit
var rows
var length_m
var points=PackedVector3Array()
var colors=PackedColorArray()
var uv=PackedVector2Array()
var indices=PackedInt32Array()
var step
var turn
var slide
var amount
var off=false
var drift=DROP.new()
var ring_centers=[]
var ring_x=[]
var ring_y=[]
var ring_r=[]
var ring_phase=[]
var flip=PackedFloat32Array()
var max_skew=0.
var max_gap=0.
var probes=0
var total_cross=0
var trunk_cross=0
var positive=0
var edges=[]
var adjacency={}
var hand_edges=[]
var pocket=PackedVector3Array()
var fixed_pose=false
var hand_cache=false
var prev_anchor
var peak_speed=0.
var radius_min=1.
var model_span=0.
var mark=0.
var topology_ok=false
var anchored=[]
var hand_offset
var neck_indices=[]
var seam=[]
var meridian={}
var supports=PackedVector3Array()
var normals=PackedVector3Array()
var cache=[]
var rested=false

func setup(leg,dress):
	driver=dress
	fit=dress.fit
	hand=dress.hand
	stocking=leg
	rows=124 if leg else 52
	length_m=(fit.leg_total-fit.garter+.006) if leg else hand.throat
	if leg:hosiery.fit_leg(fit,length_m)
	step=length_m/rows
	var m=ShaderMaterial.new()
	m.shader=COVER
	m.set_shader_parameter("stocking",leg)
	m.set_shader_parameter("length_m",length_m)
	material_override=m
	for i in rows+1:
		for j in M:
			uv.append(Vector2(j*1./M,i*1./rows))
			if i<rows:
				var a=i*M+j
				var b=i*M+(j+1)%M
				indices.append_array([a,b,a+M,b,b+M,a+M])
	hand_offset=uv.size()
	if leg:
		uv.append(Vector2(.5,1.))
		for j in M:indices.append_array([rows*M+j,rows*M+(j+1)%M,hand_offset])
		check_topology()
	else:
		for i in hand.distal:
			uv.append(Vector2(fit.angles[hand.source[i]],1.+maxf(.0,fit.stations[hand.source[i]]-fit.cuff-fit.lengths.forearm_l)/length_m))
		for i in hand.tris:indices.append(hand_offset+hand.skin_ids[i])
	points.resize(uv.size())
	colors.resize(uv.size())
	colors.fill(Color.BLACK)
	normals.resize(uv.size())
	flip.resize(M)
	reset()

func reset():
	off=false
	rested=false
	prev_anchor=null
	drift.reset()
	cache.clear()
	hand_cache=false

func sew():
	# Walk both loops once. Zipper triangles preserve the source hand's
	# irregular wrist sampling without duplicating a seam.
	var loop=hand.boundary.duplicate()
	var center=Vector3.ZERO
	for i in loop:center+=hand.world[i]
	center/=loop.size()
	var area=0.
	var first=0
	var high=-INF
	for k in loop.size():
		var p=hand.world[loop[k]]-center
		var q=hand.world[loop[(k+1)%loop.size()]]-center
		area+=p.cross(q).dot(hand.along)
		var score=p.normalized().dot(hand.side)
		if score>high:
			high=score
			first=k
	var n=loop.size()
	var order=[]
	for j in n:
		var w=loop[posmod(first+j*(-1 if area>0. else 1),n)]
		order.append(hand_offset+hand.skin_ids[w])
	seam=order

	supports.resize(points.size())
	var a=0
	var b=0
	while a<M or b<n:
		var i=rows*M+a%M
		var j=order[b%n]
		if (a+1)*n<=(b+1)*M:
			indices.append_array([i,rows*M+(a+1)%M,j])
			a+=1
		else:
			indices.append_array([i,order[(b+1)%n],j])
			b+=1
	check_topology()
	# Carry the stitched angular order through the first few rings of
	# irregular palm triangles. The animated wrist twists inside the cuff.
	var layer=seam.duplicate()
	for i in seam.size():meridian[seam[i]]=Vector2.from_angle(TAU*i/seam.size())
	for depth in 5:
		var following={}
		for v in layer:
			for e in adjacency[v]:
				var other=e.x+e.y-v
				if other<hand_offset or meridian.has(other):continue
				following[other]=following.get(other,Vector2.ZERO)+meridian[v]
		layer=following.keys()
		for v in layer:meridian[v]=following[v].normalized()*(1.-depth*.19)

func check_topology():
	var edges={}
	var connected={}
	for k in range(0,indices.size(),3):
		for h in 3:
			var a=indices[k+h]
			var b=indices[k+(h+1)%3]
			var key=Vector2i(mini(a,b),maxi(a,b))
			edges[key]=edges.get(key,0)+1
			if not connected.has(a):connected[a]=[]
			connected[a].append(b)
	var visited={}
	var queue=[0]
	while not queue.is_empty():
		var a=queue.pop_back()
		if visited.has(a):continue
		visited[a]=true
		for b in connected[a]:queue.append(b)
	var faults=0
	var open=0
	for e in edges:
		self.edges.append(e)
		if e.y>=hand_offset and not stocking:
			hand_edges.append(e)
			for i in [e.x,e.y]:
				if not adjacency.has(i):adjacency[i]=[]
				adjacency[i].append(e)
		if edges[e]==1 and e.x<M and e.y<M:open+=1
		elif edges[e]!=2:faults+=1
	print("SURFACE ",name," triangles ",indices.size()/3," connected ",visited.size(),"/",uv.size()," cuff ",open," seam faults ",faults)
	topology_ok=visited.size()==uv.size() and open==M and faults==0

func frames():
	ring_centers.clear()
	ring_x.clear()
	ring_y.clear()
	ring_r.clear()
	ring_phase.clear()
	model_span=length_m+(.33 if stocking else .68)
	for k in 121:
		var d=k*model_span/120.
		if stocking:
			var frame=driver.limb_frame(d)
			ring_centers.append(frame[0])
			ring_x.append(frame[1])
			ring_y.append(frame[2])
			ring_r.append(frame[3]+Vector2.ONE*.004)
			ring_phase.append(frame[4])
		else:
			var bound=hand.section(d)
			var center=hand.base+hand.along*d+hand.side*bound.x+hand.up*bound.y
			ring_centers.append(center)
			ring_x.append(hand.side)
			ring_y.append(hand.up)
			ring_r.append(Vector2(bound.z,bound.w))
			ring_phase.append(0.)

func frame(d):
	var at=clampf(d/model_span,0.,1.)*120.
	var k=mini(119,int(at))
	var t=at-k
	return [ring_centers[k].lerp(ring_centers[k+1],t),ring_x[k].lerp(ring_x[k+1],t).normalized(),ring_y[k].lerp(ring_y[k+1],t).normalized(),ring_r[k].lerp(ring_r[k+1],t),lerp_angle(ring_phase[k],ring_phase[k+1],t)]

func prepare(progress,full,lift=0.,heel_catch=0.):
	amount=progress
	if off:return drift.pos[0]
	if not stocking and neck_indices.is_empty():
		sew()
		neck_indices.append(1)
	frames()
	# The near side moves first. Delay the opposite side until the tension
	# has propagated around the cuff. The lag dies out at the closed end.
	var work=progress if stocking else clampf(progress/.635,0.,1.)
	turn=length_m*work
	slide=(.022*pow(progress,14.)) if stocking else (hand.extent-length_m+.010)*smoothstep(.635,1.,progress)
	if stocking:hosiery.tension(turn,lift,heel_catch)
	var skew=(.049 if stocking else .030)*smoothstep(0.,.10,work)*(1.-smoothstep(.75,1.,work))
	for j in M:
		var c=cos(j*TAU/M)
		flip[j]=hosiery.crease_at(turn,skew,TAU*j/M) if stocking else clampf(turn+skew*(c-.06),0.,length_m)
	max_skew=maxf(max_skew,flip[0]-flip[M/2])
	var anchor=surface(0,0,false)
	if prev_anchor!=null:peak_speed=maxf(peak_speed,anchor.distance_to(prev_anchor))
	prev_anchor=anchor
	if full or progress>=.999:
		for i in rows+1:
			for j in M:
				points[i*M+j]=surface(i,j,true)
		if stocking:
			points[hand_offset]=Vector3.ZERO
			for j in M:points[hand_offset]+=points[rows*M+j]/M
		else:gloved_hand()
	return anchor

func surface(i,j,write):
	if stocking:return hosiery.vertex(self,i,j,write)
	var d=step*i
	var angle=TAU*j/M
	var crease=flip[j]
	var back=crease-d
	# Smooth half turn through the thickness of the hem.
	var bend=.009
	var u=smoothstep(-bend,bend,back)*smoothstep(0.,bend*1.5,crease)
	var free=maxf(0.,back)
	var pinch=pow(maxf(0.,cos(angle)),6.)
	var reach=free*.86
	var ease=smoothstep(0.,.035,free)
	var out=reach*(.81+.19*pinch)
	# A little axial slack follows the trapped folds at wrist and heel.
	var s=crease+slide+maxf(-back,0.)+out
	if absf(back)<bend:
		s+=.25*bend*pow(1.-absf(back)/bend,2.)*smoothstep(0.,bend,crease)
	var f=frame(s)
	var a=angle+f[4]
	var r=f[3]
	var lining=.006
	var ripples=sin(102.*free+.88*sin(free*55.+angle*3.)+1.15*cos(angle*3.)+.53*sin(angle*5.))
	var gathering=.0036*ripples+.0021*sin(172.*free+angle*4.+sin(63.*free-angle))
	# Draw narrow lengthwise pleats into the gripping fingers.
	var bias=cos(a+.55)
	var roll=sin(209.*free+2.4*bias+.86*sin(3.*a-44.*d))
	var crest=pow(.5+.5*roll,3.)
	var pleat=sin(8.*a-19.*d+1.25*sin(3.*a))
	gathering=lerpf(.44*gathering+.0052*crest-.0014,.0024*pleat,pinch)
	gathering+=.0017*pleat*exp(-d/.055)
	var lift=pinch*.032*exp(-d/.037)*smoothstep(.0,.057,crease)
	var pad=u*(lining+ease*(.0035+gathering)+lift)
	var beyond=smoothstep(hand.extent-.012,hand.extent+.070,s)
	r=r.lerp(Vector2(.024,.018),beyond)
	pad+=.003*smoothstep(length_m-.018,length_m,d)*(1.-smoothstep(.0,.05,slide))
	var limit_at=hand.extent
	var loose=smoothstep(limit_at+.012,limit_at+.112,s)
	var down=Vector3.DOWN*.020*sin(PI*clampf((s-limit_at)/.18,0.,1.))
	var cross=f[1]*cos(a)*(r.x+pad)+f[2]*sin(a)*(r.y+pad)
	var slack=(.4+.6*pinch)*.012*cos(3.*a+16.*s)
	var p=f[0]+cross.lerp(cross*.47+f[1]*slack+down,loose)
	if s>length_m-.015:
		var weight=smoothstep(length_m-.015,length_m+.025,s)
		var dir=f[1]*cos(a)+f[2]*sin(a)
		# The turned layer lies nearly flush over the palm. Keep any surplus
		# in low, uneven folds running from the pinch along the pull.
		var thin=u*(.0041+.67*gathering+.40*lift)
		thin+=.0027*exp(-pow((back-.010)/.006,2.))*smoothstep(.015,.043,crease)
		# A trough in the lining must not pull the returning cuff back
		# through the knuckles as the hand pauses. Lift only low folds.
		thin+=.0013*sin(3.*a+87.*free)*u
		var load=smoothstep(.002,.029,slide)*(1.-smoothstep(.101,.152,slide))
		var floor_pad=.0048*load*u*(1.-smoothstep(.048,.084,d))
		if floor_pad>0.:thin=maxf(thin,floor_pad)
		var contour=dir*(hand.radius_at(s,j)+thin)
		var detached=smoothstep(hand.extent-.010,hand.extent+.056,s)
		var strip=flatten(dir,s,angle,d)
		p=p.lerp(f[0]+contour.lerp(strip,detached),weight)
		# Keep clearance for the pulling thumb by lifting only the pinched
		# centimetres at the mouth, leaving the far side against the hand.
		var lift_tab=smoothstep(.185,.36,amount)*(1.-smoothstep(.74,.89,amount))
		var tab=pow(maxf(0.,cos(a)),13.)*exp(-d/.025)
		p+=hand.side*.039*lift_tab*tab*weight
	if write:
		colors[i*M+j]=Color(u,0.,0.)
		if i==0:radius_min=minf(radius_min,p.distance_to(f[0]))
	return p

func flatten(dir,s,a,d):
	# Unloaded silk creases into two close layers across the palm with
	# a narrow gathered mouth. Bend under gravity between the two contacts.
	var axial=clampf((s-hand.extent)/.17,0.,1.)
	var broad=hand.broad
	var normal=broad.cross(hand.along)
	var width=.012+.020*smoothstep(.0,.068,d)-.010*smoothstep(.12,.205,d)
	var depth=.0046*dir.dot(normal)+.0034*sin(3.*a+24.*d)+.0017*sin(6.*a-49.*d)
	var twist=.43*sin(22.*d)*smoothstep(.0,.07,axial)
	var ribbon=broad*width*dir.dot(broad)+normal*depth
	return ribbon.rotated(hand.along,twist)+sag_at(axial)

func sag_at(axial):
	var weight=smoothstep(.82,.998,amount)
	return Vector3.DOWN*(.017+.010*weight)*sin(axial*PI)

func gloved_hand():
	# The hand including all five fingers shares an actual seam with the
	# forearm. While it is covered by the return layer, let the finger stalls
	# withdraw into the lining at different rates.
	var retreat=smoothstep(.635,1.,amount)
	var relative=hand.sk.get_bone_global_pose(fit.ids.hand_l)
	# Rigid during the presentation. Cache only in the hand's local space.
	if hand_cache and fixed_pose and retreat==0.:
		for k in pocket.size():
			points[hand_offset+k]=relative*pocket[k]
			colors[hand_offset+k]=Color.BLACK
		# Even a held pose can shift slightly at the thumb under skinning.
		resolve_stalls()
		return
	var root=hand.base+hand.along*length_m
	normals.fill(Vector3.ZERO)
	for k in range(0,hand.tris.size(),3):
		var a=hand.tris[k]
		var b=hand.tris[k+1]
		var c=hand.tris[k+2]
		var n=(hand.world[c]-hand.world[a]).cross(hand.world[b]-hand.world[a]).normalized()
		for i in [a,b,c]:normals[hand.skin_ids[i]]+=n
	for i in hand.distal:
		var id=hand.skin_ids[i]
		var actual=hand.world[i]
		var v=actual-root
		var dist=v.dot(hand.along)
		var normal=normals[id].normalized()
		var p=actual+normal*lerpf(.0068,.00036,smoothstep(.016,.065,dist))
		# Span the thumb saddle instead of chasing its concave crease.
		var saddle=smoothstep(.022,.038,v.dot(hand.broad))*(1.-smoothstep(.09,.116,dist))*(1.-smoothstep(.013,.025,v.dot(hand.along.cross(hand.broad))))
		p+=hand.broad*.0018*saddle
		var radial=v-hand.along*dist
		var depth=clampf(dist/(hand.extent-length_m),0.,1.)
		if retreat>0.:
			# The roll travels from wrist to knuckles. Until it gets close,
			# leave each stall seated. Then draw it over its own fingertip.
			var digit=hand.digit_ids[i]
			var limit=hand.tips[digit] if digit>=0 else hand.extent
			var front=length_m+slide
			var catch_at=maxf(length_m,limit-.127)
			var tension=smoothstep(catch_at,limit+.010,front)
			var feed=slide*(1.-.63*depth)
			var delay=smoothstep(.097,.162,dist)
			# Leave the exposed ends fitted until the sleeve has travelled
			# over them. Shorter stalls begin to slip before the longer ones.
			var rolling=smoothstep(.001,.014,slide)
			var advance=lerpf(feed,tension*.061+maxf(0.,front-limit)+.29*slide,delay)
			advance+=smoothstep(.115,.207,dist)*.010*smoothstep(0.,.031,slide)
			var axis=length_m+dist+advance
			var track=hand.tracks[digit] if digit>=0 else Vector3.ZERO
			var running=p+hand.along*advance+track*minf(advance,maxf(0.,limit-length_m-dist))
			var ray=(actual-hand.centre(actual)).slide(hand.along)
			var flat=hand.broad
			ray+=flat*ray.dot(flat)*1.22*smoothstep(.10,.155,dist)
			var dir=ray.normalized()
			if dir.is_zero_approx():dir=hand.side
			var unit=Vector2(dir.dot(hand.side),dir.dot(hand.up))
			if meridian.has(hand_offset+id):
				var strand=meridian[hand_offset+id]
				unit=Vector2.from_angle(lerp_angle(unit.angle(),strand.angle(),strand.length()))
				dir=hand.side*unit.x+hand.up*unit.y
			var edge=frame(axis)[0]+dir*(hand.at_angle(axis,unit)+.0024)
			supports[hand_offset+id]=edge

			p=running.lerp(edge,rolling)
			# Gather only beyond the last supporting digit, along the same
			# bowed centreline as the outer layer.
			if axis>hand.extent-.002:
				var station=maxf(hand.extent+.009,front+dist*.44)
				var sag=clampf((station-hand.extent)/.17,0.,1.)
				var along_fold=frame(station)[0]+sag_at(sag)
				var across=hand.broad.cross(hand.along)
				var offset=hand.broad*clampf(radial.dot(hand.broad)*.17,-.010,.010)+across*clampf(radial.dot(across)*.04,-.0016,.0016)
				var tucked=along_fold+offset.rotated(hand.along,.43*sin(22.*(length_m-dist*.55)))
				p=p.lerp(tucked,smoothstep(hand.extent-.002,hand.extent+.022,axis))
		points[hand_offset+id]=p
		colors[hand_offset+id]=Color(retreat,0.,0.)
	# On the way over the palm, transport the seam in material order.
	# The first row of the tucked hand follows the last row of the cuff.
	if slide>0.:
		var blend=smoothstep(.0,.021,slide)
		for i in seam.size():
			var t=float(i)*M/seam.size()
			var a=rows*M+int(t)
			var b=rows*M+(int(t)+1)%M
			var target=points[a].lerp(points[b],t-floor(t))+hand.along*.001
			target+=(target-frame(length_m+slide)[0]).slide(hand.along).normalized()*.0028
			supports[seam[i]]=target
			points[seam[i]]=points[seam[i]].lerp(target,blend)
	if slide<.214:
		resolve_stalls()
		if slide>0. or not fixed_pose:
			# Check for skin edges entering large fabric
			# triangles too. Re-seat trapped patches on their support.
			for attempt in 3:
				if skin_hits(-1,true)==0:break
				if attempt==2 and slide>0. and slide<.014:
					# Tension can trap the cloth across two adjacent fingers.
					# Complete the turn together if local lifts pull against each other.
					for v in range(hand_offset,points.size()):
						if not v in seam:points[v]=supports[v]
				resolve_stalls()
	if fixed_pose and retreat==0.:
		var inv=relative.affine_inverse()
		pocket.resize(hand.distal.size())
		for k in pocket.size():pocket[k]=inv*points[hand_offset+k]
		hand_cache=true

func resolve_stalls():
	# Skin contact in the narrow webbing. Re-evaluate neighbouring edges
	# after any correction, using winding rather than view-dependent normals.
	var body=TriangleMesh.new()
	var skin=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*100.),Vector3.ZERO)*hand.faces()
	if not body.create_from_faces(skin):return
	var work=hand_edges
	for iteration in 64:
		var next={}
		var delta={}
		for edge in work:
			var a=edge.x
			var b=edge.y
			var hit=body.intersect_segment(points[a]*100.,points[b]*100.)
			if not hit:continue
			var k=hit.face_index*3
			var normal=(skin[k+2]-skin[k]).cross(skin[k+1]-skin[k]).normalized()
			var h=hit.position*.01
			var id=a if (points[a]-h).dot(normal)<0. else b
			if id<hand_offset:id=b
			if slide>.004 and iteration>=8:
				for vertex in [a,b]:
					if vertex<hand_offset:continue
					var support=supports[vertex]
					var radial=(support-frame((support-hand.base).dot(hand.along))[0]).slide(hand.along).normalized()
					var gap=(points[vertex]-support).dot(radial)
					delta[vertex]=support+radial*maxf(.00035,gap+.00032)-points[vertex]
				continue
			var step_out=clampf((h-points[id]).dot(normal)+.00008,.00005,.003)
			if not delta.has(id) or delta[id].length()<step_out:delta[id]=normal*step_out
		if delta.is_empty():break
		for i in delta:
			points[i]+=delta[i]
			for e in adjacency[i]:next[e]=true
		work=next.keys()

func drive(dt,grip,toss,velocity,obstacles,render):
	if rested:return
	if not off and amount>0.:max_gap=maxf(max_gap,prev_anchor.distance_to(grip))
	if not off and amount>=.999999:
		off=true
		anchored=points.duplicate()
		var end=Vector3.ZERO
		for j in M:end+=points[rows*M+j]/M
		drift.seed(grip,end,velocity)
		mark=grip
	elif off:
		drift.obstacles=obstacles
		drift.step(dt,grip,toss,velocity,.545 if stocking else .30)
		if render or drift.sleeping:unfold(grip)
	if render:
		draw_surface()
		rested=drift.sleeping

func unfold(grip):
	# Preserve the seam and index buffer on release. Relax the compressed
	# pattern into a flattened, inside-out sleeve on the dynamic spine.
	var u=smoothstep(.0,.185 if stocking else .167,drift.elapsed)
	var axis=Vector3.RIGHT
	var p=Vector3.ZERO
	var normal=Vector3.ZERO
	for i in rows+1:
		var t=float(i)/rows
		var k=mini(int(t*drift.N),drift.N-1)
		var a=drift.pos[k]
		var b=drift.pos[k+1]
		var tangent=(b-a).normalized()
		if tangent.is_zero_approx():tangent=Vector3.DOWN
		axis=(axis-tangent*axis.dot(tangent)).normalized()
		if axis.is_zero_approx():axis=tangent.cross(Vector3.UP).normalized()
		p=a.lerp(b,t*drift.N-k)
		var x=axis.rotated(tangent,1.6*t+.34*sin(t*9.))
		if p.y<.05:
			var flat=tangent.cross(Vector3.UP).normalized()
			if flat.dot(x)<0.:flat=-flat
			x=x.lerp(flat,1.-smoothstep(.016,.05,p.y)).normalized()
		normal=tangent.cross(x)
		var width=(.055 if stocking else .032)*(.18+.82*smoothstep(.0,.27,t))*(1.-.47*smoothstep(.75,1.,t))
		if stocking:
			width=.012+.036*smoothstep(.0,.22,t)-.017*smoothstep(.49,.78,t)
			width+=.006*sin(PI*smoothstep(.76,1.,t))
			width*=1.-.75*smoothstep(.946,1.,t)
		for j in M:
			var angle=TAU*j/M
			var v=x*cos(angle)+normal*(.67 if stocking else .62)*(.25*sin(angle)+.18*sin(angle*3.+t*13.)+.09*sin(angle*5.-t*18.))
			var q=p+width*v
			if i==0 and not drift.free:q-=x*width
			var id=i*M+j
			q=(anchored[id]+grip-mark).lerp(q,u)
			q.y=maxf(.002,q.y)
			points[id]=q
			colors[id]=Color(1.,0.,0.)
	for i in range(hand_offset,points.size()):
		var q=p if stocking else p.lerp(drift.pos[drift.N-4],clampf((uv[i].y-1.)*.96,0.,1.))
		points[i]=(anchored[i]+grip-mark).lerp(q+(anchored[i]-anchored[rows*M])*.074,u)
		points[i].y=maxf(.002,points[i].y)
		colors[i]=Color(1.,0.,0.)

# Check edges of the actual fabric against the animated skin triangles.
func crossings(faces,id):
	# Work in cm to keep the short finger edges clear of ray tolerances.
	var scale_cm=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*100.),Vector3.ZERO)
	var body=TriangleMesh.new()
	var skin=scale_cm*faces
	if not body.create_from_faces(skin):return
	probes+=1
	for i in range(0,skin.size(),3):
		var n=(skin[i+1]-skin[i]).cross(skin[i+2]-skin[i])
		if n.length()>.4:
			var center=(skin[i]+skin[i+1]+skin[i+2])/3.
			var v=n.normalized()*.2
			if body.intersect_segment(center-v,center+v):positive+=1
			break
	var counts=[0,0,0]
	var band={}
	for e in edges:
		var hit=body.intersect_segment(points[e.x]*100.,points[e.y]*100.)
		if hit:
			var key=0 if e.y<hand_offset else (1 if e.x<hand_offset else 2)
			counts[key]+=1
			var section=int(uv[e.x].y*10.)
			band[section]=band.get(section,0)+1
			total_cross+=1
			if key!=2:trunk_cross+=1
	print("CROSS ",id," ",counts," ",band," control ",positive,"/",probes)
	if stocking:leg_crossings(faces,id)

# Check for small features like a toe entering the centre of a cloth face.
func leg_crossings(faces,id):
	var cloth=TriangleMesh.new()
	var vertices=PackedVector3Array()
	vertices.resize(indices.size())
	for i in indices.size():vertices[i]=points[indices[i]]*100.
	if not cloth.create_from_faces(vertices):return
	var count=0
	var first=-1
	for k in range(0,faces.size(),3):
		for j in 3:
			var a=faces[k+j]
			var b=faces[k+(j+1)%3]
			if a>=b:continue
			var hit=cloth.intersect_segment(a*100.,b*100.)
			if hit:
				count+=1
				if first<0:first=int(indices[hit.face_index*3]/M)
	reverse_total+=count
	reverse_count+=1
	print("LEG ",id," row ",first," hits ",count)

# Check the opposite direction too. A fingertip can come through the
# centre of a large cloth triangle without touching any of its edges.
func skin_hits(id,correct=false):
	var cloth=TriangleMesh.new()
	var fabric=PackedVector3Array()
	for v in indices:fabric.append(points[v]*100.)
	if not cloth.create_from_faces(fabric):return -1
	var count=0
	var caught={}
	for k in range(0,hand.body_ids.size(),3):
		for j in 3:
			var a=hand.body_ids[k+j]
			var b=hand.body_ids[k+(j+1)%3]
			if a>=b:continue
			var hit=cloth.intersect_segment(hand.world[a]*100.,hand.world[b]*100.)
			if hit:
				if correct:
					for m in 3:
						var v=indices[hit.face_index*3+m]
						if slide==0.:
							var first=points[indices[hit.face_index*3]]
							var right=points[indices[hit.face_index*3+1]]-first
							var left=points[indices[hit.face_index*3+2]]-first
							var out=left.cross(right).normalized()
							if v<hand_offset:
								var center=frame((points[v]-hand.base).dot(hand.along))[0]
								if out.dot(points[v]-center)<0.:out=-out
							caught[v]=caught.get(v,Vector3.ZERO)+out
						elif v>=hand_offset:caught[v]=true
				count+=1
	if correct:
		for v in caught:
			if slide==0.:
				points[v]+=caught[v].normalized()*.0004
				continue
			var support=supports[v]
			var axis=(support-hand.base).dot(hand.along)
			var radial=(support-frame(axis)[0]).slide(hand.along).normalized()
			var gap=maxf(.0002,(points[v]-support).dot(radial))
			points[v]=support+radial*(gap+.0012)
	else:print("SKIN ",id," ",count)
	return count

func draw_surface():
	normals.fill(Vector3.ZERO)
	for k in range(0,indices.size(),3):
		var a=indices[k]
		var b=indices[k+1]
		var c=indices[k+2]
		var n=(points[c]-points[a]).cross(points[b]-points[a])
		normals[a]+=n
		normals[b]+=n
		normals[c]+=n
	for i in normals.size():
		normals[i]=normals[i].normalized() if normals[i].length_squared()>1e-18 else Vector3.UP
	set_surface(self,points,normals,uv,indices,colors)

static func set_surface(node,points,normals,tex,indices,tints=null):
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=points
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_TEX_UV]=tex
	a[Mesh.ARRAY_INDEX]=indices
	if tints!=null:a[Mesh.ARRAY_COLOR]=tints
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	node.mesh=m
