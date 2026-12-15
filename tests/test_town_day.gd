extends TestCase
## A day in town on the real test street: the storekeeper and the barkeep at their posts, the gang
## riding in, drinking, leaning on the storekeeper, and leaving; nobody an enemy until something
## happens. Faced down, a man backs off (and a proud one calls you out later); called out, it's a
## duel in the street, stood up, no cover; you can call a man out yourself.

var street: Node3D
var town: TownLife
var player: Player
var lines: Array[String] = []
var shots := {}


func before_each() -> void:
	street = load("res://scenes/test_street.tscn").instantiate()
	town = street.get_node(^"TownLife")
	town.gang_arrives = 99999.0
	town.drink_seconds = 2.0
	town.harass_seconds = 24.0
	town.after_seconds = 2.0
	add_child(street)
	await physics_frames(5)
	# Just the town's people: not the man on the range.
	var range_man := (street.get_node(^"OutlawSpawn") as OutlawSpawner).outlaw
	if range_man:
		range_man.queue_free()
	player = street.get_node(^"Player")
	# Out of the way at the east end, looking east.
	_put_player(Vector3(26.0, 0.0, -8.4), -90.0)
	lines.clear()
	shots.clear()
	Events.spoke.connect(_on_spoke)
	Events.shot_fired.connect(_on_shot)
	await physics_frames(3)


func after_each() -> void:
	Events.spoke.disconnect(_on_spoke)
	Events.shot_fired.disconnect(_on_shot)
	street.queue_free()
	await physics_frames(2)


func _on_spoke(who: Node, text: String) -> void:
	lines.append("%s: %s" % [(who as HumanBody).person_id if who is HumanBody else &"?", text])


func _on_shot(_o: Vector3, _d: Vector3, who: Node) -> void:
	shots[who] = int(shots.get(who, 0)) + 1


func _put_player(at: Vector3, yaw: float) -> void:
	player.global_position = at
	player.rotation = Vector3(0, deg_to_rad(yaw), 0)
	player.velocity = Vector3.ZERO


func _man(id: StringName) -> HumanBody:
	for g in town.gang:
		if is_instance_valid(g) and g.person_id == id:
			return g
	return null


func _brain(id: StringName) -> OutlawBrain:
	return _man(id).get_node(^"Brain") as OutlawBrain


func _keeper() -> CivilianBrain:
	return town.storekeeper.get_node(^"Brain") as CivilianBrain


func _quicken() -> void:
	for g in town.gang:
		(g.get_node(^"Brain") as OutlawBrain).walk_speed = 3.0


func _look_at(point: Vector3) -> void:
	var to := point - player.camera.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	player.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())


func _draw() -> void:
	var gun := player.revolver()
	gun.needs_captured_mouse = false
	gun.take_out()
	await wait_until(func() -> bool: return gun.is_ready_in_hand(), 60)


func _said(who: StringName, kind: StringName) -> bool:
	for l in OutlawBrain.LINES.get(kind, []) + CivilianBrain.LINES.get(kind, []):
		if lines.has("%s: %s" % [who, l]):
			return true
	return false


func test_the_townsfolk_mind_their_posts() -> void:
	check(town.storekeeper != null and town.barkeep != null, "a storekeeper and a barkeep")
	check(town.storekeeper.held_gun == null, "the storekeeper has no gun")
	await physics_frames(60 * 2)
	check(town.storekeeper.global_position.distance_to(town.places.at(&"store_keeper")) < 0.4, "behind his counter")
	check(town.barkeep.global_position.distance_to(town.places.at(&"behind_bar")) < 0.4, "the barkeep behind the bar")
	check_eq(_keeper().mood, CivilianBrain.Mood.CALM, "calm")


func test_folk_on_the_porches_and_in_the_street_take_their_ease_and_get_down_at_a_shot() -> void:
	# StreetDressing's stand-in townsfolk: at their posts, the bench pair sitting, and like any
	# civilian they get their heads down when shooting starts near them.
	await physics_frames(60)
	var dressing := street.get_node(^"StreetDressing")
	for f: Array in StreetDressing.FOLK:
		var man := dressing.get_node(NodePath(f[0])) as HumanBody
		check(man != null and man.held_gun == null, "%s is there, unarmed" % f[0])
		check(man.global_position.distance_to(StreetDressing.post_of(f)) < 0.4, "%s at his post" % f[0])
		check_eq(man.pose, (man.get_node(^"Brain") as CivilianBrain).rest_pose, "%s takes his ease" % f[0])
	var bench := dressing.get_node(^"BenchManA") as HumanBody
	# A shot fired in the street in front of the saloon.
	Events.noise.emit(bench.global_position + Vector3(0.5, 1.0, -5.5), 350.0, &"gunshot", player)
	var bb := bench.get_node(^"Brain") as CivilianBrain
	var down := await wait_until(func() -> bool: return bb.mood == CivilianBrain.Mood.COWERING, 60 * 4)
	check(down, "a shot close by: he gets down (%s)" % bb.describe())


## The riders are built while the street loads and wait out of the world (#488: building them took
## one frame of 2.4 s when they rode in); riding in only puts them in, with their minds.
func test_the_riders_are_built_before_they_ride_in() -> void:
	var waiting: Array = town._waiting.values()
	check_eq(waiting.size(), 3, "three riders built at load")
	var ids := PackedStringArray()
	for man: HumanBody in waiting:
		check(not man.is_inside_tree(), "%s not in the world yet" % man.person_id)
		check(man.skeleton != null, "%s's body already made" % man.person_id)
		check(man.get_node_or_null(^"Brain") == null, "%s's mind not with him yet" % man.person_id)
		ids.append(String(man.person_id))
	for p in get_tree().get_nodes_in_group(&"people"):
		check(not String((p as HumanBody).person_id) in ids, "%s isn't among the people yet" % (p as HumanBody).person_id)
	town.bring_gang([&"kid"])
	check(waiting.has(town.gang[0]), "the Kid who rides in is the one built")
	var kid := town.gang[0]
	check(kid.is_inside_tree() and kid.get_child(0) is OutlawBrain, "in, his mind first among his nodes")
	check_eq(town._waiting.size(), 2, "the other two still waiting")
	await physics_frames(30)
	check(kid.global_position.distance_to(town.places.at(&"west_edge")) < 6.0, "the Kid on the street by the west edge (%s)" % str(kid.global_position))
	check(kid.get_node_or_null(^"Senses") != null, "his senses with his mind")


func test_the_gang_rides_in_and_drinks() -> void:
	town.drink_seconds = 60.0
	town.bring_gang()
	_quicken()
	check_eq(town.gang.size(), 3, "three riders")
	var at_bar := func() -> bool:
		for g in town.gang:
			var b := g.get_node(^"Brain") as OutlawBrain
			if g.global_position.distance_to(town.places.at(b.bar_spot)) > 0.5:
				return false
		return true
	var there := await wait_until(at_bar, 60 * 40)
	var where: Array[String] = []
	for g in town.gang:
		where.append("%s %s" % [g.person_id, str(g.global_position.snapped(Vector3.ONE * 0.1))])
	check(there, "all three at the bar: %s" % str(where))
	for g in town.gang:
		var b := g.get_node(^"Brain") as OutlawBrain
		check(g.gun_holstered, "%s's gun in its holster" % g.person_id)
		check(b.relations.stance(player) <= Relations.Stance.NOTICE, "%s pays you no mind" % g.person_id)
	check(shots.is_empty(), "no shooting")


func test_they_lean_on_the_storekeeper_and_leave_you_be() -> void:
	town.bring_gang([&"lyle", &"kid"])
	_quicken()
	var lyle := _man(&"lyle")
	var robbed := await wait_until(func() -> bool: return _keeper().mood == CivilianBrain.Mood.HANDS_UP and not lyle.gun_holstered, 60 * 60)
	check(robbed, "Lyle draws on the storekeeper, whose hands go up (%s; %s)" % [_keeper().describe().substr(0, 40), _brain(&"lyle").describe().substr(0, 60)])
	check(_said(&"lyle", &"taunt") or _said(&"kid", &"taunt"), "with some talk: %s" % str(lines.slice(-6)))
	check(_keeper().troubled_by.has(lyle), "the storekeeper knows who's troubling him")
	var done := await wait_until(func() -> bool: return lyle.gun_holstered and _brain(&"lyle").agenda.size() <= 3, 60 * 30)
	check(done, "done, gun away, on to the next thing (%d steps left)" % _brain(&"lyle").agenda.size())
	check_eq(_brain(&"lyle").relations.stance(player), Relations.Stance.IGNORE, "and you were never in it")
	check(shots.is_empty(), "nobody fired")
	var calm := await wait_until(func() -> bool: return _keeper().mood != CivilianBrain.Mood.HANDS_UP, 60 * 3)
	check(calm, "the storekeeper's hands come down when they're gone")


func test_face_the_kid_down_and_he_backs_off_and_the_storekeeper_thanks_you() -> void:
	town.harass_seconds = 120.0
	town.bring_gang([&"kid"])
	_quicken()
	var kid := _man(&"kid")
	var b := _brain(&"kid")
	var at_store := await wait_until(func() -> bool: return _keeper().troubled_by.has(kid), 60 * 70)
	check(at_store, "the Kid's at the store, leaning on him (%s)" % b.describe().substr(0, 60))
	# In at the door, gun out and on him.
	_put_player(town.places.at(&"store_door") + TownLayout.facing_toward(&"Store", Vector3(0, 0, -0.5)), 0.0)
	await physics_frames(2)
	_look_at((kid.parts[&"chest"] as Node3D).global_position)
	await _draw()
	var aim_at_kid := func() -> bool:
		_look_at((kid.parts[&"chest"] as Node3D).global_position)
		return b.relations.entry(player).cowed
	var backed := await wait_until(aim_at_kid, 60 * 25)
	check(backed, "he backs down (%s)" % b.describe().substr(0, 80))
	check(_said(&"kid", &"back_down"), "and says so: %s" % str(lines.slice(-5)))
	check(not shots.has(kid), "without firing")
	check(kid.gun_holstered, "gun away")
	check(not b.agenda.is_empty() and b.agenda.all(func(s: Dictionary) -> bool: return s.do != &"harass"), "and gives up leaning on the storekeeper")
	check_eq(_keeper().helped_by, player, "the storekeeper saw who ran him off")
	player.revolver().toggle_holster()
	# Out of the doorway to let him by, as you would: he leaves through it, and where his shoulder
	# sent a man stood in it (in the store or out behind its front wall) hung on a few centimetres of
	# his step (#1728's walks: main went red on it); the thanks is what's tested here.
	var in_door := town.places.at(&"store_door") + TownLayout.facing_toward(&"Store", Vector3(0, 0, -0.5))
	var aside := in_door.lerp(_keeper().body.global_position, 0.35)
	aside.y = in_door.y
	_put_player(aside, 0.0)
	_look_at(_keeper().body.global_position + Vector3.UP * 1.5)
	var thanked := await wait_until(func() -> bool: return _keeper().thanked, 60 * 25)
	check(thanked, "and thanks you once he's gone (%s)" % str(lines.slice(-4)))


func test_a_proud_man_calls_you_out_and_its_a_duel_in_the_street() -> void:
	town.bring_gang([&"lyle"])
	var lyle := _man(&"lyle")
	var b := _brain(&"lyle")
	b.nerve = 99.0
	b.sulk_seconds = 1.0
	b.bar_spot = &""  # sulks where he is
	lyle.global_position = Vector3(6.0, 0.0, -9.0)
	_put_player(Vector3(-6.0, 0.0, -9.0), -90.0)  # looking up the street at him
	await physics_frames(5)
	b._back_down(player)
	check_eq(b.agenda[1].do, &"call_out", "he'll be back for you")
	var called := await wait_until(func() -> bool: return _said(&"lyle", &"call_out"), 60 * 20)
	check(called, "calls you out: %s" % str(lines.slice(-4)))
	check(absf(lyle.global_position.z + 9.0) < 1.6, "from out in the street (%s)" % str(lyle.global_position))
	var d := lyle.global_position.distance_to(player.global_position)
	check(d > 8.0 and d < 16.0, "a dozen paces off (%.1f m)" % d)
	var fight := await wait_until(func() -> bool: return b.mood == OutlawBrain.Mood.FIGHTING, 60 * 10)
	check(fight, "then goes for his gun (%s)" % b.describe().substr(0, 60))
	check(_said(&"lyle", &"duel"), "after a word: %s" % str(lines.slice(-4)))
	var moved := false
	for i in 60 * 4:
		await physics_frames(1)
		moved = moved or b.tactic == OutlawBrain.Tactic.MOVING
	check(not moved, "and stands there and shoots it out, no running for cover")
	check(shots.has(lyle), "shooting at you (%d shots)" % int(shots.get(lyle, 0)))


func test_go_for_your_gun_first_and_he_goes_for_his() -> void:
	town.bring_gang([&"lyle"])
	var lyle := _man(&"lyle")
	var b := _brain(&"lyle")
	b.nerve = 99.0
	b.agenda = [{"do": &"duel", "who": player}]
	lyle.global_position = Vector3(6.0, 0.0, -9.0)
	_put_player(Vector3(-6.0, 0.0, -9.0), -90.0)
	await physics_frames(20)
	check_eq(b.mood, OutlawBrain.Mood.CALM, "face to face, waiting")
	check(lyle.gun_holstered, "hand by his holster")
	await _draw()
	var drew := await wait_until(func() -> bool: return not lyle.gun_holstered, 20)
	check(drew, "you draw, he draws")
	check_eq(b.target, player, "on you")


func test_call_a_man_out_yourself() -> void:
	town.bring_gang([&"lyle", &"kid"])
	var lyle := _man(&"lyle")
	var kid := _man(&"kid")
	for g in [lyle, kid]:
		var gb := (g as HumanBody).get_node(^"Brain") as OutlawBrain
		gb.agenda = [{"do": &"wait", "seconds": 999.0}]
	lyle.global_position = Vector3(6.0, 0.0, -9.0)
	kid.global_position = Vector3(6.0, 0.0, -4.0)
	_put_player(Vector3(-6.0, 0.0, -9.0), -90.0)
	await physics_frames(10)
	Events.shouted.emit(player, &"call_out")
	await physics_frames(5)
	check_eq(_brain(&"lyle").agenda[0].do, &"duel", "the hothead you're facing takes you up on it")
	check(_said(&"lyle", &"accept"), "and says so: %s" % str(lines.slice(-3)))
	check_eq(_brain(&"kid").agenda[0].do, &"wait", "the one you weren't facing stays out of it")
	# A cool man turns it down.
	_brain(&"kid").temper = 0.1
	_look_at((kid.parts[&"chest"] as Node3D).global_position)
	await physics_frames(2)
	_brain(&"lyle").agenda = [{"do": &"wait", "seconds": 999.0}]
	Events.shouted.emit(player, &"call_out")
	await physics_frames(5)
	check(_said(&"kid", &"refuse"), "a cooler head turns it down: %s" % str(lines.slice(-3)))


func test_shoot_one_and_his_friends_turn_on_you() -> void:
	town.bring_gang()
	for g in town.gang:
		var gb := g.get_node(^"Brain") as OutlawBrain
		gb.nerve = 99.0
		g.global_position = town.places.at(gb.bar_spot)
		gb.agenda = [{"do": &"drink", "seconds": 999.0, "face": town.places.at(gb.bar_spot) + TownLayout.facing_toward(&"Saloon", Vector3(2, 0, 0)) + Vector3.UP * 1.2}]
		gb._step_started = false
	_put_player(TownLayout.point(&"Saloon", Vector3(5.0, _saloon_floor(), 1.8)), float(TownLayout.entry(&"Saloon").get("facing", 0.0)) + 180.0)
	await physics_frames(30)
	var brody := _man(&"brody")
	var at := (brody.parts[&"thigh_r"] as Node3D).global_position
	var bl := street.find_child("Ballistics", true, false) as Ballistics
	var t: RevolverTuning = load("res://config/revolver.tres")
	var ex: Array[RID] = [player.get_rid()]
	var from := player.camera.global_position
	var bullet := bl.fire(from, (at - from).normalized(), t.muzzle_velocity, t.bullet_mass, t.bullet_diameter, ex)
	bullet.shooter = player
	var all_in := func() -> bool:
		for g in town.gang:
			if (g.get_node(^"Brain") as OutlawBrain).target != player:
				return false
		return true
	var fought := await wait_until(all_in, 60 * 4)
	var how: Array[String] = []
	for g in town.gang:
		how.append((g.get_node(^"Brain") as OutlawBrain).describe().substr(0, 50))
	check(fought, "all three on you: %s" % str(how))


func test_they_ride_out() -> void:
	town.bring_gang([&"kid"])
	var kid := _man(&"kid")
	var b := _brain(&"kid")
	b.walk_speed = 3.0
	b.agenda = [{"do": &"leave"}]
	b._step_started = false
	kid.global_position = town.places.at(&"street_west")
	var gone := [false]
	b.left_town.connect(func() -> void: gone[0] = true)
	var left := await wait_until(func() -> bool: return gone[0], 60 * 15)
	check(left, "walks out west and is gone")
	await physics_frames(2)
	check(not is_instance_valid(kid), "out of the world")


## #562: a man leaving town with no way out from where he is (or stuck short of it) isn't freed
## where he stands; he stays, and looks for the way again.
func test_with_no_way_out_he_stays() -> void:
	town.bring_gang([&"kid"])
	var kid := _man(&"kid")
	var b := _brain(&"kid")
	var nowhere := Waypoints.new()
	nowhere.add(&"somewhere", kid.global_position + Vector3(4.0, 0.0, 0.0))
	b.places = nowhere  # no road out of town on it
	b.agenda = [{"do": &"leave"}]
	b._step_started = false
	var gone := [false]
	b.left_town.connect(func() -> void: gone[0] = true)
	await physics_frames(60 * 8)
	check(not gone[0] and is_instance_valid(kid) and kid.is_inside_tree(), "still in the world, not freed where he stood")
	check(not b.agenda.is_empty() and b.agenda[0].do == &"leave", "still meaning to leave")
	# The way out back (the town's places): he walks it and is gone at its end.
	b.places = town.places
	b.walk_speed = 3.0
	kid.global_position = town.places.at(&"street_west")
	var left := await wait_until(func() -> bool: return gone[0], 60 * 20)
	check(left, "with a way, he walks out")


## #924: Lyle, hurt, lost the player, stood down and meant to leave, and stood 12 minutes walking into
## the same thing: his way out asked and walked into again every 9 s. A man leaving moves: where Lyle
## stood, and boxed in by a wall on three sides (the road out behind the back one), he gets out, or
## after tries that come to nothing sits down a while, never stood frozen in "leave".
func test_hurt_and_lost_you_he_leaves_and_isnt_frozen() -> void:
	town.bring_gang([&"lyle"])
	var lyle := _man(&"lyle")
	var b := _brain(&"lyle")
	lyle.physiology.wounds += 1
	var gone := [false]
	b.left_town.connect(func() -> void: gone[0] = true)
	# Where he stood in the nightly (#81, 94:48).
	lyle.global_position = Vector3(-39.1, 1.5, -8.3)
	b._set_mood(OutlawBrain.Mood.CALM)
	b._after_fight()
	check(b.agenda[0].do == &"leave", "lost you: he means to leave")
	var start := lyle.global_position
	await wait_until(func() -> bool: return gone[0] or not is_instance_valid(lyle) or lyle.global_position.distance_to(start) > 1.0, 60 * 30)
	check(gone[0] or not is_instance_valid(lyle) or lyle.global_position.distance_to(start) > 1.0, "from Lyle's spot he's on his way within 30 s")


func test_boxed_in_leaving_he_gets_out_or_sits() -> void:
	town.bring_gang([&"lyle"])
	var lyle := _man(&"lyle")
	var b := _brain(&"lyle")
	lyle.physiology.wounds += 1
	# A pen of three walls (rubble against a corner, say), open away from the road out (west).
	var at := Vector3(-20.0, 0.0, -8.4)
	var pen := StaticBody3D.new()
	pen.collision_layer = Layers.WORLD
	street.add_child(pen)
	for w: Array in [[Vector3(-1.1, 1.0, 0.0), Vector3(0.3, 2.0, 2.6)], [Vector3(0.0, 1.0, -1.1), Vector3(2.4, 2.0, 0.3)],
			[Vector3(0.0, 1.0, 1.1), Vector3(2.4, 2.0, 0.3)]]:
		var c := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = w[1]
		c.shape = box
		c.position = at + (w[0] as Vector3)
		pen.add_child(c)
	await physics_frames(2)
	lyle.global_position = at
	b._set_mood(OutlawBrain.Mood.CALM)
	b._after_fight()
	var gone := [false]
	b.left_town.connect(func() -> void: gone[0] = true)
	# The soak's rule: on his way (leaving) and not a metre further in a minute is stuck. Every 50 s
	# he's either moved a metre since the last look, or he's sat down resting, or he's gone.
	var last := lyle.global_position
	var out := false
	for look in 4:
		await physics_frames(60 * 50)
		if gone[0] or not is_instance_valid(lyle):
			out = true
			break
		var step: StringName = b.agenda[0].do if not b.agenda.is_empty() else &""
		var resting: bool = step == &"wait" and b.agenda[0].get("rest", false)
		check(resting or lyle.global_position.distance_to(last) > 1.0, "look %d: moving or resting, not frozen in %s at %s" % [look, step, lyle.global_position])
		last = lyle.global_position
		if Vector2(lyle.global_position.x - at.x, lyle.global_position.z - at.z).length() > 2.0:
			out = true
			break
	check(out, "out of the pen")
	pen.queue_free()


func test_in_a_fight_they_work_together() -> void:
	town.bring_gang()
	for g in town.gang:
		var gb := g.get_node(^"Brain") as OutlawBrain
		gb.nerve = 99.0
		g.global_position = town.places.at(gb.bar_spot)
		gb.agenda = [{"do": &"drink", "seconds": 999.0, "face": town.places.at(gb.bar_spot) + TownLayout.facing_toward(&"Saloon", Vector3(2, 0, 0)) + Vector3.UP * 1.2}]
		gb._step_started = false
	player.remove_meta(&"human_body")  # their rounds stop on you: this is about them
	_put_player(TownLayout.point(&"Saloon", Vector3(5.0, _saloon_floor(), 1.8)), float(TownLayout.entry(&"Saloon").get("facing", 0.0)) + 180.0)
	var calls: Array[String] = []
	var hear := func(who: Node, kind: StringName, _about: Node, _at: Vector3) -> void:
		calls.append("%s %s" % [(who as HumanBody).person_id, kind])
	Events.callout.connect(hear)
	await physics_frames(30)
	var brody := _man(&"brody")
	var at := (brody.parts[&"thigh_r"] as Node3D).global_position
	var bl := street.find_child("Ballistics", true, false) as Ballistics
	var t: RevolverTuning = load("res://config/revolver.tres")
	var ex: Array[RID] = [player.get_rid()]
	var from := player.camera.global_position
	var bullet := bl.fire(from, (at - from).normalized(), t.muzzle_velocity, t.bullet_mass, t.bullet_diameter, ex)
	bullet.shooter = player
	# Up to a minute for the second gun: from a fresh start (each test file's statics cleared, #1015)
	# the first shots come late (the kid ~20 s, Lyle ~50 s, a drag each first), where the whole suite's
	# props made before it had them both firing inside 30 s.
	await wait_until(func() -> bool: return shots.size() >= 2, 60 * 60)
	Events.callout.disconnect(hear)
	var kinds := {}
	for c in calls:
		kinds[c.get_slice(" ", 1)] = true
	check(kinds.size() >= 3, "they shout to each other: %s" % str(calls))
	for g in town.gang:
		if not is_instance_valid(g):
			continue
		var by: Variant = g.get_meta(&"last_hit_by") if g.has_meta(&"last_hit_by") else null
		check(not (by is HumanBody and town.gang.has(by)), "%s wasn't shot by a friend" % g.person_id)
		var gb := g.get_node(^"Brain") as OutlawBrain
		for other in town.gang:
			if other != g and is_instance_valid(other):
				check(gb.relations.stance(other) < Relations.Stance.FIGHT, "%s isn't fighting %s" % [g.person_id, other.person_id])
	check(shots.size() >= 2, "more than one of them shooting at you (%s)" % str(shots.values()))
	print("  the gang in a fight on the street: %s" % ", ".join(calls))


## Sean (2026-10-16): after a fight the gang shouldn't stand about for an hour; some ride out,
## some give themselves up, and you can arrest those. Break a fight off (gun away, out of sight)
## and inside a minute and a half nobody's still at it: the ones standing are gone or going.
func test_break_off_a_fight_and_they_ride_out_not_stand_about() -> void:
	await _fight_at_the_bar_and_break_off()
	var done := await wait_until(func() -> bool: return _still_at_it().is_empty(), 60 * 90)
	check(done, "nobody's still fighting or hanging about a minute and a half on (%s)" % ", ".join(_still_at_it()))


## Bound up and nothing more to tend (#1051's CI: the Kid knelt tending nothing for good after a
## fight broke off): he goes on, his fight if he has the nerve for it, else away.
func test_with_nothing_left_to_tend_he_doesnt_kneel_there() -> void:
	town.bring_gang([&"kid"])
	var kid := _man(&"kid")
	var b := _brain(&"kid")
	kid.global_position = town.places.at(&"street_west")
	await physics_frames(10)
	b._start_tending(OutlawBrain.Mood.FLEEING)
	check_eq(b.mood, OutlawBrain.Mood.TENDING, "tending")
	await physics_frames(60)
	check(b.mood != OutlawBrain.Mood.TENDING, "nothing to tend: he's gone on (%s)" % OutlawBrain.MOOD_NAMES[b.mood])


## A man down with his legs gone, awake, and against you: alone he lies there; when you come up
## on him he gives himself up, and a shout binds his hands. (At the bar, Brody shot through the
## thigh with you three metres off gives up there and then.)
func test_a_man_down_gives_himself_up_when_you_come_and_you_can_arrest_him() -> void:
	town.bring_gang([&"kid"])
	var kid := _man(&"kid")
	var b := _brain(&"kid")
	kid.global_position = town.places.at(&"street_west")
	await physics_frames(10)
	b.relations.provoke(player)
	# Down and beat: his gun gone as he falls (with it in his hand and unhurt he'd get back up:
	# variant D's `floored`; whether it fell from his hand was the fall's luck).
	kid.drop_gun()
	kid.go_limp()
	await physics_frames(60 * 10)
	check(kid.physiology.is_conscious() and b.mood == OutlawBrain.Mood.DOWN, "down, and awake")
	check(b.mood != OutlawBrain.Mood.SURRENDERED, "lying there with you nowhere near, he hasn't given up")
	var at := OutlawBrain._lying_at(kid)
	# Beside him, two paces off his middle (where he hears you from), whichever way he fell; on the
	# ground there (the street slopes west of the store).
	var along := Vector3(at.x - kid.global_position.x, 0.0, at.z - kid.global_position.z)
	along = along.normalized() if along.length() > 0.05 else Vector3.RIGHT
	var beside := kid.global_position + along * 0.6 + along.cross(Vector3.UP) * 2.0
	_put_player(Vector3(beside.x, TownLayout.ground_height(beside.x) + 0.05, beside.z), 90.0)
	_look_at(at)
	var gave := await wait_until(func() -> bool: return b.mood == OutlawBrain.Mood.SURRENDERED, 60 * 3)
	check(gave, "you come up on him and he gives himself up")
	await _shout()
	await physics_frames(5)
	check(b.arrested_by == player, "a shout and his hands are bound: arrested")


## A man who's given himself up on his feet: arrested, he walks along behind you; told to wait,
## he waits.
func test_an_arrested_man_goes_where_you_take_him() -> void:
	town.bring_gang([&"kid"])
	var kid := _man(&"kid")
	var b := _brain(&"kid")
	kid.global_position = town.places.at(&"street_west")
	await physics_frames(10)
	b._surrender()
	check(kid.held_gun == null, "he's dropped his gun")
	_put_player(kid.global_position + Vector3(1.5, 0, 0), 90.0)
	_look_at(kid.global_position + Vector3.UP * 1.2)
	await physics_frames(2)
	await _shout()
	await physics_frames(5)
	check(b.arrested_by == player and b.follow, "arrested, and coming along")
	check_eq(kid.pose, &"hands_bound", "hands behind his back")
	await physics_frames(30)
	var inv := kid.global_transform.affine_inverse()
	var chest := inv * (kid.parts[&"chest"] as Node3D).global_position
	for side in ["r", "l"]:
		var hand := inv * (kid.parts[StringName("hand_" + side)] as Node3D).global_position - chest
		check(hand.z > 0.08 and absf(hand.x) < 0.16 and hand.y < -0.25, "his %s hand's at the small of his back (%s)" % [side, hand])
	var from := player.global_position
	_put_player(from + Vector3(10, 0, 0), -90.0)
	var near := await wait_until(func() -> bool: return kid.global_position.distance_to(player.global_position) < 3.0, 60 * 10)
	check(near, "walks along after you (%.1f m)" % kid.global_position.distance_to(player.global_position))
	_look_at(kid.global_position + Vector3.UP * 1.2)
	await physics_frames(2)
	await _shout()
	await physics_frames(5)
	check(not b.follow, "told to wait")
	var stood := kid.global_position
	_put_player(player.global_position + Vector3(10, 0, 0), -90.0)
	await physics_frames(60 * 4)
	check(kid.global_position.distance_to(stood) < 0.5, "and waits where he is")
	# Let go (#1433, TownLaw.let_go): his hands freed, he walks off, nobody's prisoner.
	var to := stood + Vector3(0, 0, 8)
	b.let_go(to)
	var off := await wait_until(func() -> bool: return kid.global_position.distance_to(stood) > 2.0, 60 * 6)
	check(b.arrested_by == null and off, "let go, he walks off (%.1f m)" % kid.global_position.distance_to(stood))


## The gang at the bar; you, out of their reach, put one through Brody's thigh; eight seconds of
## it, then your gun goes away and you're gone from sight at the east end.
func _fight_at_the_bar_and_break_off() -> void:
	town.bring_gang()
	for g in town.gang:
		var gb := g.get_node(^"Brain") as OutlawBrain
		g.global_position = town.places.at(gb.bar_spot)
		gb.agenda = [{"do": &"drink", "seconds": 999.0, "face": town.places.at(gb.bar_spot) + TownLayout.facing_toward(&"Saloon", Vector3(2, 0, 0)) + Vector3.UP * 1.2}]
		gb._step_started = false
	player.remove_meta(&"human_body")  # their rounds stop on you: this is about them
	_put_player(TownLayout.point(&"Saloon", Vector3(5.0, _saloon_floor(), 1.8)), float(TownLayout.entry(&"Saloon").get("facing", 0.0)) + 180.0)
	await physics_frames(30)
	var brody := _man(&"brody")
	var at := (brody.parts[&"thigh_r"] as Node3D).global_position
	var bl := street.find_child("Ballistics", true, false) as Ballistics
	var t: RevolverTuning = load("res://config/revolver.tres")
	var ex: Array[RID] = [player.get_rid()]
	var from := player.camera.global_position
	var bullet := bl.fire(from, (at - from).normalized(), t.muzzle_velocity, t.bullet_mass, t.bullet_diameter, ex)
	bullet.shooter = player
	await physics_frames(60 * 8)
	player.revolver().put_away()
	Events.deed.emit(player, &"holster", null, player.global_position)
	# Out of their sight for sure (#1094): behind the livery, the buildings between you and the
	# saloon. On the range (60, -12) the saloon's door looks straight at you on some fights' paths:
	# a man saw you get there, went looking, found you in the open and fought on.
	_put_player(Vector3(14.0, TownLayout.ground_height(14.0) + 0.05, -29.0), 0.0)


## The gang men still on their feet and still at it: fighting, searching, or standing about
## rather than gone or on their way out of town.
func _still_at_it() -> Array[String]:
	var out: Array[String] = []
	for g in town.gang:
		if not is_instance_valid(g) or g.limp or not g.physiology.is_conscious():
			continue
		var b := g.get_node(^"Brain") as OutlawBrain
		var leaving: bool = b.mood == OutlawBrain.Mood.CALM and not b.agenda.is_empty() and b.agenda[0].do == &"leave"
		if not leaving and b.mood != OutlawBrain.Mood.SURRENDERED and b.mood != OutlawBrain.Mood.FLEEING:
			out.append("%s %s (after %s, bleeding %.1f ml/s)" % [g.person_id, b.describe().get_slice(".", 0),
					OutlawBrain.MOOD_NAMES[b._after_tend], g.physiology.total_bleed_rate()])
	return out


func _shout() -> void:
	Input.action_press(&"shout")
	await physics_frames(2)
	Input.action_release(&"shout")


## The saloon's floor (config/town.json raises it above the street's other walks).
func _saloon_floor() -> float:
	return float((TownLayout.entry(&"Saloon").get("set", {}) as Dictionary).get("floor_top", 0.38))


func test_the_studios_people_are_cast_in_town() -> void:
	check_eq(town.barkeep.body_model, &"barkeep_s2_talking", "the barkeep is the Studio's")
	check(town.widow != null and town.widow.held_gun == null, "the widow is in town, unarmed")
	check_eq(town.widow.body_model, &"widow_s6_talking", "the widow is the Studio's first woman")
	check(town.widow.global_position.distance_to(town.places.at(&"store_aisle")) < 0.6, "browsing in the store")
	check(town.sheriff != null, "the sheriff is in town")
	check_eq(town.sheriff.body_model, &"sean_s3_talking", "the sheriff is the Studio's sean_s3, talking")
	check(town.sheriff.global_position.distance_to(town.places.at(&"jail_front")) < 0.6, "in front of his jail")
	check(town.doctor != null and town.doctor.held_gun == null, "the doctor is in town, unarmed")
	check_eq(town.doctor.body_model, &"doctor_s2_talking", "the doctor is the Studio's doctor_s2, talking")
	check(town.doctor.global_position.distance_to(town.places.at(&"doctor_front")) < 0.6, "in front of his office")
	check(town.colter != null and town.colter.held_gun == null, "the fourth Colter is in town, unarmed for now")
	check_eq(town.colter.body_model, &"colter_rider_s2_talking", "he is the Studio's colter_rider_s2, talking")
	check(town.colter.global_position.distance_to(town.places.at(&"livery_front")) < 0.6, "in front of the livery")
	check(town.miner != null and town.miner.held_gun == null, "the miner is in town, unarmed")
	check_eq(town.miner.body_model, &"miner_s4_talking", "he is the Studio's miner_s4, talking")
	check(town.miner.global_position.distance_to(town.places.at(&"assay_front")) < 0.6, "in front of the assay office")
	check(not "working_girl" in town, "no working girl for now (#698)")
	check(town.rancher != null and town.rancher.held_gun == null, "the Mexican rancher is in town, unarmed")
	check_eq(town.rancher.body_model, &"mexican_rancher_s1_talking", "he is the Studio's mexican_rancher_s1, talking")
	check(town.rancher.global_position.distance_to(town.places.at(&"livery_side")) < 0.6, "along the livery's front")
	check(town.blacksmith != null and town.blacksmith.held_gun == null, "the blacksmith is in town, unarmed")
	check_eq(town.blacksmith.body_model, &"blacksmith_s1_talking", "he is the Studio's blacksmith_s1, talking")
	check(town.blacksmith.global_position.distance_to(town.places.at(&"livery_east")) < 0.6, "along the livery's front, its east end")
	check_eq(town.storekeeper.body_model, &"storekeeper_s1_talking", "the storekeeper is the Studio's storekeeper_s1, talking")
	# Every Studio person in town has the talking face (tools/faces/talking_face.py: a mouth, lids,
	# expressions as blend shapes; Sean, 2026-10-21: "ship them").
	for p: HumanBody in [town.storekeeper, town.barkeep, town.widow, town.sheriff, town.doctor, town.colter, town.miner, town.rancher, town.blacksmith]:
		check(String(p.body_model).ends_with("_talking"), "%s has a talking face (%s)" % [p.person_id, p.body_model])


## PeopleTick's bands (more-cores step 4b): with you two streets off (east of town, looking away),
## the gang walking in ticks a tick in four. They reach the bar at the same times, a far man's tick
## or so either way, by the same road as with the bands off; and they tick less often on the way.
func _ride_in_from_afar(bands: bool) -> Array:
	Settings.people_bands = bands
	_put_player(Vector3(130.0, 0.0, -8.4), -90.0)
	player.set_physics_process(false)  # he stands there (no ground under him out there to fall to)
	await physics_frames(3)
	town.bring_gang()
	for g in town.gang:
		(g.get_node(^"Brain") as OutlawBrain).walk_speed = 2.2  # a brisk walk, not a run
	var seen_far := 0
	var at_bar := {}
	var road := []
	for f in 60 * 50:
		await physics_frames(1)
		for g in town.gang:
			if not is_instance_valid(g):
				continue
			if g.tick_band == 2:
				seen_far += 1
			var b := g.get_node(^"Brain") as OutlawBrain
			if not at_bar.has(g.person_id) and g.global_position.distance_to(town.places.at(b.bar_spot)) < 0.5:
				at_bar[g.person_id] = f
		if f % 120 == 0:
			for g in town.gang:
				road.append(g.global_position if is_instance_valid(g) else Vector3.INF)
		if at_bar.size() == town.gang.size():
			break
	return [at_bar, road, seen_far]


func _fresh_street() -> void:
	after_each()
	await physics_frames(2)
	await before_each()


func test_far_off_the_gang_comes_in_on_time_with_the_bands() -> void:
	town.drink_seconds = 60.0
	var on: Array = await _ride_in_from_afar(true)
	await _fresh_street()
	town.drink_seconds = 60.0
	var off: Array = await _ride_in_from_afar(false)
	Settings.people_bands = Settings.PEOPLE_BANDS
	check(on[2] > 0, "they were in the far band on the way (%d man-ticks)" % on[2])
	check_eq(off[2], 0, "bands off: never")
	for id in [&"brody", &"lyle", &"kid"]:
		check(on[0].has(id) and off[0].has(id), "%s got to the bar both ways" % id)
		if on[0].has(id) and off[0].has(id):
			# Within two of the far band's steps: a man there ticks every 4th frame, so where on
			# that grain the gang land (who else is in town shifts it) moves his arrival a few frames.
			check(absi(int(on[0][id]) - int(off[0][id])) <= 8, "%s at the bar at the same time (frame %d against %d)" % [id, on[0][id], off[0][id]])
	var worst := 0.0
	for i in mini(on[1].size(), off[1].size()):
		if on[1][i] != Vector3.INF and off[1][i] != Vector3.INF:
			worst = maxf(worst, (on[1][i] as Vector3).distance_to(off[1][i]))
	check(worst < 0.25, "by the same road, every two seconds (worst %.3f m)" % worst)


## A stick far off (#495): the street hears it and cowers, then stands shaken, but far from you and
## from any fight they still tick slowly (the bands' own rule), and a cowering man isn't trouble
## that keeps his neighbours at every tick. Your gun on one of them: every tick, and trouble.
func test_far_off_the_street_cowers_from_a_blast_and_still_ticks_slowly() -> void:
	Settings.people_bands = true
	_put_player(Vector3(130.0, 0.0, -8.4), -90.0)
	player.set_physics_process(false)
	await physics_frames(3)
	Events.noise.emit(Vector3(0.0, 0.5, -5.0), DeedWatch.BLAST, &"blast", null)
	await physics_frames(150)  # (each takes it in a beat after it reaches him, then looks: townsfolk step 5)
	var cowering: Array[HumanBody] = []
	for p: HumanBody in [town.storekeeper, town.barkeep, town.widow, town.sheriff, town.doctor, town.miner, town.rancher, town.blacksmith]:
		var b := p.get_node_or_null(^"Brain") as CivilianBrain
		if b != null and b.mood == CivilianBrain.Mood.COWERING:
			cowering.append(p)
	check(cowering.size() >= 3, "the street cowers from the blast (%d of them)" % cowering.size())
	for p in cowering:
		check(p.can_slow() and not p.in_trouble(), "%s cowering: he can slow, and he's no trouble" % p.person_id)
		check(p.tick_every > 1, "%s, 100 m and more from you: ticks every %d" % [p.person_id, p.tick_every])
	if not cowering.is_empty():
		var b := cowering[0].get_node(^"Brain") as CivilianBrain
		b._aimed = 2.0
		check(not cowering[0].can_slow() and cowering[0].in_trouble(), "aimed at: he can't slow, and he's trouble")
		b._aimed = 0.0
	Settings.people_bands = Settings.PEOPLE_BANDS
