extends RefCounted
## Opt-in sampling for a lab oil lamp. Each sample is absolute, never cumulative.
var flame: MeshInstance3D
var glass: MeshInstance3D
var light: OmniLight3D
var energy: float
var phase: float


func _init(model: Node3D, source: OmniLight3D, offset := 0.0) -> void:
	flame = model.get_node("Flame")
	glass = model.get_node("Chimney380")
	light = source
	energy = source.light_energy
	phase = offset


func _apply(power: float, lean: Vector2) -> void:
	flame.visible = power > 0
	flame.set_instance_shader_parameter("tip_offset", lean)
	flame.set_instance_shader_parameter("output_scale", power)
	glass.set_instance_shader_parameter("output_scale", power)
	light.light_energy = energy * power


func sample(seconds: float) -> void:
	var t := seconds + phase
	# Follow Western's oil light energy. The lateral bend affects only the tip.
	var power := 1.0 + 0.04 * sin(t*7.3) + 0.03 * sin(t*13.1+1.7)
	var lean := Vector2(0.003*sin(t*4.6) + 0.001*sin(t*8.1), 0.004*sin(t*6.7))
	_apply(power, lean)


func extinguish() -> void:
	_apply(0, Vector2.ZERO)


func restore() -> void:
	_apply(1.0, Vector2.ZERO)
