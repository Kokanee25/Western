class_name Senses
extends Node
## What a person knows about the people round him, from what he can see and hear. Not a radar:
## eyes that look where he's facing (sharp ahead, dim at the edges, nothing behind), need a clear
## line and enough light, and pick a man out faster when he's close, moving and standing tall;
## ears that hear gunfire across town, footsteps close by and speech, muffled through walls and
## only roughly where. What he's seen stays as where and when he last saw you. A sound tells him
## who made it only if he can see him make it; otherwise it's a sound from over there (`sounds`).
## Child of a HumanBody. Ticks a few times a second.
##
## How far he can pick a man out goes with the light falling on that man (`SightLight`: the sky's
## where it reaches him, and the lamps'), not with his own.
##
## Other systems ask: `sees(node)`, `knows(node)`, `last_known(node)`, `aware_of(node)` (0..1).

signal spotted(who: Node3D)
## A sound heard: roughly where, what it was, and who made it if he saw (null if he didn't).
signal heard(at: Vector3, kind: StringName, who: Node)
signal lost(who: Node3D)

const TICK := 0.12
## A slowed man's looks come no further apart than a man's who ticks every this many ticks (the far band's 4),
## however seldom he ticks (PeopleTick's `idle_every`, #2145).
const OFTEN := 4
## Half-angles of the view (degrees): sharp ahead, peripheral out to the side.
const FOVEA := 35.0
const PERIPHERAL := 100.0
## How fast awareness of a man in plain view builds (per second, close up, straight ahead).
const NOTICE_RATE := 3.0

## Knowledge per person: {seen (bool now), awareness 0..1, last_pos, last_time (s, game clock),
## heard_pos, heard_time, counted (the calm looks)}.
var known := {}
## Sounds he heard and couldn't put to anyone, newest last: {at (his guess), kind, time}. A shot in
## the next building doesn't come with a name (the perception lab's baseline, 2026-10-22: every
## listener knew who had fired).
var sounds: Array[Dictionary] = []
const SOUNDS_KEPT := 8
var body: HumanBody
## The sky's light (0 night .. 1 day): the day cycle's, unless set (tests). Lamps add to it where
## they reach (`light_on`).
var light := -1.0

var _t := 0.0
## The while between his last look and the next as it was set (TICK, or TICK times his band's).
var _every_t := TICK
var _clock := 0.0
var _rng := RandomNumberGenerator.new()
var _day: Node


func _ready() -> void:
	set_physics_process(true)  # its switch (PeopleTick ticks it while on)
	body = get_parent() as HumanBody
	_rng.seed = (body.rng_seed if body else 1) * 13 + 5
	_t = _rng.randf() * TICK  # stagger people's ticks
	Events.noise.connect(_on_noise)


## Ticked by PeopleTick after his body, in his order (HumanBody.add_ticker); the engine calls no
## _physics_process here, and physics processing on is its switch, as before.
func _enter_tree() -> void:
	var man := get_parent() as HumanBody
	if man:
		man.add_ticker(self)


func _exit_tree() -> void:
	var man := get_parent() as HumanBody
	if man:
		man.remove_ticker(self)


func tick(delta: float) -> void:
	var t := Prof.start()
	_physics_step(delta)
	Prof.stop(&"senses", t)


func _physics_step(delta: float) -> void:
	_clock += delta
	# A far man (PeopleTick's bands) looks round as many times less often as he's ticked, each look
	# taking in the time since the last; nearer again, he looks within a near man's while.
	var every := mini(body.tick_every, OFTEN) if body != null else 1
	var cut := _t - TICK * every
	if cut > 0.0:
		_t -= cut
		_every_t -= cut
	_t -= delta
	if _t > 0.0:
		return
	var dt := _every_t - _t
	_every_t = TICK * every
	_t = _every_t
	_forget_gone()
	if body == null or not is_instance_valid(body) or not body.physiology.is_conscious():
		var entries := known.values()
		var steps := 0
		for k: Dictionary in entries:
			k.seen = false
			steps += 1
			if steps > entries.size():  # can't happen; the nightly soak froze on this line (2026-10-14)
				push_error("Senses: walked %d of %d entries (%d known)" % [steps, entries.size(), known.size()])
				break
		return
	_look(dt)


## The people he knew of who've left the world (rode out, freed). Never walk `known` itself while
## one might be in it: a Dictionary keyed by a freed object can walk round in a circle for ever in
## Godot 4.7 once new people take the freed ones' places in memory (the nightly soak froze on
## line 61's loop here, 2026-10-14; the same in a 30-line script). Erased through a copy of the
## keys, which is safe.
func _forget_gone() -> void:
	for who: Variant in known.keys():
		if not is_instance_valid(who):
			known.erase(who)


## The time on his own clock (seconds since he came into the world).
func now() -> float:
	return _clock


func sees(who: Node) -> bool:
	return known.has(who) and known[who].seen


func aware_of(who: Node) -> float:
	return known[who].awareness if known.has(who) else 0.0


## Does he know about this man at all (has he seen or heard him)?
func knows(who: Node) -> bool:
	return known.has(who) and (known[who].awareness >= 1.0 or known[who].heard_time > -INF)


## Where he thinks the man is: where he is if he can see him, else where he last saw or heard him.
func last_known(who: Node) -> Vector3:
	if not known.has(who):
		return Vector3.INF
	var k: Dictionary = known[who]
	if k.seen:
		return (who as Node3D).global_position
	if k.last_time >= k.heard_time:
		return k.last_pos
	return k.heard_pos


## The newest sound he couldn't put to anyone, of one of `kinds` (any if empty), heard within the
## last `within` seconds: {at, kind, time}, or {} if none.
func last_sound(kinds: Array = [], within := INF) -> Dictionary:
	for i in range(sounds.size() - 1, -1, -1):
		var s: Dictionary = sounds[i]
		if _clock - float(s.time) > within:
			break
		if kinds.is_empty() or kinds.has(s.kind):
			return s
	return {}


## Roughly where someone is without seeing him (a shot came from over there): noted as heard.
func note(who: Node, at: Vector3, error := 1.5) -> void:
	if who == null or who == body:
		return
	var k := _entry(who)
	k.heard_pos = at + Vector3(_rng.randf_range(-error, error), 0.0, _rng.randf_range(-error, error))
	k.heard_time = _clock


## Seconds since he last saw or heard him (INF if never).
func since_known(who: Node) -> float:
	if not known.has(who):
		return INF
	var k: Dictionary = known[who]
	if k.seen:
		return 0.0
	return _clock - maxf(k.last_time, k.heard_time)


## Seconds since he last saw him (INF if never).
func since_seen(who: Node) -> float:
	if not known.has(who) or known[who].last_time == -INF:
		return INF
	return 0.0 if known[who].seen else _clock - known[who].last_time


func _entry(who: Node) -> Dictionary:
	if not known.has(who):
		known[who] = {"seen": false, "awareness": 0.0, "last_pos": Vector3.INF, "last_time": -INF,
				"heard_pos": Vector3.INF, "heard_time": -INF}
		# (`counted`, the looks' summed time when this pair was last looked at, is set by `_look`.)
	return known[who]


## His eye, in the world. Bladed behind a post (#531) it's his leading eye itself, leaned out past
## the post's edge a few centimetres (PostPose), not his head's middle, still behind it.
func eye() -> Vector3:
	# (not once he's gone limp: his pose still reads post, but the pivots went with the rig, #671)
	if body.pose == &"post" and body.pivots.has(&"head"):
		return PostPose.eye_now(body)
	var head := body.parts.get(&"head") as Node3D
	return head.global_position + Vector3.UP * 0.04 if head else body.global_position + Vector3.UP * 1.62


func facing() -> Vector3:
	var head := body.parts.get(&"head") as Node3D
	var f := -(head.global_basis.z if head else body.global_basis.z)
	return f.normalized()


func _light() -> float:
	if light >= 0.0:
		return light
	if _day == null or not is_instance_valid(_day):
		_day = get_tree().get_first_node_in_group(&"day_cycle")
	return clampf(_day.call(&"get_daylight"), 0.0, 1.0) if _day else 1.0


## The light on him (lux): the sky's where it reaches him and every lamp's that does.
func light_on(who: Node3D) -> float:
	return SightLight.lux_on(who, _light())


## How far off he could pick this man out in the light on him (m).
func range_to(who: Node3D) -> float:
	return SightLight.range_of(who, _light())


static var _tick_tuning: PeopleTickTuning
## The A/B switch for the look's maths inline (perf_bench `--flat-ab`, with HumanBody.flat_skeleton):
## off, `_plainness` is called a point. The same answers either way. (The script's look: with the
## plugin, `native_look` off.)
static var flat_look := true
## The plugin's LookCore (look.rs): the look's maths native (sixty-people step 16, #1717); null without
## the plugin (`--no-native`), and then the script's. `native_look` its A/B switch (perf_bench
## `--native-look-ab`, tests): the same answers either way.
static var look_core: Object = ClassDB.instantiate(&"LookCore") if ClassDB.class_exists(&"LookCore") else null
static var native_look := true


static func _calm_look_every() -> int:
	if _tick_tuning == null:
		_tick_tuning = load("res://config/people_tick.tres")
	return maxi(_tick_tuning.calm_look_every, 1)


## Look round: for everyone who could be seen, how plainly, and awareness building or fading.
## A calm man looks at another calm man only every `calm_look_every`th look (PeopleTick's tuning),
## taking in the time between (`k.counted`): what one sees of the other builds as fast (#881).
##
## Shared (#1439): the men looked at are this frame's list (`PeopleGrid`), only those within his
## reach, and those he still has in mind (aware of, or seeing) wherever they are, so their
## awareness fades and they're lost as before; a man out of reach he's never had in mind is left
## alone (nothing about him would change). What each man shows (his points, his light, his pace)
## is taken once a frame for every look; every line the look needs is asked of Sight in one batch
## (a second only for a man not plainly seen by his plainest point), and the answers are what
## `_visibility` gives one man at a time (tests/test_senses.gd holds it).
func _look(dt: float) -> void:
	var calm_every := _calm_look_every() if body.tick_calm else 1
	var from := eye()
	var fwd := facing()
	var space := World.space(body)
	var far := SightLight.tune().range_day + 2.0
	if SightLight.air_m < INF and SightLight.open_sky(body):
		far = minf(far, SightLight.air_m)  # (`try weather`: out in the dust himself)
	var day := _light()
	_looks += 1
	_dt_sum += dt
	var idx := PeopleGrid.near(get_tree(), from, far)
	# Who he'll look at, in order (their places in this frame's list, and whether each is in his
	# mind), each one's points taken (`PeopleGrid.shown`); then the maths over them, flat, reading
	# the grid's arrays through locals (sixty-people step 5: a static array read is a copy a read,
	# and `_plainness` called a point was a third of the look's own time).
	var cand := PackedInt32Array()
	var cand_minded := PackedByteArray()
	# Those within his reach, then (only if some he has in mind weren't among them) those beyond.
	var minded_in_reach := 0
	var list := idx
	for pass_no in 2:
		if pass_no == 1:
			if minded_in_reach >= _minded.size():
				break
			list = _minded_beyond(idx)
		for i: int in list:
			var who: Node3D = PeopleGrid.people[i]
			if who == body or not is_instance_valid(who) or not who.is_inside_tree():
				continue
			var minded := _minded.has(who.get_instance_id())
			if minded and pass_no == 0:
				minded_in_reach += 1
			# A calm man looks at another only on their turn (each pair its own: his look's count and
			# the other's place in the tick), taking in the time since the last (below).
			if calm_every > 1 and who is HumanBody and (who as HumanBody).tick_calm \
					and (_looks + (who as HumanBody).tick_index) % calm_every != 0:
				continue
			PeopleGrid.shown(i, day)
			cand.append(i)
			cand_minded.append(1 if minded else 0)
	if look_core != null and native_look:
		_look_native(dt, calm_every, from, fwd, far, space, cand, cand_minded)
		return
	var people := PeopleGrid.people
	var lit := PeopleGrid.lit
	var reach := PeopleGrid.reach
	var point_at := PeopleGrid.point_at
	var point_n := PeopleGrid.point_n
	var points := PeopleGrid.points
	# Each man looked at this time, a row each: him, his entry, the time taken in, his place in
	# the list, and his points in `pts` (the first, -1 for none in view; how many).
	var rows: Array[Node3D] = []
	var entries: Array[Dictionary] = []
	var pair_dts := PackedFloat64Array()
	var at := PackedInt32Array()
	var first := PackedInt32Array()
	var count := PackedInt32Array()
	var pts := PackedVector3Array()  # every point that could show a man, all men's together
	var vs := PackedFloat64Array()  # how plainly each would, with a clear line
	var owner_row := PackedInt32Array()  # whose (row)
	var cone := PERIPHERAL + 25.0
	for c in cand.size():
		var i := cand[c]
		var minded := cand_minded[c] != 0
		var f := -1
		var n := 0
		# Out of reach, or plainly behind him (more than 3 m off, his head and pelvis are within
		# ~15 deg of his chest, so none could be in view): nothing to look at.
		var to := lit[i] - from
		var d := to.length()
		if d < far and (d < 3.0 or rad_to_deg(fwd.angle_to(to)) < cone):
			var range_m := reach[i]
			var p0 := point_at[i]
			var any := false
			f = pts.size()
			for j in point_n[i]:
				var p := points[p0 + j]
				# (`_plainness(p - from, fwd, range_m)`, inline; off, the A/B's "before".)
				var pt := p - from
				var pd := pt.length()
				var v := 0.0
				if not flat_look:
					v = _plainness(pt, fwd, range_m)
				elif pd <= range_m and pd >= 0.01:
					var ang := rad_to_deg(fwd.angle_to(pt))
					if ang <= PERIPHERAL:
						var cv := 1.0 if ang <= FOVEA else lerpf(0.35, 0.05, (ang - FOVEA) / (PERIPHERAL - FOVEA))
						var dist := clampf(1.0 - pd / range_m, 0.0, 1.0)
						dist = dist * dist * 0.8 + 0.2 * float(pd < range_m * 0.5)
						v = cv * dist
				any = any or v > 0.0
				pts.append(p)
				vs.append(v)
				owner_row.append(rows.size())
			n = pts.size() - f
			if not any:
				pts.resize(f)
				vs.resize(f)
				owner_row.resize(f)
				f = -1
				n = 0
		if f < 0 and not minded:
			continue  # out of view and out of mind: nothing about him would change
		var who := people[i]
		var k := _entry(who)
		# The time taken in: since this pair's last look (every look's, summed), or for a man he
		# wasn't minding, no more than the pair's turn (what it was owed was let go each turn).
		var since := _dt_sum - float(k.get("counted", _dt_sum - dt))
		var pair_dt := since if minded else minf(since, dt * calm_every)
		k.counted = _dt_sum
		rows.append(who)
		entries.append(k)
		pair_dts.append(pair_dt)
		at.append(i)
		first.append(f)
		count.append(n)
	var vis := _lines_for(rows, at, first, count, pts, vs, owner_row, from, space)
	_take_in(rows, entries, pair_dts, vis)


## What each man looked at made of him (`vis`: how plainly he showed, 0 not at all), over the time
## the pair's look took in: awareness built or faded, seen or lost.
func _take_in(rows: Array[Node3D], entries: Array[Dictionary], pair_dts: PackedFloat64Array, vis: PackedFloat64Array) -> void:
	for r: int in rows.size():
		var who := rows[r]
		var k := entries[r]
		var pair_dt := pair_dts[r]
		var was := k.seen as bool
		var v := vis[r]
		if v > 0.0:
			k.awareness = minf(float(k.awareness) + v * NOTICE_RATE * pair_dt, 1.0)
		else:
			k.awareness = maxf(float(k.awareness) - pair_dt * 0.05, 0.0)
		k.seen = v > 0.0 and k.awareness >= 1.0
		if k.seen or float(k.awareness) > 0.0:
			_minded[who.get_instance_id()] = who
		else:
			_minded.erase(who.get_instance_id())
		if k.seen:
			k.last_pos = who.global_position
			k.last_time = _clock
			if not was:
				spotted.emit(who)
		elif was:
			lost.emit(who)


## The look's maths native (`LookCore`, sixty-people step 16): who of `cand` he takes in and how
## plainly each point would show him, the lines' points picked and their answers taken, the same
## as the flat loop and `_lines_for` above; his entries, the lines and the glare through glass here.
func _look_native(dt: float, calm_every: int, from: Vector3, fwd: Vector3, far: float, space: Object,
		cand: PackedInt32Array, cand_minded: PackedByteArray) -> void:
	var keep: PackedInt32Array = look_core.look(from, fwd, far, PERIPHERAL + 25.0, cand, cand_minded, PeopleGrid.lit,
			PeopleGrid.reach, PeopleGrid.point_at, PeopleGrid.point_n, PeopleGrid.points)
	var people := PeopleGrid.people
	var rows: Array[Node3D] = []
	var entries: Array[Dictionary] = []
	var pair_dts := PackedFloat64Array()
	for c: int in keep:
		var who := people[cand[c]]
		var k := _entry(who)
		# (As the flat loop's: the time since this pair's last look, a pair not minded its turn's.)
		var since := _dt_sum - float(k.get("counted", _dt_sum - dt))
		var pair_dt := since if cand_minded[c] != 0 else minf(since, dt * calm_every)
		k.counted = _dt_sum
		rows.append(who)
		entries.append(k)
		pair_dts.append(pair_dt)
	var pts: PackedVector3Array = look_core.pts()
	var owner_row: PackedInt32Array = look_core.owners()
	var through := PackedFloat64Array()
	through.resize(pts.size())
	through.fill(-1.0)
	var glare := PackedFloat64Array()
	for round_no in 2:
		var ask: PackedInt32Array = look_core.ask(round_no, through)
		if ask.is_empty():
			break
		_ask_lines(rows, ask, pts, owner_row, from, space, through)
		if not _glassy.is_empty():
			glare.resize(pts.size())
			for j: int in _glassy:
				glare[j] = _glare(rows[owner_row[j]])
		look_core.take(ask, through, glare)
	var vis: PackedFloat64Array = look_core.finish(PeopleGrid.speed, PeopleGrid.low)
	if keep_looks:
		last_looks.clear()
		var picks: PackedInt32Array = look_core.picks()
		for r: int in rows.size():
			last_looks[rows[r].get_instance_id()] = [vis[r], picks[r]]
	_take_in(rows, entries, pair_dts, vis)


## The men he has in mind who aren't in `idx` (beyond his reach), by their place in this frame's
## list, in its order; the gone let go of.
func _minded_beyond(idx: PackedInt32Array) -> PackedInt32Array:
	var looked := PackedByteArray()
	looked.resize(PeopleGrid.people.size())
	for i: int in idx:
		looked[i] = 1
	var out := PackedInt32Array()
	for id: int in _minded.keys():
		var who: Variant = _minded[id]
		if not is_instance_valid(who):
			_minded.erase(id)
			continue
		var i := PeopleGrid.index_of(who)
		if i >= 0 and looked[i] == 0:
			out.append(i)
	out.sort()
	return out


## The men he has in mind (aware of, or seeing), looked at wherever they are: instance id -> him.
## (By id, not keyed by the man: a Dictionary keyed by a freed object can walk round for ever.)
var _minded := {}
## His looks so far, and their times summed (a calm pair's turn, and the time it takes in).
var _looks := 0
var _dt_sum := 0.0
## Kept only when asked (tests).
var keep_looks := false
## The last look's answers, a man at a time (tests): his instance id -> [how plainly, which of his
## points (`points_on`), -1 none].
var last_looks := {}


## How plainly a point `to` (from his eye) would show a man, with a clear line: off to the side,
## far for the light on him (`range_m`). 0 out of view.
func _plainness(to: Vector3, fwd: Vector3, range_m: float) -> float:
	var d := to.length()
	if d > range_m or d < 0.01:
		return 0.0
	var ang := rad_to_deg(fwd.angle_to(to))
	if ang > PERIPHERAL:
		return 0.0
	var cone := 1.0 if ang <= FOVEA else lerpf(0.35, 0.05, (ang - FOVEA) / (PERIPHERAL - FOVEA))
	var dist := clampf(1.0 - d / range_m, 0.0, 1.0)
	dist = dist * dist * 0.8 + 0.2 * float(d < range_m * 0.5)
	return cone * dist


## Every row's visibility (`_visibility`'s answer for each man), its lines asked together: each
## man's plainest point first (one batch), then, for the men not plainly seen by it, their points
## that could still show them better (one more). A point less plain than what's already seen could
## never beat it, as in `_visibility`.
func _lines_for(rows: Array[Node3D], at: PackedInt32Array, first: PackedInt32Array, count: PackedInt32Array,
		pts: PackedVector3Array, vs: PackedFloat64Array, owner_row: PackedInt32Array, from: Vector3,
		space: Object) -> PackedFloat64Array:
	var n := rows.size()
	var out := PackedFloat64Array()
	out.resize(n)
	var pick := PackedInt32Array()  # the point each row's best came from (-1 none)
	pick.resize(n)
	pick.fill(-1)
	if keep_looks:
		last_looks.clear()
	var through := PackedFloat64Array()  # by point: -1 not asked, else 0 .. 1 (glass between)
	through.resize(pts.size())
	through.fill(-1.0)
	for round_no in 2:
		var ask := PackedInt32Array()
		for r: int in n:
			var f := first[r]
			if f < 0:
				continue
			if round_no == 0:
				var top := f
				for j in range(f + 1, f + count[r]):
					if vs[j] > vs[top]:
						top = j
				ask.append(top)
			else:
				# His others that could still beat what his plainest showed (none, if it was clear).
				for j in range(f, f + count[r]):
					if through[j] < 0.0 and vs[j] > out[r]:
						ask.append(j)
		if ask.is_empty():
			break
		_ask_lines(rows, ask, pts, owner_row, from, space, through)
		for j: int in ask:
			var r := owner_row[j]
			var v := vs[j]
			var th := through[j]
			if th < 1.0:
				v *= th * _glare(rows[r]) if th > 0.0 else 0.0
			# (Ties go to the point he'd have looked along first, as `_visibility` takes them.)
			if v > out[r] or (v == out[r] and v > 0.0 and pick[r] > j):
				out[r] = v
				pick[r] = j
	for r: int in n:
		var best := out[r]
		if best > 0.0:
			var i := at[r]
			best *= 0.6 + minf(PeopleGrid.speed[i] / 3.0, 1.0) * 0.8
			if PeopleGrid.low[i] != 0:
				best *= 0.55
			best = clampf(best, 0.0, 1.5)
		out[r] = best
		if keep_looks:
			last_looks[rows[r].get_instance_id()] = [best, pick[r] - first[r] if pick[r] >= 0 else -1]
	return out


## Sight's answer along each asked point's line (`through`): 0 a wall, `glass_seen` a pane, 1
## clear, as `Sight.see` gives it. One batch looks for the world and window glass together: a line
## that meets neither short of him is clear; one that meets the world first, blocked; one that
## meets a pane first is asked again of the world alone (a few). Lines to you are asked past your
## own capsule (you're on the world's layer), one at a time.
func _ask_lines(rows: Array[Node3D], ask: PackedInt32Array, pts: PackedVector3Array, owner_row: PackedInt32Array,
		from: Vector3, space: Object, through: PackedFloat64Array) -> void:
	const NEAR := 0.15
	_glassy.clear()
	var batch := PackedInt32Array()
	var tos := PackedVector3Array()
	for j: int in ask:
		var who := rows[owner_row[j]]
		if who is CollisionObject3D:
			var th := _see(from, pts[j], who, space as PhysicsDirectSpaceState3D)
			through[j] = th
			if th > 0.0 and th < 1.0:
				_glassy.append(j)
			continue
		var len := from.distance_to(pts[j])
		if len <= NEAR:
			through[j] = 1.0
			continue
		batch.append(j)
		tos.append(pts[j])
	if batch.is_empty():
		return
	var glass := SightLight.tune().glass_seen
	var froms := PackedVector3Array()
	froms.resize(tos.size())
	froms.fill(from)
	Prof.count(&"q_senses", batch.size())
	var t := Prof.start()
	var hit := Sight.lines(space, froms, tos, Layers.WORLD | Layers.SIGHT_GLASS)
	var kinds := Sight.kinds()
	var panes := PackedInt32Array()  # into batch: a pane met first
	for b in batch.size():
		var upto := 1.0 - NEAR / from.distance_to(tos[b])
		# Nothing met short of `NEAR` before him (as `Sight.clear` has it).
		if hit[b] > upto * (1.0 + 1e-6) + 1e-9:
			through[batch[b]] = 1.0
		elif kinds[b] == Sight.KIND_GLASS:
			panes.append(b)
		else:
			through[batch[b]] = 0.0
	if not panes.is_empty():
		var pf := PackedVector3Array()
		var pt := PackedVector3Array()
		for b: int in panes:
			pf.append(from)
			pt.append(tos[b])
		Prof.count(&"q_senses", panes.size())
		var w := Sight.lines(space, pf, pt, Layers.WORLD)
		for c in panes.size():
			var b := panes[c]
			var upto := 1.0 - NEAR / from.distance_to(tos[b])
			through[batch[b]] = glass if w[c] > upto * (1.0 + 1e-6) + 1e-9 else 0.0
			if through[batch[b]] > 0.0 and through[batch[b]] < 1.0:
				_glassy.append(batch[b])
	Prof.stop(&"lines_senses", t)


## The points `_ask_lines` last found through a pane (between 0 and 1: their glare is asked).
var _glassy := PackedInt32Array()


## Which of his points (`points_on`) the last `_visibility` saw him best by (-1 none).
var _vis_pick := -1


## 0 (can't see him) .. 1 (plain as day, close, ahead of him). Needs a clear line to his head or
## chest; less for being off to the side, far (for the light on him: `range_m`), still, or down low.
func _visibility(who: Node3D, from: Vector3, fwd: Vector3, range_m: float, space: PhysicsDirectSpaceState3D) -> float:
	var targets := points_on(who)
	var best := 0.0
	_vis_pick = -1
	for pi in targets.size():
		var p := targets[pi]
		var v := _plainness(p - from, fwd, range_m)
		if v <= 0.0:
			continue
		# The line looked along only for a point that would show him better than one already seen.
		if v <= best:
			continue
		var through := _see(from, p, who, space)
		if through < 1.0:
			v *= through * _glare(who) if through > 0.0 else 0.0
			if v <= best:
				continue
		best = v
		_vis_pick = pi
	if best <= 0.0:
		return 0.0
	# Movement catches the eye; a man crouched or lying still is easy to miss.
	var speed := speed_of(who)
	best *= 0.6 + minf(speed / 3.0, 1.0) * 0.8
	if is_low(who):
		best *= 0.55
	return clampf(best, 0.0, 1.5)


static func points_on(who: Node3D) -> Array[Vector3]:
	if who is Player:
		var cam := (who as Player).camera
		return [cam.global_position, who.global_position + Vector3.UP * (0.9 if (who as Player).is_crouching else 1.2)]
	if who is HumanBody:
		var h := who as HumanBody
		var out: Array[Vector3] = []
		for sid: StringName in [&"head", &"chest", &"pelvis"]:
			var part := h.parts.get(sid) as Node3D
			if part:
				out.append(part.global_position)
		return out
	return [who.global_position + Vector3.UP * 1.2]


## Asked of Sight (the sight service, docs/briefs/more-cores.md step 3); `space` is Jolt's, Sight
## knows it. 1 a clear line, 0 none, between for one through a window pane (issue #565).
func _see(from: Vector3, to: Vector3, who: Node3D, space: PhysicsDirectSpaceState3D) -> float:
	var ex: Array[RID] = []
	if who is CollisionObject3D:
		ex.append((who as CollisionObject3D).get_rid())
	Prof.count(&"q_senses")
	# Timed on its own (`lines_senses`): what one batch of the tick's lines could save at most
	# (more-cores step 4, "The design" B phase 3).
	var t := Prof.start()
	var seen := Sight.see(space, from, to, ex, 0.15, SightLight.tune().glass_seen)
	Prof.stop(&"lines_senses", t)
	return seen


## Through glass, the glare off it: the light on him against the light on me (SightTuning glass_*).
func _glare(who: Node3D) -> float:
	var tn := SightLight.tune()
	var mine := SightLight.lux_on(body, _light())
	if mine <= 0.0:
		return 1.0
	var ratio := SightLight.lux_on(who, _light()) / mine
	if ratio >= 1.0:
		return 1.0
	var k := sqrt(maxf(ratio, tn.glass_glare_ratio) / 1.0)
	var lo := sqrt(tn.glass_glare_ratio)
	return lerpf(tn.glass_glare_min, 1.0, (k - lo) / (1.0 - lo))


static func speed_of(who: Node3D) -> float:
	if who is CharacterBody3D:
		return Vector2((who as CharacterBody3D).velocity.x, (who as CharacterBody3D).velocity.z).length()
	if who is HumanBody:
		return (who as HumanBody).move_speed
	return 0.0


static func is_low(who: Node3D) -> bool:
	if who is Player:
		return (who as Player).is_crouching
	if who is HumanBody:
		var h := who as HumanBody
		return h.prone or h.limp or h.pose in [&"crouch", &"duck", &"lie", &"crouch_aim", &"tend"]
	return false


## How much of a sound's reach gets through a wall: half, but a fuse's hiss (a planted stick,
## issue #537) none: only a man on its side of the wall hears it.
const THROUGH_WALLS := {&"fuse": 0.0}


## A noise somewhere: heard if it's loud enough for the distance (less through walls), placed only
## roughly (the further, the rougher).
func _on_noise(at: Vector3, loudness: float, kind: StringName, source: Node) -> void:
	if body == null or not is_instance_valid(body) or source == body or not body.physiology.is_conscious():
		return
	if not body.is_inside_tree():
		return  # out of the world, waiting with the folk (#1526: the funeral's doctor given back kept a Senses added late)
	var from := eye()
	var d := from.distance_to(at)
	if d > loudness:
		return  # out of earshot whatever's between (walls and deaf ears only shorten it): no ray
	var reach := loudness
	# Walls in between muffle it.
	var q := PhysicsRayQueryParameters3D.create(from, at, Layers.WORLD)
	if source is CollisionObject3D:
		q.exclude = [(source as CollisionObject3D).get_rid()]  # his own body doesn't muffle him
	Prof.count(&"q_senses")
	var hit := World.space(body).intersect_ray(q)
	if not hit.is_empty() and (hit.position as Vector3).distance_to(at) > 0.3:
		reach *= float(THROUGH_WALLS.get(kind, 0.5))
	if body.physiology.deaf_ears() > 0:
		reach *= 1.0 - 0.35 * body.physiology.deaf_ears()
	if d > reach:
		return
	body.wake()  # heard: he takes it in next tick, far off or not (PeopleTick's bands)
	var err := d * 0.12
	var guess := at + Vector3(_rng.randf_range(-err, err), 0.0, _rng.randf_range(-err, err))
	# Who made it he knows only if he can see him as he makes it.
	var maker: Node = source if source is Node3D and (source is Player or source is HumanBody) else null
	if maker != null and (sees(maker) or _in_view(maker as Node3D, from)):
		var k := _entry(maker)
		k.heard_pos = guess
		k.heard_time = _clock
	else:
		maker = null
		sounds.append({"at": guess, "kind": kind, "time": _clock})
		if sounds.size() > SOUNDS_KEPT:
			sounds.pop_front()
	heard.emit(guess, kind, maker)


## Is he in sight this moment (in his eye's reach, a clear line, light enough), noticed or not?
func _in_view(who: Node3D, from: Vector3) -> bool:
	if body == null or not body.is_inside_tree():
		return false
	return _visibility(who, from, facing(), range_to(who), World.space(body)) > 0.0
