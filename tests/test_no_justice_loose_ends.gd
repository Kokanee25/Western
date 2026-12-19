extends TestCase
## No Justice's last loose ends (#1966, docs/playtests/2026-12-15-no-justice-leftovers.md): Kett bleeding
## his life away on the walk to the horses is bound by E held at his worst wound whether he's standing,
## down or just set down (the playtest pressed his hand while his thigh bled him out, and only at the
## line did it count); on your shoulder the screen says to set him down; left down behind, it says to
## bring him; the ride's card comes at the horses, not 6 m short of them.

var holder: Node
var valley: ValleyWorld
var shown: Array = []


func _on_shown(text: String) -> void:
	shown.append(text)


func _shown_has(part: String) -> bool:
	return shown.any(func(x: String) -> bool: return x.contains(part))


func before_each() -> void:
	StoryState.clear()
	shown.clear()


func after_each() -> void:
	StoryState.clear()
	Input.action_release(&"interact")
	var p := _player()
	if p:
		p.input_enabled = true
		if p.carry and p.carry.carrying():
			p.carry.drop()
	if p and p.wounds and p.wounds.shown.is_connected(_on_shown):
		p.wounds.shown.disconnect(_on_shown)
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _put(at: Vector3) -> void:
	var p := _player()
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO


func _start() -> NoJusticeCabin:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	var pl := _player()
	if pl and pl.wounds and not pl.wounds.shown.is_connected(_on_shown):
		pl.wounds.shown.connect(_on_shown)
	var m := Moment.start_named(&"no_justice_cabin", valley, null, {"set_up": true, "pace": 0.25, "no_next": true}) as NoJusticeCabin
	check(m != null and not m.done, "it starts (%s)" % (m.result() if m else {}))
	if m == null:
		return null
	m.ending = NoJusticeCabin.ARREST
	m.state = &"horses"
	return m


## Kett, his right femoral cut, down on the ground (out cold) away from the horses: out of the shack, as
## he'd be on the walk (#1980: left in the storeroom, the test bound him through its wall).
func _kett_down_bleeding(m: NoJusticeCabin) -> void:
	var out := m.hideout._shack_door(4.0)
	out.y = NoJusticeHideout._ground(out.x, out.z) + 0.3
	m.kett.global_position = out
	await physics_frames(2)
	var ph := m.kett.physiology
	ph._add_bleed(&"femoral_artery_r", &"thigh_r", 8.0, &"artery")
	ph._add_bleed(&"hand_r_cut", &"hand_r", 0.6, &"vein")  # (a hand too: the bridge's `tend` went to it)
	ph.concussion = 600.0
	m.kett.go_limp()
	await physics_frames(20)
	check(not ph.can_stand(), "he's down (conscious %s)" % ph.is_conscious())


## By his thigh, out of reach of the horses.
func _by_his_thigh(m: NoJusticeCabin) -> void:
	var thigh := (m.kett.parts.get(&"thigh_r") as Node3D).global_position
	var away := (thigh - m.horses_near(thigh))
	away.y = 0.0
	var at := thigh + away.normalized() * 0.9
	at.y = NoJusticeHideout._ground(at.x, at.z)
	_put(at)
	await physics_frames(2)


func test_held_e_by_his_worst_wound_binds_him_down_away_from_the_horses() -> void:
	var m := await _start()
	if m == null:
		return
	await _kett_down_bleeding(m)
	check_eq(m._kett_wound(), &"thigh_r", "his worst outside bleed is the thigh, not the hand")
	await _by_his_thigh(m)
	var p := _player()
	check(NoJusticeCabin._flat(p.global_position, m.horses_near(p.global_position)) > float((m.data.get("horses", {}) as Dictionary).get("near_m", 3.0)),
			"not at the horses")
	await physics_frames(70)
	check(m._kett_wont, "he'd not last the ride")
	check(_shown_has("He'll not live to town"), "said by him, off the horses (%s)" % [shown.slice(-3)])
	Input.action_press(&"interact")
	var bound := await wait_until(func() -> bool: return m.kett_aided, 60 * 8)
	Input.action_release(&"interact")
	check(bound, "E held by his thigh bound him (%.2f ml/s; aid %.1f s; alive %s, wont %s, by %s, input %s, state %s, %.1f m from his thigh)" % [
			m.kett.physiology.total_bleed_rate(), m._kett_aid_s, m.kett.physiology.alive, m._kett_wont, m._by_kett_wound(p),
			p.input_enabled, m.state, NoJusticeCabin._flat(p.global_position, (m.kett.parts.get(&"thigh_r") as Node3D).global_position)])
	check(not m.kett_wont_last(), "and he'll last to town")
	check(p.carry == null or not p.carry.carrying(), "the hold didn't take him up")


func test_on_your_shoulder_the_screen_says_set_him_down() -> void:
	var m := await _start()
	if m == null:
		return
	await _kett_down_bleeding(m)
	await _by_his_thigh(m)
	var p := _player()
	check(p.carry.take(m.kett), "you take him up")
	await physics_frames(70)
	check(_shown_has("Set him down"), "carried: set him down (%s)" % [shown.slice(-3)])
	Input.action_press(&"interact")
	await physics_frames(60 * 6)
	Input.action_release(&"interact")
	await physics_frames(2)
	check(not m.kett_aided, "no binding with him on your shoulder")


func test_left_down_behind_he_isnt_at_the_horses() -> void:
	var m := await _start()
	if m == null:
		return
	m.kett.physiology.concussion = 600.0
	m.kett.go_limp()
	await physics_frames(20)
	var p := _player()
	var h := m.horses_near(m.kett.global_position)
	var to := h + (m.kett.global_position - h).normalized() * 1.8
	to.y = NoJusticeHideout._ground(to.x, to.z)
	check(NoJusticeCabin._flat(to, m.kett.global_position) > float((m.data.get("horses", {}) as Dictionary).get("kett_m", 8.0)), "he's well back")
	_put(to)
	await physics_frames(60 * 2)
	check_eq(m.state, &"horses", "no ride without him")
	check(_shown_has("Kett's down back there"), "bring him (%s)" % [shown.slice(-3)])


## The playtest: the card came 6 m from the shack, the line saying 12-18 m. At the horses now: by one.
func test_the_ride_card_is_at_the_horses_not_short_of_them() -> void:
	var m := await _start()
	if m == null:
		return
	check(not m.hideout.horses.is_empty(), "the gang's horses are there")
	var p := _player()
	var h := m.horses_near(p.global_position)
	var line_at := Vector3.INF
	var ln := m.horses_line()
	if ln.size() == 2:
		var a: Vector3 = ln[0]
		var b: Vector3 = ln[1]
		line_at = a.lerp(b, 0.5)
	var from := m.shack.global_position
	var dir := (h - from)
	dir.y = 0.0
	dir = dir.normalized()
	# 6 m short of the picket line (where the card came): not yet.
	var short := h - dir * 5.0
	short.y = NoJusticeHideout._ground(short.x, short.z)
	m.kett.global_position = short + Vector3.UP * 0.2
	_put(short)
	await physics_frames(30)
	check_eq(m.state, &"horses", "5 m short of the horses, no card (%.1f m from the line)" % (NoJusticeCabin._flat(short, line_at) if line_at != Vector3.INF else -1.0))
	var by := h - dir * 2.0
	by.y = NoJusticeHideout._ground(by.x, by.z)
	m.kett.global_position = by - dir * 1.0 + Vector3.UP * 0.2
	_put(by)
	var rode := await wait_until(func() -> bool: return m.state in [&"ride", &"jail"], 60 * 3)
	check(rode, "by a horse: the ride's card (%s)" % m.result())


## The playtest (#1966): Joe shot down in the fight lay 77 s, nothing said, E by his wound did nothing.
## Now: said once he's down `aid_told_after_s` and you're near (never while he's up), and E held by his
## wound binds him and brings him round; he gets up.
func test_joe_down_in_the_fight_is_said_and_e_gets_him_up() -> void:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	var p := _player()
	p.wounds.shown.connect(_on_shown)
	var m := Moment.start_named(&"no_justice_hideout", valley, null, {"set_up": true, "pace": 0.25, "no_next": true, "arrive": true}) as NoJusticeHideout
	check(m != null and not m.done, "it starts")
	if m == null:
		return
	await physics_frames(10)
	var dt := 1.0 / 60.0
	var joe := m.joe
	_put(joe.global_position + Vector3(1.0, 0.0, 0.0))
	for i in 60 * 4:
		m._joe_aid_step(p, dt)
	check(not _shown_has("Joe's down"), "Joe up: never said (%s)" % [shown.slice(-2)])
	joe.physiology._add_bleed(&"chest_cut", &"chest", 0.8, &"vein")
	joe.physiology.concussion = 600.0  # (out cold, as a ball that would have killed him leaves him)
	joe.go_limp()
	await physics_frames(5)
	for i in 60:
		m._joe_aid_step(p, dt)
	check(not _shown_has("Joe's down"), "a second down: not yet")
	for i in 120:
		m._joe_aid_step(p, dt)
	check(_shown_has("Joe's out cold"), "down a moment, you by him: said (%s)" % [shown.slice(-2)])
	var at := (joe.parts.get(m.joe_wound()) as Node3D).global_position
	_put(Vector3(at.x + 0.8, joe.global_position.y, at.z))
	await physics_frames(2)
	check(m._by_joe_wound(p) and m.claims_use(p) == (m.state == &"fight"), "by his wound (%s)" % m.joe_wound())
	Input.action_press(&"interact")
	for i in 60 * 6:
		m._joe_aid_step(p, dt)
		if m.joe_tended > 0:
			break
	Input.action_release(&"interact")
	check_eq(m.joe_tended, 1, "E held by his wound bound him")
	check(joe.physiology.is_conscious(), "brought round")
	check(_shown_has("Bound up"), "said (%s)" % [shown.slice(-2)])
	var up := await wait_until(func() -> bool: return joe.rising or not joe.limp, 60 * 6)
	check(up, "and he gets up (can stand %s)" % joe.physiology.can_stand())
