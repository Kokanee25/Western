extends TestCase
## The comfort settings (combat C3b, #1443; Sean 2026-11-28): volume, view kick, view bob and the
## gun's sway as drawn, each from off to full. Saved; at "off" the camera holds still through a shot
## and the ball goes where it did at full; the bob and the drawn sway come off the view, not the ball.

const GUN_ACTIONS := [&"fire", &"aim", &"cock", &"reload", &"holster", &"move_forward"]
const FILE := "user://test_comfort.cfg"

var street: Node3D
var player: Player
var gun: RevolverViewmodel
var shots: Array[Vector3] = []


func before_each() -> void:
	for k: StringName in Settings.COMFORT:
		Settings.set(k, 1.0)
	await _street()


func after_each() -> void:
	Settings.fov = Settings.FOV_DEFAULT
	for a in GUN_ACTIONS:
		Input.action_release(a)
	for k: StringName in Settings.COMFORT:
		Settings.set(k, 1.0)
	Settings._apply_volume()
	if Events.shot_fired.is_connected(_on_shot):
		Events.shot_fired.disconnect(_on_shot)
	if is_instance_valid(street):
		street.queue_free()
	await physics_frames(2)


func _street() -> void:
	if is_instance_valid(street):
		if Events.shot_fired.is_connected(_on_shot):
			Events.shot_fired.disconnect(_on_shot)
		street.queue_free()
		await physics_frames(2)
	street = load("res://scenes/test_street.tscn").instantiate()
	add_child(street)
	player = street.get_node(^"Player")
	gun = player.revolver()
	gun.needs_captured_mouse = false
	gun.tuning = gun.tuning.duplicate()
	gun.tuning.misfire_chance = 0.0
	gun.state.tuning = gun.tuning
	player.select_weapon(gun)
	gun.take_out()
	await wait_until(func() -> bool: return gun.is_ready_in_hand(), 60)
	player.global_position = street.get_node(^"TargetBoard").global_position + Vector3(-16.0, 0.0, 0.0)
	player.rotation = Vector3(0, deg_to_rad(-90), 0)
	player.velocity = Vector3.ZERO
	shots.clear()
	Events.shot_fired.connect(_on_shot)
	await physics_frames(5)


func _on_shot(_origin: Vector3, dir: Vector3, shooter: Node) -> void:
	if shooter == player:
		shots.append(dir)


func test_each_setting_is_saved() -> void:
	var want := {&"master_volume": 0.4, &"view_kick": 0.0, &"view_bob": 0.25, &"gun_sway": 0.5}
	for k: StringName in want:
		Settings.set_comfort(k, want[k])
	Settings.save_to_disk(FILE)
	for k: StringName in Settings.COMFORT:
		Settings.set(k, 1.0)
	Settings.load_from_disk(FILE)
	for k: StringName in want:
		check_near(float(Settings.get(k)), want[k], 0.0001, "%s saved and read back" % k)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	Settings.set_comfort(&"view_kick", 3.0)
	check_near(Settings.view_kick, 1.0, 0.0001, "held to 0..1")


## The field of view (#1851): 60 the standard, saved, held to 55..90, and the camera follows it.
func test_fov_is_saved_and_held_in_range() -> void:
	check_near(Settings.FOV_DEFAULT, 60.0, 0.001, "60 the standard (Sean, 2026-12-11)")
	Settings.set_fov(72.0)
	Settings.save_to_disk(FILE)
	Settings.fov = Settings.FOV_DEFAULT
	Settings.load_from_disk(FILE)
	check_near(Settings.fov, 72.0, 0.001, "saved and read back")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	Settings.set_fov(20.0)
	check_near(Settings.fov, 55.0, 0.001, "held to 55 at least")
	Settings.set_fov(140.0)
	check_near(Settings.fov, 90.0, 0.001, "held to 90 at most")
	check_near(Settings.fov_across(60.0), 91.5, 0.1, "60 up and down is about 91 across at 16:9")


func test_fov_moves_the_camera_and_the_aim_by_its_share() -> void:
	check_near(player.camera.fov, Settings.FOV_DEFAULT, 0.5, "the camera starts at the standard")
	Settings.set_fov(80.0)
	await physics_frames(30)
	check_near(player.camera.fov, 80.0, 0.5, "the camera follows the setting")
	Input.action_press(&"aim")
	await physics_frames(90)
	var want := 80.0 * gun.tuning.aim_fov / WeaponViewmodel.AIM_FOV_REFERENCE
	check_near(player.camera.fov, want, 0.5, "aimed: the revolver's share of the set FOV (%.1f)" % want)
	Input.action_release(&"aim")
	await physics_frames(90)
	check_near(player.camera.fov, 80.0, 0.5, "back to the set FOV")


func test_volume_is_the_master_bus() -> void:
	var master := AudioServer.get_bus_index(&"Master")
	Settings.set_comfort(&"master_volume", 0.5)
	check_near(AudioServer.get_bus_volume_db(master), linear_to_db(0.5), 0.01, "half: -6 dB on Master")
	check(not AudioServer.is_bus_mute(master), "not muted")
	Settings.set_comfort(&"master_volume", 0.0)
	check(AudioServer.is_bus_mute(master), "off: muted")
	Settings.set_comfort(&"master_volume", 1.0)
	check_near(AudioServer.get_bus_volume_db(master), 0.0, 0.01, "full: 0 dB")


## Cock, fire, and 12 frames on fire again (the first shot's kick and climb not settled): the second
## ball's way in the player's own space, and how far the camera moved under the head meanwhile.
func _two_shots() -> Dictionary:
	gun.steady_hands = true
	Input.action_press(&"aim")
	await physics_frames(60)
	Settings.auto_cock = true
	await wait_until(func() -> bool: return gun.state.ready() and gun.state.hammer == RevolverState.Hammer.FULL_COCK, 60)
	await physics_frames(20)
	var cam := player.camera
	var rest := [cam.rotation, cam.position]
	var moved := 0.0
	gun.pull_trigger()
	for i in 40:
		await physics_frames(1)
		moved = maxf(moved, (cam.rotation - (rest[0] as Vector3)).length() + (cam.position - (rest[1] as Vector3)).length())
	# Again before it's all settled: the auto-cock's hammer is back by now.
	await wait_until(func() -> bool: return gun.state.ready() and gun.state.hammer == RevolverState.Hammer.FULL_COCK, 60)
	gun.pull_trigger()
	await wait_until(func() -> bool: return shots.size() >= 2, 30)
	Settings.auto_cock = false
	Input.action_release(&"aim")
	return {"dir": player.global_basis.inverse() * shots[-1] if shots.size() >= 2 else Vector3.ZERO, "moved": moved,
			"shots": shots.size()}


func test_view_kick_off_holds_the_camera_and_not_the_ball() -> void:
	var auto := Settings.auto_cock
	var full := await _two_shots()
	await _street()
	Settings.set_comfort(&"view_kick", 0.0)
	var off := await _two_shots()
	Settings.auto_cock = auto
	check_eq(int(full.shots), 2, "two shots at full")
	check_eq(int(off.shots), 2, "two shots off")
	check(float(full.moved) > 0.005, "at full the view kicks (%.4f)" % full.moved)
	check(float(off.moved) < 1e-5, "off, the camera holds still under the head through the shot (%.6f)" % off.moved)
	var apart := rad_to_deg((full.dir as Vector3).angle_to(off.dir))
	check(apart < 0.05, "the follow-up ball goes where it did at full (%.3f° apart)" % apart)


func test_view_bob_off_keeps_the_eyes_level() -> void:
	Settings.set_comfort(&"view_bob", 0.0)
	var head := player.camera.get_parent() as Node3D
	Input.action_press(&"move_forward")
	var spread := 0.0
	var lo := INF
	var hi := -INF
	for i in 90:
		await physics_frames(1)
		if i > 20:
			lo = minf(lo, head.position.y)
			hi = maxf(hi, head.position.y)
			spread = maxf(spread, absf(head.position.x) + absf(head.rotation.z))
	Input.action_release(&"move_forward")
	check(player.motion.steps > 1.0, "he walked (%.1f steps)" % player.motion.steps)
	check(hi - lo < 0.001 and spread < 1e-4, "off: no bob, sway or roll on the eyes (%.4f m, %.5f)" % [hi - lo, spread])
	# The lean's pitch is kept off the view, but the shot's line still takes it.
	check_near(gun.comfort_held_back().y, player.motion.head_turn.x, 0.0001, "the ball keeps the lean")
	Settings.set_comfort(&"view_bob", 1.0)
	lo = INF
	hi = -INF
	Input.action_press(&"move_forward")
	for i in 60:
		await physics_frames(1)
		lo = minf(lo, head.position.y)
		hi = maxf(hi, head.position.y)
	Input.action_release(&"move_forward")
	check(hi - lo > 0.005, "at full the head bobs (%.3f m)" % (hi - lo))


func test_gun_sway_off_is_the_drawn_gun_only() -> void:
	gun.steady_hands = false
	await physics_frames(30)
	Settings.set_comfort(&"gun_sway", 0.0)
	await physics_frames(5)
	check(gun.sway.length() > 0.001, "the barrel still wanders (%.3f°): the ball goes with it" % gun.sway.length())
	check(gun._sway_rotation().length() < 1e-6, "but the gun's drawn still")
	Settings.set_comfort(&"gun_sway", 1.0)
	check(gun._sway_rotation().length() > 0.001, "at full it's drawn wandering")
