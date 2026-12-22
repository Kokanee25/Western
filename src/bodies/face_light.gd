class_name FaceLight
extends RefCounted
## The light a MetaHuman's face gets back from what's round him (#2127 step 3, #2138): two small shadowless
## lights only people see (Layers.VIS_BODY), near his head, while he's near the camera. Neither is ever
## there without its source, and each is as strong as that source makes it:
##
## - **The fill**: what's before and below him gives back. A few lines from his eyes, ahead and down (LOOKS),
##   find the bar's top, the table, the floor or the ground; the lights that reach him (the lit lamps by
##   SightLight's clear lines, his room's windows by RoomLight's spots) and, outdoors, the sun and sky light
##   each spot, and it gives back its share (its albedo as drawn, RoomLight's). And you: near enough to talk
##   to him, your lit front does the same. It comes from low in front of him, so it's what gets under a
##   hat's brim. RoomLight's bounces stand under the lamps, a room's worth each; this is the last half metre
##   they're too coarse for.
## - **The rim**: a lit lamp or a window behind him, as you look at him, with a clear line to him: along its
##   own light, the edge it puts on his hat, cheek and shoulder brought up (`rim_gain`).
##
## (Tried with these and left out, #2127: contact shadows by a march through the frame's depth, on his nose,
## brow and collar. Under the bar's lamp, the doorway and the sun nothing showed at full strength: the
## lights' own shadow maps already draw them at the distance you talk at.)
##
## With every lamp out and no sky there's neither: a man in the dark is dark. FaceLife holds one a man and
## steps it (EyeCatch's twin); the face lab steps the same thing. Numbers: config/face_life.tres's `fill_*`,
## `rim_*` (FaceLifeTuning).

## The lights stand this far from his eyes (m), towards their source, and reach no further than his chest.
const STAND_OFF := 0.7
const REACH := 1.1
## The lines that find what's before him: [degrees round from his front, degrees down from level], this long
## (m). Spread, so the bright pool under a lamp on the bar counts wherever it stands, not one spot of wood.
const LOOKS := [[0.0, 55.0], [-30.0, 45.0], [30.0, 45.0], [-15.0, 30.0], [15.0, 30.0], [-55.0, 30.0], [55.0, 30.0]]
const LOOK_REACH := 3.6
## The judge's before (after the `--`): no light of his own.
static var enabled := not ("--mh-face-light=off" in OS.get_cmdline_user_args())

var tuning: FaceLifeTuning
var fill: OmniLight3D
var rim: OmniLight3D
## The lab's own lights that stand for a room's windows (its doorway): counted with them.
var more: Array[Light3D] = []
## Whose turn it is to look (one man a tick, so a full bar's looks never land in one frame).
static var _turn := -1
static var _turn_of := 0
var _look_in := -2000.0   # (under -1000: found and lit at once, not eased in)
## What was found last: {way, colour, strength} from his eyes, or {} for none; the lights ease to them.
var _fill_want := {}
var _rim_want := {}
var _fill_now := {}
var _rim_now := {}
## What was before him at his last look, kept while he stays put (SPOTS_KEPT looks at most): [the way, where,
## the surface's normal, what share it gives back] each.
const SPOTS_KEPT := 4
var _spots := []
var _spots_eyes := Vector3.INF
var _spots_flat := Vector3.ZERO
var _spots_left := 0
var _settled := false   # both lights as wanted: only his head's moving them


## Each tick he's near the camera: `eyes` his eyes' middle, `front` the way his face points.
func step(body: HumanBody, eyes: Vector3, front: Vector3, camera_at: Vector3, delta: float) -> void:
	var d := eyes.distance_to(camera_at)
	if not enabled or d > tuning.fill_near:
		rest()
		return
	_look_in -= delta
	if _look_in <= 0.0 and _my_turn():
		var first := _look_in < -1000.0
		_look_in = tuning.fill_every
		_settled = false
		var lights := lights_on(body, eyes)
		_fill_want = fill_for(body, eyes, front, camera_at, lights)
		_rim_want = rim_for(eyes, camera_at, lights)
		if first:
			_fill_now = _fill_want
			_rim_now = _rim_want
	if not _settled:
		var k := 1.0 - exp(-delta / maxf(tuning.fill_ease, 0.001))
		_fill_now = _eased(_fill_now, _fill_want, k)
		_rim_now = _eased(_rim_now, _rim_want, k)
		_settled = _there(_fill_now, _fill_want) and _there(_rim_now, _rim_want)
	# Eased out over the last of its distance, so it never pops in.
	var fade := 1.0 - smoothstep(tuning.fill_near * 0.7, tuning.fill_near, d)
	fill = _put(fill, &"FaceFill", body, eyes, _fill_now, fade, tuning.fill_specular)
	rim = _put(rim, &"FaceRim", body, eyes, _rim_now, fade, tuning.rim_specular)


## None now (out of reach, dead); found afresh when he's next near.
func rest() -> void:
	for l: OmniLight3D in [fill, rim]:
		if l:
			l.visible = false
	_look_in = -2000.0
	_spots_left = 0
	_settled = false
	_fill_now = {}
	_rim_now = {}


func _my_turn() -> bool:
	var tick := Engine.get_physics_frames()
	if _turn == tick and _turn_of != get_instance_id():
		return false
	_turn = tick
	_turn_of = get_instance_id()
	return true


static func make(named: StringName) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = named
	l.light_cull_mask = Layers.VIS_BODY
	l.omni_range = REACH
	l.omni_attenuation = 0.0   # its strength is worked out at his face already
	l.shadow_enabled = false
	l.light_bake_mode = Light3D.BAKE_DISABLED
	l.light_volumetric_fog_energy = 0.0
	l.top_level = true
	return l


func _put(l: OmniLight3D, named: StringName, body: Node3D, eyes: Vector3, at: Dictionary, fade: float, shine: float) -> OmniLight3D:
	var on: bool = not at.is_empty() and float(at.strength) * fade > 0.002
	if not on:
		if l:
			l.visible = false
		return l
	if l == null:
		l = make(named)
		body.add_child(l)
	l.global_position = eyes + (at.way as Vector3) * STAND_OFF
	# (at his face: the engine's window over its short reach taken back out)
	var energy := float(at.strength) * fade / RoomLight.omni_window(STAND_OFF, REACH)
	if not l.visible or absf(l.light_energy - energy) > 0.001 or not _settled:
		l.visible = true
		l.light_color = at.colour
		l.light_energy = energy
		l.light_specular = shine
	return l


## Is `now` as near `want` as anyone could see?
static func _there(now: Dictionary, want: Dictionary) -> bool:
	if now.is_empty() or want.is_empty():
		return now.is_empty() and want.is_empty()
	return absf(float(now.strength) - float(want.strength)) < 0.002 and (now.way as Vector3).dot(want.way) > 0.9999


## `now` a step (`k`) nearer `want`: a light with nothing to come from dies where it is.
static func _eased(now: Dictionary, want: Dictionary, k: float) -> Dictionary:
	if want.is_empty():
		if now.is_empty() or float(now.strength) < 0.002:
			return {}
		return {"way": now.way, "colour": now.colour, "strength": lerpf(now.strength, 0.0, k)}
	if now.is_empty():
		return {"way": want.way, "colour": want.colour, "strength": float(want.strength) * k}
	var way := (now.way as Vector3).lerp(want.way, k)
	return {"way": (way if way.length() > 0.05 else want.way as Vector3).normalized(),
			"colour": (now.colour as Color).lerp(want.colour, k), "strength": lerpf(now.strength, want.strength, k)}


## The lights that reach him along a clear line: the lit lamps (SightLight's) and his room's windows
## (RoomLight's spots, by day the sky's and by night the moon's).
func lights_on(body: HumanBody, eyes: Vector3) -> Array[Light3D]:
	var out: Array[Light3D] = []
	for n: Variant in SightLight.reaching(body).lamps:
		if is_instance_valid(n) and (n as OilLamp).shines():
			out.append((n as OilLamp)._light)
	for w: Light3D in RoomLight.windows_at(body.get_tree(), eyes) + more:
		if w.is_visible_in_tree() and light_at(w, eyes) > tuning.fill_least \
				and Sight.clear(World.space(body), eyes, w.global_position, [], 0.3):
			out.append(w)
	return out


## What the surface before him and the man he faces give back at his face: {way (from his eyes), colour,
## strength}, or {} for none.
func fill_for(body: HumanBody, eyes: Vector3, front: Vector3, you_at: Vector3, lights: Array[Light3D]) -> Dictionary:
	var sky := float(SightLight.reaching(body).sky)
	var flat := Vector3(front.x, 0.0, front.z).normalized()
	var parts := []   # [the way it comes from, its light (a colour, unscaled)]
	for spot: Array in _spots_before(body, eyes, flat):
		var got := light_on(spot[1], spot[2], lights) + _day_on(body, spot[1], spot[2], sky)
		parts.append([spot[0], got * (spot[3] as Color) * tuning.fill_gain / LOOKS.size()])
	# You, talking to him: your front, lit by the same lights, as big at his face as a man is at that distance.
	var to_you := you_at - eyes
	if to_you.length() < tuning.fill_you_near and to_you.normalized().dot(front) > 0.5:
		var share := minf(tuning.fill_you_area / (PI * maxf(to_you.length_squared(), 0.25)), 0.5)
		var n := -to_you.normalized()
		var on_you := light_on(you_at, n, lights) + _day_on(body, you_at, n, sky)
		parts.append([to_you, on_you * tuning.fill_you_colour * share * tuning.fill_gain])
	var sum := Color(0, 0, 0)
	var way := Vector3.ZERO
	for p: Array in parts:
		sum += p[1]
		way += (p[0] as Vector3).normalized() * (p[1] as Color).get_luminance()
	sum = sum.lerp(Color.WHITE * sum.get_luminance(), tuning.fill_neutral)
	var most := maxf(sum.r, maxf(sum.g, sum.b))
	if most < tuning.fill_least:
		return {}
	# A broad source: held from coming up at him like a footlight.
	var dir := EyeCatch.way(eyes, eyes + way, front, tuning.fill_drop_max)
	return {"way": dir, "colour": Color(sum.r / most, sum.g / most, sum.b / most), "strength": minf(most, tuning.fill_most)}


## The surfaces before him (LOOKS): the lines cast again only when he's moved or turned, or after a while.
func _spots_before(body: HumanBody, eyes: Vector3, flat: Vector3) -> Array:
	_spots_left -= 1
	if _spots_left > 0 and eyes.distance_to(_spots_eyes) < 0.06 and flat.dot(_spots_flat) > 0.98:
		return _spots
	_spots = []
	_spots_eyes = eyes
	_spots_flat = flat
	_spots_left = SPOTS_KEPT
	var space := World.space(body)
	for look: Array in LOOKS:
		var down := deg_to_rad(look[1])
		var to := flat.rotated(Vector3.UP, deg_to_rad(look[0])) * cos(down) + Vector3.DOWN * sin(down)
		var hit := Sight.ray(space, eyes, eyes + to * LOOK_REACH, Layers.WORLD)
		if hit.is_empty():
			continue
		var n: Vector3 = hit.normal
		var what := instance_from_id(PhysicsServer3D.body_get_object_instance_id(hit.rid)) if (hit.rid as RID).is_valid() else null
		_spots.append([to, hit.position, n, _given_back(RoomLight.drawn_albedo(what, n))])
	return _spots


## The strongest light behind him as `camera_at` looks at him: {way, colour, strength}, or {} for none.
func rim_for(eyes: Vector3, camera_at: Vector3, lights: Array[Light3D]) -> Dictionary:
	var best := {}
	var most := tuning.fill_least
	var view := (camera_at - eyes).normalized()
	for l: Light3D in lights:
		var way := (l.global_position - eyes).normalized()
		var behind := smoothstep(tuning.rim_behind, tuning.rim_behind + 0.3, -way.dot(view))
		var e := light_at(l, eyes) * behind * tuning.rim_gain
		if e > most:
			most = e
			best = {"way": way, "colour": l.light_color, "strength": minf(e, tuning.rim_most)}
	return best


## A lamp's or window's light at `at`, as it's drawn now (its flicker, RealLook's hung lamps): the
## engine's own omni and spot falloff.
static func light_at(l: Light3D, at: Vector3) -> float:
	var to := at - l.global_position
	var d := maxf(to.length(), 0.3)
	if l is OmniLight3D:
		return l.light_energy * RoomLight.omni_falloff(d, (l as OmniLight3D).omni_range, (l as OmniLight3D).omni_attenuation)
	var s := l as SpotLight3D
	if s == null:
		return 0.0
	var edge := cos(deg_to_rad(s.spot_angle))
	var off := maxf((-s.global_basis.z.normalized()).dot(to.normalized()), edge)
	var cone := 1.0 - pow(maxf((1.0 - off) / maxf(1.0 - edge, 0.0001), 0.0001), s.spot_angle_attenuation)
	return l.light_energy * RoomLight.omni_falloff(d, s.spot_range, s.spot_attenuation) * cone


## The lights' light landing on a surface at `at` facing `n`.
static func light_on(at: Vector3, n: Vector3, lights: Array[Light3D]) -> Color:
	var sum := Color(0, 0, 0)
	for l in lights:
		sum += l.light_color * light_at(l, at) * maxf((l.global_position - at).normalized().dot(n), 0.0)
	return sum


## The sun, if it's up and nothing solid stands between it and `at`; else null.
func _sun_on(body: Node3D, at: Vector3) -> DirectionalLight3D:
	var clock := body.get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	var sun := clock.sun if clock else null
	if sun == null or not sun.is_visible_in_tree() or sun.light_energy <= 0.0:
		return null
	return sun if Sight.cast(World.space(body), at, at + sun.global_basis.z.normalized() * 60.0, Layers.WORLD) >= 1.0 else null


## The sun and sky's on a surface at `at` facing `n`: the sun if it reaches it, the sky by the share of it
## he can see (his own, SightLight's).
func _day_on(body: Node3D, at: Vector3, n: Vector3, sky: float) -> Color:
	var clock := body.get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	if clock == null:
		return Color(0, 0, 0)
	var sum := tuning.catch_sky_colour * sky * clock.get_daylight() * tuning.fill_sky
	var sun := _sun_on(body, at + n * 0.03)
	if sun:
		sum += sun.light_color * sun.light_energy * maxf(sun.global_basis.z.normalized().dot(n), 0.0)
	return sum


## What a surface of `albedo` (linear) gives back: its lightness as RoomLight's bounces take it (the sRGB
## luminance, brighter than the physics: art's), its hue by `fill_tint`.
func _given_back(albedo: Color) -> Color:
	var hue := albedo / maxf(maxf(albedo.r, albedo.g), maxf(albedo.b, 0.001))
	return Color.WHITE.lerp(Color(hue.r, hue.g, hue.b), tuning.fill_tint) * albedo.linear_to_srgb().get_luminance()
