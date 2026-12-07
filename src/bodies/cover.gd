class_name Cover
## Finding cover the way a man does: look round for somewhere close that puts something solid
## between you and the man shooting at you, that you can get to, and that you can shoot back from.
## Works on any geometry (a trough, a barrel, a corner of the store, the boardwalk's edge): it
## samples spots in rings round him and tests each against the threat with rays.
##
## A spot is {at, low (bool: only covers him down low), crouch_ok (he can crouch there, not just
## duck), peek (where he shoots from), score}; a post he blades behind (`narrow`, issue #531) adds
## {narrow: true, post (its foot, middle), post_w (its width across the threat's line)}.
##
## Its lines (what's in the way, the ground under a spot) are asked of `Sight` (the sight service,
## docs/briefs/more-cores.md step 3); room to stand and a way on foot (`_room`, `path_clear`, the
## town's ways) stay on Jolt, the truth for what a body touches.

const DIRECTIONS := 20
const RADII := [1.2, 2.2, 3.5, 5.0, 7.0, 10.0]
## Heights (m) that matter, from HumanBody's poses: the top of his head ducked right down, and
## crouched on his heels; his chest ducked; the top of his head standing; his gun aimed standing
## and crouched.
const HIDE_HEAD := 0.97
const CROUCH_HEAD := 1.23
const CHEST := 0.64
const STAND_HEAD := 1.75
const GUN_HEIGHT := 1.46
const CROUCH_GUN := 0.9
## Lying flat behind it.
const LIE_HEAD := 0.42
const LIE_CHEST := 0.28
## How near the thing that blocks the shot must be, to count as his cover (not a far-off hill):
## within this, or (`far`, a man who knows the town) this share of the way to the threat, if it's
## wide (a building's corner a few metres off is cover from a man across the street; a crate there
## or the trough by the shooter's own knees is not).
const HUGGING := 1.6
const HUGGING_SHARE := 0.35
## A pace to the side (m): further-off cover has to hide him from there too.
const PACE := 0.8


## The best spot from `from` against a threat whose eye is at `threat_eye`. `exclude`: his own
## body. `bias_from`: a spot he's been using (flanking: prefer a new angle). {} if none.
static func find(world: Node3D, from: Vector3, threat_eye: Vector3, exclude: Array[RID], rng: RandomNumberGenerator,
		bias_from := Vector3.INF, max_travel := 11.0, places: Waypoints = null) -> Dictionary:
	var space := World.space(world)
	var best := {}
	var threat_flat := Vector3(threat_eye.x, from.y, threat_eye.z)
	var start_angle := rng.randf() * TAU
	var candidates: Array[Vector3] = []
	for r: float in RADII:
		if r > max_travel:
			break
		for i in DIRECTIONS:
			var ang := start_angle + TAU * i / DIRECTIONS
			candidates.append(from + Vector3(cos(ang), 0.0, sin(ang)) * r)
	candidates.append_array(_shadows(space, from, threat_eye, exclude, max_travel))
	candidates = _dedupe(candidates)
	return _best(space, candidates, from, threat_eye, threat_flat, exclude, rng, bias_from, 3.0, places)


## A search spread over several frames (the cover hunt is a few thousand rays): `step()` each
## physics tick until it returns true, then read `result`. The spots go in chunks of `per_tick`
## (each chunk scored, then its best few routed, as `_best` would), and a chunk itself is spread:
## a step stops once it's spent its budget (STEP_MS, or STEP_ASKS queries under
## World.deterministic) and carries on next tick from the spot it got to (#1123: one chunk was
## 15-90 ms in the valley's fight). The chunks are the same however it's spread, so he finds the
## same spot; only later.
class Search:
	extends RefCounted
	var result := {}
	var _space: PhysicsDirectSpaceState3D
	var _cands: Array[Vector3] = []
	var _from: Vector3
	var _eye: Vector3
	var _flat: Vector3
	var _exclude: Array[RID]
	var _rng: RandomNumberGenerator
	var _bias: Vector3
	var _angle := 3.0
	var _places: Waypoints
	var _ctx := {}
	var _i := 0
	var _pick: Pick = null  # the chunk under way
	## A climb search's ways up (`climb_search`): his ways to the town's places asked a place a piece
	## (Waypoints.routes_from in its parts, as Pick's WAYS: whole, 14-22 ms of one tick in saloon B's
	## fight; #1604), then the spots up there listed from them, before any spot is tried.
	var _climb_ways := false
	var _asks: Array[StringName] = []
	var _ask_i := 0
	var _starts: Array[StringName] = []

	## `budget`: this step's (a fresh STEP_MS / STEP_ASKS one if null).
	func step(per_tick := 120, budget: WorkBudget = null) -> bool:
		if budget == null:
			budget = WorkBudget.new(Cover.STEP_MS, Cover.STEP_ASKS)
		while _climb_ways:
			var a0 := Cover.asked + Waypoints.asked
			_climb_piece()
			budget.spend(Cover.asked + Waypoints.asked - a0)
			if not _climb_ways and _cands.is_empty():
				return true  # nowhere up there he can get to (`no_up`)
			if budget.over():
				return false
		while true:
			if _pick == null:
				var chunk := _cands.slice(_i, _i + per_tick)
				_i += per_tick
				_pick = Pick.new(_space, chunk, _from, _eye, _flat, _exclude, _rng, _bias, _angle, _places, _ctx)
			if not _pick.run(budget):
				return false
			var best := _pick.best
			_pick = null
			if not best.is_empty() and (result.is_empty() or best.score > result.score):
				result = best
			if _i >= _cands.size():
				return true
			if budget.over():
				return false
		return true


	## A step of a search that shares one budget a tick with every other search under way (#1554):
	## `step` with what the round has left of STEP_MS / STEP_ASKS, the time and queries it spent
	## added to the round's. In saloon B's fight the gang's three men began their searches together
	## and each spent his own 4 ms in one frame (8-13 ms); now the three share 4, so each finds his
	## spot a few ticks later. A round ends when the physics frame turns or a search
	## that has already stepped in it steps again (each man steps once a tick; a test ticking one
	## man in a loop keeps his own budget). At least one piece goes each step, as with `step`.
	func step_shared(per_tick := 120) -> bool:
		if not Cover.shared_budget:
			return step(per_tick)
		var id := get_instance_id()
		var f := Engine.get_physics_frames()
		if f != Cover._round_frame or Cover._round_stepped.has(id):
			Cover._round_frame = f
			Cover._round_stepped.clear()
			Cover._round_us = 0
			Cover._round_asks = 0
		Cover._round_stepped[id] = true
		var t0 := Time.get_ticks_usec()
		var a0 := Cover.asked + Waypoints.asked
		var b := WorkBudget.new(maxf(Cover.STEP_MS - Cover._round_us / 1000.0, 0.0), maxi(Cover.STEP_ASKS - Cover._round_asks, 0))
		var done := step(per_tick, b)
		Cover._round_us += Time.get_ticks_usec() - t0
		Cover._round_asks += Cover.asked + Waypoints.asked - a0
		return done

	## A climb search's ways, one place asked (`start_ok`); after the last, the ways on and the spots.
	func _climb_piece() -> void:
		if _ask_i < _asks.size():
			var n := _asks[_ask_i]
			_ask_i += 1
			if _places.start_ok(_space, _from, n, _exclude):
				_starts.append(n)
			return
		_ctx.routes = _places.routes_on(_from, _starts)
		_climb_ways = false
		_asks = []
		Cover._climb_spots(self)

	## A climb search's ways asked to the end now (`has_up`'s answer at once).
	func climb_ways_now() -> void:
		while _climb_ways:
			_climb_piece()

	## A climb search that found no floor above he can get to (once its ways are asked).
	func no_up() -> bool:
		return not _climb_ways and _cands.is_empty()


## Whether the men's searches share one budget a tick (`Search.step_shared`); off only for the
## lab's A/B (GF_COVER_SHARED=0).
static var shared_budget := true
static var _round_frame := -1
static var _round_stepped := {}
static var _round_us := 0
static var _round_asks := 0


## What a step may spend: ms of the wall clock in the game, or (World.deterministic) this many
## queries (rays and sweeps, `asked` and Waypoints.asked), about what the ms buy here (#1123).
## At least one spot's worth goes each step, whatever it costs.
const STEP_MS := 4.0
const STEP_ASKS := 400
## Every query the cover search asks (rays, sweeps), counted always (Prof's q_cover only while it's on).
## (A sweep counts as one, though in saloon B it costs ~100 rays: under World.deterministic a step can
## spend far more than the game's 4 ms buys; #1374's README.)
static var asked := 0


static func _ask(n := 1) -> void:
	Prof.count(&"q_cover", n)
	asked += n


## The best of a chunk of spots (`_best`), worked out a piece at a time: `run(budget)` until it
## returns true, then read `best`. A piece is the chunk's first lines, one spot scored or one
## spot routed; `run` stops between pieces once the budget's spent. With a null budget it runs
## to the end (Cover.find).
class Pick:
	extends RefCounted
	var best := {}
	var _space: PhysicsDirectSpaceState3D
	var _cands: Array[Vector3]
	var _from: Vector3
	var _eye: Vector3
	var _flat: Vector3
	var _exclude: Array[RID]
	var _rng: RandomNumberGenerator
	var _bias: Vector3
	var _angle: float
	var _places: Waypoints
	var _ctx: Dictionary
	enum { LINES, SCORE, ROUTE, UP, PLAIN, DONE, WAYS }
	var _stage := LINES
	var _first: Array = []
	var _scored: Array[Dictionary] = []
	var _k := 0
	var _tries := 0
	var _seen := 0
	## ROUTE's spot under way: its straight way (Cover.route) asked, [] when there's none.
	var _straight: Variant = null
	var _route_ask: RouteAsk = null
	## WAYS: his ways to the town's places (`_town_way`'s `routes`), a place asked a piece
	## (Waypoints.routes_from in its parts: one was 10-36 ms of a step in the valley's fight; #1374).
	var _asks: Array[StringName] = []
	var _ask_i := 0
	var _starts: Array[StringName] = []

	func _init(space: PhysicsDirectSpaceState3D, cands: Array[Vector3], from: Vector3, eye: Vector3, flat: Vector3,
			exclude: Array[RID], rng: RandomNumberGenerator, bias: Vector3, angle: float, places: Waypoints, ctx: Dictionary) -> void:
		_space = space
		_cands = cands
		_from = from
		_eye = eye
		_flat = flat
		_exclude = exclude
		_rng = rng
		_bias = bias
		_angle = angle
		_places = places
		_ctx = ctx
		_stage = LINES if places != null else PLAIN

	## The queries asked since the last piece, into the budget; true if it's spent.
	func _over(budget: WorkBudget) -> bool:
		if budget == null:
			return false
		var now := Cover.asked + Waypoints.asked
		budget.spend(now - _seen)
		_seen = now
		return budget.over()

	func run(budget: WorkBudget) -> bool:
		_seen = Cover.asked + Waypoints.asked
		while _stage != DONE:
			_piece()
			if _stage != DONE and _over(budget):
				return false
		_over(budget)
		return true

	func _piece() -> void:
		match _stage:
			LINES:
				_first = Cover._first_lines(_space, _cands, _eye, _exclude)
				_stage = SCORE
				_k = 0
			SCORE:
				if _k < _cands.size():
					var spot := Cover._score_in_town(_space, _first[_k], _from, _eye, _flat, _exclude, _rng, _bias, _angle, _ctx)
					if not spot.is_empty():
						_scored.append(spot)
					_k += 1
				if _k >= _cands.size():
					_scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score)
					_stage = UP if _ctx.has("climb") else ROUTE
					_k = 0
			ROUTE:
				if _k >= _scored.size():
					_stage = DONE
					return
				var spot := _scored[_k]
				if _straight == null:
					# Straight there, or round by a point to the side: a query a piece.
					if _route_ask == null:
						_route_ask = Cover.RouteAsk.new(_space, _from, spot.at, _exclude)
					if not _route_ask.step():
						return
					_straight = _route_ask.result
					_route_ask = null
				if (_straight as Array).is_empty() and not _ctx.has("routes"):
					# Its way's round by the town's places: those he can start from first, a piece each.
					_asks = _places.routes_asks(_from, Cover._way_reach(_ctx))
					_ask_i = 0
					_starts.clear()
					_stage = WAYS
					return
				var straight: Array[Vector3] = []
				straight.assign(_straight)
				_straight = null
				_k += 1
				if Cover._route_in_town(_space, spot, _from, _exclude, _places, _ctx, straight):
					_tries += 1
					# By the way there (`by_way`): the best few he can reach; else the first.
					if not _ctx.get("by_way", false):
						best = spot
						_stage = DONE
						return
					if best.is_empty() or spot.score > best.score:
						best = spot
					if _tries >= Cover.WAY_TRIES:
						_stage = DONE
			UP:
				if _k >= _scored.size():
					_stage = DONE
					return
				var spot := _scored[_k]
				_k += 1
				if Cover._route_up(_space, spot, _from, _exclude, _places, _ctx):
					if best.is_empty() or spot.score > best.score:
						best = spot
					_tries += 1
					if _tries >= Cover.WAY_TRIES:
						_stage = DONE
			WAYS:
				if _ask_i < _asks.size():
					var n := _asks[_ask_i]
					_ask_i += 1
					if _places.start_ok(_space, _from, n, _exclude):
						_starts.append(n)
					return
				_ctx.routes = _places.routes_on(_from, _starts, Cover._way_reach(_ctx))
				_stage = ROUTE
			PLAIN:
				if _k >= _cands.size():
					_stage = DONE
					return
				var spot := Cover._score_plain(_space, _cands[_k], _from, _eye, _flat, _exclude, _rng, _bias, _angle)
				_k += 1
				if not spot.is_empty() and (best.is_empty() or spot.score > best.score):
					best = spot


## `new_angle`: how much a spot at a new angle on the threat from `bias_from` counts (a man going
## round on him with friends keeping him busy wants it far more). `places`: the town's ways (a
## man who knows them goes up and down steps and in at doors: spots on another level, or inside,
## count, reached by them).
static func search(world: Node3D, from: Vector3, threat_eye: Vector3, exclude: Array[RID], rng: RandomNumberGenerator,
		bias_from := Vector3.INF, max_travel := 11.0, new_angle := 3.0, places: Waypoints = null) -> Search:
	var s := Search.new()
	s._space = World.space(world)
	s._from = from
	s._eye = threat_eye
	s._flat = Vector3(threat_eye.x, from.y, threat_eye.z)
	s._exclude = exclude
	s._rng = rng
	s._bias = bias_from
	s._angle = new_angle
	s._places = places
	var start_angle := rng.randf() * TAU
	for r: float in RADII:
		if r > max_travel:
			break
		for i in DIRECTIONS:
			var ang := start_angle + TAU * i / DIRECTIONS
			s._cands.append(from + Vector3(cos(ang), 0.0, sin(ang)) * r)
	s._cands.append_array(_shadows(s._space, from, threat_eye, exclude, max_travel))
	s._cands = _dedupe(s._cands)
	# The furthest a spot can be (the shadows reach a little past `max_travel`), for `_way_reach`.
	s._ctx.max_r = max_travel + 1.0
	return s


## Going up for height (OutlawBrain's variant D `climb`, #572): a search over the floor above, the
## spots along its walks (the upper floor's places within `tune.reach` of him and the links between
## them, `tune.spacing` apart and `tune.across` either side: out to the rail and back), each reached
## by the town's places, up the stair (`_best_in_town`'s `climb`). `threat_feet`: where he takes your
## feet to be; a spot is up when it's `tune.rise` above both. An empty search if there's no such floor
## he can get to (`has_up`).
static func climb_search(world: Node3D, from: Vector3, threat_eye: Vector3, threat_feet: Vector3, exclude: Array[RID],
		rng: RandomNumberGenerator, places: Waypoints, tune: ClimbTuning) -> Search:
	var s := Search.new()
	s._space = World.space(world)
	s._from = from
	s._eye = threat_eye
	s._flat = Vector3(threat_eye.x, from.y, threat_eye.z)
	s._exclude = exclude
	s._rng = rng
	s._places = places
	s._ctx.climb = tune
	s._ctx.threat_feet = threat_feet
	s._ctx.screen = tune.screen
	s._ctx.screen_above = threat_feet.y + tune.rise
	# His ways to the town's places, asked a place a piece as the search steps (`_climb_piece`: the
	# same ways as Waypoints.routes_from), then the spots (`_climb_spots`).
	s._asks = places.routes_asks(from)
	s._climb_ways = true
	return s


## A climb search's spots, from its ways (`climb_search`).
static func _climb_spots(s: Search) -> void:
	var places := s._places
	var from := s._from
	var tune: ClimbTuning = s._ctx.climb
	var threat_feet: Vector3 = s._ctx.threat_feet
	var routes: Dictionary = s._ctx.routes
	var floor_y := maxf(from.y, threat_feet.y) + tune.rise
	var up := {}
	for n: StringName in routes:
		var p: Vector3 = places.points[n]
		if p.y > floor_y and Vector2(p.x - from.x, p.z - from.z).length() <= tune.reach:
			up[n] = p
	for n: StringName in up:
		var a: Vector3 = up[n]
		for k: float in tune.across:
			s._cands.append(a + Vector3(k, 0.0, 0.0))
			s._cands.append(a + Vector3(0.0, 0.0, k))
		for m: StringName in places.links.get(n, []):
			if not up.has(m) or String(m) < String(n):
				continue  # each walk once, both ends up
			var b: Vector3 = up[m]
			var along := b - a
			if absf(along.y) > 0.6:
				continue  # a stair between two upper floors: not somewhere to stand
			var flat := Vector3(along.x, 0.0, along.z)
			var side := flat.normalized().cross(Vector3.UP)
			var steps := maxi(1, int(flat.length() / tune.spacing))
			for i in range(1, steps):
				var q := a + along * (float(i) / steps)
				for k: float in tune.across:
					s._cands.append(q + side * k)
	s._cands = _dedupe(s._cands)


## Is the floor above anywhere he can get to? (A climb search with no spots to try; its ways asked
## now if they aren't yet: a brain that can wait steps them and asks `no_up` when it's done.)
static func has_up(s: Search) -> bool:
	s.climb_ways_now()
	return not s._cands.is_empty()


static func _dedupe(points: Array[Vector3]) -> Array[Vector3]:
	var seen := {}
	var out: Array[Vector3] = []
	for p in points:
		var key := Vector2i(roundi(p.x / 0.2), roundi(p.z / 0.2))
		if not seen.has(key):
			seen[key] = true
			out.append(p)
	return out


static func _best(space: PhysicsDirectSpaceState3D, candidates: Array[Vector3], from: Vector3, threat_eye: Vector3,
		threat_flat: Vector3, exclude: Array[RID], rng: RandomNumberGenerator, bias_from: Vector3, new_angle := 3.0,
		places: Waypoints = null, ctx := {}) -> Dictionary:
	var pick := Pick.new(space, candidates, from, threat_eye, threat_flat, exclude, rng, bias_from, new_angle, places, ctx)
	pick.run(null)
	return pick.best


## `_best` without the town's ways, one spot: evaluated, routed (straight or round one thing) and
## scored; {} if it's no good.
static func _score_plain(space: PhysicsDirectSpaceState3D, p: Vector3, from: Vector3, threat_eye: Vector3,
		threat_flat: Vector3, exclude: Array[RID], rng: RandomNumberGenerator, bias_from: Vector3, new_angle: float) -> Dictionary:
	var r := Vector2(p.x - from.x, p.z - from.z).length()
	var spot := evaluate(space, p, threat_eye, exclude)
	if spot.is_empty():
		return {}
	var way := route(space, from, spot.at, exclude)
	if way.is_empty():
		return {}
	spot.route = way
	var d_threat: float = (spot.at as Vector3).distance_to(threat_flat)
	var spot_to := (spot.at as Vector3) - from
	# Not right under his gun, and not charging at him to get there.
	if d_threat < 5.0 or spot_to.dot((threat_flat - from).normalized()) > 3.0:
		return {}
	spot.score = _score(spot, r, d_threat, from, threat_flat, rng, bias_from, new_angle)
	return spot


## As `_best`, for a man who knows the town's ways (`Pick`'s stages): each spot dropped onto the
## floor under it (up on the porch or down in the street), something wide a few metres off counted
## as cover, and the way there found best spot first (straight, round one thing, or by the town's
## places), so only the few best are routed. This: one spot (its first lines, `_first_lines`)
## evaluated and scored, unrouted; {} if it's no good.
static func _score_in_town(space: PhysicsDirectSpaceState3D, first: Array, from: Vector3, threat_eye: Vector3,
		threat_flat: Vector3, exclude: Array[RID], rng: RandomNumberGenerator, bias_from: Vector3, new_angle: float,
		ctx: Dictionary) -> Dictionary:
	var floor_at: Variant = first[0]
	if floor_at == null:
		return {}
	var p: Vector3 = floor_at
	var spot := evaluate(space, p, threat_eye, exclude, true, first, ctx.get("narrow", false), ctx.get("screen", 0.0),
			ctx.get("screen_above", INF), ctx.get("own", false))
	if spot.is_empty():
		return {}
	# Holding a house (OutlawBrain.hold): only spots inside it.
	if ctx.has("inside") and not (ctx.inside as Callable).call(spot.at):
		return {}
	var r := Vector2(p.x - from.x, p.z - from.z).length()
	var d_threat: float = (spot.at as Vector3).distance_to(threat_flat)
	if d_threat < 5.0 or ((spot.at as Vector3) - from).dot((threat_flat - from).normalized()) > 3.0:
		return {}
	spot.score = _score(spot, r, d_threat, from, threat_flat, rng, bias_from, new_angle)
	spot.r = r
	return spot


## The way to one scored spot (`_score_in_town`), into it (`route`, and with `by_way` its length
## and the score it costs: OutlawBrain's variant D `way_cost`, Experiment B: round the end of the
## bar is 10 m for a spot 2 m off, not the straight line). False if he can't get there.
static func _route_in_town(space: PhysicsDirectSpaceState3D, spot: Dictionary, from: Vector3, exclude: Array[RID],
		places: Waypoints, ctx: Dictionary, straight: Variant = null) -> bool:
	# `straight`: `route`'s answer, if it's been asked already (Pick's ROUTE).
	var way: Array[Vector3] = []
	if straight == null:
		way = route(space, from, spot.at, exclude)
	else:
		way.assign(straight)
	if way.is_empty():
		way = _town_way(space, from, spot.at, exclude, places, spot.r, ctx)
	if way.is_empty():
		return false
	spot.route = way
	if ctx.get("by_way", false):
		var run := _run_length(from, way)
		spot.way_m = run
		spot.score -= maxf(run - float(spot.r), 0.0) * WAY_COST
	spot.erase("r")
	return true


## Going up (`climb_search`), one of the best few spots up there: by its way up the stair (never
## straight: a level sweep from below passes under the gallery), no longer than the tuning's
## `max_way`, not past your gun on your floor (`way_clear`), each metre of it costing `way_cost`.
## False if it's no good.
static func _route_up(space: PhysicsDirectSpaceState3D, spot: Dictionary, from: Vector3, exclude: Array[RID],
		places: Waypoints, ctx: Dictionary) -> bool:
	var tune: ClimbTuning = ctx.climb
	var feet: Vector3 = ctx.threat_feet
	var at: Vector3 = spot.at
	if at.y < maxf(from.y, feet.y) + tune.rise:
		return false
	if (ctx.get("taken", []) as Array).any(func(q: Vector3) -> bool: return q.distance_to(at) < tune.apart):
		return false  # a friend's there, or going there
	var c := {"routes": ctx.routes, "way_extra": tune.max_way}
	var way := _town_way(space, from, at, exclude, places, 0.0, c)
	if way.is_empty() or not _way_clear_of(from, way, feet, tune.way_clear) or _way_blocked(from, way, ctx.get("standing", []), tune.apart * 0.5):
		return false
	var run := _run_length(from, way)
	spot.route = way
	spot.way_m = run
	spot.climb = true
	spot.score -= run * tune.way_cost
	spot.erase("r")
	return true


## Does the way's climb (a stretch of it rising or falling more than half a metre: the stair) pass
## within `near` (m) of a friend standing on it? A stair's too narrow to pass him; on a floor he'd
## walk round him.
static func _way_blocked(from: Vector3, way: Array, standing: Array, near: float) -> bool:
	var a := from
	for w: Vector3 in way:
		if absf(w.y - a.y) < 0.5:
			a = w
			continue
		for q: Vector3 in standing:
			var ab := w - a
			var k := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
			if (a + ab * k).distance_to(q) < near:
				return true
		a = w
	return false


## Does the way keep `clear` (m, flat) from the man's feet where it's on his floor?
static func _way_clear_of(from: Vector3, way: Array, feet: Vector3, clear: float) -> bool:
	var a := from
	var f := Vector2(feet.x, feet.z)
	for w: Vector3 in way:
		if absf(a.y - feet.y) < 1.0 or absf(w.y - feet.y) < 1.0:
			var pa := Vector2(a.x, a.z)
			var pb := Vector2(w.x, w.z)
			var ab := pb - pa
			var k := clampf((f - pa).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
			if (pa + ab * k).distance_to(f) < clear:
				return false
		a = w
	return true


## The first three lines of every spot at once, as `_best_in_town` and `evaluate` would ask them
## one by one (the floor under it, the ground there, his chest lying down from the threat's eye;
## each stage only for the spots the one before let through): one batch a stage. For each spot
## [floor (null for none), ground (null for none, absent if not asked), [t, kind] of the chest's
## line (absent if not asked)].
static func _first_lines(space: PhysicsDirectSpaceState3D, candidates: Array[Vector3], threat_eye: Vector3, exclude: Array[RID]) -> Array:
	var out: Array = []
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	for p0 in candidates:
		a.append(p0 + Vector3.UP * LEVELS)
		b.append(p0 + Vector3.DOWN * LEVELS)
	_ask(a.size())
	var t := Sight.lines(space, a, b, Layers.STAND, exclude)
	var normals := Sight.normals()
	var ga := PackedVector3Array()
	var gb := PackedVector3Array()
	var asked: Array[int] = []
	for i in candidates.size():
		if t[i] >= 1.0 or normals[i].y < 0.7:
			out.append([null])
			continue
		var p := a[i] + (b[i] - a[i]) * t[i]
		out.append([p])
		ga.append(p + Vector3.UP * 0.6)
		gb.append(p + Vector3.DOWN * 0.6)
		asked.append(i)
	_ask(ga.size())
	t = Sight.lines(space, ga, gb, Layers.WORLD, exclude)
	normals = Sight.normals()
	var la := PackedVector3Array()
	var lb := PackedVector3Array()
	var lie_asked: Array[int] = []
	for k in asked.size():
		var e: Array = out[asked[k]]
		if t[k] >= 1.0 or normals[k].y < 0.7:
			e.append(null)
			continue
		var at := ga[k] + (gb[k] - ga[k]) * t[k]
		e.append(at)
		if absf(at.y - (e[0] as Vector3).y) > 0.5:
			continue
		la.append(threat_eye)
		lb.append(at + Vector3.UP * LIE_CHEST)
		lie_asked.append(asked[k])
	_ask(la.size())
	t = Sight.lines(space, la, lb, Layers.WORLD, exclude)
	var kinds := Sight.kinds()
	for k in lie_asked.size():
		(out[lie_asked[k]] as Array).append([t[k], kinds[k]])
	return out


## With `by_way`: each metre the way there is longer than the straight line costs this much of a
## spot's score (as each metre of the straight line does, `_score`: -0.35), over the best this many
## spots he can reach.
const WAY_COST := 0.35
const WAY_TRIES := 8


static func _run_length(from: Vector3, way: Array) -> float:
	var length := 0.0
	var at := from
	for w: Vector3 in way:
		length += Vector2(w.x - at.x, w.z - at.z).length()
		at = w
	return length


static func _score(spot: Dictionary, r: float, d_threat: float, from: Vector3, threat_flat: Vector3, rng: RandomNumberGenerator,
		bias_from: Vector3, new_angle: float) -> float:
	var score := -r * 0.35 - absf(d_threat - 12.0) * 0.12 + rng.randf() * 0.6
	if not spot.low:
		score += 0.5  # a wall is better than a trough
	if spot.get("narrow", false):
		score += NARROW_SCORE  # a post: below a wall, above a trough
	if spot.get("screen", false):
		score += SCREEN_SCORE  # a balustrade: below a trough
	if spot.lie:
		score -= 0.4  # flat in the dirt is the worst of it
	if d_threat < 4.0:
		score -= 3.0  # not right on top of him
	# Don't run towards the gun to get there.
	var spot_at: Vector3 = spot.at
	var toward := (spot_at - from).normalized().dot((threat_flat - from).normalized())
	score -= maxf(toward, 0.0) * r * 0.25
	if bias_from != Vector3.INF:
		# Flanking: a new angle on him counts for a lot.
		var a0 := (bias_from - threat_flat).normalized()
		var a1 := (spot_at - threat_flat).normalized()
		score += clampf(1.0 - a0.dot(a1), 0.0, 1.0) * new_angle - (2.0 if (spot.at as Vector3).distance_to(bias_from) < 1.5 else 0.0)
	return score


## Spots just behind whatever stands between the threat and the ground round him: follow the
## threat's sight lines low past him and step in behind what they hit.
static func _shadows(space: PhysicsDirectSpaceState3D, from: Vector3, threat_eye: Vector3, exclude: Array[RID], max_travel: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	# The threat's lines past him, all at once; then a line back through each thing they met.
	var froms := PackedVector3Array()
	var tos := PackedVector3Array()
	for r: float in [1.5, 2.5, 3.5, 5.0, 7.0]:
		if r > max_travel + 1.0:
			break
		for i in 32:
			var ang := TAU * i / 32.0
			var target := from + Vector3(cos(ang), 0.0, sin(ang)) * r + Vector3.UP * 0.5
			froms.append(threat_eye)
			tos.append(target + (target - threat_eye).normalized() * 3.0)
	_ask(froms.size())
	var t := Sight.lines(space, froms, tos, Layers.WORLD, exclude)
	var kinds := Sight.kinds()
	var ats := PackedVector3Array()
	var alongs := PackedVector3Array()
	var backs := PackedVector3Array()
	for k in t.size():
		if t[k] >= 1.0 or kinds[k] == Sight.KIND_CHARACTER:
			continue
		var at := froms[k] + (tos[k] - froms[k]) * t[k]
		if Vector2(at.x - from.x, at.z - from.z).length() > max_travel:
			continue
		var along := (at - threat_eye)
		along.y = 0.0
		along = along.normalized()
		ats.append(at)
		alongs.append(along)
		# Through to its far side (a woodpile's a metre deep): a ray back from beyond it.
		backs.append(at + along * 4.0)
	_ask(backs.size())
	var tb := Sight.lines(space, backs, ats, Layers.WORLD, exclude)
	for k in tb.size():
		var at := ats[k]
		var along := alongs[k]
		if tb[k] < 1.0:
			at = backs[k] + (ats[k] - backs[k]) * tb[k]
		var side := along.cross(Vector3.UP)
		for back: float in [0.35, 0.55]:
			for lateral: float in [0.0, 0.25, -0.25]:
				out.append(Vector3(at.x, from.y, at.z) + along * back + side * lateral)
	return out


## Is a spot any good? {} if not; else {at, low, crouch_ok, lie, peek}. `far`: something wide a few
## metres off counts as his cover too (a man who knows the town: OutlawBrain with its `places`).
## `first`: its first lines already asked (`_first_lines`). `narrow`: a post too narrow to hide him
## square on counts, bladed behind it (`_narrow`; OutlawBrain's variant D `posts`). `own`: what's
## near him hides him whatever's first on the line (`_blocked`; variant D's `own_cover`, #583).
static func evaluate(space: PhysicsDirectSpaceState3D, p: Vector3, threat_eye: Vector3, exclude: Array[RID], far := false, first := [],
		narrow := false, screen := 0.0, screen_above := INF, own := false) -> Dictionary:
	var ground: Variant = first[1] if first.size() > 1 else _ground(space, p, exclude)
	if ground == null:
		return {}
	var at: Vector3 = ground
	if absf(at.y - p.y) > 0.5:
		return {}
	# Cheapest first: one ray at his chest lying down; if that's seen, nothing here hides him.
	var asked: Array = first[2] if first.size() > 2 else []
	var up_over := screen > 0.0 and at.y > screen_above  # a balustrade's screen may still do (`_screen_spot`)
	if not up_over and not _blocked(space, at, threat_eye, LIE_CHEST, exclude, far, asked, own):
		return {}
	if not _room(space, at, exclude):
		return {}
	var lie := false
	if not hidden_at(space, at, threat_eye, HIDE_HEAD, exclude, far, own) or not hidden_at(space, at, threat_eye, CHEST, exclude, far, own):
		# Too narrow to hide him square on: a post he can blade himself behind?
		if narrow:
			var post := _narrow(space, at, threat_eye, exclude, far, own)
			if not post.is_empty():
				return post
		# Too low to duck behind: flat on the ground, then.
		if not hidden_at(space, at, threat_eye, LIE_HEAD, exclude, far, own) or not hidden_at(space, at, threat_eye, LIE_CHEST, exclude, far, own):
			# Up over the man, behind a balustrade (variant D's `climb`): a screen, if enough of it's in the way.
			if up_over:
				return _screen_spot(space, at, threat_eye, exclude, screen, own)
			return {}
		lie = true
	var low := not hidden_at(space, at, threat_eye, STAND_HEAD, exclude, far, own)
	var crouch_ok := hidden_at(space, at, threat_eye, CROUCH_HEAD, exclude, far, own)
	var peek := Vector3.INF
	if low:
		# Rise up and shoot over it.
		if _sees(space, at + Vector3.UP * GUN_HEIGHT, threat_eye, exclude):
			peek = at
	else:
		# Step out past the edge of it.
		var to := threat_eye - at
		to.y = 0.0
		var side := to.normalized().cross(Vector3.UP)
		for k in [0.6, -0.6, 0.9, -0.9, 1.3, -1.3, 1.8, -1.8]:
			var q: Vector3 = at + side * float(k)
			var g: Variant = _ground(space, q, exclude)
			if g != null and _room(space, g, exclude) and _sees(space, (g as Vector3) + Vector3.UP * GUN_HEIGHT, threat_eye, exclude) \
					and path_clear(space, at, g, exclude):
				peek = g
				break
	if peek == Vector3.INF:
		return {}
	return {"at": at, "low": low, "peek": peek, "crouch_ok": crouch_ok, "lie": lie}


## A balustrade between him and a man below (OutlawBrain's variant D `climb`, #572): no rail of
## balusters hides a man (a gallery's are 3.5 cm every 15 cm: three lines in four pass), but ducked
## behind one, up over the man, he's in slices, and the floor's edge takes his lower half. A spot
## is a screen when at least `share` of the lines to him ducked (`screen_share`) are stopped close
## to him; he shoots standing over its top rail. {} if not, or if he can't shoot from it.
static func _screen_spot(space: PhysicsDirectSpaceState3D, at: Vector3, threat_eye: Vector3, exclude: Array[RID], share: float,
		own := false) -> Dictionary:
	if screen_share(space, at, threat_eye, exclude, own) < share:
		return {}
	if not _sees(space, at + Vector3.UP * GUN_HEIGHT, threat_eye, exclude):
		return {}
	return {"at": at, "low": true, "peek": at, "crouch_ok": false, "lie": false, "screen": true}


## How much of a man ducked at `at` (his width across the line, from his hip to the top of his
## head ducked: SCREEN_ACROSS lines at each of SCREEN_HEIGHTS) the threat's lines meet something
## solid close to him (within HUGGING): 0..1. `own` (variant D's `own_cover`, #583): a line stopped
## first far from him is asked again from his end (`_near_him`, one batch).
static func screen_share(space: PhysicsDirectSpaceState3D, at: Vector3, threat_eye: Vector3, exclude: Array[RID], own := false) -> float:
	var to := threat_eye - at
	to.y = 0.0
	var side := to.normalized().cross(Vector3.UP) if to.length() > 0.01 else Vector3.RIGHT
	var froms := PackedVector3Array()
	var tos := PackedVector3Array()
	for h: float in SCREEN_HEIGHTS:
		for i in SCREEN_ACROSS:
			var off := lerpf(-SHOULDERS, SHOULDERS, float(i) / (SCREEN_ACROSS - 1))
			froms.append(threat_eye)
			tos.append(at + side * off + Vector3.UP * h)
	_ask(froms.size())
	var t := Sight.lines(space, froms, tos, Layers.WORLD, exclude)
	var kinds := Sight.kinds()
	var stopped := 0
	var back_from := PackedVector3Array()
	var back_to := PackedVector3Array()
	for k in t.size():
		if t[k] < 1.0 and kinds[k] != Sight.KIND_CHARACTER and (1.0 - t[k]) * froms[k].distance_to(tos[k]) < HUGGING:
			stopped += 1
		elif own and t[k] < 1.0:
			var n := (froms[k] - tos[k]).normalized()
			back_from.append(tos[k])
			back_to.append(tos[k] + n * minf(HUGGING, froms[k].distance_to(tos[k])))
	if not back_from.is_empty():
		_ask(back_from.size())
		var tb := Sight.lines(space, back_from, back_to, Layers.WORLD, exclude)
		var kb := Sight.kinds()
		for k in tb.size():
			if tb[k] < 1.0 and kb[k] != Sight.KIND_CHARACTER:
				stopped += 1
	return float(stopped) / t.size()


## The lines of `screen_share`: heights (m) over his feet, ducked (his hip, chest, the top of his
## head), and how many across his shoulders at each.
const SCREEN_HEIGHTS := [0.5, 0.75, 0.97]
const SCREEN_ACROSS := 9


## Is a man at `at` hidden from the threat at this height, all of him (his shoulders either side,
## not just a line down his middle)? The shot has to be stopped close to him.
## `own`: as `_blocked`'s (variant D's `own_cover`, #583).
static func hidden_at(space: PhysicsDirectSpaceState3D, at: Vector3, threat_eye: Vector3, height: float, exclude: Array[RID], far := false,
		own := false) -> bool:
	var to := threat_eye - at
	to.y = 0.0
	var side := to.normalized().cross(Vector3.UP) if to.length() > 0.01 else Vector3.RIGHT
	for off in [0.0, SHOULDERS, -SHOULDERS]:
		if not _blocked(space, at + side * float(off), threat_eye, height, exclude, far, [], own):
			return false
	return true


## Half the width of a man, crouched.
const SHOULDERS := 0.18


## A post (issue #531, OutlawBrain's variant D `posts`): something upright too narrow to hide him
## square on (a gallery post is 20 cm; `hidden_at` asks for 36), close in front of him, that hides
## him standing side-on (`PostPose`: his belly, chest and head on the line), with room to see and
## point his gun past its edge on his right as he looks at the threat (the pose is that way round),
## and the threat within his forearm's reach up or down (`PostPose.POINT_ARC`). {} if not, else the
## spot as `evaluate` gives it, {narrow, post, post_w} added; he shoots from where he stands.
static func _narrow(space: PhysicsDirectSpaceState3D, at: Vector3, threat_eye: Vector3, exclude: Array[RID], far := false,
		own := false) -> Dictionary:
	var to := threat_eye - at
	to.y = 0.0
	if to.length() < 0.5:
		return {}
	var fwd := to.normalized()
	var side := fwd.cross(Vector3.UP)  # his right, side-on with the threat at his left
	var gun := at + Vector3.UP * NARROW_GUN
	var pitch := rad_to_deg(atan2(threat_eye.y - gun.y, Vector2(threat_eye.x - gun.x, threat_eye.z - gun.z).length()))
	if absf(pitch) > PostPose.POINT_ARC - NARROW_ARC_SPARE:
		return {}
	# It's close in front of him: the line to his chest stopped within arm's length.
	var chest := at + Vector3.UP * NARROW_HEIGHTS[NARROW_CHEST]
	_ask()
	var t := Sight.cast(space, threat_eye, chest, Layers.WORLD, exclude)
	if t >= 1.0:
		return {}
	var d := INF if Sight.hit_kind() == Sight.KIND_CHARACTER else (1.0 - t) * threat_eye.distance_to(chest)
	if d > NARROW_NEAR and own:
		d = _near_him(space, chest, threat_eye, exclude, NARROW_NEAR + 0.01)  # past the threat's own cover
	if d > NARROW_NEAR:
		return {}
	for h: float in NARROW_HEIGHTS:
		if not _blocked(space, at, threat_eye, h, exclude, far, [], own):
			return {}
	# How wide it is across the line at his chest, either side of him.
	var lo := 0.0
	var hi := 0.0
	for sgn: float in [1.0, -1.0]:
		for k in range(1, NARROW_SCAN + 1):
			var off := sgn * NARROW_STEP * k
			if not _blocked(space, at + side * off, threat_eye, NARROW_HEIGHTS[NARROW_CHEST], exclude, far, [], own):
				break
			if sgn > 0.0:
				hi = off
			else:
				lo = off
	var w := hi - lo + NARROW_STEP
	if w < NARROW_MIN:
		return {}
	# Onto the middle of its shadow (a spot at the shadow's edge is in the open as soon as the man
	# takes a step), and check it again there.
	var mid := (hi + lo) * 0.5
	if absf(mid) > 0.005:
		var g: Variant = _ground(space, at + side * mid, exclude)
		if g == null or absf((g as Vector3).y - at.y) > 0.1 or not _room(space, g, exclude):
			return {}
		at = g
		hi -= mid
		lo -= mid
		for h: float in NARROW_HEIGHTS:
			if not _blocked(space, at, threat_eye, h, exclude, far, [], own):
				return {}
	# Past its edge on his right: his eye leaning out, his gun hand across him.
	var edge := hi + NARROW_STEP * 0.5
	if not _sees(space, at + side * (edge + 0.08) + Vector3.UP * NARROW_EYE, threat_eye, exclude) \
			or not _sees(space, at + side * (edge + 0.1) + Vector3.UP * NARROW_GUN, threat_eye, exclude):
		return {}
	# Its foot, its middle (a post as deep as it's wide).
	var post := at + fwd * (d - w * 0.5)
	return {"at": at, "low": false, "peek": at, "crouch_ok": false, "lie": false, "narrow": true, "post": post, "post_w": w}


## Still hidden at a post: the post (its foot `post`, `width` across) still between the threat's eye
## and his trunk (`at`), seen from above: the line between them passes through it, his trunk well in
## behind it; and something there on the line to his chest (the post not shot away). Not the first
## thing the line meets: a careful man crouched behind his own cover a pace or two off stops that
## line by himself (the lab, #531: most of the early drops at a post were that), and the post still
## hides him. His head leans out past it on purpose.
static func hidden_narrow(space: PhysicsDirectSpaceState3D, at: Vector3, threat_eye: Vector3, exclude: Array[RID], post: Vector3,
		width: float) -> bool:
	var e := Vector2(threat_eye.x, threat_eye.z)
	var m := Vector2(at.x, at.z)
	var c := Vector2(post.x, post.z)
	var line := m - e
	if line.length() < 0.5:
		return false
	var k := (c - e).dot(line) / line.length_squared()
	if k <= 0.0 or k >= 1.0:
		return false  # the post's not between you
	if (e + line * k).distance_to(c) > width * 0.5 - NARROW_MARGIN:
		return false  # the line's past its edge: he's seen round it
	var chest := at + Vector3.UP * NARROW_HEIGHTS[NARROW_CHEST]
	_ask()
	return Sight.cast(space, threat_eye, chest, Layers.WORLD, exclude) < 1.0


## How far inside the post's edge (m) the line to his trunk has to pass (`hidden_narrow`).
const NARROW_MARGIN := 0.02


## A post (`_narrow`): the heights that have to be hidden standing side-on (his thighs, belly, chest
## and head: the rig's abdomen runs 1.0-1.16, the chest to 1.37, the eyes ~1.6; a rail open below
## is no post); his eye and gun hand past
## its edge (PostPose's, ~1.55 and ~1.15); no further in front of him than this (m: right up to
## it, his shoulder on it); at least this wide (m; a man side-on is ~0.25 deep, the pose hides
## 63-82% of him behind 0.2); scanned for its width in steps of this either side; the threat no
## more than POINT_ARC less this (degrees) up or down from his gun.
const NARROW_HEIGHTS := [0.5, 1.0, 1.3, 1.55]
const NARROW_CHEST := 2
const NARROW_EYE := 1.55
const NARROW_GUN := 1.15
const NARROW_NEAR := 0.7
const NARROW_MIN := 0.14
const NARROW_STEP := 0.04
const NARROW_SCAN := 7
const NARROW_ARC_SPARE := 5.0
## How a post scores against other cover (`_score`): a wall (+0.5) less this, so below a wall and
## just above a trough: it hides most of him all the time, never all of him.
const NARROW_SCORE := -0.4
## A screen (a balustrade, `_screen_spot`): below a trough.
const SCREEN_SCORE := -0.3


## `asked`: [t, kind] of its first line, already asked (`_first_lines`).
## `own` (variant D's `own_cover`, #583): what stops the line near him counts whatever's first on it.
static func _blocked(space: PhysicsDirectSpaceState3D, at: Vector3, threat_eye: Vector3, height: float, exclude: Array[RID], far := false,
		asked := [], own := false) -> bool:
	var target := at + Vector3.UP * height
	var t: float
	var kind: int
	if asked.is_empty():
		_ask()
		t = Sight.cast(space, threat_eye, target, Layers.WORLD, exclude)
		kind = Sight.hit_kind() if t < 1.0 else Sight.KIND_OTHER
	else:
		t = asked[0]
		kind = asked[1]
	if t >= 1.0:
		return false
	var dist := threat_eye.distance_to(target)
	var d := INF if kind == Sight.KIND_CHARACTER else (1.0 - t) * dist  # a man first on the line hides nobody
	if d < HUGGING:
		return true
	var reach := dist * HUGGING_SHARE if far else 0.0
	if own and d >= maxf(HUGGING, reach):
		# The first thing on the line is far from him (the threat's own cover, a man): is there
		# something near him on it too? (Variant D's `own_cover`, #583.)
		d = _near_him(space, target, threat_eye, exclude, maxf(HUGGING, reach))
		if d < HUGGING:
			return true
	if d >= reach:
		return false
	# Further off than arm's length: only something wide (a wall, a building's corner, not a crate
	# across the street), that still hides him from a pace either side of where the threat stands.
	var side := (target - threat_eye).cross(Vector3.UP)
	if side.length() < 0.01:
		return true
	side = side.normalized() * PACE
	for s: Vector3 in [side, -side]:
		_ask()
		var t2 := Sight.cast(space, threat_eye + s, target, Layers.WORLD, exclude)
		var d2 := INF if t2 >= 1.0 or Sight.hit_kind() == Sight.KIND_CHARACTER else (1.0 - t2) * (threat_eye + s).distance_to(target)
		if own and t2 < 1.0 and d2 >= reach:
			d2 = _near_him(space, target, threat_eye + s, exclude, reach)
		if d2 >= reach:
			return false
	return true


## How far (m) from `target` (a point on him) the nearest solid on the line back to `eye` is, looked
## for no further than `within`; INF if nothing (or only a man) is there. A ray from him, so the
## first thing it meets is what's near him, whatever stands nearer the eye (variant D's
## `own_cover`, #583: the careful man's own crate or bar, first on the line from his eye, isn't the
## gunman's cover, and doesn't make the gunman's cover any less).
static func _near_him(space: PhysicsDirectSpaceState3D, target: Vector3, eye: Vector3, exclude: Array[RID], within: float) -> float:
	var to := eye - target
	var n := to.length()
	if n < 0.01:
		return INF
	var span := minf(within, n)
	_ask()
	var t := Sight.cast(space, target, target + to / n * span, Layers.WORLD, exclude)
	if t >= 1.0 or Sight.hit_kind() == Sight.KIND_CHARACTER:
		return INF
	return t * span


static func _sees(space: PhysicsDirectSpaceState3D, from: Vector3, threat_eye: Vector3, exclude: Array[RID]) -> bool:
	_ask()
	var t := Sight.cast(space, from, threat_eye, Layers.WORLD, exclude)
	return t >= 1.0 or Sight.hit_kind() == Sight.KIND_CHARACTER or (1.0 - t) * from.distance_to(threat_eye) < 0.5


## Ground under a point (the floor, the boardwalk), or null.
static func _ground(space: PhysicsDirectSpaceState3D, p: Vector3, exclude: Array[RID]) -> Variant:
	_ask()
	var from := p + Vector3.UP * 0.6
	var to := p + Vector3.DOWN * 0.6
	var t := Sight.cast(space, from, to, Layers.WORLD, exclude)
	if t >= 1.0 or Sight.hit_normal().y < 0.7:
		return null
	return from + (to - from) * t


## Room for a man there (nothing solid in his way from the knee to the chest).
static func _room(space: PhysicsDirectSpaceState3D, at: Vector3, exclude: Array[RID]) -> bool:
	var shape := SphereShape3D.new()
	shape.radius = 0.22
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = Layers.WORLD
	q.exclude = exclude
	for h in [0.45, 0.95]:
		q.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * h)
		_ask()
		if not space.intersect_shape(q, 1).is_empty():
			return false
	return true


## The floor under a point, a step up to a porch's height above it or below it (null if none).
static func _floor_under(space: PhysicsDirectSpaceState3D, p: Vector3, exclude: Array[RID]) -> Variant:
	_ask()
	var from := p + Vector3.UP * LEVELS
	var to := p + Vector3.DOWN * LEVELS
	var t := Sight.cast(space, from, to, Layers.STAND, exclude)
	if t >= 1.0 or Sight.hit_normal().y < 0.7:
		return null
	return from + (to - from) * t


## How far up or down (m) a spot may be from him when he knows the town's ways (a porch is 0.78).
const LEVELS := 1.0
## A way round by the town's ways may be this many times as long as the straight line, plus this.
const WAY_LONGER := 1.6
const WAY_EXTRA := 6.0
## ... or this much more for a man who'll run the long way round to it (OutlawBrain's variant D:
## round the end of a long bar to get behind it; Search's `ctx.way_extra`).
const WAY_EXTRA_FAR := 12.0
## The places nearest a spot he'll try reaching it from.
const TOWN_NEAREST := 4
## Spare metres in `_way_reach` for the climb along a way (a storey's stair is ~3 m up).
const WAY_RISE := 10.0


## The way there by the town's places (in at the door, down the steps), if there's one not much
## longer than the straight line `r`; [] if not.
static func _town_way(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, exclude: Array[RID], places: Waypoints,
		r: float, ctx: Dictionary) -> Array[Vector3]:
	# His ways to every place, worked out once a search (`ctx`).
	if not ctx.has("routes"):
		ctx.routes = places.routes_from(space, from, exclude, _way_reach(ctx))
	var routes: Dictionary = ctx.routes
	# Nearest `to` first, by the engine's own sort of [distance², order, name] (a script comparator
	# here was most of a spot's routing in the valley's fights; #1374).
	var near: Array = []
	var seq := 0
	for n: StringName in routes:
		near.append([(places.points[n] as Vector3).distance_squared_to(to), seq, n])
		seq += 1
	near.sort()
	var way: Array[Vector3] = []
	for e: Array in near.slice(0, TOWN_NEAREST):
		var n: StringName = e[2]
		var at_place: Vector3 = places.points[n]
		if absf(at_place.y - to.y) < 0.6 and Waypoints._walkable(space, at_place, to, exclude):
			way.assign(routes[n])
			way.append(to)
			break
	if way.is_empty():
		return []
	var length := 0.0
	var at := from
	for w in way:
		length += Vector2(w.x - at.x, w.z - at.z).length()
		at = w
	if length > r * WAY_LONGER + float(ctx.get("way_extra", WAY_EXTRA)):
		return []
	return way


## How far a way to any spot of this search may run (m), for `routes_from`'s `reach`: the longest
## `_town_way` keeps (its furthest spot's `r` by WAY_LONGER, and the extra), and WAY_RISE spare for
## stairs (that check is level metres; the routes' are along the slope). INF when the spots aren't
## bounded (Cover.find). Exact: a place further off can only start a way it would throw out (#1119).
static func _way_reach(ctx: Dictionary) -> float:
	if not ctx.has("max_r"):
		return INF
	return float(ctx.max_r) * WAY_LONGER + float(ctx.get("way_extra", WAY_EXTRA)) + WAY_RISE


## How to get there on foot: straight if he can, else round the thing in the way by one point
## off to the side. The points to walk through, ending at `to`; [] if there's no way.
static func route(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, exclude: Array[RID]) -> Array[Vector3]:
	var ask := RouteAsk.new(space, from, to, exclude)
	while not ask.step():
		pass
	return ask.result


## `route`, a query a `step()` (a sweep or a look at the ground), for the spread cover search
## (Pick's ROUTE): up to 13 sweeps, and in saloon B's fight one route was 15-52 ms of a step
## (#1374). The same questions in the same order: the same way. `result` once `step()` is true.
class RouteAsk:
	extends RefCounted
	const OFFSETS := [1.2, -1.2, 2.0, -2.0, 3.0, -3.0]
	var result: Array[Vector3] = []
	var _space: PhysicsDirectSpaceState3D
	var _from: Vector3
	var _to: Vector3
	var _exclude: Array[RID]
	var _i := -1  # -1 the straight line, then each offset to the side
	var _phase := 0  # 0 the ground there, 1 the sweep to it, 2 the sweep on from it
	var _mid: Vector3
	var _side: Vector3
	var _wp: Vector3

	func _init(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, exclude: Array[RID]) -> void:
		_space = space
		_from = from
		_to = to
		_exclude = exclude

	func step() -> bool:
		if _i < 0:
			if Cover.path_clear(_space, _from, _to, _exclude):
				result = [_to]
				return true
			var flat := (_to - _from) * Vector3(1, 0, 1)
			_side = flat.normalized().cross(Vector3.UP)
			_mid = _from + flat * 0.5
			_i = 0
			_phase = 0
			return false
		if _i >= OFFSETS.size():
			return true  # no way round: []
		match _phase:
			0:
				var g: Variant = Cover._ground(_space, _mid + _side * float(OFFSETS[_i]), _exclude)
				if g == null:
					_i += 1
				else:
					_wp = g
					_phase = 1
			1:
				if Cover.path_clear(_space, _from, _wp, _exclude):
					_phase = 2
				else:
					_i += 1
					_phase = 0
			2:
				if Cover.path_clear(_space, _wp, _to, _exclude):
					result = [_wp, _to]
					return true
				_i += 1
				_phase = 0
		return _i >= OFFSETS.size()


## Can he get from one spot to the other on foot, in a straight line?
static func path_clear(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, exclude: Array[RID], radius := 0.22) -> bool:
	var shape := SphereShape3D.new()
	shape.radius = radius
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = Layers.WORLD
	q.exclude = exclude
	q.transform = Transform3D(Basis.IDENTITY, from + Vector3.UP * 0.75)
	q.motion = (to - from) * Vector3(1, 0, 1)
	_ask()
	var frac := space.cast_motion(q)
	return frac[0] >= 0.98
