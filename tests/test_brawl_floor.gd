extends TestCase
## Fists put you on the floor (#2231, Sean 2026-12-24; brawl.json `floor`): his blows on your head add up.
## - one man who makes his point and leaves it doesn't put you down; a blow on your guard counts for nothing;
## - two men on you with your hands down do: told as it nears, then down, the fight over for both;
## - he's had a share of your purse by his duty (none from an empty one), and you come round where you fell, half
##   an hour on, your head clear, the card saying who and how much;
## - carrying a wound no doctor's seen, you're taken to the doctor all the same;
## (Out on the walk, the man's pocket, the town's news the next day after a load: test_brawl_floor_valley.gd.)

const HOT := {"nerve": 0.9, "nosy": 0.5, "duty": 0.0, "temper": 1.0}

var world: Node3D
var player: Player


func before_each() -> void:
	Try.set_on(&"brawl", true, false)


func after_each() -> void:
	for a: StringName in [&"fire", &"aim", &"crouch"]:
		Input.action_release(a)
	Try.all_off()
	if world != null and is_instance_valid(world):
		world.queue_free()
	world = null
	player = null
	await physics_frames(3)


func _arena() -> void:
	world = Node3D.new()
	get_tree().root.add_child(world)
	var b := StaticBody3D.new()
	b.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	shape.shape = box
	b.add_child(shape)
	b.position = Vector3(0, -0.5, 0)
	world.add_child(b)
	player = load("res://scenes/player.tscn").instantiate()
	world.add_child(player)
	await physics_frames(10)


func _man(id: String, at: Vector3, dials := HOT) -> HumanBody:
	var man := HumanBody.new()
	man.person_id = StringName(id)
	man.name = id.capitalize()
	man.rng_seed = 900 + id.hash() % 97
	var brain := CivilianBrain.new()
	brain.name = "Brain"
	brain.post = at
	brain.faces = Vector3(0, 1.5, 0)
	brain.dials = dials
	man.add_child(brain)
	man.position = at
	man.rotation.y = PI
	world.add_child(man)
	return man


func _logged(kind: String) -> Array:
	return player.brawl.log.filter(func(e: Array) -> bool: return String(e[0]) == kind)


## Two hot men in it with you, your hands down, till you're down (or 20 s).
func _beaten(card: Dictionary) -> bool:
	for at: Vector3 in [Vector3(-0.45, 0, -0.85), Vector3(0.45, 0, -0.85)]:
		_man("bruiser_%d" % int(at.x * 100.0), at)
	await physics_frames(20)
	for m: Node in get_tree().get_nodes_in_group(&"people"):
		player.brawl.engage(m as HumanBody).will = 0.95
	player.wounds.shown.connect(func(t: String) -> void: card.text += t + "\n")
	for i in 60 * 20:
		await physics_frames(1)
		if not _logged("put_down").is_empty():
			return true
	return false


func test_one_man_making_his_point_leaves_you_standing_and_your_guard_takes_the_rest() -> void:
	await _arena()
	var man := _man("alone", Vector3(0, 0, -0.9))
	await physics_frames(20)
	player.brawl.engage(man).will = 0.95
	for i in 60 * 25:
		await physics_frames(1)
		if player.brawl.foes.is_empty():
			break
	check_eq(_logged("hit_you").size(), int(TryBrawl.cfg("foe").point_blows), "he lands his three and leaves it")
	check(_logged("put_down").is_empty() and player.wounds.physiology.is_conscious(), "you're on your feet")
	check(player.brawl.head_j > 0.0, "but your head's had them (%.0f J)" % player.brawl.head_j)
	player.brawl.head_j = 0.0
	player.brawl.guard = 1.0
	var foe := player.brawl.engage(man)
	player.brawl.hit_by(foe, true)
	check_eq(player.brawl.head_j, 0.0, "a blow on your guard adds nothing")


func test_two_men_put_you_down_and_you_come_round_with_your_purse_lighter() -> void:
	await _arena()
	player.purse.cents = 400
	var at := player.global_position
	var card := {"text": ""}
	var down: bool = await _beaten(card)
	check(down, "two men with your hands down put you on the floor: %s" % [player.brawl.log.slice(-6)])
	if not down:
		return
	check(_logged("hit_you").size() >= 4, "by blows that add up, never one (%d)" % _logged("hit_you").size())
	check(TryBrawl.HEAD_GOING in card.text, "and you were told it was near: %s" % card.text)
	check( player.brawl.foes.is_empty(), "the fight's over for both")
	check(not player.wounds.physiology.is_conscious(), "you're out")
	for m: Node in get_tree().get_nodes_in_group(&"people"):
		check(not (m.get_node(^"Brain") as CivilianBrain).held, "%s is his own again" % m.name)
	check_eq(player.purse.cents, 400 - 240, "the least dutiful man takes three fifths: %s" % [player.purse.log])
	await physics_frames(60 * 6)
	check(player.wounds.physiology.is_conscious() and player.wounds.floor_wake.is_empty(), "you come round")
	check("You come round where you fell, half an hour on" in card.text and "put you down" in card.text \
			and "Your purse is $2.40 lighter." in card.text, "the card says where, who and what it cost: %s" % card.text)
	check(not "bandaged" in card.text and not "doctor" in card.text, "and no doctor in it")
	check(player.global_position.distance_to(at) < 4.0, "where you fell")


func test_an_empty_purse_loses_nothing_and_a_wounded_man_goes_to_the_doctor() -> void:
	await _arena()
	player.purse.cents = 0
	var man := _man("robber", Vector3(0, 0, -0.9))
	await physics_frames(20)
	player.wounds.wounds.append({"segment": &"shin_l", "hits": []})  # (a ball in you, not doctored)
	player.brawl._put_down(player.brawl.engage(man))
	check_eq(player.purse.cents, 0, "nothing to take")
	var card := {"text": ""}
	player.wounds.shown.connect(func(t: String) -> void: card.text += t + "\n")
	await physics_frames(60 * 6)
	check("bandaged" in card.text and "put you down" in card.text, "seen to, and told who did it: %s" % card.text)
	check(not "lighter" in card.text, "and nothing about a purse")
