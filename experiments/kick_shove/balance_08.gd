extends Node3D
## One standing man, one off-centre shove on a level floor. No support members.
## Run this scene directly. The optional partner in the review film is cosmetic.

var man: HumanBody
var room: Node3D
var label: Label
var tick := 0
var previous := false
var control := false
var mirrored := false
var saved_cast := false
var smoke := false
var moved := false
var outcome := &""


func _ready() -> void:
	saved_cast = PeopleBodies.cast_suspended
	PeopleBodies.cast_suspended = true
	smoke = "--smoke" in OS.get_cmdline_user_args()
	var floor_body := StaticBody3D.new()
	var floor_mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = Vector3(14, 1, 14)
	floor_mesh.mesh = shape
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("765135")
	floor_mesh.material_override = material
	var hit := CollisionShape3D.new()
	hit.shape = shape.create_convex_shape()
	floor_body.add_child(floor_mesh)
	floor_body.add_child(hit)
	floor_body.position.y = -0.5
	add_child(floor_body)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-43, -40, 0)
	light.shadow_enabled = true
	add_child(light)
	var camera := Camera3D.new()
	camera.fov = 34
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("203033")
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("dad3bf")
	add_child(camera)
	camera.position = Vector3(2.4, 1.58, -2.96)
	camera.look_at(Vector3(0, 0.93, 0.16))
	label = Label.new()
	label.position = Vector2(25, 18)
	label.add_theme_font_size_override("font_size", 24)
	add_child(label)
	_replay()


func _exit_tree() -> void:
	PeopleBodies.cast_suspended = saved_cast


func _replay() -> void:
	if room != null:
		room.queue_free()
	room = Node3D.new()
	add_child(room)
	man = HumanBody.new()
	man.person_id = &"balance08"
	man.body_model = &"outlaw"
	man.has_gun = false
	man.use_paint = false
	man.coat_color = Color(0.18, 0.32, 0.23)
	room.add_child(man)
	tick = 0
	moved = false
	outcome = &""


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and not smoke:
		if event.keycode == KEY_M:
			previous = not previous
			control = false
		elif event.keycode == KEY_B:
			control = not control
			previous = false
		elif event.keycode == KEY_F:
			mirrored = not mirrored
		elif event.keycode != KEY_R:
			return
		_replay()


func _physics_process(_delta: float) -> void:
	tick += 1
	if tick == 82:
		var point := (man.parts.chest as Node3D).global_position + Vector3(0.058 if mirrored else -0.058, 0.032, -0.12)
		outcome = man.take_push(point, Vector3.BACK, 60.0)
		moved = man._stumble.has("step") and not man._stumble.has("catch")
		if previous:
			man._stumble.erase("step")
		elif moved:
			man._stumble.step.upper_recovery = not control
	var state := "Recovering" if man.stumbling > 0.0 else "Standing"
	if tick >= 82 and tick < 89:
		state = "Shove"
	var version := "07A" if previous else ("08B" if control else "08C")
	label.text = "BALANCE %s    /    %s     60 N·s\nR Replay    B 08B/08C    M 07A    F Mirror" % [version, state]
	if smoke and tick == 205:
		var ok := moved and outcome == &"stagger" and not man.limp and man.stumbling == 0.0 and man.position.z > 0.2
		print("Open floor recovery passed=", ok, " travel=", man.position.z)
		get_tree().quit(0 if ok else 1)
