extends TestCase
## The jail's iron doors (#1995, Sean's 1A on #1988): the corridor's grille gate and the three cells'
## barred doors hung as Doors' leaves (DoorLeaf.iron), built on the jail's lab set as the room walker
## builds it. Shut and locked as the town stands them; only the deputy's key ring (`cells`) opens them,
## from either side (a man in a cell is locked in); slammed to, they lock again; no townsman opens a
## cell's door in passing; a boot rings off them and a ball doesn't take the lock; they swing heavy;
## a cell's door opened lies back along its cage, the corridor kept clear.

const Lab := preload("res://experiments/building_lab/lab.gd")
const SPEC := "res://config/buildings/jail.json"

var lab: Node3D
var doors: Doors


func before_each() -> void:
	Lab.spec_path = SPEC
	lab = Lab.new()
	add_child(lab)
	Lab.spec_path = ""
	await physics_frames(3)
	doors = Doors.new()
	lab.add_child(doors)
	doors.add_buildings({"jail": lab.building})
	await physics_frames(2)


func after_each() -> void:
	lab.queue_free()
	await physics_frames(2)


func _iron() -> Array[DoorLeaf]:
	var out: Array[DoorLeaf] = []
	for d in doors.leaves:
		if d.iron:
			out.append(d)
	return out


func _cells() -> Array[DoorLeaf]:
	var out: Array[DoorLeaf] = []
	for d in _iron():
		if d.cell:
			out.append(d)
	return out


func test_the_gate_and_the_cells_are_hung_shut_and_locked() -> void:
	var iron := _iron()
	check_eq(iron.size(), 4, "the gate and three cells' doors are leaves")
	check_eq(_cells().size(), 3, "three of them cells'")
	for d in iron:
		check(d.is_shut(), "%s stands shut (%.0f)" % [d.id, d.deg])
		check_eq(d.lock, &"locked", "%s locked" % d.id)
		check_eq(d.key, &"cells", "%s on the deputy's ring" % d.id)
		check(not d.outside, "%s isn't a way in (the town's hours leave it be)" % d.id)
	check(doors.holds("deputy", &"cells"), "the deputy carries the ring")
	check(not doors.holds("player", &"cells"), "Harlan doesn't")


func test_only_the_key_opens_them_from_either_side() -> void:
	for d in _iron():
		check(d.refuses(-1, false) and d.refuses(1, false), "%s: no key, no way from either side" % d.id)
		check(not d.refuses(1, true) and not d.refuses(-1, true), "%s: the key, from either side" % d.id)
	var d: DoorLeaf = _cells()[0]
	var inside := Node3D.new()  # (a man in the cell, no key)
	lab.add_child(inside)
	inside.global_position = d.middle() + (lab.building.global_transform.basis * d.into).normalized() * 0.8
	check(not doors.open(d, inside), "the man in the cell can't let himself out")
	inside.queue_free()


func test_slammed_to_it_locks_again() -> void:
	var d: DoorLeaf = _cells()[1]
	doors.give_key("player", &"cells")
	var p: Player = load("res://scenes/player.tscn").instantiate()
	lab.add_child(p)
	# (in the corridor past its latch side: out of the leaf's sweep)
	var w: Basis = lab.building.global_transform.basis
	p.global_position = d.middle() - (w * d.into).normalized() * 0.6 + (w * d.shut_dir).normalized() * 1.1
	await physics_frames(2)
	check(doors.open(d, p), "with the ring he opens it")
	await wait_until(func() -> bool: return d.deg > 80.0, 60 * 4)
	check(d.deg > 80.0, "it swings open (%.0f)" % d.deg)
	check(d.lock != &"locked", "unlocked while it's open")
	doors.shut(d, p)
	await wait_until(func() -> bool: return d.is_shut(), 60 * 5)
	check(d.is_shut(), "slammed to (%.0f)" % d.deg)
	check_eq(d.lock, &"locked", "its spring lock shot")
	p.queue_free()


func test_it_swings_heavy() -> void:
	var d: DoorLeaf = _cells()[2]
	d.lock = &"latch"
	var frames := 0
	doors.swing(d, 88.0)
	while d.deg < 80.0 and frames < 600:
		await physics_frames(1)
		frames += 1
	check(d.deg >= 80.0, "it gets there (%.0f)" % d.deg)
	# (a wooden leaf at 170 deg/s is there in about 0.6 s; strap iron at 95 in a second or more)
	check(frames > 55, "heavy: %d frames to 80 degrees" % frames)


func test_a_cell_s_door_open_lies_back_along_its_cage() -> void:
	var d: DoorLeaf = _cells()[0]
	doors.put(d, d.open_to)
	await physics_frames(2)
	var x0 := float((lab.spec as Dictionary).cells.x[0])
	var far := d.hinge + d.dir_at(d.deg) * d.width
	check(d.open_to > 160.0, "it opens right back (%.0f)" % d.open_to)
	check(absf(far.x - x0) < 0.15, "its far edge by the cage (%.2f from it): the corridor clear" % absf(far.x - x0))


func test_no_townsman_opens_a_cell_in_passing() -> void:
	var d: DoorLeaf = _cells()[0]
	d.lock = &"latch"  # (even off its lock)
	var man := Node3D.new()
	man.add_to_group(&"people")
	lab.add_child(man)
	man.global_position = d.middle() - (lab.building.global_transform.basis * d.into).normalized() * 0.9
	await physics_frames(30)
	check(d.is_shut(), "a man by it leaves it shut (%.0f)" % d.deg)
	man.queue_free()


func test_a_boot_rings_off_it_and_a_ball_doesn_t_take_the_lock() -> void:
	var d: DoorLeaf = _cells()[0]
	var w: Basis = lab.building.global_transform.basis
	var into: Vector3 = (w * d.into).normalized()
	for i in 8:
		var r := doors.kicked(d, d.latch_point(), into, 1100.0, d.latch_point().y - 0.4)
		check_eq(StringName(r.get("stage", &"")), &"held", "kick %d: held" % i)
	check(d.is_shut() and not d.broken(), "nothing gives")
	check(d.kick == null, "no wood's kick on iron")
	Events.bullet_hit.emit({"collider": d.members[0], "position": d.latch_point()})
	check(not d.lock_broken, "a ball flattens on its lock box")
	check(d.refuses(-1, false), "still locked")
