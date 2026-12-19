extends MeshInstance3D

enum State { RESTING, DRAWN, FALLING, STATIC }
const NX=65
const NZ=45
const MID=22
const DZ=.0355
const DT=1./30.
const GRAB=1.88
const RELEASE=5.20
const QUIET_TICKS=15
const EPS=.00048
var state=State.RESTING
var surface
var pos=PackedVector3Array()
var prev=PackedVector3Array()
var normal=PackedVector3Array()
var uv=PackedVector2Array()
var idx=PackedInt32Array()
var support=PackedFloat32Array()
var spread=.188
var center_z=-.036
var slant=0.
var front_x=.333
var anchors=[]
var grips=[]
var ticks=0
var uploads=0
var quiet=0
var last_motion=0.
var pin_error=0.
var sleep_time=-1.
var lift_clear=100.
var sample_clear=0
var frozen_mesh
var audit={}
var start_x=.333

func prepare(field):
	surface=field
	var mat=ShaderMaterial.new()
	mat.shader=preload("linen.gdshader")
	material_override=mat
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	pos.resize(NX*NZ)
	normal.resize(pos.size())
	support.resize(pos.size())
	for i in NX:
		for j in NZ:
			var k=i*NZ+j
			uv.append(Vector2(float(i)/(NX-1),float(j)/(NZ-1)))
			if i>0 and j>0:idx.append_array([k-NZ-1,k-1,k-NZ,k-NZ,k-1,k])
	anchors=[(NX-1)*NZ+MID-8,(NX-1)*NZ+MID+8]
	integrate([])
	smooth_height(5)
	prev=pos.duplicate()
	grips=[pos[anchors[0]],pos[anchors[1]]]
	refresh()

# Ordered strips feed the gathered length from the foot of the table.
# Horizontal springs guide the weave past the edge. Vertical motion is
# free above the patient and the finite hanging length of the sides.
func integrate(pins:Array):
	var held=state==State.DRAWN
	var initial=state==State.RESTING
	if held:
		front_x=(pins[0].x+pins[1].x)*.5
		spread=(pins[1].z-pins[0].z)*.5
		center_z=(pins[1].z+pins[0].z)*.5
		slant=(pins[1].x-pins[0].x)*.5
	var extension=clampf((front_x-start_x)/.638,0.,1.)
	var air=sin(extension*PI)
	var old=pos
	pos=pos.duplicate()
	for i in NX:
		var u=float(i)/(NX-1)
		var x=lerpf(-1.053,front_x,u)
		var slack=(1.-extension)*sin(u*PI)
		var span=lerpf(.219,spread,pow(u,5.))
		for j in NZ:
			var k=i*NZ+j
			var w=(j-MID)*DZ
			var n=absi(j-MID)
			var edge=smoothstep(8.,22.,n)
			var skirt=clampf((n-13.)/9.,0.,1.)
			var phase=39.*u+2.1*sin(11.*u+w)+4.*w
			var fold=.5*sin(phase)+.32*cos(62.*u+6.*w)+.18*sin(87.*u+w)
			var px=x-.125*edge*air*u*u+.011*sin(9.*u+13.*w)*slack+.013*edge*fold
			var z=span*minf(1.,n/8.)+(.363-span)*clampf((n-8.)/5.,0.,1.)
			if n==14:z=.405
			if n>14:z=.445+skirt*(.034+.055*fold)+air*.045*edge*u*u
			# Longer, oblique pleats displace the sides above and below the mattress.
			var drape=smoothstep(.153,.408,absf(w))
			var ripple=sin(30.*u+2.4*sin(7.*u)+6.*w+1.4*skirt)
			var pleat=.56*ripple+.32*sin(53.*u+7.*w+1.9*sin(11.*u))+.12*cos(18.*u-13.*w)
			z+=drape*(.021+.033*pleat)*smoothstep(10.,16.,n)
			z*=signf(w)
			z+=center_z*pow(u,4.)*(1.-smoothstep(8.,13.,n))
			px+=slant*clampf((j-MID)/8.,-1.,1.)*u*u
			px=clampf(px,-1.049,1.033)
			var p=pos[k]
			var vel=Vector3.ZERO
			if initial:
				p=Vector3(px,0.,z)
			else:
				vel=(p-prev[k]).limit_length(.045)
				p.x+=.35*vel.x+.53*(px-p.x)
				p.z+=.49*vel.z+.28*(z-p.z)
				# Broad center traps more air than the loose side hems.
				var drag=lerpf(.57,.31,edge) if state==State.FALLING else .075
				var gravity=9.81*DT*DT
				p.y+=vel.y*(1.-drag)-gravity*(1.-.60*drag)
				if state==State.FALLING and vel.y<-.014 and p.y<support[k]:
					p.y=support[k]-.23*vel.y
			var ridge=.038*slack*(.54+.46*sin(11.*u*PI+3.*w+sin(w*13.)))
			var base=.827-.0355*maxf(0.,n-13.)+(.004+.023*skirt)*fold
			if n<=14:
				var body:float=surface.surface(clampf(p.x,-.975,.969),p.z)
				base=maxf(base,body+.005*(1.+sin(51.*u+9.*w+sin(14.*w))))
				var tuck=sin(72.*u+11.*w+2.4*sin(14.*u-9.*w))
				base+=.017*pow(.5+.5*tuck,3.)*smoothstep(.045,.29,absf(w))*(1.-air*u)
				var crease=sin(54.*w+21.*u+3.7*sin(u*9.+w*4.))
				base+=.009*pow(.5+.5*crease,4.)*smoothstep(.035,.17,absf(w))
			base+=(.029+.013*skirt)*(.51+.49*pleat)*drape
			base+=ridge*(1.-.64*skirt)-1.03*maxf(0.,absf(p.x)-.966)
			if held:
				var alpha=clampf((j-14.)/16.,0.,1.)
				var y=lerpf(pins[0].y,pins[1].y,alpha)
				y-=(.026+.017*air)*sin(alpha*PI)+1.05*(1.-u)+.046*maxf(0.,n-8.)+.039*sin(phase+1.)*edge*u*air
				var run=1.-u
				var ray=absf(w)-.284
				var gather=sin(54.*ray+36.*run)+.54*cos(63.*ray-31.*run)
				y+=.020*gather*minf(1.,run*24.)*smoothstep(.04,.245,absf(w))
				y+=.009*air*sin(25.*w+9.*u)*sin(alpha*PI)
				base=maxf(base,y)
			support[k]=base
			p.y=maxf(base,p.y)
			pos[k]=p
	prev=old

func smooth_height(passes:int):
	# Damped membrane tension distributes the load to adjacent threads.
	for step in passes:
		var source=pos
		pos=pos.duplicate()
		for i in NX:
			for j in NZ:
				var k=i*NZ+j
				var p=source[k]
				var mean=(source[maxi(i-1,0)*NZ+j].y+source[mini(NX-1,i+1)*NZ+j].y+source[i*NZ+maxi(j-1,0)].y+source[i*NZ+mini(NZ-1,j+1)].y)*.25
				p.y=maxf(support[k],lerpf(p.y,mean,.65))
				pos[k]=p

func advance(t:float,pins:Array,testing:bool):
	if state==State.STATIC or t<GRAB:return
	state=State.DRAWN if t<RELEASE else State.FALLING
	ticks+=1
	integrate(pins)
	smooth_height(4)
	if state==State.DRAWN:
		for a in 2:pos[anchors[a]]=pins[a]
		for a in 2:
			pin_error=maxf(pin_error,pos[anchors[a]].distance_to(pins[a]))
		var front=pos[(NX-1)*NZ+MID]
		if front.x>.59 and front.x<.84:
			lift_clear=minf(lift_clear,front.y-surface.surface(front.x,front.z))
			sample_clear+=1
	last_motion=0.
	for k in pos.size():
		last_motion=maxf(last_motion,pos[k].distance_to(prev[k]))
	if state==State.FALLING:
		if last_motion<EPS:quiet+=1
		else:quiet=0
		if quiet>=QUIET_TICKS:
			state=State.STATIC
			sleep_time=t
	refresh()
	if state==State.STATIC:
		if testing:audit=surface.clearance(mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX],idx)
		print("SETTLED at ",sleep_time," solver ticks ",ticks," peak step mm ",last_motion*1000.," quiet ",quiet)
		frozen_mesh=mesh
		# Keep only the final render mesh. No solver state or body map is
		# retained by the sheet. Replay constructs a fresh cloth.
		surface=null
		pos.clear()
		prev.clear()
		support.clear()
		normal.clear()
		idx.clear()
		uv.clear()
		set_process(false)
		set_physics_process(false)

# Fair only the visible surface. Tension and sleep are measured on the
# simulation grid. Reproject the fairing against the posed character.
func finish_surface():
	var cloth=pos
	for step in 3:
		var src=cloth
		cloth=src.duplicate()
		for i in NX:
			for j in NZ:
				var k=i*NZ+j
				if state==State.DRAWN and k in anchors:continue
				var p=src[k]
				var dx=Vector3.ZERO
				var dz=Vector3.ZERO
				if i>0 and i<NX-1:dx=src[k-NZ]+src[k+NZ]-p*2.
				if j>0 and j<NZ-1:dz=src[k-1]+src[k+1]-p*2.
				p+=.153*(dx+dz)
				if step==2 and absf(p.z)<.35 and absf(p.x)<.966:
					p.y=maxf(p.y,surface.surface(p.x,p.z)-.005)
				cloth[k]=p
	return cloth

func refresh():
	var cloth=finish_surface()
	normal.fill(Vector3.ZERO)
	for k in range(0,idx.size(),3):
		var a=idx[k]
		var b=idx[k+1]
		var c=idx[k+2]
		var n=(cloth[c]-cloth[a]).cross(cloth[b]-cloth[a])
		normal[a]+=n
		normal[b]+=n
		normal[c]+=n
	for k in normal.size():normal[k]=normal[k].normalized()
	var ar=[]
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX]=cloth
	ar[Mesh.ARRAY_TEX_UV]=uv
	ar[Mesh.ARRAY_NORMAL]=normal
	ar[Mesh.ARRAY_INDEX]=idx
	var fresh=ArrayMesh.new()
	fresh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
	mesh=fresh
	uploads+=1
