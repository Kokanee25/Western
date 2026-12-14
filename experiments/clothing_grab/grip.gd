extends RefCounted
## Coordinates supplied to step() are world metres. No node or skeleton ownership.
signal transition(event: StringName)
var phase := "idle"
var owner_id := 0
var age := 0.0
var amount := 0.0
var pull := Vector3.ZERO
var applied := Vector3.ZERO
var residual := Vector3.ZERO
var velocity := Vector3.ZERO
var frame := Transform3D.IDENTITY
var region: Dictionary
var material: Dictionary
var edge_t := Vector2.ZERO
var start_amount := 0.0
var start_pull := Vector3.ZERO
var reason := ""

static func ramp(x: float) -> float:
	return smoothstep(0.0,1.0,x)

func bind(r: Dictionary, mat: Dictionary, rest: PackedVector3Array) -> bool:
	if phase != "idle":
		return false
	region = r
	material = mat
	var a: Dictionary = r.anchor
	var p: Vector3 = rest[a.corners[0]]
	var u := rest[a.corners[1]]-p
	var v := rest[a.corners[2]]-p
	var t := Vector3(a.tangent[0],a.tangent[1],a.tangent[2])
	var n := u.cross(v)
	if n.length_squared() < 1e-20:
		return false
	edge_t = Vector2(t.cross(v).dot(n),u.cross(t).dot(n))/n.length_squared()
	return sample_frame(rest)

func sample_frame(pos: PackedVector3Array) -> bool:
	var c: Array = region.anchor.corners
	var w: Array = region.anchor.bary
	var a := pos[c[0]]
	var b := pos[c[1]]
	var d := pos[c[2]]
	var n := (b-a).cross(d-a)
	var t := (b-a)*edge_t.x+(d-a)*edge_t.y
	if n.length_squared()<1e-20 or t.length_squared()<1e-12:
		return false
	n = n.normalized()
	t = t.normalized()
	frame = Transform3D(Basis(t,n.cross(t),n),a*float(w[0])+b*float(w[1])+d*float(w[2]))
	return true

func begin(token: int, shoulder: Vector3, visible: bool, lod: int) -> bool:
	if token==0 or phase!="idle" or region.is_empty() or not visible or lod!=0:
		return false
	if shoulder.distance_to(frame.origin)>float(region.reach_m):
		return false
	owner_id=token
	phase="reach"
	reason=""
	age=0
	return true

func release(why: String="opened") -> void:
	if phase in ["open","recover","idle"]:
		return
	start_amount=amount
	start_pull=pull
	age=0
	phase="open"
	reason=why
	transition.emit(&"released")

func cancel(why: String) -> void:
	if phase=="idle":
		return
	var held := phase!="open" and phase!="recover"
	reason=why
	phase="idle"
	owner_id=0
	age=0
	amount=0
	pull=Vector3.ZERO
	applied=pull
	residual=pull
	velocity=pull
	if held:
		transition.emit(&"released")
	transition.emit(&"recovered")

func step(dt: float, token: int, request: Vector3, closure: float=1.0) -> void:
	if phase=="idle":
		return
	if token!=owner_id or not request.is_finite():
		cancel("invalid_owner_or_target")
		return
	age+=dt
	match phase:
		"reach":
			if age>=0.8:
				phase="contact"
				age=0
				transition.emit(&"contact")
		"contact":
			if age>=0.14:
				phase="close"
				age=0
		"close","hold":
			amount=move_toward(amount,clampf(closure,0,1)*ramp(age/0.65),dt*3.0)
			if phase=="close" and amount>=0.995:
				phase="hold"
				transition.emit(&"held")
			var limit: float=region.max_pull_m
			var goal:=request.limit_length(limit)*amount
			residual=request-goal
			var remaining:=dt
			var omega:=lerpf(15,32,material.stiffness)
			while remaining>0:
				var h:=minf(remaining,1.0/240)
				velocity+=((goal-pull)*omega*omega-velocity*2.0*omega*float(material.damping_ratio))*h
				pull=(pull+velocity*h).limit_length(limit)
				remaining-=h
		"open":
			var k:=ramp(age/0.35)
			amount=start_amount*(1-0.78*k)
			pull=start_pull*(1-0.86*k)
			velocity=Vector3.ZERO
			residual=Vector3.ZERO
			if k>=1:
				phase="recover"
				age=0
		"recover":
			var k:=ramp(age/(2.0*float(material.recovery_s)))
			amount=start_amount*0.22*(1-k)
			pull=start_pull*0.14*(1-k)
			if k>=1:
				cancel(reason)
	applied=pull

## Optional bridge for an already built Western HeldHand. Calibrate root/thumb per model.
## Supply a world-space wrist pose at each tick. No retargeting of camera-space viewmodels.
func pose_hand(hand: Node3D, root: Transform3D, pad: Vector3, thumb_degrees: Vector3) -> void:
	hand.global_transform=root
	for f in ["index","middle","ring","little"]:
		hand.call("grasp",f,lerpf(8.0,72.0,amount))
	hand.call("thumb_pose",thumb_degrees,amount*24,amount*28)
	var spot: Vector3=hand.call("pad_in","index",Transform3D.IDENTITY)
	hand.global_position+=pad-spot
