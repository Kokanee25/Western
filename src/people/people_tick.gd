class_name PeopleTick
extends Node
## The people's tick from one place (docs/briefs/more-cores.md, "The design" B; step 4). Every
## person (`HumanBody`) gets a `tick_index` the first time he enters the world, in the order men
## enter it, kept for good (and saved with him); his own `_physics_process` is off, and this node
## ticks the people once a physics frame in that order. Each man's tick is his body's, then his own
## nodes' (his brain, his face, his senses: `HumanBody.add_ticker`), in the order the tree had them.
##
## It stands in the tree where the last man to come in stands (`_move_to`): the men of a fight,
## who come last, tick after what they did before (the player, the room), and what came after the
## people (the balls in flight, a stick's fuse) still comes after.
##
## A man's switch is still his and his nodes' own `set_physics_process` and `process_mode`: the
## nodes keep physics processing on (they have no `_physics_process` for the engine to call), and
## this ticks only those that have it on and can process.

## The one in the tree (an internal child of the last man to come into the world).
static var _node: PeopleTick
## Everyone in the world, by tick_index.
static var _people: Array[HumanBody] = []
static var _next_index := 0


## He's in the world (his `_enter_tree`): his index (the next, the first time), and his place in
## the order. The last man in takes the node.
static func join(man: HumanBody) -> void:
	if _people.is_empty() and _host() == null:
		# A new world (no one in it, no node yet): the counters start again, as a game's do, so the
		# ticks a far man falls on don't depend on what ran before (a test suite; #413, #430).
		_next_index = 0
		_ticks = 0
	if man.tick_index < 0:
		man.tick_index = _next_index
		_next_index += 1
	_next_index = maxi(_next_index, man.tick_index + 1)  # one coming back with his own: no one shares it
	if not _people.has(man):
		var i := _people.size()
		while i > 0 and _people[i - 1].tick_index > man.tick_index:
			i -= 1
		_people.insert(i, man)
	var host := _host()
	if host == null or host.tick_index < man.tick_index:
		_move_to(man)


## He's leaving it (his `_exit_tree`): if he holds the node, the last man left in the world takes
## it, there and then.
static func leave(man: HumanBody) -> void:
	_people.erase(man)
	if _host() != man:
		return
	for i in range(_people.size() - 1, -1, -1):
		var other := _people[i]
		if is_instance_valid(other) and other.is_inside_tree() and not other.is_queued_for_deletion():
			_move_to(other)
			return
	var n := _node
	_node = null
	man.remove_child(n)
	n.queue_free()


## Everyone ticked, in order (a copy: who comes or goes mid-tick does so from the next).
static func people() -> Array[HumanBody]:
	return _people.duplicate()


static func _host() -> HumanBody:
	if _node == null or not is_instance_valid(_node):
		return null
	return _node.get_parent() as HumanBody


## The node, as an internal child at the front of `man`. It ticks where he stands in the tree (the
## engine ticks a priority in tree order, a node's internal front children before the rest of
## them), so the people tick at the last of them, all at once: whatever ticked between the first
## man and the last (the player, between the street's townsfolk and the fight's men; a building's
## props) now ticks before them all, and what the fight's men had before them they still have.
## Moved in his `_enter_tree`, before his children enter: a man added before the frame's ticks
## ticks in it.
static func _move_to(man: HumanBody) -> void:
	var n := _node
	if n == null or not is_instance_valid(n):
		n = PeopleTick.new()
		n.name = "PeopleTick"
		n.process_mode = Node.PROCESS_MODE_PAUSABLE  # not his: a man switched off doesn't stop the rest
		_node = n
	elif n.get_parent() != null:
		n.get_parent().remove_child(n)
	man.add_child(n, false, Node.INTERNAL_MODE_FRONT)


## The tick in phases ("The design" B):
## 0. who ticks this tick (`_bands`, step 4b): a man far off ticks every 2nd or 4th tick, with the
##    time he missed; the rest of the time he's left alone (all three phases);
## 1. on the main thread, each man that ticks says what his first half needs from the scene
##    (`HumanBody.begin_prepare`);
## 2. their first halves, pure (`HumanBody.prepare`: physiology, favouring, the pose's maths), on
##    the worker pool when `Settings.people_threads` is on, else here one after another: each man
##    writes only his own data, so the two are the same game;
##    then, with the plugin, the library men's pose maths in one native call (`HumanBody.pose_batch_run`);
## 3. each man's tick in order (`people_tick`): his tick applies the first half (the joints set,
##    the rig, the skeleton, the signs), then his brain, face and senses;
## 4. with the plugin, every standing man's deform rig posed at once (`HumanBody.rig_batch_run`): his
##    tick only queued him.
## Phase 2's wall time (`people_prep`) and the sum of its men's (`people_prep_sum`) go to Prof.
func _physics_process(delta: float) -> void:
	if _node != self:
		return
	_ticks += 1
	var men := _people.duplicate()
	var t := Prof.start()
	var due := _bands(men, delta)
	Prof.stop(&"people_bands", t)
	_batch.clear()
	HumanBody.pose_batch_open()
	for man: HumanBody in due:
		if man.is_physics_processing() and man.can_process() and man.begin_prepare():
			_batch.append(man)
	_prep_phase()
	# 2b. the library men's pose maths, natively in one call (step 15, #1714).
	var tp := Prof.start()
	HumanBody.pose_batch_run(_batch)
	Prof.stop(&"people_pose_native", tp)
	HumanBody.rig_batch_open()
	if time_by_why and Prof.on:
		_tick_by_why(due)
	else:
		for man: HumanBody in due:
			if is_instance_valid(man) and man.is_inside_tree():
				man.people_tick(man.tick_dt)
	# 4. every standing man's deform rig and shoulder helpers, posed in one native call (step 5b).
	var tr := Prof.start()
	HumanBody.rig_batch_run()
	Prof.stop(&"people_skeleton", tr)
	# What you hear of them (C6, #1375): their steps, guns and falls, this tick's.
	var ts := Prof.start()
	MenSounds.tick(men, due)  # (a man left out of this tick hasn't moved, drawn or fallen: nothing of his to hear, #2145)
	Prof.stop(&"men_sounds", ts)


## A lab's switch (tools/people_after_blast.gd, #495): each man's tick timed and summed by why he
## can't slow (`t_<reason>`, `t_calm` when he can; his first half's `prep_us` in it) with how many
## ticks (`c_<reason>`). The same ticks, in the same order.
static var time_by_why := false


func _tick_by_why(due: Array[HumanBody]) -> void:
	for man: HumanBody in due:
		if not is_instance_valid(man) or not man.is_inside_tree():
			continue
		var r := man.slow_reason()
		if r == &"":
			r = &"calm"
		var t0 := Time.get_ticks_usec()
		man.people_tick(man.tick_dt)
		var us := Time.get_ticks_usec() - t0 + (man.prep_us if _batch.has(man) else 0)
		Prof.add(StringName("t_" + String(r)), us)
		Prof.count(StringName("c_" + String(r)))


# --- The bands (more-cores step 4b) ------------------------------------------------------------

## At rest (sixty-people step 4, #1486): a man lying limp and still (`HumanBody.can_rest`) ticks every
## `PeopleTickTuning.rest_every`th tick, with the time he missed, till something touches him. The
## A/B switch (perf_bench --rest-ab): off, he ticks in his band's way as before (every tick, down).
static var rest_on := true


## Something gave way at `at` (a member broken, a floor gone: RubbleSleep.disturbed): each man down
## within `radius` of it may have lain on it, so his pieces wake in the physics and he ticks next tick
## (Jolt leaves a sleeping ragdoll asleep when what it lay on is taken away: rest or no rest, he hung in
## the air where the floor was).
static func disturbed(at: Vector3, radius: float) -> void:
	var r2 := (radius + 1.0) * (radius + 1.0)  # (his middle; he's a metre either way of it)
	for man: HumanBody in _people:
		if not is_instance_valid(man) or not man.limp:
			continue
		var pelvis := man.parts.get(&"pelvis") as Node3D
		var lies := pelvis.global_position if pelvis != null and is_instance_valid(pelvis) else man.global_position
		if lies.distance_squared_to(at) > r2:
			continue
		for rb: Variant in man.parts.values():
			if rb is RigidBody3D and is_instance_valid(rb):
				(rb as RigidBody3D).sleeping = false
		man.wake()


## Physics ticks since the game started: a band's men tick when it and their index line up, so a
## band's ticks are spread over its men (not all of them on one tick in four).
static var _ticks := 0
static var _tuning: PeopleTickTuning
static var _player: Node3D


## The men that tick this tick, in order, each with his `tick_dt` (this tick's delta and whatever
## he was owed); the others are owed this one. A man's band is his distance to the player and to
## everyone in trouble (`HumanBody.in_trouble`: a fight, running, hands up), with a margin
## each way (`HumanBody.tick_band`); in the camera's view one band nearer (not the far band's:
## `seen_nearer_far`), where the sights point none.
## No player in the world (a lab, a test) or `Settings.people_bands` off: everyone, every tick.
func _bands(men: Array, delta: float) -> Array[HumanBody]:
	var due: Array[HumanBody] = []
	var player := _find_player() if Settings.people_bands else null
	if player == null:
		for man: HumanBody in men:
			if is_instance_valid(man) and man.is_inside_tree():
				man.tick_dt = man.tick_owed + delta
				man.tick_owed = 0.0
				man.tick_band = 0
				man.tick_every = 1
				man.tick_calm = false
				due.append(man)
		return due
	if _tuning == null:
		_tuning = load("res://config/people_tick.tres")
	var tn := _tuning
	var live: Array[HumanBody] = []
	var calm: Array[bool] = []
	var hands := PackedByteArray()  # (not calm only for what his hands are at: he slows while you can't see them)
	var hot: PackedVector3Array = [player.global_position]
	var near2 := tn.near_m * tn.near_m
	for man: HumanBody in men:
		if not is_instance_valid(man) or not man.is_inside_tree():
			continue
		live.append(man)
		# (One slowed and calm says so again after a tick of his own and every 4th, or at once once he's
		# woken, down or stumbling: nothing else changes it between his ticks but a scene's word, #2145.)
		var c := man.slow_said and man.tick_every >= tn.far_every and man.own_ticks == man.slow_said_at and not man.woken \
				and not man.limp and man.stumbling <= 0.0 and (_ticks + man.tick_index) % 4 != 0
		if not c:
			c = man.can_slow()
			man.slow_said = c
			man.slow_said_at = man.own_ticks
		calm.append(c)
		hands.append(1 if not c and man.can_slow_unseen() else 0)
		if not c and man.in_trouble():
			hot.append(man.global_position)  # near trouble is near (a man at a chore or a corpse isn't trouble)
	var cam := player.get(&"camera") as Camera3D  # the player's (a lab's stand-in may carry one)
	if cam != null and not cam.is_inside_tree():
		cam = null
	var cam_at := cam.global_position if cam else Vector3.ZERO
	var cam_fwd := -cam.global_basis.z if cam else Vector3.ZERO
	var cone := cos(deg_to_rad(tn.aim_cone_deg))
	var aimed := cam != null and (not tn.aim_needs_sights or _aiming(player))
	var sighted := by_sight and tn.by_sight and cam != null
	var view := cam  # the camera drawn: the player's, or the bridge's free one or the tour's in its place
	if cam != null:
		var drawn := cam.get_viewport().get_camera_3d()
		if drawn != null and drawn != cam and drawn.is_inside_tree():
			view = drawn
	var planes: Array[Plane] = view.get_frustum() if view != null else ([] as Array[Plane])
	if sighted:
		var ts := Prof.start()
		_sight(live, calm, hands, player, view, tn)
		Prof.stop(&"people_sight", ts)
	var heard2 := tn.heard_m * tn.heard_m
	var hold := int(ceil(tn.seen_hold_s * Engine.physics_ticks_per_second))
	var edges := [tn.near_m, tn.far_m]
	var every := [1, tn.middle_every, tn.far_every, tn.rest_every, tn.idle_every]
	var runs := PackedInt32Array()
	runs.resize(live.size())
	var whys: Array[StringName] = []
	whys.resize(live.size())
	var dists := PackedFloat32Array()
	dists.resize(live.size())
	var hots := PackedInt32Array()
	hots.resize(live.size())
	var near_trouble := PackedByteArray()
	near_trouble.resize(live.size())
	var woke := PackedByteArray()
	woke.resize(live.size())
	for i in live.size():
		var man := live[i]
		var at := man.global_position
		var d2 := INF
		var near_hot := 0  # (which: the player is 0)
		var trouble2 := INF  # to the nearest man in trouble
		for h in hot.size():
			var e := at.distance_squared_to(hot[h])
			if e < d2:
				d2 = e
				near_hot = h
			if h > 0 and e < trouble2:
				trouble2 = e
		var d := sqrt(d2)
		var b := man.tick_band
		while b < 2 and d > edges[b] + tn.margin_m:
			b += 1
		while b > 0 and d < edges[b - 1] - tn.margin_m:
			b -= 1
		man.tick_band = b
		var run := b if calm[i] and not man.woken else 0
		var why := &""
		# Out of your sight (sixty-people step 3): far, however near, unless you'd hear him, he's
		# near trouble or he was seen a moment ago (`seen_hold_s`); woken, he's full next tick.
		var unseen := sighted and run < 2 and calm[i] and not man.woken and near_hot == 0 \
				and trouble2 > near2 and d2 > heard2 and _ticks - man.seen_tick > hold
		if unseen:
			if Prof.on and run < 2:
				Prof.count(&"n_unseen")
			run = 2
		# His hands at a glass, a deck or the keys, and you can't see them (#2145): the middle band.
		elif sighted and hands[i] == 1 and not man.woken and near_hot == 0 and trouble2 > near2 and _ticks - man.seen_tick > hold:
			unseen = true
			run = maxi(b, 1)
			if Prof.on:
				Prof.count(&"n_unseen_hands")
		# At rest (#1486): limp and lying still, he ticks only now and then till something touches him.
		var still := not calm[i] and man.limp and man.can_rest()
		man.rest_still = man.rest_still + 1 if still else 0  # (counted with the switch off too: the A/B's blocks)
		var rest := rest_on and still and man.rest_still > tn.rest_after
		if rest:
			if not man.resting:
				man.begin_rest()
			run = 3
		elif man.resting:
			man.end_rest()
		# (A man already full by his band is marked aimed too: the cap ranks the man in your sights first,
		# and at 6 (#1735) a man full by his band 15 m off was no longer among the nearest it kept.)
		if run < 3 and cam != null:
			var chest := at + Vector3.UP * 1.3
			var to := chest - cam_at
			if aimed and to.length_squared() > 1e-6 and cam_fwd.dot(to.normalized()) > cone:
				run = 0  # where the gun points (through a wall too: a ball goes through boards)
				why = &"n_full_aimed"
			elif run > 0 and not unseen and tn.seen_nearer and (run < 2 or tn.seen_nearer_far) and _in_view(planes, chest, 0.0):
				run -= 1
				why = &"n_full_seen"
		runs[i] = run
		whys[i] = why
		dists[i] = d
		hots[i] = near_hot
		near_trouble[i] = 1 if trouble2 <= near2 else 0
		woke[i] = 1 if man.woken else 0
		man.tick_calm = calm[i] and not man.woken and trouble2 > near2
		man.woken = false
	var capped := PackedByteArray()  # (1: the cap dropped him; 2: to every 4th)
	capped.resize(live.size())
	if cap_on and tn.full_cap > 0:
		_cap(live, calm, runs, whys, dists, near_trouble, woke, view, planes, tn, capped)  # (its time is in `people_bands`)
	if sighted and tn.idle_every > tn.far_every:
		# Out of your sight with nothing on (#2145): every 8th. His senses look as often as at every 4th
		# (Senses.OFTEN), and a noise or your turning to him has him back the next tick.
		for i in live.size():
			if runs[i] == 2 and calm[i] and woke[i] == 0 and near_trouble[i] == 0 \
					and _ticks - live[i].seen_tick > hold and live[i].can_idle():
				runs[i] = 4
				if Prof.on:
					Prof.count(&"n_idle")
	if Prof.on and tn.far_every == 4:
		_count_phases(live, every, runs)
	for i in live.size():
		var man := live[i]
		var run := runs[i]
		if Prof.on:
			_count_why(man, run, calm[i], woke[i] == 1, man.tick_band, hots[i], whys[i])
		var n: int = every[run]
		var own := cap_stagger and (capped[i] > 0 or n == tn.far_every or n == tn.idle_every)
		if not own or n != man.tick_every:
			man.tick_phase = -1
		if own and man.tick_phase < 0:
			man.tick_phase = _fewest_phase(live, every, runs, capped, n, tn.far_every)
		man.tick_every = n
		var phase := man.tick_index if man.tick_phase < 0 else man.tick_phase
		if n <= 1 or (_ticks + phase) % n == 0:
			man.tick_dt = man.tick_owed + delta
			man.tick_owed = 0.0
			due.append(man)
		elif man.is_physics_processing() and man.can_process():
			man.tick_owed += delta
	if Prof.on:
		Prof.count(&"n_people_ticked", due.size())
		Prof.count(&"n_people_owed", live.size() - due.size())
		Prof.count(&"n_people_trouble", hot.size() - 1)
	return due


## The cap (sixty-people step 12, #1670; Sean's call A in #1668): in a big crowd at most
## `PeopleTickTuning.full_cap` men tick full; the rest of those who would drop one tier (to the middle
## band: every `middle_every`th tick, with the time between), never to unseen. They still sense and move,
## at the middle band's rate, as a man 25 m off does. Under the cap nothing changes. The A/B switch
## (perf_bench `--cap-ab`).
static var cap_on := true
## Step 13's switches (#1694; perf_bench `--cap-far-ab`): past the cap, the men you'd notice least every
## 4th tick (off: every capped man every 2nd, step 12's); and every capped man, and every man at every
## 4th (far or out of sight), on a frame of his own (`HumanBody.tick_phase`: Sean's stagger, so every frame
## costs the same; off: on his index, as before).
static var cap_far_on := true
static var cap_stagger := true
const _DUE4: Array[StringName] = [&"n_due4_0", &"n_due4_1", &"n_due4_2", &"n_due4_3"]


## Of the men who'd tick full (`runs` 0), the ones that must are kept and counted first: those who can't
## slow (`HumanBody.can_slow`: down, fighting, fleeing, on a clip: their step is one tick) and the woken
## (`seen_hold_s` and `woken`: the man you just turned to or who just heard something). The rest are
## ranked by what you'd notice: where your sights point, then near trouble or hurt, then in your view
## nearest first (or seen within `seen_hold_s`), then the rest nearest first; a man full last tick ranks
## `cap_margin_m` nearer, so two men at one distance don't swap every tick. Past the cap, one tier down.
func _cap(live: Array[HumanBody], calm: Array[bool], runs: PackedInt32Array, whys: Array[StringName],
		dists: PackedFloat32Array, near_trouble: PackedByteArray, woke: PackedByteArray, view: Camera3D, planes: Array[Plane],
		tn: PeopleTickTuning, capped: PackedByteArray) -> void:
	var must := 0
	var keys: Array[Vector2] = []  # (score, index)
	for i in live.size():
		if runs[i] != 0:
			continue
		if not calm[i] or woke[i] == 1:
			must += 1
			continue
		keys.append(Vector2(0.0, i))
	var room := tn.full_cap - must
	if keys.size() <= room:
		return
	var hold := int(ceil(tn.seen_hold_s * Engine.physics_ticks_per_second))
	for k in keys.size():
		var i := int(keys[k].y)
		var man := live[i]
		var rank := 3
		if whys[i] == &"n_full_aimed":
			rank = 0
		elif near_trouble[i] == 1 or _hurt(man):
			rank = 1
		elif _ticks - man.seen_tick <= hold or (view != null and _in_view(planes, man.global_position + Vector3.UP * 1.3, 0.0)):
			rank = 2
		var d := dists[i] - (tn.cap_margin_m if man.tick_every == 1 else 0.0)
		keys[k].x = rank * 100000.0 + maxf(d, 0.0)
	keys.sort()  # (by score, then index: the same order every run)
	# Out of your view (rank 3) no one takes a full place while the cap bites (#2145): the places are for
	# the men you'd see.
	while room > 0 and keys[room - 1].x >= 300000.0:
		room -= 1
	# Past the cap (step 13): the first `cap_middle` of those you'd notice (ranks 0-2) every 2nd, ranked
	# again with the margin going to whoever ticked every 2nd last tick; the rest, and everyone out of
	# view (rank 3), every 4th.
	var dropped: Array[Vector2] = []
	for k in range(maxi(room, 0), keys.size()):
		var i := int(keys[k].y)
		runs[i] = 1
		whys[i] = &""
		capped[i] = 1
		var rank := floori(keys[k].x / 100000.0)
		var d := dists[i] - (tn.cap_margin_m if live[i].tick_every <= tn.middle_every else 0.0)
		dropped.append(Vector2(rank * 100000.0 + maxf(d, 0.0), i))
	if cap_far_on:
		dropped.sort()
		for k in dropped.size():
			if k >= tn.cap_middle or dropped[k].x >= 300000.0:
				var i := int(dropped[k].y)
				runs[i] = 2
				capped[i] = 2
	if Prof.on:
		Prof.count(&"n_capped", dropped.size())
		Prof.count(&"n_capped_far", capped.count(2))


## The frame of the `n` (2 or 4) with the fewest men due every `n`th this tick (those already on one:
## their own, or their index's for the middle band's men the cap didn't drop), the lowest on a tie.
func _fewest_phase(live: Array[HumanBody], every: Array, runs: PackedInt32Array, capped: PackedByteArray,
		n: int, far_every: int) -> int:
	var due := PackedInt32Array()
	due.resize(n)
	for i in live.size():
		if every[runs[i]] != n:
			continue
		var man := live[i]
		if man.tick_phase >= 0 and man.tick_every == n or capped[i] == 0 and n < far_every:
			due[(_ticks + (man.tick_index if man.tick_phase < 0 else man.tick_phase)) % n] += 1
	var best := 0
	for f in n:
		if due[f] < due[best]:
			best = f
	return (best - _ticks % n + n) % n


## Prof's count of the 4th-frame men by the frame of the four they're due on (`n_due4_<s>`: due when the
## tick count mod 4 is s), the stagger's spread (perf_bench --cap-far-ab).
func _count_phases(live: Array[HumanBody], every: Array, runs: PackedInt32Array) -> void:
	for i in live.size():
		if every[runs[i]] != 4:
			continue
		var man := live[i]
		var p := man.tick_index if man.tick_phase < 0 else man.tick_phase
		Prof.count(_DUE4[(4 - p % 4) % 4])


## Hurt: wounded or bleeding (a hurt man is someone you'd watch).
static func _hurt(man: HumanBody) -> bool:
	var p := man.physiology
	return p != null and (p.wounds > 0 or not p.bleeds.is_empty())


## The A/B switch for the tier by sight (perf_bench `--sight-ab` alternates it; the game's is the
## tuning's `by_sight`, and both must be on).
static var by_sight := true
## The lines drawn this tick (reused).
static var _from := PackedVector3Array()
static var _to := PackedVector3Array()
static var _asked: Array[HumanBody] = []


## Who the player sees this tick (each man's `seen_tick`): a calm man within the far edge whose
## chest, head or shadow is in the camera's view, with a clear line from the camera to one of them.
## The view is tested every tick (6 planes a point); the lines only for a man just come into view
## and every `sight_every`th tick for one in it, all in one batch (`Sight.lines`). The rest (in
## trouble, woken, down) are taken as seen: they tick by their distance anyway, and when one calms
## down he's held seen `seen_hold_s` before he may drop to far.
func _sight(live: Array[HumanBody], calm: Array[bool], hands: PackedByteArray, player: Node3D, cam: Camera3D, tn: PeopleTickTuning) -> void:
	var planes := cam.get_frustum()
	var cam_at := cam.global_position
	var me := player.global_position
	var reach := tn.far_m + tn.margin_m
	var reach2 := reach * reach
	var r := tn.sight_radius_m
	var every := maxi(tn.sight_every, 1)
	var shade := _shadow_step(tn)  # a man's shadow, per metre of height (ZERO: none)
	_from.clear()
	_to.clear()
	_asked.clear()
	for i in live.size():
		var man := live[i]
		if (not calm[i] and hands[i] == 0) or man.woken:
			man.seen_tick = _ticks
			man.sight_view = false
			continue
		var at := man.global_position
		if at.distance_squared_to(me) > reach2:
			man.sight_view = false
			continue
		var chest := at + Vector3.UP * 1.3
		var shadow := at + shade * 0.9  # the middle of his shadow, on the ground
		var tip := at + shade * 1.8
		var head_in := _in_view(planes, chest, r)
		var shadow_in := shade != Vector3.ZERO and (_in_view(planes, shadow, r) or _in_view(planes, tip, r))
		if not head_in and not shadow_in:
			man.sight_view = false
			man.sight_clear = false
			continue
		if man.sight_view and (_ticks + man.tick_index) % every != 0:
			if man.sight_clear:
				man.seen_tick = _ticks
			continue
		man.sight_view = true
		_asked.append(man)
		# Two lines: his head and his chest (in view) or his shadow's middle and tip; a clear one
		# of the two is him seen.
		if head_in:
			_from.append(cam_at)
			_to.append(at + Vector3.UP * 1.65)
			_from.append(cam_at)
			_to.append(chest)
		else:
			_from.append(cam_at)
			_to.append(shadow + Vector3.UP * 0.1)
			_from.append(cam_at)
			_to.append(tip + Vector3.UP * 0.1)
	if _asked.is_empty():
		return
	var exclude: Array[RID] = []
	if player is CollisionObject3D:
		exclude.append((player as CollisionObject3D).get_rid())
	var got := Sight.lines(cam, _from, _to, Layers.WORLD, exclude)
	for k in _asked.size():
		var man := _asked[k]
		var clear := false
		for j in 2:
			var n := 2 * k + j
			var length := _from[n].distance_to(_to[n])
			if length < 0.3 or got[n] * length >= length - 0.25:
				clear = true
				break
		man.sight_clear = clear
		if clear:
			man.seen_tick = _ticks


## Is the sphere at `p` of radius `r` inside the camera's view (its planes point out of it)?
static func _in_view(planes: Array[Plane], p: Vector3, r: float) -> bool:
	for pl in planes:
		if pl.distance_to(p) > r:
			return false
	return true


## Where a man's shadow falls, per metre of his height, from the sun or the moon casting shadows
## (the day cycle's), at most `shadow_max_m` long for a man; ZERO with neither up.
static func _shadow_step(tn: PeopleTickTuning) -> Vector3:
	if _node == null or not is_instance_valid(_node) or not _node.is_inside_tree():
		return Vector3.ZERO
	var dc := _node.get_tree().get_first_node_in_group(&"day_cycle")
	if dc == null:
		return Vector3.ZERO
	for l in [dc.get(&"sun"), dc.get(&"moon")]:
		var light := l as DirectionalLight3D
		if light == null or not light.is_visible_in_tree() or not light.shadow_enabled or light.light_energy <= 0.01:
			continue
		var d := -light.global_basis.z  # the way its light goes
		if d.y > -0.05:
			continue
		var step := Vector3(d.x, 0.0, d.z) / -d.y
		var most := tn.shadow_max_m / 1.8
		if step.length() > most:
			step = step.normalized() * most
		return step
	return Vector3.ZERO


## Each man's band in the counts (#495): `n_slow` (a band slower than every tick), else why he
## ticks every tick: `n_full_<reason>` (his `HumanBody.slow_reason`: down, stumbling, fleeing, fear,
## route...), `n_full_woken`, `n_full_near_player`/`n_full_near_trouble` (inside the near band of
## the player or of someone in trouble), `n_full_aimed`/`n_full_seen` (the camera).
func _count_why(man: HumanBody, run: int, calm: bool, woken: bool, band: int, near_hot: int, why: StringName) -> void:
	if run == 3:
		Prof.count(&"n_rest")
		return
	if run > 0:
		Prof.count(&"n_slow")
		return
	if not calm:
		var r := man.slow_reason()
		if not _why_names.has(r):
			_why_names[r] = StringName("n_full_" + String(r))
		Prof.count(_why_names[r])
	elif woken:
		Prof.count(&"n_full_woken")
	elif band == 0:
		Prof.count(&"n_full_near_player" if near_hot == 0 else &"n_full_near_trouble")
	else:
		Prof.count(why if why != &"" else &"n_full_other")


static var _why_names := {}


## Is the player aiming down his gun's sights (the aim cone's switch: `aim_needs_sights`)?
static func _aiming(player: Node3D) -> bool:
	var p := player as Player
	return p != null and p.weapon != null and p.weapon.selected and p.weapon.drawn and p.weapon.aiming


static func _find_player() -> Node3D:
	if _player != null and is_instance_valid(_player) and _player.is_inside_tree():
		return _player
	_player = null
	if _node != null and is_instance_valid(_node) and _node.is_inside_tree():
		_player = _node.get_tree().get_first_node_in_group(&"player") as Node3D
	return _player


## The men whose first half runs this tick, for the workers (each with his own `tick_dt`).
var _batch: Array[HumanBody] = []
var _timed := false


func _prep_phase() -> void:
	if _batch.is_empty():
		return
	_timed = Prof.on
	var t0 := Time.get_ticks_usec() if _timed else 0
	if Settings.people_threads and _batch.size() > 1:
		# High priority: a low-priority pool task can hang the game at quit (issue #392).
		# This thread takes its share instead of only waiting for the workers to wake and finish (#2145): the
		# first men, one part in PREP_PARTS; each man's half is his own data alone, so who does it changes nothing.
		var mine := ceili(float(_batch.size()) / PREP_PARTS)
		var id := WorkerThreadPool.add_group_task(_prep_late.bind(mine), _batch.size() - mine, -1, true, "people: prepare")
		for i in mine:
			_prep_one(i)
		WorkerThreadPool.wait_for_group_task_completion(id)
	else:
		for i in _batch.size():
			_prep_one(i)
	if _timed:
		Prof.add(&"people_prep", Time.get_ticks_usec() - t0)
		var sum := 0
		for man in _batch:
			sum += man.prep_us
		Prof.add(&"people_prep_sum", sum)


const PREP_PARTS := 3


func _prep_late(i: int, after: int) -> void:
	_prep_one(i + after)


func _prep_one(i: int) -> void:
	_batch[i].prepare(_batch[i].tick_dt, _timed)
