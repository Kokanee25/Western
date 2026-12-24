extends SceneTree
## Verifies project casting rules without requiring a private mesh.
const T1 := preload("res://experiments/saloon_realism/t1_cast.gd")


func _initialize() -> void:
	var bodies = load("res://src/bodies/people_bodies.gd")
	var cast: Dictionary = bodies._cast_data()
	T1.configure(cast)
	var folk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://config/valley_folk.json"))
	var outfits := {}
	if not bodies.cast_of(&"player", &"player").is_empty() or cast.build != T1.BUILD:
		quit(1)
		return
	for person: Dictionary in folk.people:
		var id := StringName(person.id)
		if id == &"player":
			continue
		var model := StringName(person.model)
		var look: Dictionary = bodies.cast_of(id, model)
		if look.is_empty() or look.get("build", cast.build) != T1.BUILD or look != bodies.cast_of(id, model):
			push_error("Unexpected T1 casting for " + String(id))
			quit(1)
			return
		outfits[look.outfit] = true
	print("T1 mapping verified for %d roles with %d outfits" % [folk.people.size(), outfits.size()])
	quit(0 if outfits.size() == 8 else 1)
