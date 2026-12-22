extends TestCase
## The first-person controller on a flat test floor: walk, run, strafe, look (mouse and stick),
## crouch (and not standing up under a low ceiling), jump and gravity.

const ACTIONS := [&"move_forward", &"move_back", &"move_left", &"move_right", &"run", &"run_toggle",
		&"crouch", &"crouch_toggle", &"jump", &"look_left", &"look_right", &"look_up", &"look_down"]

var arena: Node3D
var player: Player


func before_each() -> void:
	arena = Node3D.new()
	arena.name = "Arena"
	get_tree().root.add_child(arena)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position.y = -0.5
	arena.add_child(floor_body)
	player = load("res://scenes/player.tscn").instantiate()
	arena.add_child(player)
	await physics_frames(10)


func after_each() -> void:
	for a in ACTIONS:
		Input.action_release(a)
	arena.queue_free()
	await physics_frames(2)


func _hold(action: StringName, frames: int, strength := 1.0) -> void:
	Input.action_press(action, strength)
	await physics_frames(frames)
	Input.action_release(action)


func test_starts_on_the_floor() -> void:
	check(player.is_on_floor(), "standing on the floor")
	check_near(player.global_position.y, 0.0, 0.05, "feet at floor height")


func test_walks_forward() -> void:
	var start := player.global_position
	Input.action_press(&"move_forward")
	await physics_frames(60)
	var speed := player.get_horizontal_speed()
	Input.action_release(&"move_forward")
	var moved := player.global_position - start
	check_near(speed, player.tuning.walk_speed, 0.05, "walk speed")
	check(moved.z < -2.0, "moved forward (-Z) %s" % moved)
	check_near(moved.x, 0.0, 0.01, "no sideways drift")


func test_runs_faster_than_walking() -> void:
	Input.action_press(&"move_forward")
	Input.action_press(&"run")
	await physics_frames(100)  # it builds: to a walk, then on to a run (PlayerTuning.run_build)
	check(player.is_running, "running")
	check_near(player.get_horizontal_speed(), player.tuning.run_speed, 0.05, "run speed")


func test_controller_run_toggle_latches_until_stopping() -> void:
	Input.action_press(&"move_forward")
	await physics_frames(2)
	Input.action_press(&"run_toggle")
	await physics_frames(1)
	Input.action_release(&"run_toggle")
	await physics_frames(45)
	check(player.is_running, "still running after letting go of the stick click")
	Input.action_release(&"move_forward")
	await physics_frames(30)
	Input.action_press(&"move_forward")
	await physics_frames(45)
	check(not player.is_running, "stopping cancels the run")


func test_strafes() -> void:
	var start := player.global_position
	await _hold(&"move_right", 40)
	check(player.global_position.x - start.x > 1.0, "moved right (+X)")


func test_stops_when_input_released() -> void:
	await _hold(&"move_forward", 40)
	await physics_frames(30)
	check_near(player.get_horizontal_speed(), 0.0, 0.01, "comes to rest")


func test_mouse_look_turns_and_clamps_pitch() -> void:
	Events.look_input.emit(Vector2(90.0, 0.0))
	var f := player.get_forward()
	check(f.x > 0.99, "turning right 90 degrees faces +X (got %s)" % f)
	Events.look_input.emit(Vector2(0.0, 200.0))
	check_near(player.get_pitch_degrees(), player.tuning.max_pitch_degrees, 0.001, "pitch clamps looking up")
	Events.look_input.emit(Vector2(0.0, -400.0))
	check_near(player.get_pitch_degrees(), -player.tuning.max_pitch_degrees, 0.001, "pitch clamps looking down")
	# Walking follows the view.
	var start := player.global_position
	await _hold(&"move_forward", 40)
	check(player.global_position.x - start.x > 1.0, "walks where it looks")


func test_stick_look() -> void:
	var yaw0 := player.rotation.y
	await _hold(&"look_right", 30)
	var turned := rad_to_deg(yaw0 - player.rotation.y)
	check_near(turned, Settings.stick_look_speed * 0.5, 8.0, "right stick turns at the configured speed")
	await _hold(&"look_up", 10)
	check(player.get_pitch_degrees() > 5.0, "right stick pitches up")


func test_crouch_lowers_view_and_slows() -> void:
	Input.action_press(&"crouch")
	Input.action_press(&"move_forward")
	await physics_frames(60)
	check(player.is_crouching, "crouching")
	check_near(player.get_eye_height(), player.tuning.crouch_eye_height, 0.01, "eyes lowered")
	check_near(player.get_horizontal_speed(), player.tuning.crouch_speed, 0.05, "crouch speed")
	Input.action_release(&"crouch")
	await physics_frames(60)
	check(not player.is_crouching, "stands up again")
	check_near(player.get_eye_height(), player.tuning.stand_eye_height, 0.01, "eyes back up")


func test_crouch_toggle() -> void:
	await _hold(&"crouch_toggle", 1)
	await physics_frames(10)
	check(player.is_crouching, "toggle crouches")
	await _hold(&"crouch_toggle", 1)
	await physics_frames(10)
	check(not player.is_crouching, "toggle again stands")


func test_cannot_stand_under_low_ceiling() -> void:
	Input.action_press(&"crouch")
	await physics_frames(10)
	var ceiling := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4, 0.2, 4)
	shape.shape = box
	ceiling.add_child(shape)
	ceiling.position = player.global_position + Vector3(0, 1.5, 0)
	arena.add_child(ceiling)
	await physics_frames(2)
	Input.action_release(&"crouch")
	await physics_frames(20)
	check(player.is_crouching, "stays crouched under a 1.4 m ceiling")
	ceiling.queue_free()
	await physics_frames(20)
	check(not player.is_crouching, "stands once there is headroom")


func test_held_crouch_toggle_crawls_and_a_tap_comes_up() -> void:
	Input.action_press(&"crouch_toggle")
	await physics_frames(int(player.tuning.crawl_hold_s * 60.0) + 6)
	Input.action_release(&"crouch_toggle")
	Input.action_press(&"move_forward")
	await physics_frames(90)
	check(player.is_crawling and player.is_crouching, "held, down flat")
	check_near(player.get_eye_height(), player.tuning.crawl_eye_height, 0.02, "eyes near the ground")
	check_near(player.get_horizontal_speed(), player.tuning.crawl_speed, 0.05, "crawl speed")
	check(not player.body.visible, "the body you see put away")
	Input.action_release(&"move_forward")
	await _hold(&"crouch_toggle", 1)
	await physics_frames(20)
	check(not player.is_crawling and player.is_crouching, "a tap: up to a crouch")
	await _hold(&"crouch_toggle", 1)
	await physics_frames(20)
	check(not player.is_crouching, "another: standing")


## A slab 0.65 m over the floor (a high boardwalk's underside): crouched you can't go under, flat
## you crawl through and can't rise till you're out.
func test_crawls_under_a_low_walk() -> void:
	var walk := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6, 0.2, 2.4)
	shape.shape = box
	walk.add_child(shape)
	walk.position = player.global_position + Vector3(0, 0.75, -3.0)
	arena.add_child(walk)
	await physics_frames(2)
	player.force_crouch = true
	Input.action_press(&"move_forward")
	await physics_frames(120)
	check(player.global_position.z > walk.position.z + 1.2 + player.tuning.radius - 0.05, "crouched, stopped at its edge (z %.2f)" % player.global_position.z)
	player.force_crawl = true
	await physics_frames(150)
	var under := absf(player.global_position.z - walk.position.z) < 1.2
	check(player.is_crawling and (under or player.global_position.z < walk.position.z), "flat, he goes in under it")
	# Under it, he stays down even let go.
	while player.global_position.z > walk.position.z:
		await physics_frames(5)
	Input.action_release(&"move_forward")
	player.force_crawl = false
	player.force_crouch = false
	await physics_frames(20)
	check(player.is_crawling, "no room to rise under it")
	Input.action_press(&"move_forward")
	player.force_crawl = true
	await physics_frames(200)
	Input.action_release(&"move_forward")
	player.force_crawl = false
	await physics_frames(30)
	check(player.global_position.z < walk.position.z - 1.3, "out the far side (z %.2f)" % player.global_position.z)
	check(not player.is_crouching, "and up")


func test_jump_and_land() -> void:
	Input.action_press(&"jump")
	await physics_frames(2)
	Input.action_release(&"jump")
	var peak := 0.0
	var left_floor := false
	for i in 90:
		await get_tree().physics_frame
		peak = maxf(peak, player.global_position.y)
		if not player.is_on_floor():
			left_floor = true
	var expected := pow(player.tuning.jump_velocity, 2) / (2.0 * player.tuning.gravity)
	check(left_floor, "left the floor")
	check_near(peak, expected, 0.08, "jump height")
	check(player.is_on_floor(), "landed again")


func test_falls_under_gravity() -> void:
	player.global_position = Vector3(3, 3, 3)
	player.velocity = Vector3.ZERO
	await physics_frames(2)
	check(not player.is_on_floor(), "in the air")
	var landed := await wait_until(func() -> bool: return player.is_on_floor() and player.global_position.y < 0.1, 120)
	check(landed, "falls and lands")
	check_near(player.global_position.y, 0.0, 0.05, "lands on the floor")


func test_body_is_visible_looking_down() -> void:
	var boots := 0
	for n in player.body.find_children("Boot", "MeshInstance3D", true, false):
		if (n as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			boots += 1
	check_eq(boots, 2, "two visible boots")
	# Look straight down and check the boots are in front of the camera.
	Events.look_input.emit(Vector2(0.0, -90.0))
	await physics_frames(2)
	var cam := player.camera
	for n in player.body.find_children("Boot", "MeshInstance3D", true, false):
		var p := (n as Node3D).global_position
		check(not cam.is_position_behind(p), "boot is in view looking down")
		var local := cam.global_transform.affine_inverse() * p
		var angle := rad_to_deg(atan(Vector2(local.x, local.y).length() / -local.z))
		check(angle < cam.fov * 0.5, "boot inside the field of view (%.0f°)" % angle)


## A stair of boxes, the saloon's rise and going (0.19 m, 0.22 m), and a crate past it.
func _box_at(size: Vector3, at: Vector3) -> void:
	var b := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	b.add_child(shape)
	b.position = at
	arena.add_child(b)


func test_walks_up_and_down_a_stair() -> void:
	for i in 12:
		_box_at(Vector3(1.0, 0.19 * (i + 1), 0.22), Vector3(0.0, 0.19 * (i + 1) * 0.5, -1.0 - 0.22 * i))
	_box_at(Vector3(1.0, 2.28, 2.0), Vector3(0.0, 1.14, -1.0 - 0.22 * 12 - 0.89))  # the landing
	await physics_frames(2)
	Input.action_press(&"move_forward")
	var up := await wait_until(func() -> bool: return player.global_position.y > 2.2, 360)
	Input.action_release(&"move_forward")
	check(up, "up the stair to the landing (got to %.2f m)" % player.global_position.y)
	await physics_frames(30)
	Input.action_press(&"move_back")
	var down := await wait_until(func() -> bool: return player.global_position.y < 0.05 and player.global_position.z > -0.6, 480)
	Input.action_release(&"move_back")
	check(down, "and back down (at %s)" % player.global_position)


func test_doesnt_step_onto_a_crate() -> void:
	_box_at(Vector3(1.0, 0.5, 1.0), Vector3(0.0, 0.25, -1.5))
	await physics_frames(2)
	await _hold(&"move_forward", 90)
	check(player.global_position.y < 0.05, "a half-metre crate stops you (y %.2f)" % player.global_position.y)


## The game's stairs have a walking ramp along the treads' nosings (Layers.WALK); the treads'
## edges sit on its face, where a flat foot catches on them sliding up.
func test_walks_up_a_ramped_stair() -> void:
	var rise := 0.19
	var going := 0.25
	for i in 12:
		_box_at(Vector3(1.0, 0.035, going + 0.02), Vector3(0.0, rise * (i + 1) - 0.0175, -1.0 - going * (i + 0.5)))
	_box_at(Vector3(1.0, 2.28, 2.0), Vector3(0.0, 1.14, -1.0 - going * 12 - 1.0))
	var length := Vector2(going * 12, rise * 12).length()
	var ramp := StaticBody3D.new()
	ramp.collision_layer = Layers.WALK
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 0.05, length)
	shape.shape = box
	ramp.add_child(shape)
	arena.add_child(ramp)
	# Its top face through the nosings (each tread's front edge, top).
	var angle := atan2(rise * 12, going * 12)
	ramp.transform = Transform3D(Basis(Vector3.RIGHT, angle), Vector3(0.0, rise * 6 + rise * 0.5 - 0.025 * cos(angle), -1.0 - going * 6 + going * 0.5))
	await physics_frames(2)
	Input.action_press(&"move_forward")
	var up := await wait_until(func() -> bool: return player.global_position.y > 2.2, 480)
	Input.action_release(&"move_forward")
	check(up, "up the ramped stair to the landing (got to %.2f m)" % player.global_position.y)


## A loose piece (in the group "rubble", as Structure's are) of `kg`, a box `size` at `at`.
func _piece(kg: float, size: Vector3, at: Vector3, basis := Basis()) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.collision_layer = Layers.WORLD
	rb.collision_mask = Layers.WORLD | Layers.PEOPLE | Layers.BODY_PARTS
	rb.mass = kg
	rb.add_to_group(&"rubble")
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	rb.add_child(cs)
	arena.add_child(rb)
	rb.global_transform = Transform3D(basis, at)
	return rb


## On your feet, a fallen chair in your way (#1962's CI: one by saloon B's stair foot held you and Earl on
## your shoulder there a minute and more): walking into it pushes it on ahead of you. A heavy piece holds.
func test_walking_into_a_fallen_chair_pushes_it_on() -> void:
	var at := player.global_position
	var chair := _piece(5.0, Vector3(0.44, 0.45, 0.42), at + Vector3(0, 0.23, -1.2), Basis())
	var safe := _piece(60.0, Vector3(0.6, 0.9, 0.6), at + Vector3(3.0, 0.45, -1.2), Basis())
	await physics_frames(10)
	Input.action_press(&"move_forward")
	await physics_frames(120)
	Input.action_release(&"move_forward")
	check(player.global_position.z < at.z - 1.5, "you walk on through where it stood (z %.2f)" % (player.global_position.z - at.z))
	check(chair.global_position.z < at.z - 1.5, "pushing it on ahead of you (z %.2f)" % (chair.global_position.z - at.z))
	player.global_position = at + Vector3(3.0, 0.0, 0.0)
	await physics_frames(5)
	Input.action_press(&"move_forward")
	await physics_frames(90)
	Input.action_release(&"move_forward")
	check(safe.global_position.distance_to(at + Vector3(3.0, 0.45, -1.2)) < 0.05, "a 60 kg piece holds you")


## A light piece jammed fast across a doorway (#1761: a stick of the shack's broken door, wedged between its stud
## and its step, held you in there): held a moment by it, you're over it and out, and it collides with you again
## once you're clear. A heavy one across it still holds.
func test_a_light_piece_jammed_across_a_doorway_doesnt_hold_you() -> void:
	var at := player.global_position
	for kg: float in [4.0, 60.0]:
		var o := at + Vector3(0.0 if kg < 10.0 else 6.0, 0.0, 0.0)
		for sgn: float in [-1.0, 1.0]:
			var post := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(0.3, 2.2, 0.1)
			cs.shape = box
			post.add_child(cs)
			arena.add_child(post)
			post.global_position = o + Vector3(sgn * 0.65, 1.1, -1.4)
		var board := _piece(kg, Vector3(1.25, 0.8, 0.08), o + Vector3(0.0, 0.4, -1.3))
		player.global_position = o
		player.velocity = Vector3.ZERO
		await physics_frames(20)
		await _hold(&"move_forward", 150)
		var went := o.z - player.global_position.z
		if kg < 10.0:
			check(went > 2.0, "over the jammed board and out (%.2f m on)" % went)
			await physics_frames(10)
			check(not player.wading_through(board), "clear of it, it's solid again")
		else:
			check(went < 1.3, "60 kg across it holds you (%.2f m on)" % went)


## Stood on a loose piece as it goes down and out from under you (#1761: a stick of the shack's broken door, both
## feet broken on a 13 cm step): the piece's own speed down isn't yours, so a short drop is no fall. (Over a step's
## height up, or you're set straight down on the ground.)
func test_a_loose_piece_gone_from_under_you_is_no_fall() -> void:
	var at := player.global_position
	var board := _piece(4.4, Vector3(1.2, 0.1, 0.8), at + Vector3(0.0, 1.0, 0.0))
	board.gravity_scale = 0.0
	board.freeze = true
	player.global_position = at + Vector3(0.0, 1.07, 0.0)
	player.velocity = Vector3.ZERO
	await physics_frames(10)
	check(player.is_on_floor() and player.global_position.y > at.y + 0.9, "stood on the board (%.2f m up)" % (player.global_position.y - at.y))
	board.freeze = false
	board.linear_velocity = Vector3(0.0, -7.6, 0.0)
	await physics_frames(2)
	board.global_position += Vector3(4.0, 0.0, 0.0)  # (out from under you, still going down: nothing touching you)
	var fastest := 0.0
	for i in 60:
		await physics_frames(1)
		fastest = maxf(fastest, -player.velocity.y)
	check(player.is_on_floor() and player.global_position.y < at.y + 0.2, "down (%.2f m up)" % (player.global_position.y - at.y))
	check(fastest < 5.0, "at a short drop's speed, not the board's (%.1f m/s)" % fastest)
	check(player.wounds.physiology.broken.is_empty(), "nothing broken (%s)" % [player.wounds.physiology.broken])


## Down on your belly in a broken chair's pieces (#834): one lying in and on you doesn't shove you
## about (the engine moves a CharacterBody3D out of whatever's in it, and a chair's seat on a man
## downed by its going carried him half a metre with his own speed nil); you push it off you.
func test_a_light_piece_lying_in_you_doesnt_move_you() -> void:
	player.force_crawl = true
	await physics_frames(30)
	var at := player.global_position
	# A seat tipped onto you: half in you, slanting down your back.
	var seat := _piece(4.8, Vector3(0.42, 0.06, 0.42), at + Vector3(0.12, 0.42, 0.1), Basis(Vector3.FORWARD, 0.6))
	var most := 0.0
	for i in 60:
		await physics_frames(1)
		most = maxf(most, Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length())
	check(most < 0.02, "you stay where you lie (moved at most %.3f m)" % most)
	check(player.wading_through(seat) or seat.global_position.distance_to(at) > 0.4, "it's let through you")
	await physics_frames(90)
	var off := Vector2(seat.global_position.x - at.x, seat.global_position.z - at.z).length()
	check(off > player.tuning.crawl_radius, "and pushed off you (%.2f m from your middle)" % off)


## Wedged between light pieces either side and one across your way, you crawl on, shoving them
## aside; a heavy one across your way still stops you.
func test_you_crawl_out_through_light_pieces_not_heavy_ones() -> void:
	player.force_crawl = true
	await physics_frames(30)
	var at := player.global_position
	var ahead := -player.global_basis.z
	var side := player.global_basis.x
	# Two legs leaning in at your sides (their faces ~0.9 across, 0.4 up), a back rail on edge ahead.
	_piece(1.2, Vector3(0.05, 0.5, 0.6), at + side * 0.3 + Vector3.UP * 0.2, Basis(ahead, 0.4))
	_piece(1.2, Vector3(0.05, 0.5, 0.6), at - side * 0.3 + Vector3.UP * 0.2, Basis(ahead, -0.4))
	var rail := _piece(3.0, Vector3(0.8, 0.45, 0.08), at + ahead * 0.4 + Vector3.UP * 0.23)
	await physics_frames(20)
	var from := player.global_position
	await _hold(&"move_forward", 60)
	var went := (player.global_position - from).dot(ahead)
	check(went > 0.25, "you crawl on through them (%.2f m)" % went)
	check(rail.global_position.distance_to(at) > 0.45, "the rail shoved along")
	# A beam (60 kg) across your way: a wall.
	var there := player.global_position
	_piece(60.0, Vector3(1.2, 0.45, 0.2), there + ahead * 0.45 + Vector3.UP * 0.23)
	await physics_frames(20)
	from = player.global_position
	await _hold(&"move_forward", 60)
	went = (player.global_position - from).dot(ahead)
	check(went < 0.15, "a beam stops you (%.2f m)" % went)
