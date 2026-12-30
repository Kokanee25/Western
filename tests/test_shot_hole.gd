extends TestCase
## A bullet hole you put in the saloon (#1495; #1274's row 10, DESIGN §2 pillar 6; ShotHoles, TownNews `hole`,
## SaloonRoom, TownRegard `holed_wall`): a real ball from you into saloon B's wall at night.
## 1. Noticed only if sensed: the men who saw you fire hold it, no one else; a man who later sees the hole
##    (in front of him, nothing between) holds it found, knowing nothing of who or when; his back to it, not.
## 2. Answered by who he is: the next evening, you in the room by it, a regular points at it (his eyes and his
##    hand to it) and tells it, what he didn't see made up (wrong: never you, never the right night); the
##    keeper who holds you did it keeps it against you, the one who only found it doesn't.
## 3. It sticks: through a save the news, the telling and the keeper's grudge come back, the hole's still in
##    the wall, and it's told again another night.

var _murder_was := ValleyFolk.murder_auto
var holder: Node
var valley: ValleyWorld
var said: Array = []  # [who, text]


func before_each() -> void:
	ValleyFolk.murder_auto = false
	said.clear()
	if not Events.spoke.is_connected(_on_spoke):
		Events.spoke.connect(_on_spoke)
	if holder != null:
		valley.folk.news.records.clear()
		valley.folk.news.versions = {}
		valley.folk.regard.deeds = {}
		valley.folk.holes.told = {}
		valley.folk.holes.charged = {}
		valley.folk.holes.log.clear()
		return
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)


func after_each() -> void:
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)


func after_all() -> void:
	ValleyFolk.murder_auto = _murder_was


func _on_spoke(who: Node, text: String) -> void:
	said.append([who, text])


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _clock() -> DayCycle:
	return valley.get_node(^"DayCycle") as DayCycle


func _room() -> SaloonRoom:
	return valley.folk.room


## `h` o'clock (today, or `days` on), the room's men in.
func _evening(h: float, days := 0) -> void:
	_clock().day += days
	_clock().set_time(h)
	await physics_frames(1)
	valley.folk._look = 0.0
	await physics_frames(90)
	await wait_until(func() -> bool: return _room().ins.size() >= 3, 60 * 40)


## You in the room's middle, a ball fired from your eye into the first wall of the room (2.4 m up, over the
## heads) round from `toward`: the member hit and where, or {} if none.
func _shoot(toward := 0, off := Vector3(-0.85, 0.2, 0.0)) -> Dictionary:
	var room := _room()
	var p := _player()
	# (`off`: as far from the east girder's posts as the room's middle was before #1644 narrowed saloon B.)
	p.global_position = room.centre() + off
	p.velocity = Vector3.ZERO
	await physics_frames(10)
	var eye := p.global_position + Vector3.UP * 1.55
	var space := p.get_world_3d().direct_space_state
	for i in 8:
		var a := TAU * float((toward + i) % 8) / 8.0
		var dir := Vector3(cos(a), 0.0, sin(a))
		var aim := Vector3(eye.x, p.global_position.y + 2.4, eye.z) + dir * 14.0
		var q := PhysicsRayQueryParameters3D.create(eye, aim)
		q.exclude = [p.get_rid()]
		var hit := space.intersect_ray(q)
		if hit.is_empty() or not hit.collider is StructureMember or (hit.collider as StructureMember).kind == &"glass" \
				or not room.inside(hit.position, 0.6) or "/Furnishings/" in str((hit.collider as Node).get_path()):
			continue  # (a wall's, not a fixture's: #1917's back bar stood in the first line, its frame shot through to the wall)
		p.rotation.y = atan2(-dir.x, -dir.z)
		await physics_frames(20)  # (turned to it: the men see you as you are)
		var seers := _seers()
		var bal := get_tree().get_first_node_in_group(&"ballistics") as Ballistics
		var b := bal.fire(eye, (hit.position - eye).normalized(), 260.0, 0.0146, 0.0114, [p.get_rid()])
		b.shooter = p
		await physics_frames(12)
		return {"member": hit.collider, "at": hit.position, "seers": seers}
	return {}


## The townsmen in the world who see you now, and are within TownNews' sight of a rough deed.
func _seers() -> Array:
	var out := []
	for b: CivilianBrain in valley.folk.news.brains:
		if is_instance_valid(b) and b.senses != null and b.senses.sees(_player()) \
				and b.body.global_position.distance_to(_player().global_position) <= TownNews.ROUGH_SEEN_M:
			out.append(b.body.person_id)
	return out


func _hole() -> Dictionary:
	var hs := valley.folk.news.holes()
	return hs[-1] if not hs.is_empty() else {}


## Put `id` `m` off the hole, facing it (or away from it), and look again with the room.
func _stand(id: StringName, r: Dictionary, m: float, facing := true) -> void:
	var man := valley.folk.folk_man(id)
	var n: Vector3 = (r.n as Vector3)
	n.y = 0.0
	var at: Vector3 = r.at
	man.global_position = Vector3(at.x, man.global_position.y, at.z) + n.normalized() * m
	var to := at - man.global_position
	if not facing:
		to = -to
	man.rotation.y = atan2(-to.x, -to.z)


## How far before the hole `id` can be stood with nobody else in his line to it: 2.5 m, or nearer. The test
## is of what a man facing the hole sees, not of who stands between (#2217's red: that evening the miner stood
## 0.7 m before Earl, in his line, so he saw the miner's back and found nothing; on main the line was clear).
func _clear_m(id: StringName, r: Dictionary) -> float:
	var n: Vector3 = r.n
	n.y = 0.0
	n = n.normalized()
	var at: Vector3 = r.at
	var others: Array[Vector3] = [_player().global_position]
	for b: CivilianBrain in valley.folk.news.brains:
		if is_instance_valid(b) and b.body != null and is_instance_valid(b.body) and b.body.person_id != id:
			others.append(b.body.global_position)
	for m: float in [2.5, 2.0, 1.5, 1.1]:
		var clear := true
		for o: Vector3 in others:
			var d := o - at
			var along := d.x * n.x + d.z * n.z  # (out from the wall)
			var off := absf(d.x * n.z - d.z * n.x)  # (along it)
			if along > -0.3 and along < m + 0.4 and off < 0.6:
				clear = false
		if clear:
			return m
	return 0.8


## You 2.5 m before the hole, the room looked round, then `id` put 2 m before it facing it (in the frame the
## room looks again: his seat turns him back).
func _by_hole(id: StringName, r: Dictionary) -> void:
	var p := _player()
	var n: Vector3 = r.n
	n.y = 0.0
	p.global_position = Vector3((r.at as Vector3).x, valley.folk.folk_man(id).global_position.y, (r.at as Vector3).z) + n.normalized() * 2.5
	p.velocity = Vector3.ZERO
	await physics_frames(3)
	_room().since_trouble = 999.0
	_room()._look_round()
	_stand(id, r, 2.0, true)


func test_noticed_only_by_men_who_saw_you_fire_or_see_the_hole() -> void:
	await _evening(21.0)
	var shot := await _shoot()
	check(not shot.is_empty(), "a wall of the room to shoot")
	if shot.is_empty():
		return
	var r := _hole()
	check(not r.is_empty(), "the hole is news (%s)" % [valley.folk.news.records])
	if r.is_empty():
		return
	check_eq(r.who, TownNews.HARLAN, "yours")
	check(int(r.holes) == 1 and (r.at as Vector3).distance_to(shot.at) < 0.3, "one hole, where it struck")
	var m := shot.member as StructureMember
	check(not m.holes.is_empty() or m.voxels != null, "and the wall has the hole in it")
	var seers: Array = shot.seers
	var news := valley.folk.news
	for pid: StringName in news.versions:
		var v := news.version_of(pid, int(r.id))
		if v.is_empty():
			continue
		check_eq(v.how, &"saw", "%s holds it only by seeing it fired" % pid)
		check(seers.has(pid) or _seers().has(pid), "%s saw you (seers %s)" % [pid, seers])
	# Seen later: a man in the room who doesn't hold it, put before the hole and with his back to it.
	var room := _room()
	var finder := &""
	for id: StringName in room.ins:
		if news.version_of(id, int(r.id)).is_empty() and id != &"barkeep":
			finder = id
			break
	check(finder != &"", "a man in the room who didn't see it (%s, seers %s)" % [room.ins, seers])
	if finder == &"":
		return
	# (Asked in the frame he's turned: at his chore, his seat turns him back to his table.)
	var before := _clear_m(finder, r)
	_stand(finder, r, before, false)
	check(not valley.folk.holes.sees_hole(finder, r), "his back to it, he doesn't see it")
	valley.folk.holes.room_step(room, _player())
	check(news.version_of(finder, int(r.id)).is_empty(), "nor holds it")
	_stand(finder, r, before, true)
	check(valley.folk.holes.sees_hole(finder, r), "facing it, he does (%.1f m before it)" % before)
	valley.folk.holes.room_step(room, _player())
	var v := news.version_of(finder, int(r.id))
	check_eq(v.get("how", &""), &"found", "found: he holds it now (%s)" % v)
	check(v.get("who", &"x") == &"" and int(v.get("day", 0)) == TownNews.NO_DAY, "knowing nothing of who or when")


func test_told_wrong_the_next_evening_the_keeper_sore_and_kept_through_a_save() -> void:
	await _evening(21.0)
	# (The side street's wall, your back to the bar, from as far off No Law's table as the room's middle was:
	# where _shoot(2) went through the front's glass before #1644 narrowed saloon B.)
	var shot := await _shoot(4, Vector3(1.1, 0.2, 0.0))
	var r := _hole()
	check(not r.is_empty(), "the hole is news")
	if r.is_empty():
		return
	var rid := int(r.id)
	var news := valley.folk.news
	var holes := valley.folk.holes
	var room := _room()
	# The keeper holds it found only (since #1644 he may see it fired from behind his bar, the room narrower).
	news.versions.erase(&"barkeep")
	# The same night: nobody points it out to you.
	room.since_trouble = 999.0
	room._look_round()
	holes.room_step(room, _player())
	check(holes.log.is_empty(), "not told the night it was done")
	# The keeper: holding it found only, he doesn't hold it against you; told it was you, he does.
	news.versions.erase(&"barkeep")
	news.found_hole(&"barkeep", rid)
	holes.room_step(room, _player())
	check(not (valley.folk.regard.deeds.get(&"barkeep", {}) as Dictionary).has("holed_wall"), "found, not known whose: no grudge")
	var bv := news.version_of(&"barkeep", rid)
	bv.how = &"told"
	bv.who = TownNews.HARLAN
	holes.room_step(room, _player())
	check((valley.folk.regard.deeds.get(&"barkeep", {}) as Dictionary).has("holed_wall"), "told it was you: he keeps it")
	check(TownRegard.warmth(valley.folk.regard.opinions(&"barkeep")) < 0.0, "and thinks less of you")
	var n := float((valley.folk.regard.deeds.get(&"barkeep", {}) as Dictionary).get("_n_holed_wall", 0.0))
	holes.room_step(room, _player())
	check_eq(float((valley.folk.regard.deeds.get(&"barkeep", {}) as Dictionary).get("_n_holed_wall", 0.0)), n, "once a hole")
	# The next evening: a regular finds it, you by it, and he points at it and tells it. (Out of the room till then:
	# in it, a man near you tells it across the room, #1679, before this test has its teller.)
	_player().global_position = room.centre() + Vector3(0.0, 0.2, 60.0)
	await _evening(20.0, 1)
	var teller := &""
	for id: StringName in room.ins:
		if id != &"barkeep" and room.can_do(id) and news.version_of(id, rid).is_empty():
			teller = id
			break
	check(teller != &"", "a free regular in the room (%s)" % [room.ins])
	if teller == &"":
		return
	news.versions.erase(&"barkeep")  # (the keeper's own for later: he'd be picked last anyway)
	for id: StringName in news.versions.keys():
		if id != teller:
			news.versions.erase(id)
	var p := _player()
	await _by_hole(teller, r)
	check(room.you_in, "you're in the room")
	var from := said.size()
	holes.room_step(room, p)
	check_eq(holes.log.size(), 1, "told once (%s)" % [holes.log])
	if holes.log.is_empty():
		return
	var told: Dictionary = holes.log[0]
	check_eq(told.how, "found", "by a man who found it, not one who saw it (%s)" % [told])
	var by := StringName(told.by)
	var brain := valley.folk.folk_man(by).get_node(^"Brain") as CivilianBrain
	check(brain.bit.get("what", &"") == &"point" and (brain.bit.get("point", Vector3.INF) as Vector3).is_equal_approx(r.at),
			"he points at it (%s)" % [brain.bit])
	check(told.who != "harlan" and told.who != "" and String(told.wrong).contains("who"), "who did it, made up: never you (%s)" % [told])
	check(int(told.night) < int(r.day), "and the wrong night (%d, it was %d)" % [told.night, r.day])
	await physics_frames(60)
	check(said.slice(from).any(func(x: Array) -> bool: return x[1] == told.text), "said out loud: \"%s\"" % told.text)
	holes.room_step(room, p)
	check_eq(holes.log.size(), 1, "once a night")
	# Through a save: the news, the telling and the grudge back; the hole still in the wall.
	news.found_hole(&"barkeep", rid)
	news.version_of(&"barkeep", rid).who = TownNews.HARLAN
	holes.room_step(room, p)
	var saved := bytes_to_var(var_to_bytes(valley.folk.save_dict())) as Dictionary
	var m := shot.member as StructureMember
	var st: Structure = null
	for s: Node in get_tree().get_nodes_in_group(&"structures"):
		if (s as Structure).get_member(m.member_id) == m:
			st = s
	check(st != null, "the wall's building")
	if st != null and m.voxels == null:
		check(((st.to_dict().get("holes", {}) as Dictionary)).has(String(m.member_id)), "the building's save holds the hole")
	news.records.clear()
	news.versions = {}
	valley.folk.regard.deeds = {}
	holes.told = {}
	holes.charged = {}
	valley.folk.load_dict(saved)
	check(not news.holes().is_empty(), "loaded: the hole's news")
	check_eq(news.version_of(by, rid).get("who", &""), StringName(told.who), "loaded: his tale as he told it")
	check_eq(int(holes.told.get(rid, -1)), _clock().day, "loaded: told tonight")
	check((valley.folk.regard.deeds.get(&"barkeep", {}) as Dictionary).has("holed_wall"), "loaded: the keeper's grudge")
	check(not m.holes.is_empty() or m.voxels != null, "the hole's in the wall")
	# Another night, told again, the same tale.
	p.global_position = room.centre() + Vector3(0.0, 0.2, 60.0)
	await _evening(20.0, 1)
	await _by_hole(teller, r)
	for i in 5:
		if holes.log.size() > 1:
			break
		holes.room_step(room, p)
		await physics_frames(30)
	check(holes.log.size() >= 2, "told again the next night (%s)" % [holes.log])
	if holes.log.size() >= 2 and holes.log[-1].by == told.by:
		check_eq(holes.log[-1].who, told.who, "the same man tells the same tale")
	_clock().day -= 2
