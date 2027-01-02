class_name ValleyWorld
extends Node3D
## The new valley's scene (scenes/valley.tscn; docs/briefs/valley-plan.md §12, G1), loaded instead
## of the old town's street when `Settings.world` is `valley` (main.gd makes the swap). For now it's
## empty: the sky, the sun and moon on the town's day (config/day_cycle.tres: the sun sets due west,
## straight down Main Street, heading 270), the valley's ground (G2: a Ground over the bake of
## config/valley.json, ValleyTerrain, drawn and collided by ValleyGround), the shot's systems
## (ballistics, impacts, traces), the main line with its bridges and the daily train (G3:
## ValleyRailway), the greybox markers (G4: every place's pad, road, ford and bed drawn on the ground,
## ValleyMarks; blocks, posts, Bridge A and the town bridge, the places by name, ValleyMarkers), the
## town's greybox (G5: boardwalks, the lanes and alleys open to the back, the town's ways, ValleyTown),
## the farmhouse on the widow's pad and its hostage rescue (G6: Farmhouse, FarmhouseMission; its places
## joined to the valley's by the East Road and the widow's lane), the sheriff on the road (the first
## story mission, #746: SheriffOnRoad, `-- --mission=sheriff` or the bridge's `moment the_sheriff`)
## the valley town's people (#756: ValleyFolk from config/valley_folk.json, the saloon yard's bar and
## card table at night) and the player at the crossroads looking down Main Street. No TownLife, gang
## or labs: they need the old town.

## The ground's colour where a tile's been dug (the greybox's dirt; the undug ground's colours are
## config/valley_terrain.tres's).
const DUG_COLOUR := Color(0.62, 0.52, 0.40)

var layout: ValleyLayout
var railway: ValleyRailway
var markers: ValleyMarkers
var farmhouse: Farmhouse
var mission: FarmhouseMission
var folk: ValleyFolk
## The town's doors (#1883).
var doors: Doors
## The town's buildings built from their specs (#765: the doctor's first), by lot id.
var buildings := {}
## Which of the buildings' members are nodes just now (TownMemory, #2200); null with `-- --no-town-memory`.
var town_memory: TownMemory
## The buildings' walls as the renderer's occluders (#2220, art's `WallOccluders`); null with `-- --no-occluders`.
var wall_occluders: WallOccluders
## Rooms you're well away from: their furnishings cast no sun shadow (#2220, art's); null with `-- --no-room-shadows`.
var room_shadows: RoomShadows
## The main line and its train (G3); `-- --no-railway`: the valley without them (the bench's before).
static var railway_default := not "--no-railway" in OS.get_cmdline_user_args()
## The greybox markers (G4); `-- --no-markers`: the valley without them (the bench's before).
static var markers_default := not "--no-markers" in OS.get_cmdline_user_args()
## The farmhouse and its mission on the widow's pad (G6); `-- --no-farmhouse`: without (the bench's before).
static var farmhouse_default := not "--no-farmhouse" in OS.get_cmdline_user_args()
## The ground drawn real and the land's scatter (#891, art's: ValleyGroundArt, ValleyScatter);
## `-- --greybox-ground` keeps G2's vertex colours, `-- --no-scatter` leaves the scatter out (the
## bench's befores).
static var ground_art_default := not "--greybox-ground" in OS.get_cmdline_user_args()
static var scatter_default := not "--no-scatter" in OS.get_cmdline_user_args()
var scatter: ValleyScatter
## `-- --no-farm-mission`: the house without its mission (the bench's split of the two).
static var farm_mission_default := not "--no-farm-mission" in OS.get_cmdline_user_args()
## The town's spec buildings (the doctor's, the jail, saloon B); `-- --no-buildings`: the valley
## without them (#925: the people tests run both ways, so a new building can't be what holds them up).
static var buildings_default := not "--no-buildings" in OS.get_cmdline_user_args()
## The acts' starts (#1329): the Missions table (config/missions.json) says what starts when; each
## act's `--mission=<flag>` (kept for testing) starts it set up, as the table's `flag_opts` say:
## `sheriff` the road from dawn at Harlan's place (#746); `no_law` No Law's first night (#1125: the clock
## at NO_LAW_HOUR, a quarter hour before the murder's, you unarmed in saloon B facing the card table);
## `sheriff_dies [--care=good|poor|left]` its sheriff's last day (#796); `funeral` the funeral (#868);
## `no_justice [--followed]` the doctor's and the camp (#859); `no_justice_hideout [--arrive]` the
## hideout (#934); `no_justice_cabin [--down]` the cabin (#966); `coach` the coach cut (#794).
const NO_LAW_HOUR := 21.75
## The hour each dawn the table's asked at (PlayerSleep wakes you at it).
const DAWN_HOUR := 6
## The acts the table's due today, waiting for their hours ([{id, opts, now}]), and how often the clock's read (s).
var missions_due: Array = []
const MISSIONS_POLL_S := 0.5
var _missions_t := 0.0
## A `near` act's start asked for and not begun yet (start_act waits a few frames): not asked twice.
var _near_starting := false
## What the table started, in order ([day, hour, id, why]): the tests and the bridge read it.
var missions_started: Array = []
## The coach heist in the coach cut (#794: CoachCut, `-- --mission=coach`).
var coach_cut: CoachCut
## "Ride there" (#1120): the hitching rails, your horse and the ride list (RideThere).
var ride: RideThere
## Main Street's dressing (#1304: ValleyStreetDressing; `-- --no-street-dress` leaves it out).
var street_dress: ValleyStreetDressing
## How long each part of the valley took to build in `_ready` (ms; perf_bench's load, #865): the
## ground, the railway, the farmhouse, the markers (the grey-box town), the spec buildings, the
## folk's set (their men are built a frame later: `folk.build_ms`).
var load_ms := {}
## A save's load waits this many physics frames for the valley's folk (built a frame after it).
const LOAD_AFTER_FRAMES := 15


func _ready() -> void:
	add_to_group(&"valley_world")  # WorldPlaces finds the valley's places by it (#864)
	var u := Time.get_ticks_usec()
	if layout == null:
		layout = ValleyLayout.main()
	ValleyRegion.from_args()  # a render's region (#1615): off unless asked
	_make_ground()
	u = _took(&"ground", u)
	_make_scatter()
	u = _took(&"scatter", u)
	if railway_default and _railway_in_region():
		railway = ValleyRailway.new()
		railway.layout = layout
		add_child(railway)
		u = _took(&"railway", u)
	if farmhouse_default and ValleyRegion.has(layout.place_at("widow_homestead"), 60.0):
		_make_farmhouse()
		u = _took(&"farmhouse", u)
	if markers_default:
		markers = ValleyMarkers.new()
		markers.layout = layout
		markers.railway = railway
		add_child(markers)
		if farmhouse:
			Farmhouse.add_valley_places(markers.places, markers.way_end("widow_lane"), markers.join)
		u = _took(&"markers", u)
		# Members only where they're needed (#2200): each building rests as it's made if it's far from
		# where you start, so the load's peak is one building's members, not the town's.
		if TownMemory.on and buildings_default:
			town_memory = TownMemory.new()
			town_memory.name = "TownMemory"
			town_memory.start = start_transform(layout).origin
			add_child(town_memory)
		_make_buildings()
		_add_yard_ways()
		_make_church()
		_make_cemetery()
		_make_homesteads()
		u = _took(&"buildings", u)
		# A blast's collapse a slice a frame (Structure.settle hands it on): the valley has no
		# FireSystem, whose queue it was; saloon B's three sticks were ~600 ms on one frame (#1128).
		if SettleQueue.find(get_tree()) == null:
			var q := SettleQueue.new()
			q.name = &"SettleQueue"
			add_child(q)
		_warm_buildings.call_deferred()
		if markers.town and ValleyFolk.folk_default:
			folk = ValleyFolk.new()
			folk.layout = layout
			folk.town = markers.town
			folk.halls = buildings
			add_child(folk)
			u = _took(&"folk", u)
		# The town's doors (#1883): every leaf on its hinge, the book's hours and locks.
		if Doors.town_default:
			doors = Doors.new()
			doors.name = "Doors"
			add_child(doors)
			doors.add_buildings(buildings, folk)
			u = _took(&"doors", u)
		# "Ride there" (#1120): a hitching rail at each place you can ride to, your horse at the nearest.
		ride = RideThere.new()
		ride.name = "RideThere"
		ride.layout = layout
		ride.town = markers.town
		add_child(ride)
		ride.add_places(markers.places)
		ride.arrived.connect(func(_to: StringName) -> void:
			if Missions.on():
				near_step(&"rode"))
		u = _took(&"ride", u)
		# Main Street dressed (#1304, art's: config/valley_street.json), clear of the ways just laid.
		if markers.town and ValleyStreetDressing.dress_default:
			street_dress = ValleyStreetDressing.new()
			street_dress.layout = layout
			street_dress.town = markers.town
			street_dress.places = markers.places
			street_dress.ride = ride
			add_child(street_dress)
			u = _took(&"street_dress", u)
	Try.listen(TryWeather.on_switch)
	if markers_default:
		TryWeather.fit(self)  # (`try weather`, #1825: nothing with the switch off)
	var player := get_node_or_null(^"Player") as Node3D
	if player:
		player.transform = start_transform(layout)
	if not SaveGame.pending.is_empty():
		# A save loaded (#1148: Continue, the bridge's `load`): it's put on once the folk are in, under
		# a black cover; then the Missions table's asked what the save's story brings (#1329), not the
		# command line's flags.
		if Missions.on():
			Events.hour_changed.connect(_on_hour)
		_load_pending.call_deferred()
		return
	if ContinueCard.offered():
		var card := ContinueCard.new()
		card.name = &"ContinueCard"
		add_child(card)
	else:
		ContinueCard.done = true
	_start_missions(OS.get_cmdline_user_args())


## How this valley's acts begin (#1329): a retry's reload starts its act again (Missions.again); else
## each `--mission=` flag its act, set up (a name not in the table fails loudly); else, a plain start
## with the table on, what a new game brings (the road), once the Continue card's answered "new".
func _start_missions(args: PackedStringArray) -> void:
	if Missions.on(args):
		Events.hour_changed.connect(_on_hour)
	var again := Missions.take_again()
	if again != &"":
		start_act(again, Missions.opts_of(Missions.act(again).get("retry", {})), "retry")
		return
	var bad := Missions.unknown_flags(args)
	if not bad.is_empty():
		var why := "no mission %s (the table's: %s)" % [", ".join(bad), ", ".join(Missions.flag_names())]
		push_error("ValleyWorld: " + why)
		printerr("ValleyWorld: " + why)
		GameQuit.quit(get_tree(), 1)
		return
	var flags := Missions.flags_in(args)
	for f: String in flags:
		var a := Missions.by_flag(f)
		start_act(StringName(a.id), Missions.flag_opts(a, args), "flag")
	if not flags.is_empty() or not Missions.on(args):
		return
	var card := get_node_or_null(^"ContinueCard") as ContinueCard
	if card:
		card.answered.connect(func(continued: bool) -> void:
			if not continued:
				ask_missions(&"start"))
	else:
		ask_missions(&"start")


## Ask the table (`when`: &"start", &"dawn", &"load"): what's due now starts; what's due later today
## waits for its hours (`missions_due`, read twice a second).
func ask_missions(when: StringName) -> Array:
	var clock := get_node_or_null(^"DayCycle") as DayCycle
	var due := Missions.due(when, clock.day if clock else 1)
	missions_due.clear()
	for d: Dictionary in due:
		if d.now:
			start_act(d.id, d.opts, String(when))
			break  # (one act at a time: the next waits for its facts)
		missions_due.append(d)
	return due


func _on_hour(hour: int) -> void:
	if hour == DAWN_HOUR:
		ask_missions(&"dawn")


func _physics_process(delta: float) -> void:
	_missions_t += delta
	if _missions_t < MISSIONS_POLL_S:
		return
	_missions_t = 0.0
	if SaveGame.load_waits():
		return  # (a save coming in, #2001: no act starts on the fresh valley's clock before the save's is on)
	if missions_due.is_empty():
		if not _near_acts.is_empty() and Missions.on() and (ride == null or ride.state == &"idle"):
			near_step(&"walked")
		return
	if mission_running():
		return
	var clock := get_node_or_null(^"DayCycle") as DayCycle
	if clock == null:
		return
	for d: Dictionary in missions_due.duplicate():
		var a := Missions.act(d.id)
		if not Missions.ready(a, clock.day):
			missions_due.erase(d)  # (its facts went another way since)
			continue
		if Missions.in_hours(a, clock.time_of_day):
			missions_due.erase(d)
			start_act(d.id, d.opts, "hour")
			return


## The table's acts with a `near` place (#1621; read once: only these are asked as you move).
var _near_acts: Array = Missions.acts().filter(func(a: Dictionary) -> bool: return a.has("near"))


## Come back near a `chain` act's place with its facts standing (Missions.near_due; `how` &"walked",
## twice a second, or &"rode", RideThere.arrived): the act left done there is taken back (its
## `hand_on`: Joe, if he's with you), and the act starts again from its set, as after a load (#1621).
## The crew as they were posted: what they did while you were gone isn't simulated.
func near_step(how: StringName) -> bool:
	var p := get_node_or_null(^"Player") as Player
	if p == null or _near_starting or mission_running():
		return false
	var clock := get_node_or_null(^"DayCycle") as DayCycle
	var d := Missions.near_due(Vector2(p.global_position.x, p.global_position.z), clock.day if clock else 1, how)
	if d.is_empty():
		return false
	var o: Dictionary = d.opts
	o.merge(_take_back(StringName(Missions.act(d.id).get("moment", ""))), true)
	_near_starting = true
	start_act(d.id, o, "near_" + String(how))
	return true


## The done runs of `moment` still in the world (their sets, their men): what goes on (`hand_on`),
## the rest taken back. Your input as it was (a ride's black holds it off).
func _take_back(moment: StringName) -> Dictionary:
	var out := {}
	var p := get_node_or_null(^"Player") as Player
	for n: Node in get_tree().get_nodes_in_group(&"moment"):
		var m := n as Moment
		if m == null or m.moment_name != moment or not m.done or m.is_queued_for_deletion():
			continue
		out.merge(m.hand_on(), true)
		var was := p.input_enabled if p else true
		m.reset()
		if p:
			p.input_enabled = was
	return out


## A scene in play (a Moment not done): the table starts nothing over it.
func mission_running() -> bool:
	for m: Node in get_tree().get_nodes_in_group(&"moment"):
		if m is Moment and not (m as Moment).done and m.is_inside_tree():
			return true
	return false


## Start the table's act `id` with `opts` (once the valley's in: its places, the ground, the folk).
func start_act(id: StringName, opts: Dictionary, why := "") -> void:
	var a := Missions.act(id)
	if a.is_empty():
		push_error("ValleyWorld: no act %s in the Missions table" % id)
		return
	var clock := get_node_or_null(^"DayCycle") as DayCycle
	missions_started.append([clock.day if clock else 1, clock.time_of_day if clock else 0.0, id, why])
	_start_act.call_deferred(a, opts)


func _start_act(a: Dictionary, opts: Dictionary) -> void:
	for i in 5:
		await get_tree().physics_frame
	var how := String(a.get("start", "moment"))
	match how:
		"own":
			pass  # (it starts itself: FarmhouseMission's flag and retry)
		"moment":
			if a.get("unarmed", false):
				_unarmed()
			Moment.start_named(StringName(a.moment), self, null, opts)
		_:
			call(how, opts)
	_near_starting = false


## The save SaveGame.load_slot left (#1148), put on this fresh valley once its folk are built (the
## save's test waits the same), under black till it's on; then the black fades. Capture and load are
## one frame each (the brief: 280-360 ms here), hidden by the cover.
func _load_pending() -> void:
	var d := SaveGame.pending
	SaveGame.pending = {}
	SaveGame.coming_in = true
	ContinueCard.done = true
	var cover := CanvasLayer.new()
	cover.layer = 96
	cover.name = &"LoadCover"
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(black)
	add_child(cover)
	var p := get_node_or_null(^"Player") as Player
	if p:
		p.input_enabled = false
	for i in LOAD_AFTER_FRAMES:
		await get_tree().physics_frame
	var report := SaveGame.apply(get_tree(), d)
	SaveGame.coming_in = false
	report["day"] = int((d.get("clock", {}) as Dictionary).get("day", 0))
	SaveGame.last_load = report
	if not (report.missed as Array).is_empty():
		push_warning("the save's load missed: %s" % [report.missed])
	if folk:
		folk._look = 0.0
	# A retry put back as a load (GameReset.retry with the world kept, #1530): its act again, on the
	# world as it was (`world_kept`: not the set-up's own hour); else what the save's story brings.
	var again := Missions.take_again()
	if again != &"":
		var o := Missions.opts_of(Missions.act(again).get("retry", {}))
		o["world_kept"] = true
		start_act(again, o, "retry")
	elif Missions.on():
		ask_missions(&"load")
	for i in 3:
		await get_tree().physics_frame
	if p and is_instance_valid(p):
		p.input_enabled = true
		if p.wounds:
			var clock := get_node_or_null(^"DayCycle") as DayCycle
			p.wounds.say("%s, %s." % [Calendar.date_text(clock.day), clock.get_clock_text()] if clock else "", 3.0)
	var t := 0.0
	while t < 0.6:
		await get_tree().process_frame
		t += get_process_delta_time()
		black.color.a = 1.0 - clampf(t / 0.6, 0.0, 1.0)
	cover.queue_free()


## No Law's first night (#1125), once the folk are built: the clock, you in the yard, unarmed.
func _start_no_law(_opts: Dictionary) -> void:
	_unarmed()
	if folk:
		folk.set_up_no_law(NO_LAW_HOUR)


## No Law's sheriff's last day alone (#796), once the folk are built.
func _start_sheriff_dies(_opts: Dictionary) -> void:
	var care := "good"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--care="):
			care = a.get_slice("=", 1)
	if folk:
		folk.start_sheriff_dies({"set_up": true, "care": care})


## No Law's funeral alone (#868), once the folk are built.
func _start_funeral(_opts: Dictionary) -> void:
	if folk:
		folk.start_funeral({"set_up": true})


func _unarmed() -> void:
	var p := get_node_or_null(^"Player") as Player
	if p and not StoryState.has_fact("nolaw.revolver"):
		p.lack(&"revolver")


## The coach heist in the coach cut (#794), once the valley's ground is in: the ram held, the coach
## coming up the grade, you at the high spot. Made again by the coach heist lab's `ch_cut`.
func start_coach_cut(lead := -1.0, back := 40.0, fight_seed := 815) -> CoachCut:
	if coach_cut and is_instance_valid(coach_cut):
		coach_cut.queue_free()
	coach_cut = CoachCut.new()
	coach_cut.layout = layout
	coach_cut.release_lead = lead
	coach_cut.start_back = back
	coach_cut.fight_seed = fight_seed
	add_child(coach_cut)
	coach_cut.begin()
	return coach_cut


func _start_coach_cut(_opts: Dictionary) -> void:
	start_coach_cut()
	coach_cut.place_player(get_node_or_null(^"Player") as Node3D)


func _took(part: StringName, since: int) -> int:
	var now := Time.get_ticks_usec()
	load_ms[part] = (now - since) / 1000.0
	return now


## Where the player starts: on the crossroads' ground, facing down Main Street (west).
static func start_transform(l: ValleyLayout) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw_of(l.main_street_heading())), l.crossroads())


## A compass heading (0 north, -Z; 90 east, +X) as a turn round +Y from facing -Z.
static func yaw_of(heading_deg: float) -> float:
	return -deg_to_rad(heading_deg)


## The farmhouse on the widow's pad (G6, #731: Farmhouse with the valley's plan and ground), what's
## fixed in it coming down with its walls (Fittings, as in the street) and its hostage rescue
## (FarmhouseMission: started by `farm_start`, `-- --mission=farmhouse`, Enter after a lost try, or
## walking up to the widow's place: FarmhouseMission's valley start).
func _make_farmhouse() -> void:
	farmhouse = Farmhouse.new()
	farmhouse.name = "Farmhouse"
	farmhouse.layout = layout
	add_child(farmhouse)
	var fittings := Fittings.new()
	fittings.name = "Fittings"
	fittings.only = farmhouse
	fittings.ground_relative = true
	add_child(fittings)
	if farm_mission_default:
		mission = FarmhouseMission.new()
		mission.name = "FarmhouseMission"
		add_child(mission)


## Every town lot with its building's spec (valley.json's `spec`: the building lab's builder, #765)
## built on it in place of its block: set on its lot's `at` and `facing`, its floor at its walk's top
## (ValleyTown's: the lot's `walk.h` over the street's edge), on the pad the bake dug for it.
## A walled yard's gates as ways (#1957's playtest: walked into the jail's yard by its front gate,
## the way out was nowhere in the places and every walk out ran into its front wall's corner): each
## gate a place out on the street side and one in, joined; the ins joined to the yard's middle
## (`<lot>_yard`); each out joined to the nearest place within YARD_JOIN_M.
const YARD_JOIN_M := 16.0
const YARD_GATE_OUT := 1.5


func _add_yard_ways() -> void:
	var places := markers.places if markers else null
	if places == null or markers.town == null:
		return
	for id: String in buildings.keys():
		var b := buildings[id] as Node3D
		var sp: Variant = b.get(&"spec")
		if not sp is Dictionary:
			continue
		var yw: Dictionary = (sp as Dictionary).get("yard_walls", {})
		var lot: Dictionary = (sp as Dictionary).get("lot", {})
		var yard: Array = lot.get("yard", [])
		if yw.is_empty() or yard.size() < 4:
			continue
		var t := float(yw.get("thick", 0.45))
		var town := markers.town
		var on_xz := func(c2: Vector2) -> Vector3: return Vector3(c2.x, town.surface(c2.x, c2.y) + 0.05, c2.y)
		var on := func(l: Vector3) -> Vector3:
			var w := b.global_transform * l
			return on_xz.call(Vector2(w.x, w.z))
		var mid := StringName("%s_yard" % id)
		var c := Vector3((float(yard[0]) + float(yard[2])) * 0.5, 0.0, (float(yard[1]) + float(yard[3])) * 0.5)
		var ins: Array[StringName] = []
		for wall: Dictionary in yw.get("walls", []):
			var line: Array = wall.line
			var a := Vector3(float(line[0][0]), 0.0, float(line[0][1]))
			var e := Vector3(float(line[1][0]), 0.0, float(line[1][1]))
			var along := (e - a).normalized()
			var out := {"-z": Vector3.FORWARD, "+z": Vector3.BACK, "-x": Vector3.LEFT, "+x": Vector3.RIGHT}.get(String(wall.out), Vector3.ZERO) as Vector3
			for g: Dictionary in wall.get("gates", []):
				var at := a + along * float(g.at)
				var k := ins.size()
				var gin := StringName("%s_gate%d_in" % [id, k])
				var gout := StringName("%s_gate%d_out" % [id, k])
				places.add(gin, on.call(at - out * (t + YARD_GATE_OUT)))
				places.add(gout, on.call(at + out * YARD_GATE_OUT))
				markers.town._line(places, gin, gout, on_xz)
				var near := &""
				var nd := YARD_JOIN_M
				for n: StringName in places.points:
					if String(n).begins_with("%s_gate" % id) or String(n).begins_with("horse_"):
						continue
					var d := places.at(n).distance_to(places.at(gout))
					if d < nd:
						nd = d
						near = n
				if near != &"":
					places.link(gout, near)
				ins.append(gin)
		if ins.is_empty():
			continue
		places.add(mid, on.call(c))
		for gin: StringName in ins:
			markers.town._line(places, gin, mid, on_xz)  # (split where the yard's ground falls, as the town's ways)


func _make_buildings() -> void:
	if markers == null or markers.town == null or not buildings_default:
		return
	var tops := {}
	for w: Dictionary in markers.town.walks:
		tops[String(w.id)] = float(w.top)
	# (and the town's extras with one: the Railroad Saloon behind Back Street, #1286; no walk, its floor on its pad)
	for side: String in ["north", "south", "extras"]:
		for l: Dictionary in layout.lots(side):
			if not l.has("spec"):
				continue
			var b: Node3D = load("res://src/structures/spec_building.gd").new()
			var sp: Dictionary = b.load_spec(String(l.spec))
			if not sp.has("lot") or not sp.has("levels"):
				# #1003: a spec left out of the export read as {} and the build crashed on start.
				push_error("ValleyWorld: %s's spec %s didn't load; the lot is left empty" % [l.id, l.spec])
				b.free()
				continue
			b.set(&"spec_path", String(l.spec))
			b.set(&"structure_id", StringName("valley_" + String(l.id)))
			b.set(&"doors_on", Doors.town_default)  # (#1883: its ways in shut before its batch)
			b.name = "Building_" + String(l.id)
			var at: Array = (sp.lot as Dictionary).at
			if not _spec_in_region(sp):
				b.free()  # (outside a render's region, #1615)
				continue
			var floor_top := float(sp.levels.ground.top)
			var y: float = tops.get(String(l.id), float(at[1]) + floor_top) - floor_top
			b.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(sp.lot.get("facing", 0.0)))), Vector3(float(at[0]), y, float(at[2])))
			add_child(b)
			buildings[String(l.id)] = b
			# A cellar a man walks down into (#1174, the undertaker's, art's): its ground dug out.
			if (sp.get("cellar", {}) as Dictionary).get("dig", false):
				preload("res://src/structures/cellar_dig.gd").dig(get_node_or_null(^"Ground") as Ground, b, sp)
			var sw: Dictionary = (sp.lot as Dictionary).get("side_walk", {})
			if not sw.is_empty():
				_side_walk(String(l.id), b, sw, floor_top)
			_remember(b)


## Does a spec building stand in a render's region (#1615)? By its middle and half its diagonal
## (its lot's `at` is its front corner: x along the front, z back from it, turned by `facing`).
static func _spec_in_region(sp: Dictionary) -> bool:
	if not ValleyRegion.on:
		return true
	var m := ValleyRegion.spec_middle(sp)
	return ValleyRegion.has(Vector2(m.x, m.y), m.z)


## Does the main line pass through a render's region (#1615)? Laid out (not built) and its points asked.
func _railway_in_region() -> bool:
	if not ValleyRegion.on:
		return true
	var tl := ValleyRailway.make_line(layout, load("res://config/train.tres"), ValleyTerrain.main())
	tl.lay_out()
	var near := false
	var n := tl.curve.get_baked_points().size()
	for p: Vector3 in tl.curve.get_baked_points():
		if ValleyRegion.has3(tl.transform * p, 5.0):
			near = true
			break
	tl.free()
	print("ValleyRegion: the railway %s (%d points asked)" % ["built" if near else "left out", n])
	return near


## The church on its rise north-west of town (#1142): the building lab's builder on valley.json's `church`
## place (its `building.spec`), set where the spec's lot says, facing the lane, on the pad the bake dug.
func _make_church() -> void:
	if markers == null or markers.town == null or not buildings_default:
		return
	var place := layout.place("church")
	if not ValleyRegion.has(layout.place_at("church"), 30.0):
		return
	var path := String((place.get("building", {}) as Dictionary).get("spec", ""))
	if path == "":
		return
	var b: Node3D = load("res://src/structures/spec_building.gd").new()
	var sp: Dictionary = b.load_spec(path)
	if not sp.has("lot") or not sp.has("levels"):
		push_error("ValleyWorld: the church's spec %s didn't load" % path)
		b.free()
		return
	b.set(&"spec_path", path)
	b.set(&"doors_on", Doors.town_default)
	b.set(&"structure_id", &"valley_church")
	b.name = "Building_church"
	var at: Array = (sp.lot as Dictionary).at
	b.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(sp.lot.get("facing", 0.0)))), Vector3(float(at[0]), float(at[1]), float(at[2])))
	add_child(b)
	buildings["church"] = b
	_remember(b)


## The cemetery by the church (#1142, config/cemetery.json): its fence, gate and graves.
func _make_cemetery() -> void:
	if markers == null or markers.town == null or not buildings_default:
		return
	var yard_at := Cemetery.world_at(Cemetery.load_config())
	if not ValleyRegion.has3(yard_at, 40.0):
		return
	var yard := Cemetery.new()
	yard.name = "Cemetery"
	yard.position = yard_at
	add_child(yard)
## Every place with a `site` (#1126, Harlan's homestead: Homestead) built on its pad: the node at the
## pad's north-west corner, at the pad's level, the slope off it from the valley's ground.
var homesteads := {}


func _make_homesteads() -> void:
	if not buildings_default:
		return
	for p: Dictionary in layout.places():
		if not p.has("site"):
			continue
		var pad: Dictionary = p.get("pad", {})
		var at := ValleyLayout.xz(p.at)
		if not ValleyRegion.has(at, 60.0):
			continue
		var h := Homestead.new()
		h.doors_on = Doors.town_default
		h.name = "Homestead_" + String(p.id)
		h.site_path = String(p.site)
		var terrain := ValleyTerrain.main()
		h.ground = terrain.height
		h.position = Vector3(at.x - float(pad.get("w", 0.0)) * 0.5, float(pad.get("y", 0.0)), at.y - float(pad.get("d", 0.0)) * 0.5)
		add_child(h)
		homesteads[String(p.id)] = h
		for id: String in h.buildings:
			buildings["%s/%s" % [p.id, id]] = h.buildings[id]
			_remember(h.buildings[id])


## Each spec building's first analysis on a worker once the load's done (`Structure.warm_analysis`):
## before it, with no settle queue here, the first shot to break a member was every
## member of the building on one frame (#881). A few frames on, its props and fittings are in.
func _warm_buildings() -> void:
	for i in 3:
		await get_tree().physics_frame
	# One at a time (#2121): every building's records at once were ~0.9 GB, and one frame of ~2 s.
	for b: Variant in buildings.values():
		if not is_inside_tree():
			return
		if is_instance_valid(b) and b is Structure:
			var s := b as Structure
			if s.sleep != null and not s.sleep.whole():
				continue  # (resting, #2200: its first analysis when it's whole, TownMemory's)
			await s.warm_analysis()


## A building just made is TownMemory's to rest and wake (#2200): at once, if it's far from the start.
func _remember(b: Node) -> void:
	if b is Structure and WallOccluders.on:  # (#2220, art's: its walls hide what's behind them; before any member rests)
		if wall_occluders == null:
			wall_occluders = WallOccluders.new()
			add_child(wall_occluders)
		wall_occluders.add(b as Structure)
	if b is FalseFrontBuilding and RoomShadows.on:  # (#2220, art's: its rooms' furnishings cast only while you're near)
		if room_shadows == null:
			room_shadows = RoomShadows.new()
			add_child(room_shadows)
		room_shadows.add(b as FalseFrontBuilding)
	if town_memory != null and b is Structure:
		town_memory.add(b as Structure, true)


## A boardwalk down a building's side street (its spec's `lot.side_walk`: saloon B's, under its
## wrapping balcony, #848; art's, Sean's answer 8 on #772): from `at` [x, z] in the building's space,
## turned `turn` degrees there (a Boardwalk runs along its +X, the street on its -Z), `length` by
## `depth`, its top the building's floor, on posts over the street's own ground, a flight to the
## street at each of `steps` [centre, width] and steps down at its far end. Its near end meets the
## lot's walk on Main Street (`walk.span` carries that one past the corner).
func _side_walk(id: String, b: Node3D, sw: Dictionary, floor_top: float) -> void:
	var town := markers.town
	var bw := Boardwalk.new()
	bw.name = "SideWalk_" + id
	bw.structure_id = StringName("valley_side_walk_" + id)
	bw.build_seed = hash(id + "_side") & 0xffff
	bw.length = float(sw.length)
	bw.walk_depth = float(sw.depth)
	bw.top = floor_top
	bw.riser = town.riser_max
	bw.max_riser = true
	bw.on_posts = true
	var xf: Transform3D = b.transform * Transform3D(Basis(Vector3.UP, deg_to_rad(float(sw.get("turn", -90.0)))), Vector3(float(sw.at[0]), 0.0, float(sw.at[1])))
	bw.transform = xf
	var y := xf.origin.y
	bw.ground_at = func(lx: float, lz: float) -> float:
		var p := xf * Vector3(lx, 0.0, lz)
		return town.ground(p.x, p.z) - y
	var flights := []
	var below := 0.0
	for st: Array in sw.get("steps", []):
		flights.append(Vector2(float(st[0]), float(st[1])))
		var foot := xf * Vector3(float(st[0]), 0.0, -bw.walk_depth - 1.0)
		below = maxf(below, y - town.ground(foot.x, foot.z))
	bw.steps = flights
	bw.street_below = below
	var far := xf * Vector3(bw.length, 0.0, -bw.walk_depth * 0.5)
	bw.end_steps = [Vector2(1, town.ground(far.x, far.z) - y)]
	add_child(bw)


## The ground, from the bake (ValleyTerrain, config/valley_ground/): a Ground over it, so a crater,
## a dug hole and a save work as in the town; ValleyGround's chunks collide and draw it.
func _make_ground() -> void:
	var g := Ground.new()
	g.name = "Ground"
	g.tuning = load("res://config/ground_valley.tres")
	g.terrain = ValleyTerrain.main()
	var art := ValleyGroundArt.main() if ground_art_default else null
	if art and art.ready:
		g.material = art.tile_material
		g.valley_material = art.material
	else:
		var dug := StandardMaterial3D.new()
		dug.albedo_color = DUG_COLOUR
		dug.roughness = 1.0
		g.material = dug
		var drawn := StandardMaterial3D.new()
		drawn.vertex_color_use_as_albedo = true
		drawn.roughness = 1.0
		g.valley_material = drawn
	g.valley_marks = ValleyMarks.main() if markers_default else null
	add_child(g)


## The land's grass, sage, rocks and trees (#891, art's ValleyScatter), over the ground drawn real.
func _make_scatter() -> void:
	if not scatter_default or not ground_art_default:
		return
	var art := ValleyGroundArt.main()
	if not art.ready:
		return
	scatter = ValleyScatter.new()
	scatter.name = "Scatter"
	scatter.ground = get_node_or_null(^"Ground") as Node3D
	scatter.setup(ValleyTerrain.main(), art, load("res://config/valley_scatter.tres") as ValleyScatterTuning)
	add_child(scatter)


## The valley's places by name (ValleyMarkers.places: every place, bridge, viewpoint and town lot),
## for the dev bridge's goto and look.
func places() -> Waypoints:
	return markers.places if markers else Waypoints.new()


# --- The valley's own places (WorldPlaces; review A8, #864) --------------------------------------

## Where a man knocked out in the valley is carried, best first (WorldPlaces.wake_spots): beside the
## cots in the doctor's sick room (its spec's `bedside`), else out on the general store's walk.
func wake_spots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var doctor: Node3D = buildings.get("doctor")
	if doctor != null and is_instance_valid(doctor):
		var bed := doctor.find_child("bedside", true, false) as Node3D
		if bed != null:
			out.append({"at": bed.global_position, "yaw": bed.global_rotation.y, "where": "at the doctor's"})
	if markers != null and layout.lot("general_store").size() > 0:
		var lot := layout.lot("general_store")
		var mid := (float(lot.x1) - float(lot.x0)) * 0.5
		# A metre out from the store's front: on its walk, facing the street.
		var at := ValleyFolk.point_of_lot(layout, markers.town, "general_store", mid, -1.0, 0.05)
		out.append({"at": at, "yaw": PI, "where": "on the general store's walk"})
	return out


## A spot out in Main Street (WorldPlaces.street_spot): `along` m east of `from` (turned back past
## the town's ends, valley.json's main_street x), `across` m off its middle, on the ground.
func street_spot(from: Vector3, along: float, across := 0.0) -> Vector3:
	var ms: Dictionary = layout.town().get("main_street", {})
	var ends: Array = ms.get("x", [-125.0, 130.0])
	var lo := float(ends[0]) + 5.0
	var hi := float(ends[1]) - 5.0
	var x := from.x + along
	if x > hi or x < lo:
		x = from.x - along
	x = clampf(x, lo, hi)
	var z := float(ms.get("z", 0.0)) + across
	return Vector3(x, ValleyFolk.surface_of(markers.town if markers else null, x, z), z)
