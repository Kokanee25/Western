extends Node3D
## F6 or run this scene directly. The lab supplies a floor, a support and one push.
## All decisions, posing, collision and recovery belong to the game.

const CASES := ["Fixed table", "32 cm farther", "Low table", "Other hand", "Rail", "Post", "Rail correction", "Rail miss"]
var room: Node3D
var man: HumanBody
var label: Label
var camera: Camera3D
var choice := 0
var frame := 0
var smoke := false
var use_recoil := true
var saw_contact := false
var fell := false
var got_up := false
var old_cast_setting := false


func _exit_tree() -> void:
	PeopleBodies.cast_suspended = old_cast_setting


func _ready() -> void:
	old_cast_setting = PeopleBodies.cast_suspended
	PeopleBodies.cast_suspended = true
	smoke = "--smoke" in OS.get_cmdline_user_args()
	use_recoil = not "--no-recoil" in OS.get_cmdline_user_args()
	var floor_body := StaticBody3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(20, 1, 20)
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("614c39")
	mesh.material_override = mat
	var hit := CollisionShape3D.new()
	hit.shape = box.create_convex_shape()
	floor_body.add_child(mesh)
	floor_body.add_child(hit)
	floor_body.position.y = -0.5
	add_child(floor_body)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-50, -35, 0)
	key.shadow_enabled = true
	add_child(key)
	camera = Camera3D.new()
	camera.fov = 39
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("233038")
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("bfb9ac")
	add_child(camera)
	label = Label.new()
	label.position = Vector2(24, 20)
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_constant_override("outline_size", 5)
	add_child(label)
	_play(0)


func _play(index: int) -> void:
	if room != null:
		room.queue_free()
	choice = index
	frame = 0
	saw_contact = false
	fell = false
	got_up = false
	room = Node3D.new()
	add_child(room)
	if choice < 4:
		var x := [-0.84, -1.16, -0.84, 0.84]
		var h := 0.76 if choice == 2 else 0.96
		var table := PropKit.spawn_fitted(&"table", &"balance_table", Vector3(0.92, h, 1.2))
		table.position = Vector3(x[choice], 0, 0.25)
		room.add_child(table)
	else:
		var support := Structure.new()
		support.structure_id = &"balance_support"
		support.collapses = false
		room.add_child(support)
		if choice != 5:
			var x := -0.44 if choice == 6 else (-0.65 if choice == 7 else -0.55)
			Railing.build(support, "side", Vector3(x, 0, -0.65), Vector3(x, 0, 1.1))
		else:
			support.add_member("opening/post", &"post", &"framing", Vector3(0.14, 2.3, 0.14), Vector3(-0.5, 1.15, 0.4))
	man = HumanBody.new()
	man.person_id = &"balance_lab"
	man.body_model = &"outlaw"
	man.has_gun = false
	man.use_paint = false
	man.coat_color = Color(0.18, 0.32, 0.23)
	room.add_child(man)
	camera.position = Vector3(2.8 if choice in [1, 3, 7] else -2.4, 1.9, -3.5)
	camera.look_at(Vector3(0, 0.9, 0.45))


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and not smoke:
		if event.keycode == KEY_R:
			_play(choice)
		elif event.keycode == KEY_M:
			use_recoil = not use_recoil
			_play(choice)
		elif event.keycode >= KEY_1 and event.keycode <= KEY_8:
			_play(event.keycode - KEY_1)


func _physics_process(_dt: float) -> void:
	frame += 1
	if frame == 60:
		man.take_push((man.parts.chest as Node3D).global_position, Vector3.BACK, 71.68)
	var hand: Variant = man._stumble.get("catch")
	if frame == 60 and hand != null and not use_recoil:
		hand._recoil_clip = null
	var held: bool = hand != null and hand.contact
	var state := "Upright"
	if man.limp:
		state = "Ragdoll"
		fell = true
	elif man.rising:
		state = "Getting up"
		got_up = true
	elif held:
		state = "Braced"
		saw_contact = true
	elif man.stumbling > 0.0:
		state = "Stagger"
	var mode := "Mocap blend" if use_recoil and Settings.library_motion and LibraryMotion.clip(&"brace_recoil") != null else "Procedural"
	label.text = "BALANCE 07A     %d / 8     %s     —     %s\n1–8   Support      R   Replay      M   Compare      %s" % [choice + 1, CASES[choice], state, mode]
	if smoke and frame == (660 if choice in [1, 7] else 225):
		var ok := (fell and got_up and not saw_contact) if choice in [1, 7] else (saw_contact and not fell)
		ok = ok and state == "Upright"
		print("Balance case ", choice + 1, " ", CASES[choice], " passed=", ok)
		if not ok or choice == CASES.size() - 1:
			get_tree().quit(0 if ok else 1)
		else:
			_play(choice + 1)
