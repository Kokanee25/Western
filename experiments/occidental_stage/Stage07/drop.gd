extends RefCounted
const N=18
var pos=PackedVector3Array()
var prev=PackedVector3Array()
var length_m=.22
var free=false
var sleeping=false
var elapsed=0.
var still=0.
var rest=0.
var floor_y=.018
var peak_step=0.
var error_max=0.
var frames=0
var release_step=0.
var obstacles=[]
func reset():
	pos.clear()
	prev.clear()
	sleeping=false
	free=false
	peak_step=0.
	error_max=0.
	release_step=0.
	elapsed=0.
	still=0.
	rest=0.
	frames=0

func seed(grip,end,velocity):
	for i in N+1:
		var p=grip.lerp(end,float(i)/N)
		pos.append(p)
		prev.append(p-velocity/60.)
	length_m=grip.distance_to(end)

func step(dt,grip,toss,velocity,goal):
	if sleeping:return
	elapsed+=dt
	var old=pos.duplicate()
	if toss and not free:
		free=true
		for i in N+1:
			var v=(pos[i]-prev[i])/dt
			prev[i]=pos[i]-v.lerp(velocity,lerpf(.94,.31,float(i)/N))*dt
	var extent=lerpf(length_m,goal,smoothstep(.0,.55,elapsed))
	var seg=extent/N
	var speed=0.
	for i in N+1:
		var dv=(pos[i]-prev[i]).limit_length(dt*4.6)
		prev[i]=pos[i]
		pos[i]+=dv*exp(-dt*(2.2 if free else 3.8))+Vector3.DOWN*9.81*dt*dt
	for k in 14:
		if not free:pos[0]=grip
		for j in N:
			var i=j if k%2==0 else N-1-j
			var d=pos[i+1]-pos[i]
			var l=d.length()
			if l<.000001:continue
			var c=d*((l-seg)/l)
			var a=i==0 and not free
			if not a:pos[i]+=c*.5
			pos[i+1]-=c*(1. if a else .5)
		for i in range(1,N):
			var d=(pos[i+1]+pos[i-1])*.5-pos[i]
			if d.length_squared()>seg*seg*.008:
				pos[i]+=d*.085
		if k%3==0 or k==13:
			for i in range(1 if not free else 0,N+1):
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
	# Spread the correction at the hand attachment over adjacent folds.
	for i in range(1,5):
		var weight=1.-i/5.
		if not free:pos[i]+=(grip-pos[0])*weight
	if not free:pos[0]=grip
	for i in N+1:
		var ds=pos[i].distance_to(old[i])
		speed=maxf(speed,ds/dt)
		if frames==0 and i==N:release_step=ds
		if frames>0:peak_step=maxf(peak_step,ds)
		if i>0:
			error_max=maxf(error_max,pos[i].distance_to(pos[i-1])-seg)
	frames+=1
	if free:
		still=still+dt if speed<.045 else 0.
		if still>.26:
			sleeping=true
			rest=elapsed
