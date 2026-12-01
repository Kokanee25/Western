extends TestCase
## Down the sights (#1359): every gun aimed lines its sights on the eye's centre (the rear notch and
## the front blade both on it, so the gun points where you look), and the shot goes where they point
## at 5, 15 and 30 m, sober and with drink in you (its sway moves the sights and the shot together).
## Run with the painted arms' holds and with the MetaHuman's (`HeldHand.metahuman_holds`: CI has no
## private hands, and his holds alone had turned the Colt 6.5° and the rifle 3° off the line, unseen).

## How far off the centre a sight may sit, held steady (degrees: a hair, not a lean).
const ON_CENTRE := 0.25
## How far the shot may land off the sights' line at a range (degrees): within the Colt's aimed spread
## (0.35°), which also covers the zero's rise (the ball is drawn straight, without its drop, so past
## the 25-yard zero it reads a little high).
const ON_SIGHTS := 0.35
const GUNS := ["Gun", "Rifle", "Shotgun"]

var street: Node3D
var player: Player
## [the sight line (eye, front sight, camera basis) as the shot's frame began, origin, direction]
## for each shot: the line before that frame's kick moves the view and the gun with it.
var shots: Array = []
var _w: WeaponViewmodel
var _line: Array = []


func before_each() -> void:
	shots.clear()
	Events.shot_fired.connect(_on_shot)
	get_tree().physics_frame.connect(_track)


func after_each() -> void:
	for a in [&"fire", &"aim", &"cock"]:
		Input.action_release(a)
	Events.shot_fired.disconnect(_on_shot)
	get_tree().physics_frame.disconnect(_track)
	HeldHand.metahuman_holds = false
	HeldHand.use_private = not OS.get_cmdline_user_args().has("--painted-arms")
	HeldHand.reset()
	if street:
		street.queue_free()
		street = null
	await physics_frames(2)


func _street(metahuman: bool) -> void:
	if street:
		street.queue_free()
		await physics_frames(2)
	# Whichever arms are on disk, the holds asked for (the private file isn't in CI).
	HeldHand.use_private = false
	HeldHand.metahuman_holds = metahuman
	HeldHand.reset()
	street = load("res://scenes/test_street.tscn").instantiate()
	add_child(street)
	player = street.get_node(^"Player")
	player.global_position = street.get_node(^"TargetBoard").global_position + Vector3(-16.0, 0.0, 0.0)
	player.rotation = Vector3(0, deg_to_rad(-90), 0)
	player.velocity = Vector3.ZERO
	await physics_frames(5)


func _track() -> void:
	if _w != null and is_instance_valid(player):
		_line = [player.camera.global_position, _front(_w), player.camera.global_basis]


func _on_shot(o: Vector3, d: Vector3, who: Node) -> void:
	if who == player and _w != null and not _line.is_empty():
		shots.append([_line, o, d])


## Degrees off the camera's axis (right, up) of a world point.
func _off(p: Vector3) -> Vector2:
	var l := player.camera.global_transform.affine_inverse() * p
	return Vector2(rad_to_deg(atan2(l.x, -l.z)), rad_to_deg(atan2(l.y, -l.z)))


func _gun(gname: String) -> WeaponViewmodel:
	for g in player.weapons:
		if String(g.name) == gname:
			return g
	return null


## The front sight (the shotgun's bead).
func _front(w: WeaponViewmodel) -> Vector3:
	var m = w.get(&"model")
	if m != null and m.get(&"markers") is Dictionary and m.markers.has("SightFront"):
		return (m.markers["SightFront"] as Node3D).global_position
	return (w.find_child("Bead", true, false) as Node3D).global_position


func _rear(w: WeaponViewmodel) -> Variant:
	var m = w.get(&"model")
	if m != null and m.get(&"markers") is Dictionary and m.markers.has("SightRear"):
		return (m.markers["SightRear"] as Node3D).global_position
	return null


## The gun out and aimed, spread and misfires off, settled.
func _aimed(gname: String, steady: bool) -> WeaponViewmodel:
	var w := _gun(gname)
	w.needs_captured_mouse = false
	w.tuning = w.tuning.duplicate()
	w.tuning.set(&"spread_aim_degrees", 0.0)
	w.tuning.set(&"misfire_chance", 0.0)
	w.state.tuning = w.tuning
	w.steady_hands = steady
	player.select_weapon(w)
	w.take_out()
	await wait_until(func() -> bool: return w.is_ready_in_hand(), 180)
	Input.action_press(&"aim")
	await physics_frames(150)
	_w = w
	return w


func _put_down(w: WeaponViewmodel) -> void:
	Input.action_release(&"aim")
	w.steady_hands = false
	_w = null
	await physics_frames(20)


## Cock (the rifle: work the lever) and fire once.
func _fire(w: WeaponViewmodel) -> void:
	Input.action_press(&"cock")
	await process_frames(2)
	Input.action_release(&"cock")
	if w is Winchester73Viewmodel:
		await wait_until(func() -> bool: return not w.state.lever_open and w.state.ready(), 120)
	await physics_frames(40)
	shots.clear()
	Input.action_press(&"fire")
	await physics_frames(2)
	Input.action_release(&"fire")
	await physics_frames(2)


## How far (degrees right, up) a shot lands off the sights' line at `r` metres: the line from the eye
## through where the front sight was as it went off.
func _miss(s: Array, r: float) -> Vector2:
	var eye: Vector3 = s[0][0]
	var sight := ((s[0][1] as Vector3) - eye).normalized()
	var inv: Basis = (s[0][2] as Basis).inverse()
	var o: Vector3 = s[1]
	var d: Vector3 = s[2]
	# Where the ball's straight line is r metres along the sights (the zero's rise is in its direction).
	var t := (r - (o - eye).dot(sight)) / d.dot(sight)
	var a := inv * (o + d * t - eye)
	var b := inv * sight
	return Vector2(rad_to_deg(atan2(a.x, -a.z) - atan2(b.x, -b.z)), rad_to_deg(atan2(a.y, -a.z) - atan2(b.y, -b.z)))


func _sights_centred(metahuman: bool) -> void:
	await _street(metahuman)
	var hands := "his hands' holds" if metahuman else "the painted arms"
	for gname: String in GUNS:
		var w := await _aimed(gname, true)
		check(w.aiming, "%s aimed (%s)" % [gname, hands])
		var front := _off(_front(w))
		check(front.length() < ON_CENTRE, "%s's front sight on the centre, %s (%.2f°, %.2f°)" % [gname, hands, front.x, front.y])
		var rear: Variant = _rear(w)
		if rear != null:
			var r := _off(rear as Vector3)
			check(r.length() < ON_CENTRE, "%s's rear sight on the centre too: the gun points where you look, %s (%.2f°, %.2f°)" % [gname, hands, r.x, r.y])
		await _fire(w)
		check(shots.size() == 1, "%s fired (%d)" % [gname, shots.size()])
		if shots.size() == 1:
			for r: float in [5.0, 15.0, 30.0]:
				var m := _miss(shots[0], r)
				check(m.length() < ON_SIGHTS, "%s's shot on the sights at %d m, %s (%.2f°, %.2f° off)" % [gname, r, hands, m.x, m.y])
		await _put_down(w)


func test_painted_arms_every_gun_aimed_has_its_sights_on_the_centre_and_hits_there() -> void:
	await _sights_centred(false)


func test_his_hands_every_gun_aimed_has_its_sights_on_the_centre_and_hits_there() -> void:
	await _sights_centred(true)


## With drink in you the sights wander more, but the shot goes where they are as it leaves, and they
## come back to the centre as you sober up.
func test_drunk_the_sights_wander_and_the_shot_follows_them() -> void:
	await _street(true)
	for gname: String in GUNS:
		player.drink.units = 4.5
		var w := await _aimed(gname, false)
		var far := 0.0
		for i in 60:
			far = maxf(far, _off(_front(w)).length())
			await physics_frames(2)
		check(far > 0.05, "%s: drunk, the sights wander (%.2f°)" % [gname, far])
		await _fire(w)
		check(shots.size() == 1, "%s fired drunk" % gname)
		if shots.size() == 1:
			for r: float in [5.0, 15.0, 30.0]:
				var m := _miss(shots[0], r)
				check(m.length() < ON_SIGHTS, "%s drunk: the shot goes where the sights were at %d m (%.2f°, %.2f° off)" % [gname, r, m.x, m.y])
		# Sobered: steady hands, the sights back on the centre.
		player.drink.units = 0.0
		w.steady_hands = true
		await physics_frames(30)
		var back := _off(_front(w))
		check(back.length() < ON_CENTRE, "%s sober again: the sights back on the centre (%.2f°)" % [gname, back.length()])
		await _put_down(w)
