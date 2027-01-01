class_name KitPlace
extends KitProp
## One man's place on a kit bench that seats several (a kit file's `places`; #2154, the sheriff's bench):
## to whoever sits a KitProp seat like any (Seating, SitChore, PlayerSeat, SceneHold ask the same things of
## it), with no wood of its own: his weight is the bench's, where he sits on it (KitProp.place_load), and
## when the bench goes over, he goes with it. Made by the bench (KitProp._make_places), its child.

var bench: KitProp
var place_id := &""
## Where he sits, in the bench's space.
var at := Vector3.ZERO


func _init(b: KitProp = null, id := &"", where := Vector3.ZERO) -> void:
	bench = b
	place_id = id
	at = where


## No members, no structure of its own: a seat the kit's sitters find.
func _ready() -> void:
	add_to_group(&"kit_seats")
	set_physics_process(false)
	set_process(false)


func _exit_tree() -> void:
	pass


func _notification(_what: int) -> void:
	pass


func seat_position() -> Vector3:
	return bench.global_transform * at


func sit(man: Node3D) -> bool:
	if loose or not is_instance_valid(bench) or bench.loose or (seated and seated != man):
		return false
	if not bench.place_load(self, KitProp.kg_of(man)):
		return false
	seated = man
	if man.has_signal(&"fell") and not man.is_connected(&"fell", _on_seated_fell):
		man.connect(&"fell", _on_seated_fell)
	return true


func _clear_seat() -> void:
	if seated and is_instance_valid(seated) and seated.is_connected(&"fell", _on_seated_fell):
		seated.disconnect(&"fell", _on_seated_fell)
	seated = null
	if is_instance_valid(bench):
		bench.place_load(self, 0.0)


## Its wood's the bench's (who stands up out of it steps clear of that).
func get_members() -> Array[StructureMember]:
	return bench.get_members()


func mass() -> float:
	return bench.mass()


## A blow at him sat here is the bench's to take.
func take_blow(m: StructureMember, p: Vector3, impulse: Vector3, blow_mass := 8.0) -> StringName:
	return bench.take_blow(m, p, impulse, blow_mass)
