extends TestCase
## No Justice step 4 (#966; NoJusticeCabin, config/moments/no_justice_cabin.json): from the hideout's
## end, Kett barred in the shack; his bluff; kicks adding up against the bar till the door gives; his
## surrender in the corner, Joe in behind you, the knife (in his hand only), the bargain and the ask.
## The nod and the arrest (G, his walk bound to the jail's door); the shake and the revenge on the
## wound system; a small nod's "Is that yes?"; stepping between them; shooting the man who'd given
## up (the murder); Kett dead before it (outside); the hideout handing over to it.

var holder: Node
var valley: ValleyWorld
var said: Array = []  # [speaker id, text]


func before_each() -> void:
	StoryState.clear()
	said.clear()
	if not Events.spoke.is_connected(_on_spoke):
		Events.spoke.connect(_on_spoke)


func after_each() -> void:
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)
	StoryState.clear()
	var p := _player()
	if p:
		p.input_enabled = true
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _on_spoke(who: Node, text: String) -> void:
	said.append([String((who as HumanBody).person_id) if who is HumanBody else "?", text])


func _lines_of(id: String) -> Array:
	return said.filter(func(s: Array) -> bool: return s[0] == id).map(func(s: Array) -> String: return s[1])


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _put(at: Vector3, look_at := Vector3.INF) -> void:
	var p := _player()
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	if look_at != Vector3.INF:
		var to := look_at - at
		p.rotation.y = atan2(-to.x, -to.z)


func _nod(p: Player, size := 12.0, frames := 3) -> void:
	for k: float in [0.5, 1.0, 0.5, 0.0, -0.5, -1.0, -0.5, 0.0, 0.5, 1.0, 0.5, 0.0]:
		p.add_look(Vector2(0.0, -size * k - p.get_pitch_degrees()))
		await physics_frames(frames)


func _shake(p: Player) -> void:
	for k: float in [0.5, 1.0, 0.5, 0.0, -0.5, -1.0, -0.5, 0.0, 0.5, 1.0, 0.5, 0.0]:
		p.add_look(Vector2(12.0 * k, 0.0))
		await physics_frames(3)


## The valley, the cabin set up (the hideout fought and over, Kett barred in).
func _start(opts := {}) -> NoJusticeCabin:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	var o := {"set_up": true, "pace": 0.25}
	o.merge(opts, true)
	var m := Moment.start_named(&"no_justice_cabin", valley, null, o) as NoJusticeCabin
	check(m != null and not m.done, "it starts (%s)" % (m.result() if m else {}))
	return m


## Kicks at the door from just outside it till it gives (at most `most`); `side` m along the front
## from its middle (0.55: at its jamb, as the bridge's playtest kicked).
func _kick_in(m: NoJusticeCabin, most := 9, side := 0.0) -> void:
	var p := _player()
	var along := m.shack.global_basis.x * side
	var door := m.hideout._shack_door(0.0) + along
	for i in most:
		if m.door_open():
			break
		_put(m.hideout._shack_door(0.75) + along, door + Vector3.UP * 0.8)
		p.add_look(Vector2(0.0, -8.0 - p.get_pitch_degrees()))
		await physics_frames(2)
		var was := m.kicks
		# F, the kick's own key (#1868).
		Input.action_press(&"kick")
		await physics_frames(2)
		Input.action_release(&"kick")
		await wait_until(func() -> bool: return m.kicks > was or p.shove.move == &"", 90)
		await wait_until(func() -> bool: return p.shove.move == &"", 120)
		await physics_frames(20)


## In through the door to the ask: returns true once Joe's asked.
func _to_the_ask(m: NoJusticeCabin) -> bool:
	await _kick_in(m)
	check(m.door_open(), "the door's in (%s)" % m.result())
	var inside := m._local([2.1, 1.3])
	_put(inside, m.kett.global_position)
	await physics_frames(10)
	# In and aside, out of the doorway.
	_put(m._local([3.5, 2.4]), m.kett.global_position)
	var asked := await wait_until(func() -> bool: return m.state == &"ask", 60 * 40)
	check(asked, "to the ask (%s)" % m.result())
	# Facing Joe (and nowhere near between them, or on them with a gun).
	_put(m._local([3.5, 2.4]), m.joe.global_position + Vector3.UP * 1.5)
	await physics_frames(5)
	return asked


func test_the_barred_door_gives_to_kicks_and_he_surrenders_in_the_corner() -> void:
	var m := await _start()
	if m == null:
		return
	check_eq(m.state, &"barred", "Kett's barred in")
	check(m.barred() and not m.door_open(), "the door shut and barred")
	var p := _player()
	_put(m.hideout._shack_door(5.0))
	await physics_frames(10)
	check(_lines_of("kett").has("Stay out! Stay out of here, damn you!"), "his cry at the door, no gun to bluff with (#2011: %s)" % [_lines_of("kett")])
	await _kick_in(m, 1, 0.55)
	check(m.kicks == 1, "a kick at its jamb counts on the door (%s)" % m.result())
	check(not m.door_open(), "the bar holds one standing kick (%.0f J)" % m.kicked_j)
	check(_lines_of("kett").has("Go away! You ain't coming in! You hear me?"), "his second cry")
	await _kick_in(m)
	check(m.door_open() and not m.barred(), "it gives to more (%d kicks, %.0f J)" % [m.kicks, m.kicked_j])
	# (#1882: a barred batten door, ~4-6 good kicks at its latch side; these land in its middle)
	check(m.kicks >= 4 and m.kicks <= 7, "four to seven kicks (%d)" % m.kicks)
	check_eq(m.forced_by, "kick", "forced by kicks")
	_put(m._local([2.1, 1.2]), m.kett.global_position)
	await physics_frames(10)
	_put(m._local([3.5, 2.4]), m.kett.global_position)
	var gave := await wait_until(func() -> bool: return _lines_of("kett").has("I'm done! I ain't heeled! You're law, ain't you? Then take me in!"), 60 * 4)
	check(gave, "his surrender (%s)" % m.result())
	var knife := await wait_until(func() -> bool: return m.knife != null, 60 * 40)
	check(knife, "Joe's knife out (%s)" % m.result())
	check(_lines_of("kett").has("It weren't only me. Ask them. Ask any of them. Hell, they're dead, ain't they. It weren't only me."), "it weren't only me, with Joe in")
	check(m.hideout.in_shack(m.joe.global_position), "Joe's in the shack")
	check(m.joe.gun_holstered or m.joe.held_gun == null, "the knife in his hand only: his gun put up")
	check(_lines_of("joe").has("Look at me. You were at my camp."), "Joe to him")
	var asked := await wait_until(func() -> bool: return m.state == &"ask", 60 * 20)
	check(asked, "to the ask (%s)" % m.result())
	check(_lines_of("kett").has("You'll want to hear who sent me, Deputy, before that Indian opens my throat."), "the bargain")
	check(_lines_of("joe").has("Are you going to stop me?"), "Joe asks")
	check(m.hideout.in_shack(m.kett.global_position) and m.kett.pose == &"hands_up", "Kett in there, hands up (%s)" % m.result())
	var c := m._local(m.data.corner)
	check(NoJusticeCabin._flat(m.kett.global_position, c) < 1.2, "backed into the corner (%.2f m off it)" % NoJusticeCabin._flat(m.kett.global_position, c))


func test_the_nod_and_the_arrest_to_the_jail() -> void:
	var m := await _start()
	if m == null or not await _to_the_ask(m):
		return
	var p := _player()
	# The callbacks (#1060): the hat off before "Look at me.", Kett's second try with you stood still.
	check(m.hat_dropped, "Joe drops the cowboy's hat at the knife")
	check(_lines_of("kett").has("His name, Deputy, I'll give you his name. Where he's at, who he pays, all of it. Just call him off. Call him off, Deputy!"), "you didn't move: he tries again (%s)" % [_lines_of("kett")])
	await _nod(p)
	check_eq(m.answer, "nod", "you nodded (%s)" % m.result())
	check(_lines_of("joe").has("Take him. Go on. See what your badge does."), "Joe's bitter word")
	check(not _lines_of("joe").has("Go outside, Harlan."), "a nod: not sent out")
	check(m.knife == null, "the knife put away")
	check(m.kett_brain != null and m.kett_brain.mood == OutlawBrain.Mood.SURRENDERED, "Kett's given up to the law (%s)" % m.result())
	var thanks := await wait_until(func() -> bool: return _lines_of("kett").has("Bless you, Deputy. Bless you. I always did say a town wants law. I'll come quiet as a lamb."), 60 * 10)
	check(thanks, "his relief (%s)" % m.result())
	# G by him (from the room's side of the storeroom's door: #1876).
	_put(m._store_door(0.9), m.kett.global_position + Vector3.UP * 1.0)
	p.wounds._arrest(m.kett)
	await physics_frames(3)
	check(m.kett_brain.arrested_by == p, "bound (%s)" % m.result())
	# (#1876) Down to their horses with him: the lane out of the shack, then the picket line.
	var to_horses := await wait_until(func() -> bool: return m.state == &"horses", 60 * 3)
	check(to_horses, "to the horses (%s)" % m.result())
	var out := m.hideout._shack_door(6.0)
	out.y = NoJusticeHideout._ground(out.x, out.z)
	var line_at := m.horses_near(out)
	var near := line_at + (out - line_at).normalized() * 1.8  # (#1966: by a horse)
	near.y = NoJusticeHideout._ground(near.x, near.z)
	for to: Vector3 in [m._local([1.15, 4.4]), m._local([1.3, 3.0]), m._local([1.35, 1.3]), m._local([2.1, 0.35]), m._local([2.1, -0.5]), out, near]:
		for i in 200:
			var d := to - p.global_position
			d.y = 0.0
			if d.length() < 0.3 or m.state != &"horses":
				break
			var at := p.global_position + d.normalized() * minf(0.12, d.length())
			_put(Vector3(at.x, to.y, at.z), at + d.normalized() + Vector3.UP * 1.5)
			await physics_frames(3)
	var rode := await wait_until(func() -> bool: return m.state in [&"ride", &"jail"], 60 * 30)
	check(rode, "the ride back's card (%s)" % m.result())
	check_eq(StoryState.get_fact("nojustice.ending"), "arrest", "nojustice.ending")
	check_eq(StoryState.get_fact("nojustice.joe_trust"), "strained", "Joe's trust")
	check_eq(StoryState.get_fact("nojustice.camp_trust"), "waiting", "the camp's")
	var town := await wait_until(func() -> bool: return m.state == &"jail", 60 * 6)
	check(town, "in town (%s)" % m.result())
	m.data.jail["lock_needs_e"] = false  # (the E at the door has its own test: test_no_justice_nj_fixes)
	var door := m._jail_local(m.data.jail.door)
	check(NoJusticeCabin._flat(p.global_position, door) < 9.0, "before the jail's door")
	# Walk to it, Kett along behind you.
	for i in 40:
		var to := door - p.global_position
		to.y = 0.0
		if to.length() < 1.6:
			break
		_put(p.global_position + to.normalized() * 0.25, door + Vector3.UP * 1.0)
		await physics_frames(6)
	var jailed := await wait_until(func() -> bool: return StoryState.has_fact("nojustice.jail"), 60 * 20)
	check(jailed, "Kett walked to the jail and locked up (%s)" % m.result())
	check(_lines_of("kett").has("They'll not keep me, Deputy. You know that, don't you?"), "his needling on the way (%s)" % [_lines_of("kett")])
	# (#2007: his word comes once the lock-up's card is down, not under it.)
	var shut_word := await wait_until(func() -> bool: return _lines_of("kett").has("Couple of days, Deputy. That's all this is."), 60 * 10)
	check(shut_word, "a word as the cell shuts (%s)" % [_lines_of("kett")])
	var over := await wait_until(func() -> bool: return m.done, 60 * 6)
	check(over, "it ends (%s)" % m.result())
	_check_closed(m, "arrest")


## #1848: the ending closed and seen: nojustice.ending, the act over, and what's next on the screen.
func _check_closed(m: NoJusticeCabin, how: String) -> void:
	check_eq(StoryState.get_fact("nojustice.ending"), how, "nojustice.ending")
	check(m.closed and m.done, "the act closed (%s)" % m.result())
	check_eq(StoryState.get_fact("nojustice.over"), true, "nojustice.over")
	check(String((m.data.endings[how] as Dictionary).get("next", "")) != "", "what's next, for %s" % how)


func test_the_shake_and_the_revenge() -> void:
	var m := await _start()
	if m == null or not await _to_the_ask(m):
		return
	var p := _player()
	var cam_was := p.camera.global_position
	await _shake(p)
	check_eq(m.answer, "shake", "you shook your head (%s)" % m.result())
	check(_lines_of("joe").has("Go outside, Harlan."), "Joe sends you out (#1060)")
	var down := await wait_until(func() -> bool: return m.stabs > 0 and not m.kett.physiology.is_conscious(), 60 * 40)
	check(down, "Joe's knife puts him down (%s)" % m.result())
	check(m.kett.physiology.wounds > 0 and m.kett.wounds.any(func(w: Dictionary) -> bool: return w.kind in [&"stab", &"slash"]), "knife wounds on him")
	var done_said := await wait_until(func() -> bool: return _lines_of("joe").has("Get the horses."), 60 * 10)
	check(done_said, "it is done (%s)" % m.result())
	check_eq(StoryState.get_fact("nojustice.ending"), "revenge", "nojustice.ending")
	check_eq(StoryState.get_fact("nojustice.bodies"), "left", "the bodies left")
	check_eq(StoryState.get_fact("nojustice.joe_trust"), "kept", "Joe's trust")
	check(p.camera.global_position.distance_to(cam_was) < 0.3, "your view never moved in")
	check(not m.done or not m.kett.physiology.alive, "not over while he still lives")
	var over := await wait_until(func() -> bool: return m.done, 60 * 140)
	check(over, "it ends once he's gone (%s)" % m.result())
	check(not m.kett.physiology.alive, "dead of it")
	check(not m.joe_brain.held, "Joe his own man again")
	check_eq(StoryState.get_fact("nojustice.kett_saw_joe"), false, "the hat off, but Kett's dead: nobody to tell it")
	# #1848: the ride home and his word on it, in town.
	check(_lines_of("joe").has("Her mother'll ask me is it finished. I'll tell her it is."), "his word on the way home (%s)" % [_lines_of("joe")])
	_check_closed(m, "revenge")


func test_a_small_nod_is_that_a_yes() -> void:
	var m := await _start()
	if m == null or not await _to_the_ask(m):
		return
	var p := _player()
	await _nod(p, 3.0, 3)
	await physics_frames(60)
	check(_lines_of("joe").has("Is that yes?"), "Is that a yes? (%s)" % [_lines_of("joe")])
	check_eq(m.answer, "", "not an answer yet")
	check_eq(m.state, &"ask", "he waits again")
	await _nod(p)
	check_eq(m.answer, "nod", "a plain nod answers it (%s)" % m.result())


func test_stepping_between_them_stops_him() -> void:
	var m := await _start()
	if m == null or not await _to_the_ask(m):
		return
	var mid := m.joe.global_position.lerp(m.kett.global_position, 0.5)
	_put(mid, m.joe.global_position + Vector3.UP * 1.5)
	var stopped := await wait_until(func() -> bool: return m.answer != "", 60 * 3)
	check(stopped, "an answer (%s)" % m.result())
	check_eq(m.answer, "between", "stepping between them")
	check(_lines_of("joe").has("Take him. Go on. See what your badge does."), "the nod's way")
	check(m.knife == null, "the knife put away")


func test_shooting_the_man_who_gave_up() -> void:
	var m := await _start()
	if m == null or not await _to_the_ask(m):
		return
	var p := _player()
	var head := (m.kett.parts[&"chest"] as Node3D).global_position
	var bal := get_tree().get_first_node_in_group(&"ballistics") as Ballistics
	var tu: RevolverTuning = load("res://config/revolver.tres")
	var from := p.camera.global_position
	Events.shot_fired.emit(from, (head - from).normalized(), p)
	var b := bal.fire(from, (head - from).normalized(), tu.muzzle_velocity, tu.bullet_mass, tu.bullet_diameter, [p.get_rid()])
	b.shooter = p
	await wait_until(func() -> bool: return not b.alive, 60)
	await physics_frames(3)
	check(m.shot_him, "your ball in him (%s)" % m.result())
	check(_lines_of("joe").has("He had his hands up."), "Joe saw it")
	if m.kett.physiology.alive:
		m.kett.physiology._die(&"heart")  # (the ball's killing wound, made sure of)
	var over := await wait_until(func() -> bool: return m.ending != "", 60 * 2)
	check(over, "an ending (%s)" % m.result())
	check_eq(StoryState.get_fact("nojustice.ending"), "murder", "nojustice.ending")
	check_eq(StoryState.get_fact("nojustice.joe_saw"), true, "Joe saw it")
	check_eq(StoryState.get_fact("nojustice.joe_trust"), "broken", "Joe's trust")
	# #1848 (Sean: shooting him, "nothing happened"): Joe's word, the ride home, and the act closed.
	var closed := await wait_until(func() -> bool: return m.done, 60 * 30)
	check(closed, "the murder's seen through (%s)" % m.result())
	check(_lines_of("joe").has("Ride in front of me."), "Joe's word after it (%s)" % [_lines_of("joe")])
	check(_lines_of("joe").has("I'm going home this way. Don't follow me."), "and he goes home")
	_check_closed(m, "murder")


## Your ball from where you stand at `at` (the bridge's `shoot`: the shot heard, the ball flown).
func _fire_at(at: Vector3) -> Ballistics.Bullet:
	var p := _player()
	var bal := get_tree().get_first_node_in_group(&"ballistics") as Ballistics
	var tu: RevolverTuning = load("res://config/revolver.tres")
	var from := p.camera.global_position
	Events.shot_fired.emit(from, (at - from).normalized(), p)
	var b := bal.fire(from, (at - from).normalized(), tu.muzzle_velocity, tu.bullet_mass, tu.bullet_diameter, [p.get_rid()])
	b.shooter = p
	await wait_until(func() -> bool: return not b.alive, 60)
	await physics_frames(3)
	return b


## The playtest's hang (#1531): walking in between them answered first; two balls in his chest with
## his hands up; he stood on, hands up, and no ending came while he lived. Now: he takes them as a man
## does (his hands come down to it, he cries out), Joe's line, and the murder lands, him alive or not.
func test_shot_with_his_hands_up_after_an_answer_is_the_murder() -> void:
	var m := await _start()
	if m == null or not await _to_the_ask(m):
		return
	var mid := m.joe.global_position.lerp(m.kett.global_position, 0.5)
	_put(mid, m.joe.global_position + Vector3.UP * 1.5)
	await wait_until(func() -> bool: return m.answer != "", 60 * 3)
	check_eq(m.answer, "between", "answered first by stepping between (%s)" % m.result())
	_put(_clear_of_joe(m, m._local([3.5, 2.4]) - m.kett.global_position, 1.8), m.kett.global_position + Vector3.UP * 1.3)
	await physics_frames(3)
	var chest := (m.kett.parts[&"chest"] as Node3D).global_position
	await _fire_at(chest)
	check(m.shot_him, "your ball in him (%s)" % m.result())
	check_eq(m.state, &"shot", "the scene stops for it")
	check(_lines_of("joe").has("He had his hands up."), "Joe's line (%s)" % [_lines_of("joe")])
	var cried := await wait_until(func() -> bool: return _lines_of("kett").any(func(l: String) -> bool: return l in OutlawBrain.LINES[&"shot_while_surrendered"] or l.begins_with("Hhh") or l.begins_with("Nnn")), 60 * 2)
	check(cried or not m.kett.physiology.is_conscious(), "he cries out (%s)" % [_lines_of("kett")])
	var over := await wait_until(func() -> bool: return m.ending != "", 60 * 8)
	check(over, "the ending lands without waiting on his death (%s; %s)" % [m.result(), m.kett.physiology.describe()])
	check_eq(StoryState.get_fact("nojustice.ending"), "murder", "nojustice.ending")
	check_eq(StoryState.get_fact("nojustice.answer"), "between", "the first answer kept")
	check_eq(StoryState.get_fact("nojustice.joe_trust"), "broken", "Joe's trust")
	if m.kett.physiology.alive and m.kett.physiology.is_conscious() and not m.kett.limp and not m.kett.prone:
		check(m.kett.pose != &"hands_up", "on his feet, his hands down to the wound, not still up (%s)" % m.kett.pose)
	check(not _lines_of("kett").has("Bless you, Deputy. Bless you. I always did say a town wants law. I'll come quiet as a lamb."), "no blessing for a ball")
	var done := await wait_until(func() -> bool: return m.done, 60 * 20)
	check(done, "the act ends (%s)" % m.result())


## Shot, then out cold where he lies: the murder, him alive.
func test_shot_then_out_cold_is_the_murder() -> void:
	var m := await _start()
	if m == null or not await _to_the_ask(m):
		return
	var p := _player()
	_put(m.kett.global_position + (p.global_position - m.kett.global_position).normalized() * 1.8, m.kett.global_position + Vector3.UP * 1.3)
	await physics_frames(3)
	await _fire_at((m.kett.parts[&"abdomen"] as Node3D).global_position)
	check(m.shot_him, "your ball in him (%s)" % m.result())
	m.kett.go_limp()  # (out cold from it)
	m.kett.physiology.concussion = 600.0  # (seconds senseless)
	var over := await wait_until(func() -> bool: return m.ending != "", 60 * 8)
	check(over, "an ending (%s)" % m.result())
	check_eq(StoryState.get_fact("nojustice.ending"), "murder", "nojustice.ending")
	check(m.kett.physiology.alive, "alive yet: it didn't wait for his death")
	var done := await wait_until(func() -> bool: return m.done, 60 * 20)
	check(done, "the act ends (%s)" % m.result())


## A shot past him (his hat, the playtest's) is a warning: he's frightened, not grateful; no murder;
## you can still take him.
func test_a_shot_past_him_is_a_warning_not_thanked() -> void:
	var m := await _start()
	if m == null or not await _to_the_ask(m):
		return
	var mid := m.joe.global_position.lerp(m.kett.global_position, 0.5)
	_put(mid, m.joe.global_position + Vector3.UP * 1.5)
	await wait_until(func() -> bool: return m.answer != "", 60 * 3)
	var p := _player()
	var head := (m.kett.parts[&"head"] as Node3D).global_position
	_put(m.kett.global_position + (mid - m.kett.global_position).normalized() * 2.0, head)
	await physics_frames(3)
	await _fire_at(head + Vector3.UP * 0.35)
	check(m.warned, "a shot at him (%s)" % m.result())
	check(not m.shot_him, "not in him")
	await physics_frames(60 * 6)
	check(not _lines_of("kett").has("Bless you, Deputy. Bless you. I always did say a town wants law. I'll come quiet as a lamb."), "no blessing for your gun (%s)" % [_lines_of("kett")])
	check(_lines_of("kett").any(func(l: String) -> bool: return l in OutlawBrain.LINES[&"shot_while_surrendered"]), "frightened (%s)" % [_lines_of("kett")])
	check_eq(m.ending, "", "no ending for a warning")
	p.wounds._arrest(m.kett)
	var rode := await wait_until(func() -> bool: return m.ending == "arrest", 60 * 4)
	check(rode, "taken in all the same (%s)" % m.result())


## The shack's bed isn't offered while the scene's on (the playtest: "E: sleep till morning" at the
## door all through the standoff).
func test_no_sleep_offered_in_the_standoff() -> void:
	var m := await _start()
	if m == null:
		return
	await _kick_in(m)
	_put(m._local([2.1, 1.3]), m.kett.global_position)
	await wait_until(func() -> bool: return m.state != &"barred", 60 * 3)
	var p := _player()
	var bed: Node3D = null
	for n: Node in get_tree().get_nodes_in_group(&"beds"):
		if m.hideout.in_shack((n as Node3D).global_position):
			bed = n
	check(bed != null, "the shack has its bed")
	if bed == null:
		return
	var shown: Array[String] = []
	var on_shown := func(text: String) -> void: shown.append(text)
	p.wounds.shown.connect(on_shown)
	var off := bed.global_basis.z
	off.y = 0.0
	p.global_position = p.clear_spot_near(bed.global_position + off.normalized() * 1.0 - Vector3.UP * 0.5, 1.5)
	var to := bed.global_position - p.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	p.sleep._told_ago = INF
	await physics_frames(30)
	p.wounds.shown.disconnect(on_shown)
	check(p.sleep.bed_here() == bed, "at the bed (%s)" % p.sleep.bed_here())
	check(not shown.has("E: sleep till morning (saves the game)"), "not offered (%s)" % [shown])
	check(p.sleep.why_not() != "", "and E there says why not")


func test_dead_in_the_fight_is_outside() -> void:
	var m := await _start()
	if m == null:
		return
	m.kett.physiology._die(&"heart")
	var over := await wait_until(func() -> bool: return m.done, 60 * 30)
	check(over, "it ends (%s)" % m.result())
	check_eq(StoryState.get_fact("nojustice.ending"), "outside", "nojustice.ending")
	check(_lines_of("joe").has("Her mother'll ask who killed him. I'll tell her I did."), "Joe's word (%s)" % [_lines_of("joe")])
	_check_closed(m, "outside")


func test_down_outside_plays_where_he_lies() -> void:
	var m := await _start({"kett": "down_outside"})
	if m == null:
		return
	check_eq(m.state, &"down", "Kett down outside (%s)" % m.result())
	_put(m.kett.global_position + Vector3(2.0, 0.0, 0.0), m.kett.global_position)
	var gave := await wait_until(func() -> bool: return _lines_of("kett").has("I'm done! I ain't heeled! You're law, ain't you? Then take me in!"), 60 * 4)
	check(gave, "his surrender where he lies (%s)" % m.result())
	var asked := await wait_until(func() -> bool: return m.state == &"ask", 60 * 40)
	check(asked, "Joe's ask (%s)" % m.result())


func test_the_hideout_hands_over_to_the_cabin() -> void:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	var h := Moment.start_named(&"no_justice_hideout", valley, null, {"set_up": true, "arrive": true, "pace": 0.25}) as NoJusticeHideout
	for g: Dictionary in h.crew:
		(g.man as HumanBody).physiology._die(&"heart")
	h.kett.global_position = h.shack.global_transform * Vector3(h.shack.width * 0.5, h.shack.floor_top + 0.05, 2.2)
	h._holed_up()
	h._go(&"after")
	var over := await wait_until(func() -> bool: return h.done, 60 * 2)
	check(over, "the hideout's over (%s)" % h.result())
	check(h.next_act is NoJusticeCabin and not h.next_act.done, "the cabin starts from it (%s)" % (h.next_act.result() if h.next_act else {}))
	if h.next_act is NoJusticeCabin:
		check_eq((h.next_act as NoJusticeCabin).state, &"barred", "at the barred door")


func test_your_gun_on_joe_stops_him() -> void:
	var m := await _start()
	if m == null or not await _to_the_ask(m):
		return
	var p := _player()
	p.give(&"revolver")
	var w := p.revolver()
	p.select_weapon(w)
	await wait_until(func() -> bool: return p.weapon == w and w.drawn, 60 * 4)
	await physics_frames(30)
	var to := m.joe.global_position + Vector3.UP * 1.0 - p.camera.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	p.add_look(Vector2(0.0, rad_to_deg(asin(to.normalized().y)) - p.get_pitch_degrees()))
	check(CompanionBrain._gun_out(p), "your gun out (%s)" % [w])
	check(m._sights_on(p, m.joe), "on Joe")
	var stopped := await wait_until(func() -> bool: return m.answer != "", 60 * 3)
	check(stopped, "an answer (%s)" % m.result())
	check_eq(m.answer, "drew_on_joe", "your gun on Joe")
	check(_lines_of("joe").has("Take him. Go on. See what your badge does."), "the nod's way")


func test_binding_him_before_the_ask_answers_it() -> void:
	var m := await _start()
	if m == null:
		return
	await _kick_in(m)
	_put(m._local([2.1, 1.2]), m.kett.global_position)
	await physics_frames(10)
	_put(m._local([3.5, 2.4]), m.kett.global_position)
	var knife := await wait_until(func() -> bool: return m.state in [&"knife", &"ask"], 60 * 40)
	check(knife, "the knife's out (%s)" % m.result())
	var p := _player()
	_put(m.kett.global_position + (p.global_position - m.kett.global_position).normalized() * 0.9, m.kett.global_position + Vector3.UP * 1.0)
	var given := p.wounds._given_up_in_reach()
	check(given == m.kett, "G by him finds a man who's given up, not a duel (%s)" % [given])
	if given:
		p.wounds._arrest(given)
	var answered := await wait_until(func() -> bool: return m.answer != "", 60 * 2)
	check(answered and m.answer == "tied", "binding him answers Joe (%s)" % m.result())
	var arrested := await wait_until(func() -> bool: return m.ending == "arrest", 60 * 20)
	check(arrested, "the arrest (%s)" % m.result())


## Standing, walked in by the keys: up the doorstep and through the doorway (#966's playtest stopped
## dead on the threshold: the shack's floor stood higher than a step).
func test_you_walk_in_through_the_door_standing() -> void:
	var m := await _start()
	if m == null:
		return
	await _kick_in(m)
	check(m.door_open(), "the door's in")
	await physics_frames(30)
	# (#1581: on CI the whole leaf, 22 kg, came off as one frozen rubble piece propped in the doorway.
	# Since #1933 only its hold breaks: the leaf swings in on its hinges, its boards still the building's,
	# and lies open clear of the way.)
	var lf := m.door_leaf() if m._leaf == null else m._leaf
	check(lf != null and lf.members.all(func(x: StructureMember) -> bool: return is_instance_valid(x) and not x.broken and x.get_parent() == m.shack),
			"the leaf's boards still hung on the shack, none loose rubble")
	if lf != null:
		check(lf.deg >= 60.0, "swung in clear of the doorway (%.0f deg)" % lf.deg)
	var p := _player()
	_put(m.hideout._shack_door(2.0), m.hideout._shack_door(-3.0) + Vector3.UP * 1.6)
	p.add_look(Vector2(0.0, -p.get_pitch_degrees()))
	var ev := InputEventAction.new()
	ev.action = &"move_forward"
	ev.pressed = true
	ev.strength = 1.0
	Input.parse_input_event(ev)
	var inside := await wait_until(func() -> bool: return m.hideout.in_shack(p.global_position), 60 * 6)
	var up := InputEventAction.new()
	up.action = &"move_forward"
	up.pressed = false
	Input.parse_input_event(up)
	var held := []
	if not inside:
		# What holds you (#1568: CI stopped you 0.34 m short of the door line twice, where no local
		# run did): what the capsule touched, and the door's broken pieces where they lie.
		for k in p.get_slide_collision_count():
			var col := p.get_slide_collision(k)
			var n := col.get_collider() as Node
			held.append("%s at %s" % [str(n.get_path()) if n else "?", m.shack.global_transform.affine_inverse() * col.get_position()])
		for n: Node in m.shack.find_children("*", "StructureMember", true, false):
			var sm := n as StructureMember
			if String(sm.member_id).begins_with("door"):
				held.append("%s at %s" % [sm.member_id, m.shack.global_transform.affine_inverse() * sm.global_position])
	check(inside, "in, standing (%s; held by %s)" % [m.shack.global_transform.affine_inverse() * p.global_position, held])
	check(not p.is_crouching, "not crouched")


## You move while Kett bargains: he doesn't try again (cabin.bargain_table is for a man who stands
## there and lets it happen). The ending with Kett alive: he saw Joe's face (nojustice.kett_saw_joe).
func test_you_move_at_his_bargain_and_he_saw_joes_face() -> void:
	var m := await _start()
	if m == null:
		return
	await _kick_in(m)
	_put(m._local([2.1, 1.3]), m.kett.global_position)
	await physics_frames(10)
	_put(m._local([3.5, 2.4]), m.kett.global_position)
	var bargained := await wait_until(func() -> bool: return m._spoken.has("bargain"), 60 * 40)
	check(bargained, "Kett bargains (%s)" % m.result())
	_put(m._local([3.5, 3.4]), m.joe.global_position + Vector3.UP * 1.5)  # a step back
	var asked := await wait_until(func() -> bool: return m.state == &"ask", 60 * 40)
	check(asked, "to the ask (%s)" % m.result())
	check(not m._spoken.has("bargain_table"), "you moved: no second try (%s)" % [_lines_of("kett")])
	await _nod(_player())
	var p := _player()
	await wait_until(func() -> bool: return m.kett_brain != null and m.kett_brain.mood == OutlawBrain.Mood.SURRENDERED and _lines_of("kett").size() > 3, 60 * 10)
	_put(m.kett.global_position + (m.joe.global_position - m.kett.global_position).normalized() * 0.9, m.kett.global_position + Vector3.UP * 1.0)
	p.wounds._arrest(m.kett)
	await wait_until(func() -> bool: return m.ending != "", 60 * 20)
	check_eq(StoryState.get_fact("nojustice.kett_saw_joe"), true, "the hat off and Kett alive: he saw Joe (%s)" % m.result())


## A spot `r` from Kett, in the shack, whose line to his chest Joe isn't in. Main's red 6502: Joe, having
## stepped between, stood 0.6 m from you on the line from the fixed spot and took the ball (in that shard's
## order only); where he ends up after the answer is his walk's, not this test's.
func _clear_of_joe(m: NoJusticeCabin, dir: Vector3, r: float) -> Vector3:
	dir.y = 0.0
	dir = dir.normalized()
	var chest := (m.kett.parts[&"chest"] as Node3D).global_position
	var best := m.kett.global_position + dir * r
	var best_d := -1.0
	for deg: float in [0.0, 25.0, -25.0, 50.0, -50.0, 75.0, -75.0, 100.0, -100.0]:
		var at := m.kett.global_position + dir.rotated(Vector3.UP, deg_to_rad(deg)) * r
		if not m.hideout.in_shack(at):
			continue
		var eye := at + Vector3.UP * 1.5
		var joe := m.joe.global_position + Vector3.UP * 1.2
		var d := joe.distance_to(Geometry3D.get_closest_point_to_segment(joe, eye, chest))
		if d > 0.8:
			return at
		if d > best_d:
			best_d = d
			best = at
	return best


## #1848 (Sean: in with the revolver out from the fight, Joe said "Take him." from the doorway and never
## drew or asked): your gun on Kett as he gives up isn't an answer; Joe comes in, draws, and asks, and
## only then does your gun on Kett answer (the arrest's way).
func test_your_gun_on_kett_waits_for_joes_ask() -> void:
	var m := await _start()
	if m == null:
		return
	var p := _player()
	p.give(&"revolver")
	var w := p.revolver()
	p.select_weapon(w)
	await wait_until(func() -> bool: return p.weapon == w and w.drawn, 60 * 4)
	await _kick_in(m)
	check(m.door_open(), "the door's in (%s)" % m.result())
	_put(m._local([2.1, 1.3]), m.kett.global_position)
	await physics_frames(10)
	_put(m._local([3.5, 2.4]), m.kett.global_position)
	# Your gun on him, all the while.
	var asked := false
	for i in 60 * 40:
		var to := m.kett.global_position + Vector3.UP * 1.2 - p.camera.global_position
		p.rotation.y = atan2(-to.x, -to.z)
		p.add_look(Vector2(0.0, rad_to_deg(asin(to.normalized().y)) - p.get_pitch_degrees()))
		await physics_frames(1)
		if m.answer != "":
			break
		asked = asked or _lines_of("joe").has("Are you going to stop me?")
	check(asked, "Joe asked first (%s; Joe: %s)" % [m.result(), _lines_of("joe")])
	check(_lines_of("joe").has("Look at me. You were at my camp."), "his knife out first")
	check_eq(m.answer, "drew_on_kett", "then your gun on Kett answers him")
	await physics_frames(60 * 4)
	var j := m.shack.global_transform.affine_inverse() * m.joe.global_position
	check(absf(j.x - m.shack.width * 0.5) > 0.6 or j.z > 1.2, "stepped back, he's off the doorway (%.2f, %.2f)" % [j.x, j.z])


## #1865 (the playtest walked all four sides of the shack for 2.5 min): the door's prompt says where it
## is from you; off the front, it says round the front, again while you're lost, and Joe says so.
func test_the_door_prompt_says_where_the_door_is() -> void:
	var m := await _start()
	if m == null:
		return
	var p := _player()
	var shown: Array[String] = [String(p.wounds._message.text)]  # (said at the start, before this could listen)
	var log_it := func(text: String) -> void: shown.append(text)
	p.wounds.shown.connect(log_it)
	check(m.state == &"barred", "barred (%s)" % m.result())
	check(m.on_the_front(p.global_position), "set up in front of the door")
	var first := shown.filter(func(s: String) -> bool: return s.begins_with("The red shirt's barred"))
	check(not first.is_empty() and "in the middle of the north side" in first[0] and " m off" in first[0], "the first prompt says where (%s)" % [first])
	check(not first.is_empty() and "ahead of you" in first[0], "set up facing it: ahead of you (%s)" % [first])
	# Behind the shack, facing away from it: lost.
	var back := m.shack.global_transform * Vector3(m.shack.width * 0.5, 0.0, m.hideout.shack_depth + 6.0)
	back.y = NoJusticeHideout._ground(back.x, back.z)
	_put(back, back + (back - m.hideout._shack_door(0.0)))
	said.clear()
	var again := await wait_until(func() -> bool: return shown.any(func(s: String) -> bool: return s.begins_with("The door's round the front")), 60 * 10)
	p.wounds.shown.disconnect(log_it)
	check(again, "told again, from behind it: round the front (%s)" % [shown])
	check(shown.any(func(s: String) -> bool: return s.begins_with("The door's round the front") and "behind you" in s), "and that it's behind you (%s)" % [shown])
	check(_lines_of("joe").any(func(l: String) -> bool: return "front" in l), "Joe says so (%s)" % [_lines_of("joe")])
	check(m.door_tells <= int(m.data.get("door_again_most", 3)) + 1, "not over and over (%d)" % m.door_tells)
