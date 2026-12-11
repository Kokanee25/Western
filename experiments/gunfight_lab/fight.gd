extends Node
## One fight in the gunfight lab (README.md): sets the arena up, turns the gang on you, plays you
## with the scripted player (player_bot.gd) or lets you play it (style "human", play.gd), watches
## everything that happens through the game's own events and the men's brains (read, never
## changed), and writes it down when it's over.
## Changes nothing about how the game plays: the men are the game's (TownLife.GANG's tempers),
## only where they stand, what they wear and the hour are the lab's.

const Bot := preload("res://experiments/gunfight_lab/player_bot.gd")
const SCENARIOS := "res://experiments/gunfight_lab/scenarios.json"
const SpecSaloon := preload("res://experiments/gunfight_lab/spec_saloon.gd")
const FallLog := preload("res://experiments/gunfight_lab/fall_log.gd")
## A ball of his that lands this soon after he was last stepped out from a post (s) came from out there.
const OUT_LATE := 0.25
## Prof's timers that are people (CLAUDE.md's frame budget table, "People").
const PEOPLE := [&"people_body", &"people_prep", &"people_skeleton", &"senses", &"outlaw_brain", &"civilian_brain", &"player", &"town_life", &"blood",
	&"valley_folk", &"saloon_room"]
## How long with nobody firing before a fight's called a lull (both sides lost each other).
const LULL := 45.0
## A ball into the ground this near a man's line of sight to another (m) throws dust across it.
const DUST_LINE := 1.0
## ... or this near a man still in it (m): dirt kicked up round him.
const DUST_NEAR := 1.2
## A member broken this near a man's cover (m) is his cover shot away.
const COVER_NEAR := 2.5
## Frames drawn before a capture is taken (the haze and the light settle after drawing was off).
const DRAW_SETTLE := 4
## A man with no clear line to you for longer than this (s) who fires at you or calls he's spotted
## you knows where you are by something other than his eyes (Senses looks a few times a second).
const NO_LINE := 0.5

var lab  # bridge.gd (a BridgeLab) or play.gd: street, player, seconds(), physics_frames()
var street: Node3D
var player: Player
var opts := {}
var scen := {}
var _origin := Vector3.ZERO
## The arena's own space in the world: the spec saloon's (a shift) or saloon B's (its lot's
## transform, turned as the valley sets it); the street's own metres are the world's.
var _xf := Transform3D.IDENTITY
## In the valley (saloon B, C1 #1349): the town's people (ValleyFolk), the room's evening round the fight.
var folk: ValleyFolk
var _murder_was := true
## Played (style human): does your draw turn them (the lab's protocol), or only your shot and the
## count (play.gd: as in town, they warn you; opts draw_turns=false)?
var draw_turns := true
var _you_shot := false  # the arena's own space (the spec saloon's) in the world
var gang: Array = []  # HumanBody (freed once a man rides out of town: never typed in a loop)
var gang_ids: Array[String] = []
var brains := {}  # id -> OutlawBrain
var bot: RefCounted
var t := 0.0
var started := false
var done := false
var record := {}
var falls: Node  ## FallLog (`falls=1`): every man down, how he went and what he went into

var _men := {}  # id -> his record
var _prev := {}  # id -> {tactic, mood, suppressed}
var _posts: Array[Vector3] = []  # the spec saloon's posts a man might stand behind (their feet, world)
var _floor_y := INF  # the spec saloon's ground floor (world): 2 m over it is up on the galleries
var _timeline: Array = []
var _track: Array = []
var _track_t := 0.0
var _shots: Array = []  # fight times of every shot
var _lamps: Array = []  # [OilLamp, was broken]
var _members := {}  # member_id -> [StructureMember]
var _fire_max := 0
var _fire_check := 0.0
var _hit_frames := {}  # "shooter@frame" -> true (a charge's pellets count once)
## #1459: each ball's people ("shooter@frame" -> {by, t, people: {who: hits}}), and the walks' members broken.
var _balls := {}
var _walk_broken := 0
var _you := {}
var _sit := {}
var _first := {}
var _hooks: Array = []
var _prof_last := {}
var _prof_fight := {}
var _prof_calm := {}
var _people_frames: Array = []  # people ms each frame of the fight
var _frame_us: Array = []
## The worst frames (C1, #1349): the WORST_N heaviest, each with its time and heaviest systems; the
## heaviest frame in the FIRST_SHOT_S after the first shot (the first-shot hitch); the gang's brains'
## heaviest frame and how many frames they took over BRAIN_LONG_MS.
const WORST_N := 8
const FIRST_SHOT_S := 0.3
const BRAIN_LONG_MS := 2.0
var _worst: Array = []
var _first_shot_ms := 0.0
var _lab_us := 0  # the lab's own work last tick (not the game's frame)
var _first_frames: Array = []  # GF_PROBE: each frame of the first shot's 0.3 s
var _parts_for := {}  # the worst frame noted last tick, its parts still to read
var _probe := false
var _align: Array = []  # GF_PROBE: each frame's [ms, parts, probes' sum, outlaw_brain, the Kid bucket]  # GF_PROBE=1: SubtreeProbe's frame profile in the worst frames
var _brain_max := 0.0
var _brain_long := 0
var _last_us := 0
var _calm_frames := 0
var _fight_frames := 0
var _shoot_dir := ""
var _shot_every := 0.0
var _next_shot_t := 0.0
var _overview: Camera3D
## You playing (style "human"): no bot; they turn on you when you go for your gun, or when the
## count runs out.
var human := false
var _count := -1.0
var _you_at := Vector3.INF  # where you last stood still
var _you_still := 0.0
var _told_t := -99.0  # a friend last shouted where you are
var _doubtful: Array = []  # knowing to be flagged unless explained in the next 0.2 s
var _turned := false  # they've turned on you, and when
var _turned_at := 0.0
const _FRIGHTS := ["hit", "near miss", "a friend down or quit", "a friend's shout"]
var _fear_why := {}  # id -> [what just frightened him, the frame]
## Captures still being taken (the bridge waits for them before it answers).
var capturing := 0
## Joe beside you (`joe=1`, No Justice step 1, #843): the companion and what he did.
var joe: HumanBody
var joe_brain: CompanionBrain
var _joe := {"shots": 0, "hits": 0, "hits_on_your_man": 0, "hits_taken": 0, "hit_by_you": 0, "gang_shots_at_him": 0, "downed": 0}
var _last_hitter := {}  # gang id -> "you" / "joe": who hit him last (who put him out)


func _init(owner_lab: Node, options: Dictionary) -> void:
	lab = owner_lab
	opts = options
	name = "GunfightFight"


# -- Setting up -----------------------------------------------------------------------------------

## Everything before the fight starts (awaits game time). Returns "" or what went wrong.
func setup() -> String:
	street = lab.street
	player = lab.player
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SCENARIOS))
	if not (data.scenarios as Dictionary).has(opts.scenario):
		return "no scenario %s (%s)" % [opts.scenario, ", ".join((data.scenarios as Dictionary).keys())]
	scen = data.scenarios[opts.scenario]
	var hours: Dictionary = data.hours
	var hour: float = float(hours.get(opts.hour, opts.hour)) if (hours.has(opts.hour) or String(opts.hour).is_valid_float()) else 17.6
	var models: Dictionary = (data.gang_models as Dictionary).get(opts.bodies, {})
	if opts.bodies == "game":
		# Whatever the game's own gang wears today (TownLife.GANG's models).
		for g: Dictionary in TownLife.GANG:
			models[String(g.id)] = String(g.get("model", "outlaw"))
	if models.is_empty():
		return "no bodies %s (%s)" % [opts.bodies, ", ".join((data.gang_models as Dictionary).keys())]
	seed(int(opts.seed) * 104729 + 7)
	# Variant D's fixes (OutlawBrain.D_FIXES): all (the default), none, or a list; "-x" all but x;
	# "all+x" all and x (one on trial, not yet in D_FIXES).
	var fx := String(opts.get("fixes", "all"))
	if fx == "all" or fx == "":
		OutlawBrain.d_fixes = OutlawBrain.D_FIXES.duplicate()
	elif fx.begins_with("all+"):
		OutlawBrain.d_fixes = OutlawBrain.D_FIXES.duplicate()
		for f: String in fx.substr(4).split("+"):
			OutlawBrain.d_fixes.append(StringName(f))
	elif fx == "none":
		OutlawBrain.d_fixes = []
	elif fx.begins_with("-"):
		var drop := fx.substr(1).split("+")
		OutlawBrain.d_fixes = OutlawBrain.D_FIXES.filter(func(f: StringName) -> bool: return not String(f) in drop)
	else:
		OutlawBrain.d_fixes = Array(fx.split("+")).map(func(f: String) -> StringName: return StringName(f))
	# Issue #446's switch: the stumble keeps his speed and he falls into what's in his way
	# (momentum=on|off; none: the game's).
	var momentum := String(opts.get("momentum", ""))
	HumanBody.keep_stride = HumanBody.KEEP_STRIDE_GAME if momentum == "" else momentum in ["1", "on", "true"]
	var clock := street.find_child("DayCycle", true, false) as DayCycle
	# The clock runs as it does in the game (scale 1, 45 minutes a day): bodies bleed and heal on
	# its time (PlayerWounds, HumanBody: physiology.step(delta * time_scale)), so a stopped clock
	# would stop every wound. A long fight at golden hour runs on toward 18:00, when the lamps light.
	clock.set_time(hour)
	clock.set_time_scale(1.0)
	var town := street.get_node_or_null(^"TownLife") as TownLife
	var valley := String(scen.get("world", "")) == "valley"
	if valley != (street is ValleyWorld):
		return "%s is in the %s: start the game with%s -- --world=valley" % [opts.scenario, "valley" if valley else "old town", "" if valley else "out"]
	var places: Waypoints = town.places if town else null
	if valley:
		# Saloon B in the valley (C1, #1349): the room as the night has it (ValleyFolk's set: the bar,
		# the card table, the band, whoever's drinking), the arena's places in the building's space.
		folk = (street as ValleyWorld).folk
		if folk == null or not folk.halls.has(String(scen.hall)):
			return "no %s in the valley's folk (built with --no-buildings?)" % scen.hall
		places = folk.places
		_xf = (folk.halls[String(scen.hall)] as Node3D).global_transform
		_floor_y = (_xf * Vector3(0.0, float(scen.get("floor", 0.95)), 0.0)).y
		# No Law's murder is the clock's at 22:00 on the first night: not in the middle of this.
		_murder_was = ValleyFolk.murder_auto
		ValleyFolk.murder_auto = false
		var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(String(scen.spec)))
		for q: Array in spec.posts.free:
			_posts.append(_xf * Vector3(float(q[0]), float(scen.get("floor", 0.95)), float(q[1])))
	if scen.get("building", "") == "spec":
		# The building lab's saloon, out in the desert west of town (F5's eighth stop), its ways
		# joined to the town's places; built the first time (a few seconds), then left to settle.
		var built := street.get_node_or_null(^"SpecSaloon") != null
		# The hall dressed for cover (`dress=cover`: dressing.json), an experiment; "" as the spec has it.
		var dress := String(opts.get("dress", ""))
		var dressing: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://experiments/gunfight_lab/dressing.json")) if dress != "" else {}
		SpecSaloon.ensure(street, town.places, dressing.get(dress, []))
		_origin = SpecSaloon.Play.ORIGIN
		_xf = Transform3D(Basis(), _origin)
		_posts = _spec_posts()
		_floor_y = SpecSaloon.at(Vector3(0.0, 0.78, 0.0)).y
		if not built:
			await lab.physics_frames(30)
	if town:
		town._arrived = true  # the gang's day doesn't start on its own: they're the lab's
		for g in town.gang:
			if is_instance_valid(g):
				g.queue_free()
		town.gang.clear()
	PeopleTick.cap_on = String(opts.get("cap", "")) != "off"  # (cap=off: the cap's A/B, #1670)
	PeopleTick.cap_far_on = String(opts.get("cap", "")) != "every2"  # (cap=every2: step 12's, step 13's A/B, #1694)
	if String(opts.get("cap", "")).is_valid_int():  # (cap=12: the cap's numbers both at 12, step 12's; step 17's A/B, #1735)
		var tn: PeopleTickTuning = load("res://config/people_tick.tres")
		tn.full_cap = int(opts.cap)
		tn.cap_middle = int(opts.cap)
	record["cap"] = PeopleTick.cap_on
	# (tick=off: step 14's cheaper full tick off, its A/B, #1700: the flinch made anew, the hidden fingers told.)
	var lean := String(opts.get("tick", "")) != "off"
	HumanBody.lean_pose = lean
	HumanBody.quiet_fingers = lean
	for man in street.get_tree().get_nodes_in_group(&"people"):
		if man is HumanBody:
			(man as HumanBody).quiet_hidden_fingers(lean)
	record["tick"] = lean
	# (pose=off: step 15's native pose off, its A/B, #1714: the library men's pose in script.)
	HumanBody.native_pose = String(opts.get("pose", "")) != "off"
	record["pose"] = HumanBody.native_pose
	# (look=off: step 16's native look off, its A/B, #1717: the look's maths in script.)
	Senses.native_look = String(opts.get("look", "")) != "off"
	record["look"] = Senses.native_look
	# (leans=off: step 18's sparse leans off, its A/B, #1762; threads=off: the men's first halves on the main thread.)
	HumanBody.sparse_leans = String(opts.get("leans", "")) != "off"
	record["leans"] = HumanBody.sparse_leans
	if String(opts.get("threads", "")) == "off":
		Settings.people_threads = false
	record["threads"] = Settings.people_threads
	record["cap_far"] = PeopleTick.cap_far_on
	Prof.on = true
	OutlawBrain._tick_ms_max = 0.0  # the slowest outlaw tick and what he was doing (#1867)
	OutlawBrain._tick_ms_why = ""
	OutlawBrain._tick_asks_max = 0
	OutlawBrain._tick_asks_why = ""
	PhysicsWindow.add_to(get_tree().root)  # the frame as window, step and rest (per_system_ms)
	_prof_last = Prof._sum.duplicate()
	# You: where the scenario puts you, your gun out (or away, walking into an ambush).
	var p: Dictionary = scen.player
	# Several places you might start (saloon B: at the door, at the card table): `at=NAME`, else by
	# the seed (odd the first, even the second, ...).
	var starts: Dictionary = scen.get("starts", {})
	if not starts.is_empty():
		var names := starts.keys()
		var pick := String(opts.get("at", ""))
		if not starts.has(pick):
			pick = String(names[(int(opts.seed) - 1) % names.size()] if int(opts.seed) >= 1 else names[0])
		p = starts[pick]
		record["start_at"] = pick
	var at := _at(p.at)
	if valley:
		at.y = folk.floor_under(at.x, at.z, at.y) + 0.05
	player.global_position = at
	player.velocity = Vector3.ZERO
	var gang_mid := Vector3.ZERO
	for id: String in scen.gang:
		gang_mid += _at(scen.gang[id].at) / float((scen.gang as Dictionary).size())
	var facing: Variant = p.get("facing", "gang")
	var yaw := HumanBody.yaw_toward(at, gang_mid) if facing is String else deg_to_rad(-float(facing)) + _xf.basis.get_euler().y
	player.rotation.y = yaw
	var gun: WeaponViewmodel = player.revolver() if opts.weapon == "revolver" else player.shotgun()
	human = opts.style == "human"
	# opening=shoot: you start it, your gun away and the men going about their drink: you draw on
	# them and fire the first shot (Sean's first play, issue #257), and they take it from there.
	var shoot_first: bool = not human and opts.get("opening", "") == "shoot"
	draw_turns = String(opts.get("draw_turns", "true")) != "false"
	var draw_open: bool = human or opts.get("opening", "") == "draw" or shoot_first
	if scen.start != "ambush" and not draw_open:
		player.select_weapon(gun)
		var until := Engine.get_physics_frames() + 240
		while Engine.get_physics_frames() < until and not (player.weapon == gun and gun.drawn):
			await get_tree().physics_frame
	if valley:
		# The clock's jumped to the night: the room's people take their night places and settle
		# (a frame each as they're placed) before the calm second is measured.
		await lab.seconds(float(scen.get("settle", 3.0)))
		_prof_last = Prof._sum.duplicate()
	if not human:
		await lab.seconds(1.0)  # a second of the street as it is, for the frame's calm share
	else:
		# The range's lone outlaw (OutlawSpawner) is the street's, not this fight's: he'd join in.
		var spawn := street.get_node_or_null(^"OutlawSpawn")
		if spawn != null and spawn.get("outlaw") != null and is_instance_valid(spawn.get("outlaw")):
			(spawn.get("outlaw") as Node).queue_free()
	_prof_calm = _prof_delta()
	_calm_frames = 60
	# The three, the game's own men in the lab's bodies.
	var by_id := {}
	for g: Dictionary in TownLife.GANG:
		by_id[String(g.id)] = g
	var i := 0
	var space := World.space(player)
	var eye := at + Vector3.UP * player.tuning.stand_eye_height
	for id: String in scen.gang:
		var g: Dictionary = by_id[id]
		var s: Dictionary = scen.gang[id]
		var man := HumanBody.new()
		man.name = id.capitalize()
		man.person_id = StringName(id)
		man.rng_seed = 200 + i + 10 * int(opts.seed)
		man.shirt_color = g.shirt
		man.coat_color = g.coat
		man.hat_color = g.hat
		man.body_model = StringName(models.get(id, "outlaw"))
		var brain := OutlawBrain.new()
		brain.name = "Brain"
		brain.temper = g.temper
		brain.nerve = g.nerve
		brain.proud = g.proud
		brain.leads = g.get("leads", false)
		var friends: Array[StringName] = []
		for other: String in scen.gang:
			if other != id:
				friends.append(StringName(other))
		brain.friends = friends
		brain.places = places
		brain.variant = OutlawBrain.Variant.get(String(opts.get("variant", "C")), OutlawBrain.Variant.C)
		man.add_child(brain)
		var pos := _at(s.at)
		if valley:
			pos.y = folk.floor_under(pos.x, pos.z, pos.y) + 0.05
		var cover := {}
		if s.get("cover", false):
			cover = _cover_near(space, pos, eye, man)
			if not cover.is_empty():
				pos = cover.at
		man.enter(street, pos, HumanBody.yaw_toward(pos, at))
		if s.get("cover", false):
			man.set_pose(&"crouch")
		gang.append(man)
		gang_ids.append(id)
		brains[id] = brain
		if town:
			town.gang.append(man)
		_men[id] = {"id": id, "model": String(man.body_model), "temper": g.temper, "nerve": g.nerve, "start": _arr(pos),
			"cover_found": (_arr(cover.at) if not cover.is_empty() else false) if s.get("cover", false) else null,
			"cover_kind": ("lie" if cover.get("lie", false) else "low" if cover.get("low", false) else "wall") if not cover.is_empty() else "", "shots": 0, "hits_on_you": 0,
			"hits_taken": 0, "friendly_hits": 0, "cover_changes": 0, "peeks": 0, "flanks": 0, "suppressing_shots": 0,
			"pinned": 0, "reloads": 0, "callouts": {}, "near_misses_on_him": 0, "outcome": "standing", "out_at": -1.0,
			"moods": [], "_cover": cover}
		i += 1
	if String(opts.get("joe", "")) in ["1", "on", "true"] and town:
		_joe_in(at, yaw, town)
	await lab.physics_frames(3)
	_check_bodies()
	if folk != null:
		_room_cast()
	# Lamps the scenario wants lit, and every lamp near enough to be part of it, to watch.
	var lit_in: String = (scen.get("lamps", {}) as Dictionary).get("lit", "")
	var lit_node: Node = street.get_node_or_null(NodePath(lit_in)) if lit_in != "" else null
	if valley and lit_in != "":
		lit_node = folk.halls.get(lit_in)
	for n in street.find_children("*", "OilLamp", true, false):
		var lamp := n as OilLamp
		if lit_node != null and lit_node.is_ancestor_of(lamp):
			lamp.set_lit(true)
		if lamp.global_position.distance_to(at) < 30.0:
			_lamps.append([lamp, lamp.broken])
	for n in street.find_children("*", "StructureMember", true, false):
		var m := n as StructureMember
		if m.global_position.distance_to(at) < 40.0:
			if not _members.has(m.member_id):
				_members[m.member_id] = []
			_members[m.member_id].append(m)
	# The scripted player.
	if not human:
		bot = Bot.new()
		bot.setup(player, gang, opts.style, int(opts.seed), opts.weapon, float(opts.get("aim", 1.0)))
	if scen.start == "ambush" and not human:
		bot.walking = true
		bot.walk_dir = _v(p.get("walk", [1, 0, 0])).normalized()
	_hook_events()
	if String(opts.get("falls", "")) in ["1", "on", "true"]:
		falls = FallLog.new()
		falls.name = "FallLog"
		falls.men = gang
		falls.name_of = func(m: Node) -> String: return String(_men[_mid(m)].id) if _men.has(_mid(m)) else _mid(m)
		add_child(falls)
	if not human:
		await lab.seconds(1.0)  # they look about them (and see you) before it starts (yours: the count)
	for man: HumanBody in _live():
		_prev[_mid(man)] = {"tactic": -1, "mood": -1, "suppressed": 0.0}
	record["hour_at_start"] = snappedf(clock.time_of_day, 0.01)
	if draw_open:
		# Yours to start: your gun away; they go for theirs when you go for yours, or when the
		# count's out (the bot, opening=draw, waits for the count and takes it in from there).
		var until := Engine.get_physics_frames() + 240
		player.select_weapon(gun)
		while Engine.get_physics_frames() < until and player.weapon != gun:
			await get_tree().physics_frame
		gun.put_away()
		_count = float(opts.get("count", 3.0)) if not shoot_first else -1.0
		_you_at = player.global_position
		if bot and shoot_first:
			bot.opens = true
			bot.know_all()  # they're in plain sight, drinking; he goes for his gun now
			_turned = true
			_turned_at = 0.0
			_note("turn", "you go for your gun: you'll shoot first")
		elif bot:
			bot.contact_at = INF
		_note("start", "you're in (%s, %s, %s, variant %s, seed %d): draw when you're ready" % [opts.scenario, opts.hour, opts.style, opts.get("variant", "C"), int(opts.seed)])
		_prof_last = Prof._sum.duplicate()
		_last_us = Time.get_ticks_usec()
		started = true
		return ""
	_turn()
	if scen.start != "ambush":
		bot.know_all()
	await lab.physics_frames(2)
	if scen.start == "ambush":
		# Down in their cover, waiting their moment (as a man who's got there does: OutlawBrain's
		# arrival at cover), not standing in the open.
		for man: HumanBody in _live():
			var c: Dictionary = _men[_mid(man)]._cover
			var b := brains[_mid(man)] as OutlawBrain
			if not c.is_empty():
				b.cover = c
				b.tactic = OutlawBrain.Tactic.HIDDEN
				b._tactic_time = b._think.randf_range(0.2, 1.2)
				b._in_cover = 0.0
				b._peeks = 0
	_note("start", "the gang turns on you (%s, %s, %s, %s, variant %s, seed %d)" % [opts.scenario, opts.hour, opts.weapon, opts.style, opts.get("variant", "C"), int(opts.seed)])
	_prof_last = Prof._sum.duplicate()
	_last_us = Time.get_ticks_usec()
	if OS.get_environment("GF_ROUTE_BENCH") != "":
		var from_at: Array[Vector3] = [player.global_position]
		var wp: Waypoints = null
		for man: HumanBody in _live():
			from_at.append(man.global_position)
			wp = (brains[_mid(man)] as OutlawBrain).places
		RouteBench.run(wp, World.space(player), from_at, [], OS.get_environment("GF_ROUTE_BENCH"))
		get_tree().quit()
		return ""
	# The A/B of the gang's shared cover budget (#1554): GF_COVER_SHARED=0 gives each man his own.
	Cover.shared_budget = OS.get_environment("GF_COVER_SHARED") != "0"
	# The A/B of the town's ways asked a piece a tick (#1604): GF_WAYS_SPREAD=0 asks them whole.
	OutlawBrain.ways_spread = OS.get_environment("GF_WAYS_SPREAD") != "0"
	Waypoints.spread = OutlawBrain.ways_spread
	if OS.get_environment("GF_PROBE") == "1":
		_probe = true
		_note("probe", "subtree probes: %d" % SubtreeProbe.install(get_tree().root))
	_shoot_dir = String(opts.get("shots", ""))
	_shot_every = float(opts.get("every", 4.0))
	if _shoot_dir != "" and DisplayServer.get_name() != "headless":
		# Drawn only round each capture (lavapipe draws the street at a frame every few seconds);
		# the game's logic runs on regardless, so the fight is the headless one.
		RenderingServer.render_loop_enabled = false
	started = true
	return ""


## It starts: they turn on you, as if you'd shot at them (the bridge's `fight`).
func _turn() -> void:
	_turned = true
	_turned_at = t
	if joe_brain != null:
		for man: HumanBody in _live():
			joe_brain.relations.side_with(man)  # he sees them go for their guns
	for man: HumanBody in _live():
		var b := brains[_mid(man)] as OutlawBrain
		# (#607: the count's out, nothing you did: their own idea, "Take him!", where the brain has it)
		if b.has_method(&"turn_on"):
			b.call(&"turn_on", player)
		else:
			b.relations.provoke(player)
		if scen.start == "ambush":
			(brains[_mid(man)] as OutlawBrain).senses.note(player, player.global_position, 0.5)


## The nearest spot (within 1.5 m of `p`) that hides a man from `eye`, by the gang's own test.
func _cover_near(space: PhysicsDirectSpaceState3D, p: Vector3, eye: Vector3, _man: HumanBody) -> Dictionary:
	var ex: Array[RID] = [player.get_rid()]
	var best := {}
	var best_d := INF
	for dx in [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9, 1.2, -1.2, 1.5, -1.5]:
		for dz in [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9, 1.2, -1.2, 1.5, -1.5]:
			var q := p + Vector3(dx, 0.3, dz)
			var c := Cover.evaluate(space, q, eye, ex)
			if c.is_empty():
				continue
			var d := Vector2(dx, dz).length()
			if d < best_d:
				best_d = d
				best = c
	return best


## Who of the town is in the room as it starts (saloon B: the hall's rect, ValleyFolk's people).
func _room_cast() -> void:
	var cast := []
	var rect: Array = scen.get("room_rect", [])
	var inv := _xf.affine_inverse()
	for id: StringName in folk.people:
		var m: HumanBody = folk.folk_man(id)
		if m == null:
			continue
		var l := inv * m.global_position
		if rect.size() == 4 and (l.x < rect[0] or l.z < rect[1] or l.x > rect[2] or l.z > rect[3] or l.y > 3.0):
			continue
		cast.append(String(id))
	cast.sort()
	record["room_cast"] = cast


## Whatever about the new men doesn't work as the old ones do: noted, not fixed.
func _check_bodies() -> void:
	var notes: Array = []
	for man: HumanBody in _live():
		var m: Dictionary = _men[_mid(man)]
		var missing: Array = []
		for sid in [&"head", &"chest", &"pelvis"]:
			if not man.parts.has(sid):
				missing.append(String(sid))
		if not missing.is_empty():
			notes.append("%s: no %s hitbox" % [m.id, ", ".join(missing)])
		if man.held_gun == null and not man.gun_holstered:
			notes.append("%s: no gun" % m.id)
		var hat := false
		for n in man.find_children("*", "", true, false):
			if n.has_meta(&"hat_of"):
				hat = true
				break
		m["hat_can_be_shot"] = hat
		m["whole_model"] = PeopleBodies._is_whole(man.body_model) if PeopleBodies.has_model(man.body_model) else false
		m["model_loaded"] = PeopleBodies.has_model(man.body_model)
	record["body_notes"] = notes


# -- Each tick ------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not started or done:
		return
	var now_us := Time.get_ticks_usec()
	# The game's frame: the wall clock since the last tick less the lab's own work in it (the bot that
	# plays you, its cover finder included, and the watchers: a player thinks for free; C2, #1374).
	_frame_us.append(maxi(now_us - _last_us - _lab_us, 0))
	_last_us = now_us
	var d := _prof_delta()
	var people := 0.0
	for k in PEOPLE:
		people += float(d.get(k, 0.0))
	_people_frames.append(people)
	_note_frame(float(_frame_us[-1]) / 1000.0, people, d)
	if _probe:
		var psum := 0
		for k: String in SubtreeProbe.last_frame:
			psum += int(SubtreeProbe.last_frame[k])
		var parts := float(d.get(&"window", 0.0)) + float(d.get(&"step", 0.0)) + float(d.get(&"rest", 0.0))
		_align.append([snappedf(float(_frame_us[-1]) / 1000.0, 0.1), snappedf(parts, 0.1), snappedf(psum / 1000.0, 0.1),
			snappedf(float(d.get(&"outlaw_brain", 0.0)), 0.1), snappedf(float(SubtreeProbe.last_frame.get("p:/Main/GameViewport/Valley/Kid", 0)) / 1000.0, 0.1)])
	for k: StringName in d:
		_prof_fight[k] = float(_prof_fight.get(k, 0.0)) + float(d[k])
	_fight_frames += 1
	t += delta
	var lt := Time.get_ticks_usec()
	_watch_you(delta)
	var l1 := Time.get_ticks_usec()
	if bot:
		bot.tick(delta, t)
	var l2 := Time.get_ticks_usec()
	_watch_men(delta)
	if joe_brain != null and is_instance_valid(joe_brain):
		_watch_joe()
	var l3 := Time.get_ticks_usec()
	_settle_doubts()
	var l4 := Time.get_ticks_usec()
	_watch_world(delta)
	_track_t -= delta
	if _track_t <= 0.0:
		_track_t = 0.5
		_sample()
	var l5 := Time.get_ticks_usec()
	Prof.add(&"lab_you", l1 - lt)
	Prof.add(&"lab_bot", l2 - l1)
	Prof.add(&"lab_men", l3 - l2)
	Prof.add(&"lab_doubts", l4 - l3)
	Prof.add(&"lab_world", l5 - l4)
	_lab_us = l5 - lt
	if _shoot_dir != "" and t >= _next_shot_t:
		_next_shot_t += _shot_every
		_capture.call_deferred("t%05.1f" % t)
	_check_end()


func _duel_called() -> bool:
	for man: HumanBody in _live():
		var ag: Array = (brains[_mid(man)] as OutlawBrain).agenda
		if not ag.is_empty() and ag[0].get("do") == &"duel":
			return true
	return false


## You playing: they turn when your gun comes out (or the count's done); and each time you move
## somewhere new (2 m from where you'd stood still a second or more), a relocation.
func _watch_you(delta: float) -> void:
	if _count >= 0.0:
		var gun := player.weapon
		_count -= delta
		if _you_shot and not draw_turns:
			# You fired first (play.gd: your draw doesn't turn them; they warn you, as in town):
			# the count's off, and the fight is theirs to take up, by the game's own rules.
			_count = -1.0
			_turned = true
			_turned_at = t
			_note("turn", "you shot first")
			return
		if (draw_turns and gun != null and gun.drawn) or _count < 0.0:
			var drew := gun != null and gun.drawn
			_count = -1.0
			if not drew and _duel_called():
				# You've called a man out and he's taken it: it's his duel now, not the count's.
				_note("turn", "the count's off: a duel's been called")
				_turned = true
				_turned_at = t
				return
			_note("turn", "they go for their guns (%s)" % ("you drew" if drew else "the count's out"))
			_turn()
			if bot:
				bot.know_all()
				bot.contact_at = t
	if not human:
		return
	var moved := player.global_position.distance_to(_you_at) if _you_at != Vector3.INF else 0.0
	if moved > 2.0:
		_you.relocations = int(_you.get("relocations", 0)) + 1
		_note("you", "you move (%.0f m)" % moved)
		_you_at = Vector3.INF
	if player.velocity.length() < 0.3:
		_you_still += delta
		if _you_still > 1.0 and _you_at == Vector3.INF:
			_you_at = player.global_position
	else:
		_you_still = 0.0
	if player.is_crouching:
		_you.crouched_s = float(_you.get("crouched_s", 0.0)) + delta


func _watch_men(_delta: float) -> void:
	for i in gang.size():
		var m: Dictionary = _men[gang_ids[i]]
		if not is_instance_valid(gang[i]):
			if m.out_at < 0.0:
				_out_id(gang_ids[i], "fled", "rode out of town")
			continue
		var man := gang[i] as HumanBody
		var b := brains[_mid(man)] as OutlawBrain
		var pv: Dictionary = _prev[_mid(man)]
		_watch_moves(m, b, man, _delta)
		if b.tactic != pv.tactic:
			if b.tactic == OutlawBrain.Tactic.MOVING:
				m.cover_changes += 1
				_note("cover", "%s runs for new cover (%.0f m)" % [m.id, man.global_position.distance_to(b.cover.get("at", man.global_position))])
			elif b.tactic == OutlawBrain.Tactic.PEEKING:
				m.peeks += 1
			pv.tactic = b.tactic
		if b.mood != pv.mood:
			var mood_name: String = OutlawBrain.Mood.keys()[b.mood].to_lower()
			m.moods.append([snappedf(t, 0.1), mood_name])
			if b.mood == OutlawBrain.Mood.RELOADING:
				m.reloads += 1
			if b.mood == OutlawBrain.Mood.FLEEING and not m.has("ran"):
				m["ran"] = snappedf(t, 0.1)
				_sit_add("flights", "%s runs for it" % m.id)
			if pv.mood != -1 or b.mood != OutlawBrain.Mood.FIGHTING:
				_note("mood", "%s: %s" % [m.id, mood_name])
			pv.mood = b.mood
		if b.suppressed > 0.0 and float(pv.suppressed) <= 0.0:
			m.pinned += 1
		pv.suppressed = b.suppressed
		# Shaken: gone to ground past his nerve (fix 3); and whether he got it back.
		var shaken: float = b.get("_shaken") if b.get("_shaken") != null else -1.0
		if shaken >= 0.0 and float(pv.get("shaken", -1.0)) < 0.0:
			m.shaken = int(m.get("shaken", 0)) + 1
			_sit_add("shaken", "%s goes to ground, shaken" % m.id)
		elif shaken < 0.0 and float(pv.get("shaken", -1.0)) >= 0.0 and b.mood in [OutlawBrain.Mood.FIGHTING, OutlawBrain.Mood.RELOADING]:
			m.rallied = int(m.get("rallied", 0)) + 1
			_sit_add("rallied", "%s gets his nerve back" % m.id)
		pv.shaken = shaken
		# His decisions and why (OutlawBrain.decision): the timeline, and how his flanks and his
		# looking for you came out.
		var dec: String = b.get("decision") if b.get("decision") != null else ""
		var was_dec: String = pv.get("decision", "")
		if dec != was_dec:
			var decs: Array = m.get_or_add("decisions", [])
			decs.append([snappedf(t, 0.01), dec])
			_note("decision", "%s: %s" % [m.id, dec])
			var rb := b as OutlawBrain
			if dec.begins_with("drag ") and rb.rescuing != null and is_instance_valid(rb.rescuing):
				# #607: the friend he's going for, as he is (a man getting up isn't one to drag).
				var mate := rb.rescuing
				_note("drag_of", "%s drags %s: %s" % [m.id, _who(mate), "rising" if mate.rising else "will rise" if mate.rise_ok \
						else "limp" if mate.limp else "prone" if mate.prone else "up"])
			if dec.begins_with("give that cover up: stuck"):
				# Where he stuck, where he was going and by which way (Experiment B).
				var bb := b as OutlawBrain
				_note("stuck", "%s at %s going to %s by %s" % [m.id, bb.body.global_position.snappedf(0.01), (bb.cover.get("at", Vector3.ZERO) as Vector3).snappedf(0.01),
						str((bb.cover.get("route", []) as Array).map(func(w: Vector3) -> Vector3: return w.snappedf(0.01)))])
			if was_dec.begins_with("go round on you"):
				var ok := dec.begins_with("behind cover")
				m[("flanks_made" if ok else "flanks_failed")] = int(m.get("flanks_made" if ok else "flanks_failed", 0)) + 1
			if was_dec.begins_with("look for you"):
				var found := dec.begins_with("fight: sees you")
				m[("searches_found" if found else "searches_failed")] = int(m.get("searches_found" if found else "searches_failed", 0)) + 1
			pv.decision = dec
		# His line to you, ten times a second (for the unfair check).
		if Engine.get_physics_frames() % 6 == gang_ids.find(m.id) and _in_sight(b, player):
			m._line_t = t
		_watch_knowing(m, b, pv)
		if b.tactic == OutlawBrain.Tactic.MOVING and b._stuck > 0.3:
			m.stuck_s = snappedf(float(m.get("stuck_s", 0.0)) + _delta, 0.001)
		# Where his fear came from: each rise put down to what happened to him this tick or the
		# last (a ball into him, one past him, a friend out of it, a friend's shout), else his
		# pain, shock and bleeding (his fear's floor) and the like.
		var df: float = b.fear - float(pv.get("fear", b.fear))
		if df > 0.0005:
			var why: String = _fear_why.get(m.id, ["", -9])[0] if Engine.get_physics_frames() - int(_fear_why.get(m.id, ["", -9])[1]) <= 1 else "pain, shock, bleeding"
			var ledger: Dictionary = m.get_or_add("fear_from", {})
			ledger[why] = snappedf(float(ledger.get(why, 0.0)) + df, 0.001)
		pv.fear = b.fear
		if b._pending_break != &"" and not pv.has("pending"):
			pv.pending = String(b._pending_break)
		if b.mood in [OutlawBrain.Mood.SURRENDERED, OutlawBrain.Mood.FLEEING] and not m.has("quit"):
			m.quit = {"t": snappedf(t, 0.01), "how": "surrendered" if b.mood == OutlawBrain.Mood.SURRENDERED else "fled",
				"following": pv.get("pending", ""), "fear": snappedf(b.fear, 0.01), "nerve": b.nerve, "hits": m.hits_taken,
				"fear_from": (m.get("fear_from", {}) as Dictionary).duplicate(), "fear_named": _named(b.fear_from), "was": pv.get("was", {})}
		pv.was = {"tactic": String(OutlawBrain.Tactic.keys()[b.tactic]).to_lower(), "searching": b._search != null,
			"cover": not b.cover.is_empty(), "prone": man.prone, "gun": man.held_gun != null, "shaken": shaken}
		# Why he's in the open while fighting: looking for cover, found none, or neither (seconds).
		if b.tactic == OutlawBrain.Tactic.OPEN and b.mood in [OutlawBrain.Mood.FIGHTING, OutlawBrain.Mood.RELOADING] and not man.limp:
			var why := "open_searching" if b._search != null else ("open_prone" if man.prone else "open_waiting")
			m[why] = snappedf(float(m.get(why, 0.0)) + _delta, 0.001)
		if pv.get("searching", false) and b._search == null and b.tactic == OutlawBrain.Tactic.OPEN:
			m["searches_empty"] = int(m.get("searches_empty", 0)) + 1
		pv["searching"] = b._search != null
		if b.mood in [OutlawBrain.Mood.FIGHTING, OutlawBrain.Mood.RELOADING]:
			m["fought"] = true
		if man.limp and not m.has("_limp_t"):
			m["_limp_t"] = t
		elif not man.limp:
			m.erase("_limp_t")
		if m.out_at < 0.0:
			if not man.physiology.alive:
				_out(man, "dead", "dead")
			elif man.limp and (not &"floor_fight" in OutlawBrain.d_fixes or not man.physiology.is_conscious() \
					or float(m.get("_limp_t", t)) < t - DOWN_GRACE):
				_out(man, "down", "down")
			elif b.mood == OutlawBrain.Mood.SURRENDERED:
				_out(man, "surrendered", "gave up")
			elif b.mood == OutlawBrain.Mood.FLEEING and (man.global_position.distance_to(player.global_position) > 25.0 or _since_mood(m) > 4.0):
				_out(man, "fled", "fled")
			elif b.mood == OutlawBrain.Mood.CALM and _since_mood(m) > 3.0 and _turned and t - _turned_at > 3.0 and m.get("fought", false):
				_out(man, "broke_off", "lost you and gave it up")
		elif m.outcome in ["down", "fled", "broke_off"]:
			# Down but he came round, or back after running: still a man to watch, so it's not over.
			if man.physiology.alive and not man.limp and b.mood in [OutlawBrain.Mood.FIGHTING, OutlawBrain.Mood.RELOADING]:
				m.outcome = "standing"
				m.out_at = -1.0
				_note("back", "%s is back in it" % m.id)
			elif m.outcome == "down" and not man.physiology.alive:
				m.outcome = "dead"
			elif m.outcome in ["down", "fled", "broke_off"] and b.mood == OutlawBrain.Mood.SURRENDERED:
				# Down, run or broken off and then given himself up: he surrendered (the D+ playtest's
				# Kid read "fled" here and "surrendered" in the bridge's read all).
				m.outcome = "surrendered"


## With variant D's `floor_fight`, a man down and still with it isn't out of it till he's lain this
## long (s): he may come to and fight from the floor (HumanBody.come_to_ground takes ~2.5 s).
const DOWN_GRACE := 6.0


func _since_mood(m: Dictionary) -> float:
	return t - float((m.moods as Array)[-1][0]) if not (m.moods as Array).is_empty() else t


func _out(man: HumanBody, outcome: String, words: String) -> void:
	_out_id(_mid(man), outcome, words)


func _out_id(id: String, outcome: String, words: String) -> void:
	var m: Dictionary = _men[id]
	m.outcome = outcome
	m.out_at = snappedf(t, 0.01)
	_note("out", "%s is out of it: %s" % [m.id, words])


func _watch_world(delta: float) -> void:
	for l: Array in _lamps:
		var lamp := l[0] as OilLamp
		if is_instance_valid(lamp) and lamp.broken and not l[1]:
			l[1] = true
			_sit_add("lamps_hit", "a lamp smashed (%s)" % String(lamp.name))
	_fire_check -= delta
	if _fire_check <= 0.0:
		_fire_check = 0.5
		var fire := FireSystem.find(get_tree())
		var n := fire.burning_members().size() if fire else 0
		if n > 0 and _fire_max == 0:
			_sit_add("fires_started", "fire: %d pieces of timber alight" % n)
		_fire_max = maxi(_fire_max, n)


func _sample() -> void:
	var row := {"t": snappedf(t, 0.1), "you": [snappedf(player.global_position.x, 0.01), snappedf(player.global_position.z, 0.01), player.is_crouching]}
	var men := {}
	for man: HumanBody in _live():
		if is_instance_valid(man):
			var b := brains[_mid(man)] as OutlawBrain
			men[_men[_mid(man)].id] = [snappedf(man.global_position.x, 0.01), snappedf(man.global_position.z, 0.01),
				OutlawBrain.Tactic.keys()[b.tactic].to_lower(), OutlawBrain.Mood.keys()[b.mood].to_lower(), man.pose]
	row["men"] = men
	_track.append(row)


func _check_end() -> void:
	var ph := player.wounds.physiology
	var why := ""
	if not ph.is_conscious():
		why = "you_dead" if not ph.alive else "you_down"
	elif gang_ids.all(func(id: String) -> bool: return float(_men[id].out_at) >= 0.0):
		why = "gang_out"
	elif t - (float(_shots[-1]) if not _shots.is_empty() else 0.0) > LULL and not (human and _still_after_you()):
		why = "lull"
	elif t >= float(opts.max):
		why = "timeout"
	if why != "":
		_finish(why)


## You playing: one of them still in it and after you (fighting, and you known to him in the last
## LULL seconds) isn't a lull (#607: called one while the Kid shot again 10 s on).
func _still_after_you() -> bool:
	for man: HumanBody in _live():
		var b := brains[_mid(man)] as OutlawBrain
		if man.physiology.is_conscious() and b.mood in [OutlawBrain.Mood.FIGHTING, OutlawBrain.Mood.RELOADING] \
				and b.senses.since_known(player) < LULL:
			return true
	return false


# -- What happened (the game's own events) --------------------------------------------------------

func _hook_events() -> void:
	_hook(Events.shot_fired, _on_shot)
	_hook(Events.bullet_hit, _on_bullet_hit)
	_hook(Events.near_miss, _on_near_miss)
	_hook(Events.callout, _on_callout)
	_hook(Events.member_broken, _on_member_broken)
	_hook(Events.hat_shot, func(p: Node, s: Node, _at: Vector3) -> void: _sit_add("hats_shot", "%s shot %s's hat off" % [_who(s), _who(p)]))
	for sig: Signal in [Events.person_fell, Events.person_surrendered]:
		_hook(sig, func(p: Node, _x: Variant = null) -> void: _friend_out(p))
	_hook(Events.person_died, func(p: Node, _c: StringName) -> void: _friend_out(p))
	_hook(Events.person_surrendered, func(p: Node) -> void:
		if p in gang:
			_sit_add("surrenders", "%s gives up" % _who(p)))
	_hook(Events.person_died, func(p: Node, cause: StringName) -> void: _note("died", "%s died (%s)" % [_who(p), cause]))
	_hook(Events.person_fell, func(p: Node, conscious: bool) -> void: _note("fell", "%s went down%s" % [_who(p), "" if conscious else ", out cold"]))
	# #607: flying glass, and whether it was off the pane his own shot (or hand) broke.
	_hook(Events.body_hit, func(info: Dictionary) -> void:
		if started and not done and info.get("kind", &"") == &"cut":
			var who: Node = info.get("person")
			var own := who in gang and _men.has(_mid(who)) and not _shots.is_empty() and float(_men[_mid(who)].get("_shot_t", -99.0)) >= t - 0.3
			_note("cut", "%s cut by glass in the %s%s" % [_who(who) if who is HumanBody else "you", info.get("segment", "?"), " (just after his own shot)" if own else ""]))
	_hook(Events.spoke, func(p: Node, text: String) -> void:
		if p in gang or (joe != null and p == joe):
			_note("said", "%s: \"%s\"" % [_who(p), text]))
	if joe != null:
		_joe_hooks()


## Joe beside you: 2.2 m to your right and a pace back, his gun out, following you (a Studio man as
## the stand-in: miner_s4_talking, until the Studio makes Joe).
func _joe_in(at: Vector3, yaw: float, town: TownLife) -> void:
	var basis := Basis(Vector3.UP, yaw)
	var pos := at + basis * Vector3(2.2, 0.0, 0.8)
	joe = HumanBody.new()
	joe.name = "Joe"
	joe.person_id = &"joe"
	joe.rng_seed = 300 + 10 * int(opts.seed)
	joe.body_model = StringName(opts.get("joe_model", "miner_s4_talking"))
	joe.shirt_color = Color(0.55, 0.5, 0.4)
	joe_brain = CompanionBrain.new()
	joe_brain.name = "Brain"
	joe_brain.follow_man(player)
	joe_brain.places = town.places
	joe.add_child(joe_brain)
	joe.enter(street, pos, yaw)
	_note("joe", "Joe beside you at %s" % str(_arr(pos)))


var _joe_was := ""


## What Joe's doing, each change of mind (the timeline's "joe" lines).
func _watch_joe() -> void:
	var b := joe_brain
	var tgt := _who(b.target) if b.target != null else "-"
	var now := "%s/%s on %s: %s" % [OutlawBrain.MOOD_NAMES[b.mood], OutlawBrain.Tactic.keys()[b.tactic], tgt, b.decision]
	if now != _joe_was:
		_joe_was = now
		_note("joe", now)


func _joe_hooks() -> void:
	_hook(Events.shot_fired, func(_o: Vector3, _d: Vector3, shooter: Node) -> void:
		if not started or done:
			return
		if shooter == joe:
			_joe.shots += 1
		elif shooter in gang:
			var b := brains.get(_mid(shooter)) as OutlawBrain
			if b != null and b.target == joe:
				_joe.gang_shots_at_him += 1)
	_hook(Events.bullet_hit, func(info: Dictionary) -> void:
		if not started or done:
			return
		var person: Variant = info.get("person")
		var shooter: Variant = info.get("shooter")
		if person == null or info.get("hat", false):
			return
		if person == joe:
			if shooter == player:
				_joe.hit_by_you += 1
			elif shooter in gang:
				_joe.hits_taken += 1
		elif person in gang and _men.has(_mid(person)):
			if shooter == joe:
				_joe.hits += 1
				if joe_brain.yours(person as Node):
					_joe.hits_on_your_man += 1
				_last_hitter[_mid(person)] = "joe"
			elif shooter == player:
				_last_hitter[_mid(person)] = "you")


func _joe_record() -> Dictionary:
	var put_out := {"you": 0, "joe": 0, "none": 0}
	for id in gang_ids:
		if float(_men[id].out_at) >= 0.0:
			var by := String(_last_hitter.get(id, "none"))
			put_out[by] = int(put_out[by]) + 1
	var st := joe_brain.stats if is_instance_valid(joe_brain) else {}
	var ph := joe.physiology if is_instance_valid(joe) else null
	return _joe.merged({"put_out": put_out, "line_s": snappedf(float(st.get("line_s", 0.0)), 0.01),
		"line_steps": int(st.get("line_steps", 0)), "held_fire": int(st.get("held_fire", 0)), "calls": int(st.get("calls", 0)),
		"downs": int(st.get("downs", 0)), "out_cold_s": snappedf(float(st.get("out_cold_s", 0.0)), 0.1),
		"alive": ph != null and ph.alive, "conscious": ph != null and ph.is_conscious(), "wounds": ph.wounds if ph else 0})


func _hook(sig: Signal, f: Callable) -> void:
	sig.connect(f)
	_hooks.append([sig, f])


func _unhook() -> void:
	for h: Array in _hooks:
		if (h[0] as Signal).is_connected(h[1]):
			(h[0] as Signal).disconnect(h[1])
	_hooks.clear()


func _on_shot(_origin: Vector3, _dir: Vector3, shooter: Node) -> void:
	if not started or done:
		return
	_shots.append(t)
	var who := _who(shooter)
	if _first.is_empty():
		_first["shot_by"] = who
		_first["shot_at"] = snappedf(t, 0.01)
	if shooter == player:
		_you.shots = int(_you.get("shots", 0)) + 1
		_you_shot = true
	elif shooter in gang:
		var m: Dictionary = _men[_mid(shooter)]
		m.shots += 1
		m._shot_t = t
		var b := brains[_mid(shooter)] as OutlawBrain
		var stay: Dictionary = m.get("_stay", {})
		if b.stepped_out():
			m._out_t = t  # his ball's hit, a tick on, is from out there though he's already turning back in
		if not stay.is_empty():
			stay.shots = int(stay.get("shots", 0)) + 1
			if b.stepped_out():
				stay.shots_out = int(stay.get("shots_out", 0)) + 1
		# Where his ball started against him (#595): what's first on the line to it from his eye, his
		# chest and his gun shoulder ("" nothing), and how far from his eye. Lying with his gun hand
		# through the floor, or up against a wall, his ball used to leave from the far side.
		var ex: Array[RID] = []
		for sid: StringName in (shooter as HumanBody).parts:
			ex.append(((shooter as HumanBody).parts[sid] as CollisionObject3D).get_rid())
		var hb := shooter as HumanBody
		var pr := [snappedf(t, 0.01)]
		for from: Vector3 in [b.senses.eye(), (hb.parts[&"chest"] as Node3D).global_position, (hb.parts[&"upper_arm_r"] as Node3D).global_position if hb.parts.has(&"upper_arm_r") else b.senses.eye()]:
			var q := PhysicsRayQueryParameters3D.create(from, _origin, Layers.BULLETS)
			PartsSync.along(q.from, q.to)
			q.exclude = ex
			var h := World.space(hb).intersect_ray(q)
			pr.append("" if h.is_empty() else ("%s:%s" % [(h.collider as StructureMember).kind, (h.collider as StructureMember).member_id] if h.collider is StructureMember else String((h.collider as Node).name)))
		pr.append(snappedf(b.senses.eye().distance_to(_origin), 0.01))
		# #607: and to the gun's drawn muzzle (his pose: the hand through a pane, the boards), which
		# the ball no longer starts from when something's between.
		var drawn := ""
		var gm := hb.held_gun as RevolverModel
		if gm != null and gm.muzzle != null:
			var q2 := PhysicsRayQueryParameters3D.create(b.senses.eye(), gm.muzzle.global_position, Layers.BULLETS)
			PartsSync.along(q2.from, q2.to)
			q2.exclude = ex
			var h2 := World.space(hb).intersect_ray(q2)
			drawn = "" if h2.is_empty() else ("%s:%s" % [(h2.collider as StructureMember).kind, (h2.collider as StructureMember).member_id] if h2.collider is StructureMember else String((h2.collider as Node).name))
		pr.append(drawn)
		if not m.has("muzzle_probe"):
			m["muzzle_probe"] = []
		(m.muzzle_probe as Array).append(pr)
		if b.covering > 0.0 or not b.senses.sees(player):
			m.suppressing_shots += 1
		elif t - float(m.get("_line_t", 0.0)) > NO_LINE and not _in_sight(b, player):
			# He "sees" you, and fires, with no clear line from his eyes to any of you: unfair.
			_unfair(m, "%s fired at you with no line to you for %.1f s" % [m.id, t - float(m.get("_line_t", 0.0))])
		# How far off his barrel was from where he meant it (degrees), at what range, at your head
		# or your chest: why he hit or missed.
		if b.hand != null and b._find_target() != null:
			var want: Vector3 = b._want_dir(_origin, b._find_target())
			if not m.has("shot_errors"):
				m["shot_errors"] = []
			(m.shot_errors as Array).append([snappedf(t, 0.01), snappedf(rad_to_deg(_dir.angle_to(want)), 0.01),
				snappedf(_origin.distance_to(player.global_position), 0.1), b._aim_head, snappedf(b.fear, 0.01),
				&"out" if b.stepped_out() else &"pointed" if b._pointing() else &"post" if b.cover.get("narrow", false) else &""])
	_note("shot", "%s fired" % who)


func _on_bullet_hit(info: Dictionary) -> void:
	if not started or done:
		return
	var person: Variant = info.get("person")
	var shooter: Variant = info.get("shooter")
	if person != null and info.get("hat", false):
		return
	if person != null:
		var victim: Node = (person as PlayerWounds).player if person is PlayerWounds else person
		var key := "%s@%d" % [_who(shooter), Engine.get_physics_frames()]
		var ball: Dictionary = _balls.get_or_add(key, {"by": _who(shooter), "t": snappedf(t, 0.01), "people": {}})
		ball.people[_who(victim)] = int(ball.people.get(_who(victim), 0)) + 1
		var first_of_charge := not _hit_frames.has(key)
		_hit_frames[key] = true
		if victim == player:
			if first_of_charge:
				_you.hits_taken = int(_you.get("hits_taken", 0)) + 1
				if not _you.has("first_hit_at"):
					_you.first_hit_at = snappedf(t, 0.01)
				if shooter in gang:
					var sm: Dictionary = _men[_mid(shooter)]
					sm.hits_on_you += 1
					if not (sm.get("_stay", {}) as Dictionary).is_empty():
						sm._stay.hits_on_you = int(sm._stay.hits_on_you) + 1
						if t - float(sm.get("_out_t", -9.0)) < OUT_LATE:
							sm._stay.hits_on_you_out = int(sm._stay.get("hits_on_you_out", 0)) + 1
					if _up((shooter as Node3D).global_position):
						sm.hits_from_up = int(sm.get("hits_from_up", 0)) + 1
				_first_hit("gang")
			_note("hit", "you hit in the %s by %s" % [info.get("segment", "?"), _who(shooter)])
		elif victim in gang:
			_men[_mid(victim)].hits_taken += 1
			var stay: Dictionary = _men[_mid(victim)].get("_stay", {})
			if not stay.is_empty():
				stay.hits = int(stay.hits) + 1
				if t - float(_men[_mid(victim)].get("_out_t", -9.0)) < OUT_LATE:
					stay.hits_out = int(stay.get("hits_out", 0)) + 1
			_men[_mid(victim)]._ball_t = t
			_fright(victim, "hit")
			if shooter == player:
				_you.pellet_hits = int(_you.get("pellet_hits", 0)) + 1
				if first_of_charge:
					_you.hits = int(_you.get("hits", 0)) + 1
					_first_hit("you")
			elif shooter in gang:
				_men[_mid(victim)].friendly_hits += 1
			_note("hit", "%s hit in the %s by %s" % [_who(victim), info.get("segment", "?"), _who(shooter)])
		else:
			_sit_add("townsfolk_hit", "%s hit by %s" % [_who(victim), _who(shooter)])
		return
	# (Ballistics names the shooter only on a hit on a man: anything else is everyone's.)
	if info.get("collider") is StructureMember or info.get("collider") is CharacterBody3D:
		return
	# Into the ground (or anything that isn't timber or a man): dust where it struck.
	var at: Vector3 = info.position
	_sit["ground_hits"] = int(_sit.get("ground_hits", 0)) + 1
	for man: HumanBody in _live():
		if float(_men[_mid(man)].out_at) < 0.0 and Vector2(at.x - man.global_position.x, at.z - man.global_position.z).length() < DUST_NEAR:
			_sit_add("dust_by_man", "dust kicked up round %s" % _who(man))
			break
	var eye := player.camera.global_position
	for man: HumanBody in _live():
		if not is_instance_valid(man) or float(_men[_mid(man)].out_at) >= 0.0:
			continue
		var chest := (man.parts[&"chest"] as Node3D).global_position
		var seg := chest - eye
		var u := clampf((at - eye).dot(seg) / seg.length_squared(), 0.0, 1.0)
		if u > 0.1 and u < 0.97 and (eye + seg * u).distance_to(at) < DUST_LINE:
			_sit_add("dust_on_line", "dust thrown up between you and %s" % _who(man))
			break


func _on_near_miss(person: Node, shooter: Node, dist: float, _at: Vector3, _speed: float, _tumbling: bool) -> void:
	if not started or done:
		return
	if person == player:
		_you.near_misses = int(_you.get("near_misses", 0)) + 1
		_note("near_miss", "a round from %s passed %.1f m from you" % [_who(shooter), dist])
	elif person in gang:
		_men[_mid(person)].near_misses_on_him += 1
		_fright(person, "near miss")
		if shooter == player:
			_men[_mid(person)]._ball_t = t  # the ball tells him which way


## A clear line from his eyes to your head, chest or hips (the scenery only, nobody's body).
func _in_sight(b: OutlawBrain, who: Player) -> bool:
	var space := World.space(who)
	var eye: Vector3 = b.senses.eye()
	for to in [who.camera.global_position, who.global_position + Vector3.UP * 1.2, who.global_position + Vector3.UP * 0.6]:
		var q := PhysicsRayQueryParameters3D.create(eye, to, Layers.WORLD)
		q.exclude = [who.get_rid()]
		var hit := space.intersect_ray(q)
		if hit.is_empty() or (hit.position as Vector3).distance_to(to) < 0.2:
			return true
	return false


## Unseen, his idea of where you are jumps further than you could have walked since he last knew
## (3 m and 2 m a second, the perception lab's reckoning), with no friend shouting it and no ball
## of yours past him: he put a name to a sound he couldn't place (the perception lab's leak).
## Doubtful knowing, flagged once 0.2 s have passed with no friend's shout and no ball to explain it.
func _settle_doubts() -> void:
	for d: Dictionary in _doubtful.duplicate():
		if t - float(d.t) < 0.2:
			continue
		_doubtful.erase(d)
		var m: Dictionary = d.m
		if absf(_told_t - float(d.t)) < 1.0 or absf(float(m.get("_ball_t", -99.0)) - float(d.t)) < 1.0:
			continue
		var list: Array = record.get_or_add("unfair", [])
		list.append([snappedf(float(d.t), 0.01), d.text, d.lines])
		m.unfair = int(m.get("unfair", 0)) + 1
		_note("unfair", d.text)


func _watch_knowing(m: Dictionary, b: OutlawBrain, pv: Dictionary) -> void:
	if b.senses.sees(player):
		pv.known_at = player.global_position
		pv.known_t = t
		pv.heard_time = float((b.senses.known.get(player, {}) as Dictionary).get("heard_time", -INF))
		return
	var k: Dictionary = b.senses.known.get(player, {})
	var ht := float(k.get("heard_time", -INF))
	if ht <= float(pv.get("heard_time", -INF)) + 0.0001:
		return
	pv.heard_time = ht
	var at: Vector3 = k.get("heard_pos", Vector3.INF)
	var was: Vector3 = pv.get("known_at", Vector3.INF)
	var reach := 3.0 + 2.0 * (t - float(pv.get("known_t", t)))
	var jump := Vector2(at.x - was.x, at.z - was.z).length() if was != Vector3.INF else 0.0
	var told := t - _told_t < 1.0 or t - float(m.get("_ball_t", -99.0)) < 1.0
	m.placed_unseen = int(m.get("placed_unseen", 0)) + 1
	if was != Vector3.INF:
		m.worst_overshoot_m = snappedf(maxf(float(m.get("worst_overshoot_m", -99.0)), jump - reach), 0.1)
	if jump > reach and not told and t - float(m.get("_line_t", 0.0)) > NO_LINE and not _in_sight(b, player):
		# Held a moment: a friend's shout or a ball in the same tick may land after this check.
		_doubtful.append({"m": m, "t": t, "text": "%s placed you %.0f m from where he last knew you (more than you could walk), unseen and untold" % [m.id, jump],
			"lines": _line_report(b)})
	pv.known_at = at
	pv.known_t = t


## Each ray from his eyes to you (Senses' points and this check's) and what stops it, for the record.
func _line_report(b: OutlawBrain) -> Dictionary:
	var space := World.space(player)
	var eye: Vector3 = b.senses.eye()
	var out := {"eye": _arr(eye), "you": _arr(player.global_position), "crouched": player.is_crouching,
		"senses_sees": b.senses.sees(player)}
	var pts := {"head": player.camera.global_position, "chest": player.global_position + Vector3.UP * 1.2,
		"low": player.global_position + Vector3.UP * (0.9 if player.is_crouching else 0.6)}
	for key: String in pts:
		var to: Vector3 = pts[key]
		var q := PhysicsRayQueryParameters3D.create(eye, to, Layers.WORLD)
		q.exclude = [player.get_rid()]
		var hit := space.intersect_ray(q)
		out[key] = "clear" if hit.is_empty() else "%s (%s) %.2f m short" % [String((hit.collider as Node).name),
			String((hit.collider as Node).get_parent().name) if (hit.collider as Node).get_parent() else "",
			(hit.position as Vector3).distance_to(to)]
	return out


func _unfair(m: Dictionary, text: String) -> void:
	var list: Array = record.get_or_add("unfair", [])
	list.append([snappedf(t, 0.01), text, _line_report(brains[m.id])])
	m.unfair = int(m.get("unfair", 0)) + 1
	_note("unfair", text)


## Something that frightens him (for the fear ledger). Several in one tick: the strongest is
## named (a ball into him over one past him over a friend out of it over a friend's shout).
func _fright(man: Node, why: String) -> void:
	if not man in gang:
		return
	var frame := Engine.get_physics_frames()
	var was: Array = _fear_why.get(_mid(man), ["", -9])
	if int(was[1]) == frame and _FRIGHTS.find(String(was[0]).get_slice(" (", 0)) <= _FRIGHTS.find(why.get_slice(" (", 0)):
		return
	_fear_why[_mid(man)] = [why, frame]


## A friend out of it: it frightens the rest.
func _friend_out(p: Node) -> void:
	if p in gang:
		for other in _live():
			if other != p:
				_fright(other, "a friend down or quit")


func _about_you(n: Node) -> bool:
	return n == player


func _on_callout(speaker: Node, kind: StringName, _about: Node, _at: Vector3) -> void:
	if not started or done or not speaker in gang:
		return
	if kind in [&"fall_back", &"give_up", &"quit", &"down", &"dead"]:
		for other in _live():
			if other != speaker:
				_fright(other, "a friend's shout (%s)" % kind)
	var m: Dictionary = _men[_mid(speaker)]
	m.callouts[String(kind)] = int(m.callouts.get(String(kind), 0)) + 1
	if _about_you(_about):  # any shout naming you (spotted, flank, hit, covering, help...) tells his friends where
		_told_t = t  # where you are, shouted for his friends to hear
	if kind == &"spotted" and _about_you(_about) and t - float(m.get("_line_t", 0.0)) > NO_LINE \
			and not _in_sight(brains[_mid(speaker)], player):
		_unfair(m, "%s called he'd spotted you with no line to you for %.1f s" % [m.id, t - float(m.get("_line_t", 0.0))])
	if kind == &"flank":
		m.flanks += 1
	var sh := speaker as HumanBody
	_note("callout", "%s called %s%s" % [m.id, kind, " (down)" if sh.limp or sh.prone or sh.rising else ""])


func _on_member_broken(id: StringName) -> void:
	if started and not done and String(id).contains("walk_"):
		_walk_broken += 1
	if not started or done or not _members.has(id):
		return
	var at := Vector3.INF
	for m: StructureMember in _members[id]:
		if is_instance_valid(m):
			at = m.world_aabb().get_center()
	if at == Vector3.INF:
		return
	_sit["members_broken"] = int(_sit.get("members_broken", 0)) + 1
	for man: HumanBody in _live():
		if not is_instance_valid(man):
			continue
		var b := brains[_mid(man)] as OutlawBrain
		if b.tactic in [OutlawBrain.Tactic.HIDDEN, OutlawBrain.Tactic.PEEKING] and b.cover.has("at") \
				and Vector2(at.x - b.cover.at.x, at.z - b.cover.at.z).length() < COVER_NEAR:
			_sit_add("cover_shot_away", "%s's cover broken (%s)" % [_men[_mid(man)].id, id], 1.0)
			return
	if Vector2(at.x - player.global_position.x, at.z - player.global_position.z).length() < COVER_NEAR:
		_sit_add("cover_shot_away", "your cover broken (%s)" % id, 1.0)


func _first_hit(side: String) -> void:
	if not _first.has("hit_by"):
		_first["hit_by"] = side
		_first["hit_at"] = snappedf(t, 0.01)


## A situation change, counted once per `apart` seconds of its kind (a burst of splinters is one).
func _sit_add(kind: String, text: String, apart := 0.0) -> void:
	var list: Array = _sit.get(kind, [])
	if apart > 0.0 and not list.is_empty() and t - float(list[-1]) < apart:
		return
	list.append(snappedf(t, 0.1))
	_sit[kind] = list
	_note("situation", text)


func _note(kind: String, text: String) -> void:
	_timeline.append([snappedf(t, 0.01), kind, text])


func _who(n: Variant) -> String:
	if n == null or not is_instance_valid(n):
		return "someone"
	if n == player or n is PlayerWounds:
		return "you"
	if n is HumanBody:
		return String((n as HumanBody).person_id)
	return String((n as Node).name)


# -- The end --------------------------------------------------------------------------------------

## Gone (a played run's scene reloaded, the lab done): the town's gang fights as the game's does again,
## not with the fixes this fight was given (play.gd's trial "D+").
func _exit_tree() -> void:
	OutlawBrain.d_fixes = OutlawBrain.D_FIXES.duplicate()
	if folk != null:
		ValleyFolk.murder_auto = _murder_was
	HumanBody.keep_stride = HumanBody.KEEP_STRIDE_GAME


func _finish(why: String) -> void:
	done = true
	if why in ["you_dead", "you_down"]:
		# The fight's over with you down: you stay as you are (the game would bring you round at the
		# doctor's 4 s on, "alive" after "Dead (brain)": #595).
		player.wounds.stays_down = true
	if bot:
		bot.teardown()
	_unhook()
	var ph := player.wounds.physiology
	var clock := street.find_child("DayCycle", true, false) as DayCycle
	record["hour_at_end"] = snappedf(clock.time_of_day, 0.01)
	var outcomes := {}
	for id in gang_ids:
		var m: Dictionary = _men[id]
		m.erase("_cover")
		m.erase("_limp_t")
		var b = brains.get(id)
		if is_instance_valid(b):
			m["fear_named"] = _named((b as OutlawBrain).fear_from)
		m.erase("_line_t")
		m.erase("_ball_t")
		m.erase("_out_t")
		outcomes[m.outcome] = int(outcomes.get(m.outcome, 0)) + 1
	var ending := why
	if why == "gang_out":
		# How the last of them went.
		var last: Dictionary = {}
		for id in gang_ids:
			if last.is_empty() or float(_men[id].out_at) > float(last.out_at):
				last = _men[id]
		ending = "all_dead" if outcomes.get("dead", 0) == gang.size() else String(last.outcome)
	var shots: Array = [0.0] + _shots + [t]
	var quiet := 0.0
	var quiet_from := 0.0
	for i in range(1, shots.size()):
		if float(shots[i]) - float(shots[i - 1]) > quiet:
			quiet = float(shots[i]) - float(shots[i - 1])
			quiet_from = float(shots[i - 1])
	var gang_shots := 0
	var gang_hits := 0
	for id in gang_ids:
		gang_shots += int(_men[id].shots)
		gang_hits += int(_men[id].hits_on_you)
	var minutes := maxf(t / 60.0, 1.0 / 60.0)
	var you := {"down": not ph.is_conscious(), "dead": not ph.alive, "blood_ml": int(ph.blood_ml), "wounds": ph.wounds,
		"shots": int(_you.get("shots", 0)), "hits": int(_you.get("hits", 0)), "pellet_hits": int(_you.get("pellet_hits", 0)),
		"hits_taken": int(_you.get("hits_taken", 0)), "first_hit_at": _you.get("first_hit_at", -1.0),
		"near_misses": int(_you.get("near_misses", 0)), "near_misses_per_min": snappedf(float(_you.get("near_misses", 0)) / minutes, 0.1)}
	if bot:
		you.merge(bot.stats)
	else:
		you.merge({"relocations": int(_you.get("relocations", 0)), "crouched_s": snappedf(float(_you.get("crouched_s", 0.0)), 0.1)})
	var sit := {}
	for k: String in ["cover_shot_away", "lamps_hit", "fires_started", "dust_on_line", "dust_by_man", "surrenders", "flights", "hats_shot", "townsfolk_hit", "shaken", "rallied"]:
		sit[k] = (_sit.get(k, []) as Array).size()
	sit["members_broken"] = int(_sit.get("members_broken", 0))
	sit["ground_hits"] = int(_sit.get("ground_hits", 0))
	sit["most_timber_alight"] = _fire_max
	sit["times"] = {}
	for k: String in _sit:
		if _sit[k] is Array:
			sit.times[k] = _sit[k]
	var men := {}
	for id in gang_ids:
		_end_move(_men[id], "fight over")
		_end_stay(_men[id], "fight over")
		men[id] = _men[id]
	record.merge({
		"variant": String(opts.get("variant", "C")), "opening": String(opts.get("opening", "")), "fixes": String(opts.get("fixes", "all")), "dress": String(opts.get("dress", "")), "scenario": opts.scenario, "hour": opts.hour, "weapon": opts.weapon, "style": opts.style, "bodies": opts.bodies,
		"seed": int(opts.seed), "physics_thread": Settings.physics_thread, "aim_sd": float(opts.get("aim", 1.0)), "length_s": snappedf(t, 0.01), "end": why, "ending": ending, "outcomes": outcomes,
		"first_shot_by": _first.get("shot_by", "none"), "first_shot_at": _first.get("shot_at", -1.0),
		"first_hit_by": _first.get("hit_by", "none"), "first_hit_at": _first.get("hit_at", -1.0),
		"you": you, "gang": {"shots": gang_shots, "hits_on_you": gang_hits}, "men": men, "situations": sit,
		"longest_quiet_s": snappedf(quiet, 0.01), "longest_quiet_from": snappedf(quiet_from, 0.01),
		"perf": _perf(), "timeline": _timeline, "track": _track, "walk_members_broken": _walk_broken,
		"balls_through": _balls.values().filter(func(b: Dictionary) -> bool: return (b.people as Dictionary).size() >= 2),
		"most_people_one_ball": _balls.values().reduce(func(a: int, b: Dictionary) -> int: return maxi(a, (b.people as Dictionary).size()), 0)})
	if joe_brain != null:
		record["joe"] = _joe_record()
	Prof.on = false
	if _shoot_dir != "":
		_capture.call_deferred("t%05.1f" % t)
	if not human:  # (you playing: they carry on as they were)
		for man: HumanBody in _live():
			(brains[_mid(man)] as OutlawBrain).set_physics_process(false)


func _prof_delta() -> Dictionary:
	var now: Dictionary = Prof._sum
	var out := {}
	for k: StringName in now:
		var v := int(now[k])
		var was := int(_prof_last.get(k, 0))
		out[k] = float(v - was if v >= was else v) / 1000.0
	_prof_last = now.duplicate()
	return out


## What the frame cost: each Prof timer a frame in the fight, the people's share against the second
## before the gang came (two townsfolk and you), and the whole physics frame's wall time (headless:
## no drawing; this workspace's core, x0.65 for Sean's, CLAUDE.md).
func _perf() -> Dictionary:
	var n := maxf(_fight_frames, 1)
	var per := {}
	var people := 0.0
	var calm := 0.0
	for k: StringName in _prof_fight:
		per[String(k)] = snappedf(float(_prof_fight[k]) / n, 0.001)
		if k in PEOPLE:
			people += float(_prof_fight[k]) / n
	for k: StringName in _prof_calm:
		if k in PEOPLE:
			calm += float(_prof_calm[k]) / maxf(_calm_frames, 1)
	var pf := _people_frames.duplicate()
	pf.sort()
	var fu := _frame_us.duplicate()
	fu.sort()
	return {"frames": _fight_frames, "per_system_ms": per, "people_ms": snappedf(people, 0.001), "people_calm_ms": snappedf(calm, 0.001),
		"three_men_ms": snappedf(people - calm, 0.001), "people_p95_ms": snappedf(float(pf[int(pf.size() * 0.95)]) if not pf.is_empty() else 0.0, 0.001),
		"frame_ms": snappedf(_mean(fu) / 1000.0, 0.01), "frame_p95_ms": snappedf(float(fu[int(fu.size() * 0.95)]) / 1000.0 if not fu.is_empty() else 0.0, 0.01),
		"frame_max_ms": snappedf(float(fu[-1]) / 1000.0 if not fu.is_empty() else 0.0, 0.01),
		"frames_over_ms": {"16.7": fu.filter(func(u: int) -> bool: return u > 16667).size(), "28": fu.filter(func(u: int) -> bool: return u > 28000).size(),
			"43": fu.filter(func(u: int) -> bool: return u > 43077).size()},
		"worst": _worst, "first_shot_frame_ms": snappedf(_first_shot_ms, 0.01),
		"outlaw_brain_max_ms": snappedf(_brain_max, 0.01), "outlaw_brain_long_frames": _brain_long,
		"outlaw_tick_max_ms": snappedf(OutlawBrain._tick_ms_max, 0.01), "outlaw_tick_max_why": OutlawBrain._tick_ms_why,
		"outlaw_tick_asks_max": OutlawBrain._tick_asks_max, "outlaw_tick_asks_why": OutlawBrain._tick_asks_why,
		"probe": _probe_totals(n), "first_shot_frames": _first_frames, "align": _align}


## SubtreeProbe's whole fight, ms a frame, the heaviest 40 (empty without GF_PROBE).
func _probe_totals(n: float) -> Dictionary:
	if not _probe:
		return {}
	var tot: Dictionary = SubtreeProbe.total
	var ks := tot.keys()
	ks.sort_custom(func(a: String, b: String) -> bool: return int(tot[a]) > int(tot[b]))
	var out := {}
	for k: String in ks.slice(0, 40):
		out[k] = snappedf(float(tot[k]) / 1000.0 / n, 0.001)
	return out


func _note_frame(ms: float, people: float, d: Dictionary) -> void:
	if not _parts_for.is_empty():
		_fill_parts(_parts_for, d)
		_parts_for = {}
	var brain := float(d.get(&"outlaw_brain", 0.0))
	_brain_max = maxf(_brain_max, brain)
	if brain > BRAIN_LONG_MS:
		_brain_long += 1
	if _first.has("shot_at") and t - float(_first.shot_at) <= FIRST_SHOT_S:
		_first_shot_ms = maxf(_first_shot_ms, ms)
		if _probe:
			var ks := d.keys().filter(func(k: StringName) -> bool: return not String(k) in ["window", "step", "rest", "rest_idle", "rest_after"] and not String(k).begins_with("q_") and not String(k).begins_with("n_"))
			ks.sort_custom(func(a: StringName, b: StringName) -> bool: return float(d[a]) > float(d[b]))
			var tops := {}
			for k: StringName in ks.slice(0, 8):
				tops[String(k)] = snappedf(float(d[k]), 0.01)
			var pf: Dictionary = SubtreeProbe.last_frame
			var pk := pf.keys()
			pk.sort_custom(func(a: String, b: String) -> bool: return int(pf[a]) > int(pf[b]))
			var probe := {}
			for k: String in pk.slice(0, 8):
				probe[k] = snappedf(float(pf[k]) / 1000.0, 0.01)
			_first_frames.append({"t": snappedf(t, 0.01), "ms": snappedf(ms, 0.01), "top": tops, "probe": probe})
	if _worst.size() >= WORST_N and ms <= float(_worst[-1].ms):
		return
	# Its heaviest systems (Prof's timers this frame; `window`, `step` and `rest` are the whole frame's parts).
	var keys := d.keys().filter(func(k: StringName) -> bool: return not String(k) in ["window", "step", "rest", "rest_idle", "rest_after"] and not String(k).begins_with("q_") and not String(k).begins_with("n_") and not String(k).begins_with("lab_"))
	keys.sort_custom(func(a: StringName, b: StringName) -> bool: return float(d[a]) > float(d[b]))
	var top := {}
	for k: StringName in keys.slice(0, 8):
		top[String(k)] = snappedf(float(d[k]), 0.01)
	# The timers' sum, so the untimed part shows; where the frame went (`parts`, `probe`) is filled in
	# next tick, where PhysicsWindow and SubtreeProbe have it (they close a frame as the next begins).
	var timed := 0.0
	for k: StringName in keys:
		timed += float(d[k])
	var entry := {"t": snappedf(t, 0.01), "ms": snappedf(ms, 0.01), "people_ms": snappedf(people, 0.01), "top": top,
		"timed_ms": snappedf(timed, 0.01)}
	_worst.append(entry)
	_parts_for = entry
	_worst.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.ms) > float(b.ms))
	if _worst.size() > WORST_N:
		_worst.resize(WORST_N)


## A worst frame's parts (PhysicsWindow: our ticks, the engine's step and deferred calls, the idle
## process, what follows it) and, with GF_PROBE, its heaviest subtrees: read the tick after it.
func _fill_parts(entry: Dictionary, d: Dictionary) -> void:
	var parts := {}
	for k in ["window", "step", "rest_idle", "rest_after"]:
		parts[k] = snappedf(float(d.get(StringName(k), 0.0)), 0.01)
	entry["parts"] = parts
	if _probe:
		var pf: Dictionary = SubtreeProbe.last_frame
		var pk := pf.keys()
		pk.sort_custom(func(a: String, b: String) -> bool: return int(pf[a]) > int(pf[b]))
		var probe := {}
		for k: String in pk.slice(0, 10):
			probe[k] = snappedf(float(pf[k]) / 1000.0, 0.01)
		entry["probe"] = probe


func _mean(a: Array) -> float:
	var s := 0.0
	for v in a:
		s += float(v)
	return s / maxf(a.size(), 1)


# -- Pictures (drawn runs only) -------------------------------------------------------------------

## Two frames now: your eyes and the scenario's overview camera, into the shots folder.
func _capture(tag: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	capturing += 1
	DirAccess.make_dir_recursive_absolute(_shoot_dir)
	RenderingServer.render_loop_enabled = true
	for i in DRAW_SETTLE:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shoot_dir.path_join("%s_you.png" % tag))
	if _overview == null:
		_overview = Camera3D.new()
		_overview.name = "GunfightOverview"
		street.add_child(_overview)
		_overview.attributes = player.camera.attributes
		_overview.cull_mask = player.camera.cull_mask
		_overview.far = player.camera.far
		_overview.global_position = _at(scen.camera.at)
		_overview.look_at(_at(scen.camera.look))
		_overview.fov = 60.0
	_overview.make_current()
	for i in DRAW_SETTLE:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_shoot_dir.path_join("%s_over.png" % tag))
	# Where each man and you are in the overview (fractions of the frame), for the sheet's labels.
	var marks := {}
	var vp := _overview.get_viewport().get_visible_rect().size
	var heads := {"you": player.camera.global_position}
	for man: HumanBody in _live():
		heads[_mid(man)] = (man.parts[&"head"] as Node3D).global_position if man.parts.has(&"head") else man.global_position + Vector3.UP * 1.7
	for k: String in heads:
		var w: Vector3 = heads[k] + Vector3.UP * 0.35
		if not _overview.is_position_behind(w):
			var sp := _overview.unproject_position(w)
			marks[k] = [snappedf(sp.x / vp.x, 0.001), snappedf(sp.y / vp.y, 0.001)]
	var f := FileAccess.open(_shoot_dir.path_join("%s_marks.json" % tag), FileAccess.WRITE)
	f.store_string(JSON.stringify(marks))
	f.close()
	player.camera.make_current()
	if not done:
		RenderingServer.render_loop_enabled = false
	capturing -= 1


## The men still in the world (a man who rode out of town is freed).
func _live() -> Array:
	return gang.filter(func(n: Variant) -> bool: return is_instance_valid(n))


## A man's id from his node (freed or not), "" if he isn't one of them.
func _mid(n: Variant) -> String:
	var i := gang.find(n)
	return gang_ids[i] if i >= 0 else ""


## The brain's own ledger of his fear (OutlawBrain.fear_from), rounded.
func _named(d: Dictionary) -> Dictionary:
	var out := {}
	for k: StringName in d:
		out[String(k)] = snappedf(float(d[k]), 0.001)
	return out


## A place in the arena: the street's own (world) metres, or the spec saloon's own space.
func _at(a: Array) -> Vector3:
	return _xf * _v(a)


func _v(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


## How he moves (#465): each run for cover (`moves`: when, from and to, how far in a straight line
## and by the way he meant, how far he ran, how long, how it ended: got there, switched to another
## spot on the way, or his decision that ended it; whether it was to a post, up on the galleries, a
## climb) and each stay behind cover once he's there (`stays`: how long, how long of it up
## shooting, hits taken and given there, why he left; `climbed` at the spot he went up the stair for,
## `screen` behind a balustrade's screen: #572).
func _watch_moves(m: Dictionary, b: OutlawBrain, man: HumanBody, delta: float) -> void:
	var pos := man.global_position
	var cov: Vector3 = b.cover.get("at", Vector3.INF) if not b.cover.is_empty() else Vector3.INF
	var moving := b.tactic == OutlawBrain.Tactic.MOVING
	var mv: Dictionary = m.get("_mv", {})
	if not mv.is_empty():
		if moving and cov == mv._to:
			mv.ran = float(mv.ran) + Vector2(pos.x - (mv._at as Vector3).x, pos.z - (mv._at as Vector3).z).length()
			mv._at = pos
			mv.s = float(mv.s) + delta
		else:
			var there: bool = b.tactic == OutlawBrain.Tactic.HIDDEN and cov == mv._to
			_end_move(m, "arrived" if there else ("switched" if moving else b.decision))
			if there:
				m._stay = {"t": snappedf(t, 0.01), "at": _arr(cov), "post": _at_post(cov), "up": _up(cov), "s": 0.0, "peek_s": 0.0,
					"climbed": b.cover.get("climb", false), "screen": b.cover.get("screen", false),
					"hits": 0, "hits_on_you": 0, "_at": cov, "_dec": b.decision}
	if moving and (m.get("_mv", {}) as Dictionary).is_empty():
		var way: Array = b.cover.get("route", [cov])
		var way_m := 0.0
		var at := pos
		for w: Vector3 in way:
			way_m += Vector2(w.x - at.x, w.z - at.z).length()
			at = w
		m._mv = {"t": snappedf(t, 0.01), "from": _arr(pos), "to": _arr(cov), "m": snappedf(Vector2(cov.x - pos.x, cov.z - pos.z).length(), 0.01),
			"way": snappedf(way_m, 0.01), "ran": 0.0, "s": 0.0, "post": _at_post(cov), "up": _up(cov), "climb": _up(cov) and not _up(pos),
			"_to": cov, "_at": pos}
	var st: Dictionary = m.get("_stay", {})
	if not st.is_empty():
		if b.tactic in [OutlawBrain.Tactic.HIDDEN, OutlawBrain.Tactic.PEEKING] and cov == st._at and not man.limp:
			st.s = float(st.s) + delta
			if b.tactic == OutlawBrain.Tactic.PEEKING:
				st.peek_s = float(st.peek_s) + delta
			# Stepped out from a post to aim (#566): how long out, how many times.
			var out := b.stepped_out()
			if out:
				m._out_t = t
				st.out_s = float(st.get("out_s", 0.0)) + delta
				if not st.get("_out", false):
					st.steps = int(st.get("steps", 0)) + 1
			st._out = out
		else:
			var why: String = b.decision if b.decision != st._dec else String(OutlawBrain.Tactic.keys()[b.tactic]).to_lower()
			if why.begins_with("leave his cover") and not b.cover.is_empty():
				# What he dropped it against (#294): where he takes your eyes to be now, against where
				# he took them to be when he chose it; whether he sees you; and whether it still hides
				# him from that first idea of you.
				var eye := b._eye_of(player)
				var was: Vector3 = b.cover.get("eye", Vector3.INF)
				var h := Cover.LIE_HEAD if b.cover.get("lie", false) else (Cover.HIDE_HEAD if b.cover.low else Cover.STAND_HEAD)
				st.drop = {"sees": b.senses.sees(player), "eye": _arr(eye), "chosen_eye": _arr(was) if was != Vector3.INF else [],
					"moved": snappedf(Vector2(eye.x - was.x, eye.z - was.z).length(), 0.01) if was != Vector3.INF else -1.0,
					"dy": snappedf(eye.y - was.y, 0.01) if was != Vector3.INF else 0.0, "you_crouched": player.is_crouching, "low": b.cover.low,
					"hides_from_chosen": was != Vector3.INF and Cover.hidden_at(World.space(man), st._at, was, h, b._exclude(player), true)}
			_end_stay(m, why)


func _end_move(m: Dictionary, how: String) -> void:
	var mv: Dictionary = m.get("_mv", {})
	if mv.is_empty():
		return
	mv.how = how
	mv.ran = snappedf(float(mv.ran), 0.01)
	mv.s = snappedf(float(mv.s), 0.01)
	mv.erase("_to")
	mv.erase("_at")
	(m.get_or_add("moves", []) as Array).append(mv)
	m._mv = {}


func _end_stay(m: Dictionary, why: String) -> void:
	var st: Dictionary = m.get("_stay", {})
	if st.is_empty():
		return
	st.left = why
	st.s = snappedf(float(st.s), 0.01)
	st.peek_s = snappedf(float(st.peek_s), 0.01)
	if st.has("out_s"):
		st.out_s = snappedf(float(st.out_s), 0.01)
	st.erase("_out")
	st.erase("_at")
	st.erase("_dec")
	(m.get_or_add("stays", []) as Array).append(st)
	m._stay = {}


## The spec saloon's posts a man might stand behind: the galleries' in the hall, the hall stair's,
## the street balcony's along the boardwalk (saloon.json), at their feet in the world.
func _spec_posts() -> Array[Vector3]:
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://config/buildings/saloon.json"))
	var out: Array[Vector3] = []
	for l: Array in [spec.posts.free, spec.stairs[0].posts, spec.balconies[0].posts]:
		for p: Array in l:
			out.append(SpecSaloon.at(Vector3(float(p[0]), 0.78, float(p[1]))))
	return out


## A spot right by a post (his cover the post, by where he stands).
func _at_post(at: Vector3) -> bool:
	for p in _posts:
		if Vector2(at.x - p.x, at.z - p.z).length() < 0.6 and absf(at.y - p.y) < 1.0:
			return true
	return false


## Up on the galleries (or the stair's top half, the rooms, the street balcony).
func _up(at: Vector3) -> bool:
	return at.y > _floor_y + 2.0


func _arr(v: Vector3) -> Array:
	return [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]
