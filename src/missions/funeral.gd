class_name Funeral
extends Act
## No Law, beat 6: the sheriff's funeral (#868; data config/moments/funeral.json, its _doc has the
## whole scene; the lines are docs/scripts/no_law.json's scene `funeral`). Quiet, not a set piece:
## the town gathered at the grave on the cemetery hill, heads bowed, the preacher's words, the box
## lowered, the Baron's offer to the widow and her refusal, his word to you, her thanks, and the
## town walking back to work. It plays whether you're there or not: nolaw.funeral = attended,
## distance or missed, by where you stood while it was said.
##
## Every mourner is a townsman in his own right (a CivilianBrain at a post by the grave, `mourn`
## his pose there), so a shot or a fire is his to mind as anywhere, and walking back to work is his
## brain's. They're ValleyFolk's men: the day folk sent up from their posts (`day`), the night's men
## borrowed while they're out of town (`borrow`), the scene's own (`take`: built with the folk);
## none is built in play. The box, the grave and the headboards are plain blocks (stand-ins).

const ATTENDED := "attended"
const DISTANCE := "distance"
const MISSED := "missed"
## The beats said to you, only if you came and stood near.
const TO_YOU := ["baron_you", "baron_spring", "foreman", "you_came", "doc_tomorrow"]
## The Baron's to the widow: said only with her there (`listener_here`).
const TO_HER := ["offer", "baron_pardon"]

var folk: ValleyFolk
var grave: Vector3
## id -> HumanBody, how he came (take, borrow, day) and, for the day folk, the post he left.
var men := {}
var how := {}
var _old_post := {}
var _leaving := {}  # id -> seconds since he turned to go
var _go_at := {}  # id -> when he turns to go (one by one)
var _stays := {}
var coffin: Node3D
## The sheriff's coffin carried up from the undertaker's showroom (#1744, CoffinStock); null where
## there's no undertaker's (the old street): a plain box stands by the grave.
var carry: CoffinCarry
var _clock_n: DayCycle
var boards: Array[Node3D] = []
var open_grave: Node3D
var earth: Node3D
var filled: Node3D
var _made: Array[Node] = []
var near_s := 0.0
var far_s := 0.0
var outcome := ""
var broken := false
var offer_heard := false
var heard: Array = []  # the beats you heard
var state_t := 0.0
var _beats: Array = []
var _beat := 0
var _next_t := 0.0
var _counting := false
var _lower := -1.0
var _walk: Array = []  # [id, to, give up at]
var _foreman_look := 0.0
var _stay_t := 0.0
var _called := false
## A mourner not to be had when it began (indoors on his book): noted once, tried again while they gather.
var _no_show := {}
## When the service's hour came (state_t), for `gather_s`.
var _gather_t := 0.0
## A mourner walking out of the building he's in to the street (#2016: the widow at Doc's bedside on
## Day 3's Continue; the town's ways don't reach inside its rooms): id -> the points left (world).
var _out_of: Dictionary = {}
var _lane := PackedVector3Array()
## The Baron's offer not made (the widow not at the grave): her refusal isn't said either.
var _no_offer := false
var _waited_widow := false


func begin() -> void:
	folk = street.get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk if street else null
	if folk == null:
		_note("no folk")
		_finish(&"no_town")
		return
	folk.funeral = self
	if opts.get("set_up", false):
		_set_up()
	# The doctor's sick room cleared: his body's in the box now.
	var last := folk.sheriff_scene as SheriffDies
	if last != null and is_instance_valid(last):
		last.hand_over()
	var g: Array = data.get("grave", [-104.0, -197.0])
	grave = Vector3(float(g[0]), 0.0, float(g[1]))
	grave.y = folk.ground(grave.x, grave.z)
	_add_ways()
	_make_place()
	if opts.get("over", false):
		# The clock went past it unseen: buried without you (in his coffin from the shop).
		if carry:
			carry.put_down(street, _day(), _hour())
			coffin = carry.coffin
		_fill()
		outcome = MISSED
		fact("nolaw.funeral", MISSED)
		_finish(&"done")
		return
	Events.shot_fired.connect(_on_shot)
	_gather()
	claim_cast(men.values())
	_go(&"gather")


func _go(s: StringName) -> void:
	state = s
	state_t = 0.0
	_note("-> %s" % s)


func _pace() -> float:
	return clampf(float(opts.get("pace", 1.0)), 0.05, 4.0)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## A spot [east, south] of the grave's middle, on the ground (`up` over it).
func spot(xz: Array, up := 0.0) -> Vector3:
	var x := grave.x + float(xz[0])
	var z := grave.z + float(xz[1])
	return Vector3(x, folk.ground(x, z) + up, z)


# --- Setting it up ------------------------------------------------------------------------------

## `-- --mission=funeral` / the bridge's set_up: the sheriff died yesterday, you his deputy with his
## revolver, the clock at the funeral's hour, you on Church Lane below the church.
func _set_up() -> void:
	var c := clock()
	if c:
		c.day = maxi(c.day, 2)
		c.set_time(float(opts.get("hour", data.get("hour", 10.0))))
	var before := {"nolaw.murder": "done", "nolaw.morning": true, "nolaw.earl": "undertaker", "nolaw.accepted": "nod",
			"nolaw.deputy": true, "nolaw.revolver": "given", "nolaw.sheriff": "dead", "nolaw.acting": "doctor"}
	for k: String in before:
		if not StoryState.has_fact(k):
			StoryState.set_fact(k, before[k], (c.day - 1) if c else 1, 9.0)
	var p := player()
	if p:
		var s: Array = (data.get("you_start", {}) as Dictionary).get("at", [-64.0, -131.0])
		var at := Vector3(float(s[0]), folk.ground(float(s[0]), float(s[1])) + 0.1, float(s[1]))
		var g: Array = data.get("grave", [-104.0, -197.0])
		p.global_position = at
		p.velocity = Vector3.ZERO
		p.rotation.y = atan2(-(float(g[0]) - at.x), -(float(g[1]) - at.z))


## Church Lane and the graveside in the folk's places, once: the town's way up and back.
func _add_ways() -> void:
	var places := folk.places
	if places == null or places.has(&"funeral_lane_0"):
		return
	var town_names := places.points.keys()
	var prev := &""
	var i := 0
	for xz: Array in (data.get("lane", {}) as Dictionary).get("line", []):
		var at := Vector3(float(xz[0]), folk.ground(float(xz[0]), float(xz[1])) + 0.05, float(xz[1]))
		var n := StringName("funeral_lane_%d" % i)
		var links: Array = []
		if prev != &"":
			links.append(prev)
		else:
			var best := &""
			var best_d := INF
			for t: StringName in town_names:
				var d := (places.at(t) as Vector3).distance_to(at)
				if d < best_d:
					best_d = d
					best = t
			if best != &"":
				links.append(best)
		places.add(n, at, links)
		prev = n
		i += 1
	# Through the yard's own gate (#2003: the lane's foot is 8 m east of it, outside the south fence; three
	# mourners leaving the grave stood pressed to the pickets at z -186.2 for two minutes): a point
	# outside the gate and one inside it, from the Cemetery's own numbers (config/cemetery.json).
	var yard := folk.get_tree().root.find_child("Cemetery", true, false) as Cemetery if folk.is_inside_tree() else null
	if yard != null and prev != &"":
		var c: Dictionary = yard.cfg if not yard.cfg.is_empty() else Cemetery.load_config()
		var gx := yard.global_position.x + float((c.get("gate", {}) as Dictionary).get("centre", 0.0))
		var hz := float((c.get("half", [0.0, 0.0]) as Array)[1])
		for g: Array in [[&"funeral_gate_out", 1.5], [&"funeral_gate_in", -2.0]]:
			var gz := yard.global_position.z + hz + float(g[1])
			places.add(g[0], Vector3(gx, folk.ground(gx, gz) + 0.05, gz), [prev])
			prev = g[0]
	if prev != &"":
		places.add(&"funeral_grave", spot([0.0, 5.0], 0.05), [prev])


## Where a man leaving goes: down the lane to its foot behind town (the lane's `out` point).
func _way_out() -> Vector3:
	var n := StringName("funeral_lane_%d" % int((data.get("lane", {}) as Dictionary).get("out", 0)))
	return folk.places.at(n) if folk.places and folk.places.has(n) else spot([2.0, 30.0])


# --- The place: plain blocks (stand-ins) -----------------------------------------------------------

func _block(n: String, size: Vector3, at: Vector3, colour: Color, solid := true) -> Node3D:
	var body := _block_on(street, n, size, at, colour, solid)
	_made.append(body)
	return body


static func _block_on(on: Node3D, n: String, size: Vector3, at: Vector3, colour: Color, solid := true) -> Node3D:
	var body: Node3D = StaticBody3D.new() if solid else Node3D.new()
	body.name = n
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 1.0
	box.material = mat
	mesh.mesh = box
	body.add_child(mesh)
	if solid:
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		shape.shape = bs
		body.add_child(shape)
	on.add_child(body)
	body.global_position = at + Vector3.UP * size.y * 0.5
	return body


## The sheriff's grave is the one dug ahead (Burial's own aren't).
func _digs_ahead() -> bool:
	return true


## The hole and the earth from it at its head, at `g`: [the hole, the earth].
static func dig(on: Node3D, f: ValleyFolk, g: Vector3) -> Array:
	var hole := _block_on(on, "OpenGrave", Vector3(2.3, 0.02, 0.95), g, Color(0.05, 0.04, 0.035), false)
	hole.add_child(GraveDressing.rim(Vector2(2.3, 0.95)))  # (art's, #2163: the hole's lip of thrown earth)
	var at := Vector3(g.x - 2.3, f.ground(g.x - 2.3, g.z - 0.1), g.z - 0.1)
	var heaped := _block_on(on, "GraveEarth", Vector3(1.5, 0.28, 2.3), at, Color(0.33, 0.25, 0.18))
	# Drawn as a heap of earth with the gravedigger's spade stood in it (art's GraveDressing, #2163: the
	# stand-in was stacked boxes); the box above is its body only.
	(heaped.get_child(0) as MeshInstance3D).visible = false
	var heap := GraveDressing.heap(Vector3(1.7, 0.62, 2.7))
	heaped.add_child(heap)
	heap.position = Vector3(0.0, -0.14, 0.0)
	var spade := GraveDressing.spade()
	heaped.add_child(spade)
	spade.position = Vector3(0.42, 0.13, 0.55)
	spade.rotation = Vector3(deg_to_rad(7.0), deg_to_rad(64.0), deg_to_rad(-9.0))
	return [hole, heaped]


func _make_place() -> void:
	var wood := Color(0.74, 0.62, 0.42)
	var old_wood := Color(0.42, 0.38, 0.33)
	var dirt := Color(0.33, 0.25, 0.18)
	# The graves already here: a low mound and a headboard each.
	var i := 0
	# (The valley's cemetery lays these itself since #1142, real crosses and headboards at the same places:
	# the stand-in blocks only where there's no Cemetery, the old street.)
	var real_graves := street.get_tree().root.find_child("Cemetery", true, false) != null
	for xz: Array in ([] if real_graves else data.get("old_graves", [])):
		_block("OldGrave%d" % i, Vector3(1.9, 0.18, 0.75), spot(xz), dirt.lightened(0.08), false)
		_block("OldHeadboard%d" % i, Vector3(0.05, 0.75 + 0.1 * float(i % 3), 0.42), spot([float(xz[0]) - 1.1, float(xz[1])]), old_wood)
		i += 1
	# His: the hole (a dark patch: the ground isn't dug), the earth from it at its head, the box on
	# two boards across it.
	# (Dug before anyone's up, #1879: FolkDayBook has it there from the morning's start, `dig`.)
	var dug: Array = folk.grave_dug if _digs_ahead() else []
	if dug.size() == 2 and is_instance_valid(dug[0]) and is_instance_valid(dug[1]):
		_made.append_array(dug)
	else:
		dug = dig(street, folk, grave)
		_made.append_array(dug)
	if _digs_ahead():
		folk.grave_dug = []
	open_grave = dug[0]
	earth = dug[1]
	for bx: float in [-0.7, 0.7]:
		boards.append(_block("GraveBoard", Vector3(0.18, 0.04, 1.5), spot([bx, 0.0], 0.02), old_wood, false))
	carry = _carry_for()
	if carry == null:
		coffin = _block("PineBox", Vector3(1.95, 0.4, 0.6), spot([0.0, 0.0], 0.06), wood)
	# After: the earth back over him and a new board.
	filled = Node3D.new()
	filled.name = "SheriffsGrave"
	street.add_child(filled)
	_made.append(filled)
	var mound := _block("Mound", Vector3(2.2, 0.3, 0.95), spot([0.0, 0.0]), dirt, false)
	var board := _block("Headboard", Vector3(0.05, 0.95, 0.48), spot([-1.3, 0.0]), wood)
	for n: Node3D in [mound, board]:
		n.reparent(filled)
	filled.visible = false
	(board as StaticBody3D).process_mode = Node.PROCESS_MODE_DISABLED


## Buried: the box and the hole gone, the mound and his headboard.
func _fill() -> void:
	var gone: Array = [coffin, open_grave, earth]
	gone.append_array(boards)
	for n: Node3D in gone:
		if n != null and is_instance_valid(n):
			n.visible = false
			n.process_mode = Node.PROCESS_MODE_DISABLED
	if filled and is_instance_valid(filled):
		filled.visible = true
		for c: Node in filled.get_children():
			c.process_mode = Node.PROCESS_MODE_INHERIT
	_note("the grave's filled")


# --- The mourners ---------------------------------------------------------------------------------

func _gather() -> void:
	var look := grave + Vector3.UP * 0.3
	for m: Dictionary in data.get("mourners", []):
		var id := StringName(m.id)
		if men.has(id):
			continue  # (#1526: tried again while they gather, for a man indoors on his book when it began)
		var at := spot(m.spot, 0.05)
		var kind := String(m.get("how", "take"))
		var man: HumanBody = null
		var brain: CivilianBrain = null
		# (#1167: with errand rounds and the saloon open by day, a day man may be indoors on a leg, borrowed
		# from behind his door, and a night man out on his own hours, taken off his day as the doctor is.)
		var out_now: bool = folk.folk_man(id) != null and folk.state.get(id) in [&"in", &"coming"]
		if kind == "day" and not out_now and folk.state.get(id, &"out") == &"out":
			kind = "borrow"
		elif kind == "borrow" and out_now:
			kind = "take"
		if kind == "day":
			man = folk.folk_man(id)
			if man == null or not man.physiology.is_conscious() or not folk.state.get(id) in [&"in", &"coming"]:
				continue
			brain = man.get_node_or_null(^"Brain") as CivilianBrain
			if brain == null:
				continue
			_old_post[id] = [brain.post, brain.faces]
			folk.state[id] = &"act"
			if folk._you_see(man.global_position, 80.0):
				# You'd see him vanish: he walks up, with a word as he goes.
				if not _called:
					_called = true
					_say(man, line("its_time"), 8.0)
			elif not _bears(id) and not _spot_seen(at):
				man.global_position = at  # (#1526: only where you see neither him go nor him come)
		else:
			# Into the world at his own door and up the lane on foot (#1526: nine mourners popped in at the
			# grave at 10:00); at his spot only when you can't see it.
			var from := at if not _spot_seen(at) else _door_of(id, at)
			if _bears(id):
				from = carry.door if not folk._you_see(carry.door, 120.0) else _door_of(id, at)  # (#1744: he's to fetch it)
			man = folk.folk_man(id)
			if man == null:
				man = folk.take(id, from, look) if kind == "take" else folk.borrow(id, from, look)
				if man == null and kind == "borrow":
					# (#1994: a day man gone indoors on his book was freed as he went in, so he isn't
					# waiting to be borrowed: made again at his door, as `seize` does. The undertaker at
					# his shop at 14:00 never came to bear his own burials' box.)
					man = folk.seize(id, from, look)
			elif folk.state.get(id) == &"act":
				# The last scene's (his wife, the doctor), still in the world: he walks up from there,
				# or he's here now if you'd see neither.
				if not _spot_seen(at) and not folk._you_see(man.global_position, 80.0):
					man.global_position = at
			elif kind == "take":
				var was := man.global_position
				man = folk.take(id, at, look)  # a day man in town (the doctor, #1095): off his day for it
				if man != null and (_spot_seen(at) or folk._you_see(was, 80.0)):
					man.global_position = was  # (#1526: he walks up from where he was)
			else:
				continue  # in town on his own hours: left be
			if man == null:
				if not _no_show.has(id):
					_no_show[id] = true
					_note("no %s" % id)
				continue
			man.set_pose(&"stand")
			brain = man.get_node_or_null(^"Brain") as CivilianBrain
			if brain == null:
				brain = CivilianBrain.new()
				brain.name = "Brain"
				brain.places = folk.places
				brain.fights_fire = false
				man.add_child(brain)
				man.move_child(brain, 0)
		brain.go_to(at, look)
		var out := way_out_of(man)
		if not out.is_empty():
			_out_of[id] = out
			brain.go_to(out[0], out[1] if out.size() > 1 else at)
		brain.rest_pose = StringName(m.get("pose", "mourn"))
		_hat(man, false)
		men[id] = man
		how[id] = kind
		if m.get("stays", false):
			_stays[id] = true
	_note("gathered: %d" % men.size())


## Where a man comes out to walk up (#1526): his home's door (an act's man, his `from`), else his spot.
func _door_of(id: StringName, at: Vector3) -> Vector3:
	var p := folk._person(id)
	var place := FolkRoster.home_of(p)
	if p.is_empty() or place == &"" or not folk.places.has(place):
		return at
	return folk.door(place, p)


## The sheriff's coffin from the undertaker's stock (#1744): the one claimed for him (CoffinStock), its
## bearers (`bearers`: the undertaker and his help) to fetch it from the shop's door on the morning and
## carry it up here. Null where there's no shop or nothing left in it (a plain box then).
func _carry_for() -> CoffinCarry:
	var shop := CoffinStock.shop(street.get_tree())
	if shop == null or CoffinStock.claim("sheriff", _day(), _hour()) == "":
		return null
	if CoffinStock.prop(shop, CoffinStock.coffin_of("sheriff")) == null:
		return null
	var c := CoffinCarry.new()
	c.folk = folk
	c.shop = shop
	var b: Array = data.get("bearers", ["undertaker", "townsman"])
	c.door = _door_of(StringName(b[0]), grave)
	c.near = spot(data.get("carry_to", [2.0, 1.0]), 0.05)
	for xz: Array in (data.get("lane", {}) as Dictionary).get("line", []):
		c.way.append(Vector3(float(xz[0]), folk.ground(float(xz[0]), float(xz[1])), float(xz[1])))
	c.rest = Transform3D(Basis.IDENTITY, spot([0.0, 0.0], 0.06))
	return c


## One of the coffin's bearers, while it's still being carried.
func _bears(id: StringName) -> bool:
	return carry != null and not carry.done() and StringName(id) in (data.get("bearers", []) as Array).map(func(x: String) -> StringName: return StringName(x))


func _carry_step(delta: float) -> void:
	if carry == null or carry.done():
		return
	var b: Array = data.get("bearers", ["undertaker", "townsman"])
	carry.lead = man(StringName(b[0]))
	carry.help = man(StringName(b[1]))
	if _clock_n == null or not is_instance_valid(_clock_n):
		_clock_n = clock()  # (once: Act.clock looks it up through the tree)
	var p := player()
	carry.you = p.global_position if p else Vector3.INF
	carry.step(street, delta, _clock_n.day if _clock_n else 1, _clock_n.time_of_day if _clock_n else -1.0, not _spot_seen(grave))
	if carry.coffin != null:
		coffin = carry.coffin
	if carry.done():
		_carried()


## Set down: the bearers are mourners again, off to their places by the grave.
func _carried() -> void:
	coffin = carry.coffin
	_note("the coffin's on its boards (%s)" % CoffinStock.coffin_of(carry.dead))
	for id: String in data.get("bearers", []):
		var br := _brain(StringName(id))
		if br:
			br.walk_speed = CivilianBrain.WALK
			br.go_to(spot(_spot_xz(StringName(id)), 0.05), grave + Vector3.UP * 0.3)
			br.rest_pose = &"mourn"


func _day() -> int:
	var c := clock()
	return c.day if c else 1


func _hour() -> float:
	var c := clock()
	return c.time_of_day if c else -1.0


## Could you see this spot by the grave: near enough (`seen_m`) with the hill not between, or in front
## of you within it.
func _spot_seen(at: Vector3) -> bool:
	var p := player()
	if p == null:
		return false
	var d := _flat(p.global_position, at)
	return d < float(data.get("seen_m", 90.0)) and (_in_sight(p.global_position) or folk._you_see(at, float(data.get("seen_m", 90.0))))


## While they gather (#1526): a man still on his way, out of your view and his spot out of it too, is
## at his spot (nobody sees him arrive); else he walks on.
func _arrive_step() -> void:
	_out_step()
	for id: StringName in men:
		var m := man(id)
		if m == null or not m.is_inside_tree() or how.get(id) == "day" and folk.state.get(id) != &"act" or _bears(id):
			continue
		var at := spot(_spot_xz(id), 0.05)
		if _flat(m.global_position, at) < float(data.get("placed_m", 25.0)):
			continue
		if folk._you_see(m.global_position, 120.0):
			continue
		if _spot_seen(at):
			_on_up(id, m)
			continue
		m.global_position = at
		_out_of.erase(id)
		var br := m.get_node_or_null(^"Brain") as CivilianBrain
		if br:
			br.go_to(at, grave + Vector3.UP * 0.3)


## You stood at the grave, a man on his way out of your sight and well off: he's on up the lane, as far as you still
## wouldn't see him, and walks the rest before you (#1879: the widow and the preacher came up from the far end of town
## while the town stood waiting, most of an hour past ten). Looked for once a second, one man a tick.
func _on_up(id: StringName, m: HumanBody) -> void:
	var p := player()
	if p == null or _out_of.has(id) or (Engine.get_physics_frames() + men.keys().find(id) * 5) % 30 != 0:
		return
	if _lane.is_empty():
		for xz: Array in (data.get("lane", {}) as Dictionary).get("line", []):
			_lane.append(Vector3(float(xz[0]), folk.ground(float(xz[0]), float(xz[1])), float(xz[1])))
	# (At the lane's own points, where the town's ways take him up from: put between two he'd walk back to one first.)
	var on := CoffinCarry.further_on(folk, _lane, m.global_position, p.global_position, 1000.0)
	var br := _brain(id)
	if on.is_empty() or br == null:
		return
	# In a string up the lane: not till the last one there has walked on a few steps, never one in another.
	for o: Variant in men.values():
		if is_instance_valid(o) and o != m and _flat((o as HumanBody).global_position, on[0]) < 2.0:
			return
	m.global_position = on[0]
	br.go_to(spot(_spot_xz(id), 0.05), grave + Vector3.UP * 0.3)


## A man walking out of a building (`_out_of`): point by point to its street door, then up to his spot.
func _out_step() -> void:
	for id: StringName in _out_of.keys():
		var m := man(id)
		var br := _brain(id)
		var pts: Array = _out_of[id]
		if m == null or br == null or pts.is_empty():
			_out_of.erase(id)
			continue
		if _flat(m.global_position, pts[0]) > 0.35:
			continue
		pts.pop_front()
		if pts.is_empty():
			_out_of.erase(id)
			br.go_to(spot(_spot_xz(id), 0.05), grave + Vector3.UP * 0.3)
		else:
			br.go_to(pts[0], pts[1] if pts.size() > 1 else pts[0])


## His way out to the street from the room he's in (world points), from `ways_out`: a building's rooms
## each with its points in the building's own space, the last outside its street door. Empty if he's in
## none of them.
func way_out_of(m: HumanBody) -> Array:
	var bs: Variant = street.get(&"buildings") if street else null
	if not bs is Dictionary:
		return []
	for key: String in (data.get("ways_out", {}) as Dictionary):
		if key.begins_with("_"):
			continue
		var b := (bs as Dictionary).get(key) as Node3D
		if b == null or not "spec" in b:
			continue
		var lp := b.global_transform.affine_inverse() * m.global_position
		var ways: Dictionary = data.ways_out[key]
		for room: Dictionary in (b.get(&"spec") as Dictionary).get("rooms", []):
			var r: Array = room.get("rect", [])
			if r.size() < 4 or not ways.has(String(room.id)) or String(room.get("level", "ground")) != "ground":
				continue
			if lp.x < float(r[0]) or lp.x > float(r[2]) or lp.z < float(r[1]) or lp.z > float(r[3]) or absf(lp.y - 0.95) > 1.2:
				continue
			# In steps under 1.2 m: a brain asks the town's ways for a post farther than 1.5 m off
			# (CivilianBrain._far_from_post), and they don't reach in here.
			var out: Array = []
			var was := Vector3(lp.x, 0.95, lp.z)
			for xz: Array in ways[String(room.id)]:
				var q := Vector3(float(xz[0]), 0.95, float(xz[1]))
				var n := ceili(was.distance_to(q) / 1.2)
				for k in range(1, n + 1):
					out.append(b.global_transform * was.lerp(q, float(k) / float(n)))
				was = q
			return out
	return []


## The ones who stay by the grave (`stays`: the widow, the doctor, the preacher) at their places.
func _stayers_there() -> bool:
	for id: StringName in _stays:
		var m := man(id)
		if m != null and _flat(m.global_position, spot(_spot_xz(id))) > 2.0:
			return false
	return true


func _spot_xz(id: StringName) -> Array:
	for m: Dictionary in data.get("mourners", []):
		if StringName(m.id) == id:
			return m.spot
	return [0.0, 0.0]


## The service's hour (`hours`' first) come on the clock: gathered men wait for it (#1526: they set out
## `gather_h` before it).
func _hour_come() -> bool:
	if not opts.get("wait_hour", false):
		return true  # (started at its hour, or by hand)
	var hs: Array = data.get("hours", [10.0, 11.5])
	return folk.hour() >= float(hs[0]) - 0.001


## His hat off at the grave (hidden: there's no hat in the hand yet), and on again as he goes.
static func _hat(m: HumanBody, on: bool) -> void:
	for piece: MeshInstance3D in m._hat_pieces():
		piece.visible = on
	m.bare_head(not on)  # his hair and scalp show without it (a MetaHuman's)


func man(id: StringName) -> HumanBody:
	var m: HumanBody = men.get(id)
	return m if m != null and is_instance_valid(m) else null


func _brain(id: StringName) -> CivilianBrain:
	var m := man(id)
	return m.get_node_or_null(^"Brain") as CivilianBrain if m else null


## He turns for home: the day folk back to their posts, the rest down the lane and out.
func _leave(id: StringName) -> void:
	if _leaving.has(id):
		return
	var brain := _brain(id)
	if brain == null:
		return
	brain.rest_pose = &"stand"
	_hat(man(id), true)
	if how.get(id) == "day":
		var old: Array = _old_post.get(id, [])
		if old.size() == 2:
			brain.go_to(old[0], old[1])
		if folk.state.get(id) == &"act":
			folk.state[id] = &"coming"
		men.erase(id)
		return
	brain.go_to(_way_out())
	_leaving[id] = 0.0


## Out of the world, back to wait with the folk (not freed: his own hours come round again).
func _put_away(id: StringName) -> void:
	var m := man(id)
	men.erase(id)
	_leaving.erase(id)
	if m == null or how.get(id) == "day":
		return
	_hat(m, true)
	if folk.state.get(id) == &"act":
		folk.give_back(id)


# --- The tick -------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	t += delta
	state_t += delta
	card_step(delta)
	var p := player()
	_leaving_step(p, delta)
	if _lower >= 0.0:
		_lower_step(delta)
	if done:
		_stay_step(p, delta)
		_fill_step(p)
		return
	if p == null:
		return
	if _counting:
		_count(p, delta)
	_foreman_step(delta)
	_carry_step(delta)
	match state:
		&"gather":
			if fmod(state_t, 2.0) < get_physics_process_delta_time() and state_t > 1.0:
				_gather()  # (who wasn't out when it began: his day brings him out, or the clock)
				claim_cast(men.values())
			_arrive_step()
			if not _hour_come():
				_gather_t = state_t
				return
			var near := _flat(p.global_position, grave) < float(data.get("start_m", 16.0))
			var waited := state_t - _gather_t
			# (Not without the widow, the preacher and the doctor at the grave, #1526: walking up, they're
			# waited for, `gather_s` at most.)
			var ready := waited > float(data.get("gather_s", 150.0)) * _pace() or _stayers_there()
			# (#2016: nor without his widow while she's on her way up: Day 3 slept through, her walk from
			# Doc's took the town's long way round; waited for `widow_wait_s` at most.)
			# Only with you there to hear it (missed or watched from the lane, nobody waits on her); her
			# walk isn't paced.
			if ready and near and _widow_coming() and waited <= float(data.get("widow_wait_s", 360.0)):
				ready = false
				if not _waited_widow:
					_waited_widow = true
					_note("waiting for the widow")
			# (Nor without him: the coffin on its boards; waited for as long as the rest, then it's there.)
			# (#1879: on their shoulders and on the way, as long as she is: it isn't there out of the air.)
			if carry and not carry.done():
				if waited <= (float(data.get("widow_wait_s", 360.0)) if near and carry.borne else float(data.get("gather_s", 150.0)) * _pace()):
					ready = false
				elif ready and (near or waited > float(data.get("gather_s", 150.0)) * _pace()):
					carry.put_down(street, _day(), _hour())
					_carried()
			if state_t > float(data.get("gather_min_s", 6.0)) * _pace() and ready and (near or waited > float(data.get("gather_s", 150.0)) * _pace()):
				_beats = _service_beats()
				_beat = 0
				_next_t = t + 1.5 * _pace()
				_counting = true
				_go(&"service")
		&"service":
			_service_step(p)
		&"broken":
			if state_t > 5.0:
				_tally()
				_end()


## The service's beats in order ([kind, what]: say a line, walk a man, do a thing); Burial has its own.
func _service_beats() -> Array:
	return [["say", "prayer"], ["do", "lower"], ["say", "commit"], ["do", "lowered"], ["say", "amen"], ["say", "town_1"], ["say", "town_2"], ["walk", "baron"],
			["say", "offer"], ["say", "refuse"], ["say", "baron_pardon"], ["do", "tally"], ["do", "baron_out"], ["say", "baron_you"],
			["say", "baron_spring"], ["say", "foreman"], ["do", "baron_gone"], ["say", "you_came"], ["say", "doc_tomorrow"], ["do", "to_grave"], ["do", "end"]]


## Where you stood while it was said: near the grave, or off where they could see you.
func _count(p: Player, delta: float) -> void:
	var d := _flat(p.global_position, grave)
	if d < float(data.get("attend_m", 12.0)):
		near_s += delta
	elif d < float(data.get("seen_m", 90.0)) and _in_sight(p.global_position):
		far_s += delta


## The hill isn't between you and the grave (the ground's heights along the line; not buildings).
func _in_sight(from: Vector3) -> bool:
	var a := from + Vector3.UP * 1.6
	var b := grave + Vector3.UP * 1.6
	for i in range(1, 12):
		var q := a.lerp(b, float(i) / 12.0)
		if folk.ground(q.x, q.z) > q.y:
			return false
	return true


func _service_step(p: Player) -> void:
	if not _walk.is_empty():
		var w := man(_walk[0])
		if w != null and _flat(w.global_position, _walk[1]) > 0.8 and t < float(_walk[2]):
			return
		_walk.clear()
		_next_t = t + 0.8
	if t < _next_t or _beat >= _beats.size():
		return
	var b: Array = _beats[_beat]
	_beat += 1
	var what := String(b[1])
	match String(b[0]):
		"say":
			var who := man(StringName((data.get("speakers", {}) as Dictionary).get(what, "")))
			if what == "foreman" and not foreman_knows_you():
				return
			if what in TO_HER and not listener_here():
				_note("%s: she isn't there to hear it" % what)
				_no_offer = true
				return  # (#2016: the Baron's offer and his pardon to an empty spot by the grave)
			if what == "refuse" and _no_offer:
				return  # (no offer made, nothing to refuse)
			if what in TO_YOU and (outcome != ATTENDED or who == null or _flat(p.global_position, who.global_position) > float(data.get("prayer_m", 25.0))):
				return  # for the one who came
			if who == null or not who.physiology.is_conscious():
				return
			var text := line(said_as(what))
			if what in TO_YOU:
				var br := who.get_node_or_null(^"Brain") as CivilianBrain
				if br:
					br.faces = p.global_position + Vector3.UP * 1.5
					br.rest_pose = &"stand"
			var did := _say(who, text, float(data.get("prayer_m" if what in ["prayer", "commit", "amen"] else "hear_m", 12.0)))
			if did:
				heard.append(what)
			if what == "offer":
				offer_heard = did
			if what == "baron_you" and did:
				fact("baron.met", true)
			if what == "doc_tomorrow" and did:
				fact("nolaw.doc_word", "funeral")  # (#1874, 5.2: No Justice's way in, said)
			_next_t = t + maxf(float(data.get("gap_min_s", 3.0)), float(text.length()) / float(data.get("cps", 13.0)) + 1.0) * _pace()
		"walk":
			var id := StringName(what)
			var br := _brain(id)
			var w := man(StringName((data.get("speakers", {}) as Dictionary).get("refuse", "wife")))
			if id == &"baron" and not listener_here():
				return  # (nobody to go to)
			if br:
				var to := spot(data.get("baron_to", [1.5, -2.9]), 0.05)
				br.rest_pose = &"stand"
				br.go_to(to, (w.global_position + Vector3.UP * 1.5) if w else grave)
				_walk = [id, to, t + float(data.get("walk_wait_s", 25.0))]
		"do":
			_do(what, p)


## The widow at her place by the grave, awake: the one the Baron's offer is to (`refuse`'s speaker).
func listener_here() -> bool:
	var id := StringName((data.get("speakers", {}) as Dictionary).get("refuse", "wife"))
	var w := man(id)
	return w != null and w.physiology.is_conscious() and _flat(w.global_position, spot(_spot_xz(id))) < float(data.get("listener_m", 3.0))


## The widow among the mourners, on her feet and not yet at her place.
func _widow_coming() -> bool:
	var id := StringName((data.get("speakers", {}) as Dictionary).get("refuse", "wife"))
	var w := man(id)
	return w != null and w.physiology.is_conscious() and not listener_here()


## The line a beat says, by what you did before (docs/scripts/no_law.json scene funeral, #1060): the
## Baron's word to you if you packed the sheriff's wound; the widow's if you left him on the road, or
## shook your head at his oath.
func said_as(what: String) -> String:
	var care := String(StoryState.get_fact("sheriff.care", ""))
	match what:
		"baron_you":
			return "baron_you_care" if care == "good" else what
		"you_came":
			if care.begins_with("left"):  # the road's "left him", day 2's "left"
				return "you_came_left"
			if String(StoryState.get_fact("nolaw.accepted", "")) == "shake":
				return "you_came_shake"
	return what


## The foreman (the stranger) knows you: you sat at his table the night Earl was shot, and you wear
## the badge now.
func foreman_knows_you() -> bool:
	return String(StoryState.get_fact("nolaw.seen_from", "")) == "table" and bool(StoryState.get_fact("nolaw.deputy", false))


func _do(what: String, p: Player) -> void:
	match what:
		"lower":
			for bd: Node3D in boards:
				bd.visible = false
			_lower = 0.0
			_next_t = t + 1.5 * _pace()
		"lowered":
			# (The words are said as it goes down; on when it's down.)
			_next_t = maxf(_next_t, t + maxf(float(data.get("lower_s", 8.0)) * _pace() - _lower, 0.0) + 1.0 * _pace()) if _lower >= 0.0 else _next_t
		"to_grave":
			# Her thanks said, she turns back to him.
			for id: StringName in _stays.keys():
				var sb := _brain(id)
				if sb:
					sb.faces = grave + Vector3.UP * 0.3
					sb.rest_pose = &"mourn" if id != &"preacher" else &"stand"
		"tally":
			_tally()
		"baron_out":
			# He goes; by you if you came, close enough for his word.
			var br := _brain(&"baron")
			var b := man(&"baron")
			if br == null or b == null:
				return
			if outcome == ATTENDED and _flat(p.global_position, b.global_position) < float(data.get("prayer_m", 25.0)):
				var to := p.global_position + (b.global_position - p.global_position).normalized() * 2.0
				to.y = folk.ground(to.x, to.z) + 0.05
				br.go_to(to, p.global_position + Vector3.UP * 1.5)
				_walk = [&"baron", to, t + 12.0]
			else:
				_leave(&"baron")
				_leave(&"foreman")
		"baron_gone":
			_leave(&"baron")
			_leave(&"foreman")
		"end":
			_end()


## The fact, once: by where you stood.
func _tally() -> void:
	if outcome != "":
		return
	_counting = false
	var need := float(data.get("attend_s", 5.0)) * _pace()
	outcome = ATTENDED if near_s >= need else (DISTANCE if near_s + far_s >= need else MISSED)
	fact("nolaw.funeral", outcome)
	fact("nolaw.offer_heard", offer_heard)
	if broken:
		fact("nolaw.funeral_broken", true)


## Over: the town walks back to work; the widow, the doctor and the preacher stay by the grave.
func _end() -> void:
	var k := 0
	for id: StringName in men.keys():
		if not _stays.has(id) and not _leaving.has(id):
			# One by one, not as a body.
			_go_at[id] = t + float(k) * float(data.get("leave_gap_s", 1.6)) * (0.6 + 0.8 * fposmod(float(k) * 0.618, 1.0))
			k += 1
	if Events.shot_fired.is_connected(_on_shot):
		Events.shot_fired.disconnect(_on_shot)
	release_cast()  # (the town walks back to work: nobody's the scene's now)
	_finish(&"done")


## The box down into the hole.
func _lower_step(delta: float) -> void:
	var over := float(data.get("lower_s", 8.0)) * _pace()
	_lower += delta
	if coffin and is_instance_valid(coffin):
		coffin.global_position.y -= 0.75 * delta / over
		if _lower >= over:
			coffin.visible = false
			coffin.process_mode = Node.PROCESS_MODE_DISABLED
	if _lower >= over:
		_lower = -1.0


## The foreman keeps a step behind the Baron, and says nothing.
func _foreman_step(delta: float) -> void:
	_foreman_look -= delta
	if _foreman_look > 0.0 or _leaving.has(&"foreman"):
		return
	_foreman_look = 0.5
	var b := man(&"baron")
	var fb := _brain(&"foreman")
	if b == null or fb == null:
		return
	if _leaving.has(&"baron"):
		_leave(&"foreman")
		return
	var back := (b.global_position - grave)
	back.y = 0.0
	var to := b.global_position + back.normalized() * 1.4 + Vector3(0.6, 0.0, 0.0)
	if _flat(to, fb.post) > 0.6:
		to.y = folk.ground(to.x, to.z) + 0.05
		fb.go_to(to, b.global_position + Vector3.UP * 1.5)


## Men on their way out: gone once they're off where you can't see them (or at the lane's foot, in
## town, or in time: never from under your eyes on the hill).
func _leaving_step(p: Player, delta: float) -> void:
	for id: StringName in _go_at.keys():
		if t >= float(_go_at[id]):
			_go_at.erase(id)
			_leave(id)
	if _leaving.is_empty():
		return
	var out := _way_out()
	for id: StringName in _leaving.keys():
		_leaving[id] += delta
		var m := man(id)
		if m == null:
			_leaving.erase(id)
			continue
		var unseen := p == null or not folk._you_see(m.global_position, 200.0)
		var far := unseen and (p == null or _flat(p.global_position, m.global_position) > float(data.get("gone_m", 45.0)))
		if (far and _leaving[id] > 3.0) or (_flat(m.global_position, out) < 2.0 and unseen) or _leaving[id] > float(data.get("gone_s", 240.0)):
			_put_away(id)


## After: those who stayed by the grave go once you've gone (or in time), and it's filled.
func _stay_step(p: Player, delta: float) -> void:
	if _stays.is_empty():
		return
	_stay_t += delta
	var away := p == null or _flat(p.global_position, grave) > float(data.get("stay_m", 40.0))
	if not away and _stay_t < float(data.get("stay_s", 180.0)) * _pace():
		return
	for id: StringName in _stays.keys():
		_leave(id)
	_stays.clear()
	_fill_when_unseen = true


var _fill_when_unseen := false


## Filled once they've gone and you're off the hill, not looking (nobody's seen shovelling: there's
## no sexton yet; stay and it stays open).
func _fill_step(p: Player) -> void:
	if not _fill_when_unseen or not _leaving.is_empty() or not _go_at.is_empty():
		return
	if p == null or (_flat(p.global_position, grave) > float(data.get("stay_m", 40.0)) and not folk._you_see(grave, 400.0)):
		_fill_when_unseen = false
		_fill()


## A shot by the grave: it's over; they scatter as townsfolk do, then go.
func _on_shot(origin: Vector3, _dir: Vector3, _shooter: Node) -> void:
	if done or broken or _flat(origin, grave) > float(data.get("break_m", 150.0)):
		return
	broken = true
	_walk.clear()
	_note("a shot: the funeral breaks up")
	_go(&"broken")


## Said, if you're near enough to hear it (`within` m of him); true if you heard.
func _say(who: HumanBody, text: String, within := 12.0) -> bool:
	if text == "" or who == null or not is_instance_valid(who):
		return false
	var p := player()
	var hears := p != null and p.global_position.distance_to(who.global_position) <= within
	if hears:
		speak(who, text)
	_note("%s%s: %s" % [who.person_id, "" if hears else " (unheard)", text])
	return hears


func result() -> Dictionary:
	var r := {"moment": String(moment_name), "state": String(state), "t": snappedf(t, 0.01), "done": done,
			"outcome": outcome, "near_s": snappedf(near_s, 0.1), "far_s": snappedf(far_s, 0.1), "broken": broken,
			"heard": heard, "beat": _beat, "mourners": men.size(), "leaving": _leaving.size(),
			"grave": [snappedf(grave.x, 0.1), snappedf(grave.y, 0.1), snappedf(grave.z, 0.1)],
			"filled": filled != null and is_instance_valid(filled) and filled.visible}
	var p := player()
	if p:
		r["you_to_grave_m"] = snappedf(_flat(p.global_position, grave), 0.1)
		r["in_sight"] = _in_sight(p.global_position)
	var at := {}
	for id: StringName in men:
		var m := man(id)
		if m:
			at[String(id)] = [snappedf(m.global_position.x - grave.x, 0.1), snappedf(m.global_position.z - grave.z, 0.1), String(m.pose)]
	r["men"] = at
	r["story"] = StoryState.to_dict().facts
	r["timeline"] = timeline.slice(-16)
	return r


## Take back its men and blocks (the bridge, the tests).
func reset() -> void:
	if Events.shot_fired.is_connected(_on_shot):
		Events.shot_fired.disconnect(_on_shot)
	if carry and not carry.done():
		for m: HumanBody in [carry.lead, carry.help]:
			if m != null and is_instance_valid(m) and m.get_node_or_null(^"Brain") is CivilianBrain:
				(m.get_node(^"Brain") as CivilianBrain).held = false
	if folk and is_instance_valid(folk):
		for id: StringName in men.keys():
			if how.get(id) == "day":
				_leave(id)
			else:
				_put_away(id)
		if folk.funeral == self:
			folk.funeral = null
	for n: Node in _made:
		if is_instance_valid(n):
			n.queue_free()
	queue_free()
