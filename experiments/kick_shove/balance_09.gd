extends "res://experiments/kick_shove/balance_08.gd"
## Same actor, camera and shove location for all three open-floor recoveries.

const FORCES := [38.0, 60.0, 63.0]
const LABELS := ["Light", "Medium (08C)", "Heavy"]
var trial := 0


func _unhandled_key_input(event: InputEvent) -> void:
	if smoke or not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode >= KEY_1 and event.keycode <= KEY_3:
		trial = event.keycode - KEY_1
	elif event.keycode == KEY_F:
		mirrored = not mirrored
	elif event.keycode != KEY_R:
		return
	_replay()


func _physics_process(_delta: float) -> void:
	tick += 1
	if tick == 82:
		var contact := (man.parts.chest as Node3D).global_position + Vector3(0.058 if mirrored else -0.058, 0.032, -0.12)
		outcome = man.take_push(contact, Vector3.BACK, FORCES[trial])
		moved = man._stumble.has("step") and man._stumble.step.response == trial
	label.text = "BALANCE 09A  /   %s    %d N·s\n1 Light    2 Medium    3 Heavy    R Replay    F Mirror" % [LABELS[trial], FORCES[trial]]
	if smoke and tick == 220:
		var ok := moved and outcome == &"stagger" and not man.limp and man.stumbling == 0.0
		print("Balance 09A ", LABELS[trial], " passed=", ok, " travel=", man.position.z)
		if not ok or trial == 2:
			get_tree().quit(0 if ok else 1)
			return
		trial += 1
		_replay()
