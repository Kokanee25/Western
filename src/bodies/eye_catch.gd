class_name EyeCatch
extends RefCounted
## The catchlight in a man's eyes (#2127 step 2): a small light only a MetaHuman's eyes see
## (Layers.VIS_EYES), so a face near the camera has a live eye under a hat's brim and his skin never
## changes. It isn't a dot painted on: it stands where the strongest light that really reaches him does
## (a lit lamp with a clear line to him, SightLight's; by day the sky he can see), in its colour and by
## its strength at his face, only brought down under the brim's edge (`rise_max`). With nothing lighting
## him from the front there's none: a man in the dark has dark eyes.
##
## FaceLife holds one a man and steps it while he's near the camera; past `near` he has no light at all.
## The face lab puts its own with `place`. Numbers: config/face_life.tres's `catch_*` (FaceLifeTuning).

## The light stands this far from his eyes (m), towards its source, and reaches no further than them.
const STAND_OFF := 0.45
const REACH := 0.62

var tuning: FaceLifeTuning
var light: OmniLight3D
var _source := {}      # {at: Vector3 (INF: the sky's way), colour, strength}
var _look_in := 0.0


## Each tick he's near the camera: `eyes` his eyes' middle, `front` the way his face points.
func step(body: HumanBody, eyes: Vector3, front: Vector3, camera_at: Vector3, delta: float) -> void:
	if tuning.catch_gain <= 0.0 or eyes.distance_to(camera_at) > tuning.catch_near:
		rest()
		return
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = tuning.catch_every
		_source = source_for(body, eyes, front)
	if _source.is_empty():
		rest()
		return
	if light == null:
		light = make()
		body.add_child(light)
	# Eased out over the last of its distance, so it never pops in.
	var fade := 1.0 - smoothstep(tuning.catch_near * 0.7, tuning.catch_near, eyes.distance_to(camera_at))
	place(light, eyes, _source.at, front, _source.colour, _source.strength * fade, tuning)


## None now (out of reach, dead, or nothing lighting him).
func rest() -> void:
	if light:
		light.visible = false
	_look_in = 0.0


static func make() -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = "Catchlight"
	l.light_cull_mask = Layers.VIS_EYES
	l.omni_range = REACH
	l.omni_attenuation = 0.0   # its strength is worked out at his eyes already
	l.shadow_enabled = false
	l.light_bake_mode = Light3D.BAKE_DISABLED
	l.light_volumetric_fog_energy = 0.0
	l.top_level = true
	return l


## `l` set for his eyes: STAND_OFF from them towards `at`, no higher than the brim lets in.
static func place(l: OmniLight3D, eyes: Vector3, at: Vector3, front: Vector3, colour: Color, strength: float, tn: FaceLifeTuning) -> void:
	l.visible = strength > 0.0
	if not l.visible:
		return
	l.global_position = eyes + way(eyes, at, front, tn.catch_rise_max) * STAND_OFF
	# (at his eyes: the engine's window over its short reach taken back out)
	var energy := minf(strength, tn.catch_most) * tn.catch_gain / RoomLight.omni_window(STAND_OFF, REACH)
	if not (is_equal_approx(l.light_energy, energy) and l.light_color.is_equal_approx(colour) and is_equal_approx(l.light_specular, tn.catch_specular)):   # (sent only when it changes)
		l.light_color = colour
		l.light_energy = energy
		l.light_specular = tn.catch_specular


## From his eyes to `at`, brought down to `rise_max` degrees over level (up under a brim nothing shows).
static func way(eyes: Vector3, at: Vector3, front: Vector3, rise_max: float) -> Vector3:
	var d := (at - eyes).normalized()
	var flat := Vector3(d.x, 0.0, d.z)
	if flat.length() < 0.05:
		flat = Vector3(front.x, 0.0, front.z)   # straight overhead: the way he faces
	var rise := clampf(asin(clampf(d.y, -1.0, 1.0)), deg_to_rad(-rise_max), deg_to_rad(rise_max))
	return (flat.normalized() * cos(rise) + Vector3.UP * sin(rise)).normalized()


## The strongest light reaching him from in front: {at, colour, strength}, or {} for none.
func source_for(body: HumanBody, eyes: Vector3, front: Vector3) -> Dictionary:
	var best := {}
	var most := tuning.catch_least
	var lit := SightLight.reaching(body)
	for n: Variant in lit.lamps:
		if not is_instance_valid(n):
			continue
		var lamp := n as OilLamp
		if not lamp.shines():
			continue
		var to := lamp.light_position() - eyes
		if way(eyes, lamp.light_position(), front, tuning.catch_rise_max).dot(front) < tuning.catch_front:
			continue
		var e := lamp.energy * RoomLight.omni_window(to.length(), lamp.light_range) * pow(maxf(to.length(), 0.5), -lamp.attenuation)
		if e > most:
			most = e
			best = {"at": lamp.light_position(), "colour": lamp.colour, "strength": e}
	var clock := body.get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	if clock:
		var day := float(lit.sky) * clock.get_daylight() * tuning.catch_sky
		if day > most:
			# The bright low sky ahead of him, a little to one side (a pair of eyes dead centre reads glassy).
			var side := front.rotated(Vector3.UP, deg_to_rad(25.0))
			best = {"at": eyes + side * 10.0 + Vector3.UP * 3.0, "colour": tuning.catch_sky_colour, "strength": day}
	return best
