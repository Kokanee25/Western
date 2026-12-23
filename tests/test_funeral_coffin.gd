extends TestCase
## The funeral's coffin comes from the undertaker's stock (#1744; CoffinStock, CoffinCarry, Funeral's
## `bearers`): each death sent to his shop claims one of the showroom's coffins in the order the dead
## came; the sheriff's is carried out on the funeral's morning by the undertaker and his help, the
## same prop set on the grave's boards and lowered; after, the showroom has one fewer, kept so through
## a save and a load.

const SLOT := "test_funeral_coffin"

var holder: Node
var valley: ValleyWorld


func before_each() -> void:
	ValleyFolk.murder_auto = true
	StoryState.clear()


func after_each() -> void:
	StoryState.clear()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)
	var path := SaveGame.path_of(SLOT)
	for f: String in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)


func _valley() -> void:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _clock() -> DayCycle:
	return valley.get_node(^"DayCycle") as DayCycle


func _at(day: int, h: float, frames := 10) -> void:
	_clock().day = day
	_clock().set_time(h)
	await physics_frames(1)
	valley.folk._look = 0.0
	await physics_frames(frames)


func _put(at: Vector3, toward := Vector3.INF) -> void:
	var p := _player()
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	if toward != Vector3.INF:
		p.rotation.y = atan2(-(toward.x - at.x), -(toward.z - at.z))


## The sheriff dead on day 2, Sunday 25 June: the funeral Monday's (#1832: on a Sunday the undertaker's in).
func _sheriff_dead() -> void:
	StoryState.set_fact("nolaw.murder", "done", 1, 22.0)
	for k: String in ["nolaw.morning", "nolaw.deputy"]:
		StoryState.set_fact(k, true, 2, 8.0)
	StoryState.set_fact("nolaw.earl", "undertaker", 1, 23.0)
	StoryState.set_fact("nolaw.sheriff", "dead", 2, 9.0)
	StoryState.set_fact("nolaw.sheriff_body", "undertaker", 2, 9.5)


func _shop() -> Node3D:
	return valley.buildings.get("undertaker") as Node3D


## Who gets which: the dead in the order they came, each his own; none left, the one on the trestles.
func test_each_dead_claims_his_own_in_the_order_they_came() -> void:
	check_eq(CoffinStock.claim("sheriff"), "display_2_coffin", "the sheriff alone: the stained coffin")
	check_eq(CoffinStock.coffin_of("earl"), "", "Earl never went to the undertaker's: nothing claimed for him")
	StoryState.clear()
	StoryState.set_fact("nolaw.earl", "undertaker")
	check_eq(CoffinStock.claim("sheriff"), "display_2_coffin", "the sheriff's")
	check_eq(CoffinStock.coffin_of("earl"), "display_1_coffin", "Earl came first, overnight: the pine box")
	check_eq(CoffinStock.claim("sheriff"), "display_2_coffin", "asked again: the same")
	StoryState.clear()
	# The stained one gone already (sold before): the sheriff gets the first free, then the trestles'.
	StoryState.set_fact("coffin_out.display_2_coffin", "someone")
	StoryState.set_fact("nolaw.earl", "undertaker")
	check_eq(CoffinStock.claim("sheriff"), "carcass", "Earl had the pine box; nothing left in stock: the one on his trestles, finished")
	check_eq(CoffinStock.coffin_of("earl"), "display_1_coffin", "Earl's")


## Missed (the clock past it): the sheriff's own coffin went out of the showroom and into the ground;
## the showroom has one fewer, and a load keeps it so.
func test_the_showroom_has_one_fewer_after_and_a_load_keeps_it() -> void:
	await _valley()
	var shop := _shop()
	check(shop != null, "the undertaker's is built")
	if shop == null:
		return
	var before := CoffinStock.in_showroom(shop)
	check_eq(before.size(), 3, "three coffins on trestles in the showroom")
	var his := CoffinStock.prop(shop, "display_2_coffin")
	check(his != null and his in before, "the stained coffin among them")
	_sheriff_dead()
	_put(valley.folk.lot_point("hotel", 4.0, -12.0), valley.folk.lot_point("hotel", 4.0, -40.0))
	await _at(4, 8.0)
	var m := valley.folk.funeral as Funeral
	check(m != null and m.done and m.filled.visible, "buried without you (%s)" % (m.result() if m else {}))
	if m == null:
		return
	check(m.coffin == his, "the coffin buried is the one from the showroom (%s)" % m.coffin)
	check(not his.visible, "in the ground")
	check(not shop.is_ancestor_of(his), "out of the shop")
	# (#1984: Earl, taken in on the clock's jump past his showing, went into the ground that morning too.)
	check_eq(BodyStages.stage_of("earl"), "buried", "Earl buried before him (the body's stages)")
	check_eq(CoffinStock.in_showroom(shop).size(), 1, "the showroom has the sheriff's and Earl's fewer")
	check_eq(StoryState.get_fact("coffin_out.display_2_coffin"), "sheriff", "saved as the story")
	check_eq(StoryState.get_fact("coffin_out.display_1_coffin"), "earl", "Earl's pine box out with him")
	# Saved, and loaded into a new game.
	var saved := SaveGame.save(get_tree(), SLOT)
	check_eq(saved.error, OK, "it saves")
	holder.queue_free()
	holder = null
	await physics_frames(3)
	GameReset.clear_statics()
	await _valley()
	check_eq(CoffinStock.in_showroom(_shop()).size(), 3, "a new game: three again")
	holder.queue_free()
	holder = null
	await physics_frames(3)
	var d := SaveGame.read(SLOT)
	check(not d.is_empty(), "it reads (%s)" % SaveGame.last_error)
	GameReset.clear_for_load(d)
	await _valley()
	await wait_until(func() -> bool: return SaveGame.pending.is_empty() and not SaveGame.coming_in, 120)
	await physics_frames(5)
	shop = _shop()
	var left := CoffinStock.in_showroom(shop)
	check_eq(left.size(), 1, "loaded: still the two fewer")
	var gone := CoffinStock.prop(shop, "display_2_coffin")
	check(gone != null and not gone.visible and gone.process_mode == Node.PROCESS_MODE_DISABLED, "the stained coffin isn't there to see or knock into")
	# And loaded onto a world that had it (the bridge's load, a retry with the world kept): put away too.
	GameReset.clear_statics()
	holder.queue_free()
	holder = null
	await physics_frames(3)
	await _valley()
	check_eq(CoffinStock.in_showroom(_shop()).size(), 3, "fresh: three")
	SaveGame.apply(get_tree(), d)
	check_eq(CoffinStock.in_showroom(_shop()).size(), 1, "the save applied on it: one")


## Watched: on the morning the undertaker and his help come to the shop's door, the coffin comes
## out on their shoulders, and they carry it off; out of your sight they're at the grave, and the
## same coffin is on the boards.
func test_carried_out_of_the_showroom_to_the_grave() -> void:
	await _valley()
	var f := valley.folk
	var shop := _shop()
	_sheriff_dead()
	var his := CoffinStock.prop(shop, "display_2_coffin")
	# On his walk in the morning, you across the street looking at his door.
	_put(f.lot_point("undertaker", 5.0, -14.0))
	await _at(3, 7.9, 30)
	var door := f.door(&"undertaker", f._person(&"undertaker"))
	_put(door + Vector3(0.0, 0.0, -9.0), door)
	await _at(3, 8.05, 20)
	var m := f.funeral as Funeral
	check(m != null and m.carry != null, "the funeral's begun, its coffin to fetch (%s)" % (m.result() if m else {}))
	if m == null or m.carry == null:
		return
	check(m.men.has(&"undertaker") and m.men.has(&"townsman"), "its bearers among the mourners (%s)" % [m.men.keys()])
	var out := await wait_until(func() -> bool: return m.carry.state == &"carry", 60 * 120)
	check(out, "they fetch it (%s, %s)" % [m.carry.state, m.result().get("men")])
	if not out:
		return
	check(m.carry.coffin == his and not shop.is_ancestor_of(his), "the stained coffin, out of the shop")
	check_eq(CoffinStock.in_showroom(shop).size(), 2, "one fewer in the showroom")
	await physics_frames(60 * 4)
	var u := m.man(&"undertaker")
	var h := m.man(&"townsman")
	var mid := (u.global_position + h.global_position) * 0.5
	check(Funeral._flat(his.global_position, mid) < 0.3 and his.global_position.y - mid.y > 1.2, "on their shoulders between them (%.2f m over, %.2f off)" % [his.global_position.y - mid.y, Funeral._flat(his.global_position, mid)])
	check(Funeral._flat(u.global_position, door) > 1.5, "on their way (%.1f m from the door)" % Funeral._flat(u.global_position, door))
	var gap := Funeral._flat(u.global_position, h.global_position)
	check(gap > 1.6 and gap < 3.6, "a coffin's length apart (%.2f)" % gap)
	# You go off down the street, your back to them: they're there.
	_put(f.lot_point("hotel", 4.0, -12.0), f.lot_point("hotel", 4.0, -40.0))
	var down := await wait_until(func() -> bool: return m.carry.done(), 60 * 5)
	check(down, "set down when you're not looking (%s)" % m.carry.state)
	check(m.coffin == his, "the funeral's coffin is the one from the showroom")
	check(his.global_position.distance_to(m.spot([0.0, 0.0], 0.06)) < 0.05, "on the grave's boards")
	var placed := await wait_until(func() -> bool: return Funeral._flat(m.man(&"undertaker").global_position, m.spot(m._spot_xz(&"undertaker"))) < 1.0, 60 * 10)
	check(placed, "the undertaker at his place among the mourners")
