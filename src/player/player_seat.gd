class_name PlayerSeat
extends Node
## Sitting in a kit chair (#766, No Law step 2: Harlan sat at the saloon yard's card table, unarmed,
## "sitting at a table and has no gun yet so he can't do anything at all", Sean 2026-11-09).
##
## E by a free kit chair (its seat within PlayerTuning.seat_reach, flat, and within seat_view_deg of
## your view) sits you in it: your weight on its seat (KitProp.sit, as a man's: a kick has it to
## slide out from under you), your eyes down to seat_eye_height, facing the way the chair faces.
## Sat, you look round (at most seat_turn_deg either way of the chair) but don't walk, crouch or
## jump, and no gun comes out (PlayerWounds holds your hands, `why_not` says why). E again stands
## you up, a step clear of the chair, unless something holds you there (`hold`: an act; E then
## says its reason). The chair going from under you (kicked, shot to pieces, a blast) drops you
## to the floor: down flat (the crawl) and still for seat_fall_s, then up as from a crawl.
## The player isn't a HumanBody: KitProp.sit takes any Node3D (80 kg when it has no `total_mass`),
## and its `went_loose` is what tells us the chair's gone (its `_unseat` only fells a HumanBody).
## In the group `claims_use`, so E here isn't a shove (PlayerShove._planting).

signal sat(chair: KitProp)
signal stood(chair: KitProp)
## The chair went from under you (kicked, broken, blown away): you're on the floor.
signal dumped(chair: KitProp)

var player: Player
## The chair you're in, or null.
var chair: KitProp
## Who's holding you in it (reason -> why, in plain words): E won't stand you while any is set.
var holds := {}
## A hold's way out (reason -> Callable(player) -> Variant), asked on E: a man (Node3D) E goes for, up out
## of the chair and a step at him with your hands on him; `true`, you shake it off and stand; null or
## false, it holds (#1284: No Law's night, Cody come for Earl: no beat holds you against a verb).
var breakers := {}
var _grab_at: Node3D
var _e_t := -1.0  ## E held sat with a glass (s; -1 not)
## On the floor after the chair went (s left before you can move).
var down_t := 0.0
## The last thing E did here (&"sat", &"stood", &"held", &""): for the bridge and the tests.
var last := &""
var _told := false  # "E: sit" said for the chair you're by
var _told_ago := INF  # since "E: sit" was last said (s): not again within SIT_TOLD_GAP
## "E: sit down" no oftener than this (s) (#773's playtest: it flashed five times walking past the chairs).
const SIT_TOLD_GAP := 6.0
var _near: KitProp
## The chair the hint's for, as last looked for.
var _here: KitProp
var _here_t := 0
const HERE_TICKS := 3
var _stand_soon := false
## A scene wants you up (#2001: Cody let go of your chair with Earl down; E took up the glass before you,
## the next E stood you holding it, and near Earl E went to the glass again): E's tap stands you, a glass
## before you left on the table and one in your hand set down first. Cleared once you're up.
var up_first := false
## The physics frame E last stood you or sat you (PlayerDrink doesn't take that press as well).
var e_used_frame := -1


func _ready() -> void:
	add_to_group(&"claims_use")


func seated() -> bool:
	return chair != null and is_instance_valid(chair) and chair.seated == player


## Hold him in his seat (an act: the card game's last hand, a man with a gun on you): E says `why`.
## `breaker` (optional): asked on E, the man you'd go for now instead (or null: E says `why`).
func hold(reason: StringName, why := "", breaker := Callable()) -> void:
	holds[reason] = why
	if breaker.is_valid():
		breakers[reason] = breaker


func let_go(reason: StringName) -> void:
	holds.erase(reason)
	breakers.erase(reason)


func held() -> bool:
	return not holds.is_empty()


## The kit seats within a couple of metres more than `reach` of you, looked for again once you've gone a
## metre or a quarter of a second's passed (#2145: a hundred seats in the valley, asked every tick).
const SEATS_SLACK := 2.0
const SEATS_TICKS := 15
var _by_you: Array[Node] = []
var _by_at := Vector3.INF
var _by_tick := -SEATS_TICKS


func _seats_by(reach: float) -> Array[Node]:
	var at := player.global_position
	var now := Engine.get_physics_frames()
	if now - _by_tick >= SEATS_TICKS or at.distance_squared_to(_by_at) > 1.0:
		_by_tick = now
		_by_at = at
		_by_you.clear()
		var r := reach + SEATS_SLACK
		for s: Node in player.get_tree().get_nodes_in_group(&"kit_seats"):
			var kp := s as KitProp
			if kp != null and kp.is_inside_tree() and kp.seat_position().distance_squared_to(at) < r * r:
				_by_you.append(kp)
	return _by_you


## The free kit chair you'd sit in now (by it and looking its way), or null.
func chair_here() -> KitProp:
	if player == null or not player.is_inside_tree() or player.is_crawling or player.ladder != null:
		return null
	# A man down by you, or one by the collar, has E first (PlayerCarry, #1057).
	if player.carry != null and (player.carry.carrying() or player.carry.near_man() != null):
		return null
	var t := player.tuning
	var by := _seats_by(t.seat_reach + 0.5)
	if by.is_empty():
		return null
	var c := Seating.free_chair_near(player.get_tree(), player.global_position + Vector3.UP * 0.47, t.seat_reach + 0.5, null, by)
	if c == null or String(c.kit_id).contains("bed") or String(c.kit_id).contains("cot"):
		return null  # (a bed's E is the sleep's, PlayerSleep: saloon B's plank beds took it, #1154; its iron cot, #1644)
	var to := c.seat_position() - player.global_position
	to.y = 0.0
	if to.length() > t.seat_reach or absf(c.seat_position().y - 0.47 - player.global_position.y) > 0.6:
		return null
	var fwd := player.get_forward()
	fwd.y = 0.0
	if to.length() > 0.3 and rad_to_deg(fwd.angle_to(to)) > t.seat_view_deg:
		return null
	# A barkeep before you, or a glass of yours nearer your eye's middle than the seat: E is the drink's (#1292).
	# A glass in your hand comes to the chair with you (#2206). (Asked last, only by a chair you'd sit in: this
	# runs every tick, #2145.)
	if player.drink != null and player.drink.claims_over_chair(player, c):
		return null
	if _holding_up():
		return null
	return c


## A man's hands are up to your gun: E is his pocket ("E: take what he has"), not the chair by him (played, #2272).
func _holding_up() -> bool:
	if player.drink == null or not player.drink.gun_out():
		return false
	return get_tree().get_nodes_in_group(&"claims_use").any(func(n: Node) -> bool:
		return n is ValleyFolk and (n as ValleyFolk).manners != null and (n as ValleyFolk).manners.held_up(player) != null)


## Why E wouldn't sit you in `c` now (or in any chair by you, with none), in plain words; "" if it would
## (#1678: the playtest's `sit` only ever said "no free chair by you": crawling, the chair taken, kicked
## over or broken, a man down by you all read the same).
func why_not(c: KitProp = null) -> String:
	if player == null or not player.is_inside_tree():
		return "not in the world"
	if seated():
		return "" if c == null or c == chair else "you're sat in another chair"
	if player.is_crawling:
		return "you're down on the floor"
	if player.ladder != null:
		return "you're on a ladder"
	if player.carry != null and (player.carry.carrying() or player.carry.near_man() != null):
		return "a man by you (E is for him)"
	if player.drink != null and player.drink.claims_use(player) and chair_here() == null:
		return "E is the drink's (the barkeep, or your glass nearer your eye than the chair)"
	if c == null:
		return "" if chair_here() != null else "no free chair by you"
	if not is_instance_valid(c) or c.loose:
		return "that chair's knocked over or broken"
	if c.seated != null:
		return "%s is in it" % c.seated.name
	var here := chair_here()
	if here == c:
		return ""
	if here != null:
		return "%s is nearer" % here.name
	return "not by it, or not facing it"


## E is for this: by a free chair, or sat (to stand, or to be told you can't).
func claims_use(p: Player) -> bool:
	return p == player and (seated() or down_t > 0.0 or chair_here() != null)


func _physics_process(delta: float) -> void:
	if player == null:
		return
	down_t = maxf(down_t - delta, 0.0)
	if _grab_at != null:
		var man := _grab_at
		_grab_at = null
		if is_instance_valid(man) and seated():
			_go_at(man)
	if _stand_soon and seated():
		stand()
	if chair != null and not seated():
		_lost_chair()
	# (The key's hint, looked for every third tick, 0.05 s, #2160; E itself asks `chair_here` as it's pressed.)
	_here_t -= 1
	if seated():
		_here = null
		_here_t = 0
	elif _here_t <= 0:
		_here_t = HERE_TICKS
		_here = chair_here()
	var here: KitProp = _here if is_instance_valid(_here) else null
	if here != _near:
		_near = here
		_told = false
	_told_ago += delta
	if here != null and not _told and player.wounds and player.input_enabled:
		_told = true
		if _told_ago > SIT_TOLD_GAP:
			_told_ago = 0.0
			# The key's hint, in its one slot (#2000: the line "E: sit down" stayed up 2 s under "E: take him up" by
			# a man down by the chair: two E prompts at once).
			player.wounds.hint("E: sit down" + _buy_in_words(here), 2.0)
	if player.input_enabled:
		# A glass in your hand sat (#1284): E held throws it (PlayerDrink), so the chair's E is on a tap's release;
		# one set before you, E takes it up.
		var glass := player.drink != null and player.drink.holding() and seated()
		if Input.is_action_just_pressed(&"interact"):
			if up_first and seated() and not held():
				if glass:
					player.drink.set_down()  # (on the table before you; with none there it falls: its spill and shards kept)
				_e_t = -1.0
				e_used_frame = Engine.get_physics_frames()
				use()
			elif glass:
				_e_t = 0.0
			elif not seated() and player.drink != null and player.drink.holding():
				pass  # (stood with a glass in hand: a tap by a chair sits you, on its release, PlayerDrink: E held throws, #2206)
			elif not (seated() and player.drink != null and player.drink.vessel_here() != null):
				if use() in [&"sat", &"stood"]:  # (a glass set before you sat: E takes it up, PlayerDrink)
					e_used_frame = Engine.get_physics_frames()
		elif _e_t >= 0.0 and Input.is_action_pressed(&"interact"):
			_e_t += delta
		elif _e_t >= 0.0:
			if _e_t < player.drink.throw_hold_s():
				use()
			_e_t = -1.0


## E's tap from another of its owners (PlayerDrink: a glass in your hand by a chair): `use`, and the press marked
## as the chair's.
func use_now() -> StringName:
	var did := use()
	if did in [&"sat", &"stood"]:
		e_used_frame = Engine.get_physics_frames()
	return did


## What E does here: sit in the chair you're by, or stand up out of yours.
func use() -> StringName:
	if seated():
		if held():
			for b: Callable in breakers.values():
				var out: Variant = b.call(player) if b.is_valid() else null
				if out is Node3D:
					_grab_at = out  # up and at him, on the physics tick (the room for it is a query)
					last = &"grab"
					return last
				if out is bool and out:
					holds.clear()
					breakers.clear()
					stand()
					last = &"broke_free"
					return last
			for why: String in holds.values():
				if why != "" and player.wounds:
					player.wounds.say(why, 2.0)
					break
			last = &"held"
			return last
		stand()
		return last
	# A man down by you has E first, asked now, not as last looked (PlayerCarry takes him on E's
	# release; its look a few times a second may not have seen him yet on the press).
	if player.carry != null and player.carry.man_here() != null:
		return &""
	var c := chair_here()
	if c != null and sit(c):
		return last
	return &""


## Into `c` (true if you're in it now): your weight on its seat, facing the way it faces.
func sit(c: KitProp) -> bool:
	if c == null or not is_instance_valid(c) or c.loose or (c.seated != null and c.seated != player):
		return false
	if not c.sit(player):
		return false
	chair = c
	if not c.went_loose.is_connected(_on_chair_went):
		c.went_loose.connect(_on_chair_went.bind(c))
	player.velocity = Vector3.ZERO
	player.global_position = Seating.spot(c)
	var out := c.global_basis.z
	out.y = 0.0
	if out.length() > 0.01:
		# Facing out of the chair (its +z): the player looks down his -z.
		player.rotation.y = atan2(-out.x, -out.z)
	player.sit_down()
	if player.weapon:
		player.weapon.put_away()
	last = &"sat"
	sat.emit(c)
	if player.wounds:
		# At the card table (#1678: the playtest never found how to call a cheat): G is that, sat here.
		var g := player.get_tree().get_first_node_in_group(&"card_game") as CardGame
		player.wounds.say("E: stand up · G: call a man a cheat" if g != null and g.chairs.has(c) else "E: stand up", 2.5)
	return true


## Up out of it, a step clear (behind it, or to a side with room). Asked outside the physics tick
## (the bridge, a tool) it's done on the next (where the room's looked for is a physics query).
func stand() -> void:
	if not Engine.is_in_physics_frame():
		_stand_soon = true
		return
	_stand_soon = false
	var c := chair
	if c != null and is_instance_valid(c):
		if c.went_loose.is_connected(_on_chair_went):
			c.went_loose.disconnect(_on_chair_went)
		if c.seated == player:
			c.leave()
		player.global_position = _clear_spot(c)
	chair = null
	up_first = false
	player.stand_up_from_seat()
	last = &"stood"
	stood.emit(c)


## Up out of the chair and at `man` (a hold's breaker named him): its holds shaken off, a step at him
## if there's room, facing him, and your hands on him (PlayerShove's shove: what it does is the knock's).
func _go_at(man: Node3D) -> void:
	holds.clear()
	breakers.clear()
	stand()
	var flat := man.global_position - player.global_position
	flat.y = 0.0
	if flat.length() > 0.95:
		# A step in at him: 0.65 m off him, on your side of him first, else round him (the table's corner).
		var back := -flat.normalized()
		for deg: float in [0.0, 30.0, -30.0, 60.0, -60.0, 90.0, -90.0]:
			var to := man.global_position + back.rotated(Vector3.UP, deg_to_rad(deg)) * 0.65
			to.y = player.global_position.y
			if _room_at(to):
				player.global_position = to
				break
		flat = man.global_position - player.global_position
		flat.y = 0.0
	if flat.length() > 0.05:
		player.rotation.y = atan2(-flat.x, -flat.z)
	var was := player.input_enabled
	player.input_enabled = true
	player.add_look(Vector2(0.0, -8.0 - player.get_pitch_degrees()), false)  # his chest, not over his head
	player.input_enabled = was
	if player.shove:
		player.shove.wants = &"shove"
	last = &"grab"


## The step out of a chair: looked along at this height over the seat's floor (over most chairs' backs), and a floor
## no further than this under it.
const STEP_EYE_M := 1.3
const STEP_DOWN_M := 0.6


## Where to stand clear of the chair: behind it, else to either side, else where you are.
func _clear_spot(c: KitProp) -> Vector3:
	var at := Seating.spot(c)
	var out := c.global_basis.z
	out.y = 0.0
	out = out.normalized()
	var side := out.cross(Vector3.UP)
	for off: Vector3 in [-out * 0.6, side * 0.6, -side * 0.6, -out * 0.9]:
		var p := at + off
		if _room_at(p) and _step_to(c, at, p):
			return p
	return at


## Can you step from the seat at `at` to `p`: nothing between (looked over the chair's back) and a floor under it.
## (#1879: the bench on the New Occidental's landing has the east wall at its back; "behind it" was the open air
## the other side, and E stood you out there to fall a storey.)
func _step_to(c: KitProp, at: Vector3, p: Vector3) -> bool:
	var space := World.space(player)
	var up := Vector3.UP * STEP_EYE_M
	var q := PhysicsRayQueryParameters3D.create(at + up, p + up, Layers.WORLD)
	q.exclude = [player.get_rid()]
	var hit := space.intersect_ray(q)
	if not hit.is_empty() and hit.collider != c and not c.is_ancestor_of(hit.collider):
		return false
	q.from = p + Vector3.UP * 0.5
	q.to = p - Vector3.UP * STEP_DOWN_M
	return not space.intersect_ray(q).is_empty()


func _room_at(at: Vector3) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = player.tuning.radius * 0.9
	shape.height = player.tuning.stand_height - 0.2
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis(), at + Vector3.UP * (shape.height * 0.5 + 0.1))
	q.exclude = [player.get_rid()]
	q.collision_mask = player.collision_mask
	return World.space(player).intersect_shape(q, 1).is_empty()


func _on_chair_went(c: KitProp) -> void:
	if chair == c:
		_lost_chair()


## The chair's gone from under you: down on the floor where you sat.
func _lost_chair() -> void:
	var c := chair
	if c != null and is_instance_valid(c) and c.went_loose.is_connected(_on_chair_went):
		c.went_loose.disconnect(_on_chair_went)
	chair = null
	holds.clear()
	breakers.clear()
	down_t = player.tuning.seat_fall_s
	player.dumped_from_seat()
	last = &"dumped"
	dumped.emit(c)


## Each tick sat: where the chair is (it may have slid), the view kept within the turn of it.
## True while you're in it (the walk is skipped).
func step(_delta: float) -> bool:
	if not seated():
		return false
	player.velocity = Vector3.ZERO
	player.global_position = Seating.spot(chair)
	clamp_turn()
	return true


## The view kept within seat_turn_deg of the way the chair faces (the Player calls it on each look).
func clamp_turn() -> void:
	if not seated():
		return
	var out := chair.global_basis.z
	out.y = 0.0
	if out.length() < 0.01:
		return
	var face := atan2(-out.x, -out.z)
	var off := wrapf(player.rotation.y - face, -PI, PI)
	var most := deg_to_rad(player.tuning.seat_turn_deg)
	if absf(off) > most:
		player.rotation.y = face + clampf(off, -most, most)


func report() -> Dictionary:
	return {"seated": seated(), "chair": String(chair.name) if seated() else "", "held": holds.keys().map(func(k: StringName) -> String: return String(k)),
			"down_s": snappedf(down_t, 0.01), "last": String(last), "by_chair": String(chair_here().name) if chair_here() else ""}


## A card table's chair: what sitting in will cost, said before it's paid (#1944): " (buy in: $1.00)".
func _buy_in_words(c: Node) -> String:
	if not is_inside_tree():
		return ""
	for n: Node in get_tree().get_nodes_in_group(&"card_game"):
		var g := n as CardGame
		if g != null and g.chairs.has(c):
			var cents := g.buy_in_cents(player)
			return " (buy in: %s)" % PlayerPurse.money(cents) if cents > 0 else ""
	return ""
