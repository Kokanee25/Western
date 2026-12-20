extends RefCounted
## `try doorkick on` (#2091): part of ChatGPT's "Door Kick 08" (the Studio's `experiment/door-kick`,
## DoorKick/DoorKick08/plant.gd; made by ChatGPT), ported: its numbers and method kept, its capture, trailer
## cameras and measurements' printing left out. A layer over the game's own DoorKick (which still
## decides the hold, the bar's snap and the way in); driven by TryDoorKick (`g`).

# Plant the ball of the support foot in world space during a standing kick.
# Raise the heel about that contact. Solve hip, knee and ankle as two links.
var foot
var anchor
var anchor_basis
var max_drift=0.
var max_heel=0.
var anchors=0
var shift=0.
var toe=Vector3(0,-.9,-.151)
var last_tick=-1
var kicking=false
var enabled=false
var phase=0.
var old_tuning

func setup(g):
	foot=g.p.body.legs[0]
	foot.set_process(false)
	old_tuning=g.p.shove.tuning
	var tune=g.p.shove.tuning.duplicate()
	tune.kick_windup=.55
	tune.kick_hit_at=.73
	tune.kick_time=1.39
	tune.kick_recover=.38
	tune.kick_rechamber=.335
	tune.kick_recoil_time=.094
	tune.windup_back=.165
	tune.windup_up=-.064
	tune.lunge_dip=.072
	tune.contact_sink=1.04
	g.p.shove.tuning=tune

func step(g):
	var tick=Engine.get_physics_frames()
	if tick==last_tick:return
	last_tick=tick
	var p=g.p
	foot.pose()
	if p.shove.move!=&"kick":
		kicking=false
		shift=0.
		return
	if not kicking:
		kicking=true
		enabled=p.get_horizontal_speed()<.25 and p.is_on_floor() and not p.is_crawling
		if enabled:
			anchor=foot.global_transform*toe
			anchor_basis=foot.global_basis
			anchors+=1
	if not enabled:return
	if foot.global_position.distance_to(anchor)>.995 or p.get_horizontal_speed()>1.55:
		enabled=false
		return
	var t=p.shove.t
	var recover=1.-smoothstep(.94,1.39,t)
	shift=smoothstep(.0,.44,t)*recover
	var drive=smoothstep(.5,.73,t)*(1.-smoothstep(.78,1.07,t))
	var load_leg=smoothstep(0.,.38,t)*(1.-smoothstep(.45,.73,t))
	var sink=shift*(.023+.021*smoothstep(.77,.96,t))+.077*load_leg
	var hips=p.body._hips
	hips.position+=Vector3(-.079*shift,-sink,.046*load_leg-.039*drive)
	# Give the lagging foot time to plant again as the player recovers.
	var end=foot.global_transform*toe
	var release=smoothstep(1.06,1.39,t)
	var target=anchor.lerp(end,release)
	var roll=Basis(Vector3.RIGHT,-.335*drive)
	var ankle0=foot._rests[2].origin
	var ankle=target+anchor_basis*roll*(ankle0-toe)
	var goal=foot.to_local(ankle)
	var upper=foot._rests[1].origin
	var lower=ankle0-upper
	var axis=goal.normalized()
	var a=upper.length()
	var b=lower.length()
	var d=clampf(goal.length(),absf(a-b)+.0001,a+b-.0001)
	var mid=(a*a-b*b+d*d)/(2.*d)
	var side=Vector3(-.22,0.,-1.)
	var pole=(side-axis*side.dot(axis)).normalized()
	var knee=axis*mid+pole*sqrt(maxf(0.,a*a-mid*mid))
	var thigh=Basis(Quaternion(upper.normalized(),knee.normalized()))
	var shin=Basis(Quaternion(lower.normalized(),(goal-knee).normalized()))
	var orient=foot.global_basis.inverse()*anchor_basis*roll
	foot._skel.set_bone_pose(0,Transform3D(thigh*foot._rests[0].basis,Vector3.ZERO))
	foot._skel.set_bone_pose(1,Transform3D(shin*foot._rests[1].basis,knee))
	foot._skel.set_bone_pose(2,Transform3D(orient*foot._rests[2].basis,goal))
	var posed=foot.global_transform*foot._skel.get_bone_global_pose(2)*foot._rests[2].affine_inverse()
	if release==0.:max_drift=maxf(max_drift,(posed*toe).distance_to(anchor))
	max_heel=maxf(max_heel,(posed*Vector3(0,-.9,.039)).y-target.y)


func restore(g):
	if is_instance_valid(foot):foot.set_process(true)
	if is_instance_valid(g.p) and old_tuning!=null:g.p.shove.tuning=old_tuning
