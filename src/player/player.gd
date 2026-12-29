class_name Player
extends CharacterBody3D
## First-person player: walk, run, crouch, jump and look, on keyboard + mouse or controller.
## Actions are polled, so the player works wherever it sits in the viewport tree. Mouse and touch
## look arrive through Events.look_input; the right stick is read here. How the body carries the
## eyes and the gun (steps, lean, dips, momentum's feel) is PlayerMotion; three ways of moving
## (light, middle, heavy) are presets of its dials, switched on F (`set_movement`).

signal movement_changed(preset: StringName)
## Down off your feet as a man is (HumanBody's): what a kit chair you're sat in listens for
## (KitProp.sit) to take your weight off its seat.
signal fell(conscious: bool)

## The movement presets (config/movement/): only the movement dials are taken from them.
const MOVEMENT_PRESETS := {&"light": "res://config/movement/light.tres",
		&"middle": "res://config/movement/middle.tres", &"heavy": "res://config/movement/heavy.tres"}

@export var tuning: PlayerTuning
## Which preset the movement dials came from (the game's own tuning is middle).
var movement := &"middle"
var motion := PlayerMotion.new()

var input_enabled := true
## Set by wounds (PlayerWounds): slower, no running or jumping, down on the ground.
var move_factor := 1.0
## Something heavy carried (the Baron's strongbox on your shoulder, CoachFight): your pace's share.
var burden := 1.0
var can_sprint := true
var can_jump := true
var force_crouch := false
## Down on a knee for something in your hands (#1845: pressing the sheriff's wound): a crouch nothing
## else resets (PlayerWounds sets `force_crouch` each tick from your legs).
var kneeling := false
var is_crouching := false
## Flat on your belly (#737; is_crouching is true too): under a high boardwalk, a wagon, a low
## gap. `force_crawl` holds you there (the dev bridge, tests).
var is_crawling := false
var force_crawl := false
var _crawl_toggled := false
var _crouch_toggle_held := 0.0
## Stooped under something low at head height (a girder over a cellar stair, a roof's edge, a tie
## beam; #1733): crouched until there's room to stand where he's going (`_stoop`).
var stooping := false
var _jump_spent := false
var is_running := false
var wounds: PlayerWounds
var composure: PlayerComposure
## The guns under the camera (the revolver, the shotgun), and the one in your hands.
var weapons: Array[WeaponViewmodel] = []
var weapon: WeaponViewmodel
var _switch_to: WeaponViewmodel
## What you do that people notice (drawing, aiming at them, crowding them...).
var deeds: PlayerDeeds
## Your shove (V) and kick (F) (#1868: E only uses things).
var shove: PlayerShove
## Your arms swinging as you run with nothing in your hands (#1885).
var arm_swing: PlayerArmSwing
## The view eased toward a loud sound you couldn't see, while its key's held (Tab; #1868).
var noise_look: PlayerNoiseLook
## Sitting in a kit chair (E by a free one; #766).
var seat: PlayerSeat
## A downed man by the collar (PlayerCarry, #1057) and a door banged on (PlayerKnock).
var carry: PlayerCarry
var knock: PlayerKnock
## `try brawl` (#2141, src/try/brawl/): your fists, the grab and the throw, only while its switch is on.
var brawl: TryBrawl
## A hand on a door (#1883, PlayerDoors).
var doors: PlayerDoors
## Never stuck behind a man (#1939, PlayerGiveWay): they give way, you squeeze past, a gentle push.
var give_way: PlayerGiveWay
## Sleeping in a bed: the night passes and the game is saved (E at a bed; #1148).
var sleep: PlayerSleep
## Harlan's notebook and watch (J; #1847).
var notebook: Notebook
## Money in your pocket and a drink in your hand (#1292).
var purse: PlayerPurse
var drink: PlayerDrink
## Your hand of cards at a card table (#1294).
var cards: PlayerCards

var _crouch_toggled := false
var _run_latched := false
var _eye_height := 0.0
var _pitch := 0.0
## The lean's pitch now on the head (degrees), on top of your own.
var _tilt := 0.0
## The body's collision (a capsule; bullets that reach you hit it too, so its shape is your
## profile: a stair's nosings are taken by _step_up, not by squaring it off).
var _body_shape: CapsuleShape3D

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
var _fov_applied := -1.0
@onready var collision: CollisionShape3D = $CollisionShape3D
@onready var body: PlayerBody = $Body


func _ready() -> void:
	add_to_group(&"player")
	collision_mask |= Layers.PEOPLE | Layers.WALK
	wounds = PlayerWounds.new()
	wounds.name = "Wounds"
	add_child(wounds)
	if tuning == null:
		tuning = PlayerTuning.new()
	composure = PlayerComposure.new()
	composure.name = "Composure"
	add_child(composure)
	_body_shape = CapsuleShape3D.new()
	_body_shape.radius = tuning.radius
	collision.shape = _body_shape
	_set_collision_height(tuning.stand_height)
	_eye_height = tuning.stand_eye_height
	motion.reset(_eye_height)
	head.position.y = _eye_height
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(46.0)
	Events.look_input.connect(add_look)
	_arm()
	apply_fov()
	Settings.changed.connect(_on_settings_changed)


var _step_n := 0
## The footsteps' takes and their small differences, seeded (deterministic films and tests).
var _step_rng := RandomNumberGenerator.new()
var _step_take := -1
var _step_prev := -1


## Footfalls people can hear: running carries, walking a little, creeping crouched hardly at all.
## One on each step the body takes (PlayerMotion), so the sound lands with the foot coming down (#1927,
## layer 5): a different take each time, never the last one again; a stop's last foot set down softly,
## or planted hard out of a jog or a run (a heel and the sole's scuff); a landing, both feet.
func _footsteps() -> void:
	var landing := motion.landed
	if not motion.footfall and landing < 2.0:
		return
	var kind := motion.footfall_kind
	var loud := (1.0 if is_crawling else 2.0) if is_crouching else (13.0 if is_running else 6.0)
	if motion.footfall and kind == &"settle":
		loud = minf(loud, 3.0)
	elif motion.footfall and kind == &"plant":
		loud = 6.0 if motion.plant < tuning.run_speed * 0.8 else 9.0
	if landing >= 2.0:
		loud = maxf(loud, 13.0 if landing > 4.0 else 6.0)
	Events.noise.emit(global_position, loud, &"footsteps", self)
	if not GameAudio.enabled():
		return
	var surface := MenSounds.surface(self, global_position, [get_rid()])
	var db := -14.0 if is_crouching else (-4.0 if is_running else -9.0)
	if kind == &"settle":
		db -= 6.0
	elif kind == &"plant":
		db = lerpf(-8.0, -3.0, clampf(motion.plant / tuning.run_speed, 0.0, 1.0))
	if landing >= 2.0:
		db = maxf(db, lerpf(-8.0, -1.0, clampf((landing - 2.0) / 4.0, 0.0, 1.0)))
	_step_sound(surface, db, 1.0)
	if motion.footfall:
		_step_extras(surface, db, kind)
	if landing >= 2.0:
		_step_sound(surface, db - 3.0, 0.95, 0.05)  # the other foot
	MenSounds.glass_under(self, global_position, db + 9.0)  # glass underfoot (C6)


## What goes with a footfall besides the step (#1936; the sounds are the sound lane's SynthSounds): the sole's
## scuff on a stop's plant, on a hard turn and now and then, and clothing and leather, more as he runs: a
## rustle on some steps (never the same twice running), a creak of the belt or boot less often.
func _step_extras(surface: String, db: float, kind: StringName) -> void:
	if is_crawling:
		return
	var run_k := clampf(inverse_lerp(tuning.walk_speed, tuning.run_speed, get_horizontal_speed()), 0.0, 1.0)
	var turning := absf(motion.turn_rate) > 140.0
	if kind == &"plant":
		_step_sound(surface, db - 9.0, 1.3, 0.06)  # the braking foot's drag
	elif kind == &"settle" and _step_rng.randf() < 0.4:
		_step_sound(surface, db - 4.0, 1.0, 0.05, "scuff")
	elif turning or _step_rng.randf() < 0.07:
		_step_sound(surface, db - 6.0 - (0.0 if turning else 3.0), _step_rng.randf_range(0.9, 1.1), 0.03, "scuff")
	if is_crouching:
		return
	var cloth_p := lerpf(0.3, 0.6, run_k)
	if _step_rng.randf() < cloth_p:
		var take := (_cloth_take + 1 + _step_rng.randi_range(0, 2)) % 4
		_cloth_take = take
		_extra(StringName("cloth_%d" % take), db - 7.0 + 5.0 * run_k, 0.01)
	if _step_rng.randf() < lerpf(0.1, 0.28, run_k):
		var take := (_leather_take + 1 + _step_rng.randi_range(0, 2)) % 4
		_leather_take = take
		_extra(StringName("leather_%d" % take), db - 9.0 + 4.0 * run_k, 0.02)


var _cloth_take := 0
var _leather_take := 0


func _extra(id: StringName, db: float, after: float) -> void:
	GameAudio.play(self, id, global_position, {"unit_size": 1.2, "max_db": 0.0, "walls": false, "delay": false,
			"volume_db": db + _step_rng.randf_range(-1.5, 1.0), "pitch": _step_rng.randf_range(0.93, 1.07), "after": after})


## One take of a footstep on `surface` (never the last one again), a touch different in pitch and level.
func _step_sound(surface: String, db: float, pitch: float, after := 0.0, kind := "step") -> void:
	if _step_take < 0:
		_step_rng.seed = 1927
	_step_n += 1
	var id: StringName
	if kind == "scuff":
		id = StringName("scuff_" + surface)
	else:
		# Eight takes a surface; the next is never the last and not any of the last three.
		var next := _step_take
		for _try in 6:
			next = _step_rng.randi_range(0, 7)
			if next != _step_take and next != _step_prev:
				break
		_step_prev = _step_take
		_step_take = next
		id = StringName("step_%s_%d" % [surface, _step_take])
	GameAudio.play(self, id, global_position, {"unit_size": 1.5, "max_db": 0.0, "walls": false, "delay": false,
			"volume_db": db + _step_rng.randf_range(-1.0, 1.0), "pitch": pitch * _step_rng.randf_range(0.96, 1.04),
			"after": after})


## The camera at Settings.fov (#1851), and each gun's resting FOV with it (WeaponViewmodel eases the
## camera back to that after aiming).
func apply_fov() -> void:
	_fov_applied = Settings.fov
	camera.fov = Settings.fov
	for w: WeaponViewmodel in weapons:
		w._base_fov = Settings.fov


## Only a change of the FOV moves the camera (Settings.changed is every setting's).
func _on_settings_changed() -> void:
	if not is_equal_approx(Settings.fov, _fov_applied):
		apply_fov()


## The revolver comes from the scene (Head/Camera3D/Gun); the shotgun, the rifle, the dynamite, a water
## bucket and the plunger box (the bundles' blasting machine, #647) are added beside it, put away.
func _arm() -> void:
	var revolver := camera.get_node_or_null(^"Gun") as WeaponViewmodel
	if revolver:
		weapons.append(revolver)
	var shotgun := ShotgunViewmodel.new()
	shotgun.name = "Shotgun"
	shotgun.selected = false
	shotgun.drawn = false
	shotgun._draw = 0.0
	camera.add_child(shotgun)
	weapons.append(shotgun)
	var rifle := Winchester73Viewmodel.new()
	rifle.name = "Rifle"
	rifle.selected = false
	rifle.drawn = false
	rifle._draw = 0.0
	camera.add_child(rifle)
	weapons.append(rifle)
	var dynamite := DynamiteViewmodel.new()
	dynamite.name = "Dynamite"
	dynamite.selected = false
	dynamite.drawn = false
	dynamite._draw = 0.0
	camera.add_child(dynamite)
	weapons.append(dynamite)
	var bucket := BucketViewmodel.new()
	bucket.name = "Bucket"
	bucket.selected = false
	bucket.drawn = false
	bucket._draw = 0.0
	camera.add_child(bucket)
	weapons.append(bucket)
	var plunger := PlungerViewmodel.new()
	plunger.name = "Plunger"
	plunger.selected = false
	plunger.drawn = false
	plunger._draw = 0.0
	camera.add_child(plunger)
	weapons.append(plunger)
	weapon = weapons[0]
	# You walk about with the gun in its holster; drawing it is something people notice (H).
	if revolver:
		revolver.drawn = false
		revolver._draw = 0.0
		revolver.visible = false
	if body:
		body.set_gun_holstered.call_deferred(true)
	deeds = PlayerDeeds.new()
	deeds.name = "Deeds"
	add_child(deeds)
	shove = PlayerShove.new()
	shove.name = "Shove"
	shove.player = self
	add_child(shove)
	arm_swing = PlayerArmSwing.new()
	arm_swing.name = "ArmSwing"
	arm_swing.player = self
	add_child(arm_swing)
	noise_look = PlayerNoiseLook.new()
	noise_look.name = "NoiseLook"
	noise_look.player = self
	add_child(noise_look)
	seat = PlayerSeat.new()
	seat.name = "Seat"
	seat.player = self
	add_child(seat)
	carry = PlayerCarry.new()
	carry.name = "Carry"
	carry.player = self
	add_child(carry)
	knock = PlayerKnock.new()
	knock.name = "Knock"
	knock.player = self
	add_child(knock)
	doors = PlayerDoors.new()
	doors.name = "Doors"
	doors.player = self
	add_child(doors)
	give_way = PlayerGiveWay.new()
	give_way.name = "GiveWay"
	give_way.player = self
	add_child(give_way)
	notebook = Notebook.new()
	notebook.name = "Notebook"
	notebook.player = self
	add_child(notebook)
	sleep = PlayerSleep.new()
	sleep.name = "Sleep"
	sleep.player = self
	add_child(sleep)
	purse = PlayerPurse.new()
	purse.name = "Purse"
	purse.player = self
	add_child(purse)
	drink = PlayerDrink.new()
	drink.name = "Drink"
	drink.player = self
	add_child(drink)
	cards = PlayerCards.new()
	cards.name = "Cards"
	cards.player = self
	add_child(cards)
	# `try brawl` (#2141): made only with its switch on, and when it's flipped (its README).
	Try.listen(TryBrawl.on_switch)
	TryBrawl.fit(self)


func revolver() -> RevolverViewmodel:
	return camera.get_node_or_null(^"Gun") as RevolverViewmodel


func shotgun() -> ShotgunViewmodel:
	return camera.get_node_or_null(^"Shotgun") as ShotgunViewmodel


## The Winchester 1873, slung (6).
func rifle() -> Winchester73Viewmodel:
	return camera.get_node_or_null(^"Rifle") as Winchester73Viewmodel


func dynamite() -> DynamiteViewmodel:
	return camera.get_node_or_null(^"Dynamite") as DynamiteViewmodel


func bucket() -> BucketViewmodel:
	return camera.get_node_or_null(^"Bucket") as BucketViewmodel


func plunger() -> PlungerViewmodel:
	return camera.get_node_or_null(^"Plunger") as PlungerViewmodel


## What you don't carry yet (No Law, #796: Harlan's unarmed till the dying sheriff gives him his
## revolver): kinds (`revolver`, `shotgun`, `rifle`, `dynamite`, `bucket`, `plunger`) -> true. A gun
## you lack won't come out (PlayerWounds keeps its hands busy: "you haven't got one") and isn't in
## the weapon wheel. The story's start in the valley (`-- --mission=sheriff`) takes the revolver.
var lacks := {}
const KIND_NODES := {&"revolver": ^"Gun", &"shotgun": ^"Shotgun", &"rifle": ^"Rifle",
		&"dynamite": ^"Dynamite", &"bucket": ^"Bucket", &"plunger": ^"Plunger"}


## You carry this one (not lacked).
func carries(w: WeaponViewmodel) -> bool:
	if w == null or lacks.is_empty():
		return w != null
	for k: StringName in lacks:
		if camera.get_node_or_null(KIND_NODES.get(k, ^"")) == w:
			return false
	return true


## Without this kind from now (put away if it's in your hands).
func lack(kind: StringName) -> void:
	lacks[kind] = true
	var w := camera.get_node_or_null(KIND_NODES.get(kind, ^"")) as WeaponViewmodel
	if w and w.drawn:
		w.put_away()
	if kind == &"revolver" and body:
		body.set_gun_holstered(false)  # no grip in an empty holster


## Given it (the sheriff's revolver): in its holster, yours to draw.
func give(kind: StringName) -> void:
	lacks.erase(kind)
	if kind == &"revolver" and body:
		var r := revolver()
		body.set_gun_holstered(r == null or not r.drawn)


## Put the gun in your hands away and bring out another once it is.
func select_weapon(w: WeaponViewmodel) -> void:
	if w == null or not carries(w):
		return
	if w == weapon and _switch_to == null:
		w.take_out()
		return
	if weapon:
		weapon.put_away()
		weapon.selected = false
	_switch_to = w


func _update_weapon_switch() -> void:
	# Sat at a table no gun comes out (PlayerSeat; PlayerWounds keeps your hands busy).
	if input_enabled and not (seat and seat.seated()):
		if Input.is_action_just_pressed(&"weapon_revolver"):
			select_weapon(revolver())
		elif Input.is_action_just_pressed(&"weapon_shotgun"):
			select_weapon(shotgun())
		elif Input.is_action_just_pressed(&"weapon_rifle"):
			select_weapon(rifle())
		elif Input.is_action_just_pressed(&"weapon_dynamite"):
			select_weapon(dynamite())
		elif Input.is_action_just_pressed(&"weapon_bucket"):
			select_weapon(bucket())
		elif Input.is_action_just_pressed(&"weapon_plunger"):
			select_weapon(plunger())
		elif Input.is_action_just_pressed(&"weapon_next") and weapons.size() > 1:
			var current := _switch_to if _switch_to else weapon
			var i := weapons.find(current)
			for k in weapons.size() - 1:
				var next := weapons[(i + 1 + k) % weapons.size()]
				if carries(next):
					select_weapon(next)
					break
	if _switch_to and (weapon == null or weapon.is_put_away()):
		weapon = _switch_to
		_switch_to = null
		weapon.selected = true
		weapon.take_out()


## Turn and pitch the view. x turns right, y pitches up, both in degrees. `lags`: the gun in
## your hands lags the turn (not when the gun itself is what turned you: its kick's climb).
func add_look(delta_degrees: Vector2, lags := true) -> void:
	if not input_enabled:
		return
	rotate_y(deg_to_rad(-delta_degrees.x))
	if seat:
		seat.clamp_turn()
	var was := _pitch
	_pitch = clampf(_pitch + delta_degrees.y, -tuning.max_pitch_degrees, tuning.max_pitch_degrees)
	head.rotation.x = deg_to_rad(_pitch + _tilt)
	if lags:
		motion.looked(Vector2(delta_degrees.x, _pitch - was))


## Move like this preset (light, middle or heavy): its movement dials, not the gun's.
func set_movement(preset: StringName) -> void:
	if not MOVEMENT_PRESETS.has(preset):
		return
	if tuning.resource_path != "":
		tuning = tuning.duplicate()  # don't change the shared config for every scene after
	tuning.take_movement(load(MOVEMENT_PRESETS[preset]) as PlayerTuning)
	movement = preset
	movement_changed.emit(preset)


func next_movement() -> void:
	var names: Array = MOVEMENT_PRESETS.keys()
	set_movement(names[(names.find(movement) + 1) % names.size()])


func get_pitch_degrees() -> float:
	return _pitch


func get_eye_height() -> float:
	return _eye_height


func get_horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


## The direction the player faces on the ground plane.
func get_forward() -> Vector3:
	return -global_transform.basis.z


## The speed he lands at, for the hurt of it: no more than the drop he really fell gives (#2206: wedged off
## the floor between men in a full saloon, his feet on nothing, the speed built for twenty seconds while he
## went nowhere, and coming down from no height broke his back). `drop`: the highest he's been since his
## feet left the floor, less where he lands.
static func landing_speed(falling: float, drop: float, gravity: float) -> float:
	return minf(falling, sqrt(2.0 * gravity * maxf(drop, 0.0)))


func _physics_process(delta: float) -> void:
	var t := Prof.start()
	_physics_step(delta)
	Prof.stop(&"player", t)


func _physics_step(delta: float) -> void:
	_update_weapon_switch()
	if input_enabled and Input.is_action_just_pressed(&"movement_preset"):
		next_movement()
	if input_enabled and Input.is_action_just_pressed(&"loco_round4"):
		LocoExperiment.next(self)
	var move := Vector2.ZERO
	var wants_jump := false
	var wants_run := false
	var wants_crouch := false
	if input_enabled:
		move = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
		_stick_look(delta)
		# Crouch's toggle: a tap crouches or stands (from a crawl, comes up to a crouch); held, you
		# go down flat and crawl.
		if Input.is_action_just_pressed(&"crouch_toggle"):
			_crouch_toggle_held = 0.0
			if _crawl_toggled:
				_crawl_toggled = false
				_crouch_toggle_held = -INF
			else:
				_crouch_toggled = not _crouch_toggled
		if Input.is_action_pressed(&"crouch_toggle"):
			_crouch_toggle_held += delta
			if _crouch_toggle_held >= tuning.crawl_hold_s and not _crawl_toggled:
				_crawl_toggled = true
				_crouch_toggled = true
		if Input.is_action_just_pressed(&"run_toggle"):
			_run_latched = true
		if move.length() < 0.1:
			_run_latched = false
		wants_run = Input.is_action_pressed(&"run") or _run_latched
		if wants_run and move.length() > 0.1:
			_crouch_toggled = false
			_crawl_toggled = false
		if _crawl_toggled and Input.is_action_just_pressed(&"jump"):
			# Up off your belly first; the jump is the next press.
			_crawl_toggled = false
			_crouch_toggled = false
			_jump_spent = true
		wants_crouch = _crouch_toggled or Input.is_action_pressed(&"crouch")
		wants_jump = Input.is_action_just_pressed(&"jump") and can_jump and not _jump_spent
		_jump_spent = false
		if brawl and brawl.owns_jump():
			wants_jump = false  # (holding a man, Space throws him: `try brawl`)
	wants_run = wants_run and can_sprint
	if carry and carry.carrying():
		# A man over your shoulder: a walk, no run, no jump (PlayerCarry).
		wants_run = false
		wants_jump = false
	wants_crouch = wants_crouch or force_crouch or kneeling or (shove != null and shove.slipped())
	var wants_crawl := force_crawl or (input_enabled and _crawl_toggled)

	# On the floor where your chair went from under you: still a moment (PlayerSeat).
	if seat and seat.down_t > 0.0:
		move = Vector2.ZERO
		wants_jump = false
		wants_run = false
	if seat and seat.step(delta):
		# Sat, the crouch keys do nothing (and leave nothing behind for when you stand: the
		# playtest stood up into a crawl).
		_crouch_toggled = false
		_crawl_toggled = false
		_crouch_toggle_held = 0.0
		_update_head(delta, 0.0)
		Sight.moved(self)
		return
	_update_crouch(wants_crouch or stooping, wants_crawl)
	is_running = wants_run and not is_crouching and move.length() > 0.1
	if _ladder_step(move, wants_jump, delta):
		_update_head(delta, 0.0)
		Sight.moved(self)
		return

	var speed := tuning.walk_speed
	var hauling := carry != null and carry.carrying()
	if is_crawling:
		speed = tuning.crawl_speed
	elif is_crouching and not hauling:
		# (A man over your shoulder, you go at the carry's pace bent or not: a crouch forced by a bad
		# leg doesn't slow it again, #1125's 3-6 m in 30 s; the leg itself does, by move_factor.)
		speed = tuning.crouch_speed
	elif is_running:
		# Blown from running, the run sags.
		var blown := clampf((composure.winded - 0.5) * 2.0, 0.0, 1.0) if composure else 0.0
		speed = tuning.run_speed * (1.0 - tuning.winded_slow * blown)
	var wish := global_transform.basis * Vector3(move.x, 0.0, move.y)
	wish.y = 0.0
	if drink:
		wish = drink.weave(wish)  # drunk, your walk weaves (#1292)
	_meant = wish  # (the way you're walking, before it's steered: `_step_over`)
	if give_way and not (brawl and brawl.holding()):  # (`try brawl`: not round the man you hold)
		wish = give_way.steer(wish, delta)  # round a man in your way, not stopped dead by him (#1939)
	speed *= move_factor * burden * (shove.pace() if shove else 1.0) * (carry.pace(wish) if carry else 1.0)
	if brawl:
		speed *= brawl.pace(wish)  # (`try brawl`: holding a man, the drive's pace)
	var target := Vector2(wish.x, wish.z) * speed

	var on_floor := is_on_floor()
	var horizontal := Vector2(velocity.x, velocity.z)
	if not on_floor:
		horizontal = horizontal.move_toward(target, tuning.air_accel * delta)
	else:
		horizontal = _momentum(horizontal, target, delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.y
	# Shoved (TownManners: out of a man's spot at the bar): moved by it this frame, not carried on in your own
	# walk (fed into it, your momentum kept it and it ran away with you).
	var shoved := Vector3(push_v.x, 0.0, push_v.z) if push_v.length_squared() > 0.0001 else Vector3.ZERO
	push_v = push_v.move_toward(Vector3.ZERO, tuning.push_settle * delta)
	velocity += shoved
	if on_floor:
		_air_top = global_position.y
		if wants_jump:
			velocity.y = tuning.jump_velocity
	else:
		_air_top = maxf(_air_top, global_position.y)
		velocity.y -= tuning.gravity * delta
	var falling := -velocity.y
	var walked := Vector3(velocity.x, 0.0, velocity.z)
	_wade()
	if on_floor and _step_up(delta):
		# Up onto the step and this frame's way along it; the slide only settles him there.
		var keep := velocity
		velocity = Vector3.ZERO
		move_and_slide()
		velocity = keep
	else:
		move_and_slide()
	_push_light(walked)
	_step_over(delta)
	velocity -= shoved
	_stoop(wish)
	if not on_floor and is_on_floor() and wounds:
		wounds.take_fall(landing_speed(falling, _air_top - global_position.y, tuning.gravity))  # a fall from height hurts (issue #759): nothing under ~1.5 m
	_update_head(delta, falling)
	Sight.moved(self)  # where he is now, for the lines asked after him this tick
	_footsteps()


## Shoved by a man (#1274, MannersAct `crowd`: out of his spot at the bar): `v` (m/s) on your walk,
## settling at `tuning.push_settle` m/s a second; a stagger of a step or two.
var push_v := Vector3.ZERO
## The highest he's been since his feet left the floor (`landing_speed`).
var _air_top := 0.0


func pushed(v: Vector3) -> void:
	push_v = Vector3(v.x, 0.0, v.z)


## Going somewhere on his own feet this step, whatever's shoved or carried him besides.
func is_walking() -> bool:
	return _meant.length() > 0.1


## Crawling among light loose pieces (rubble no heavier than `tuning.wade_max_kg`: a broken chair's,
## a plank): they don't collide with you, and each one at or in you is shoved out of your way
## (`wade_push`, plus your own crawl into it). A CharacterBody3D doesn't push rigid bodies, and the
## engine moves it out of whatever overlaps it: a chair's seat lying on a man downed by its going
## carried him half a metre with his own speed nil, and two of its pieces either side wedged him
## (#834). A piece stays let through till it's clear of you (stood up among them, too); only
## crawling lets new ones through: on your feet you stand on what's underfoot.
const WADE_REACH := 0.12
var _waded := {}  ## instance id -> the piece's RID, let through


func _wade() -> void:
	if not is_crawling and _waded.is_empty():
		return
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = collision.shape
	q.transform = collision.global_transform
	q.margin = WADE_REACH
	q.collision_mask = Layers.WORLD
	q.exclude = [get_rid()]
	var near := {}
	var way := Vector3(velocity.x, 0.0, velocity.z)
	for hit: Dictionary in World.space(self).intersect_shape(q, 32):
		var rb := hit.collider as RigidBody3D
		if rb == null or rb.mass > tuning.wade_max_kg or not rb.is_in_group(&"rubble"):
			continue
		var id := rb.get_instance_id()
		if near.has(id):
			continue
		near[id] = true
		if not _waded.has(id):
			if not is_crawling:
				continue
			add_collision_exception_with(rb)
			_waded[id] = rb.get_rid()
		_shove_aside(rb, int(hit.shape), way)
	for id: int in _waded.keys():
		if not near.has(id):
			PhysicsServer3D.body_remove_collision_exception(get_rid(), _waded[id])
			_waded.erase(id)


## A piece at or in you pushed out flat, away from your middle, at least `wade_push` (more if you're
## crawling into it).
func _shove_aside(rb: RigidBody3D, shape: int, way: Vector3) -> void:
	var at := rb.global_transform * PhysicsServer3D.body_get_shape_transform(rb.get_rid(), shape).origin \
			if shape >= 0 and shape < PhysicsServer3D.body_get_shape_count(rb.get_rid()) else rb.global_position
	var dir := at - global_position
	dir.y = 0.0
	if dir.length() < 0.02:
		dir = -global_basis.z
		dir.y = 0.0
	dir = dir.normalized()
	var want := tuning.wade_push + maxf(way.dot(dir), 0.0)
	var has := rb.linear_velocity.dot(dir)
	if has >= want:
		return
	RubbleRest.let_go(rb)
	if rb.freeze:
		return  # (held by something else: a prop's own; it stays let through, unpushed)
	rb.sleeping = false
	rb.apply_central_impulse(dir * (want - has) * rb.mass)


## On your feet, walking into a light loose piece (rubble no heavier than `wade_max_kg`: a chair a man fell
## on and knocked over) pushes it on ahead of you, as your shin would, never through you; what's underfoot
## you stand on. (#1962's CI: a fallen chair by saloon B's open stair held you and Earl on your shoulder
## there for a minute and more: a CharacterBody3D stops at a rigid body as at a wall.)
func _push_light(way: Vector3) -> void:
	if is_crawling or way.length() < 0.1:
		return
	for k in get_slide_collision_count():
		var col := get_slide_collision(k)
		var rb := col.get_collider() as RigidBody3D
		if rb == null or rb.mass > tuning.wade_max_kg or not rb.is_in_group(&"rubble") or absf(col.get_normal().y) > 0.5:
			continue
		_shove_aside(rb, col.get_collider_shape_index(), way)


## A light loose piece at knee height or lower that your push can't stir (#2212: a stick of the shack's kicked door
## wedged across its doorway): held by it `step_over_s` with no headway the way you're walking, you step over it. It
## lies where it lies, let through till you're clear of it (`_wade`), then solid again.
const STEP_OVER_ON_M := 0.12  # (this far on is headway)
const STEP_OVER_OFF_M := 0.6  # (this far from where it stopped you, you've gone elsewhere)
var _meant := Vector3.ZERO
var _over_id := 0  # (the piece holding you, its instance id; 0: none)
var _over_from := Vector3.ZERO
var _over_way := Vector3.ZERO
var _over_s := 0.0


func _step_over(delta: float) -> void:
	var way := Vector3(_meant.x, 0.0, _meant.z).normalized()
	if is_crawling or way == Vector3.ZERO:
		_over_id = 0
		return
	if _over_id == 0:
		var under := _underfoot() if _head_stopped() else null
		if under != null:
			_over_id = under.get_instance_id()
			_over_from = global_position
			_over_way = way
			_over_s = 0.0
			return
		for k in get_slide_collision_count():
			var col := get_slide_collision(k)
			var rb := col.get_collider() as RigidBody3D
			if rb == null or rb.mass > tuning.wade_max_kg or not rb.is_in_group(&"rubble") \
					or absf(col.get_normal().y) > 0.5 or col.get_position().y - global_position.y > tuning.step_over_m:
				continue
			_over_id = rb.get_instance_id()
			_over_from = global_position
			_over_way = way
			_over_s = 0.0
			break
		return
	var gone := global_position - _over_from
	if gone.dot(_over_way) > STEP_OVER_ON_M or gone.length() > STEP_OVER_OFF_M or way.dot(_over_way) < 0.7:
		_over_id = 0
		return
	_over_s += delta
	if _over_s < tuning.step_over_s:
		return
	var held := instance_from_id(_over_id) as RigidBody3D
	_over_id = 0
	if held != null:
		add_collision_exception_with(held)
		_waded[held.get_instance_id()] = held.get_rid()


## Your head's against something fixed: a doorway's lintel, you up on a stick lying across it, your shoulder too near the
## jamb to stoop (the shack's front door, 2026-12-25: held there). Then it's the piece under your boots you step off.
func _head_stopped() -> bool:
	var cap := collision.shape as CapsuleShape3D
	if cap == null:
		return false
	var brow := collision.global_position.y + cap.height * 0.5 - cap.radius
	for k in get_slide_collision_count():
		var col := get_slide_collision(k)
		if col.get_collider() is StaticBody3D and col.get_position().y > brow:
			return true
	return false


## The light loose piece you're stood on (null: none, or it's the ground).
func _underfoot() -> RigidBody3D:
	var hit := KinematicCollision3D.new()
	if not test_move(global_transform, Vector3.DOWN * 0.05, hit):
		return null
	var rb := hit.get_collider() as RigidBody3D
	return rb if rb != null and rb.mass <= tuning.wade_max_kg and rb.is_in_group(&"rubble") else null


## Is this piece let through you now (`_wade`)?
func wading_through(rb: Object) -> bool:
	return rb != null and _waded.has(rb.get_instance_id())


## On a ladder (Ladder, train step 3): carried with it (a moving car's keeps you on the car),
## forward and back climbing it (forward up from its foot, down from its top), over onto what's
## behind its top, off at its foot, jump to let go. True while on one (the walk is skipped).
var ladder: Ladder
var _ladder_x := 0.0
var _ladder_y := 0.0
var _ladder_dir := 1.0
var _ladder_was := Transform3D()


func _ladder_step(move: Vector2, wants_jump: bool, delta: float) -> bool:
	if ladder != null and not is_instance_valid(ladder):
		ladder = null
	if ladder == null:
		if not input_enabled or move.y > -0.5 or not is_on_floor():
			return false
		var along := -global_basis.z
		along.y = 0.0
		var got := Ladder.reach(get_tree(), global_position, along.normalized())
		if got.is_empty():
			return false
		ladder = got.ladder
		var p := ladder.local(global_position)
		_ladder_x = clampf(p.x, -ladder.width * 0.25, ladder.width * 0.25)
		_ladder_y = clampf(p.y, 0.0, ladder.height)
		_ladder_dir = -1.0 if got.from_top else 1.0
		_ladder_was = ladder.global_transform
	var g := ladder.global_transform
	var carried := (g.origin - _ladder_was.origin) / maxf(delta, 0.001)
	_ladder_was = g
	var off := tuning.radius + 0.05
	if wants_jump:
		_ladder_off(g * Vector3(_ladder_x, _ladder_y, off + 0.2), carried + g.basis.z * 2.0)
		return true
	var climb := -move.y * _ladder_dir * ladder.climb_speed
	_ladder_y += climb * delta
	if _ladder_y >= ladder.height:
		_ladder_off(g * Vector3(_ladder_x, ladder.height + 0.05, -off - 0.15), carried)
		return true
	if _ladder_y <= 0.0 and climb < 0.0:
		_ladder_off(g * Vector3(_ladder_x, 0.02, off + 0.05), carried)
		return true
	_ladder_y = maxf(_ladder_y, 0.0)
	global_position = g * Vector3(_ladder_x, _ladder_y, off)
	velocity = carried
	return true


func _ladder_off(at: Vector3, carried: Vector3) -> void:
	ladder = null
	global_position = at
	velocity = carried


## Steps and stairs: blocked low down (a riser, a tread's nosing, a porch step), try the same move
## lifted by up to `step_height`; if it lands on floor you can stand on, go up onto it. The eyes
## ease over the lift (PlayerMotion.stepped) so a stair is a climb, not a jolt. True if he stepped.
func _step_up(delta: float) -> bool:
	var move := Vector3(velocity.x, 0.0, velocity.z) * delta
	if move.length() < 0.0005:
		return false
	# Felt for a few cm on at least: held against a step's edge the slide takes his speed each frame,
	# and a frame's crawl (2 mm) no longer reached the edge it was stopped by (#1733). Every contact:
	# a ramp and a step's edge at once.
	var hit := KinematicCollision3D.new()
	if not test_move(global_transform, move.normalized() * maxf(move.length(), 0.03), hit, safe_margin, false, 4):
		return false
	# Anything low in the way (a riser, a nosing, a stair's ramp under its treads' edges): try the
	# move lifted, and come down where it lands if that's ground to stand on. Up a slope that's
	# the same climb the slide would make, without the treads' edges catching underfoot.
	if hit.get_position().y - global_position.y > tuning.step_height:
		return false
	# Nothing but ground he can walk up (a stair's ramp, a slope): the slide climbs it at his pace.
	# Stepped, he was carried on at least `reach` a frame, a run's pace up every stair (#1733).
	var walkable := true
	for i in hit.get_collision_count():
		walkable = walkable and hit.get_normal(i).y >= cos(floor_max_angle)
	if walkable:
		return false
	# Up onto the tread a little way on (at least a quarter of the body's width), so a rounded heel
	# doesn't come down on its very edge and teeter there; if it still would (stepping sideways off a
	# trap stair onto the floor beside it, #1733), a little farther, up to three quarters.
	var lifted := global_transform
	var rise := Vector3.UP * tuning.step_height
	if test_move(lifted, rise):
		return false  # no headroom
	lifted.origin += rise
	var reach := Vector3.ZERO
	var gained := 0.0
	for share in [0.25, 0.5, 0.75]:
		reach = move.normalized() * maxf(move.length(), tuning.radius * share)
		if test_move(lifted, reach):
			return false  # still blocked up there: a wall, not a step
		var at := lifted.translated(reach)
		var down := KinematicCollision3D.new()
		if not test_move(at, -rise, down):
			return false
		if down.get_normal().y >= cos(floor_max_angle):
			gained = at.origin.y + down.get_travel().y - global_position.y
			break
	if gained < 0.01 or gained > tuning.step_height:
		return false
	global_position += Vector3(0.0, gained, 0.0) + reach
	motion.stepped(gained)
	return true


## A man ducks a low beam: walking, stopped by something at his head's height that a crouch would
## pass under, he stoops (crouches) and stays down until he could stand and walk on a stride (#1733:
## the girders over the cellar stairs, the outside stair under the railroad saloon's roof, the loft's
## tie beam).
func _stoop(wish: Vector3) -> void:
	var way := Vector3(wish.x, 0.0, wish.z)
	# On along the ground he's on (up a stair, up its slope).
	var n := get_floor_normal() if is_on_floor() else Vector3.UP
	var along := (way - n * way.dot(n)).normalized() * STOOP_LOOK if way.length() >= 0.1 else Vector3.ZERO
	if stooping:
		if way.length() < 0.1 or (can_stand() and _fits(tuning.stand_height, along)):
			stooping = false
		return
	if is_crouching or way.length() < 0.1 or not is_on_floor():
		return
	var head := false
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		for k in c.get_collision_count():
			head = head or (c.get_position(k).y - global_position.y > tuning.crouch_height - 0.05 and c.get_normal(k).y < 0.7)
	if head and _fits(tuning.crouch_height, along):
		stooping = true


const STOOP_LOOK := 0.35  ## how far on he must fit (m), to stoop or to come up again


## Would a capsule `height` tall get `along` on from here? (Its foot lifted by a step: the treads
## and sills underfoot aren't what's in the way.)
func _fits(height: float, along: Vector3) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = tuning.radius * 0.95
	var lift := tuning.step_height
	shape.height = maxf(height - lift, shape.radius * 2.0)
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.transform = Transform3D(Basis(), global_position + Vector3.UP * (lift + shape.height * 0.5 + 0.02))
	params.motion = along
	var ex: Array[RID] = [get_rid()]
	ex.append_array(_waded.values())
	params.exclude = ex
	params.collision_mask = collision_mask & ~Layers.WALK
	return World.space(self).cast_motion(params)[0] >= 0.999


## Speed on the ground with weight: along the way you want to go it builds (quick to a walk,
## slower on to a full run) and sheds (letting go, or pushing back against it); across it, your
## boots grip and take it off, so a turn at a run carries you wide a little.
func _momentum(horizontal: Vector2, target: Vector2, delta: float) -> Vector2:
	var t := tuning
	if target.length() < 0.01:
		return horizontal.move_toward(Vector2.ZERO, _decel_at(horizontal.length()) * delta)
	var dir := target.normalized()
	var along := horizontal.dot(dir)
	var across := horizontal - dir * along
	var goal := target.length()
	var rate := t.run_build
	if along < 0.0:
		rate = t.reverse_decel
	elif along > goal:
		rate = _decel_at(along)
	elif along < t.walk_speed * move_factor:
		rate = t.ground_accel
	along = move_toward(along, goal, rate * delta)
	across = across.move_toward(Vector2.ZERO, t.turn_grip * delta)
	return dir * along + across


## How hard the boots take speed off at this pace (m/s²): one rate, or easing up towards a run's (`decel_run`).
func _decel_at(speed: float) -> float:
	var t := tuning
	if t.decel_run <= 0.0:
		return t.ground_decel
	return lerpf(t.ground_decel, t.decel_run, clampf(inverse_lerp(t.walk_speed, t.run_speed, speed), 0.0, 1.0))


func _stick_look(delta: float) -> void:
	var stick := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	if stick == Vector2.ZERO:
		return
	stick *= stick.length()  # gentle near the centre, fast at the edge
	var y_sign := 1.0 if Settings.invert_y else -1.0
	add_look(Vector2(stick.x, stick.y * y_sign) * Settings.stick_look_speed * delta)


func _update_crouch(wants_crouch: bool, wants_crawl := false) -> void:
	if wants_crawl:
		if not is_crawling:
			is_crawling = true
			is_crouching = true
			_set_collision_height(tuning.crawl_height, tuning.crawl_radius)
		return
	if is_crawling:
		# Up off your belly only with room over you: to a crouch, or on up if you're standing.
		if not can_stand(tuning.crouch_height):
			return
		is_crawling = false
		_set_collision_height(tuning.crouch_height)
		if not wants_crouch and can_stand():
			is_crouching = false
			_set_collision_height(tuning.stand_height)
		return
	if wants_crouch and not is_crouching:
		is_crouching = true
		_set_collision_height(tuning.crouch_height)
	elif not wants_crouch and is_crouching and can_stand():
		is_crouching = false
		_set_collision_height(tuning.stand_height)


## Your height now over your feet as a share of standing (crouched or crawling less): the wounds
## squash your body's parts down by it.
func height_share() -> float:
	if motion.seated:
		return tuning.crouch_height / tuning.stand_height
	if is_crawling:
		return tuning.crawl_height / tuning.stand_height
	return tuning.crouch_height / tuning.stand_height if is_crouching else 1.0


## Down into a chair (PlayerSeat.sit has put you at its seat): sat height, no crouch or crawl.
func sit_down() -> void:
	_crouch_toggled = false
	_crawl_toggled = false
	_run_latched = false
	is_crouching = false
	is_crawling = false
	is_running = false
	motion.seated = true
	body.seated = true
	_set_collision_height(tuning.crouch_height)


## Up out of it (PlayerSeat.stand has put you clear of it).
func stand_up_from_seat() -> void:
	motion.seated = false
	body.seated = false
	_set_collision_height(tuning.stand_height)


## The chair went from under you: down flat on the floor (the crawl: a tap of crouch, jump or run
## gets you up once PlayerSeat lets you move), your head thrown back a little as you go.
func dumped_from_seat() -> void:
	motion.seated = false
	body.seated = false
	_crawl_toggled = true
	_crouch_toggled = true
	is_crouching = false
	_set_collision_height(tuning.stand_height)
	_update_crouch(true, true)
	add_look(Vector2(0.0, 8.0), false)


## Where you can stand nearest `at` (within `most_m`): on the lowest floor round it (not up on a cot,
## a chair's seat or a table), with room for you standing. `at` itself if nowhere is. #979's playtest
## came round on the doctor's bedside chair, boxed in by its legs, the wall and the cot, and couldn't
## walk off. `most_m`: how far round it to look.
func clear_spot_near(at: Vector3, most_m := 3.0) -> Vector3:
	var space := World.space(self)
	# Room to step off, not just to stand: a stride's width clear all round (a bare fit, the playtest's
	# second spot, was a pocket between the chair, the cot and the wall).
	var shape := CapsuleShape3D.new()
	shape.radius = tuning.radius + 0.3
	shape.height = maxf(tuning.stand_height - 0.3, shape.radius * 2.0)
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.collision_mask = collision_mask
	params.exclude = [get_rid()]
	var best := at
	var best_score := INF
	var rings: Array[float] = [0.0, 0.35, 0.6, 0.9, 1.25, 1.6, 2.0, 2.5, 3.0]
	for r: float in rings:
		if r > most_m:
			break
		var n := 1 if r == 0.0 else 12
		for i in n:
			var a := TAU * float(i) / float(n)
			var c := at + Vector3(cos(a), 0.0, sin(a)) * r
			var ray := PhysicsRayQueryParameters3D.create(Vector3(c.x, at.y + 1.2, c.z), Vector3(c.x, at.y - 1.5, c.z), collision_mask)
			ray.exclude = [get_rid()]
			var hit := space.intersect_ray(ray)
			if hit.is_empty():
				continue
			var floor_y := (hit.position as Vector3).y
			if floor_y < at.y - 0.7:
				continue  # (past a wall, down on the ground outside)
			if r > 0.0:
				# In the same room: nothing between it and `at` at chest height (a wall, a partition).
				var y := floor_y + 1.3
				var see := PhysicsRayQueryParameters3D.create(Vector3(at.x, y, at.z), Vector3(c.x, y, c.z), collision_mask)
				see.exclude = [get_rid()]
				if not space.intersect_ray(see).is_empty():
					continue
			params.transform = Transform3D(Basis(), Vector3(c.x, floor_y + shape.height * 0.5 + 0.12, c.z))
			if not space.intersect_shape(params, 1).is_empty():
				continue
			# The lowest floor first (a tenth of a metre counts), then the nearest.
			var score := snappedf(floor_y, 0.1) * 100.0 + r
			if score < best_score:
				best_score = score
				best = Vector3(c.x, floor_y + 0.05, c.z)
	return best


## True when there is headroom to stand up from a crouch (or to come up to `height`).
func can_stand(height := -1.0) -> bool:
	if height < 0.0:
		height = tuning.stand_height
	var shape := CapsuleShape3D.new()
	shape.radius = tuning.radius * 0.9
	shape.height = maxf(height - 0.12, shape.radius * 2.0)
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.transform = Transform3D(Basis(), global_position + Vector3.UP * (height * 0.5 + 0.08))
	var ex: Array[RID] = [get_rid()]
	ex.append_array(_waded.values())  # (what you're crawling through doesn't keep you down: `_wade`)
	params.exclude = ex
	params.collision_mask = collision_mask
	return World.space(self).intersect_shape(params, 1).is_empty()


func _set_collision_height(height: float, radius := -1.0) -> void:
	var r := tuning.radius if radius < 0.0 else radius
	# A capsule's height is never under its width: the order that keeps it so on the way.
	if r < _body_shape.radius:
		_body_shape.radius = r
		_body_shape.height = height
	else:
		_body_shape.height = height
		_body_shape.radius = r
	collision.position = Vector3(0.0, height * 0.5, 0.0)
	Sight.changed(self, true)  # his capsule, crouched or not


## The eyes where the body carries them (PlayerMotion): steps, lean, dips, the crouch's spring.
## `falling` is how fast you were coming down before this frame's move (m/s).
var _last_y := 0.0

func _update_head(delta: float, falling: float) -> void:
	var speed := get_horizontal_speed()
	var grounded := is_on_floor()
	var aiming := weapon != null and weapon.aiming
	var winded := composure.winded if composure else 0.0
	motion.crawling = is_crawling
	# The ground's rise over the way you go (stairs, slopes), smoothed: the steps shorten on it.
	var rose := global_position.y - _last_y
	_last_y = global_position.y
	var along := speed * delta
	var g := clampf(rose / along, -1.5, 1.5) if grounded and along > 0.002 and absf(rose) < 0.5 else 0.0
	motion.grade = lerpf(g, motion.grade, exp(-delta / 0.15))
	motion.step(tuning, delta, global_basis.inverse() * velocity, grounded, is_crouching, aiming, winded, falling)
	# Flat on the ground the body you see is under you, not round you: put away.
	body.visible = not is_crawling
	_eye_height = motion.eye_height
	# The bob, lean and dips by the comfort setting `view_bob` (0: the eyes ride level; the gun's own
	# ride on the steps stays, and the shot's line keeps the lean's pitch: WeaponViewmodel).
	var bob := Settings.view_bob
	head.position = Vector3(motion.head_pos.x * bob, _eye_height + motion.head_pos.y * bob, motion.head_pos.z * bob)
	if shove:
		head.position += shove.view_offset()  # (the kick's lean back, lunge and jar, #1882: never scaled away)
	# The lean's pitch (and a kick's look down) goes on top of yours by its change, so whoever else
	# turns the head keeps it.
	var kick_look := shove.view_pitch() if shove else 0.0
	head.rotation.x += deg_to_rad(motion.head_turn.x * bob + kick_look - _tilt)
	_tilt = motion.head_turn.x * bob + kick_look
	head.rotation.z = deg_to_rad(motion.head_turn.z * bob + (shove.view_roll() if shove else 0.0))
	var crouch_amount := inverse_lerp(tuning.stand_eye_height, tuning.crouch_eye_height, _eye_height)
	# The legs: widest apart as each foot comes down.
	body.update_pose(delta, speed, clampf(crouch_amount, 0.0, 1.0), grounded, motion.steps + 0.5, _pitch)
	if shove:
		body.kick_leg(shove.leg(), shove.leg_room if shove.move == &"kick" else 99.0)
