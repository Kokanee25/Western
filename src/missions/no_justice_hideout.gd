class_name NoJusticeHideout
extends Act
## No Justice, step 3 (#843's plan, #934; data config/moments/no_justice_hideout.json, its _doc has the
## whole scene; lines from docs/scripts/no_justice.json's ride and fight). From the camp's trail: you
## set off with Joe, the ride's a card (riding isn't built, #478), and you come in the back way off the
## mesa onto the slope above the gang's line shack. Joe counts them; with the badge, the stand-off (#1887:
## he walks you in and calls Kett out, and it breaks); without it he asks how you want it and you
## choose by doing (creep in, or open fire). The crew are OutlawBrains posted about their camp
## (`hold`), the alarm theirs by what they see and hear; their calls are the script's lines in their
## own mouths (OutlawBrain.own_lines). Kett, the faded red shirt (S1), unarmed, breaks for the shack
## at the alarm and bars himself in (FalseFrontBuilding.shut_door): the act ends with the crew out of
## it and Kett barred in (step 4 forces the door), or dead or down outside.
##
## Joe is the CompanionBrain the camp handed over (`opts.joe`), or one made beside you.

const HOLED_UP := "holed_up"
const DEAD_OUTSIDE := "dead_outside"
const DOWN_OUTSIDE := "down_outside"
const DEAD_INSIDE := "dead_inside"

var folk: ValleyFolk
var joe: HumanBody
var joe_brain: CompanionBrain
var kett: HumanBody
var shack: FalseFrontBuilding
## The shack's whole depth from its front wall, the back storeroom in (#1250: 6.5 m; the room is `shack.depth`).
var shack_depth := 0.0
const SpecBuilding := preload("res://src/structures/spec_building.gd")
## The crew but Kett: {man, brain, id}.
var crew: Array[Dictionary] = []
var props: Array[Node3D] = []
var horses: Array[Node3D] = []
## The place's middle on its pad.
var centre := Vector3.ZERO
var ride_s := 0.0
var alarm_t := -1.0
var alarm_by := ""
var started := ""  # "opened" (your shot first), "seen" (they saw you or Joe first), "heard"
var kett_state := ""  # "", "running", HOLED_UP, DEAD_OUTSIDE, DOWN_OUTSIDE, DEAD_INSIDE
var kett_killer: Node = null
var state_t := 0.0
var _made: Array[Node] = []
var _trail_from := Vector3.ZERO
var _spoken := {}
var _kett_way: Array[Vector3] = []
var _kett_down_t := 0.0
var _kett_best := INF
var _kett_stuck := 0.0
var _over_t := -1.0
var _quit_given := false
var _call_t := 0.0
var _rng := RandomNumberGenerator.new()


var _down_t := -1.0


func begin() -> void:
	again_pace = _pace()
	_rng.seed = 934
	Events.shot_fired.connect(_on_shot)
	add_to_group(&"claims_use")  # (#1966: E held by Joe down in the fight is your hands on his wound)
	add_to_group(&"word_lines")  # (#1887: the stand-off's word is "Easy.")
	folk = street.get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk if street else null
	var l := ValleyLayout.main()
	var at2 := l.place_at(String(data.get("place", "hideout")))
	if at2 == Vector2.ZERO:
		_finish(&"no_place")
		return
	centre = Vector3(at2.x, _ground(at2.x, at2.y), at2.y)
	if opts.get("set_up", false):
		_set_up()
	StoryState.mark_checkpoint()  # a retry starts from the story as it is now (#864)
	var p := player()
	if p == null:
		_finish(&"no_player")
		return
	joe = opts.get("joe") as HumanBody if opts.get("joe") is HumanBody else null
	if joe == null or not is_instance_valid(joe):
		var at := p.global_position + p.global_transform.basis * Vector3(2.2, 0.0, 0.8)
		at.y = _ground(at.x, at.z) + 0.05
		joe = CompanionBrain.make_joe(street, at, p.rotation.y, p, folk.places if folk else null)
		_made.append(joe)
	joe_brain = joe.get_node(^"Brain") as CompanionBrain
	JoeLost.watch(self, joe, joe_brain)
	joe_brain.costume = true
	joe_brain.held = false
	_trail_from = p.global_position
	var rt := street.get_tree().get_first_node_in_group(&"ride_there") as RideThere if street else null
	if rt != null:
		rt.arrived.connect(_on_rode)
	if opts.get("arrive", false):
		_build_set()
		# Walked back in after you'd left it (#1621, `stay`): you and Joe where you are, not on the slope.
		_arrive(not opts.get("stay", false))
		if opts.has("back"):
			_note("back (%s): the set again, as after a load" % opts.back)
		# (A retry's own load keeps the world it came from; back after leaving, the world as you came back.)
		if GameReset.retry_world_for != moment_name or opts.has("back"):
			_keep_for_retry()
		return
	prompt(String(_prompts().get("trail", "")), 6.0)
	_go(&"trail")


## On the trail the list's yours ("Ride there", #1530): Joe rides with you (RideThere's companions; it
## waits for him if he's behind), and the hideout's the place to go. After it, the act's own refusal.
func ride_refusal() -> String:
	if state == &"trail" and not done:
		return ""
	return super.ride_refusal()


## Ridden from the trail (#1530's playtest: you came in alone and no hideout started): to the hideout,
## the act goes on as the walk's card does, in on the slope with Joe, the ride's time already passed;
## anywhere else, the trail starts again from where you are.
func _on_rode(to: StringName) -> void:
	if state != &"trail" or done:
		return
	var p := player()
	if p == null:
		return
	if to != StringName(data.get("place", "hideout")):
		_trail_from = p.global_position
		_note("rode to %s: the trail from there" % to)
		return
	var rt := street.get_tree().get_first_node_in_group(&"ride_there") as RideThere if street else null
	ride_s = float(rt._going.get("seconds", 0.0)) if rt else 0.0
	_note("rode to the hideout: %.0f s" % ride_s)
	_build_set()
	_arrive()
	_keep_for_retry()


## The world as you come in (under the card's or the ride's black), for the retry (GameReset.retry):
## the day, the hour and the town as they are, not a new game's (#1530's playtest: day 1 after Enter).
func _keep_for_retry() -> void:
	if street and street.is_inside_tree():
		GameReset.keep_for_retry(street.get_tree(), moment_name)


func _go(s: StringName) -> void:
	state = s
	state_t = 0.0
	_note("-> %s" % s)


## `-- --mission=no_justice_hideout` / the bridge's set_up: steps 1 and 2 done (No Law's sheriff
## dead, you his deputy with his revolver; Joe met at the doctor's, the camp seen, the trail read),
## you and Joe at the camp where he read it, early afternoon.
func _set_up() -> void:
	# Not the hour where the world was put back (a retry's or a load's clock is the world's: #1530).
	var c := clock()
	if c and not opts.get("world_kept", false):
		c.set_time(float(opts.get("hour", 11.9)))
	var before := {"nolaw.murder": "done", "nolaw.sheriff": "dead", "nolaw.deputy": true, "nolaw.revolver": "given",
			"nojustice.met": "nod", "nojustice.camp": "came", "nojustice.costume": true, "nojustice.trail": "hideout",
			"nojustice.knew_the_way": false}
	for k: String in before:
		if not StoryState.has_fact(k):
			fact(k, before[k])
	var p := player()
	if p == null:
		return
	var l := ValleyLayout.main()
	var camp := l.place_at("ute_community")
	var to := (Vector2(centre.x, centre.z) - camp).normalized()
	var at2 := camp + to * 30.0
	p.global_position = Vector3(at2.x, _ground(at2.x, at2.y) + 0.1, at2.y)
	p.velocity = Vector3.ZERO
	p.rotation.y = atan2(-to.x, -to.y)
	p.give(&"revolver")


# --- Where --------------------------------------------------------------------------------------

## A point of the place's frame [east, south] (m off its middle) on the ground.
func spot(xz: Array, up := 0.0) -> Vector3:
	var x := centre.x + float(xz[0])
	var z := centre.z + float(xz[1])
	return Vector3(x, _ground(x, z) + up, z)


static func _ground(x: float, z: float) -> float:
	return ValleyTerrain.main().height(x, z)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _prompts() -> Dictionary:
	return data.get("prompts", {})


## Inside the shack's walls (its own space).
func in_shack(at: Vector3) -> bool:
	if shack == null or not is_instance_valid(shack):
		return false
	var l := shack.global_transform.affine_inverse() * at
	return l.x > 0.15 and l.x < shack.width - 0.15 and l.z > 0.15 and l.z < shack_depth - 0.15 and l.y > -0.5 and l.y < 2.5


## The shack's spec (the line shack's, config/buildings/line_shack.json; {} for the old box).
func shack_spec() -> Dictionary:
	return shack.get(&"spec") if shack is SpecBuilding else {}


## A point of the shack's floor [x, z] (its own space), up `up` from its floor.
func shack_point(xz: Array, up := 0.0) -> Vector3:
	return shack.global_transform * Vector3(float(xz[0]), shack.floor_top + up, float(xz[1]))


## Where Kett hides (#1250: the storeroom's west end behind its door's leaf; the spec's `kett_corner`).
func kett_corner() -> Array:
	for u: Dictionary in shack_spec().get("use_points", []):
		if u.id == "kett_corner":
			return [u.at[0], u.at[2]]
	return []


## The way in from the door to the storeroom (the spec's walk, past its doorstep and sill): [x, z]s.
func shack_lane() -> Array:
	var w: Array = (shack_spec().get("walk", {}) as Dictionary).get("joe_to_kett", [])
	return w.filter(func(p: Array) -> bool: return float(p[1]) > 1.0)


## In the back storeroom (#1250: past the room's back wall).
func in_storeroom(at: Vector3) -> bool:
	return in_shack(at) and (shack.global_transform.affine_inverse() * at).z > shack.depth


func _shack_door(out_m: float) -> Vector3:
	return shack.global_transform * Vector3(shack.width * 0.5, 0.0, -out_m)


# --- The set ------------------------------------------------------------------------------------

func _build_set() -> void:
	if shack != null:
		return
	_build_shack()
	_build_fire()
	_build_props()
	_build_horses()
	_build_crew()
	_note("set: the shack, %d props, %d horses, %d men and Kett" % [props.size(), horses.size(), crew.size()])


## The line shack (#1091, #1250: the building lab's, config/buildings/line_shack.json, the moment's
## `shack.spec`), its middle at `shack.at`. (Changed by the art lane's #1250: the spec for the box.)
func _build_shack() -> void:
	var sd: Dictionary = data.get("shack", {})
	var sb := SpecBuilding.new()
	sb.spec_path = String(sd.get("spec", "res://config/buildings/line_shack.json"))
	sb.spec = SpecBuilding.load_spec(sb.spec_path)
	shack = sb
	shack.name = "HideoutShack"
	shack.structure_id = &"hideout_shack"
	var lot: Dictionary = sb.spec.lot
	var w := float(lot.width)
	var d := float(lot.depth)
	shack_depth = d
	for r: Array in lot.get("footprint", []):
		shack_depth = maxf(shack_depth, float(r[3]))
	var mid := spot(sd.get("at", [7.0, 5.0]))
	# Its floor on the ground's high corner (the pad's flat; a little set in where it's not), the
	# storeroom's back corners counted.
	var lo := INF
	for cx: float in [-0.5, 0.5]:
		for cz: float in [-0.5, 0.5, shack_depth / d - 0.5]:
			lo = minf(lo, _ground(mid.x + cx * w, mid.z + cz * d))
	shack.position = Vector3(mid.x - w * 0.5, lo, mid.z - d * 0.5)
	street.add_child(shack)
	_made.append(shack)
	if shack.get_member(StringName("%s/doorstep" % shack.structure_id)) == null:
		_build_doorstep(sd)


## A flat stone before the door, half the floor's height (#966's playtest: you can step 0.3 m, and
## the shack's floor stands higher than that off the ground; Joe and Kett walk up more).
func _build_doorstep(sd: Dictionary) -> void:
	var ds: Array = sd.get("doorstep", [1.1, 0.5])
	var h := shack.floor_top * 0.5
	var at := _shack_door(float(ds[1]) * 0.5)
	var body := StaticBody3D.new()
	body.name = "HideoutDoorstep"
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(float(ds[0]), h, float(ds[1]))
	cs.shape = box
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box.size
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.46, 0.42, 0.36)
	mat.roughness = 1.0
	mi.material_override = mat
	body.add_child(mi)
	street.add_child(body)
	body.global_transform = Transform3D(shack.global_basis, Vector3(at.x, shack.global_position.y + h * 0.5, at.z))
	_made.append(body)


func _build_fire() -> void:
	var at := spot(data.get("fire", [-2.0, -1.0]))
	var fire := Node3D.new()
	fire.name = "HideoutFire"
	street.add_child(fire)
	fire.global_position = at
	_made.append(fire)
	var log_mat := StandardMaterial3D.new()
	log_mat.albedo_color = Color(0.12, 0.08, 0.05)
	log_mat.roughness = 1.0
	for i in 3:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.06
		c.bottom_radius = 0.07
		c.height = 0.7
		c.radial_segments = 6
		m.mesh = c
		m.material_override = log_mat
		m.rotation = Vector3(PI * 0.5, i * TAU / 3.0, 0.0)
		m.position = Vector3(0.0, 0.08, 0.0)
		fire.add_child(m)
	var ember := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.16
	s.height = 0.14
	ember.mesh = s
	var em := StandardMaterial3D.new()
	em.albedo_color = Color(0.9, 0.35, 0.08)
	em.emission_enabled = true
	em.emission = Color(1.0, 0.42, 0.1)
	em.emission_energy_multiplier = 2.0
	ember.material_override = em
	ember.position = Vector3(0.0, 0.05, 0.0)
	fire.add_child(ember)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.3)
	light.light_energy = 0.8
	light.omni_range = 5.0
	light.position = Vector3(0.0, 0.5, 0.0)
	fire.add_child(light)


func _build_props() -> void:
	for d: Dictionary in data.get("props", []):
		if not PropKit.has(StringName(d.id)):
			continue
		var kp := PropKit.make(StringName(d.id))
		var at := spot(d.at)
		var b := Basis(Vector3.UP, deg_to_rad(float(d.get("yaw", 0.0))))
		if d.get("tipped", false):
			b = b * Basis(Vector3.FORWARD, PI * 0.5)
			at.y += 0.25
		kp.name = "Hideout_%s_%d" % [d.id, props.size()]
		kp.transform = Transform3D(b, at)
		if d.has("call"):
			kp.set_meta(&"call", String(d.call))
		street.add_child(kp)
		_made.append(kp)
		props.append(kp)


func _build_horses() -> void:
	var hd: Dictionary = data.get("horses", {})
	var n := int(hd.get("n", 0))
	var line_a: Array = hd.get("line", [])
	if n <= 0 or line_a.size() < 2 or not Horse.available():
		return
	var a := spot(line_a[0])
	var b := spot(line_a[1])
	var f: Array = hd.get("facing", [1.0, 0.0])
	var facing := Vector3(float(f[0]), 0.0, float(f[1])).normalized()
	for i in n:
		var at := a.lerp(b, (i + 0.5) / float(n)) - facing * 1.6
		at.y = _ground(at.x, at.z)
		var h := Horse.new()
		h.name = "HideoutHorse%d" % i
		street.add_child(h)
		h.global_transform = Transform3D(Basis(Vector3.UP, atan2(facing.z, -facing.x)), at)
		var nose := at + facing * 1.6
		h.tie_to(Vector3(nose.x, _ground(nose.x, nose.z) + 0.9, nose.z))
		horses.append(h)
		_made.append(h)


## The crew: five OutlawBrains posted about their camp, their lines the script's; Kett unarmed, no brain.
func _build_crew() -> void:
	var ids: Array[StringName] = []
	for m: Dictionary in data.get("crew", []):
		ids.append(StringName(m.id))
	var shirts: Array = data.get("crew_shirts", [])
	var k := 0
	for m: Dictionary in data.get("crew", []):
		var man := HumanBody.new()
		man.name = String(m.get("name", m.id))
		man.person_id = StringName(m.id)
		man.rng_seed = int(m.get("seed", 9340 + k))
		man.body_model = &"outlaw"
		man.start_holstered = true
		man.hat_color = Color(0.2, 0.16, 0.12)
		var at := spot(m.at, 0.05)
		var look := spot(m.get("look", [0, 0]), 1.0)
		if m.get("kett", false):
			man.has_gun = false
			var sh: Array = m.get("shirt", [0.62, 0.24, 0.2])
			man.shirt_color = Color(float(sh[0]), float(sh[1]), float(sh[2]))
			man.enter(street, at, HumanBody.yaw_toward(at, look))
			kett = man
			man.set_meta(&"carry_hint", true)  # (#2010: E's hint offered for him, not for the rest of the gang)
			_made.append(man)
			man.hit.connect(_kett_hit)
			man.died.connect(func(_c: StringName) -> void: _note("Kett dead"))
			continue
		var sh2: Array = shirts[k % shirts.size()] if not shirts.is_empty() else [0.5, 0.46, 0.4]
		man.shirt_color = Color(float(sh2[0]), float(sh2[1]), float(sh2[2]))
		man.has_gun = true
		var brain := OutlawBrain.new()
		brain.name = "Brain"
		brain.nerve = float(m.get("nerve", 0.6))
		brain.temper = float(m.get("temper", 0.5))
		brain.leads = bool(m.get("leads", false))
		var friends: Array[StringName] = []
		for o: StringName in ids:
			if o != man.person_id:
				friends.append(o)
		brain.friends = friends
		if folk:
			brain.places = folk.places
		brain.hold = {"inside": in_reach, "post": at, "look": look}
		brain.agenda = [{"do": &"post"}]
		brain.own_lines = _crew_lines()
		man.add_child(brain)
		man.move_child(brain, 0)
		man.enter(street, at, HumanBody.yaw_toward(at, look))
		var g := {"man": man, "brain": brain, "id": String(m.id), "name": man.name}
		crew.append(g)
		_made.append(man)
		_watch(g)
		k += 1
	claim_cast(crew.map(func(g: Dictionary) -> Variant: return g.man))


func _crew_lines() -> Dictionary:
	return {&"call_hit": [line("hit")], &"call_help": [line("leg")]}


## Where they fight: about their camp (OutlawBrain.hold's `inside`).
func in_reach(at: Vector3) -> bool:
	return at != Vector3.INF and _flat(at, centre) < float(data.get("reach_m", 70.0))


## What each man sees, hears and takes raises the alarm.
func _watch(g: Dictionary) -> void:
	if not Events.bullet_hit.is_connected(_on_bullet_hit):
		Events.bullet_hit.connect(_on_bullet_hit)
	var man := g.man as HumanBody
	var brain := g.brain as OutlawBrain
	man.hit.connect(func(_info: Dictionary) -> void:
		g["hit_s"] = _now_s()
		var p := player()
		var yours := first_shot in ["you", "joe"]
		if alarm_t < 0.0 and started == "":
			started = "opened" if yours else "heard"
		_alarm(brain, p.global_position if yours and p else man.global_position, "%s hit" % g.name))
	man.died.connect(func(c: StringName) -> void:
		_note("%s dead" % g.name)
		if g.get("quit", false):
			_quit_died(g, c)
		else:
			_bled_died(g, c))
	brain.mood_changed.connect(func(mood: OutlawBrain.Mood) -> void:
		if mood == OutlawBrain.Mood.SURRENDERED:
			g["quit"] = true
			g["quit_s"] = _now_s()
			# The last man's nerve breaking (fight.crew_quit): his words, said just after this.
			if crew.all(func(o: Dictionary) -> bool: return o == g or is_out(o)):
				brain.own_lines[&"surrender"] = [line_preview("quit")]
			_note("%s gives up" % g.name)
		elif mood == OutlawBrain.Mood.FLEEING:
			_note("%s runs" % g.name))
	(func() -> void:
		if not is_instance_valid(brain) or brain.senses == null:
			return
		brain.senses.spotted.connect(func(who: Node3D) -> void:
			if alarm_t < 0.0 and not talks_first() and (who is Player or who == joe):
				started = "seen"
				_alarm(brain, who.global_position, "%s saw %s" % [g.name, "you" if who is Player else "Joe"]))
		brain.senses.heard.connect(func(at: Vector3, kind: StringName, _who: Node) -> void:
			if alarm_t < 0.0 and kind in [&"gunshot", &"blast", &"glass", &"timber", &"crash"]:
				if started == "":
					started = "heard"
				_alarm(brain, at, "%s heard %s" % [g.name, kind]))).call_deferred()


## A man who'd given up is dead (#1865: Pete and Amos died a minute after they quit, the screen silent,
## and Joe's "That one is down." read as Joe finishing them). How: shot after he quit (by you, Joe or
## one of his own) or bled out of what broke him. Joe says it where he can see or hear it, and the story
## keeps it for the town (`nojustice.quit_dead`: name -> how; `nojustice.quit_shot`: who shot one, you first).
var quit_dead := {}


## Who put a ball in a man with his hands up (the body's own `hit` doesn't carry its shooter). Only a ball
## fired once his hands had been up `quit_seen_s` (#2010, the #2007 playtest: Boyd and Dutch were hit "the
## instant they gave up": the ball that broke him, or one already in the air, isn't shooting a man who'd quit).
func _on_bullet_hit(info: Dictionary) -> void:
	var who: Variant = info.get("person")
	if not info.get("shooter") is Node or not who is HumanBody:
		return
	for g: Dictionary in crew:
		if g.man == who and g.get("quit", false):
			if quit_before_shot(float(g.get("quit_s", 0.0)), float(info.get("age", 0.0)), _now_s(), float(data.get("quit_seen_s", 0.25))):
				g["shot_after_quit"] = info.shooter
			elif not g.get("quit_in_air", false):
				g["quit_in_air"] = true
				_note("%s gave up with a ball already coming" % g.name)


## The ball (in the air `age` s, hitting `now_s`) was fired at least `seen_s` after he gave up (`quit_s`).
static func quit_before_shot(quit_s: float, age: float, now_s: float, seen_s: float) -> bool:
	return now_s - age - quit_s >= seen_s


## The physics clock (s): the frame a man quits and the frame a ball lands on, the same count.
static func _now_s() -> float:
	return float(Engine.get_physics_frames()) / float(Engine.physics_ticks_per_second)


func _quit_died(g: Dictionary, _cause: StringName) -> void:
	var by: Variant = g.get("shot_after_quit")
	var how := "bled"
	if by is Node and is_instance_valid(by):
		how = "you" if by is Player else "joe" if by == joe else "them"
	quit_dead[String(g.name)] = how
	fact("nojustice.quit_dead", quit_dead.duplicate())
	if how != "bled":
		var was := String(StoryState.get_fact("nojustice.quit_shot")) if StoryState.has_fact("nojustice.quit_shot") else ""
		if was != "you":
			fact("nojustice.quit_shot", how)
	_note("%s died after he gave up: %s" % [g.name, "bled out" if how == "bled" else "shot by " + how])
	var man := g.man as HumanBody
	if joe == null or not is_instance_valid(joe) or not joe.physiology.is_conscious() or joe_brain.turned \
			or (not joe_brain.senses.sees(man) and joe.global_position.distance_to(man.global_position) > float(data.get("quit_heard_m", 25.0))):
		# Joe didn't see it: the screen says, if you're about (#1953: Dutch bled out in `events` only).
		var p := player()
		if p != null and p.global_position.distance_to(man.global_position) < float(data.get("quit_told_m", 45.0)):
			prompt(String(_prompts().get("quit_dead", "{name}'s dead. He'd given up.")).replace("{name}", String(g.name)), 4.0)
		return
	_say(joe, line("quit_" + how).replace("{name}", String(g.name)))


## A man still in it who bled out (#2011: Dutch died of blood loss in game 2 and nothing was said; a man shot dead
## falls where you see it): said if you're within `quit_told_m`.
## The crew's deaths not said (a set-up's: dead before you came).
var quiet_deaths := false


func _bled_died(g: Dictionary, cause: StringName) -> void:
	var p := player()
	if quiet_deaths or p == null or not (g.man is HumanBody) or not is_instance_valid(g.man) \
			or p.global_position.distance_to((g.man as HumanBody).global_position) > float(data.get("quit_told_m", 45.0)):
		return
	var text := crew_dead_words(String(g.name), cause, _now_s() - float(g.get("hit_s", -INF)))
	if text != "":
		prompt(text, 4.0)


## A man of theirs dead, in words ("" for one dropped by the ball that killed him: you see him fall). #2057 (the #2051
## playtest: Dutch and Boyd died with no line, the hideout's act over and the cabin's running, one of them choked):
## any death that comes `crew_dead_after_s` after his last hit is said, with how, whichever act is running.
func crew_dead_words(name: String, cause: StringName, since_hit_s: float) -> String:
	if since_hit_s < float(data.get("crew_dead_after_s", 1.5)):
		return ""
	if cause == &"blood_loss":
		return String(_prompts().get("crew_bled", "{name}'s dead. He bled out.")).replace("{name}", name)
	var how: Dictionary = _prompts().get("kett_dead_how", {})
	var why := String(how.get(String(cause), ""))
	return ("{name}'s dead." + (" " + why if why != "" else "")).replace("{name}", name)


## The alarm: the man who has it calls it (the script's), the rest go to it.
func _alarm(by: OutlawBrain, at: Vector3, what: String, call := true) -> void:
	if alarm_t >= 0.0 or done:
		return
	alarm_t = t
	alarm_by = String(by.body.person_id) if by else ""
	_note("the alarm: " + what)
	_choice_gone()
	_standoff_over()
	var p := player()
	if p == null:
		return
	if call and by != null and is_instance_valid(by) and by.body.physiology.is_conscious():
		var hill := p.global_position.y - centre.y > float(data.get("hill_over_m", 2.5)) \
				and _flat(p.global_position, centre) > float(data.get("hill_far_m", 40.0))
		_say(by.body, line("alarm_hill" if hill else "alarm"))
	for g: Dictionary in crew:
		var b := g.brain as OutlawBrain
		if not is_instance_valid(b) or not b.body.physiology.alive:
			continue
		b.senses.note(p, at, 0.5 if b == by else 3.0)
		b.quiet_start = true
		b.relations.provoke(p)
	if fact_unset("nojustice.started"):
		fact("nojustice.started", started if started != "" else "seen")
	if state in [&"approach", &"watch", &"standoff"]:
		_go(&"fight")


## The first shot's whose: yours before any alarm is your opening fire (`started` = opened).
var first_shot := ""


var _their_shot_t := -1.0
## Each of their men's last shot (t, by instance id): a man who fired lately isn't out of it (#1957).
var _shot_at := {}
## Shots fired since it started: yours, Joe's, theirs.
var shots := {"you": 0, "joe": 0, "them": 0}


func _on_shot(_o: Vector3, _d: Vector3, shooter: Node) -> void:
	if shooter == null:
		return
	var who := "you" if shooter is Player else ("joe" if shooter == joe else "them")
	shots[who] += 1
	_choice_gone()
	if who == "them":
		_their_shot_t = t
		_shot_at[shooter.get_instance_id()] = t
	if first_shot != "":
		return
	# A man's ears can have it before this does (the same shot's signal): still yours.
	if alarm_t >= 0.0 and t - alarm_t < 0.1 and started == "heard" and who in ["you", "joe"]:
		started = "opened"
		fact("nojustice.started", started)
	first_shot = who
	if alarm_t < 0.0 and first_shot in ["you", "joe"] and started == "":
		started = "opened"


func fact_unset(k: String) -> bool:
	return not StoryState.has_fact(k)


# --- The tick -----------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	t += delta
	state_t += delta
	card_step(delta)
	if done:
		if state == &"you_down":
			_down_step()
		return
	var p := player()
	if p == null or joe == null or not is_instance_valid(joe):
		return
	match state:
		&"trail":
			_trail_step(p)
		&"ride":
			if not card_up():
				p.input_enabled = true
				_arrive()
		&"approach", &"watch":
			_approach_step(p)
			_kett_step(delta)
		&"standoff":
			_standoff_step(p, delta)
			_kett_step(delta)
		&"fight":
			_kett_step(delta)
			_kett_down_said_step(p, delta)
			_kett_dying_step()
			crew_dying_step()
			_kett_tend_step(p, delta)
			_joe_aid_step(p, delta)
			if done:
				return
			_fight_step(p, delta)
		&"after":
			_kett_step(delta)
			_kett_dying_step()
			crew_dying_step()
			_after_step(p)


# --- Joe down in the fight (#1966) -------------------------------------------------------------

## Down `aid_told_after_s` (not knocked off his feet unhurt and getting up), as NoJusticeCabin's.
func joe_down_for_aid() -> bool:
	if not joe.physiology.alive or not (joe.limp or joe.prone) or joe.rising:
		_joe_down_s = 0.0
		return false
	return _joe_down_s >= float(data.get("aid_told_after_s", 2.5)) and not (joe.limp and joe.rise_ok and joe.physiology.can_stand())


var _joe_down_s := 0.0
var _joe_told_t := -INF
var _joe_aid_e := 0.0
## Seconds of your hands on his wound this time (`aid_s` binds him).
var joe_aid_s := 0.0
## Times you've bound him up in the fight.
var joe_tended := 0


## Bound by you since he went down (his outside bleeds all bound): "Joe's down" isn't said again.
var joe_bound_down := false
## This time down said (`joe_down_far`), wherever you were.
var _joe_down_said := false
var _joe_again_t := -INF
var _joe_down_dir := ""
var _joe_live_t := 0.0


## The "Joe's down" line up: its words as you are now (#2083), each `live_s`.
func _joe_down_live(p: Player, delta: float) -> void:
	_joe_live_t += delta
	if _joe_live_t < float(data.get("live_s", 0.25)) or live_text("joe_down") == "":
		return
	_joe_live_t = 0.0
	var w := joe_down_words(_prompts(), p, joe, _joe_down_dir)
	_joe_down_dir = w[1]
	live_line("joe_down", w[0])


## "Joe's down, 23 m to your left. ..." (`text`'s {m} and {dir}; the plain line within `near_m`).
static func joe_down_far_line(text: String, p: Player, man: HumanBody, near_m := 4.0) -> String:
	return joe_down_words({"joe_down_far": text}, p, man, "", near_m)[0]


## Joe down as the screen says it now (#2083, the #2065 playtest: "Joe's down, 10 m ahead" kept up at 0.6 m; out cold
## and bleeding said only as "down"): [the words, the side said]. Out cold, "out cold", and if he's bleeding, so;
## the way steady (NoJusticeCabin.way_words, `prev_dir`), the plain line within `near_m`.
static func joe_down_words(prompts: Dictionary, p: Player, man: HumanBody, prev_dir := "", near_m := 4.0) -> Array:
	var cold := not man.physiology.is_conscious()
	var bleeding := ", bleeding" if WoundAid.outside_rate(man.physiology) > WoundAid.STOPPED_MLS else ""
	var way := NoJusticeCabin.way_words(p, man.global_position, prev_dir)
	var near := _flat(p.global_position, man.global_position) < near_m
	var key := ("joe_out_cold" if near else "joe_out_cold_far") if cold else ("joe_down_near" if near else "joe_down_far")
	var fallback := {"joe_out_cold": "Joe's out cold{bleeding}. Kneel by his wound and hold E.",
			"joe_out_cold_far": "Joe's out cold, {m} m {dir}{bleeding}. Get to him: kneel by his wound and hold E.",
			"joe_down_near": "Joe's down. Kneel by his wound and hold E.",
			"joe_down_far": "Joe's down, {m} m {dir}. Get to him: kneel by his wound and hold E."}
	var text := String(prompts.get(key, ""))
	if text == "":
		text = String(fallback[key])
	return [text.replace("{m}", str(way.m)).replace("{dir}", String(way.dir)).replace("{bleeding}", bleeding), String(way.dir)]


## The words as you bind Joe up (#2083, the #2065 playtest: "Bound up. He can't stand yet" for a Joe still bleeding
## 23 ml/s, and for one out cold): still bleeding, out cold, up, or can't stand yet, as he is.
static func joe_bound_words(prompts: Dictionary, man: HumanBody, up_key := "joe_bound", down_key := "joe_bound_down") -> String:
	var ph := man.physiology
	if WoundAid.outside_rate(ph) > WoundAid.STOPPED_MLS:
		return String(prompts.get("joe_bound_bleeding", "Bound up, but he's still bleeding."))
	if not ph.is_conscious():
		return String(prompts.get("joe_bound_out", "Bound up. He's out cold: he'll lie there till he comes to."))
	return String(prompts.get(up_key if ph.can_stand() else down_key, ""))


## An outside bleed on him not bound up (a new wound since you bound him).
func joe_wound_open() -> bool:
	for b: Dictionary in joe.physiology.bleeds:
		if b.get("kind", &"ooze") != &"internal" and not b.get(&"bandaged", false):
			return true
	return false


## His worst outside bleed's part, else his head (out cold), else his chest.
func joe_wound() -> StringName:
	var ph := joe.physiology
	var worst: Dictionary = {}
	for b: Dictionary in ph.bleeds:
		if b.get("kind", &"ooze") != &"internal" and not b.get(&"bandaged", false) \
				and (worst.is_empty() or ph.bleed_rate(b) > ph.bleed_rate(worst)):
			worst = b
	if not worst.is_empty():
		return StringName(worst.segment)
	for side: String in ["r", "l"]:
		if not ph.leg_ok(side):
			return StringName("thigh_" + side)
	return &"head" if joe.parts.has(&"head") else &"chest"


func _by_joe_wound(p: Player) -> bool:
	var n := joe.parts.get(joe_wound()) as Node3D
	var at := n.global_position if n != null else joe.global_position
	return _flat(p.global_position, at) <= float(data.get("aid_reach_m", 2.0)) and absf(p.global_position.y - at.y) < 2.0


## Joe down in the fight: within `aid_told_m` the screen says so (only then, every
## `aid_told_every_s`); E held by his wound (past a tap, the carry's) for `aid_s` binds every outside
## bleed and splints a leg (Physiology.bind_up) and brings him round: up if his legs hold him
## (CompanionBrain.tended), else the screen says he can't stand yet.
func _joe_aid_step(p: Player, delta: float) -> void:
	if not (joe.limp or joe.prone) or joe.rising or not joe.physiology.alive:
		_joe_down_s = 0.0
		if _joe_down_said:
			live_line("joe_down", "")  # (up: the line's no longer so)
		_joe_down_said = false
		joe_aid_s = 0.0
		_joe_aid_e = 0.0
		joe_bound_down = false
		return
	_joe_down_s += delta
	if not joe_down_for_aid():
		return
	# Each time he goes down, said wherever you are, with where (#2041, the #2027 playtest: down 36-54 s unsaid
	# till you came within `aid_told_m`, or never).
	if not _joe_down_said:
		_joe_down_said = true
		_joe_told_t = t
		_joe_again_t = t
		var w := joe_down_words(_prompts(), p, joe)
		_joe_down_dir = w[1]
		prompt_live("joe_down", w[0], 5.0)
	else:
		_joe_down_live(p, delta)
	# Bound and still down (#1980, the #1975 playtest: "Bound up ... lie low till it's over" and "Joe's
	# down. Kneel by his wound and hold E." took turns every 12 s for minutes): nothing more for your
	# hands, so not said again, till a new wound bleeds him.
	if joe_bound_down and joe_wound_open():
		joe_bound_down = false
	if not joe_bound_down and _flat(p.global_position, joe.global_position) < float(data.get("aid_told_m", 8.0)) \
			and t - _joe_told_t > float(data.get("aid_told_every_s", 12.0)):
		_joe_told_t = t
		_joe_again_t = t
		var near_w := joe_down_words(_prompts(), p, joe, _joe_down_dir)
		_joe_down_dir = near_w[1]
		prompt_live("joe_down", near_w[0], 4.0)
	# Said again while he lies there, wherever you are (#2083, the #2065 playtest: out cold and bleeding, 290 s of an
	# empty screen once its first 7 s were up): each `joe_down_again_s` (x pace) the screen's been empty of it.
	elif not joe_bound_down and live_text("joe_down") == "" and t - _joe_again_t > float(data.get("joe_down_again_s", 15.0)) * _pace():
		_joe_again_t = t
		var w2 := joe_down_words(_prompts(), p, joe, _joe_down_dir)
		_joe_down_dir = w2[1]
		prompt_live("joe_down", w2[0], 5.0)
	var tap_s := p.tuning.carry_tap_s if p.tuning else 0.35
	var holding := p.input_enabled and Input.is_action_pressed(&"interact") and _by_joe_wound(p) \
			and (p.carry == null or not p.carry.carrying())
	_joe_aid_e = _joe_aid_e + delta if holding else 0.0
	if _joe_aid_e <= tap_s:
		return
	var seg := joe_wound()
	joe.physiology.apply_pressure(seg)
	joe_aid_s += delta
	if joe_aid_s < float(data.get("aid_s", 5.0)):
		return
	joe_aid_s = 0.0
	_joe_aid_e = -INF  # (one bind a hold: let go and hold again for another)
	var ph := joe.physiology
	var segs := {seg: true}
	for b: Dictionary in ph.bleeds:
		if b.get("kind", &"ooze") != &"internal":
			segs[StringName(b.segment)] = true
	for side: String in ["r", "l"]:
		if not ph.leg_ok(side):
			segs[StringName("thigh_" + side)] = true
	for s2: StringName in segs:
		ph.bind_up(s2)
	joe_tended += 1
	if joe_brain:
		joe_brain.tended()
	var up := ph.can_stand()
	joe_bound_down = true  # (bound as well as hands can: not told again till a new wound; its words say if it still runs)
	live_line("joe_down", "")
	prompt(joe_bound_words(_prompts(), joe), 3.5)
	_note("Joe bound up in the fight (%s; can stand %s)" % [", ".join(segs.keys().map(func(k: StringName) -> String: return String(k))), up])


## E is your hands on Joe's wound while he's down in the fight and you're by it (no shove on letting go),
## or on Kett's (#1980).
func claims_use(p: Player) -> bool:
	if not done and state == &"standoff" and hand_reach(p):
		return true  # (#1887: your hand on Joe's arm, not a shove)
	if not done and state == &"fight" and _kett_tendable() and kett_hands.by_him(p, float(data.get("aid_reach_m", 2.0))):
		return true
	return not done and state == &"fight" and joe != null and is_instance_valid(joe) and joe_down_for_aid() and _by_joe_wound(p)


# --- Kett down in the fight (#1980) ------------------------------------------------------------

## Your hands on Kett (WoundAid).
var kett_hands: WoundAid
## Times you've bound him up here.
var kett_tended := 0


## Down, alive and bleeding: E held by his worst wound is your hands on it.
func _kett_tendable() -> bool:
	if kett == null or not is_instance_valid(kett) or not kett.physiology.alive or not (kett.limp or kett.prone) or kett.rising:
		return false
	if kett_hands == null or kett_hands.man != kett:
		kett_hands = WoundAid.new(kett)
	return kett_hands.needs_hands()


## #1980 (the #1975 playtest: 28 s of E at his thigh, nothing on the screen): pressing, bound (or that
## it's not enough), or that it's inside him, said as your hands do it.
func _kett_tend_step(p: Player, delta: float) -> void:
	if not _kett_tendable():
		return
	match kett_hands.step(p, delta, float(data.get("aid_reach_m", 2.0)), float(data.get("aid_s", 5.0))):
		&"pressing":
			prompt(String(_prompts().get("kett_pressing", "Pressing on his wound...")), 2.5)
		&"no_help":
			prompt(String(_prompts().get("kett_no_help", "It's still bleeding: your hands aren't stopping it.")), 3.5)
		&"inside":
			prompt(String(_prompts().get("kett_inside", "")), 4.0)
		&"bound":
			var segs := kett_hands.bind()
			kett_tended += 1
			# (#2083: "The bleeding's stopped" only when it has.)
			prompt(String(_prompts().get(kett_hands.bound_key(), "")), 3.5)
			_note("Kett bound up in the fight (%s; still bleeding %.2f ml/s)" % [", ".join(segs.map(func(k: StringName) -> String: return String(k))), kett.physiology.total_bleed_rate()])


## #2010 (the #2007 playtest, game 1: 35 s from a pelvis ball to dead, nothing on the screen till "the red
## shirt's dead", between two kicks at the door): a Kett who'd bleed out within `kett_dying_s` is said once,
## in time to act (`kett_dying`, `kett_dying_inside` while he's in the shack and you're not). Looked at each
## second (a copy of his body run on); the hideout's fight and the cabin before the walk down share it (his
## meta `dying_told`: said once between them).
var _dying_check_t := -INF


func _kett_dying_step() -> void:
	if t - _dying_check_t < 1.0:
		return
	_dying_check_t = t
	var key := kett_dying_key(self, kett, player(), float(data.get("kett_dying_s", 60.0)))
	if key != "":
		kett.set_meta(&"dying_told", true)
		prompt(String(_prompts().get(key, _prompts().get("kett_dying", ""))), 5.0)
		_note("Kett dying: told (%s)" % key)


## #2011 (the screen-truth playtest: Boyd, Lew and Pete gave up and bled out with their hands up, nothing said till
## they were dead): a man who's given up and would bleed out within `quit_dying_s` is said once, while you're within
## `quit_told_m` of him, as Kett's `kett_dying` is (his meta `dying_told`). One man looked at a second.
var _crew_check_t := -INF
var _crew_check_i := 0


func crew_dying_step() -> void:
	if crew.is_empty() or t - _crew_check_t < 1.0:
		return
	_crew_check_t = t
	_crew_check_i = (_crew_check_i + 1) % crew.size()
	var g: Dictionary = crew[_crew_check_i]
	var man := g.man as HumanBody
	var p := player()
	if not g.get("quit", false) or man == null or not is_instance_valid(man) or not man.physiology.alive \
			or man.has_meta(&"dying_told") or p == null \
			or p.global_position.distance_to(man.global_position) > float(data.get("quit_told_m", 45.0)):
		return
	if man.physiology.total_bleed_rate() <= 0.0 or not dies_within(man, float(data.get("quit_dying_s", 60.0))):
		return
	man.set_meta(&"dying_told", true)
	prompt(String(_prompts().get("quit_dying", "{name}'s bleeding bad. He gave up; he'll not last long.")).replace("{name}", String(g.name)), 5.0)
	_note("%s dying with his hands up: told" % g.name)


## #2083 (the #2065 playtest, L: Kett down in the open from two thigh balls at 71 s, out cold at ~130 s, and the first
## word of him 176 s, as the last man gave up): Kett down outside and not getting up (his legs won't hold him, or he's
## been down `kett_down_said_s`) said as it is, with where; out cold said as he goes under (his meta `out_cold_told`:
## the cabin doesn't say it again). Wherever you are.
func _kett_down_said_step(p: Player, delta: float) -> void:
	if kett == null or not is_instance_valid(kett) or not kett.physiology.alive or in_shack(kett.global_position):
		return
	var down := (kett.limp or kett.prone) and not kett.rising
	_kett_lying_s = _kett_lying_s + delta if down else 0.0
	if not down:
		return
	var key := kett_down_key(kett, _kett_lying_s, float(data.get("kett_down_said_s", 4.0)))
	if key == "" or _kett_down_told == key or _kett_down_told == "kett_out_cold_open":
		return
	_kett_down_told = key
	if key == "kett_out_cold_open":
		kett.set_meta(&"out_cold_told", true)
	var way := NoJusticeCabin.way_words(p, kett.global_position)
	prompt(String(_prompts().get(key, "")).replace("{m}", str(way.m)).replace("{dir}", String(way.dir)), 5.0)
	_note("Kett down in the open: told (%s)" % key)


var _kett_lying_s := 0.0
var _kett_down_told := ""


## What's to be said of Kett lying `lying_s` in the open ("" yet): out cold, or down with his legs gone or down long.
static func kett_down_key(man: HumanBody, lying_s: float, said_s: float) -> String:
	if not man.physiology.is_conscious():
		return "kett_out_cold_open"
	if not man.physiology.can_stand() and lying_s > 0.5 or lying_s > said_s:
		return "kett_down_open"
	return ""


## What to say of a dying Kett ("" for nothing): already said, or he'd last `within_s` as he is.
static func kett_dying_key(h: NoJusticeHideout, man: HumanBody, p: Player, within_s: float) -> String:
	if man == null or not is_instance_valid(man) or not man.physiology.alive or man.has_meta(&"dying_told"):
		return ""
	if man.physiology.total_bleed_rate() <= 0.0 or not dies_within(man, within_s):
		return ""
	var inside := h != null and h.in_shack(man.global_position) and (p == null or not h.in_shack(p.global_position))
	return "kett_dying_inside" if inside else "kett_dying"


## Would `man` be dead within `seconds` as he is (a copy of his body run on; his hands' pressure as it is)?
static func dies_within(man: HumanBody, seconds: float) -> bool:
	var ph := man.physiology
	var copy := Physiology.new(ph.tuning, ph.anatomy)
	copy.from_dict(ph.to_dict())
	copy.roll_rng.seed = 2010
	copy.pass_time(seconds)
	return not copy.alive


## From the camp: on along the trail with Joe, and the card.
func _trail_step(p: Player) -> void:
	var td: Dictionary = data.get("trail", {})
	var to := Vector3(centre.x - _trail_from.x, 0.0, centre.z - _trail_from.z).normalized()
	var gone := p.global_position - _trail_from
	gone.y = 0.0
	var on := gone.dot(to)
	var off := rad_to_deg(gone.angle_to(to)) if gone.length() > 1.0 else 180.0
	var joe_near := _flat(p.global_position, joe.global_position) < float(td.get("joe_m", 14.0))
	# Once on the trail, Joe on the sheriff (no_justice.json ride.carried / ride.left): what he's
	# heard of what you did on the road. The ride waits for him to have said it.
	_say(joe, again("behind", true))  # (#1874: "They won't wait for us.")
	var said := ride_line()
	if said != "" and joe_near and on > 2.0 and not _spoken.has(said):
		_say_once(joe, said)
		_next_said = t + _gap(line_preview(said))
	if said != "" and _spoken.has(said) and t < _next_said:
		return
	# Their way only (the playtest: any walk at all, or standing 90 s, took you there).
	if on > float(td.get("go_m", 22.0)) and off < float(td.get("off_deg", 50.0)) and joe_near:
		_ride()


## Joe's word on the trail by how you cared for the sheriff: you packed his wound, or left him.
func ride_line() -> String:
	var care := String(StoryState.get_fact("sheriff.care", ""))
	if care == "good":
		return "ride_carried"
	if care.begins_with("left"):  # the road's "left him", day 2's "left"
		return "ride_left"
	return ""


## The ride's metres: from where you set off to the mesa's back trail's top, then down it.
func ride_metres() -> float:
	var rd: Dictionary = data.get("ride", {})
	var line_xz := ValleyLayout.main().road_line(String(rd.get("back_trail", "mesa_back_trail")))
	if line_xz.size() < 2:
		return float(rd.get("from_m", 1200.0))
	var m := Vector2(_trail_from.x, _trail_from.z).distance_to(line_xz[0])
	for i in range(1, line_xz.size()):
		m += line_xz[i - 1].distance_to(line_xz[i])
	return m


func _ride() -> void:
	var rd: Dictionary = data.get("ride", {})
	var metres := ride_metres()
	ride_s = metres / float(rd.get("mps", 1.8))
	_note("the ride: %.0f m, %.0f s" % [metres, ride_s])
	card(String((data.get("cards", {}) as Dictionary).get("ride", "You ride on with Joe.")).replace("%d", str(roundi(ride_s / 60.0))), 5.0 * _pace())
	var c := clock()
	if c:
		c.set_time(c.time_of_day + ride_s / 3600.0)
	var p := player()
	if p:
		p.input_enabled = false
	_build_set()
	_keep_for_retry()
	_go(&"ride")


## In on the slope west of the shack, above it, the way off the mesa (`move` false: walked back in, you
## and Joe stay where you are).
func _arrive(move := true) -> void:
	var p := player()
	if move:
		var at := spot(data.get("arrive", [-96.0, -34.0]), 0.1)
		p.global_position = at
		p.velocity = Vector3.ZERO
		var w := spot(data.get("watch", [-58.0, -14.0]))
		p.rotation.y = atan2(-(w.x - at.x), -(w.z - at.z))
		var jat := spot(data.get("joe_arrive", [-97.5, -36.0]), 0.05)
		joe.global_position = jat
		joe.rotation.y = HumanBody.yaw_toward(jat, w)
	joe_brain.held = false
	fact("nojustice.hideout", "came")
	_go(&"approach")


## Joe's closeness and warning on the way up; the count and the ask on the slope.
func _approach_step(p: Player) -> void:
	if state == &"approach":
		if not _spoken.has("close") and state_t > float(data.get("close_s", 2.0)):
			_say_once(joe, "close")
			_next_said = t + _gap(line_preview("close"))
			prompt(String(_prompts().get("up", "")), 5.0)
		elif _spoken.has("close") and not _spoken.has("warn") and t > _next_said:
			# (#1874, 6.6) His fury on the way up, a line at a time, then the warning.
			for beat: String in ["fury_1", "fury_2", "fury_3", "warn"]:
				if not _spoken.has(beat):
					_say_once(joe, beat)
					_next_said = t + _gap(line_preview(beat))
					break
		if at_watch(p.global_position):
			_go(&"watch")
	elif state == &"watch":
		if not _spoken.has("count") and state_t > 0.6:
			joe.face(kett.global_position + Vector3.UP * 1.4 if kett else centre)
			_say_once(joe, "count")
			_next_said = t + _gap(line_preview("count"))
		elif _spoken.has("count") and has_badge() and t > _next_said:
			_standoff_begin(p)  # (#1887: talk first, the badge in front)
		elif _spoken.has("count") and not _spoken.has("how") and t > _next_said:
			joe.face(p.global_position + Vector3.UP * 1.5)
			_say_once(joe, "how")
			_how_from = _flat(p.global_position, centre)
			if alarm_t < 0.0 and first_shot == "":
				prompt(choose_line(p), 8.0)
		elif _spoken.has("how") and not _spoken.has("creep") and _flat(p.global_position, centre) < _how_from - float(data.get("creep_m", 6.0)):
			_say_once(joe, "creep")  # (#1874, 6.7 B: creeping in, no shot yet)


## The choice (#2057, the #2051 playtest: "C to crouch" said to a man crouched since the slope's top): `choose`, or
## `choose_low` when you're low already. Both say what the gang's eyes do: a still man low in the open is seen by
## day within a few seconds of their looking his way (Senses: crouched and still is a third as plain, no more, and
## nothing on the slope hides you), so creeping is keeping out of their eyeline, not only low.
func choose_line(p: Player) -> String:
	var key := "choose_low" if p != null and p.is_crouching else "choose"
	return String(_prompts().get(key, _prompts().get("choose", "")))


## The choice's line taken down once it's started (#2057: up 5 s after "There! On the hill!" and two of your shots).
func _choice_gone() -> void:
	var p := player()
	if p != null and p.wounds != null:
		p.wounds.unsay("Creep in")
		p.wounds.unsay("Walk in beside Joe")  # (#1887: the stand-off's, and its hold, down as it breaks)
		p.wounds.unsay("Joe's set to shoot")


## On the slope at the watch (#2041, the #2027 playtest: "Creep in, or open fire" never came in four approaches: you
## stopped 40-50 m out, the watch spot was a point 41 m out and `watch_m` round it, off to one side of where you
## came down): his warning said and within `watch_m` of the watch's ring round the camp, from any side; or
## nearer the camp than the watch, said or not.
func at_watch(at: Vector3) -> bool:
	var ring := _flat(spot(data.get("watch", [-58.0, -14.0])), centre)
	var d := _flat(at, centre)
	return _spoken.has("warn") and d < ring + float(data.get("watch_m", 7.0)) or d < ring - 2.0


# --- The stand-off (#1887; direction.md 6.7 A, Sean's pick on #1915) --------------------------------

## Talk first: with the badge on you (`nolaw.deputy`), at the watch Joe has you walk in with him in place of
## "Creep in, or shoot from here?" (that's left for a Harlan with no badge to show). He walks in slow; a
## crewman stops him at `far_m` of the red shirt; he calls Kett out and Kett, seeing the badge, tells his
## men easy. Then it holds till it breaks: Joe's fuse burns while you don't hold him (a word, T: "Easy.";
## your hand on his arm, E held by him; you between him and Kett), and at `fuse_s` of it he draws on Kett
## (CompanionBrain.fury: one shot, for Kett only); held, at `break_s` one of the crew goes for his gun.
## Your own shot, or anything that raises the alarm, ends it as it always has. Hanging back off him
## `again_s.badge`, he says "Beside me. Now." once.
func has_badge() -> bool:
	return StoryState.has_fact("nolaw.deputy")


## The talk's on, or coming (the badge on you, on the way up and at the watch): their eyes on you or Joe
## raise no alarm (two men coming in the open, a badge on one: they wait to see). A shot, a hit or a noise
## still does.
func talks_first() -> bool:
	return state == &"standoff" or state in [&"approach", &"watch"] and has_badge()


func _sd() -> Dictionary:
	return data.get("standoff", {})


## "walk" (Joe walking in), "called" (told far enough: his call and Kett's answer), "hold" (it holds), "broke".
var sd_phase := ""
## How it broke: "joe" (his fuse burnt: he drew on Kett), "crew" (one of them went for his gun), else "".
var sd_broke := ""
## Joe's fuse burnt so far (s, unpaced) and the hold's time since Kett's answer.
var sd_fuse := 0.0
var sd_hold_t := 0.0
## Seconds you held him, all told, and how (word, hand, between) for the tests and the notes.
var sd_held_s := 0.0
var sd_held_by := {}
var _sd_stop := Vector3.INF
var _sd_from := Vector3.ZERO
var _sd_word_n := -1
var _sd_word_t := -INF
var _sd_gone_t := -1.0


func _standoff_begin(p: Player) -> void:
	joe.face(p.global_position + Vector3.UP * 1.5)
	_say_once(joe, "badge", p)
	_next_said = t + _gap(line_preview("badge"))
	prompt(String(_prompts().get("standoff", "")), 8.0)
	joe_brain.held = true  # (the scene walks him in; in a fight he's his own man)
	claim_cast([joe, kett])
	sd_phase = "walk"
	var from := kett.global_position if kett else centre
	var dir := Vector3(joe.global_position.x - from.x, 0.0, joe.global_position.z - from.z).normalized()
	_sd_from = joe.global_position
	_sd_stop = from + dir * float(_sd().get("stand_m", 12.0))
	_sd_stop.y = _ground(_sd_stop.x, _sd_stop.z)
	_sd_word_n = _word_n(p)
	_note("the stand-off: Joe walks in")
	_go(&"standoff")


func _standoff_step(p: Player, delta: float) -> void:
	var sd := _sd()
	# "Beside me. Now." once, if you've hung back off him the stall (never once you've been by him). Its wait
	# starts once he's `start_m` on from where he set off (he starts behind you and walks by you: not "beside").
	if sd_phase in ["walk", "called", "hold"] and _flat(joe.global_position, _sd_from) > float(sd.get("start_m", 6.0)):
		_say(joe, again("badge", _flat(p.global_position, joe.global_position) > float(sd.get("beside_m", 4.0))), p)
	match sd_phase:
		"walk":
			var speed := minf(float(sd.get("walk_mps", 1.1)) / _pace(), 4.0)
			if t > _next_said:
				joe.walk_to(_sd_stop, speed, delta)
			var near_kett := _flat(joe.global_position, kett.global_position) if kett else 0.0
			if near_kett < float(sd.get("far_m", 15.0)) or _flat(joe.global_position, _sd_stop) < 0.6:
				var who := _nearest_crew(joe.global_position)
				if who != null:
					who.body.face(joe.global_position + Vector3.UP * 1.5)
					_say_once(who.body, "far", joe)
					_next_said = t + _gap(line_preview("far"))
				sd_phase = "called"
				state_t = 0.0
		"called":
			joe.face(kett.global_position + Vector3.UP * 1.4)
			if not _spoken.has("callout") and t > _next_said:
				_say_once(joe, "callout", kett)
				_next_said = t + _gap(line_preview("callout"))
			elif _spoken.has("callout") and not _spoken.has("kett_easy") and t > _next_said:
				kett.face(joe.global_position + Vector3.UP * 1.5)
				_say_once(kett, "kett_easy", joe)
				_next_said = t + _gap(line_preview("kett_easy"))
				prompt(String(_prompts().get("hold", "")), 8.0)
				sd_phase = "hold"
				sd_hold_t = 0.0
		"hold":
			joe.face(kett.global_position + Vector3.UP * 1.4)
			kett.face(joe.global_position + Vector3.UP * 1.5)
			sd_hold_t += delta
			var how := holding_joe(p)
			if how != "":
				sd_held_s += delta
				sd_held_by[how] = true
			else:
				sd_fuse += delta / _pace()
			if sd_fuse >= float(sd.get("fuse_s", 7.0)):
				_joe_lets_go()
			elif sd_hold_t >= float(sd.get("break_s", 12.0)) * _pace():
				_crew_breaks()
		"broke":
			# Let go and no shot of his in `let_go_s` (no clear line on Kett): it breaks all the same.
			if sd_broke == "joe" and _sd_gone_t >= 0.0 and t - _sd_gone_t > float(sd.get("let_go_s", 4.0)) * _pace():
				_crew_breaks()


## How you're holding Joe now: "word" (your word in the last `word_s`), "hand" (E held by him), "between"
## (stood between him and Kett), else "".
func holding_joe(p: Player) -> String:
	var n := _word_n(p)
	if n != _sd_word_n:
		_sd_word_n = n
		_sd_word_t = t
	if t - _sd_word_t < float(_sd().get("word_s", 5.0)) * _pace():
		return "word"
	if hand_reach(p) and p.input_enabled and Input.is_action_pressed(&"interact"):
		return "hand"
	if between_them(p.global_position):
		return "between"
	return ""


func _word_n(p: Player) -> int:
	return p.wounds.word.said_n if p != null and p.wounds != null and p.wounds.word != null else 0


## Your hand reaches his arm: he's up and within `hand_m`.
func hand_reach(p: Player) -> bool:
	return joe != null and is_instance_valid(joe) and not joe.limp and not joe.prone \
			and _flat(p.global_position, joe.global_position) < float(_sd().get("hand_m", 1.4))


## `at` on the line from Joe to Kett, not off its ends, within `between_m` of it.
func between_them(at: Vector3) -> bool:
	if kett == null or joe == null:
		return false
	var a := Vector2(joe.global_position.x, joe.global_position.z)
	var b := Vector2(kett.global_position.x, kett.global_position.z)
	var q := Vector2(at.x, at.z)
	var ab := b - a
	var k := (q - a).dot(ab) / maxf(ab.length_squared(), 0.01)
	return k > 0.05 and k < 0.9 and (a + ab * clampf(k, 0.0, 1.0)).distance_to(q) < float(_sd().get("between_m", 1.2))


## The stand-off's word (QuickWord.scene_lines): "Easy." first.
func word_lines(_p: Player) -> Array:
	return ["easy", "enough"] if state == &"standoff" and not done else []


## Not held long enough: Joe draws on the red shirt (his fury, one shot; the crew are nothing to him yet).
func _joe_lets_go() -> void:
	sd_phase = "broke"
	sd_broke = "joe"
	started = "joe"
	_sd_gone_t = t
	_note("the stand-off: Joe can't hold it, he draws on Kett")
	joe_brain.held = false
	joe_brain.fury = kett
	joe_brain.relations.side_with(kett)
	joe_brain._start_fight(kett)


## Held: one of them goes for his gun (the leader, else the nearest Joe), and it's a fight.
func _crew_breaks() -> void:
	if alarm_t >= 0.0:
		return
	var who: OutlawBrain = null
	for g: Dictionary in crew:
		var b := g.brain as OutlawBrain
		if is_instance_valid(b) and b.leads and b.body.physiology.is_conscious():
			who = b
	if who == null:
		who = _nearest_crew(joe.global_position)
	if sd_broke == "":
		sd_broke = "crew"
		started = "broke"
	sd_phase = "broke"
	_alarm(who, joe.global_position, "%s goes for his gun" % (who.body.name if who else "one of them"), false)
	if who != null:
		who.relations.side_with(joe)
		who._start_fight(joe, true)


## It's over (the alarm): Joe's his own man in the fight, the again-line closed.
func _standoff_over() -> void:
	if sd_phase == "":
		return
	if sd_phase != "broke":
		sd_phase = "broke"
	again_done("badge")
	if joe_brain != null and is_instance_valid(joe_brain):
		joe_brain.held = false


func _nearest_crew(at: Vector3) -> OutlawBrain:
	var best: OutlawBrain = null
	var best_d := INF
	for g: Dictionary in crew:
		var b := g.brain as OutlawBrain
		if not is_instance_valid(b) or not b.body.physiology.is_conscious() or b.mood == OutlawBrain.Mood.SURRENDERED:
			continue
		var d := _flat(b.body.global_position, at)
		if d < best_d:
			best_d = d
			best = b
	return best


var _next_said := 0.0
var _how_from := INF  # (#1874) how far from the camp you were when he asked how


func line_preview(beat: String) -> String:
	var by: Variant = (data.get("lines", {}) as Dictionary).get(beat, {})
	var l: Variant = (by as Dictionary).get("any", "") if by is Dictionary else by
	return String(l[0]) if l is Array and not (l as Array).is_empty() else String(l)


## Kett: by the fire till the alarm, then for the shack, in, the door shut and barred.
func _kett_step(delta: float) -> void:
	if kett == null or not is_instance_valid(kett):
		return
	if kett_state in [DEAD_OUTSIDE, DEAD_INSIDE]:
		return
	if not kett.physiology.alive:
		kett_state = DEAD_INSIDE if in_shack(kett.global_position) else DEAD_OUTSIDE
		_kett_dead()
		return
	if kett_state == HOLED_UP:
		return
	if alarm_t < 0.0:
		if not kett.limp:
			kett.set_pose(&"stand")
		return
	if t - alarm_t < float(data.get("kett_after_s", 0.8)):
		return
	if kett_state == "":
		kett_state = "running"
		var sd: Dictionary = data.get("shack", {})
		var inn: Array = sd.get("in", [0.0, 1.6])
		_kett_way = [_shack_door(1.4), _shack_door(-0.3), shack.global_transform * Vector3(shack.width * 0.5 + float(inn[0]), shack.floor_top, float(inn[1]) + 0.6)]
		if not kett_corner().is_empty():
			# Down the lane, through the storeroom's door, to his place behind its leaf (#1250).
			_kett_way = [_shack_door(1.4), _shack_door(-0.3)]
			for p: Array in shack_lane():
				_kett_way.append(shack_point(p))
			_kett_way.append(shack_point(kett_corner()))
		_note("Kett breaks for the shack")
	if kett.limp:
		if kett_state != DOWN_OUTSIDE and not in_shack(kett.global_position):
			_note("Kett down outside")
		kett_state = DOWN_OUTSIDE if not in_shack(kett.global_position) else kett_state
		_kett_down_t += delta
		if _kett_down_t > float(data.get("kett_up_s", 3.0)) and kett.physiology.is_conscious() and kett.physiology.can_stand():
			_kett_down_t = 0.0
			kett.get_up()
		return
	if kett.rising:
		return
	if kett_state == DOWN_OUTSIDE:
		kett_state = "running"
		_note("Kett up and running again")
	while not _kett_way.is_empty() and _flat(kett.global_position, _kett_way[0]) < 0.4:
		_kett_way.pop_front()
		_kett_best = INF
	# Stuck on something (a man in the way, a prop): past it to the next point, or nudged round it.
	if not _kett_way.is_empty():
		var d := _flat(kett.global_position, _kett_way[0])
		if d < _kett_best - 0.1:
			_kett_best = d
			_kett_stuck = 0.0
		else:
			_kett_stuck += delta
		if _kett_stuck > 1.5:
			_kett_stuck = 0.0
			_kett_best = INF
			if _kett_way.size() > 2 and d < 2.5:
				_kett_way.pop_front()
			else:
				var side := Vector3.UP.cross(_kett_way[0] - kett.global_position).normalized()
				_kett_way.push_front(kett.global_position + side * 1.2 * (1.0 if _rng.randf() < 0.5 else -1.0))
			_note("Kett stuck: round it")
	if _kett_way.is_empty():
		_holed_up()
		return
	# His run said as he runs (#2041, the #2027 playtest: "Red shirt's running! The shack!" with him down in the open,
	# a ball in his thigh and pelvis): on his feet and going, not at the alarm.
	if not _run_told and kett.physiology.can_stand():
		_run_told = true
		_yell_after()
		if joe_brain and joe.physiology.is_conscious() and not joe.limp:
			_say_once(joe, "joe_runs")
	kett.set_pose(&"stand")
	var speed := float(data.get("kett_run", 4.2)) if _kett_way.size() > 1 else 1.4
	kett.walk_to(_kett_way[0], speed if kett.physiology.can_stand() else 1.0, delta)


## His run said (the gang's yell and Joe's), once.
var _run_told := false


func _holed_up() -> void:
	kett_state = HOLED_UP
	shack.shut_door(true)
	if shack is SpecBuilding and in_storeroom(kett.global_position):
		shack.call(&"shut_leaf", "back")  # (he pulls the storeroom's door to behind him, #1250)
	kett.face(_shack_door(0.0) + Vector3.UP * 1.0)
	kett.set_pose(&"crouch")
	fact("nojustice.kett", HOLED_UP)
	prompt(String(_prompts().get("barred", "")), 4.0)


func _kett_hit(_info: Dictionary) -> void:
	if alarm_t < 0.0:
		if started == "":
			started = "opened" if first_shot in ["you", "joe"] else "heard"
		_alarm(null, kett.global_position, "Kett hit")


func _kett_dead() -> void:
	# Who wounded him last (the ball marks its man: Ballistics' `wounded_by`; #2011: not who last touched him).
	if kett_killer == null:
		kett_killer = wounded_by(kett)
	fact("nojustice.kett", kett_state)
	if kett_state == DEAD_OUTSIDE and kett_killer == player() and joe.physiology.is_conscious():
		_say_once(joe, "mine")
	# Said (#1980, the #1975 playtest: he died three times, bled out in the open and smothered in the
	# shack, and the screen said nothing): his death and how, on the screen when it comes.
	_note("Kett dead (%s, %s)" % [kett_state, kett.physiology.cause_of_death])
	prompt(kett_dead_line(), 6.0)


## Who put the last wound in `man` (#2011, the screen-truth playtest: Kett bled out of your two thigh balls and Joe
## said "Her mother'll ask who killed him. I'll tell her I did.": `last_hit_by` is also whoever last pushed him):
## Ballistics' and the knife's `wounded_by`, else `last_hit_by`; null if neither's still about.
static func wounded_by(man: Node) -> Node:
	if man == null or not is_instance_valid(man):
		return null
	for k: StringName in [&"wounded_by", &"last_hit_by"]:
		if man.has_meta(k):
			var v: Variant = man.get_meta(k)
			if v is Node and is_instance_valid(v):
				return v as Node
	return null


## Kett's death as the screen says it: the red shirt's dead, and how ("" for a cause it doesn't name).
func kett_dead_line() -> String:
	var how: Dictionary = (_prompts().get("kett_dead_how", {}) as Dictionary) if _prompts().get("kett_dead_how") is Dictionary else {}
	var text := String(_prompts().get("kett_dead", "The red shirt's dead."))
	var why := String(how.get(String(kett.physiology.cause_of_death), ""))
	return (text + " " + why) if why != "" else text


## Kett dead: only a man still fighting you holds the end (#1980: with nothing left to guard, game 1 of
## the #1975 playtest waited four minutes on Dutch standing calm with his gun 96 m off, who'd lost you).
func kett_gone() -> bool:
	return kett_state in [DEAD_OUTSIDE, DEAD_INSIDE]


func _holds_the_end(g: Dictionary) -> bool:
	return armed_near(g, player()) or _holds_the_end_but_armed(g)


func _holds_the_end_but_armed(g: Dictionary) -> bool:
	if not still_up_in_it(g):
		return false
	if not kett_gone():
		return true
	var b := g.brain as OutlawBrain
	return b.mood in [OutlawBrain.Mood.FIGHTING, OutlawBrain.Mood.RELOADING]


## Awake, not given up, a gun in his hand and within `armed_near_m` of you (#2041, the #2027 playtest: "It's quiet.
## The red shirt's dead." with all five up and armed, Lew 6 m behind you; Dutch lying armed and awake; Boyd armed
## and running): whatever his mood or legs, it isn't quiet while he's there.
func armed_near(g: Dictionary, p: Player) -> bool:
	var man := g.man as HumanBody
	if p == null or not is_instance_valid(man) or not man.physiology.is_conscious() or man.held_gun == null:
		return false
	var b := g.brain as OutlawBrain
	if b != null and is_instance_valid(b) and b.mood == OutlawBrain.Mood.SURRENDERED:
		return false
	return _flat(man.global_position, p.global_position) < float(data.get("armed_near_m", 40.0))


## The nearest such man, {} with none.
func nearest_armed(p: Player) -> Dictionary:
	var best: Dictionary = {}
	for g: Dictionary in crew:
		if armed_near(g, p) and (best.is_empty() or _flat((g.man as HumanBody).global_position, p.global_position) \
				< _flat((best.man as HumanBody).global_position, p.global_position)):
			best = g
	return best


## Quiet but for armed men near you (they've lost you, or won't shoot you): who, and where, said every `armed_told_s`.
func _tell_armed(p: Player) -> void:
	if t - _armed_told_t < float(data.get("armed_told_s", 15.0)) * _pace():
		return
	var g := nearest_armed(p)
	if g.is_empty():
		return
	_armed_told_t = t
	var man := g.man as HumanBody
	var text := String(_prompts().get("armed_near", "{name}'s still armed, {m} m {dir}."))
	prompt(text.replace("{name}", String(g.name)).replace("{m}", str(roundi(_flat(man.global_position, p.global_position)))) \
			.replace("{dir}", NoJusticeCabin.dir_words(p, man.global_position)), 4.0)


var _armed_told_t := -INF


## A man of the crew yells after him (fight.runs): the nearest still in it.
func _yell_after() -> void:
	var best: HumanBody = null
	var best_d := INF
	for g: Dictionary in crew:
		var m := g.man as HumanBody
		if not is_instance_valid(m) or not m.physiology.is_conscious() or m.limp:
			continue
		var d := m.global_position.distance_to(kett.global_position)
		if d < best_d:
			best = m
			best_d = d
	if best:
		_say(best, line("runs"))


## Joe went down in it (out, or off his feet) at any time.
var joe_went_down := false
## You went down: where you were hit and by what (PlayerWounds.down_line), on the retry card.
var down_line := ""


func _fight_step(p: Player, _delta: float) -> void:
	if not joe.physiology.is_conscious() or joe.limp:
		joe_went_down = true
	_call_t -= _delta
	if _call_t <= 0.0:
		_call_t = 1.0
		_crew_calls(p)
	if p.wounds and not p.wounds.physiology.is_conscious():
		fact("nojustice.hideout", "you_down")
		_down_t = t
		down_line = p.wounds.down_line()  # what hit you, from the wound record (#1095)
		_finish(&"you_down")
		return
	if _flat(p.global_position, centre) > float(data.get("left_m", 260.0)):
		fact("nojustice.hideout", "left")
		_finish(&"left")
		return
	var kett_settled := kett_state in [HOLED_UP, DEAD_OUTSIDE, DEAD_INSIDE] or kett_state == DOWN_OUTSIDE \
			and (not kett.physiology.can_stand() or not kett.physiology.is_conscious())
	# Over: every man out of it, or none of them has fired in `quiet_s` and none is still up in it.
	var quiet_long := t - maxf(_their_shot_t, alarm_t) > float(data.get("quiet_s", 20.0)) * _pace()
	var quiet := quiet_long and not crew.any(_holds_the_end)
	var armed := crew.any(func(g: Dictionary) -> bool: return armed_near(g, p))
	if quiet_long and armed and kett_settled and not crew.any(_holds_the_end_but_armed):
		_tell_armed(p)
	if (crew_out() >= crew.size() and not armed or quiet) and kett_settled:
		if _over_t < 0.0:
			_over_t = t
		elif t - _over_t > float(data.get("end_after_s", 4.0)):
			_go(&"after")
	else:
		_over_t = -1.0


## Each second: the crew's spotted call by where you are (the script's, by the wagon, or there
## being two of you while Joe's up beside you).
func _crew_calls(p: Player) -> void:
	var where := ""
	for kp: Node3D in props:
		if is_instance_valid(kp) and kp.has_meta(&"call") and _flat(kp.global_position, p.global_position) < 4.0:
			where = String(kp.get_meta(&"call"))
	var two := joe.physiology.is_conscious() and not joe.limp and _flat(joe.global_position, p.global_position) < 20.0
	for g: Dictionary in crew:
		var b := g.brain as OutlawBrain
		if not is_instance_valid(b):
			continue
		if where != "":
			b.own_lines[&"call_spotted"] = [where]
		elif two:
			b.own_lines[&"call_spotted"] = [line_preview("call_two")]
		else:
			b.own_lines.erase(&"call_spotted")


## Out of it: dead, out cold, given up, run off far, down off his feet with no gun in his hand or
## not shooting (the playtest: a man down who could still stand held the end off for good).
func is_out(g: Dictionary) -> bool:
	var man := g.man as HumanBody
	if not is_instance_valid(man) or not man.physiology.alive or not man.physiology.is_conscious():
		return true
	var b := g.brain as OutlawBrain
	if b == null or not is_instance_valid(b):
		return true
	if b.mood == OutlawBrain.Mood.SURRENDERED:
		return true
	if b.mood == OutlawBrain.Mood.FLEEING:
		return _flat(man.global_position, centre) > float(data.get("fled_m", 90.0)) or man.held_gun == null
	# Still in it (#1957's playtest: "It's quiet out here" with Boyd armed and shooting): getting back up
	# (knocked down, not beat), or a gun in his hand he's fired in the last `fought_s`.
	if man.rising or man.held_gun != null and t - float(_shot_at.get(man.get_instance_id(), -INF)) < float(data.get("fought_s", 12.0)):
		return false
	if (man.limp or man.prone) and (man.held_gun == null or not b.mood in [OutlawBrain.Mood.FIGHTING, OutlawBrain.Mood.RELOADING]):
		return true
	return man.held_gun == null and b.mood != OutlawBrain.Mood.FIGHTING


## Up on his feet and not out of it: whatever his mood. #1975 (game A of the #1966 playtest): three
## men who'd lost you for good stood down (`OutlawBrain`: "lost you for good", CALM, back to their
## posts) with their guns on them, 63-72 m off, and the old rule (only a FIGHTING man held it) said
## "It's quiet out here". A man who's lost you hasn't given up: he's still in it till he's down, has
## given up or run, or has no gun. Down off his feet and not shooting (limp) lets it go quiet, and so
## does a man gone past `left_m` of the hideout (#1975's playtest: Pete "fighting" 545 m off held it for
## good), as you'd have left it there.
func still_up_in_it(g: Dictionary) -> bool:
	if is_out(g) or (g.man as HumanBody).limp:
		return false
	return _flat((g.man as HumanBody).global_position, centre) <= float(data.get("left_m", 260.0))


func crew_out() -> int:
	return crew.filter(func(g: Dictionary) -> bool: return is_out(g)).size()


## The fight's over: the facts, and the act ends (step 4, the cabin, starts from it).
func _after_step(_p: Player) -> void:
	if done:
		return
	var tally := {"dead": 0, "down": 0, "quit": 0, "fled": 0}
	for g: Dictionary in crew:
		var man := g.man as HumanBody
		var b := g.brain as OutlawBrain
		if not is_instance_valid(man) or not man.physiology.alive:
			tally.dead += 1
		elif b and is_instance_valid(b) and b.mood == OutlawBrain.Mood.FLEEING:
			tally.fled += 1
		elif b and is_instance_valid(b) and b.mood == OutlawBrain.Mood.SURRENDERED:
			tally.quit += 1
		else:
			tally.down += 1
	fact("nojustice.crew", tally)
	fact("nojustice.seen", int(tally.fled) > 0)
	fact("nojustice.joe", "down" if joe_went_down or not joe.physiology.is_conscious() or joe.limp else "up")
	if not StoryState.has_fact("nojustice.kett") or StoryState.get_fact("nojustice.kett") == "running":
		fact("nojustice.kett", kett_state if kett_state != "running" else DOWN_OUTSIDE)
	fact("nojustice.hideout", "fought")
	var how := {HOLED_UP: "over_holed_up", DEAD_OUTSIDE: "over_dead", DEAD_INSIDE: "over_dead", DOWN_OUTSIDE: "over_down"}
	prompt(String(_prompts().get(how.get(kett_state, "over_holed_up"), "")), 8.0)
	_finish(StringName(kett_state if kett_state != "" else "over"))
	_next_act()


## Down in the fight: once you've come round (wherever they carried you), the way to try it again.
func _down_step() -> void:
	var p := player()
	if p == null or p.wounds == null or not p.wounds.physiology.is_conscious():
		return
	# Joe turned on you (#1524's playtest: "Joe shot you down, and he's long gone." over "ride back out
	# with Joe"): one card, JoeLost's, and its Enter.
	var lost := get_node_or_null(^"JoeLost") as JoeLost
	if lost != null and lost.over:
		return
	if lost != null and (lost.turned or (joe_brain != null and is_instance_valid(joe_brain) and joe_brain.turned)):
		lost._end(joe != null and is_instance_valid(joe) and not joe.physiology.alive)
		return
	if not _spoken.has("retry") and t - _down_t > float(data.get("retry_after_s", 16.0)):
		_spoken["retry"] = t
		var text := retry_text()
		# (Told as what put you down, past: the doctor's had it since, #1957.)
		prompt(("What put you down: %s\n%s" % [down_line, text]) if down_line != "" else text, 12.0, true)
	if _spoken.has("retry") and Input.is_action_just_pressed(&"mission_retry"):
		retry()


## "Ride back out with Joe" only with a Joe who's up (#2113, the #2094 playtest: said with Joe out cold).
func retry_text() -> String:
	var joe_up := joe != null and is_instance_valid(joe) and joe.physiology.alive and joe.physiology.is_conscious() \
			and not joe.limp
	return String(_prompts().get("retry" if joe_up else "retry_alone", ""))


func retry() -> void:
	# Enter after you went down here: the valley starts this act again on its next load (Missions.again,
	# #1329), on the slope above the hideout, the story as it was when the act began (#979's playtest:
	# going down was a dead end, you came round at the doctor's and nothing went on).
	Missions.again(&"no_justice_hideout")
	GameReset.retry(street.get_tree() if street else Engine.get_main_loop() as SceneTree, "No Justice's hideout, again")


## Step 4 from here (#966, NoJusticeCabin): the shack, Kett, Joe and the bodies stay this act's (the
## cabin's `hideout`). Not with `no_next` (the tests of this step alone, the cabin's own set-up).
var next_act: Moment


func _next_act() -> void:
	if opts.get("no_next", false):
		return
	next_act = Moment.start_named(&"no_justice_cabin", street, null, {"hideout": self, "pace": _pace()})


func _say_once(man: HumanBody, beat: String, to: Node = null) -> void:
	if _spoken.has(beat):
		return
	_spoken[beat] = t
	_say(man, line(beat), to)


func _say(man: HumanBody, text: String, to: Node = null) -> void:
	if text == "" or man == null or not is_instance_valid(man) or not man.physiology.is_conscious():
		return
	speak(man, text, to)
	_note("%s: %s" % [man.person_id, text])


func _gap(text: String) -> float:
	return maxf(2.4, float(text.length()) / 13.0 + 0.8) * _pace()


func _pace() -> float:
	return clampf(float(opts.get("pace", 1.0)), 0.05, 4.0)


func result() -> Dictionary:
	var r := {"moment": String(moment_name), "state": String(state), "t": snappedf(t, 0.01), "done": done,
			"alarm_t": snappedf(alarm_t, 0.01), "alarm_by": alarm_by, "started": started, "kett": kett_state,
			"crew_out": crew_out() if not crew.is_empty() else 0, "crew": crew.size(), "ride_s": snappedf(ride_s, 1.0),
			"props": props.size(), "horses": horses.size(), "shots": shots, "down_line": down_line}
	var men := {}
	for g: Dictionary in crew:
		var man := g.man as HumanBody
		var b := g.brain as OutlawBrain
		if is_instance_valid(man) and is_instance_valid(b):
			men[g.name] = "%s%s%s" % [OutlawBrain.Mood.keys()[b.mood], " limp" if man.limp else "", "" if man.physiology.alive else " dead"]
	r["men"] = men
	if kett and is_instance_valid(kett):
		var kp := kett.global_position
		r["kett_at"] = [snappedf(kp.x, 0.1), snappedf(kp.y, 0.1), snappedf(kp.z, 0.1)]
		r["kett_way"] = _kett_way.size()
		if not _kett_way.is_empty():
			r["kett_to_m"] = snappedf(_flat(kp, _kett_way[0]), 0.1)
	var p := player()
	if p and joe and is_instance_valid(joe):
		r["you_to_shack_m"] = snappedf(_flat(p.global_position, centre), 0.1)
		r["joe"] = {"held": joe_brain.held, "limp": joe.limp, "alive": joe.physiology.alive, "conscious": joe.physiology.is_conscious()}
	r["story"] = StoryState.to_dict().facts
	r["timeline"] = timeline.slice(-16)
	return r


## Left, then come back near (#1621, the Missions table's `near`): Joe goes on into the act started
## again if he's with you (up, on his feet, within `joe_with_m`, not turned); else he's taken back with
## the set and that act makes him beside you, as a load does (never two Joes).
func hand_on() -> Dictionary:
	var p := player()
	if joe == null or not is_instance_valid(joe):
		return {}
	var with_you := p != null and joe.physiology.is_conscious() and not joe.limp \
			and joe_brain != null and is_instance_valid(joe_brain) and not joe_brain.turned \
			and _flat(joe.global_position, p.global_position) < float(data.get("joe_with_m", 30.0))
	if not with_you:
		if not _made.has(joe):
			_made.append(joe)
		return {}
	_made.erase(joe)
	return {"joe": joe}


## Take back its men and props (the bridge, the tests).
func reset() -> void:
	for n: Node in _made:
		if is_instance_valid(n):
			n.queue_free()
	var p := player()
	if p:
		p.input_enabled = true
	queue_free()
