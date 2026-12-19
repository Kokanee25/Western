extends RefCounted

# Choreography runs on the original routine clock. The face and grasp
# use elapsed time, so they keep moving when the cuff comes to a stop.
const BRAKE = 3.30
const CATCH = 3.40
const HOLD = .10
const EXTRA = .30
const MORPHS = ["blink_l","blink_r","brows_up","smile","smile_r","squint",
		"look_left","look_right","look_down","look_up","lips_apart"]
var face: MeshInstance3D
var shapes = {}

func bind(mesh):
	face = mesh
	for tag in MORPHS:
		var idx = face.find_blend_shape_by_name(tag)
		if idx >= 0: shapes[tag] = idx
	print("Face controls ",shapes.keys())

func action(now):
	var ramp = 2.*(CATCH-BRAKE)
	var x = now-BRAKE
	if x <= 0.: return now
	if x < ramp: return now-x*x/(2.*ramp)
	x -= ramp+HOLD
	if x <= 0.: return CATCH
	if x < ramp: return CATCH+x*x/(2.*ramp)
	return now-EXTRA

func cue(t,a,b,c,d):
	return smoothstep(a,b,t)-smoothstep(c,d,t)

func press(now):
	return cue(now,3.305,3.535,3.565,3.795)

func glance(now):
	return cue(now,2.50,3.19,4.54,5.05)

func flick(t):
	return cue(t,4.54,4.92,5.03,5.62)

func shape(tag,value):
	if shapes.has(tag):
		face.set_blend_shape_value(shapes[tag],clampf(value,0.,1.))

func lids(now):
	var value = 0.
	for onset in [.68,2.49,4.91,6.26,8.76,11.06,12.61,14.64]:
		var t = now-onset
		value += cue(t,0.,.062,.08,.187)
	return value

func expression(now,t):
	if not face: return
	# The eyes get to the audience before the chin comes up. Hold the
	# gaze across the catch and let the smile settle after the toss.
	var watch = cue(now,.61,1.02,2.49,2.69)
	var trace = cue(now,4.83,5.05,5.45,5.96)
	var stocking = cue(t,6.31,7.34,11.85,12.48)
	var smile = cue(now,2.84,3.87,5.01,6.48)
	var encore = cue(t,11.64,12.47,13.49,14.26)
	var audience = cue(now,2.49,2.68,4.84,5.06)
	var side = .24*watch-.35*trace-.12*stocking-.035*audience
	var vertical = -.055*audience-.46*watch-.37*stocking-.23*trace
	shape("look_left",maxf(0.,side))
	shape("look_right",maxf(0.,-side))
	shape("look_up",maxf(0.,vertical))
	shape("look_down",maxf(0.,-vertical))
	shape("blink_l",lids(now))
	shape("blink_r",lids(now-.009))
	shape("brows_up",.06+.33*cue(now,2.52,3.01,3.32,3.90)+.14*encore)
	shape("smile",.09+.54*smile+.34*encore+.19*cue(t,14.66,15.29,15.37,15.66))
	shape("smile_r",.26*cue(now,2.70,3.20,3.70,4.35))
	shape("squint",.13*smile+.07*encore)
	shape("lips_apart",.055+.13*cue(now,1.08,2.,2.36,2.90)+.1*trace)

func head_rotation(now,t,look,glance_angle,bow):
	var address = glance(now)
	var follow = cue(t,4.66,5.19,5.49,6.21)
	var yaw = lerpf(glance_angle,.012,address)-.24*follow
	var tilt = -.39*look-.03-.245*bow
	tilt = lerpf(tilt,.012,address)-.12*follow
	var roll = .09*sin(1.41*t)+.20*address-.095*cue(now,3.61,4.2,4.43,4.96)
	return Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,tilt)*Basis(Vector3.BACK,roll)
