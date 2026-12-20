class_name SleeveSway
extends Node
## The cloth sway of your sleeve (#1557, brief `docs/briefs/fp-view.md` step 3): the loose end of the
## coat's sleeve lags the arm when it moves and settles after it, and hangs to the ground's side
## whichever way the forearm is turned. A spring on the hand's own movement, drawn by the cloth's
## shader (`held_cloth.gdshader`: each point swings by its vertex colour's alpha, the open hem most);
## nothing is simulated and no pose is touched. Dials, not keyframes (CLAUDE.md "Motion").

## The dial: 0 a stiff sleeve, 1 as tuned, more a looser cloth.
static var amount := 1.0
## The spring: how hard the cloth is pulled back to rest (1/s^2) and how fast it stops swinging (1/s).
static var stiffness := 90.0
static var damping := 11.0
## How far the hem swings for the arm's speed (m per m/s), and the most it may (m).
static var follow := 0.012
static var limit := 0.014
## How far the hem hangs towards the ground (m).
static var hang := 0.0035

var _mesh: MeshInstance3D
var _last := Vector3.ZERO
var _has_last := false
var _offset := Vector3.ZERO
var _speed := Vector3.ZERO


## Sways `mesh` (a sleeve drawn with the cloth shader) with its own movement.
static func attach(mesh: MeshInstance3D) -> SleeveSway:
	var s := SleeveSway.new()
	s.name = "Sway"
	s._mesh = mesh
	mesh.add_child(s)
	return s


func _process(delta: float) -> void:
	if _mesh == null or not _mesh.is_visible_in_tree() or delta <= 0.0:
		_has_last = false
		return
	var at := _mesh.global_position
	var moved := (at - _last) / delta if _has_last else Vector3.ZERO
	_last = at
	_has_last = true
	step(moved, delta)
	var world := _offset + Vector3.DOWN * hang * amount
	var local := _mesh.global_transform.basis.inverse() * world
	var own := _mesh.material_override as ShaderMaterial
	if own != null and own.shader != null and own.shader.resource_path == TrySleeve.SHADER:
		own.set_shader_parameter(&"sway", local)  # the try folds' own copy (#2091)
	else:
		_mesh.set_instance_shader_parameter(&"sway", local)


## One step of the spring: the cloth is left behind by the arm's velocity and pulled back to rest.
func step(arm_velocity: Vector3, delta: float) -> Vector3:
	var want := (-arm_velocity * follow * amount).limit_length(limit * amount)
	var dt := minf(delta, 1.0 / 30.0)
	_speed += ((want - _offset) * stiffness - _speed * damping) * dt
	_offset = (_offset + _speed * dt).limit_length(limit * maxf(amount, 0.0) * 1.5)
	return _offset
