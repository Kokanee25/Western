extends MeshInstance3D

# The armholes are cut out of the front/back grid. Every sleeve shares
# its first ring of vertices with the perimeter of the corresponding cut.
const N=64
const H=32
const LO=13
const HI=29
const W=5
const R=2*(HI-LO)+4*W
const L=28
const BUTTON_ROWS=[22,18,14,10,6]
const TIMES=[1.20,1.86,2.69,3.31,4.07]
var loops=[]
var strain=[]
var recoil=[]
var hems=[]
var closed=false
var grid={}
var sleeves=[]
var seams=[]
var verts=PackedVector3Array()
var norms=PackedVector3Array()
var uv=PackedVector2Array()
var ink=PackedColorArray()
var idx=PackedInt32Array()
var pearls=[]
var buttons=[]
var openings=[]
var actor
var t=0.
var dropped=0.
var lift=0.
var raised=0.
var swing=0.
var trail=PackedVector3Array()
var prev=PackedVector3Array()
var released=0.
var topology=false
var surface_size=0
var pin_error=0.
var peak_edge=0.
var finite=true
var neck_clear=false
var falling=0.
var peak_time=0.
var peak_pair=Vector2i()
var pattern=PackedVector3Array()

func add_point(x,y,sleeve):
	var i=verts.size()
	verts.append(Vector3.ZERO)
	uv.append(Vector2(x,y))
	ink.append(Color(float(sleeve),0.,0.))
	return i

func quad(a,b,c,d):
	idx.append_array([a,b,c,b,d,c])

func cell(j,k):
	return grid[Vector2i(j%N if closed else j,k)]

func build(root,pull):
	actor=root
	closed=pull
	var fabric=ShaderMaterial.new()
	fabric.shader=preload("silk.gdshader")
	fabric.set_shader_parameter("pullover",closed)
	material_override=fabric
	for k in H+1:
		for j in (N if closed else N+1):
			var dist=abs(wrapi(j,0,N/2)-N/4)
			if k>LO and k<HI and dist<W:continue
			grid[Vector2i(j,k)]=add_point(float(j)/N,float(k)/H,false)
	for k in H:
		for j in N:
			if k>=LO and k<HI and absf(j%(N/2)+.5-N/4)<W:continue
			quad(cell(j,k),cell(j+1,k),cell(j,k+1),cell(j+1,k+1))
	surface_size=verts.size()
	for center in [16,48]:
		var edge=[]
		for j in range(center,center+W):edge.append(cell(j,LO))
		for k in range(LO,HI):edge.append(cell(center+W,k))
		for j in range(center+W,center-W,-1):edge.append(cell(j,HI))
		for k in range(HI,LO,-1):edge.append(cell(center-W,k))
		for j in range(center-W,center):edge.append(cell(j,LO))
		seams.append(edge)
		var arm=[edge]
		for k in range(1,L+1):
			var row=[]
			for j in R:row.append(add_point(float(j)/R,float(k)/L,true))
			arm.append(row)
			for j in R:
				var m=(j+1)%R
				quad(arm[k-1][j],arm[k-1][m],row[j],row[m])
		sleeves.append(arm)
	norms.resize(verts.size())
	cut_drape()
	if not closed:
		var cord=actor.theatre.mat("985227",.38,.37)
		var pearl=StandardMaterial3D.new()
		pearl.albedo_color=Color("ffefd8")
		pearl.metallic=.28
		pearl.roughness=.21
		var brass=StandardMaterial3D.new()
		brass.albedo_color=Color("bb7f38")
		brass.metallic=.56
		brass.roughness=.34
		for k in BUTTON_ROWS:
			var cap=actor.theatre.ball(Vector3.ZERO,Vector3.ONE*.019,pearl)
			var base=actor.theatre.ball(Vector3.ZERO,Vector3.ONE*.023,brass)
			cap.reparent(actor)
			base.reparent(actor)
			pearls.append([base,cap])
			var loop=MeshInstance3D.new()
			add_child(loop)
			loop.material_override=cord
			loops.append(loop)
			buttons.append(cell(0,k))
	topology=check_pattern()
	reset()

func check_pattern():
	var edges={}
	var adjacency={}
	for i in range(0,idx.size(),3):
		for j in 3:
			var a=idx[i+j]
			var b=idx[i+(j+1)%3]
			var e=Vector2i(mini(a,b),maxi(a,b))
			edges[e]=edges.get(e,0)+1
			if not adjacency.has(a):adjacency[a]=[]
			adjacency[a].append(b)
	var boundary={}
	for e in edges:
		if edges[e]==1:
			for v in [e.x,e.y]:boundary[v]=boundary.get(v,0)+1
		elif edges[e]!=2:return false
	for v in boundary:
		if boundary[v]!=2:return false
	var visited={}
	var work=[0]
	while not work.is_empty():
		var v=work.pop_back()
		if visited.has(v):continue
		visited[v]=true
		work.append_array(adjacency[v])
	var named=N*2+R*2+(0 if closed else H*2)
	print("CUT ",name," points ",verts.size()," connected ",visited.size()," tris ",idx.size()/3," border ",boundary.size()," expected ",named)
	return visited.size()==verts.size() and boundary.size()==named

func cut_drape():
	# Coordinates along and across the swinging fabric. Extend the same
	# chart over each armhole to avoid a stretched row at the shoulder.
	pattern.resize(verts.size())
	for key in grid:
		var a=key.x*TAU/N
		var h=float(key.y)/H
		var u=.356+.48*(1.-h)-.168*sin(a)+.037*cos(4.*a)
		if closed:u=.51*h+.207*(1.-cos(a-TAU*7./N))
		pattern[grid[key]]=Vector3(u,.102*sin(a+.8*h)*(1.+.16*cos(h*7.)),.026*cos(a))
	for s in 2:
		var side=1. if s==0 else -1.
		for j in R:
			var start=pattern[seams[s][j]]
			var a=TAU*j/R
			var end=.018*(1.-cos(a)) if s==0 else .948+.02*cos(a)
			if closed:end=.90 if s==1 else .69
			var cuff=Vector3(end,side*.084+.033*cos(a),.014*sin(a))
			for k in range(1,L+1):
				var u=float(k)/L
				var p=start.lerp(cuff,u)
				p.y+=side*.045*sin(PI*u)
				p.z+=.011*sin(PI*u)*cos(3.*a+4.*u)
				pattern[sleeves[s][k][j]]=p

func reset():
	trail.clear()
	prev.clear()
	neck_clear=false
	peak_edge=0.
	pin_error=0.
	finite=true

func step_at(now):
	t=now
	dropped=smoothstep(4.76,6.25,t) if not closed else 0.
	lift=smoothstep(1.35,3.12,t) if closed else 0.
	raised=smoothstep(3.16,4.73,t) if closed else 0.
	swing=smoothstep(4.82,5.65,t) if closed else 0.
	falling=smoothstep(5.19,5.63,t) if closed else 0.
	released=smoothstep(5.58,6.46,t) if closed else smoothstep(7.32,8.04,t)
	openings.clear()
	strain.clear()
	recoil.clear()
	for at in TIMES:
		var dt=t-at
		openings.append(smoothstep(.018,.308,dt))
		strain.append(smoothstep(-.225,-.05,dt)*(1.-smoothstep(.02,.20,dt)))
		recoil.append(sin(clampf((dt-.035)*13.5,0.,PI*2.))*exp(-maxf(0.,dt-.035)*6.7))
	hems.clear()
	if not closed:
		for k in H+1:hems.append(spread(k))

func spread(y):
	if closed:return 0.
	var gap=0.
	for k in TIMES.size():
		var level=BUTTON_ROWS[k]
		# The next closed pearl acts as a hinge. Once it opens, the older
		# folds spread farther up the facing instead of staying at each row.
		var relax=openings[mini(4,k+1)] if k<4 else 0.
		var hinge=level-4. if k<4 else -7.
		var ease=smoothstep(hinge-4.*relax,level+3.+5.*relax,y)
		gap+=(.22+.036*k)*(openings[k]+.21*recoil[k])*ease
	var angle=.89*tanh(gap*1.13)
	return lerpf(angle,1.04,smoothstep(4.15,4.98,t))

func profile(v):
	# The neckline dips at the front. Radii are fitted in the local chest
	# frame, allowing for the built-in bodice and puffed sleeves.
	var y=-.152+.474*v
	var waist=exp(-pow((y+.016)/.083,2.))
	var bust=exp(-pow((y-.12)/.098,2.))
	var collar=smoothstep(.882,1.,v)
	var side=.222+.016*(1.-smoothstep(0.,.21,v))-.068*waist+.002*bust+.022*smoothstep(.15,.23,y)
	var depth=.164-.05*waist+.046*bust
	var center=-.018-.049*waist-.026*bust
	return Vector4(y,lerpf(side,.133,collar),lerpf(depth,.162,collar),lerpf(center,.0,collar))

func place(j,k):
	var a=TAU*j/N
	var v=float(k)/H
	var side=1. if j<=N/2 else -1.
	var distance=absf(PI-a)/PI
	var gap=0. if closed else hems[k]
	var edge=pow(distance,5.)
	var angle=a+side*gap*pow(distance,1.48)
	if not closed:angle+=edge*.054*sin(v*5.+t*3.)*gap
	var fit=profile(v)
	var y=fit.x
	var front=cos(angle)
	var collar=smoothstep(.82,1.,v)
	var falls=sin(angle*11.+v*3.+.7*sin(angle*4.))*.006+.003*sin(angle*19.-v*6.)
	var hem=1.-smoothstep(.0,.27,v)
	falls*=.59+hem*1.25+.32*cos(19.*v)
	var radial=Vector3(sin(angle),0.,-front)
	var x=(fit.y+falls)*sin(angle)
	var z=fit.w-(fit.z+falls)*front
	z-=.064*hem*maxf(0.,front)
	z-=.027*smoothstep(.0,.12,v)*(1.-smoothstep(.26,.50,v))*maxf(0.,front)
	z-=.012*pow(maxf(0.,front),2.)*exp(-pow((y-.06)/.064,2.))
	# Fullness across the chest and a softly flared lower edge.
	z-=.034*exp(-pow((y-.112)/.099,2.))*maxf(front,0.)*pow(sin(angle*2.),2.)
	y-=collar*(.028+.055*maxf(0.,front))
	y+=hem*(.010*sin(5.*angle+1.9)+.007*cos(angle*7.))
	if not closed:
		# Form a rolled facing, with diagonal tension lines running out
		# from the working button and a smaller wave after it comes free.
		var placket=pow(distance,18.)
		x-=side*.0025*placket
		# Lay the neckline onto the shoulders without folding the last
		# two rows back across one another.
		y+=collar*(.028+.055*maxf(0.,front))
		y-=smoothstep(.70,1.,v)*(.035+.024*maxf(0.,front))
		z+=.021*collar*maxf(0.,front)
		var tuck=(.006*sin(angle*17.+2.*v)+.004*sin(angle*31.-3.*v))
		tuck*=smoothstep(.07,.32,absf(sin(angle)))*(.37+.64*hem+.40*collar)
		x+=sin(angle)*tuck
		z-=front*tuck
		z-=side*.0017*placket
		var fold=sin(29.*v+6.*angle+.65*sin(4.2*t))
		var pleats=(.007*fold+.009*sin(12.*angle-5.*v+2.*t))*gap
		var flare=exp(-pow((distance-.91)/.075,2.))
		z-=(.028*edge+.017*flare+.009*fold*edge)*gap
		x+=side*pleats*edge
		y-=edge*gap*(.034+.018*side+.013*sin(5.*t+angle))
		z+=pleats*(.26+.62*edge)
		if distance>.43 and t<4.66:
			for i in TIMES.size():
				var load=strain[i]
				if load==0. and recoil[i]==0.:continue
				var dk=k-BUTTON_ROWS[i]
				var from_edge=1.-distance
				var region=exp(-.103*dk*dk-15.*from_edge*from_edge)
				var ridge=cos(1.4*dk+side*20.*from_edge)*exp(-.045*dk*dk-9.*from_edge*from_edge)
				x+=side*region*recoil[i]*.023
				z-=region*(.033*load+.011*recoil[i])+.007*ridge*load
				y+=region*(.008*side*load-.009*recoil[i])
		if k<10:y-=.025*pow(distance,4.)*hem
		if dropped>0.:
			var arm=actor.arms[int(side<0.)]
			var along=clampf(distance*1.72,0.,1.)
			var center=arm[0].lerp(arm[1],.82).lerp(arm[2],.48*smoothstep(6.22,7.37,t))
			var slip=smoothstep(5.79,6.69,t) if side<0. else smoothstep(6.28,7.50,t)
			# The armhole travels down to the cuff. Once the first arm
			# withdraws, the freed half drapes from the other hand.
			center=center.lerp(arm[2],.64*slip)
			if side<0.:
				var take=smoothstep(6.27,6.74,t)
				var anchor=actor.hands[0].lerp(actor.hands[1],smoothstep(7.12,7.58,t))
				center=center.lerp(anchor+Vector3(-.086,-.123,.053),take)
			var low=Vector3(0.,-.316+.302*v,.235+.035*cos(v*5.))
			low+=Vector3(.041,-.225,.017)*smoothstep(6.15,7.23,t)
			var pulled=low.lerp(center,along)
			pulled.x+=side*(.062+.025*sin(5.*v))*sin(PI*distance)
			pulled.z+=(.10*cos(angle-PI)*sin(PI*v)+.011*sin(angle*11.+7.*v))-.085*smoothstep(.53,1.,distance)
			pulled.y+=along*((v-.62)*.29-.09*cos(PI*distance))*(1.-.47*slip)
			pulled.z+=.018*sin(32.*distance+4.*v+1.8*t)*sin(PI*v)
			pulled.y+=.018*cos(29.*distance+2.*v)
			# Swing the fronts around the outside of each shoulder.
			var p=Vector3(x,y,z).lerp(pulled,dropped)
			p.x+=side*.130*sin(dropped*PI)*minf(1.,distance*2.1)
			p.y-=.055*side*sin(dropped*PI)*distance
			p.z+=.040*sin(PI*dropped)*sin(PI*v)*sin(3.*angle)
			p.z+=.062*sin(dropped*PI)*(1.-along)
			return p
		return Vector3(x,y,z)
	# The lower edge rises before the shoulders. The neck expands around
	# the hair. The hem stays lower than the crown until the head is clear.
	var h=.169+.162*v+.021*sin(PI*v)+.013*sin(18.*v+angle*3.)
	var radius=.211+.018*sin(16.*v+angle*2.)
	var stretch=sin(lift*PI)
	var top=Vector3((radius+falls)*sin(a),h,(.194+falls)*-cos(a)-.032)
	var p=Vector3(x,y,z).lerp(top,lift)
	p+=radial*stretch*.060*(1.-.48*v)
	p.y+=stretch*.048*pow(absf(sin(a)),4.)*hem
	var ring=.175+.024*sin(4.*PI*v+2.*a)+.027*absf(sin(a))
	var high=Vector3((ring+falls)*sin(a),.660+.112*v+.013*cos(3.*a+7.*v),-.017-(.196+falls)*cos(a))
	p=p.lerp(high,raised)
	p.y+=sin(PI*raised)*(.052*cos(a)+.024*sin(a))
	p.z-=.405*swing
	p.y-=.087*swing
	return p

func joint_path(arm,u):
	var a=arm[0]
	var b=arm[1]
	var c=arm[2]
	var d=arm[3]
	var v=clampf(u,0.,1.)
	var p=a.lerp(b,v/.43)
	if v>.43:p=b.lerp(c,(v-.43)/.36)
	if v>.79:p=c.lerp(d,(v-.79)/.21)
	return p

func sleeve(side):
	var arm=actor.arms[side]
	var rows=sleeves[side]
	var sign=1. if side==0 else -1.
	var start=0.
	var end=.515
	var shed=0.
	if closed:
		start=.025+.062*lift+.55*raised+.31*swing
		end=.287+.070*lift+.45*raised+.193*swing
		# Advance the cuff onto the forearm ahead of the gathered cloth.
		end+=.142*smoothstep(.0,.19,raised)*(1.-smoothstep(.2,.54,raised))
		shed=falling
	else:
		var slip=smoothstep(5.43,6.65,t) if side==1 else smoothstep(6.13,7.69,t)
		start=.315*dropped+.59*slip
		end+=.485*slip
		shed=smoothstep(6.34,7.05,t) if side==1 else smoothstep(7.29,7.98,t)
	var poles=Vector3(sign,0.,0.)
	var inside=Vector3.DOWN
	var last=poles
	for k in range(1,L+1):
		var v=float(k)/L
		var u=lerpf(start,end,v)
		var p=joint_path(arm,u)
		var tangent=(joint_path(arm,u+.08)-joint_path(arm,u-.08)).normalized()
		if tangent.is_zero_approx():tangent=last
		inside=(Basis(Quaternion(last,tangent))*inside).slide(tangent).normalized()
		last=tangent
		var back=inside.cross(tangent).normalized()
		var radius=.095-.038*smoothstep(.19,.55,u)+.010*sin(v*PI)
		radius+=.012*exp(-pow((u-.158)/.109,2.))
		radius+=.012*exp(-pow((u-.23)/.14,2.))
		radius+=.013*exp(-pow((u-.43)/.105,2.))
		radius=lerpf(radius,.053+.025*smoothstep(.69,.94,end)+(.018*(1.-smoothstep(.39,.59,end)) if closed else 0.),smoothstep(.74,.91,v))
		radius+=.004*smoothstep(.92,1.,v)
		if closed:
			radius+=.008*exp(-pow((u-.43)/.084,2.))*smoothstep(.04,.19,raised)
			# A convex arc across the tip keeps the folds outside the bent elbow.
			var outer=(arm[1]-arm[0]).normalized()+(arm[1]-arm[2]).normalized()
			p+=outer*.012*exp(-pow((u-.43)/.073,2.))*smoothstep(.04,.19,raised)
		if not closed:
			var cuff=smoothstep(.78,.97,v)
			radius-=.012*sin(PI*v)*(1.-dropped)
			radius+=.007*sin(PI*v)*cos(14.*v)*smoothstep(.43,.75,v)
			radius=lerpf(radius,.057+.008*smoothstep(.63,.87,end),cuff)
		var free=actor.hands[1-side]
		var blend=smoothstep(0.,.36,v)
		for j in R:
			var a=TAU*j/R
			var radial=inside*cos(a)+back*sin(a)
			var fold=.006*sin(7.*a+3.*v)+.0035*sin(11.*a-v*6.)
			fold+=.006*sin(29.*v+2.5*cos(a*3.))*smoothstep(.15,.74,v)
			if not closed:fold*=1.-.54*smoothstep(.77,.94,v)
			var target=p+radial*(radius+fold)+tangent*.007*sin(a*5.+v*4.)
			var root=verts[rows[0][j]]
			if closed and shed>0.:
				var loose=actor.hands[side]+Vector3(.066*sign,-.22-v*.145,.03*sin(v*PI))
				target=target.lerp(loose+radial*.057,shed)
			elif shed>0.:
				var loose=free+Vector3(sign*.065*(1.-v),-.14*(1.-v),.040*sin(v*PI))
				if side==1:
					loose+=Vector3(-.094,-.269,.048)*v*smoothstep(6.89,7.39,t)
					loose+=(actor.hands[1]-free)*smoothstep(7.08,7.51,t)
				var taper=1.-smoothstep(.63,1.,v)
				target=target.lerp(loose+radial*(.049*taper+.003),shed)
			var cloth=root.lerp(target,blend)
			if closed:
				# Route the strip joining the shoulder to the sleeve behind the
				# folded forearm, which moves up in front of the chest.
				var bend=smoothstep(2.82,3.45,t)*(1.-smoothstep(3.70,4.27,t))
				var arch=sin(PI*minf(1.,v/.54))
				cloth+=Vector3(.026*sign,.041,.139)*arch*bend
			if not closed and side==1 and not actor.clearance.is_empty():
				# Pull the bunched sleeve away from the heel of the left hand
				# as the elbow passes through during the shrug.
				var settle=smoothstep(4.76,4.96,t)*(1.-smoothstep(5.16,5.52,t))
				cloth.z+=.015*settle*smoothstep(.24,.57,v)*(1.-smoothstep(.79,1.,v))
			verts[rows[k][j]]=cloth

# The first cuff stays with the right hand through the left wrist
# withdrawal. The second stays with the left hand into the final swing.
func hold_cuff(side):
	var hold=smoothstep(6.43,6.62,t)*(1.-smoothstep(6.86,7.16,t)) if side==1 else smoothstep(7.08,7.34,t)
	if hold<=0.:return
	var rows=sleeves[side]
	var delta=actor.hands[1-side]-verts[rows[L][0]]
	for k in range(10,L+1):
		for j in R:
			var weight=smoothstep(10.,float(L),k)*(.5+.5*cos(TAU*j/R))
			verts[rows[k][j]]+=delta*weight*hold

func simulate(dt,pin):
	const SEG=16
	if trail.is_empty():
		for k in SEG+1:
			var p=pin+Vector3.DOWN*.035*k
			trail.append(p)
			prev.append(p)
	if dt<=0.:return
	for k in range(1,SEG+1):
		var velocity=(trail[k]-prev[k]).limit_length(.065)
		prev[k]=trail[k]
		trail[k]+=velocity*exp(-2.7*dt)+Vector3.DOWN*9.81*dt*dt
	for iteration in 12:
		trail[0]=pin
		for k in SEG:
			var delta=trail[k+1]-trail[k]
			var resolve=delta.normalized()*(delta.length()-.035)
			if k>0:trail[k]+=resolve*.5
			trail[k+1]-=resolve*(1. if k==0 else .5)
			trail[k+1].y=maxf(.036,trail[k+1].y)

func hang(i,s,across,depth):
	var along=clampf(s,0.,1.)*16.
	var k=mini(15,int(along))
	var tangent=(trail[k+1]-trail[k]).normalized()
	var x=Vector3.RIGHT.slide(tangent).normalized()
	if x.is_zero_approx():x=Vector3.FORWARD
	x=x.rotated(tangent,.88*s+.38*sin(5.*s))
	var y=tangent.cross(x)
	var pleat=sin(53.*across+5.*s)*.022+sin(112.*across-7.*s)*.012
	var target=trail[k].lerp(trail[k+1],along-k)
	if closed:
		target+=(x*across+y*(depth+pleat))*smoothstep(.0,.52,s)
	else:
		var ripple=sin(15.*s-6.*t)*.008*s
		target+=(x*across+y*(depth+pleat+ripple))*smoothstep(.0,.35,s)
	verts[i]=verts[i].lerp(target,released)

# Each fastener is a narrow loop of cord with both ends stitched to the
# free edge. Lift the cord above the cap before drawing the fronts apart.
func sew_loop(i,cap):
	var row=BUTTON_ROWS[i]
	var stitch=verts[cell(N,row)]
	var side=(stitch-verts[cell(N-1,row)]).normalized()
	var up=(verts[cell(N,row+1)]-verts[cell(N,row-1)]).normalized()
	var front=up.cross(side).normalized()
	var dt=t-TIMES[i]
	var over=smoothstep(-.105,.018,dt)*(1.-smoothstep(.114,.255,dt))
	var loose=smoothstep(.02,.18,dt)
	var tip=cap+side*.012+front*(.017*over-.003)
	tip=tip.lerp(stitch+side*.022-up*.007+front*(.003+.019*over),loose)
	const STEPS=20
	const RING=6
	var mesh_data=SurfaceTool.new()
	mesh_data.begin(Mesh.PRIMITIVE_TRIANGLES)
	var path=[]
	for j in STEPS+1:
		var theta=PI*j/STEPS
		var center=stitch.lerp(tip,sin(theta))
		center+=up*cos(theta)*(.006+.009*sin(theta))*(1.-.39*loose)
		center+=front*(.002+.003*sin(2.*theta))
		path.append(center)
	for j in STEPS+1:
		var tangent=(path[mini(STEPS,j+1)]-path[maxi(0,j-1)]).normalized()
		var binormal=tangent.cross(front).normalized()
		for h in RING:
			var normal=binormal.rotated(tangent,TAU*h/RING)
			mesh_data.set_normal(normal)
			mesh_data.add_vertex(path[j]+normal*.00165)
			if j==0:continue
			var a=j*RING+h
			var b=j*RING+(h+1)%RING
			for index in [a-RING,a,b-RING,b-RING,a,b]:mesh_data.add_index(index)
	loops[i].mesh=mesh_data.commit()

func update(root,dt,render):
	simulate(dt,root*actor.carry)
	if not render:return
	for key in grid:
		var p=place(key.x,key.y)
		if falling>0.:
			var a=TAU*key.x/N
			var v=float(key.y)/H
			var weight=clampf(.5+.5*sin(a)/sin(7.*TAU/N),0.,1.)
			var top=actor.hands[1].lerp(actor.hands[0],weight)
			var hanging=top+Vector3(.019*sin(7.*a)*v,-.317*v-.064*(1.-absf(sin(a))),-.065*cos(a)+.02*sin(9.*a+v*4.))
			p=p.lerp(hanging,falling)
		verts[grid[key]]=p
	if closed:
		# Keep the two marked sections of the hem inside the pinch as the
		# cloth shifts from the head to a hanging panel.
		for side in 2:
			var at=7 if side==0 else N-7
			var delta=actor.hands[side]-verts[cell(at,0)]
			var grip=smoothstep(.97,1.21,t)
			if side==1:grip*=1.-smoothstep(5.45,5.64,t)
			for k in 11:
				for j in range(-6,7):
					var w=exp(-.08*j*j-.044*k*k)
					verts[cell(at+j,k)]+=delta*grip*w
	for s in 2:
		sleeve(s)
		if not closed:hold_cuff(s)
	verts=root*verts
	if released>0.:
		for i in verts.size():
			var cut=pattern[i]
			hang(i,cut.x,cut.y,cut.z)
	if not closed:
		for k in buttons.size():
			var id=buttons[k]
			var a=verts[id]
			var delta=(verts[cell(1,BUTTON_ROWS[k])]-a).normalized()
			var up=(verts[cell(0,BUTTON_ROWS[k]+1)]-a).normalized()
			var front=up.cross(delta).normalized()
			var seat=a+delta*.010
			pearls[k][0].position=seat+front*.004
			pearls[k][1].position=seat+front*.011
			sew_loop(k,pearls[k][1].position)
	norms.fill(Vector3.ZERO)
	for k in range(0,idx.size(),3):
		var a=idx[k]
		var b=idx[k+1]
		var c=idx[k+2]
		var n=(verts[c]-verts[a]).cross(verts[b]-verts[a])
		norms[a]+=n
		norms[b]+=n
		norms[c]+=n
		if actor.testing and verts[a].distance_to(verts[b])>peak_edge:
			peak_edge=verts[a].distance_to(verts[b])
			peak_pair=Vector2i(a,b)
			peak_time=t
	for i in norms.size():
		if not verts[i].is_finite():finite=false
		norms[i]=norms[i].normalized() if norms[i].length_squared()>1e-16 else Vector3.UP
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=verts
	data[Mesh.ARRAY_NORMAL]=norms
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_COLOR]=ink
	data[Mesh.ARRAY_INDEX]=idx
	mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
