extends TestCase
## Main Street's quirks (#2154), the parts and their rules, in the lab: the fire barrel's contents (half full, a
## bucket takes what there is), the jail's bench (two at its west end fold it), the rotten rail post (a horse
## hauling back takes it and goes off dragging the rail; a sound one holds him). In the street: test_quirks_valley.gd.

var world: Node3D


class Sitter:
	extends Node3D
	signal fell(conscious: bool)
	var limp := false
	var total_mass := 80.0

	func go_limp(_push := Vector3.ZERO) -> void:
		limp = true
		fell.emit(true)


func before_each() -> void:
	world = Node3D.new()
	add_child(world)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(300, 1, 300)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	world.add_child(ground)
	await physics_frames(2)


func after_each() -> void:
	world.queue_free()
	await physics_frames(2)


func _put(id: StringName, at := Vector3.ZERO) -> KitProp:
	var p := PropKit.spawn(id, StringName("t_" + id))
	world.add_child(p)
	p.global_position = at
	await physics_frames(5)
	return p


# --- The fire barrel ----------------------------------------------------------------------------------------

func test_the_fire_barrel_is_half_full_and_a_bucket_takes_what_there_is() -> void:
	var b := await _put(&"fire_barrel")
	var c := b.contents
	check(c != null and absf(c.litres / c.capacity - 0.5) < 0.01, "half full (%.0f of %.0f l)" % [c.litres, c.capacity])
	check(c.litres > 75.0 and c.litres < 95.0, "which is some 84 litres")
	check(c.level() > 0.4 and c.level() < 0.52, "standing half way up it (%.2f m)" % c.level())
	var top := b.get_node_or_null(^"Water") as Node3D
	check(top != null and top.visible and absf(top.position.y - c.level()) < 0.01, "its top's seen where it stands")
	check(c.skin == "dust", "with weeks of the street's dust on it")
	check(b.is_in_group(&"water_source"), "the bucket line's to use")
	check(not b.get_members().any(func(m: StructureMember) -> bool: return String(m.member_id).contains("head_top")), "and it's got no lid")
	var kg := b.mass()
	var full := 0
	var got := 0.0
	for i in 20:
		var g := PropContents.fill_from(b, 10.0)
		if g <= 0.0:
			break
		got += g
		if g >= 9.99:
			full += 1
	check(full == 7 or full == 8, "seven or eight buckets in it, not a barrelful's sixteen (%d)" % full)
	check(got < 85.0 and c.litres >= 0.0, "no more came out than was in it (%.0f l)" % got)
	check(c.skin == "", "the bucket broke the skin on it")
	check(not b.is_in_group(&"water_source"), "too low to dip, it's no use to the line")
	check(kg - b.mass() > 60.0, "and it's that much lighter (%.0f kg)" % (kg - b.mass()))
	# What's kept of it.
	var d := c.to_dict()
	c.set_litres(c.capacity)
	c.restore(d)
	check(absf(c.litres - float(d.litres)) < 0.01, "a save keeps what's left in it")
	c.set_litres(c.capacity * 0.98)
	check(b.is_in_group(&"water_source") and c.litres > 160.0, "filled after a fire, it's a barrelful")
	var t := WaterTrough.new()
	world.add_child(t)
	check(PropContents.fill_from(t, 10.0) == 10.0, "a trough gives a bucketful always")


func test_a_ball_under_the_level_lets_it_out_and_gone_over_it_is_empty() -> void:
	var b := await _put(&"fire_barrel")
	b.go_loose(Vector3(1.5, 0.5, 0.0))
	await physics_frames(3)
	check(b.contents.released and b.contents.litres == 0.0, "gone over with no lid on it, the lot's in the street")
	check(PropContents.fill_from(b, 10.0) == 0.0, "nothing left to dip")
	check(not b.is_in_group(&"water_source"), "nor any use to the line")


func test_your_bucket_comes_up_with_what_the_barrel_has() -> void:
	var b := await _put(&"fire_barrel", Vector3(0, 0, -0.9))
	var player: Player = load("res://scenes/player.tscn").instantiate()
	world.add_child(player)
	player.global_position = Vector3.ZERO
	await physics_frames(3)
	var k := player.bucket()
	player.select_weapon(k)
	await wait_until(func() -> bool: return k.is_ready_in_hand(), 180)
	k.needs_captured_mouse = false
	check(k.water_in_reach() == b, "the barrel's water is in reach")
	b.contents.set_litres(15.0)
	var before := b.contents.litres
	check(k.fill(), "he dips it")
	await wait_until(func() -> bool: return k.litres > 0.0, 200)
	check(k.litres > 1.0 and k.litres < 10.0, "and it comes up short (%.1f l)" % k.litres)
	check(absf(before - b.contents.litres - k.litres) < 0.01, "what's in the bucket's gone from the barrel")


# --- The bench ------------------------------------------------------------------------------------------------

func test_two_men_at_the_west_end_fold_the_bench() -> void:
	var b := await _put(&"jail_bench")
	var men: Array[Sitter] = []
	for i in 3:
		var m := Sitter.new()
		world.add_child(m)
		men.append(m)
	check(b.places.size() == 3 and b.place(&"west") != null, "it seats three")
	check(b.place(&"west").sit(men[0]), "one man sits at the west end")
	await physics_frames(20)
	check(not b.loose, "and it holds him")
	check(b.place(&"east").sit(men[1]), "another at the east end")
	await physics_frames(20)
	check(not b.loose and b.place(&"east").seated == men[1], "and it holds the two")
	b.place(&"east").leave()
	check(b.place(&"east").seated == null, "he gets up")
	check(not b.place(&"west").sit(men[2]), "nobody sits in a man's lap")
	check(b.place(&"middle").sit(men[2]), "a second sits down by the first")
	await physics_frames(30)
	check(b.loose, "and it goes over (%.0f kg on the joint)" % b.joint_load(b.definition.joints[0]))
	check(men[0].limp and men[2].limp and not men[1].limp, "with the two of them, and not the man who'd got up")
	check(not b.place(&"west").sit(men[0]), "there's no sitting on it now")
	b.stand_again()
	await physics_frames(5)
	check(not b.loose and b.rubble.is_empty() and b.place(&"west").seated == null, "set up again, it stands")
	check(b.place(&"west").sit(men[1]), "and can be sat on")
	await physics_frames(20)
	check(not b.loose, "by one")


func test_two_at_the_east_end_do_not() -> void:
	var b := await _put(&"jail_bench")
	for k: StringName in [&"east", &"middle"]:
		var m := Sitter.new()
		world.add_child(m)
		b.place(k).sit(m)
	await physics_frames(30)
	check(not b.loose, "the east end has its brace (%.0f kg on the west one's)" % b.joint_load(b.definition.joints[0]))


# --- The rail ---------------------------------------------------------------------------------------------------

func _tied(rot := {}) -> Array:
	var r := HitchingRail.new()
	r.structure_id = &"t_rail"
	r.length = 5.4
	r.rot = rot
	world.add_child(r)
	var h := Horse.new()
	world.add_child(h)
	h.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(0.85, 0.0, -1.7))
	h.tie_to(Vector3(0.85, 1.03, 0.0))
	await physics_frames(5)
	return [r, h]


func _data() -> Dictionary:
	return (JSON.parse_string(FileAccess.get_file_as_string(TownQuirks.CONFIG)) as Dictionary).bolt


func test_a_sound_post_holds_him() -> void:
	var x := await _tied()
	var r := x[0] as HitchingRail
	var h := x[1] as Horse
	check(r.post_holds("post0") > 8000.0, "a sound post holds a good deal (%.0f N)" % r.post_holds("post0"))
	var was := h.global_position
	var b := HorseBolt.start(h, r, Vector3(-3, 1, 0), _data(), -5.0)
	var over := [false]
	b.done.connect(func() -> void: over[0] = true)
	await wait_until(func() -> bool: return over[0], 60 * 10)
	check(over[0] and r.stands(), "he hauls back and the rail holds")
	check(h.global_position.distance_to(was) < 0.1 and h.tied and h.gait == null, "and he stands where he stood, tied")


func test_the_rotten_post_goes_and_he_goes_with_the_rail() -> void:
	var x := await _tied({"post0": 0.12})
	var r := x[0] as HitchingRail
	var h := x[1] as Horse
	check(r.post_holds("post0") < 2000.0, "rotten, it holds little (%.0f N)" % r.post_holds("post0"))
	var was := h.global_position
	var b := HorseBolt.start(h, r, Vector3(-3, 1, 0), _data(), -5.0)
	var gone := [false, false]
	b.away.connect(func() -> void: gone[0] = true)
	b.done.connect(func() -> void: gone[1] = true)
	await wait_until(func() -> bool: return gone[0], 60 * 4)
	check(gone[0] and not r.stands(), "the post comes up")
	check(not r._part("post1").broken, "and the other stands")
	var rb := b.dragging
	check(rb != null and rb.mass > 15.0, "the rail's a thing of its own (%.0f kg)" % (rb.mass if rb else 0.0))
	if rb == null:
		return
	var from := rb.global_position
	var top := 0.0
	var worst_rein := 0.0
	var pulled := 0.0
	for i in 60 * 45:
		await physics_frames(1)
		if gone[1]:
			break
		top = maxf(top, b.speed)
		pulled = maxf(pulled, b.tension)
		worst_rein = maxf(worst_rein, b._bit().distance_to(h.tie_point))
	check(gone[1], "he stops in the end")
	check(top > 2.8, "he trots (%.1f m/s)" % top)
	check(h.global_position.distance_to(was) > 45.0, "a good way down the street (%.0f m)" % h.global_position.distance_to(was))
	check(h.global_position.x > was.x + 40.0, "away from the shot")
	check(rb.global_position.distance_to(from) > 40.0, "and the rail with him (%.0f m)" % rb.global_position.distance_to(from))
	check(rb.global_position.distance_to(h.global_position) < 6.0, "still on his reins")
	check(worst_rein < 1.5 and pulled > 100.0, "pulled by them, not carried (%.2f m, %.0f N)" % [worst_rein, pulled])
	check(h.tied and h.gait == null and h.has_meta(&"not_to_ride"), "he stands with it")
	r.stand_again()
	check(r.stands() and r.rot.has("post0"), "propped up again, with the same post")


## What he drags caught fast (held here as a wagon would): he tries it both ways, and then the leather parts and he
## goes without it, not stood leaning on it for good.
func test_caught_both_ways_his_reins_part() -> void:
	var x := await _tied({"post0": 0.12})
	var h := x[1] as Horse
	var was := h.global_position
	var b := HorseBolt.start(h, x[0] as HitchingRail, Vector3(-3, 1, 0), _data(), -5.0)
	var out := [false, {}, false]
	b.done.connect(func() -> void: out[0] = true)
	await wait_until(func() -> bool: return b.dragging != null, 60 * 4)
	if not check(b.dragging != null, "the post comes up"):
		return
	b.dragging.freeze = true
	for i in 60 * 45:
		await physics_frames(1)
		if out[0]:
			break
		out[1][b.way] = true
		out[2] = b.parted
	check((out[1] as Dictionary).size() == 2, "he tries both ways")
	check(out[2] and not h.tied, "his reins part")
	check(out[0] and h.global_position.distance_to(was) > 45.0, "and he's off without it (%.0f m)" % h.global_position.distance_to(was))


## Going, each hoof stays where it's put while it's down.
func test_his_hooves_stay_put_while_they_are_down() -> void:
	var h := Horse.new()
	world.add_child(h)
	await physics_frames(3)
	h.set_process(false)
	h.gait = HorseGait.new()
	h.gait.speed = 3.0
	var was := {}
	var worst := 0.0
	var lifted := 0.0
	for i in 120:
		h.gait.step(1.0 / 60.0)
		h.global_position.x -= 3.0 / 60.0
		h.gait.pose(h)
		for l: Array in HorseGait.LEGS:
			var p := h.global_transform * h.bone_at(l[2])
			lifted = maxf(lifted, p.y)
			var u := fposmod(h.gait.phase + float(l[3]), 1.0)
			var down := u > 0.08 and u < HorseGait.DUTY - 0.08
			if down and was.has(l[2]):
				worst = maxf(worst, Vector2(p.x - was[l[2]].x, p.z - was[l[2]].z).length())
			was[l[2]] = p
			if not down:
				was.erase(l[2])
	check(worst < 0.02, "no hoof slides while it's down (%.3f m a tick at worst, he's going 0.05)" % worst)
	check(lifted > 0.25, "and they're picked up between (%.2f m)" % lifted)
