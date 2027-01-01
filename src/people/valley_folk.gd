class_name ValleyFolk
extends Node3D
## The valley town's people (#756, No Law step 1; docs/missions/BUILD_ORDER.md 0.3): the valley has
## no TownLife (it needs the old town's buildings and places), so its townsfolk come from
## config/valley_folk.json: who's in town when, where each stands or sits, the props they need.
##
## Sean's B on #755 (the saloon waits for #695's week): the saloon is a grey block, so tonight's set
## is in its yard (saloon_annex): a kit bar with the barkeep behind it and two men drinking at it, a
## card table with two men sat at it and two chairs free, lit oil lamps on the bar and the table.
##
## Each man is a CivilianBrain at a post (unarmed townsfolk: hands up, cower, thanks, the fire), the
## card players held in their chairs by a SitChore. They find their way by the folk's own places
## (`places`: the town's ways, ValleyTown.add_ways, and the set's few): a route over the valley's
## thousand places would search them all (FarmhouseMission keeps its own for the same reason).
## Each man lives by a `day` (townsfolk step 2, #870; docs/briefs/townsfolk.md §3): blocks by the
## hour, each at a named spot (`spots`) or in a place, which puts him on the book (TownBook: indoors,
## asleep, out of town; a row, no body), a list a day kind (`calendar`: Sunday, payday; the story's by
## its facts). With the clock running into a block he walks there by the ways: out of his door, to his
## spot or in at the next door; set past it (a jump, starting at night) he's there already. Nobody
## comes out of a door or goes in at one where you can see it (`seen`). The book shows from the street
## (BookLights: lit windows after dark, chimney smoke at meals). Built while the valley loads and kept
## out of the world till they're wanted (TownLife's riders, #488: a Studio man built in play is a long
## frame). A new person is one entry in the data.
## A man with an `act` (No Law's Cody and the stranger, #773) has no day: he's built with the
## rest and waits till that act `take`s him. A dead man stays where he lies (state &"dead"), and a
## man sent off by an act (`send_off`) stays home for the rest of his block.
##
## No Law's murder (NoLawMurder, config/moments/no_law_murder.json) is started from here: on the
## first night (no `nolaw.murder` in StoryState) once you're sat at the table and a hand's dealt you, the
## Loudmouth's bit (LoudmouthBit, #810 step 2, started here too from its hour) over; never sat, at its
## fallback `hour`; `-- --no-murder` (or `murder_auto` false: the card game's tests) leaves both out, and
## No Law's morning after with them.
##
## The morning after (#796; the data's `morning`): the murder done and the clock come round to the
## day, `nolaw.morning`; Earl's body taken to the undertaker's once you're off it (a recorded death:
## nolaw.earl = undertaker, death.earl, gone from the world for good); the day folk at their posts
## on the walks (`post.lot`) say the town's version of it when you pass (`talk`: lines by the story's
## facts); from `sheriff_from` the dying sheriff's scene (SheriffDies) starts, once.
##
## The funeral (#868; config/moments/funeral.json): the day after the sheriff dies, in its `hours`,
## Funeral starts, once; before it the day folk say when it is (`nolaw.funeral_due`: tomorrow,
## today); the clock past its hours without it, it's missed (started `over`: the grave filled).
## Its mourners are the folk's own: the day folk, its act men, and the night's men borrowed while
## they wait out of town (`borrow`, `give_back`).

const DATA := "res://config/valley_folk.json"
const MANNERS := "res://config/manners.json"
## `-- --no-folk`: the valley without them (the bench's before).
static var folk_default := not "--no-folk" in OS.get_cmdline_user_args()
## The band in the yard (#799; `-- --no-band`: not).
static var band_default := not "--no-band" in OS.get_cmdline_user_args()
## No Law's murder started by the clock and the card game (`-- --no-murder`: not).
static var murder_auto := not "--no-murder" in OS.get_cmdline_user_args()
const MURDER := &"no_law_murder"
const BIT := &"loudmouth_bit"
## How often the clock is read (s).
const LOOK_EVERY := 0.5
## This near his way out (m), a man leaving is gone.
const GONE_AT := 1.6
## A man sent off who hasn't got out in this long (s) is taken out anyway (stuck on something).
const GONE_ANYWAY := 240.0
## At his door with you watching (#1194: six men stood "going" at their doors as long as anyone looked):
## he waits this long (s) for you to look away, then goes in at it anyway, through the doorway
## (DOOR_IN m in), as a man does; gone once he's in or DOOR_GO s on.
const DOOR_SEEN_S := 6.0
const DOOR_IN := 1.4
const DOOR_GO := 5.0
## A man walking (coming or going) who's not moved a metre in this long (s) is stuck (#1194: the
## townsman under the store's porch, the loudmouth at the saloon yard's wall): out of view he's
## where he was going at once; in view he's sent on again by a fresh route.
const WALK_STUCK_S := 40.0

## Its helpers (#1365): the code, by what it works on; the state stays here, where the town calls.
var roster: FolkRoster
var daybook: FolkDayBook
var indoors: FolkIndoors
var saver: FolkSave
var layout: ValleyLayout
var town: ValleyTown
## The valley's spec buildings by lot id (ValleyWorld.buildings): a place, a spot or a prop can be
## in one (`hall` + `local` [x, y, z] in its own space, or `use`: its spec's use point), #938.
var halls := {}
var data: Dictionary
## The folk's own places: the town's ways and the set's (nolaw_*).
var places: Waypoints
## In the world, by id.
var people := {}
## The set's props: "bar", "table", "chair_<n|e|s|w>", "lamp_<i>", "cup_<i>", "piano", "chair_piano".
var props := {}
## The band (Band, #799), when it plays on the set's lot.
var band: Band
## What you did at the card table (#1279, CardGame.you_did): the table and the room think of you by it
## (TownRegard: the table's men keep it whatever their Senses saw; the man called a cheat his own dial),
## and the news carries the bigger ones (TownNews.table: a pot, a bluff shown up, a cheat called).
func _on_table_deed(verb: StringName, info: Dictionary) -> void:
	var harlan := get_tree().get_first_node_in_group(&"player") as Node3D if is_inside_tree() else null
	var men: Array = info.get("men", [])
	var accused: Node = info.get("accused") as Node
	var at := cards._pot_at()
	if verb in [&"cheat", &"refused"]:
		return  # (#1483: a cheat nobody saw is nobody's; a seat refused is the refusal itself)
	if verb == &"cheated":
		# Your cheat seen (#1483): the men who saw it keep it as done to them (TownRegard `cheated`,
		# `to_him`); called out loud, the table and the room who see you keep it as told (`cheated_told`).
		if regard != null:
			for m: Node in men:
				regard.saw_harlan("cheated", at, harlan, m, [], true)
			if bool(info.get("loud", false)):
				regard.saw_harlan("cheated_told", at, harlan, null, info.get("table", []))
		if news != null:
			news.table(verb, info, at)
		return
	if regard != null:
		var kind := "up_ahead" if verb == &"up" and bool(info.get("ahead", false)) else String(verb)
		regard.saw_harlan(kind, at, harlan, null, men, false, accused)
		if accused != null:
			regard.saw_harlan("caught_him" if verb == &"cheat_true" else "accused_him", at, harlan, accused, [], true)
	if news != null:
		news.table(verb, info, at)
	if manners != null and verb == &"won_pot" and harlan != null:
		# The men you took the pot off (#1274): sore about it, a later day.
		var losers: Array = men.filter(func(m: Variant) -> bool: return m is HumanBody and m != harlan)
		manners.broke("won_pot", harlan, at, {"table": losers.map(func(m: HumanBody) -> String: return String(m.person_id)), "to_him": true})


## Of `ids` (the men sat at the cards), those who won't deal you in (#1483): each holds his own version of
## catching you cheating (TownNews `cards` `cheated`) from within the card game's `you_cheat.refuse_days`.
func refuses_you(ids: Array) -> Array:
	var out := []
	if news == null:
		return out
	var days := int((cards.data.get("you_cheat", {}) as Dictionary).get("refuse_days", 3)) if cards else 3
	for id: Variant in ids:
		var day := news.caught_cheating(StringName(String(id)))
		if day >= 0 and town_day() - day <= days:
			out.append(String(id))
	return out


## What the town says to send you on (the direction pass, #1874; TownDirection).
var direction: TownDirection
## The doctor, acting sheriff, and what he makes of the deputy (#2231, TownBadge; config/badge.json).
var badge: TownBadge
## The town drunk (TownDrunk, #1312) and his notes about town (DrunkNotes).
var drunk: TownDrunk
## Main Street's quirks (TownQuirks, #2154): the fire barrel, the rail post, the bench, the coffin, payday's rails.
var quirks: TownQuirks
## Day 1's supply run (DayOne, #1850).
var day_one: DayOne
var notes: DrunkNotes
## The card game at the set's table (CardGame, #766).
var cards: CardGame
## Built and out of the world till wanted (id -> HumanBody).
var _waiting := {}
## id -> &"out", &"coming", &"in", &"going".
var state := {}
var _going_for := {}
## id -> seconds at his door in your view, going (DOOR_SEEN_S); then -1 - seconds on his way in.
var _at_door := {}
## id -> [where, _ran]: the last a walking man moved a metre from (WALK_STUCK_S).
var _walk_from := {}
## Going in at a place's door: id -> [place, what he'll do there].
var _going_to := {}
## The book (TownBook): who's indoors, asleep or out of town, not bodies; and the street's show of
## it (BookLights: lit windows, chimney smoke).
var book: TownBook
var lights: BookLights
## The block each man's on (block_key), and who's due to move on to his (his door in your view).
var _key := {}
var _due := {}
## Every body in or out by the day, and whether you could see it ([hour, id, in|out, seen, cut]).
var view_log: Array = []
var _last_hour := NAN
var _look := 0.0
var _clock: DayCycle
var build_ms := {}
## Sent off by an act for the rest of his block (id -> his block_key): not brought back till it changes.
var kept_out := {}
## No Law's murder, once started (NoLawMurder), and the hands you've played at the table.
var murder: Moment
var _murder_data := {}
## The Loudmouth's bit before it (#810 step 2, LoudmouthBit; config/moments/loudmouth_bit.json).
var bit: Moment
var _bit_data := {}
## A murder over before it played (no Cody): not tried again before this physics frame.
var _murder_again := 0
var _your_hands := 0
## Gone for good (Earl to the undertaker's): never brought back (id -> true).
var gone_for_good := {}
## The dying sheriff's scene, once started (SheriffDies).
var sheriff_scene: Moment
## The funeral, once started (Funeral), and its data.
var funeral: Moment
var _funeral_data := {}
## What the day folk have said (`talk`): [id, line id, text], and when each last spoke.
var heard: Array = []
## Running for help (townsfolk step 6, FetchHelp): who runs for the doctor or the law, the doctor's
## calls; every man brought gets it (`CivilianBrain.fetch`).
var fetch: FetchHelp
## The town's news (townsfolk step 7, TownNews): what each saw and heard, told on, overnight; every
## man brought hands in what he senses (`CivilianBrain.news`). The town's day it was last turned on.
var news: TownNews
var _news_day := -1
## How the town treats Harlan (townsfolk step 9, TownRegard): each man's opinions from his own news and
## the story's facts (data `regard`), and what he shows as Harlan passes. And the barks (TownBarks): the
## town's script's lines picked by their `if`, with the brief's limits (data `barks`).
var regard: TownRegard
var barks: TownBarks
## The body's stages at the undertaker's (#1984, BodyStages): Earl kept, laid out, shown in the window.
var stages: BodyStages
## A dead townsman's burial going on (#1747, Burial; one at a time), or null.
var burial: Moment
## The town's side of the law's verbs (#1433, TownLaw): an arrest answered (news, regard, lines); the
## jail (a man walked in and kept on its book) and let go.
var law: TownLaw
## Free roam's small happenings (#993, TownHappenings): a dispute, a minor theft.
var happen: TownHappenings
## The manners list (#1274, TownManners; config/manners.json): small deeds answered by who minds them.
var manners: TownManners
## What happened in front of people, and whether anyone spoke to it (#2233, TownMoments).
var moments: TownMoments
## Men talking to each other in your hearing (#1293).
var overheard: Overheard
## The saloon at night as a room (townsfolk step 10, #1157): its mood, the bits, the hush.
var room: SaloonRoom
## The holes you shoot in the saloon's walls, and the room's answer (#1495).
var holes: ShotHoles
## The barkeep's side of a drink (#1292): saloon B's bar, its barkeep at his counter.
var service: BarService
## The dead taken away (#1051): id -> {since (absolute clock hours), seen (anyone saw him down),
## undertaker (fetched to him)}.
var dead_out := {}
var _spoke_at := {}
var _said_n := {}
## A door banged on (PlayerKnock, #1057): the place, who's in it on the book (heard it), who banged
## and where. An act answers it (No Law's carry: the doctor); `knocks` keeps them [frame, place, ids].
signal knocked(place: StringName, inside: Array, by: Node, at: Vector3)
var knocks: Array = []
## Set by an act that answers the knock it's just been told of (`claim_knock`, in its `knocked`
## handler): else the town answers it itself (the doctor's door: FetchHelp.at_door, #1095).
var knock_claimed := false
## The dead laid out where they were left for the night (No Law: Earl in the doctor's front room,
## #1057): id -> {place, at, sheet}. The undertaker takes them from there (`to_undertaker`).
var laid := {}
## No Law's carry (NoLawCarry, #1057): Earl alive after the murder, his body to the doctor's.
var carry_act: Moment
const CARRY := &"no_law_carry"
## Hurt men indoors (saving step 3, #1154): a townsman alive and hurt when he goes in keeps his body on
## the book (id -> {body: HumanBody.save_dict, model, seed, since: absolute clock hours his wounds have
## run to, up: he can stand}). His wounds run on by the clock while he's in (Physiology.pass_time,
## caught up when the clock jumps and when he's brought); he comes out as he went in, hurt. One who
## can't stand stays in (laid up where he went) till he can; one whose wounds kill him in there is dead
## by morning: never brought out, the story told (death.<id>), `died_indoors`.
var kept := {}
signal died_indoors(id: StringName, name: String)
## Below this many hours since his wounds last ran, they aren't run again (each look).
const KEPT_RUN_H := 0.05
## At most this many hours run at once (two days: a second a step).
const KEPT_RUN_MAX_H := 48.0


func _init() -> void:
	name = "Folk"
	roster = FolkRoster.new(self)
	daybook = FolkDayBook.new(self)
	indoors = FolkIndoors.new(self)
	saver = FolkSave.new(self)


func _ready() -> void:
	add_to_group(&"valley_folk")
	add_to_group(&"story_clock")  # (the night's scene: the debug keys' fast clock stops for it, #1985)
	add_to_group(&"knock_doors")  # its places' doors (PlayerKnock)
	add_to_group(&"timed_beats")  # what comes due while you ride (RideThere, #1120)
	add_to_group(&"shout_takers")  # G at the jail's cell: let go (TownLaw, #1433)
	add_to_group(&"claims_use")  # E at a man you've arrested: let go (TownLaw)
	run_seed = int(Engine.get_meta(&"town_seed")) if Engine.has_meta(&"town_seed") else randi() % 1000000
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--town-seed="):
			run_seed = int(a.substr(12))
	fetch = FetchHelp.new(self)
	news = TownNews.new(self)
	if layout == null:
		layout = ValleyLayout.main()
	data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	regard = TownRegard.new(self, data.get("regard", {}))
	stages = BodyStages.new(self)
	barks = TownBarks.new(data.get("barks", {}))
	barks.hearers_of = daybook.hearers_of  # who'd hear a man speak (#1426: nobody hears the same words twice a day)
	law = TownLaw.new(self, data.get("law", {}))
	happen = TownHappenings.new(self, data.get("happen", {}))
	manners = TownManners.new(self, JSON.parse_string(FileAccess.get_file_as_string(MANNERS)))
	overheard = Overheard.new(self, data.get("overheard", {}))
	# What stops an exchange (#1293): a shot, your shout, one of its men saying something else.
	Events.shot_fired.connect(_heard_shot)
	Speech.source(&"quiet", speech_quiet)
	Speech.source(&"shots", speech_shots)
	Speech.source(&"knows", speech_knows)  # (#2078: what a man could know, from the town's news)
	Events.shouted.connect(_heard_shout)
	Events.spoke.connect(_heard_spoke)
	room = SaloonRoom.new(self, data.get("room", {}))
	holes = ShotHoles.new(self, (data.get("room", {}) as Dictionary).get("hole", {}))
	# The run's own town (fault 4): the news' slips and the room's bits by it (0: as they always were).
	news._rng.seed = 1051 + run_seed
	room.rng.seed = 1157 + run_seed
	var u := Time.get_ticks_usec()
	places = Waypoints.new()
	if town:
		town.add_ways(places)
	roster._add_set_places()
	_keep_region()
	build_ms["places"] = (Time.get_ticks_usec() - u) / 1000.0
	u = Time.get_ticks_usec()
	roster._build_set()
	roster._build_seats()
	if props.has("bar"):
		service = BarService.new(self)
		add_child(service)
	build_ms["set"] = (Time.get_ticks_usec() - u) / 1000.0
	roster._build_band()
	cards.hand_done.connect(func(w: String, _p: int, _h: String) -> void:
		if cards.report().get("seats", []).any(func(x: Dictionary) -> bool: return String(x.get("id", "")) == CardGame.YOU):
			_your_hands += 1
		)
	cards.you_did.connect(_on_table_deed)
	# Your cheat (#1483): how the town has you softens a man's answer; the men who caught you lately
	# won't deal you in.
	cards.regard = regard
	cards.refuses = refuses_you
	# The town drunk (#1312): his jibes and answers, and his notes about town.
	if data.has("drunk") and not roster._person(TownDrunk.ID).is_empty():
		drunk = TownDrunk.new(self, data.drunk)
		notes = DrunkNotes.new(self)
		add_child(notes)
	# The direction pass (#1874): the foreman's man, the barkeep closing up, the doctor's word.
	var dd := TownDirection.load_data()
	if not dd.is_empty():
		direction = TownDirection.new(self, dd)
	badge = TownBadge.new(self)
	quirks = TownQuirks.new(self)
	# Day 1's supply run (#1850): the errands, the approaches, the barber's door.
	if FileAccess.file_exists(DayOne.DATA):
		day_one = DayOne.new(self)
		add_child(day_one)
	var mpath := "res://config/moments/%s.json" % MURDER
	if FileAccess.file_exists(mpath):
		_murder_data = JSON.parse_string(FileAccess.get_file_as_string(mpath))
	var bpath := "res://config/moments/%s.json" % BIT
	if FileAccess.file_exists(bpath):
		_bit_data = JSON.parse_string(FileAccess.get_file_as_string(bpath))
	var fpath := "res://config/moments/funeral.json"
	if FileAccess.file_exists(fpath):
		_funeral_data = JSON.parse_string(FileAccess.get_file_as_string(fpath))
	for p: Dictionary in data.people:
		state[StringName(p.id)] = &"out"
	book = TownBook.from_data(data.get("book", {}))
	lights = BookLights.new()
	lights.folk = self
	add_child(lights)
	lights.build(daybook.buildings())
	Events.hours_passed.connect(_on_hours_passed)
	Events.hour_changed.connect(_on_hour)
	Events.deed.connect(_on_damage)
	moments = TownMoments.new(self)
	if data.has("silences"):
		moments.silences = TownSilences.new(self, data.silences)
	moments.start()
	_prebuild.call_deferred()


func _notification(what: int) -> void:
	# Men still waiting are nobody's children: they go with the valley.
	if what == NOTIFICATION_PREDELETE:
		if manners != null and Events.deed.is_connected(manners._on_deed):
			Events.deed.disconnect(manners._on_deed)  # (#1274: the signal kept it, and its folk, alive)
		if happen != null and Events.deed.is_connected(happen._on_deed):
			Events.deed.disconnect(happen._on_deed)  # (#993, as manners')
		if moments != null:
			moments.stop()
		if quirks != null:
			quirks.stop()
		for man: HumanBody in _waiting.values():
			if is_instance_valid(man) and not man.is_inside_tree():
				man.free()
		_waiting.clear()


## Where he'd run from trouble (Reaction's flee): his own door, then the town's open doors, the
## store, the saloon and the hotel (the brief §4, "Doors").
const REFUGES: Array[StringName] = [&"general_store", &"saloon", &"hotel"]


# --- Errands (the town gate's fault 2, #1167) -------------------------------------------------------
## A block with `round`: [{at | in, do, stay: [s, s]}, ...] walks him from leg to leg for the block's
## hours, staying at each `stay` real seconds (picked by his seed, the leg, the visit and the run's
## `run_seed`), so the day street is people going about errands (the store, the doctor's, a word on
## a walk, back to work), not one man on one spot for the hour. Each leg is the block as an `at` or
## an `in`, so he walks it as any block change: out of a door only unseen, in at one, to a spot.
## id -> {"base": the round block's from, "i": his leg, "until": _ran he moves on at (-1: not there
## yet), "since": _ran the leg began, "n": legs walked}.
var _legs := {}
## The run's own seed (the gate's fault 4: the same hour played the same every run): mixed into each
## leg's stay and the barks' timing. Random as the valley loads, unless Engine's meta `town_seed` is
## set (the tests' runner: 0; a bug report's replay: its own) or `--town-seed=N` is given.
var run_seed := 0
## A leg not reached in this long (stuck on the way) is given up for the next.
const LEG_GIVE_UP_S := 180.0
## A leg's stay run out mid-exchange (#1325): he stays up to this long more to finish it.
const EXCHANGE_HOLD_S := 45.0


## Lines said on the next physics frame (`say_soon`): a line is a noise (DeedWatch's speech), and the
## ears that hear it look along a ray, which only the physics frame may (the folk step in _process).
var _to_say: Array = []


func _physics_process(delta: float) -> void:
	if room:
		# (On the physics frame: its bits' lines and sounds go out there, as say_soon's.)
		var t := Prof.start()
		room.step(delta)
		room.tick()
		if service:
			service.step(delta)
		Prof.stop(&"saloon_room", t)
	if manners:
		var tm := Prof.start()
		manners.step(delta)
		Prof.stop(&"manners", tm)
	if overheard:
		overheard.flush(_ran)
	if law:
		law.step(delta)  # the jail (#1433): a bound man at its door goes in
	if happen:
		var th := Prof.start()
		happen.step(delta)  # a dispute, a theft (#993): one check when none's planned or running
		Prof.stop(&"happenings", th)
	if moments:
		var tq := Prof.start()
		moments.step(delta)
		Prof.stop(&"moments", tq)
	if direction:
		direction.step(delta)
	if badge:
		var tw := Prof.start()
		badge.step(delta)
		Prof.stop(&"valley_folk", tw)
	if quirks:
		var tk := Prof.start()
		quirks.step(delta)
		Prof.stop(&"valley_folk", tk)
	if stages:
		var tb := Prof.start()
		stages.step(delta)
		Prof.stop(&"valley_folk", tb)
	# The drunk and his notes (#1312): on the physics frame, as their sight and rays ask.
	if drunk or notes:
		var dt := Prof.start()
		if drunk:
			drunk.step(delta)
		if notes:
			notes.step(delta)
		Prof.stop(&"valley_folk", dt)
	if _to_say.is_empty():
		return
	var list := _to_say
	_to_say = []
	for x: Array in list:
		if is_instance_valid(x[0]):
			Speech.say(x[0], String(x[1]), x[2])


func _process(delta: float) -> void:
	var t := Prof.start()
	daybook._step(delta)
	Prof.stop(&"valley_folk", t)
## Further from his post than this (m, across) is left out, not at his chores.
const AWAY_M := 8.0
var _away_from := {}
## [frame, id, how far he'd been left (m)] each time a man left out was put back or sent again (tests).
var away_fixed: Array = []


## The men an act holds but lends back to the town for its need (#1106: the doctor to a hurt man at
## his door): id -> the act's Callable, called (with the id) as he's lent, to let him go from its scene.
var lends := {}


## Lines each man's said (his gaps' seeds).
var _said_by := {}
## News record id -> when a man last told it you (`talk.news_again_s`: one telling a while, #1184).
var _news_to_you := {}


# --- Men talking to each other (#1184) -------------------------------------------------------------
## The gate's second round: a day street was read-outs, not a town talking (1 to 4 lines in ten
## minutes, all at you). Two calm day men within `chat_m` of each other, you within `hear_m` (talk
## nobody hears isn't picked: its once-a-day stays for when you're by), a man once a `gap_s` (give or
## take `jitter`, by his seed and the run's) and a pair once a `pair_gap_s`: one says a `chat` line
## (TownBarks, by his ctx: his pools, the hour, his spot), the other answers (`chat.reply`) `reply_s`
## on, each turned to the other. Not a man at play (the cards, the band) or asleep: those have theirs.
var _chat_at := {}
var _pair_at := {}
## [when (_ran), man, text]: said when due.
var _later: Array = []


## Game seconds the folk have run (their talk's gaps).
var _ran := 0.0
var _door_places: Array[StringName] = []
const PAST_DOOR := 0.9
## Past the door's own leaf by this (m): in its doorway (#1213).
const PAST_LEAF := 0.35
var _leaf := {}
const LEAF_NEAR := 3.0
## Within this of a door point, damage is that place's (m); its people within `DAMAGE_HEARD_M` hear it.
const DAMAGE_PLACE_M := 8.0
const DAMAGE_HEARD_M := 30.0
## The day's small talk held off this long after (s).
const DAMAGE_QUIET_S := 60.0
## [frame, place, who answered] for each damage a place's own man had his say about (tests).
var damaged: Array = []


# --- Shops (the town gate's fault 3, #1167) --------------------------------------------------------
## Keepers out at their door for a knock: id -> {"shop", "by", "t"}.
var answering := {}
## Keepers on their way from inside to the door (#1230): id -> {"shop", "by", "at": _ran he's there}.
var coming_to_door := {}
const DOOR_BODY_M := 4.5


## Taken in at the doctor's (FetchHelp.at_door, #1095): a hurt man let go of off your shoulder and
## laid in the doctor's front room (`doctor_room`, the doctor's building's own space), alive; a day
## man's day waits (an act's, as it were: the doctor has him). Treating him by his wounds is #1093.
## `taken_in`: id (or the body's name) -> {at, t}.
var taken_in := {}


# --- FolkRoster (folk_roster.gd): its calls, as they were ----------------------------------------------

func lot_point(lot_id: String, a: float, b: float, up := 0.0) -> Vector3:
	return roster.lot_point(lot_id, a, b, up)

static func point_of_lot(l: ValleyLayout, t: ValleyTown, lot_id: String, a: float, b: float, up := 0.0) -> Vector3:
	return FolkRoster.point_of_lot(l, t, lot_id, a, b, up)

func ground(x: float, z: float) -> float:
	return roster.ground(x, z)

func floor_under(x: float, z: float, near_y: float) -> float:
	return roster.floor_under(x, z, near_y)

static func surface_of(t: ValleyTown, x: float, z: float) -> float:
	return FolkRoster.surface_of(t, x, z)

func hall_point(lot_id: String, local: Array, up := 0.0) -> Vector3:
	return roster.hall_point(lot_id, local, up)

func hall_use(lot_id: String, id: String) -> Array:
	return roster.hall_use(lot_id, id)

func top_point(on: String, along: float, off: Array) -> Vector3:
	return roster.top_point(on, along, off)

func spot_point(post: Dictionary) -> Array:
	return roster.spot_point(post)

func spot(at: Variant) -> Dictionary:
	return roster.spot(at)

func spot_of(p: Dictionary) -> Dictionary:
	return roster.spot_of(p)

func post_of(p: Dictionary, block := {}) -> Array:
	return roster.post_of(p, block)

func _person(id: StringName) -> Dictionary:
	return roster._person(id)

func _make(p: Dictionary) -> HumanBody:
	return roster._make(p)

func door(place: StringName, p := {}) -> Vector3:
	return roster.door(place, p)

static func dials_of(p: Dictionary) -> Dictionary:
	return FolkRoster.dials_of(p)

func way_out(p: Dictionary) -> Vector3:
	return roster.way_out(p)

func _prebuild() -> void:
	roster._prebuild()

func _bring(p: Dictionary, walk: bool, from_place := &"") -> HumanBody:
	return roster._bring(p, walk, from_place)

func _chores_for(man: HumanBody, p: Dictionary, sp: Dictionary, doing := &"") -> Array:
	return roster._chores_for(man, p, sp, doing)

func _send_off(id: StringName, walk: bool) -> void:
	roster._send_off(id, walk)

func _gone(id: StringName, cut := false) -> void:
	roster._gone(id, cut)

func take(id: StringName, at: Vector3, faces: Vector3) -> HumanBody:
	return roster.take(id, at, faces)

func seize(id: StringName, at: Vector3, faces: Vector3) -> HumanBody:
	return roster.seize(id, at, faces)

func release(id: StringName) -> void:
	roster.release(id)

func borrow(id: StringName, at: Vector3, faces: Vector3) -> HumanBody:
	return roster.borrow(id, at, faces)

func give_back(id: StringName) -> void:
	roster.give_back(id)

func send_off(id: StringName) -> void:
	roster.send_off(id)

func doctor_where() -> Dictionary:
	return roster.doctor_where()

func call_out(id: StringName, from_inside := false) -> HumanBody:
	return roster.call_out(id, from_inside)

func call_over(id: StringName) -> void:
	roster.call_over(id)

func folk_man(id: StringName) -> HumanBody:
	return roster.folk_man(id)

func report() -> Dictionary:
	return roster.report()


# --- FolkDayBook (folk_day_book.gd): its calls, as they were ----------------------------------------------

func seen(at: Vector3) -> bool:
	return daybook.seen(at)

func seen_man_at(at: Vector3) -> bool:
	return daybook.seen_man_at(at)

static func in_hours(h: float, hours: Array) -> bool:
	return FolkDayBook.in_hours(h, hours)

static func since(h: float, a: float) -> float:
	return FolkDayBook.since(h, a)

func hour() -> float:
	return daybook.hour()

func town_day() -> int:
	return daybook.town_day()

func day_kind(d: int) -> StringName:
	return daybook.day_kind(d)


## The hours a lit window shows ([from, to)): with the calendar's sky (#1832), from `dark_by_sun`[0]
## hours before today's real sunset to [1] after tomorrow's sunrise; else the book's fixed `dark`.
func dark_hours() -> Array:
	var bd: Dictionary = data.get("book", {})
	if not bd.has("dark_by_sun") or _clock == null or not bool(_clock.get(&"calendar_sky")):
		return bd.get("dark", [18.0, 6.0])
	var d := int(_clock.get(&"day"))
	var m: Array = bd.dark_by_sun
	return [Calendar.sun_times(d).y - float(m[0]), Calendar.sun_times(d + 1).x + float(m[1])]

static func blocks_of(p: Dictionary, kind: StringName) -> Array:
	return FolkDayBook.blocks_of(p, kind)

func block_now(p: Dictionary, h: float, kind := &"") -> Dictionary:
	return daybook.block_now(p, h, kind)

static func block_key(b: Dictionary) -> String:
	return FolkDayBook.block_key(b)

func _heard_shot(at: Vector3, _dir: Vector3, _who: Node) -> void:
	_shot_ran = _ran
	daybook._heard_shot(at, _dir, _who)


## When (`_ran`) the town last heard a shot; Speech's `quiet` need (#2056): none for that many seconds.
var _shot_ran := -INF


func speech_quiet(want: Variant, _speaker: Node, _opts: Dictionary) -> bool:
	return _ran - _shot_ran >= float(want)


## Speech's `shots` need (#2230: "Somebody take that iron off him." of two men at their fists): one heard in town within
## that many seconds.
func speech_shots(want: Variant, _speaker: Node, _opts: Dictionary) -> bool:
	return _ran - _shot_ran <= float(want)

## Speech's `knows` (#2078): what he saw, heard or was told, by the town's news. No news (a lab): he knows.
func speech_knows(fact: Variant, speaker: Node, _opts: Dictionary) -> bool:
	if news == null:
		return true
	return news.knows(StringName(Speech._id_of(speaker)), String(fact))

func _heard_shout(who: Node, _kind: StringName) -> void:
	daybook._heard_shout(who, _kind)

func _heard_spoke(who: Node, _text: String) -> void:
	daybook._heard_spoke(who, _text)

func say_soon(man: HumanBody, text: String, opts: Dictionary = {}) -> void:
	daybook.say_soon(man, text, opts)

func _away_step(id: StringName, man: HumanBody, p: Dictionary) -> void:
	daybook._away_step(id, man, p)

func _place(p: Dictionary, b: Dictionary) -> void:
	daybook._place(p, b)

func buildings() -> Array:
	return daybook.buildings()

func set_up_no_law(hour: float) -> void:
	daybook.set_up_no_law(hour)

func room_place() -> StringName:
	return daybook.room_place()

## The story's next beat for the debug keys' fast clock (DayCycle.story_stop_within, #1985).
func story_window(_clock: DayCycle) -> Dictionary:
	return daybook.story_window() if daybook != null else {}


func start_murder(options := {}) -> Moment:
	return daybook.start_murder(options)

func to_undertaker(id: StringName) -> void:
	daybook.to_undertaker(id)

func beats_due(day: int, h: float, hours: float) -> Array:
	return daybook.beats_due(day, h, hours)

func start_funeral(options := {}) -> Moment:
	return daybook.start_funeral(options)

func start_sheriff_dies(options := {}) -> Moment:
	return daybook.start_sheriff_dies(options)

static func _body_at(man: HumanBody) -> Vector3:
	return FolkDayBook._body_at(man)

func _you_see(at: Vector3, m: float) -> bool:
	return daybook._you_see(at, m)

func _abs_hours() -> float:
	return daybook._abs_hours()

func _dead_step(h: float) -> void:
	daybook._dead_step(h)

static func story_holds(cond: Dictionary) -> bool:
	return FolkDayBook.story_holds(cond)

func line_for(set_id: String) -> Array:
	return daybook.line_for(set_id)

func _jit(id: StringName, what: String) -> float:
	return daybook._jit(id, what)

func _talk_step() -> void:
	daybook._talk_step()

func _chat_step() -> void:
	daybook._chat_step()

func _story_on(in_room := false) -> bool:
	return daybook._story_on(in_room)

func bark_ctx(id: StringName, man: HumanBody) -> Dictionary:
	return daybook.bark_ctx(id, man)

func bark_for(brain: CivilianBrain, on: String, extra: Dictionary = {}) -> bool:
	return daybook.bark_for(brain, on, extra)

func room_line(id: StringName, on: String, extra: Dictionary = {}) -> Array:
	return daybook.room_line(id, on, extra)

func news_of_down(pid: StringName, whom: StringName) -> Dictionary:
	return daybook.news_of_down(pid, whom)

func _carry_step() -> void:
	daybook._carry_step()


# --- FolkIndoors (folk_indoors.gd): its calls, as they were ----------------------------------------------

func door_near(at: Vector3, fwd: Vector3, reach: float) -> Dictionary:
	return indoors.door_near(at, fwd, reach)

func no_knock(place: StringName) -> bool:
	return indoors.no_knock(place)

func past_door(place: StringName, at: Vector3) -> bool:
	return indoors.past_door(place, at)

func knock(place: StringName, by: Node, at: Vector3) -> Array:
	return indoors.knock(place, by, at)

func _on_damage(actor: Node, kind: StringName, target: Node, at: Vector3) -> void:
	indoors._on_damage(actor, kind, target, at)

func shop_open(place: StringName) -> bool:
	return indoors.shop_open(place)

func door_walk_s(place: StringName) -> float:
	return indoors.door_walk_s(place)

func claim_knock() -> void:
	indoors.claim_knock()

func take_in(man: HumanBody) -> void:
	indoors.take_in(man)

func lay_out(id: StringName, place: StringName, to := Vector3.INF) -> Node3D:
	return indoors.lay_out(id, place, to)

static func move_body(man: HumanBody, to: Vector3) -> void:
	FolkIndoors.move_body(man, to)

func _can_come_out(id: StringName) -> bool:
	return indoors._can_come_out(id)

func _on_hours_passed(_hours: float, _why: StringName) -> void:
	indoors._on_hours_passed(_hours, _why)
	if happen:
		happen.stand_aside("hours")  # (a sleep or a wait: no happening runs through it, #2038)
	# Slept or waited past No Law's murder (#1527): its night's over, what it held let go.
	if murder is NoLawMurder and is_instance_valid(murder) and murder.done:
		(murder as NoLawMurder).night_over()


## The clock on an hour (its own pace, a sleep's or a jump's): No Law's murder done and its night over
## by its `night_over` hours (#1527: dawn on), what it held let go.
func _on_hour(h: int) -> void:
	if murder is NoLawMurder and is_instance_valid(murder) and murder.done:
		var no: Array = _murder_data.get("night_over", [5.0, 18.0])
		if TownBarks.in_hours(float(h), float(no[0]), float(no[1])):
			(murder as NoLawMurder).night_over()


# --- TownLaw's doors (the shout takers' and E's groups) ---------------------------------------------------

func shout_words(p: Node) -> String:
	var w := happen.shout_words(p as Node3D) if happen else ""  # (#993: a dispute by, a thief: before the jail's)
	if w != "":
		return w
	return law.shout_words(p as Node3D) if law else ""

func shouted(p: Node) -> void:
	if happen and happen.shout_words(p as Node3D) != "" and happen.shouted(p as Node3D):
		return
	if law:
		law.shouted(p as Node3D)

func claims_use(p: Node) -> bool:
	return law != null and law.claims_use(p as Player) or manners != null and manners.held_up(p as Player) != null


# --- FolkSave (folk_save.gd): its calls, as they were ----------------------------------------------

func save_dict() -> Dictionary:
	return saver.save_dict()

func load_dict(d: Dictionary) -> void:
	saver.load_dict(d)

func load_laid(d: Dictionary) -> void:
	saver.load_laid(d)


## A render's region (#1615, ValleyRegion; never in the game): only the men whose day takes them
## somewhere in it (his home, a door his day goes in at, a spot he stands or sits at); the rest aren't
## made. A spot in saloon B's set (a chair, the bar) is the set's hall's.
func _keep_region() -> void:
	if not ValleyRegion.on or ValleyRegion.all_men:  # (`--region-men=all`: a film's moment takes the town's men)
		return
	var kept: Array = []
	var left: PackedStringArray = []
	for p: Dictionary in data.people:
		if _in_region(p) or ValleyRegion.men.has(String(p.id)):
			kept.append(p)
		else:
			left.append(String(p.id))
	data.people = kept
	print("ValleyFolk: %d men in the region, %d left out (%s)" % [kept.size(), left.size(), ", ".join(left)])


func _in_region(p: Dictionary) -> bool:
	var doors: Array = [FolkRoster.home_of(p)]
	var spots: Array = [p.post] if p.has("post") else []
	var d: Variant = p.get("day", [])
	for bl: Variant in ((d as Dictionary).values() if d is Dictionary else [d]):
		for b: Dictionary in bl:
			for leg: Dictionary in (b.get("round", [b]) as Array):
				if leg.has("in"):
					doors.append(StringName(String(leg.in)))
				if leg.has("at"):
					spots.append(roster.spot(leg.at))
	for place: StringName in doors:
		if place != &"" and places.has(place) and ValleyRegion.has3(places.at(place), 10.0):
			return true
	var set_hall := String((data.get("set", {}) as Dictionary).get("hall", ""))
	for sp: Dictionary in spots:
		var lot := String(sp.get("hall", sp.get("lot", set_hall)))
		var at: Variant = ValleyRegion.where(lot, layout)
		if at != null and ValleyRegion.has(at, 15.0):
			return true
	return false
