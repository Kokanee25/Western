class_name WeaponViewmodel
extends Node3D
## What every gun in the player's hands shares: whether it's out, the wound limits on it, pulling
## back from walls (the tuck), where a shot starts and which way it goes, sounds. Each gun sits
## under the player's camera; only the `selected` one reads the controls and moves the camera.
## Subclasses set `_pose_pos`/`_pose_rot` (where the gun is heading) and `_muzzle_local`.
## Nobody holds a gun dead still: it wanders (`sway`: a slow drift, breathing, a fine shake),
## more from the hip, winded or rattled (PlayerComposure), less crouched or once the sights have
## been held still a moment, and the shot goes where the barrel points, not where you look.

## Up close to a wall (or a person) the gun comes back to the chest instead of pushing through: its
## clearance and range are PlayerTuning's (`tuck_margin`, `tuck_range`).
## What the gun can't pass through: the world and living people (not debris, not the player).
const TUCK_MASK := Layers.WORLD | Layers.PEOPLE

## The gun in your hands (the others are put away). The player switches them.
var selected := true
## A weapon: out in your hand, people take it as a threat (a drawn gun, a stick of dynamite); a
## water bucket isn't one.
var armed := true
var drawn := true
var aiming := false
## Wounds: hands busy pressing on a wound, or the gun arm can't hold it (PlayerWounds sets these).
var hands_busy := false
## Why the hands are busy, when it isn't a wound (sat at a table): PlayerWounds sets it.
var busy_why := ""
var arm_disabled := false
## Why the arm can't hold it, in plain words (PlayerWounds sets it with `arm_disabled`).
var arm_why := ""
## Extra wobble from pain, shock and a wounded arm, degrees.
var extra_spread := 0.0
## Tests and scripted scenes drive the gun without a captured mouse.
var needs_captured_mouse := true
## 0 = gun out in its pose, 1 = pulled right back against a wall. Smoothed; see _probe_wall().
var tuck := 0.0
## Where the last shot started (tests check it can't start beyond a wall).
var last_shot_origin := Vector3.ZERO
## Where the barrel's wandered off your line of sight (degrees: x to the right, y up). The shot
## goes with it.
var sway := Vector2.ZERO
## Seconds the sights have been held still (settles the sway).
var steady := 0.0
## How much this gun wanders, against a revolver held out at arm's length.
var sway_factor := 1.0
## How much of the fine shake reaches the muzzle (a rifle in the shoulder, the cheek on the comb and
## both hands on it, damps it; the revolver and the coach gun keep all of it).
var shake_factor := 1.0
## Tests: hold it dead still (no sway at all).
var steady_hands := false
## The wander itself (Sway: the same model the gang's guns use, GunHand).
var sway_model := Sway.new(9001)

var _player: Player
## The gun's dice: a fixed seed unless the gun sets its own before _setup_common (a new
## generator's own seed is random: a thrown stick's tumble differed each run of the same fight).
var _rng := RandomNumberGenerator.new()
var _pose_pos := Vector3.ZERO
var _pose_rot := Vector3.ZERO
## 0 = put away, 1 = in the hands.
var _draw := 1.0
var _tuck_target := 0.0
var _muzzle_local := Vector3(0, 0.02, -0.3)
var _probe_shape := SphereShape3D.new()
var _sounds := {}
## The camera's resting FOV (Player.apply_fov keeps it to Settings.fov).
var _base_fov := 75.0
## The FOV the guns' `aim_fov`s were tuned against (#1851): aiming narrows by aim_fov / this of the
## set FOV, so the zoom is the same share at any setting (the revolver 58 of 75: to 77% of it).
const AIM_FOV_REFERENCE := 75.0
## The kick (GunKick): the gun in your hands, and your view.
var kick := GunKick.new()
var view_kick := GunKick.new()
## Its own dice, so the shots' spread draws stay as they were.
var _kick_rng := RandomNumberGenerator.new()
## What's left of the view's climb to hand to your pitch (degrees), and how fast (seconds).
var _climb_left := 0.0
const CLIMB_TIME := 0.12
var _cam_base := Vector3.ZERO
## The viewmodel's own field of view (vertical degrees; 0: the world camera's). Shooters draw the
## gun in hand with a narrower one than the world's, so it's big without being pulled into the lens
## and stretched. Here the world's camera draws it, scaled across the view about the eye (x and y
## by tan(world/2) / tan(own/2), depth kept): that projects every point of it exactly where a
## camera of `view_fov` would, with no second pass, and keeps its line through the screen's centre
## (the sights stay on it). Set by each gun (#1014).
var view_fov := 0.0
## How it's carried on the move (#1885, GunCarry; null: a thing that isn't, the bucket, the stick).
var carry: GunCarry


func _init() -> void:
	_rng.seed = 1


func _setup_common() -> void:
	_player = _find_player()
	_kick_rng.seed = _rng.seed + 1882
	var cam := get_parent() as Camera3D
	if cam:
		_base_fov = cam.fov
		_cam_base = cam.position
	_probe_shape.radius = 0.03
	_add_fill()
	_mark_held.call_deferred()


## A soft warm light on what's in your hands only (the painter's fill: the street painting lights the
## revolver's side even with the sun behind it, where the scene's light alone left it black). It
## follows the daylight so a gun in the dark stays dark.
## #1557: it was 0.55, a flat warm light with no shadow that sat on the hand and gun whatever the
## scene did, which is much of why they read as pasted on (and why a hand glowed in a lamplit room).
## The scene's own lights, shadows and sky light the held layer now (it is an ordinary layer to them);
## this is only the little a man's own shirt front and the ground bounce back at what he holds.
const FILL_ENERGY := 0.10
var _fill: OmniLight3D
## The glint (#1031): a small light by your eye, on the held layer, that lights the steel's sheen and
## little else (its diffuse low, its specular high). Blued steel takes almost no diffuse light, so a
## gun lit only from the side or behind read flat black at night and a mirror of the sky by day; real
## eyes see a soft highlight roll over the cylinder and the receiver as the gun turns. Where it sits
## from the eye (camera space) and its strength, following the daylight as the fill does.
const GLINT_AT := Vector3(0.12, 0.1, 0.0)
## #1557: energy 0.15 and specular 6 drew a glossy rim on every edge of the steel. The worn gun's own
## surfaces take light now (its patina is no mirror), so the glint is a faint one.
const GLINT_ENERGY := 0.05
const GLINT_SPECULAR := 2.0
var _glint: OmniLight3D


func _add_fill() -> void:
	_fill = OmniLight3D.new()
	_fill.name = "HeldFill"
	_fill.light_color = Color(1.0, 0.9, 0.8)
	_fill.light_energy = FILL_ENERGY
	_fill.omni_range = 1.6
	_fill.omni_attenuation = 1.0
	_fill.light_cull_mask = Layers.VIS_HELD
	_fill.shadow_enabled = false
	_fill.light_specular = 0.6
	_fill.position = Vector3(-0.1, 0.3, -0.25)
	add_child(_fill)
	_glint = OmniLight3D.new()
	_glint.name = "HeldGlint"
	_glint.light_color = Color(1.0, 0.93, 0.84)
	_glint.light_energy = GLINT_ENERGY
	_glint.light_specular = GLINT_SPECULAR
	_glint.omni_range = 1.5
	_glint.omni_attenuation = 0.5
	_glint.light_cull_mask = Layers.VIS_HELD
	_glint.shadow_enabled = false
	add_child(_glint)


func _mark_held() -> void:
	for mi in find_children("*", "MeshInstance3D", true, false):
		Layers.hold(mi as MeshInstance3D)


func _update_fill() -> void:
	if _fill == null:
		return
	var day := get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	var daylight := day.get_daylight() if day else 1.0
	_fill.light_energy = FILL_ENERGY * (0.15 + 0.85 * daylight)
	_glint.light_energy = GLINT_ENERGY * (0.4 + 0.6 * daylight)


## How much the gun is scaled across the view for `view_fov` (1: drawn as the world is).
func view_scale() -> float:
	var cam := get_parent() as Camera3D
	if view_fov <= 0.0 or cam == null:
		return 1.0
	return tan(deg_to_rad(cam.fov) * 0.5) / tan(deg_to_rad(view_fov) * 0.5)


## Sets the gun's place under the camera (camera space: metres, degrees as `rotation_degrees`),
## drawn at `view_fov`.
func _set_view(pos: Vector3, rot_deg: Vector3) -> void:
	var t := Transform3D(Basis.from_euler(rot_deg * (PI / 180.0)), pos)
	var k := view_scale()
	if not is_equal_approx(k, 1.0):
		t = Transform3D(Basis.from_scale(Vector3(k, k, 1.0)), Vector3.ZERO) * t
	transform = t
	if _glint:
		_glint.position = t.affine_inverse() * GLINT_AT


func _find_player() -> Player:
	var n := get_parent()
	while n and not n is Player:
		n = n.get_parent()
	return n as Player


## A sound of this gun's, played by `_play(as_id)` (`as_id` defaults to `id`: the synth sound's name).
func _add_sound(id: StringName, loud := false, as_id: StringName = &"") -> void:
	var key := as_id if as_id != &"" else id
	var p := AudioStreamPlayer3D.new()
	p.name = "Sound_" + key
	p.stream = SynthSounds.get_sound(id)
	p.unit_size = 25.0 if loud else 2.0
	p.max_db = 6.0 if loud else 0.0
	p.volume_db = 0.0 if loud else -6.0
	add_child(p)
	_sounds[key] = p


func _play(id: StringName) -> void:
	var p: AudioStreamPlayer3D = _sounds.get(id)
	if p:
		p.play()


## Put it away (holstered, slung) or bring it out; each gun does its own.
func put_away() -> void:
	drawn = false
	aiming = false


func take_out() -> void:
	drawn = true


## Fully in the hands and ready to use.
func is_ready_in_hand() -> bool:
	return selected and drawn and _draw >= 0.9


## Why it can't be used now, in plain words ("" when it can): said on the screen and in the bridge's
## answers (#595: a broken gun arm put the revolver away, and draw, shoot and reload did nothing,
## without a word).
func why_not_usable() -> String:
	if arm_disabled:
		return arm_why if arm_why != "" else "your arm won't hold it"
	if hands_busy:
		return busy_why if busy_why != "" else "your hands are pressing on a wound"
	return ""


## Why `action` (fire, reload, aim) won't do what you meant, in plain words ("" when it will):
## the gun you can't hold first (`why_not_usable`), then one that's put away, then the gun's own
## (`_why_not`: out of cartridges). #607: `press reload` with none left, or with the gun put away,
## did nothing without a word.
func why_not(action: StringName) -> String:
	var why := why_not_usable()
	if why != "":
		return why
	if not selected:
		return ""
	if not drawn and action in [&"fire", &"reload", &"aim", &"cock"]:
		return "your gun's put away"
	return _why_not(action)


func _why_not(_action: StringName) -> String:
	return ""


## Fully put away (switching guns waits for this).
func is_put_away() -> bool:
	return _draw <= 0.02


## How long it's been put away, out of sight (s), and past this its springs have settled.
var _away_s := 0.0
const AWAY_SETTLED_S := 1.0


## Put away and settled (#2145): nothing of it to see, sway or pose till it's drawn again, only the camera
## it moves while it's the gun chosen (`_animate_camera`). Asked each frame once `visible` is set.
func _put_by(delta: float) -> bool:
	_away_s = 0.0 if visible or drawn else _away_s + delta
	return _away_s > AWAY_SETTLED_S


func _physics_process(_delta: float) -> void:
	for f in _due:
		f.call()
	_due.clear()
	if carry and not (drawn and selected):
		carry.held_shot = 0.0
	elif carry and carry.take_shot() and is_ready_in_hand():
		_raised_shot()
	_tuck_target = _probe_wall()
	_update_fill()


## Shots fired outside the physics frame (the trigger read in _process, a tool's pull_trigger):
## each leaves in the next tick, its line, sway and kick read then, so the ball flies by the
## query rule (World.space) and in the same tick order every run.
var _due: Array[Callable] = []


func _in_tick(f: Callable) -> void:
	if Engine.is_in_physics_frame():
		f.call()
	else:
		_due.append(f)


## How far the gun must pull back so the muzzle, in the pose it's heading for, stops short of
## whatever is in front: a small sphere swept from the eye to where the muzzle would be.
func _probe_wall() -> float:
	var cam := get_parent() as Node3D
	if cam == null or not is_inside_tree() or _draw < 0.5:
		return 0.0
	var pose_basis := Basis.from_euler(_pose_rot * (PI / 180.0), EULER_ORDER_YXZ)
	var muzzle_cam := Transform3D(pose_basis, _pose_pos) * _muzzle_local
	var reach := muzzle_cam.length()
	if reach < 0.01:
		return 0.0
	var tt := _tuning()
	var margin := tt.tuck_margin
	var from := cam.global_position
	var to := cam.global_transform * (muzzle_cam * ((reach + margin) / reach))
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _probe_shape
	q.transform = Transform3D(Basis.IDENTITY, from)
	q.motion = to - from
	q.collision_mask = TUCK_MASK
	if _player:
		q.exclude = [_player.get_rid()]
	var fractions := World.space(self).cast_motion(q)
	var free := fractions[0] * (reach + margin)
	return clampf((reach + margin - free) / maxf(tt.tuck_range, 0.001), 0.0, 1.0)


func _can_act() -> bool:
	return selected and not (_player and not _player.input_enabled)


## Mouse buttons only count once the game has the mouse (the click that grabs it shouldn't fire).
## Keys, pads and touch always work.
func _mouse_ready() -> bool:
	if not needs_captured_mouse or DisplayServer.get_name() == "headless" or DisplayServer.is_touchscreen_available():
		return true
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


func _pressed_by_mouse_only(action: StringName) -> bool:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventMouseButton and Input.is_mouse_button_pressed((ev as InputEventMouseButton).button_index):
			return true
	return false


func _action_ok(action: StringName) -> bool:
	return _mouse_ready() or not _pressed_by_mouse_only(action)


## Where a shot from `muzzle` starts and which way it goes. The gun's sights are regulated for one
## range (`_load().zero`): the ball leaves raised just enough to fall back onto your line of sight
## (turned by the sway) there, so it's a little high closer in and drops away below it further
## out, as a real gun's does. Never starting beyond a wall between the eye and the muzzle.
## Returns [origin, direction, exclude].
func _shot_line(muzzle: Vector3) -> Array:
	var cam := get_viewport().get_camera_3d() if get_viewport() else null
	var origin := muzzle
	var aim_dir := -global_transform.basis.z
	var aim_point := origin + aim_dir * 60.0
	var exclude: Array[RID] = []
	if _player:
		exclude.append(_player.get_rid())
	if cam:
		PartsSync.along(cam.global_position, origin)
		var q0 := PhysicsRayQueryParameters3D.create(cam.global_position, origin, Layers.BULLETS)
		q0.exclude = exclude
		var blocked := World.space(self).intersect_ray(q0)
		if not blocked.is_empty():
			origin = blocked.position + (cam.global_position - blocked.position).normalized() * 0.01
		# Where the barrel's pointing: your line of sight, turned by the sway and by what's left of
		# the last shot's kick (fire again before it's settled and it goes high). The line of sight
		# is the camera's as the game means it: what the comfort settings held back of the view's
		# kick and the head's lean is put back here, so they never move the ball (#1443).
		# And what's left of the carry's turn (#1885: a shot waits for the gun to come up, so it's
		# a fraction of a degree, but it's where the barrel points).
		var off := sway + Vector2(kick.yaw, kick.pitch) + comfort_held_back() \
				+ (carry.aim_off() if carry else Vector2.ZERO)
		aim_dir = cam.global_transform.basis * (Basis.from_euler(Vector3(deg_to_rad(off.y), deg_to_rad(-off.x), 0.0)) * Vector3.FORWARD)
		var cartridge := _load()
		if not cartridge.is_empty():
			last_shot_origin = origin
			return [origin, zeroed(origin, cam.global_position, aim_dir, cartridge), exclude]
		aim_point = cam.global_position + aim_dir * 80.0
		PartsSync.along(cam.global_position, aim_point)
		var q := PhysicsRayQueryParameters3D.create(cam.global_position, aim_point, Layers.BULLETS)
		q.exclude = exclude
		var hit := World.space(self).intersect_ray(q)
		if not hit.is_empty() and cam.global_position.distance_to(hit.position) > 0.6:
			aim_point = hit.position
	last_shot_origin = origin
	return [origin, (aim_point - origin).normalized(), exclude]


## The way a ball leaves the barrel at `origin` with the sights (at `eye`) along `sight`: towards
## the point on the line of sight at the zero, raised by the drop it'll have by then.
func zeroed(origin: Vector3, eye: Vector3, sight: Vector3, cartridge: Dictionary) -> Vector3:
	var zero_point := eye + sight * float(cartridge.zero)
	var base := (zero_point - origin).normalized()
	var raise := _ballistics().holdover(origin.distance_to(zero_point), cartridge.speed, cartridge.mass,
			cartridge.diameter, cartridge.form)
	var axis := base.cross(Vector3.UP)
	if axis.length() < 1e-4:
		return base
	return base.rotated(axis.normalized(), raise)


## The load this gun fires and the range its sights are regulated for: {speed, mass, diameter,
## form, zero}; {} = no sights (it just goes where you look).
func _load() -> Dictionary:
	return {}


## The player's dials (PlayerTuning), or the defaults with no player.
func _tuning() -> PlayerTuning:
	if _player and _player.tuning:
		return _player.tuning
	if _default_tuning == null:
		_default_tuning = PlayerTuning.new()
	return _default_tuning


var _default_tuning: PlayerTuning


## Wander the barrel this frame (call from the gun's _process).
func _update_sway(delta: float) -> void:
	var t := _tuning()
	var moving := _player.get_horizontal_speed() if _player else 0.0
	if aiming and moving < 0.5:
		steady += delta
	else:
		steady = 0.0
	var scale := _player.composure.sway_scale() if _player and _player.composure else 1.0
	var winded := _player.composure.winded if _player and _player.composure else 0.0
	# Drink in you, the aim takes longer to settle (#1292, PlayerDrink.settle_scale).
	var settle := t.settle_time * (_player.drink.settle_scale() if _player and _player.drink else 1.0)
	var amp := (t.sway_aim if aiming else t.sway_hip) * lerpf(t.unsettled, 1.0, clampf(steady / maxf(settle, 0.01), 0.0, 1.0))
	if _player and _player.is_crouching:
		amp *= t.crouch_sway
	amp = (amp + moving * t.move_sway) * scale * sway_factor
	# Breathing deeper and faster when winded; a fine shake that a hurt arm and a flinch (`_wobble`)
	# and being rattled make worse. It's all a hurt hold does to the ball: no random cone (#1443).
	var breath := t.breath * (1.0 + winded * 1.5) * (t.crouch_sway if _player and _player.is_crouching else 1.0)
	var shake := (t.tremor + _wobble() * t.wobble_shake) * scale * shake_factor
	var s := sway_model.step(delta, amp, breath, t.breath_rate, 1.0 + winded * 1.5, shake)
	# The body carries the gun too: it lags your turns and rides your steps (PlayerMotion).
	var body := _player.motion.hand_turn * (carry.lag() if carry else 1.0) if _player else Vector2.ZERO
	sway = Vector2.ZERO if steady_hands else s + body


## Where the body has pushed the gun off its pose this frame (m: the steps, a landing, a push off).
func _body_pos() -> Vector3:
	return _player.motion.hand_pos * (carry.bob() if carry else 1.0) if _player and not steady_hands else Vector3.ZERO


## The carry this frame (#1885): from the player's gait, the sights and a kick. Call from the gun's
## _process before posing it.
func _step_carry(delta: float) -> void:
	if carry == null:
		return
	if aiming:
		carry.used()
	var want := Vector2.ZERO
	var steps := 0.0
	var stride := 0.0
	var landed := 0.0
	if _player and not steady_hands:
		var t := _tuning()
		var speed := _player.get_horizontal_speed()
		var kicking := _player.shove != null and _player.shove.move == &"kick"
		want = carry.target(speed, t.walk_speed, t.run_speed, _player.is_crouching, aiming or _working(), kicking)
		steps = _player.motion.steps
		stride = clampf(speed / maxf(t.walk_speed, 0.01), 0.0, 1.0)
		landed = _player.motion.landed
	carry.step(delta, want, steps, stride, landed)


## The carry's place and turn on top of the gun's pose (camera space: m, degrees as rotation_degrees).
func _carry_pos() -> Vector3:
	return carry.pos if carry else Vector3.ZERO


func _carry_rot() -> Vector3:
	return carry.rot if carry else Vector3.ZERO


## A squeeze with the gun carried low (#1885): kept till it's up (GunCarry.hold_shot). True: wait.
func _waits_to_raise() -> bool:
	return carry != null and drawn and carry.hold_shot()


## Working the gun (loading): held up in front, not carried.
func _working() -> bool:
	return false


## The kept squeeze, now the gun's up: each gun pulls its trigger.
func _raised_shot() -> void:
	pass


## The body's turn of what's in your hands, for a held thing that doesn't sway (degrees).
func _body_rotation() -> Vector3:
	var turn := _player.motion.hand_turn if _player and not steady_hands else Vector2.ZERO
	return Vector3(turn.y, -turn.x, 0.0)


## A flinch: the gun jerks off line (degrees), then comes back.
func jerk(degrees: float, rng: RandomNumberGenerator) -> void:
	if steady_hands:
		return
	sway_model.add_jerk(degrees, rng)
	steady = 0.0


## The gun's just gone off (or been jolted): the hold has to settle again.
func _unsettle() -> void:
	steady = 0.0


## The sway as a turn of the gun as drawn (degrees, for rotation_degrees: x pitch up, y yaw left),
## by the comfort setting `Settings.gun_sway` (the ball keeps the whole of `sway`).
func _sway_rotation() -> Vector3:
	return Vector3(sway.y, -sway.x, 0.0) * Settings.gun_sway


## What the comfort settings keep off the camera that the shot's line still takes (degrees: x to the
## right, y up): the view's kick at less than `Settings.view_kick`, and the head's lean (its pitch)
## at less than `Settings.view_bob` (Player._update_head).
func comfort_held_back() -> Vector2:
	var held := Vector2(view_kick.yaw, view_kick.pitch) * (1.0 - Settings.view_kick)
	if _player and _player.motion:
		held.y += _player.motion.head_turn.x * (1.0 - Settings.view_bob)
	return held


## How unsteady the hold is beyond the calm sway (degrees): wounds (extra_spread) and a fresh flinch.
## It goes into the barrel's shake (`wobble_shake`), never as a random cone on the ball.
func _wobble() -> float:
	return extra_spread + (_player.composure.extra_spread() if _player and _player.composure else 0.0)


func _ballistics() -> Ballistics:
	var b := get_tree().get_first_node_in_group(&"ballistics") as Ballistics
	if b == null:
		b = Ballistics.new()
		b.name = "Ballistics"
		var host: Node = _player.get_parent() if _player else get_tree().current_scene
		host.add_child(b)
	return b


## The shot's shove, from the gun's tuning (RevolverTuning / ShotgunTuning share the names):
## the gun climbs in your hands and your view goes with it, each a little different every shot.
func _kick_shot(t: Resource) -> void:
	if carry:
		carry.used()
	var vary := 1.0 + clampf(_kick_rng.randfn(0.0, float(t.get(&"kick_variation"))), -0.35, 0.35)
	var held := float(t.get(&"kick_aimed")) if aiming else 1.0
	kick.rise = float(t.get(&"kick_rise"))
	kick.damping = float(t.get(&"kick_damping"))
	kick.fire(float(t.get(&"kick_degrees")) * held * vary,
			_kick_rng.randfn(0.0, float(t.get(&"kick_side_degrees"))),
			float(t.get(&"kick_roll_degrees")) * vary * _kick_rng.randf_range(0.6, 1.2),
			float(t.get(&"kick_back")) * vary)
	var shouldered: Variant = t.get(&"view_kick_shouldered")
	var view_deg := float(shouldered) if aiming and shouldered != null else float(t.get(&"view_kick_degrees"))
	view_kick.rise = float(t.get(&"view_kick_rise"))
	view_kick.damping = kick.damping
	view_kick.fire(view_deg * vary, _kick_rng.randfn(0.0, float(t.get(&"kick_side_degrees")) * 0.3), 0.0,
			float(t.get(&"view_kick_back")) * (1.0 if aiming else 0.4) * vary)
	_climb_left += float(t.get(&"view_climb_degrees")) * vary


## The camera's kick and zoom; only the gun in your hands moves the camera.
func _animate_camera(delta: float, aim_fov: float) -> void:
	var cam := get_parent() as Camera3D
	if cam == null or not selected:
		return
	view_kick.step(delta)
	# And a blast's shake on top (PlayerWounds.view_shake, #596 step 2: the view, not your aim).
	var shook: Vector3 = _player.wounds.view_shake if _player and _player.wounds else Vector3.ZERO
	# The view's kick by the comfort setting (0: the camera holds still; the shot's line keeps it,
	# `comfort_held_back`).
	var k := Settings.view_kick
	# (Set only as it changes: each set moves every gun hung under the camera, #2145.)
	var turn := Vector3(deg_to_rad(view_kick.pitch * k + shook.x), deg_to_rad(-view_kick.yaw * k + shook.y), cam.rotation.z)
	if not cam.rotation.is_equal_approx(turn):
		cam.rotation = turn
	var at := _cam_base + Vector3(0.0, 0.0, view_kick.back * k)
	if not cam.position.is_equal_approx(at):
		cam.position = at
	# What doesn't come back: handed to your own pitch over a moment, not in one jump.
	if _climb_left > 0.0 and _player:
		var give := _climb_left * (1.0 - exp(-delta / CLIMB_TIME))
		if _climb_left < 0.01:
			give = _climb_left
		_climb_left -= give
		_player.add_look(Vector2(0.0, give), false)
	var aimed := _base_fov * aim_fov / AIM_FOV_REFERENCE
	# (And closed in a little while you look toward a noise: PlayerNoiseLook, #1868.)
	var closer: float = _player.noise_look.zoom if _player and _player.noise_look else 1.0
	cam.fov = lerpf(cam.fov, (aimed if aiming else _base_fov) * closer, 1.0 - exp(-delta * 10.0))
