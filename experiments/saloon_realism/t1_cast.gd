extends RefCounted
## Applied only in the lab process, before any valley NPC enters the tree.
const BUILD := "sean_metahuman_t1"
const MODEL := &"private/sean_metahuman_t1_lod1"
const GLB := "res://assets/people/private/sean_metahuman_t1.glb"


static func configure(cast: Dictionary) -> void:
	cast["build"] = BUILD
	cast["near"] = "lod1"
	cast["on"] = true
	cast["everyone"] = true
	cast["keep_people"] = ["player"]
	cast["keep_models"] = []
	# Retain the original eight clothing palettes and fixed outfit choices,
	# but never allow a named role or an outfit to select another build.
	var overrides := {}
	for id in cast.get("people", {}):
		var entry: Dictionary = cast.people[id]
		if entry.has("look") and id != "player":
			overrides[id] = {"look": entry.look}
	cast["people"] = overrides
	for look: Dictionary in cast.get("looks", []):
		look.erase("build")
		look.erase("level")


static var _bodies: Script


static func install() -> Dictionary:
	if not FileAccess.file_exists(GLB):
		push_error("T1 missing. Run tools/characters/fetch_private.sh sean_metahuman_t1 in the private checkout.")
		return {}
	_bodies = load("res://src/bodies/people_bodies.gd")
	var bodies: Variant = _bodies
	var cast: Dictionary = bodies._cast_data()
	configure(cast)
	if not bodies.cast_on() or not bodies.has_model(MODEL) or not bodies.is_metahuman(MODEL):
		push_error("T1 lod1 not ready. Check the Studio import and use a debug build.")
		return {}
	if bodies.glb_of(MODEL) != &"private/sean_metahuman_t1" or not (load(GLB) is PackedScene):
		push_error("The imported T1 scene could not be loaded.")
		return {}
	var folk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://config/valley_folk.json"))
	for p: Dictionary in folk.people:
		if p.id != "player" and bodies.cast_model(StringName(p.id), StringName(p.model)) != MODEL:
			push_error("T1 assignment failed for " + str(p.id))
			return {}
	if bodies.cast_model(&"player", &"player") != &"player":
		push_error("Unexpected player replacement")
		return {}
	return {"model": String(MODEL), "glb": FileAccess.get_sha256(GLB),
			"looks": JSON.stringify(cast.looks).sha256_text(), "roles": folk.people.size()}


static func roster(tree: SceneTree) -> Dictionary:
	var ids: Array[String] = []
	var wrong: Array[String] = []
	for actor: Node in tree.get_nodes_in_group(&"people"):
		if not "body_model" in actor or not "person_id" in actor or actor.get(&"person_id") == &"player":
			continue
		var id := String(actor.get(&"person_id"))
		ids.append(id)
		if actor.get(&"body_model") != MODEL:
			wrong.append(id)
	ids.sort()
	return {"ids": ids, "wrong": wrong}
