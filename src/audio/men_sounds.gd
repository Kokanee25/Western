class_name MenSounds
## What you hear of other men (combat C6, #1375; docs/reviews/2026-11-combat-audit.md "You can't
## hear them"): their steps by what they stand on, louder running; a hammer cocked (drawn, after a
## shot, loaded again); a revolver's gate, its cases knocked out and the rounds going in; a body
## going down; a dropped gun and a spent case landing; glass underfoot. Every one placed at the man
## by GameAudio (late by the distance, the air, the room, a wall between), from what the men and
## things are doing (HumanBody's stride, fall and gun; OutlawBrain's rounds and reload; the loose
## cases, guns and shards' own falls): nothing scripted per scene.
##
## Ticked by PeopleTick after the people's tick, on the main thread, so each man's stride and
## brain are this tick's. Synthesised stand-ins (SynthSounds: case_*, body_fall_*, gun_drop_*,
## glass_crunch; the steps and the gun's clicks were already there) till there are recordings.

## A loose thing (a case, a gun) or a man's pelvis "lands" when it was falling faster than this
## (m/s) and the tick took at least LAND_STOP of it away.
const LAND_V := 0.8
const LAND_STOP := 0.6
## Bounces a loose thing is heard for.
const LANDS_HEARD := 2
## A fall is listened for this long after he goes down (s).
const FALL_WATCH := 2.5

## The ground one step covers (m), by his gait: half his stride.
const STEP_M := {&"walk": 0.7, &"run": 1.05, &"limp": 0.45, &"crawl": 0.25}

static var _hooked := false


## Each physics tick (PeopleTick): the men who ticked (`ticked`, of `men`) within hearing, and the loose things landing.
static func tick(men: Array[HumanBody], ticked := men) -> void:
	if men.is_empty() or not GameAudio.enabled():
		return
	var any: HumanBody = null
	for man in men:
		if is_instance_valid(man) and man.is_inside_tree():
			any = man
			break
	if any == null:
		return
	var ears := GameAudio.ears_of(any)
	if ears == null:
		return
	if not _hooked:
		_hooked = true
		Events.person_fell.connect(_on_fell)
	var k := GameAudio.t()
	var at_ears := ears.global_position
	var reach := maxf(maxf(k.step_reach, k.gun_reach), k.fall_reach)
	for man in ticked:
		if not is_instance_valid(man) or not man.is_inside_tree():
			continue
		var d := man.global_position.distance_to(at_ears)
		if d > reach:
			continue
		_man(man, d, k)
	_landings(any.get_tree(), at_ears, k)


## Boards or dirt under `at`: "boards" on any timber (a floor, a porch, a boardwalk, a kit prop),
## else "dirt". `exclude`: the walker's own bodies.
static func surface(world: Node, at: Vector3, exclude: Array[RID] = []) -> String:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.2, at + Vector3.DOWN * 0.4, Layers.STAND)
	q.exclude = exclude
	var under := World.space(world).intersect_ray(q)
	return "boards" if not under.is_empty() and (under.collider is StructureMember or under.collider is StructureCell or under.collider is KitProp) else "dirt"


## Glass underfoot: a shard within SoundTuning.glass_foot_m of `foot` crunches (the player's steps
## and other men's). True if it did.
static func glass_under(host: Node, foot: Vector3, volume_db := 0.0) -> bool:
	var k := GameAudio.t()
	var r2 := k.glass_foot_m * k.glass_foot_m
	for n: Node in host.get_tree().get_nodes_in_group(&"glass_shards"):
		var shard := n as Node3D
		if shard == null or not shard.is_inside_tree():
			continue
		var p := shard.global_position
		if absf(p.y - foot.y) < 0.3 and Vector2(p.x - foot.x, p.z - foot.z).length_squared() < r2:
			GameAudio.play(host, &"glass_crunch", foot, {"unit_size": k.step_unit_size, "volume_db": k.glass_db + volume_db,
					"pitch": 0.92 + 0.16 * fposmod(foot.x * 7.3 + foot.z * 3.1, 1.0)})
			return true
	return false


## His state between ticks (a meta on him): which half of his stride he was in, his rounds, his
## gun, his reload, his fall.
static func _state(man: HumanBody) -> Dictionary:
	var s: Dictionary = man.get_meta(&"men_sounds", {})
	if s.is_empty():
		s = {"n": 0, "rounds": -1, "drawn": false, "load": {}, "fall": 0.0, "vy": 0.0, "brain": null, "seen": false}
		for c: Node in man.get_children():
			if c is OutlawBrain:
				s.brain = c
		man.set_meta(&"men_sounds", s)
	return s


static func _man(man: HumanBody, d: float, k: SoundTuning) -> void:
	var s := _state(man)
	if man.limp:
		if float(s.fall) > 0.0 and d <= k.fall_reach:
			_falling(man, s, k)
		return
	# His steps: one each time he's covered a step's length of ground (his walk is drawn by his
	# gait's sines, a clip or the library's, so the ground he covers is what they all share).
	var at := man.global_position
	var last: Vector3 = s.get("at", at)
	s.at = at
	var moved := Vector2(at.x - last.x, at.z - last.z).length()
	if man.gait != &"" and moved > 0.0005 and moved < 1.0:
		s.went = float(s.get("went", 0.0)) + moved
		if float(s.went) >= STEP_M.get(man.gait, 0.7):
			s.went = 0.0
			if d <= k.step_reach:
				_step(man, s, k)
	else:
		s.went = STEP_M.get(man.gait, 0.7) * 0.6  # setting off: his first foot comes down soon
	if d <= k.gun_reach:
		_gun(man, s, k)


static func _step(man: HumanBody, s: Dictionary, k: SoundTuning) -> void:
	s.n = int(s.n) + 1
	var at := man.global_position
	var under := surface(man, at)
	var db: float = {&"run": k.step_run_db, &"limp": k.step_limp_db, &"crawl": k.step_crawl_db}.get(man.gait, k.step_walk_db)
	GameAudio.play(man, StringName("step_%s_%d" % [under, int(s.n) % 4]), at, {"unit_size": k.step_unit_size,
			"volume_db": db, "max_db": db + 3.0, "pitch": 0.94 + 0.03 * float((int(s.n) * 7 + man.get_instance_id()) % 5)})
	glass_under(man, at, db - k.step_walk_db)


## His gun: the hammer back when he draws, after each shot that leaves him a round, and when he's
## loaded again; his reload (OutlawBrain's) as the gate opening, each case knocked out (a real case,
## that lands where it falls), each round going in and the cylinder turned a notch, the gate shut.
static func _gun(man: HumanBody, s: Dictionary, k: SoundTuning) -> void:
	var gun := man.held_gun
	var drawn := gun != null and not man.gun_holstered
	if drawn and not bool(s.drawn) and bool(s.seen):
		_click(man, &"cock", k.cock_db, 0.3)
	s.drawn = drawn
	s.seen = true
	var brain := s.brain as OutlawBrain
	if brain == null or not is_instance_valid(brain) or gun == null:
		return
	var rounds := brain.rounds
	if int(s.rounds) >= 0 and rounds < int(s.rounds) and rounds > 0 and drawn:
		_click(man, &"cock", k.cock_db, 0.35)
	var ld: Dictionary = s.load
	var loading := brain._reload_left > 0.0 and rounds < brain.rounds_per_load
	if loading and ld.is_empty():
		ld = {"spent": brain.rounds_per_load - rounds, "out": 0, "in": 0}
		s.load = ld
		_click(man, &"gate", k.gate_db)
	elif not ld.is_empty() and rounds >= brain.rounds_per_load:
		_click(man, &"gate", k.gate_db, 0.0, 0.85)
		if drawn:
			_click(man, &"cock", k.cock_db, 0.5)
		s.load = {}
	elif loading:
		var p := clampf(1.0 - brain._reload_left / maxf(brain.reload_seconds, 0.01), 0.0, 1.0)
		var spent := int(ld.spent)
		if int(ld.out) < ceili(clampf((p - 0.05) / 0.35, 0.0, 1.0) * spent):
			ld.out = int(ld.out) + 1
			_click(man, &"ratchet", k.insert_db)
			_drop_case(man, gun, int(ld.out))
		if int(ld.in) < ceili(clampf((p - 0.45) / 0.5, 0.0, 1.0) * spent):
			ld.in = int(ld.in) + 1
			_click(man, &"insert", k.insert_db)
			_click(man, &"ratchet", k.insert_db - 4.0, 0.12)
	s.rounds = rounds


static func _click(man: HumanBody, id: StringName, db: float, after := 0.0, pitch := 1.0) -> void:
	var gun := man.held_gun
	var at := gun.global_position if gun != null and gun.is_inside_tree() else man.global_position + Vector3.UP
	GameAudio.play(man, id, at, {"unit_size": GameAudio.t().gun_unit_size, "volume_db": db, "max_db": db + 3.0,
			"after": after, "pitch": pitch})


## A spent case knocked out of his gate: real brass that falls and lands (heard by `_landings`).
static func _drop_case(man: HumanBody, gun: Node3D, i: int) -> void:
	var world := man.get_parent()
	if world == null or not gun.is_inside_tree():
		return
	var side := gun.global_transform.basis.x
	var push := side * (0.4 + 0.1 * float(i % 3)) + Vector3(0.0, -0.5, 0.0)
	ImpactEffects.spent_case(world, gun.global_position + side * 0.05, push)


## He went down: listen for his trunk hitting the ground (HumanBody's ragdoll); down on his belly by
## his own doing (prone, no ragdoll), a softer drop at once.
static func _on_fell(person: Node, _conscious: bool) -> void:
	var man := person as HumanBody
	if man == null or not man.is_inside_tree() or not GameAudio.enabled():
		return
	var s := _state(man)
	if man.limp:
		s.fall = FALL_WATCH
		s.vy = 0.0
		return
	var k := GameAudio.t()
	var under := surface(man, man.global_position)
	GameAudio.play(man, StringName("body_fall_" + under), man.global_position, {"unit_size": k.fall_unit_size * 0.5,
			"volume_db": k.fall_db - 8.0, "max_db": k.fall_db - 5.0, "after": 0.3})


## His pelvis's fall stopped by the ground (or a floor, a table): the thud, as loud as it hit.
static func _falling(man: HumanBody, s: Dictionary, k: SoundTuning) -> void:
	s.fall = float(s.fall) - 1.0 / Engine.physics_ticks_per_second
	var pelvis := man.parts.get(&"pelvis") as RigidBody3D
	if pelvis == null:
		return
	# Falling: the fastest he's come down; landed once the ground's taken half of that away.
	var vy := pelvis.linear_velocity.y
	var peak := minf(float(s.vy), vy)
	s.vy = peak
	if peak < -LAND_V and vy > peak * 0.5:
		s.fall = 0.0
		var was := peak
		var at := pelvis.global_position
		var db := k.fall_db + clampf(linear_to_db(-was / 3.0), -9.0, 3.0)
		var under := surface(man, at, [pelvis.get_rid()])
		GameAudio.play(man, StringName("body_fall_" + under), at, {"unit_size": k.fall_unit_size, "volume_db": db,
				"max_db": db + 3.0})


## Loose things landing: spent cases (his, yours) and dropped guns, each heard for its first
## LANDS_HEARD bounces, by what it lands on.
static func _landings(tree: SceneTree, ears: Vector3, k: SoundTuning) -> void:
	for group: StringName in [&"spent_cases", &"dropped_guns"]:
		var reach := k.gun_reach
		for n: Node in tree.get_nodes_in_group(group):
			var rb := n as RigidBody3D
			if rb == null or rb.sleeping or rb.freeze or not rb.is_inside_tree():
				continue
			var heard := int(rb.get_meta(&"lands_heard", 0))
			if heard >= LANDS_HEARD:
				continue
			var vy := rb.linear_velocity.y
			var was := float(rb.get_meta(&"fall_vy", 0.0))
			rb.set_meta(&"fall_vy", vy)
			if was < -LAND_V and vy - was > LAND_STOP:
				rb.set_meta(&"lands_heard", heard + 1)
				var at := rb.global_position
				if at.distance_to(ears) > reach:
					continue
				var gun := group == &"dropped_guns"
				var base := k.gun_drop_db if gun else k.case_db
				var db := base + clampf(linear_to_db(-was / 3.0), -12.0, 2.0) - 6.0 * heard
				var id := StringName(("gun_drop_" if gun else "case_") + surface(rb, at, [rb.get_rid()]))
				GameAudio.play(rb, id, at, {"unit_size": k.gun_unit_size * (2.0 if gun else 1.0), "volume_db": db,
						"max_db": db + 3.0, "normal": Vector3.UP, "pitch": 0.95 + 0.1 * fposmod(at.x * 13.7 + at.z * 5.3, 1.0)})
