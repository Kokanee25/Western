extends Node
## Each layout's buildings on the lab's flat ground (#2189): how many members, what each costs in memory, and the
## building lab's checks (everything breaks, it stands empty and with the loft full of hay, nothing blocks an
## opening, a man fits at every use point). Writes <out>/checks.json and <out>/<id>_members.json (for the
## drawings). Exit 1 if a check fails.

const Barn := preload("res://experiments/building_lab/livery/livery_barn.gd")
const Checks := preload("res://experiments/building_lab/checks.gd")
const DIR := "res://experiments/building_lab/livery/options/"
const IDS := ["livery_a", "livery_b", "livery_c_house", "livery_c_barn"]
const LIMIT := 16000
## What a hay loft was to be built for: 80 lb/ft2 (Kidder's Pocket-Book, README.md) = 3,830 N/m2, over every floor.
## Settled hay 8 ft deep is less than half that.
const HAY := 3830.0

var out_dir := "build/livery"
var only := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
		elif a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	var ground := StaticBody3D.new()
	ground.collision_layer = Layers.WORLD
	ground.add_to_group(&"ground")
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(120, 1, 120)
	cs.shape = box
	cs.position.y = -0.5
	ground.add_child(cs)
	add_child(ground)
	# A plank building of the same woods stands while each is measured (the Railroad Saloon): what they share, the
	# wood scans (~14 MB, in the valley already), isn't counted as the livery's.
	var warm: Structure = load("res://src/structures/spec_building.gd").new()
	warm.spec_path = "res://config/buildings/railroad_saloon.json"
	warm.structure_id = &"warm"
	warm.position.x = 45.0
	add_child(warm)
	await get_tree().physics_frame
	var results := {}
	var ok := true
	for id: String in IDS:
		if only != "" and only != id:
			continue
		var m0 := OS.get_static_memory_usage()
		var b := Barn.new()
		b.spec_path = DIR + id + ".json"
		b.structure_id = StringName(id)
		b.name = id.to_pascal_case()
		var t0 := Time.get_ticks_msec()
		add_child(b)
		var ms := Time.get_ticks_msec() - t0
		for i in 6:
			await get_tree().physics_frame
		var mb := (OS.get_static_memory_usage() - m0) / 1048576.0
		var r := {"members": b.member_count(), "build_ms": ms, "mb": snappedf(mb, 0.1)}
		r.kb_per_member = snappedf(mb * 1024.0 / maxi(1, b.member_count()), 0.1)
		var spec: Dictionary = b.spec
		if not spec.has("fixtures"):
			spec["fixtures"] = []
		r.destructible = Checks.destructible(b, b)
		r.stands = Checks.stands(b, HAY)
		r.built_right = Checks.built_right(b, spec)
		r.people_fit = Checks.people_fit(b, _doors_for_men(spec))
		r.within_cap = b.member_count() <= LIMIT
		var good: bool = r.destructible.ok and r.stands.ok and r.stands.ok_crowd and r.built_right.ok and r.people_fit.ok and r.within_cap
		r.ok = good
		ok = ok and good
		results[id] = r
		print("%s: %d members, %.0f ms, %.1f MB (%.1f KB a member) %s" % [id, r.members, ms, mb, r.kb_per_member, "ok" if good else "FAILS"])
		print("  destructible bad %s" % [(r.destructible.bad as Array).slice(0, 5)])
		print("  stands: %s" % [r.stands.dead])
		print("  full of hay: %s" % [r.stands.crowd])
		print("  built right: %d %s" % [(r.built_right.failures as Array).size(), (r.built_right.failures as Array).slice(0, 14)])
		print("  people fit: %s" % [r.people_fit.failures])
		if not r.stands.ok:
			print("  falling ids: %s" % [b.members_without_load_path().slice(0, 60).map(func(m: Variant) -> String: return String(m.member_id if m is StructureMember else m).trim_prefix(id + "/"))])
		_members(b, id)
		b.queue_free()
		await get_tree().physics_frame
		await get_tree().physics_frame
	var f := FileAccess.open(out_dir + "/checks.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(results, " "))
	f.close()
	get_tree().quit(0 if ok else 1)


func _members(b: Structure, id: String) -> void:
	var out := []
	for m in b.get_members():
		var t := m.transform
		out.append({"id": String(m.member_id).trim_prefix(id + "/"), "kind": String(m.kind), "wood": String(m.wood),
			"size": [m.size.x, m.size.y, m.size.z], "at": [t.origin.x, t.origin.y, t.origin.z],
			"x": [t.basis.x.x, t.basis.x.y, t.basis.x.z], "y": [t.basis.y.x, t.basis.y.y, t.basis.y.z], "z": [t.basis.z.x, t.basis.z.y, t.basis.z.z]})
	var f := FileAccess.open("%s/%s_members.json" % [out_dir, id], FileAccess.WRITE)
	f.store_string(JSON.stringify(out))


## The spec without its hay doors: hay goes through them, not men.
static func _doors_for_men(spec: Dictionary) -> Dictionary:
	var out: Dictionary = spec.duplicate(true)
	for w: Dictionary in out.walls:
		w.openings = (w.get("openings", []) as Array).filter(func(o: Dictionary) -> bool: return not o.get("hay", false))
	return out
