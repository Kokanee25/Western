extends TestCase
## A payday Saturday night in the valley's saloon B (#2206): the town fills.
## - At nine on a payday the nine payday men are in the room, each sat at his own chair at one of the room's
##   tables, with their wages paid; no two men share a seat or stand in one another.
## - The day's plan has a paid man asked for what he owes, at an hour the book has the two in reach.
## - On an ordinary evening none of the nine is in the world.
## (The money's rules and the debt quarrel are test_town_money.gd's, on the social lab's town.)

const MEN := [&"shift_boss", &"hardware", &"wagonwright", &"swede", &"night_miner", &"section_hand", &"gallegos_son", &"joiner", &"bank_clerk"]

var holder: Node
var valley: ValleyWorld


func after_each() -> void:
	ValleyFolk.murder_auto = true
	StoryState.clear()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _valley(day: int, hour: float) -> void:
	ValleyFolk.murder_auto = false
	StoryState.clear()
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	var c := valley.get_node(^"DayCycle") as DayCycle
	c.day = day
	c.set_time(hour)
	await physics_frames(1)
	valley.folk._look = 0.0
	await physics_frames(60 * 4)


func test_the_town_fills_on_a_payday_night() -> void:
	await _valley(8, 21.0)  # (the second Saturday)
	var folk: ValleyFolk = valley.folk
	check(Calendar.is_payday(folk.town_day()), "day %d is a payday" % folk.town_day())
	var taken := {}
	var sat := 0
	for pid: StringName in MEN:
		var man := folk.folk_man(pid)
		check(folk.state.get(pid) in [&"in", &"called"] and man != null, "%s is in town (in, or called out of his day by a quarrel: %s, %s)" % [pid, folk.state.get(pid), folk.block_now(folk._person(pid), folk.hour())])
		if man == null:
			continue
		var sp: Dictionary = folk.spot(folk.block_now(folk._person(pid), folk.hour()).get("at", ""))
		var want: Vector3 = folk.spot_point(sp)[0]
		var off := Vector2(man.global_position.x - want.x, man.global_position.z - want.z).length()
		if folk.state.get(pid) == &"called":
			continue  # (up from his chair on some business: a thief at a table gets up for a purse now, #2248)
		# (A theft or a quarrel just over, and he's on his way back to his chair, #2248: the young miner and the clerk's
		# purse. He's given the walk; one nothing called away gets none.)
		var called_away: bool = folk.happen.log.any(func(x: Array) -> bool: return String(x[0]) in ["took", "theft", "dispute", "dispute_end", "errand_end"] and x.has(String(pid)))
		for i in (60 * 20 if called_away else 0):
			if off < 0.6:
				break
			await physics_frames(1)
			off = Vector2(man.global_position.x - want.x, man.global_position.z - want.z).length()
		check(off < 0.6, "%s is at his place (%.2f m off: %s, %s; %s)" % [pid, off, man.pose, sp.get("chair", "stood"), folk.happen.log.slice(-8)])
		if sp.has("chair"):
			var chair := folk.props.get("chair_" + String(sp.chair)) as KitProp
			check(chair != null and not taken.has(chair), "%s has a chair of his own (%s)" % [pid, sp.chair])
			taken[chair] = pid
			if String(man.pose).begins_with("sit"):
				sat += 1
	check(sat >= 7, "and they're sat down (%d of 9)" % sat)
	# Nobody stands in anybody (the room's other men included).
	var all: Array = folk.people.values().filter(func(m: HumanBody) -> bool: return is_instance_valid(m) and m.is_inside_tree())
	# (Stands: the saloon woman going by with a tray brushed the storekeeper, 0.25 m, at the one instant this looked,
	# #2255's red. A pair that close is looked at again for four seconds, and must have parted.)
	for i in all.size():
		for j in range(i + 1, all.size()):
			var gap := func() -> float:
				if not is_instance_valid(all[i]) or not is_instance_valid(all[j]) or absf(all[i].global_position.y - all[j].global_position.y) >= 1.0:
					return 9.0
				return Vector2(all[i].global_position.x - all[j].global_position.x, all[i].global_position.z - all[j].global_position.z).length()
			var first: float = gap.call()
			var dd := first
			for t in 240:
				if dd > 0.35:
					break
				await physics_frames(1)
				dd = gap.call()
			check(dd > 0.35, "no two of the town stand in one another (%s and %s, %.2f m, and %.2f m four seconds on)" % [all[i].name, all[j].name, first, dd])
	var hp: TownHappenings = folk.happen
	check(hp.money.paid_today(&"night_miner") and hp.money.has(&"night_miner") >= 1500 - 200, "the wages are paid (the young miner has %d c)" % hp.money.has(&"night_miner"))
	# The plan: a paid man's asked for what he owes on most paydays, when the book has the two together.
	var asked := 0
	for day: int in [1, 8, 15, 22, 29, 36]:
		hp.due.clear()
		for x: Dictionary in hp.plan(day):
			if x.has("with"):
				asked += 1
				var to := StringName(String(x.with[0]))
				var ow := StringName(String(x.with[1]))
				check(hp.money.debt(ow, to) > 0 and hp.money.wage(ow) > 0, "%s is paid today and owes %s" % [ow, to])
				check(hp.book_together(ow, to, floorf(float(x.h) * 4.0) / 4.0), "and the book has them together at %.2f" % float(x.h))
	check(asked >= 4, "most paydays somebody's asked for what he owes (%d of 6)" % asked)
	hp.due.clear()


func test_an_ordinary_evening_has_none_of_them() -> void:
	await _valley(3, 21.0)
	var folk: ValleyFolk = valley.folk
	for pid: StringName in MEN:
		check(folk.state.get(pid) != &"in", "%s isn't in town of a Monday (%s)" % [pid, folk.state.get(pid)])
	check(not folk.happen.money.paid_today(&"night_miner"), "and nobody's been paid")


## The piano player comes in at seven and sits at his piano (#2206: no place has a clear sweep to his stool,
## in under the gallery stair; the straight walk he was given instead ran up the open stair, and every night
## he sat down on the gallery, four metres over the stool, the piano playing with nobody at it).
func test_the_piano_player_walks_in_across_the_floor_to_his_stool() -> void:
	await _valley(3, 18.9)
	var folk: ValleyFolk = valley.folk
	var c := valley.get_node(^"DayCycle") as DayCycle
	c.set_time(19.02)
	folk._look = 0.0
	var stool := folk.props.get("chair_piano") as Node3D
	check(stool != null, "the bar room's piano has its stool")
	if stool == null:
		return
	var top := -INF
	var seen := false
	for i in 60 * 45:
		await physics_frames(1)
		var m := folk.folk_man(&"pianist")
		if m == null:
			continue
		seen = true
		top = maxf(top, m.global_position.y)
		if folk.state.get(&"pianist") == &"in":
			break
	var man := folk.folk_man(&"pianist")
	check(seen and man != null, "he comes in at seven")
	if man == null:
		return
	check(top < stool.global_position.y + 0.6, "never off the bar room's floor on his way (highest %.2f, the floor %.2f)" % [top, stool.global_position.y])
	check_eq(folk.state.get(&"pianist"), &"in", "he gets there")
	# (#2313, art's: he's counted in a metre from his stool, FolkDayBook, and walks the rest. Which frame that
	# falls on moved with saloon B's steps: he was 0.92 m off when it did. A few seconds to walk it.)
	for i in 60 * 4:
		if man.global_position.distance_to(Seating.spot(stool as KitProp)) < 0.6:
			break
		await physics_frames(1)
	check(man.global_position.distance_to(Seating.spot(stool as KitProp)) < 0.6, "at his stool, not over it (%s, the stool %s)" % [man.global_position, Seating.spot(stool as KitProp)])

