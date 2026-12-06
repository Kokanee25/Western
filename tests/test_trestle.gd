extends TestCase
## The timber viaduct (the trestle lab, #623; src/train/trestle.gd): it's built from the route's
## crossing and the ground under it, stands under its own weight at rest, carries the train across
## with nothing failing, falls by its load paths when its posts are cut, a light charge leaves it
## standing empty and the engine's weight finishes it, the train goes with it keeping its momentum,
## and a save keeps the wreck.

const LAB_LINE := preload("res://experiments/trestle_lab/lab_line.gd")

var world: Node3D
var tuning: TrainTuning


func before_each() -> void:
	tuning = load("res://config/train.tres")
	world = Node3D.new()
	add_child(world)


func after_each() -> void:
	world.queue_free()
	await physics_frames(2)


func _line(with_train := false) -> TrackLine:
	return LAB_LINE.build(world, tuning, LAB_LINE.ROUTE, null, "start", with_train)


func test_the_viaduct_is_built_and_stands() -> void:
	var line := _line()
	check_eq(line.trestles.size(), 1, "the route's crossing is a Trestle")
	var tr: Trestle = line.trestles[0]
	var rep := tr.report()
	print("  trestle: %s" % [rep])
	# The Bridge on the River Kwai's size (Sean, 2026-11-04): 425 ft long, ~90 ft over the water.
	check(float(rep.tallest) > 22.0 and float(rep.tallest) < 32.0, "~27 m at the middle (%.1f)" % float(rep.tallest))
	check(float(rep.length) > 110.0 and float(rep.length) < 150.0, "~130 m long (%.0f)" % float(rep.length))
	check(tr.members_without_load_path().is_empty(), "every member has a load path to the ground")
	var a := StructuralAnalysis.new(tr.tuning).analyse(tr)
	var worst := ""
	var u := 0.0
	for id in a.utilisation:
		if float(a.utilisation[id]) > u:
			u = float(a.utilisation[id])
			worst = String(id)
	print("  worst under its own weight: %s %.3f (%s)" % [worst, u, a.mode.get(StringName(worst), "")])
	check(a.overloaded().is_empty(), "nothing overloaded under its own weight")
	var broke := tr.settle()
	check(broke.is_empty(), "nothing breaks under its own weight (%d)" % broke.size())
	var resting := 0
	for m in tr.get_members():
		if m.resting():
			resting += 1
	check_eq(resting, tr.member_count(), "every member at rest in its batch")


## The middle (tallest) bent.
func _mid(tr: Trestle) -> Dictionary:
	var best: Dictionary = tr.bents[0]
	for b in tr.bents:
		if float(b.height) > float(best.height):
			best = b
	return best


## Every post of a bent's bottom story cut outright (what a big enough charge does).
func _cut_bottom(tr: Trestle, bent: Dictionary) -> void:
	var st: Dictionary = (bent.stories as Array).back()
	var posts: Array[StructureMember] = []
	var pushes: Array[Vector3] = []
	for p: StructureMember in st.posts:
		posts.append(p)
		pushes.append(Vector3.ZERO)
	tr.break_members(posts, pushes)


## The train standing with its engine's middle at s (its loads put on: every panel, sound or not).
func _stand(line: TrackLine, tr: Trestle, s: float, everywhere := false) -> Train:
	var train := Train.new()
	train.name = "Train"
	line.add_child(train)
	train.setup(line, tuning)
	var c0: Dictionary = train.sim.cars[0]
	train.place(s + (float(c0.trucks.x) + float(c0.trucks.y)) * 0.5)
	tr.only_weak = not everywhere
	for k in tr.tt.load_every:
		tr.carry(train)
	return train


func _worst(tr: Trestle, kinds: Array) -> Array:
	var a := StructuralAnalysis.new(tr.tuning).analyse(tr)
	var u := 0.0
	var id := &""
	for k in a.utilisation:
		var m := tr.get_member(k)
		if m and (kinds.is_empty() or m.kind in kinds) and float(a.utilisation[k]) > u:
			u = float(a.utilisation[k])
			id = k
	return [u, id, a.mode.get(id, &"")]


## On a sound deck the engine and its tender can't break anything, wherever they stand: the full
## analysis with the train's weight everywhere (no shortcut) leaves the hardest-worked member under
## half its strength, and the bents under it under a tenth. That's why only the weakened panels
## take the train's weight into the analysis as it crosses (Trestle.only_weak) and an intact bent's
## posts aren't worked out again under a moving load (closure_stop): neither changes what breaks.
func test_a_sound_deck_carries_the_train_anywhere() -> void:
	var line := _line()
	var tr: Trestle = line.trestles[0]
	tr.settle()
	var mid := _mid(tr)
	var worst := 0.0
	var worst_bent := 0.0
	var what := ""
	for off in [-2.44, -1.2, 0.0, 1.2, 2.44]:
		var train := _stand(line, tr, float(mid.s) + float(off), true)
		var w := _worst(tr, [])
		var wb := _worst(tr, [&"post", &"bent_sill"])
		if float(w[0]) > worst:
			worst = float(w[0])
			what = "%s %s" % [w[1], w[2]]
		worst_bent = maxf(worst_bent, float(wb[0]))
		check(tr.settle().is_empty(), "nothing breaks with the engine at %+.1f m from the tallest bent" % float(off))
		train.free()
		for d: Dictionary in tr.stringers:
			(d.member as StructureMember).extra_points = PackedVector2Array()
	print("  under the engine: worst %.3f (%s), the bent's posts and sills %.3f" % [worst, what, worst_bent])
	check(worst < 0.5, "the hardest-worked member under half its strength (%.3f)" % worst)
	check(worst_bent < 0.1, "the bent's posts and sills under a tenth (%.3f)" % worst_bent)


## Cut every post of the tallest bent's bottom story: the support graph brings down everything
## above the cut in that bent (its stories, its cap); the stringers over it hold, the chords that
## span it now twice as far and those jointed on its cap as cantilevers off the next bent (their
## other end still on two caps), so the deck holds empty: no rail gone, everything left has a load
## path, the next bent stands.
func test_cut_posts_fall_by_the_load_paths_and_the_deck_holds_empty() -> void:
	var line := _line()
	var tr: Trestle = line.trestles[0]
	tr.settle()
	var mid := _mid(tr)
	_cut_bottom(tr, mid)
	tr.settle()
	await physics_frames(2)
	check((mid.cap as StructureMember).broken, "the bent's cap came down with it")
	var all_gone := true
	for st: Dictionary in mid.stories:
		for p: StructureMember in st.posts:
			all_gone = all_gone and p.broken
	check(all_gone, "every story of the bent above the cut fell")
	var over := 0
	for d: Dictionary in tr.stringers:
		if int(d.u) < int(mid.index) and int(d.v) > int(mid.index):
			over += 1
		if int(d.u) <= int(mid.index) and int(d.v) >= int(mid.index):
			check(not (d.member as StructureMember).broken, "a stringer over the cut bent holds empty (%s)" % (d.member as StructureMember).member_id)
	check_eq(over, 2, "one chord a rail spans the cut bent")
	for r: Dictionary in tr.rails:
		check(not (r.member as StructureMember).broken, "the rails stay")
	check(tr.members_without_load_path().is_empty(), "everything left has a load path")
	var neighbour: Dictionary = tr.bents[tr.bents.find(mid) + 1]
	check(not (neighbour.cap as StructureMember).broken, "the next bent stands")
	check(line.state.first_ahead(tr.from_s, 1, tr.to_s - tr.from_s).is_empty(), "the line's state calls the deck sound (empty)")


## The train coming on at `kmh` from `back` m short of s.
func _coming(line: TrackLine, s: float, back: float, kmh: float) -> Train:
	var train := Train.new()
	train.name = "Train"
	line.add_child(train)
	train.setup(line, tuning)
	train.place(s - back)
	train.sim.set_speed(kmh / 3.6)
	return train


## A light charge's work (the tallest bent's two inner bottom posts cut): it stands empty, two posts
## gone and nothing else; the engine rolling onto it brings the bent down under it, the deck goes,
## and the train leaves the rails there (the bridge's own way: kind `fell`).
func test_a_light_charge_holds_empty_and_the_engine_finishes_it() -> void:
	var line := _line()
	var tr: Trestle = line.trestles[0]
	tr.settle()
	var mid := _mid(tr)
	var st: Dictionary = (mid.stories as Array).back()
	var posts: Array = st.posts
	var n := posts.size()
	var inner: Array[StructureMember] = [posts[n / 2 - 1], posts[n / 2]]
	tr.break_members(inner, [Vector3.ZERO, Vector3.ZERO] as Array[Vector3])
	tr.settle()
	await physics_frames(10)
	var broken := 0
	for m in tr.get_members():
		if m.broken:
			broken += 1
	check_eq(broken, 2, "empty, only the two posts are gone")
	check(not (mid.cap as StructureMember).broken, "the bent stands empty")
	var train := _coming(line, float(mid.s), 60.0, 15.0)
	var ok := await wait_until(func() -> bool: return not train.derail.is_empty(), 60 * 30)
	check(ok, "the train leaves the rails on the bridge")
	if ok:
		check_eq(String(train.derail.kind), "fell", "the deck went from under it")
		check_near(float(train.derail.s), float(mid.s), 12.0, "where the bent was (%.1f of %.1f)" % [float(train.derail.s), float(mid.s)])
	check((mid.cap as StructureMember).broken, "the engine's weight brought the bent down")


## Three bents side by side cut: the deck over them falls empty; the train coming on at 30 km/h
## goes off the end there, handed to its bodies as the bridge does it (kind `fell`) at its speed
## (momentum kept). Whether it then goes down into the gorge or stops on what's left is chaotic run
## to run (Jolt's threads): the lab's table measures it (5 of 15 in round 1), not this test.
func test_the_train_hands_off_at_the_gap_with_its_momentum() -> void:
	var line := _line()
	var tr: Trestle = line.trestles[0]
	tr.settle()
	var mid := _mid(tr)
	var i := tr.bents.find(mid)
	for k in 3:
		_cut_bottom(tr, tr.bents[i + k])
	tr.settle()
	await physics_frames(60 * 5)
	check(not line.state.first_ahead(tr.from_s, 1, tr.to_s - tr.from_s).is_empty(), "the deck over them is gone (empty)")
	var train := _coming(line, float(mid.s), 70.0, 30.0)
	var p1d := [0.0]
	train.derailed.connect(func(_i: Dictionary) -> void:
		var p := Vector3.ZERO
		var m := 0.0
		for b: Dictionary in train.wreck.bodies:
			var rb := b.body as RigidBody3D
			p += rb.linear_velocity * rb.mass
			m += rb.mass
		p1d[0] = p.length() / m)
	var ok := await wait_until(func() -> bool: return not train.derail.is_empty(), 60 * 20)
	check(ok, "it goes off the end of the deck")
	if not ok:
		return
	check_eq(String(train.derail.kind), "fell", "the bridge's hand-off")
	check_near(float(p1d[0]), float(train.derail.kmh) / 3.6, 0.6, "handed over at its speed (%.2f m/s of %.2f)" % [float(p1d[0]), float(train.derail.kmh) / 3.6])


## A save keeps the wreck: the bridge built again and the save put back has the same members broken,
## its rubble where it lay, and nothing more falls.
func test_a_save_keeps_the_bridge_wreck() -> void:
	var line := _line()
	var tr: Trestle = line.trestles[0]
	tr.settle()
	_cut_bottom(tr, _mid(tr))
	tr.settle()
	await physics_frames(60 * 4)
	var d := tr.save_dict()
	var was := (d.broken as Array).duplicate()
	was.sort()
	var pieces := (d.rubble as Array).size()
	check(was.size() > 50 and pieces > 0, "something to keep (%d broken, %d pieces)" % [was.size(), pieces])
	var json: Dictionary = JSON.parse_string(JSON.stringify(d))
	line.free()
	await physics_frames(2)
	var again := _line()
	var tr2: Trestle = again.trestles[0]
	var missed := tr2.restore_dict(json)
	check_eq(missed, 0, "every member found")
	tr2.settle()
	await physics_frames(10)
	var now := (tr2.save_dict().broken as Array).duplicate()
	now.sort()
	check_eq(now, was, "the same members broken, and nothing more fell")
	var alive := 0
	for rb in tr2.rubble:
		if is_instance_valid(rb):
			alive += 1
	check(alive > 0 and alive <= pieces, "its rubble put back (%d of %d pieces)" % [alive, pieces])
	# Each restored piece against where the save had the piece its first member was in (a member
	# snapped in two lies whole where its first half lay: half its length off, so the median).
	var saved_at := {}
	for p: Dictionary in d.rubble:
		for path in p.members:
			if not saved_at.has(path):
				saved_at[path] = Vector3(p.origin[0], p.origin[1], p.origin[2])
	var offs: Array[float] = []
	var prefix := String(tr2.structure_id) + "/"
	for rb in tr2.rubble:
		if not is_instance_valid(rb):
			continue
		var ids: Array = rb.get_meta(&"members", [])
		var key := String(ids[0]).trim_prefix(prefix) if not ids.is_empty() else ""
		if saved_at.has(key):
			offs.append((tr2.crossing_frame().affine_inverse() * rb.global_position).distance_to(saved_at[key]))
	offs.sort()
	var median := offs[offs.size() / 2] if not offs.is_empty() else INF
	check(median < 0.25, "its pieces where they lay (median %.2f m off, %d pieces)" % [median, offs.size()])




## A save after a proper job (#1372): three bents cut out and both rails cut over the middle one.
## Built again and the save put back, the cut rails' lengths stand on their ties (the gap broken on
## each side, the lengths either side not), the track's state reads the same rails gone, and the
## rails that hung over the hole hang again on their pins where they hung (they don't drop), and
## the ties from them on their spikes.
func test_a_save_keeps_the_cut_and_hanging_rails() -> void:
	var line := _line()
	var tr: Trestle = line.trestles[0]
	tr.settle()
	var mid := _mid(tr)
	var i := tr.bents.find(mid)
	var kg := Blast.t().tnt_per_stick * 4.0
	var s := float(mid.s)
	for side in [-1, 1]:
		Blast.detonate(world, _against_rail(tr, s, side), kg)
	await physics_frames(10)
	for k in 3:
		_cut_bottom(tr, tr.bents[i - 1 + k])
	tr.settle()
	await physics_frames(60 * 4)
	# (A save comes when he sleeps, long after: the hanging rails at rest, not swinging.)
	# Still for a whole second, the rails and the ties on them (a swing's top reads still for a tick).
	var still := [0]
	var at_rest := await wait_until(func() -> bool:
		var bodies: Array = tr.hanging.map(func(h: Dictionary) -> Object: return h.body) + tr.spikes.map(func(sp: Dictionary) -> Object: return sp.body)
		var moving := bodies.any(func(b: Object) -> bool: return is_instance_valid(b) and not (b as RigidBody3D).freeze and (b as RigidBody3D).linear_velocity.length() > 0.05)
		still[0] = 0 if moving else still[0] + 1
		return still[0] >= 60, 60 * 40)
	check(at_rest, "the hanging track came to rest")
	var d := tr.save_dict()
	var track := line.state.to_dict()
	check(not (d.cuts as Dictionary).is_empty(), "rails cut (%d)" % (d.cuts as Dictionary).size())
	var pins := (d.pins as Array).size()
	var hung := tr.hanging.size()
	check(pins > 0 and hung > 0, "rails hang over the hole (%d on %d pins)" % [hung, pins])
	var gone_before := _rails_gone(tr)
	var hung_at := {}
	for h: Dictionary in tr.hanging:
		hung_at[(h.member as StructureMember).member_id] = tr.crossing_frame().affine_inverse() * (h.body as RigidBody3D).global_position
	var json: Dictionary = JSON.parse_string(JSON.stringify(d))
	var track_json: Dictionary = JSON.parse_string(JSON.stringify(track))
	line.free()
	await physics_frames(2)
	var again := _line()
	var tr2: Trestle = again.trestles[0]
	check_eq(tr2.restore_dict(json), 0, "every member and pin found")
	check_eq(again.state.from_dict(track_json), 0, "the track's damage placed")
	tr2.settle()
	await physics_frames(60 * 2)
	check_eq(_rails_gone(tr2), gone_before, "the same stretches of rail gone, side by side")
	for side in [-1, 1]:
		var piece := tr2.rail_at(side, s - 1.0)
		check(piece != null and String(piece.member_id).get_slice("/", 4) in ["a", "b"], "a cut rail's length in its place (side %d: %s)" % [side, piece.member_id if piece else "none"])
		var broken_here := false
		for w: Dictionary in again.state.at(s):
			broken_here = broken_here or (w.kind == &"broken" and int(w.side) == side)
		check(broken_here, "the line broken at the cut on side %d" % side)
	check_eq(tr2.hanging.size(), hung, "the same rails hang")
	var worst := 0.0
	for h: Dictionary in tr2.hanging:
		var was: Vector3 = hung_at.get((h.member as StructureMember).member_id, Vector3.INF)
		var off := (tr2.crossing_frame().affine_inverse() * (h.body as RigidBody3D).global_position).distance_to(was)
		worst = maxf(worst, off)
	check(worst < 0.75, "each hanging where it hung (worst %.2f m off: it settles a little on its pins)" % worst)
	check_eq(tr2.save_dict().pins.size(), pins, "on their pins")
	check_eq(tr2.spikes.size(), (d.spikes as Array).size(), "the ties hang from them by their spikes again")


## The rails gone (by the track's own damage list): side and stretch, sorted.
func _rails_gone(tr: Trestle) -> Array:
	var out := []
	for r: Dictionary in tr.damage().rails:
		out.append("%d %.2f-%.2f" % [int(r.side), float(r.a), float(r.b)])
	out.sort()
	return out


# --- Round 3 (#658): the rails torn at the hole, the train off the end, coupled till it lands -----

## A charge's spot against a rail's outer face at s (a bundle of `sticks`, on the ties).
func _against_rail(tr: Trestle, s: float, side: int, sticks := 4) -> Vector3:
	var t := tr.train_tuning
	var f := tr.line.transform_at(s)
	var x := float(side) * (t.gauge * 0.5 + t.rail_size.x + DynamiteStick.radius_of(sticks) + 0.003)
	return tr.line.global_transform * (f * Vector3(x, -t.rail_size.y * 0.5, 0.0))


## Only a charge at the rail cuts it (Sean on #658: "a bundle only low on a post doesn't touch the
## rail at all"). Bundles on the tallest bent's bottom posts, 26 m down, leave every rail whole and
## unbent; a bundle against one rail over the bent cuts that rail there (FM 5-250's rail charge): a
## short stretch gone, the lengths either side standing on their ties, the line broken there on
## that side, the other rail whole.
func test_only_a_charge_at_the_rail_cuts_it() -> void:
	var line := _line()
	var tr: Trestle = line.trestles[0]
	tr.settle()
	var mid := _mid(tr)
	var kg := Blast.t().tnt_per_stick * 4.0
	var st: Dictionary = (mid.stories as Array).back()
	var p: StructureMember = (st.posts as Array)[0]
	var foot := p.global_transform * Vector3(0.0, 0.0, -p.size.z * 0.5)
	Blast.detonate(world, foot + p.global_transform.basis.z.normalized() * 0.6 + p.global_transform.basis.y.normalized() * (p.size.y * 0.5 + 0.05), kg)
	await physics_frames(10)
	for r: Dictionary in tr.rails:
		check(not (r.member as StructureMember).broken, "a bundle low on a post leaves the rails whole")
	check(tr.bent.is_empty(), "nor bent (%s)" % [tr.bent])
	var s := float(mid.s)
	Blast.detonate(world, _against_rail(tr, s, -1), kg)
	await physics_frames(10)
	var r := tr.rail_at(-1, s)
	check(r != null and r.broken, "the bundle against the left rail cut it there")
	var before := tr.rail_at(-1, s - 1.0)
	var after := tr.rail_at(-1, s + 1.0)
	check(before != null and not before.broken and after != null and not after.broken, "the lengths either side of the cut stand on their ties")
	var right := tr.rail_at(1, s)
	check(right != null and not right.broken, "the right rail whole")
	var broken_here := false
	for w: Dictionary in line.state.at(s):
		broken_here = broken_here or (w.kind == &"broken" and int(w.side) == -1)
	check(broken_here, "the line's state broken at the cut, on the left")
	check(tr.rail_events.any(func(e: Dictionary) -> bool: return e.what == "cut"), "the cut logged")


## Three bents cut out from under the deck (charges only at the posts): the rails over the hole
## don't drop free, they hang on their joints from the rails either side (a washout's track, the
## line looking whole from the cab), and the engine coming onto them is too much for them: the
## rail ends past their ties give under its wheels, the hanging lengths' joints let go, and it goes.
func test_rails_over_a_long_hole_hang_and_go_under_the_engine() -> void:
	var line := _line()
	var tr: Trestle = line.trestles[0]
	tr.settle()
	var mid := _mid(tr)
	var i := tr.bents.find(mid)
	for k in 3:
		_cut_bottom(tr, tr.bents[i + k])
	tr.settle()
	await physics_frames(60 * 5)
	check(tr.hanging.size() >= 2, "rails hang over the hole on their joints (%d)" % tr.hanging.size())
	for h: Dictionary in tr.hanging:
		var rb := h.body as RigidBody3D
		var rail_y := (tr.line.global_transform * tr.line.point_at((float(h.a) + float(h.b)) * 0.5)).y
		check(rb.global_position.y > rail_y - 4.0, "a hanging rail still up by the deck (%.1f m under it)" % (rail_y - rb.global_position.y))
	# The ties over the hole hang from them by their spikes (#1372), a rope ladder; the deck's other
	# timbers (the guards over the ties' ends, the stringers) went down.
	var ladder := {}
	var low := 0.0
	for sp: Dictionary in tr.spikes:
		var rb := sp.body as RigidBody3D
		if is_instance_valid(rb) and not ladder.has(rb):
			ladder[rb] = true
			var l := tr.line.global_transform.affine_inverse() * rb.global_position
			low = maxf(low, tr.line.point_at(tr.line.curve.get_closest_offset(l)).y - l.y)
	check(ladder.size() >= 15, "the ties hang from the rails (%d, %d drawn)" % [ladder.size(), tr.ties_drawn])
	check(low < 4.0, "up by the rails (the lowest %.1f m under the rail)" % low)
	var gone := {"guard": 0, "stringer": 0}
	for m in tr.get_members():
		if m.broken and gone.has(String(m.kind)):
			gone[String(m.kind)] += 1
	check(int(gone.guard) > 0 and int(gone.stringer) > 0, "the guards and stringers went down (%s)" % gone)
	var train := _coming(line, float(mid.s), 70.0, 30.0)
	var ok := await wait_until(func() -> bool: return not train.derail.is_empty(), 60 * 20)
	check(ok, "the train goes off the end")
	await physics_frames(60 * 3)
	var gave := tr.rail_events.filter(func(e: Dictionary) -> bool: return e.what in ["gives", "joints let go"])
	check(not gave.is_empty(), "the rails gave under it (%s)" % [tr.rail_events.map(func(e: Dictionary) -> String: return str(e.what)).slice(-6)])


## A proper job (three bents and both rails cut at the hole's near end) and the train at line speed
## (40 km/h): handed off with its momentum, the engine goes on past the end of the rails as it falls
## (its nose down first, the rear truck still on the rail), and no coupler lets go before the first
## car is down: the cars go over on their couplers, one by one.
func test_the_train_goes_over_the_end_coupled() -> void:
	var line := _line()
	var tr: Trestle = line.trestles[0]
	tr.settle()
	var mid := _mid(tr)
	var i := tr.bents.find(mid)
	for k in 3:
		_cut_bottom(tr, tr.bents[i + k])
	var kg := Blast.t().tnt_per_stick * 4.0
	for side in [-1, 1]:
		Blast.detonate(world, _against_rail(tr, float(mid.s), side), kg)
	tr.settle()
	await physics_frames(60 * 5)
	var train := _coming(line, float(mid.s), 90.0, 40.0)
	var ok := await wait_until(func() -> bool: return not train.derail.is_empty(), 60 * 20)
	check(ok, "it goes off the end of the rails")
	if not ok:
		return
	var inv := line.global_transform.affine_inverse()
	var e := train.wreck.body(0)
	var s0 := line.curve.get_closest_offset(inv * e.global_position)
	var nose_first := false
	var s_down := -1.0
	for k in 60 * 6:
		await physics_frames(1)
		if not is_instance_valid(e):
			break
		var l := inv * e.global_position
		var ss := line.curve.get_closest_offset(l)
		var dy := l.y - line.point_at(ss).y
		var pitch := rad_to_deg(asin(clampf((-e.global_basis.z).y, -1.0, 1.0)))
		if dy > -2.0 and pitch < -8.0:
			nose_first = true  # its nose down while its middle's still up by the rail (round 4: the
			# track's hanging ties under the rail end take its front truck down a little first)
		if dy < -10.0:
			s_down = ss
			break
	check(nose_first, "the engine's nose went down first")
	var on := []
	if is_instance_valid(e):
		for b in e.get_colliding_bodies():
			on.append(String((b as StructureMember).member_id) if b is StructureMember else "%s%s%s" % [str(b.get_meta(&"members", []).slice(0, 2)), " frozen" if b is RigidBody3D and (b as RigidBody3D).freeze else "", " hanging" if b.has_meta(&"hanging_rail") else ""])
	check(s_down > 0.0, "the engine went down (it rests on %s; %s)" % [on, tr.rail_events.slice(-4).map(func(x: Dictionary) -> String: return str(x.what))])
	print("  engine off at s %.1f, 10 m down at %.1f (%.1f m on)" % [s0, s_down, s_down - s0])
	if s_down - s0 < 6.0: print("  EVENTS ", train.wreck.events)
	# Carried on: 13.6-14.1 m on CI's runs, but once (#1568, build 6353) its engine went on into the
	# next bent still standing, past the three cut (bents[i + 3] on: "bent%03d" from i + 4), and came down
	# there 5.3 m on: carried on as much, stopped by the trestle itself.
	var into_next: bool = train.wreck.events.any(func(ev: Dictionary) -> bool:
			var mem := String(ev.get("member", ""))
			return ev.what == "struck" and int(ev.car) == 0 and mem.begins_with("bent") and mem.substr(4, 3).to_int() >= i + 4)
	check(s_down - s0 > 6.0 or into_next, "it carried on past the end as it fell (%.1f m; into the next bent %s)" % [s_down - s0, into_next])
	await physics_frames(60 * 4)
	var first_down := INF
	for ev: Dictionary in train.wreck.events:
		if ev.what == "landed":
			first_down = minf(first_down, float(ev.t))
	# A coupler crushed by telescoping is no coupler letting go (Sean, #1597, A): with the engine and car 1
	# hanging over the edge from car 2, caught on the deck's broken end, the car behind ran into car 2 and
	# telescoped ~1 s before the hanging cars were down (3 in 100 in-process repeats, #1595). Every coupler
	# of the cars going over held; couplers pulled apart (in the air, a jackknife) still count.
	for ev: Dictionary in train.wreck.events:
		if ev.what == "coupler torn" and ev.why != "telescoped":
			check(float(ev.t) >= first_down, "no coupler let go before the first car was down (%s at %.2f s, first down %.2f)" % [ev.why, float(ev.t), first_down])
