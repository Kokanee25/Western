class_name CoffinStock
extends RefCounted
## The undertaker's coffins as stock (#1744; the first piece of #1743, "work changes the world"; data
## config/coffin_stock.json). The coffins on trestles in his showroom are what he has to sell. Each
## death sent to his shop claims one, in the order the dead came to him (Earl overnight, the sheriff
## the day he dies), and the coffin carried out for a burial is gone from the showroom for good. Every
## build of the shop (a fresh start, a load, a retry) puts away what the story says is gone.
##
## Saved as facts (SaveGame's story): `coffin.<dead>` = the prop's dressing id (his coffin),
## `coffin_out.<prop>` = the dead it was carried out for. The props themselves are the shop's own
## dressing (SpecBuilding.dressed). Nothing is made here: the coffin at the grave is the one that
## stood in the showroom.

const PATH := "res://config/coffin_stock.json"
## Where a coffin was before it was taken out: [its parent, its transform] (a retry onto a kept world
## puts it back if the story it goes back to hadn't taken it).
const HOME := &"coffin_home"

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = parsed if parsed is Dictionary else {}
	return _data


## The undertaker's shop in this world (ValleyFolk's halls), or null.
static func shop(tree: SceneTree) -> Node3D:
	var folk := tree.get_first_node_in_group(&"valley_folk") as ValleyFolk if tree else null
	if folk == null:
		return null
	var b: Variant = folk.halls.get(String(data().get("building", "undertaker")))
	return b as Node3D if b != null and is_instance_valid(b) else null


static func _is_shop(bu: Node) -> bool:
	if bu == null or not ("spec" in bu):
		return false
	return String((bu.get(&"spec") as Dictionary).get("id", "")) == String(data().get("building", "undertaker"))


## A dressing prop of the shop by its id (`display_2_coffin`), or null.
static func prop(bu: Node3D, id: String) -> Node3D:
	if bu == null or not ("dressed" in bu):
		return null
	var dressed: Dictionary = bu.get(&"dressed")
	for b: String in dressed:
		var n: Variant = (dressed[b] as Dictionary).get(id)
		if n != null and is_instance_valid(n):
			return n as Node3D
	return null


## His coffin's id ("" while none's claimed for him).
static func coffin_of(dead: String) -> String:
	return String(StoryState.get_fact("coffin.%s" % dead, ""))


static func is_out(id: String) -> bool:
	return StoryState.has_fact("coffin_out.%s" % id)


static func _claimed(id: String) -> bool:
	for k: String in StoryState.facts:
		if k.begins_with("coffin.") and String(StoryState.facts[k]) == id:
			return true
	return false


static func _entry(dead: String) -> Dictionary:
	for d: Dictionary in data().get("dead", []):
		if String(d.id) == dead:
			return d
	return {}


## His coffin, claimed now if it isn't yet: those who came to the shop before him (`dead`'s order, by
## their facts) claim theirs first. His `prefer`red one if nobody has it, else the first of `stock`
## free, else the one on the workroom's trestles, finished for him. "" if there's nothing left at all.
static func claim(dead: String, day := 1, hour := -1.0) -> String:
	var had := coffin_of(dead)
	if had != "":
		return had
	for d: Dictionary in data().get("dead", []):
		if String(d.id) == dead:
			break
		var f: Array = d.get("fact", [])
		if f.size() == 2 and String(StoryState.get_fact(String(f[0]), "")) == String(f[1]):
			claim(String(d.id), day, hour)
	var pick := ""
	var want := String(_entry(dead).get("prefer", ""))
	var order: Array = [want] if want != "" else []
	order.append_array(data().get("stock", []))
	order.append(String(data().get("trestles", "")))
	for id: String in order:
		if id != "" and not _claimed(id) and not is_out(id):
			pick = id
			break
	if pick != "":
		StoryState.set_fact("coffin.%s" % dead, pick, day, hour)
	return pick


## His coffin taken out of the shop for his burial: claimed if it wasn't, marked out (saved), and the
## prop itself handed over (the caller carries it; it's no longer the shop's to put back). Null if
## there's no shop or no coffin.
static func take_out(bu: Node3D, dead: String, day := 1, hour := -1.0) -> Node3D:
	var id := claim(dead, day, hour)
	if id == "":
		return null
	StoryState.set_fact("coffin_out.%s" % id, dead, day, hour)
	var p := prop(bu, id)
	if p == null:
		return null
	if not p.has_meta(HOME):
		p.set_meta(HOME, [p.get_parent(), p.transform])
	_show(p, true)
	return p


## The shop's coffins still in the showroom (`showroom`'s, not carried out).
static func in_showroom(bu: Node3D) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for id: String in data().get("showroom", []):
		var p := prop(bu, id)
		if p != null and not is_out(id) and p.visible and p.is_inside_tree() and bu.is_ancestor_of(p):
			out.append(p)
	return out


## The shop as the story has it (`SpecBuilding`'s dressing, every build: SaveGame's load and a retry
## rebuild the world with the story already put back): each coffin carried out is put away, out of
## sight and out of the world's physics; one the story hasn't taken (a retry to before it went) is
## back where it stood.
static func on_dressed(bu: Node) -> void:
	if not _is_shop(bu):
		return
	var ids: Array = (data().get("showroom", []) as Array).duplicate()
	ids.append(String(data().get("trestles", "")))
	for id: String in ids:
		var p := prop(bu as Node3D, id)
		if p == null:
			continue
		if is_out(id):
			if (bu as Node3D).is_ancestor_of(p):
				_show(p, false)  # (carried off by a burial now going on, it's the burial's)
		elif p.has_meta(HOME):
			var home: Array = p.get_meta(HOME)
			p.remove_meta(HOME)
			if is_instance_valid(home[0]) and p.get_parent() != home[0]:
				p.reparent(home[0] as Node, false)
			p.transform = home[1]
			_show(p, true)


## Every shop in the tree brought in line with the story (SaveGame's story section).
static func sync(tree: SceneTree) -> void:
	var bu := shop(tree)
	if bu != null:
		on_dressed(bu)


static func _show(p: Node3D, on: bool) -> void:
	p.visible = on
	p.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
