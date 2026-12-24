extends TestCase
## Put on the floor in saloon B (#2231; the rule itself is test_brawl_floor.gd's): with the barkeep there you're put
## out on the walk, half an hour on; the money's in the man's own pocket; the men who saw it hold it as news and can
## say it to your face the next day, and it's all so after a night and a load into a fresh valley.

var player: Player
var holder: Node
var valley: ValleyWorld


func before_each() -> void:
	Try.set_on(&"brawl", true, false)


func after_each() -> void:
	Try.all_off()
	ValleyFolk.murder_auto = true
	StoryState.clear()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
	holder = null
	player = null
	await physics_frames(3)


func _valley() -> void:
	ValleyFolk.murder_auto = false
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	player = get_tree().get_first_node_in_group(&"player") as Player
	TryBrawl.fit(player)


func test_in_the_saloon_you_are_put_out_on_the_walk_and_the_room_says_so_next_day_after_a_load() -> void:
	StoryState.clear()
	await _valley()
	var clock := valley.get_node(^"DayCycle") as DayCycle
	clock.day = 3
	clock.set_time(20.5)
	await physics_frames(1)
	valley.folk._look = 0.0
	await physics_frames(60 * 4)
	var vf := valley.folk
	var keep := vf.folk_man(BarService.BARKEEP)
	check(keep != null, "the barkeep's at his bar")
	var foe_man: HumanBody = null
	for pid: StringName in vf.room.ins:
		var m := vf.folk_man(pid)
		if m != null and m != keep and TryBrawlFoe.may_fight(m):
			foe_man = m
			break
	check(foe_man != null, "a man in the room to fight: %s" % [vf.room.ins])
	if keep == null or foe_man == null:
		return
	var foe_id := foe_man.person_id
	player.global_position = player.clear_spot_near(foe_man.global_position)
	await physics_frames(30)
	check(vf.room.inside(player.global_position), "you're in the room")
	player.purse.cents = 500
	var his := vf.happen.money.has(foe_id)
	var hour := vf.hour()
	player.brawl._put_down(player.brawl.engage(foe_man))
	var took := 500 - player.purse.cents
	check(took > 0, "he has some of your purse (%d)" % took)
	check_eq(vf.happen.money.has(foe_id), his + took, "and it's in his pocket, to the cent")
	var rid := int((vf.news.records[-1] as Dictionary).id)
	var r := vf.news.record(rid)
	check(r.get("happen", &"") == &"laid_out_robbed" and r.who == foe_id and r.whom == TownNews.HARLAN, "the town's record of it: %s" % [r])
	var saw: Array = vf.news.versions.keys().filter(func(p: StringName) -> bool: return not vf.news.version_of(p, rid).is_empty())
	check(not saw.is_empty(), "held by those who saw it")
	check(vf.news.version_of(foe_id, rid).who == &"" and vf.news.to_say(foe_id) != rid, "the man himself names nobody, nor tells you")
	await physics_frames(60 * 6)
	check(player.wounds.physiology.is_conscious(), "you come round")
	check(not vf.room.inside(player.global_position), "out of the house (%s)" % player.global_position.snappedf(0.1))
	check(player.global_position.distance_to(vf.places.points[&"saloon"]) < 3.5, "on the walk by its door")
	check(vf.hour() - hour >= 0.5 and vf.hour() - hour < 1.0, "half an hour on (%.2f h)" % (vf.hour() - hour))
	# The night slept, kept, and loaded into a fresh valley.
	clock.day = 4
	clock.set_time(9.0)
	vf.news.overnight()
	his = vf.happen.money.has(foe_id)  # (he's bought a drink or two since)
	var kept := SaveGame.capture(get_tree())
	holder.queue_free()
	await physics_frames(3)
	StoryState.clear()
	await _valley()
	vf = valley.folk
	check(player.purse.cents != 500 - took or vf.news.records.is_empty(), "a fresh valley knows nothing of it")
	var report := SaveGame.apply(get_tree(), kept)
	check((report.missed as Array).is_empty(), "everything kept finds its place (%s)" % [report.missed])
	check_eq(player.purse.cents, 500 - took, "your purse is as light the next day, after a load")
	check_eq(vf.happen.money.has(foe_id), his, "and the money's still his")
	var tells := saw.filter(func(p: StringName) -> bool:
			var t := vf.news.line_of(p, rid, TownNews.HARLAN)
			return "put you down" in t or "went through your pockets" in t)
	check_eq(tells.size(), saw.size(), "every man who saw it has it to say to your face the next day")
	for p: StringName in saw:
		var t := vf.news.line_of(p, rid, &"doctor")
		check("the new man" in t and "purse" in t, "and to another: %s" % t)
	# In at the door that evening: one who knows says so.
	clock = valley.get_node(^"DayCycle") as DayCycle
	clock.set_time(20.5)
	await physics_frames(1)
	vf._look = 0.0
	player.global_position = player.clear_spot_near(vf.places.points[&"saloon"])
	await physics_frames(60 * 4)
	check(vf.daybook.days_beaten(foe_id)[1] == 1 and vf.daybook.days_beaten(BarService.BARKEEP) == [1, -1], "a day since, by each man's own news")
	player.global_position = player.clear_spot_near(vf.folk_man(BarService.BARKEEP).global_position + Vector3(0, 0, 3))
	var hailed: Array = []
	for i in 60 * 22:
		await physics_frames(1)
		hailed = vf.heard.filter(func(e: Array) -> bool: return String(e[1]).begins_with("room.beaten"))
		if not hailed.is_empty():
			break
	check(hailed.size() == 1, "and the room says so as you come in: %s" % [hailed if not hailed.is_empty() else vf.heard.slice(-4)])
