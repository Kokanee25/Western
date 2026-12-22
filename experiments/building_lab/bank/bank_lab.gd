extends Node3D
## One of the bank's layouts on its own ground (the lab's lab.gd builds SpecBuilding itself; this one BankBuilding).

const BankBuilding := preload("res://experiments/building_lab/bank/bank_building.gd")

static var spec_path := "res://experiments/building_lab/bank/layout_a.json"

var building: Node3D
var spec: Dictionary


func _ready() -> void:
	spec = JSON.parse_string(FileAccess.get_file_as_string(spec_path))
	var ground := StaticBody3D.new()
	ground.collision_layer = Layers.WORLD
	ground.add_to_group(&"ground")
	add_child(ground)
	var pl: Array = spec.lot.ground.plane
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(120.0, 1.0, 120.0)
	cs.shape = box
	var b := Basis(Quaternion(Vector3.UP, Vector3(-float(pl[1]), 1.0, -float(pl[2])).normalized()))
	# (Under the vault cellar's flags where there is one: the pit is the valley's dig, not this lab's.)
	var drop := 0.0 if not spec.has("cellar") else -3.0
	cs.transform = Transform3D(b, Vector3(0.0, float(pl[0]) + drop, 0.0) + b * Vector3(0.0, -0.5, 0.0))
	ground.add_child(cs)
	building = BankBuilding.new()
	building.name = "Bank"
	building.spec_path = spec_path
	building.structure_id = StringName(String(spec.id))
	add_child(building)
	var fittings := Fittings.new()
	fittings.name = "Fittings"
	add_child(fittings)
