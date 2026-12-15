extends TestCase
## Issue #1962: a man falling onto a chair or a card table breaks it by how hard he lands (Sean,
## 2026-12-15: "why aren't the chairs breaking anymore when the body falls on them"), not by which of
## his parts touched first (BodyImpacts._kit_land, KitProp.take_landing). A limp man lying flat is
## thrown down onto it from just above, at speeds and offsets: the result rises with his speed and is
## steady across where and how he lies. Short of breaking, the wood cracks or splits, and a card
## table's top board splits and its baize tears (#1954's DressTear, Sean's 2A on #1960) before the
## table goes.

var world: Node3D


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	world.add_child(ground)


func after_each() -> void:
	world.queue_free()
	await physics_frames(1)


## A `prop` at the origin; a man lying flat (his length along `yaw_deg`), his middle `off` m to the
## side of its middle and 0.18 m over its top, limp and thrown down at `speed`. After 2.5 s: {snapped:
## its members that broke while it stood, split: those split their length (torn: drawn torn), cracked,
## loose}. Each drop in its own node, freed after (a prop gone loose leaves its rubble there: a pile of
## them filled BodyImpacts' look for timber near him).
func _drop(prop: StringName, speed: float, off: float, yaw_deg: float, seed_n: int) -> Dictionary:
	var here := Node3D.new()
	world.add_child(here)
	var p := PropLibrary.spawn(prop) as KitProp
	here.add_child(p)
	p.global_position = Vector3.ZERO
	await physics_frames(5)
	var man := HumanBody.new()
	man.rng_seed = seed_n
	here.add_child(man)
	man.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 3, 0))
	await physics_frames(1)
	var pelvis := (man.parts[&"pelvis"] as Node3D).global_position
	var top := PropKit.bounds(p.definition).end.y
	man.global_position += Vector3(off - pelvis.x, top + 0.18 - pelvis.y, -pelvis.z)
	await physics_frames(1)
	var out := {"snapped": [], "split": [], "torn": [], "cracked": [], "loose": false}
	var on_break := func(id: StringName) -> void:
		if not p.loose and String(id).begins_with(String(p.structure_id) + "/"):
			(out.snapped as Array).append(String(id).get_slice("/", 1))
	Events.member_broken.connect(on_break)
	man.go_limp()
	for rb: Variant in man.parts.values():
		(rb as RigidBody3D).linear_velocity = Vector3(0.0, -speed, 0.0)
	await physics_frames(150)
	Events.member_broken.disconnect(on_break)
	DressTear.finish()
	for m in p.get_members():
		var id := String(m.member_id).get_slice("/", 1)
		if m.broken:
			continue
		if WoodFracture.split_at(m) > -INF:
			(out.split as Array).append(id)
			if DressTear.torn(m):
				(out.torn as Array).append(id)
		elif not WoodFracture.on(m).is_empty():
			(out.cracked as Array).append(id)
	out.loose = p.loose
	print("  %s %.1f m/s, %.2f off, %d deg: broke %s, split %s, torn %s, cracked %s%s" % [prop, speed, off, yaw_deg,
			out.snapped, out.split, out.torn, out.cracked, ", went over" if p.loose else ""])
	here.queue_free()
	await physics_frames(2)
	return out


## Four drops at `speed`: two ways of lying across it, over its middle and a little to the side.
func _drops(prop: StringName, speed: float, off: float) -> Array:
	var all := []
	for o: float in [0.0, off]:
		for k in 2:
			all.append(await _drop(prop, speed, o, 15.0 + 90.0 * k, 7 + k))
	return all


static func _count(drops: Array, what: String) -> int:
	return drops.filter(func(d: Dictionary) -> bool: return not (d[what] as Array).is_empty()).size()


func test_a_chair_breaks_by_how_hard_he_lands() -> void:
	var broke: Array[int] = []
	for v: float in [1.0, 3.0, 4.6, 6.0]:
		broke.append(_count(await _drops(&"chair", v, 0.15), "snapped"))
	print("  chairs broken of 4: %s at 1, 3, 4.6 and 6 m/s" % [broke])
	check_eq(broke[0], 0, "a slump onto a chair breaks nothing")
	check(broke[2] >= 3, "by 4.6 m/s nearly every fall breaks it (%d of 4)" % broke[2])
	check_eq(broke[3], 4, "at 6 m/s every one does")
	check(broke[1] <= broke[2] and broke[2] <= broke[3], "and the harder he lands, the likelier: %s" % [broke])


func test_a_card_table_splits_and_tears_before_it_smashes() -> void:
	var slow := await _drops(&"card_table", 1.5, 0.35)
	check_eq(_count(slow, "snapped") + _count(slow, "split"), 0, "falling onto it at 1.5 m/s breaks and splits nothing")
	var mid := await _drops(&"card_table", 3.0, 0.35)
	check_eq(_count(mid, "snapped"), 0, "at 3 m/s the table stands")
	var torn := mid.filter(func(d: Dictionary) -> bool:
			return (d.torn as Array).any(func(id: String) -> bool: return id.begins_with("top_")))
	check_eq(torn.size(), 4, "with a top board split its length and the baize torn over it, every time")
	var hard := await _drops(&"card_table", 6.0, 0.35)
	var smashed := hard.filter(func(d: Dictionary) -> bool:
			return (d.snapped as Array).filter(func(id: String) -> bool: return id.begins_with("top_")).size() >= 2)
	check_eq(smashed.size(), 4, "at 6 m/s it smashes: its top boards go")


## A level knock is still a knock (#446, test_body_impacts), and his rub sideways as he lands flat isn't
## one: before, a man landing flat on a card table at 1.5 m/s pushed it over by the friction of his chest
## and hips spreading on it (#446's hold summed it as a shove).
func test_landing_flat_on_a_card_table_doesnt_push_it_over() -> void:
	for d: Dictionary in await _drops(&"card_table", 1.5, 0.0):
		check(not d.loose, "it stands under him")
