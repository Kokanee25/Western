class_name TownNews
extends RefCounted
## The town's news (townsfolk step 7, #1051; docs/briefs/townsfolk.md §5 "The town's news"; DESIGN
## §9's memory: an event stored once, each person storing how he knows it).
##
## - **One record an event** (`records`): what (shots, a shooting, a killing, a man down), who did
##   it, to whom, who fired first, where, when, how many shots, how big. The record is the truth,
##   from Events (a gunshot's noise and its maker, `deed` hit and kill, a man falling or dying near
##   it). Nobody reads it: it's what the versions are versions *of*, and what the tests hold them to.
## - **Each person holds a version** (`versions`: person id -> record id -> version), and how he got
##   it: `saw`, `heard` (it happen) or `told` (by whom). A version is the record's slots as *he* has
##   them: who (only if he saw him fire), whom (only if he saw the man down, or was told), first (the
##   first shot he *saw* fired, by whom), shots (the ones he heard), down, dead, where (the nearest
##   door to his guess, FetchHelp.place_name). Only his CivilianBrain fills them, from Senses
##   (`heard`, `saw_down`): what he didn't sense stays empty. This is where the perception lab's leaks
##   are shut out.
## - **Telling** (`step`): two calm men within `TALK_M` of each other, one with news the other
##   lacks, pass the biggest piece: they turn to each other, it takes 6-10 s, and the hearer's version
##   is the teller's with, by seed, one chance in three of one slot dropped or swapped for a likely
##   wrong one ("Earl drew first"; "three shots, or two"). Two on the book in the same house (the
##   storekeeper and his wife at supper) tell each other once a clock hour, no bodies. The runner
##   hands his over on arrival (FetchHelp.arrived -> `hand_over`).
## - **Overnight** (`overnight`, at the town's day turn): anything a holder has at size 0.5 or more
##   reaches everyone in town as `told` (by one who held it, the same chance of a slot gone wrong);
##   what's smaller and only told fades. What nobody sensed stays unknown.
## - **The next day** from it: StoryState `news.yesterday` (the biggest thing the town holds of the
##   day before: "killing", "shooting"), which the calendar's `uneasy` kind reads (ValleyFolk.day_kind);
##   `news.harlan`, what the town makes of him if he did it, by the versions ("stopped_a_killer",
##   "shot_a_man", "split"), for the regard of step 9; `news.dead.<id>`, who the town says did it.
## - **Story events** (an act's man fired: No Law's murder) travel the same way but are the
##   script's to speak (`morning.versions`) and don't set the day's kind: the news never contradicts
##   the story's own lines.
##
## ValleyFolk owns one (`folk.news`) and gives it to every man it brings (`CivilianBrain.news`); a
## test can make one with no folk (`town` the ids in town).

## A shot this long (s) and this near (m) after the record's last one is the same event.
const SAME_S := 15.0
const SAME_M := 30.0
## A man shot and still on his feet (#2279: only a man who went down was news): a townsman's ball is seen by any
## townsman within this (m) who has him in sight, and known to the man himself (a version's `hit`, a `shooting` as one
## down is). An act's man, or one no townsman knows, isn't (`_a_townsman`): a mission's gunfight is as it was. The same
## man shot again this long after (s), or another day, is another shooting: he's still about to be.
const HIT_SEEN_M := 40.0
const HIT_AGAIN_S := 600.0
## A heard shot is matched to a record shot within this long before (s): the sound's travel, Senses'.
const HEARD_S := 5.0
## Telling: this near (m), it takes this long (s), one chance in this of a slot gone wrong.
const TALK_M := 3.0
const TALK_S := Vector2(6.0, 10.0)
## A teller tells one item, then this long before he begins another (s; #1426: the miner recited four
## items in sixteen seconds).
const TELL_GAP_S := 45.0
const WRONG := 1.0 / 3.0
## A man lying where he fell is found by a townsman this near who sees him (m).
const FOUND_M := 25.0
## Looked over for talk every (s).
const LOOK_EVERY := 1.0
## Overnight, this big and more reaches everyone; less, and only told, it fades.
const OVERNIGHT := 0.5
## The size of a version by what it holds.
## Small happenings the whole town has by morning (#2279): an evening with strangers in the saloon.
const WHOLE_TOWN := [&"strangers_beaten", &"strangers_watched", &"strangers_ran", &"strangers_laughed", &"strangers_out", &"strangers_jailed",
		&"strangers_beat", &"strangers_till", &"strangers_purse", &"strangers_guns", &"strangers_fight", &"strangers_back",
		&"strangers_broke", &"strangers_took", &"strangers_let_take", &"strangers_handed", &"strangers_held", &"strangers_tried", &"strangers_jail_fight", &"strangers_let_go"]
## A stranger who had a gun on somebody (#2286): cause for the deputy's own.
const GUN_ON := [&"strangers_gun_on", &"strangers_till", &"strangers_purse", &"strangers_guns", &"strangers_took", &"strangers_jail_fight"]
const SIZES := {&"killing": 1.0, &"shooting": 0.7, &"down": 0.4, &"cheat": 0.35, &"shots": 0.3, &"hole": 0.3, &"rough": 0.2, &"cards": 0.15, &"bar": 0.15, &"night": 0.3, &"law": 0.35, &"fight": 0.2, &"happen": 0.25, &"beaten": 0.5,
		&"strike": 0.35, &"flood": 0.3, &"storm": 0.25, &"dust": 0.25}  # (the weather's, `weather`)
## The bar (#1292, BarService): a round Harlan stood the house, Harlan drunk, the deputy drinking on duty; a
## record of its own like the table's (`rough` true, never merged with shots, told after `ROUGH_TELL_S`),
## `bar` the verb. Held by the men the bar names and those who saw it.
## The manners list's (#1274, TownManners: a row's `news`): Earl's chair sat in, his empty chair, mud tracked
## in, the room's furniture broken; held by the man who minded it and those who saw Harlan.
const BAR_NEWS := [&"round", &"drunk", &"deputy", &"jibe", &"stood_sarge", &"jailed_sarge", &"jailed_drunk",
		&"earls_chair", &"empty_chair", &"tracked", &"wreck"]
## The card table (#1279, CardGame.you_did by ValleyFolk): what's news of it, a record of its own like a
## shove's (`rough` true, so never merged with shots, and not told till `ROUGH_TELL_S` after), `cards` the
## verb: a pot Harlan took, his bluff shown up (small, `cards`), a cheat he called true or false (`cheat`:
## `whom` the man called). Held by the table's men and those who saw it. #1483, Harlan's own cheat seen
## (`cheated`, kind `cheat`: `whom` the man who caught him): held only by the men who saw it, unless it
## was called out loud (`loud`): then the table and whoever sees Harlan too.
const TABLE_NEWS := [&"won_pot", &"bluff_called", &"cheat_true", &"cheat_false", &"cheated"]
## No Law's night (#1284, NoLawMurder._answered): what Harlan did while Cody came for Earl: warned him
## (`warned_earl`), went for Cody bare-handed (`grabbed_cody`), threw a glass at him (`threw_at_cody`), or
## sat still through it (`sat_still`). A record of its own like the bar's (`rough` true, never merged with
## the shot, told after `ROUGH_TELL_S`), `night` the verb. Held by the room's men the scene names.
const NIGHT_NEWS := [&"warned_earl", &"grabbed_cody", &"threw_at_cody", &"sat_still"]
## Rough handling (#1272, DESIGN §2 pillar 6: every verb leaves a mark): a shove or a kick by Harlan is a
## record of its own (`what` rough, `rough` true), held by the man it was done to and those who saw it
## (their Senses, within `ROUGH_SEEN_M`); small news, told on and said to his face, faded overnight when
## only told. Never merged with shots (`_record_near`, `_record_heard`, `_record_of` skip it).
const ROUGH := [&"shove", &"kick", &"kick_down"]
## The law's verbs (#1433, TownLaw): a record `law` (the verb: `arrest`), told on; one the town holds `grave`
## (the man arrested the shooter of a man) this big, so it reaches the whole town overnight.
const LAW_GRAVE := 0.6
## A townsmen's fight (#1433 merge 4, the crime the deputy's to answer): a shove or a kick by one townsman at
## another is a record of its own (`rough` true, `fight` true, who the man who did it, whom the man it was
## done to; again within `SAME_S` between the same two, the same record), held by both and by each townsman
## who saw either within `ROUGH_SEEN_M`. Small news, as a shove's.
const ROUGH_SEEN_M := 20.0
## Not told on, nor said to his face, till this long after (s): at once, every man who saw it told the man
## beside him in the same breath, with Harlan stood there (#1272's bench). The look and the word at it are
## CivilianBrain's; the talk is for after.
const ROUGH_TELL_S := 30.0
## A hole Harlan shot in a wall (#1495, ShotHoles): a record of its own (`hole` true, `rough` true: never merged
## with the shots, told after `ROUGH_TELL_S`), `holes` how many, `n` the wall's outward normal; again within
## `SAME_S` and `HOLE_SAME_M`, the same record. Held by the men who saw him fire (`saw`) and those who later
## see the hole (`found`: who, at whom and when unknown, till he makes them up, `guess`). Its wrong slots
## when told: who fired, at whom, which night (`day`).
const HOLE_SAME_M := 3.0
## A hole's night not known (a found version's `day`): days are counted from 1, and a made-up night can fall before it.
const NO_DAY := -999
## A man hit or kicked by Harlan after the fight had gone out of him (#2231, TownNews.beaten: TryBrawl's fists, a boot at
## a man who's down): a record of its own (`rough` true, `beaten` true), held as a shove's is, and big enough to be all
## over town by morning; again within `SAME_S` to the same man, the same record.
## The player in the records.
const HARLAN := &"harlan"

var folk: ValleyFolk
## Without folk: the ids of everyone in town (who the overnight news reaches), and the story's men.
var town: Array[StringName] = []
var story_men: Array[StringName] = []
## Every record: {id, what, who, whom, first, at, where, day, hour, frame, last_frame, shots, story}.
var records: Array[Dictionary] = []
## person id -> {record id -> {how, by, who, whom, first, shots, down, dead, where, frame, wrong}}.
var versions := {}
## The talks under way: {a (teller brain), b (hearer brain), rec, t}.
var talks: Array[Dictionary] = []
## pid -> when he last began telling an item (`_now`).
var _began := {}
## What happened, in order (the tests', the bridge's): [frame, what, who, record id].
var trail: Array = []
## The town's brains (joined as they're brought).
var brains: Array[CivilianBrain] = []

var _rng := RandomNumberGenerator.new()
var _look := 0.0
var _hour_told := -1
var _said := {}
var _heard: Array = []


func _init(f: ValleyFolk = null) -> void:
	folk = f
	_rng.seed = 1051
	Events.noise.connect(_on_noise)
	Events.deed.connect(_on_deed)
	Events.person_died.connect(_on_died)
	# (a method, not a lambda: a lambda on a RefCounted holds it, and Events kept every reload's news
	# alive and hearing; #1584)
	Events.person_fell.connect(_on_person_fell)



func _on_person_fell(p: Node, conscious: bool) -> void:
	_on_fell(p, conscious)

## A man brought into the world: his brain hands in what he senses.
func join(brain: CivilianBrain) -> void:
	if not brains.has(brain):
		brains.append(brain)
	brain.news = self


static func id_of(n: Node) -> StringName:
	if n is Player:
		return HARLAN
	if n is HumanBody:
		return (n as HumanBody).person_id
	return &""


# --- The truth (records) ---------------------------------------------------------------------------

func _on_noise(at: Vector3, _loud: float, kind: StringName, source: Node) -> void:
	if kind != &"gunshot":
		return
	var r := _record_near(at, SAME_S)
	var who := id_of(source) if source != null and is_instance_valid(source) else &""
	if r.is_empty():
		r = _new_record(&"shots", at)
		r.first = who
	r.shots += 1
	r.last_frame = Engine.get_physics_frames()
	if r.who == &"" and who != &"":
		r.who = who
	if who != &"" and _is_story(who):
		r.story = true


func _on_deed(actor: Node, kind: StringName, target: Node, at: Vector3) -> void:
	if kind in ROUGH and is_fight(actor, kind, target):
		fight(actor as HumanBody, target as HumanBody, at)
		return
	if kind in ROUGH and actor is Player and target is HumanBody and not SceneHold.answers_for(kind, target):
		_rough(actor as Node3D, target as HumanBody, at)
		if kind == &"kick_down":
			beaten(actor as Node3D, target as HumanBody, at)
		return
	if not kind in [&"hit", &"kill"] or not target is HumanBody:
		return
	var whom := id_of(target)
	var ours := _a_townsman(whom)
	var r := _record_of(whom)
	if ours and not r.is_empty() and r.what != &"killing" and (int(r.day) != _day() \
			or float(Engine.get_physics_frames() - int(r.last_frame)) / Engine.physics_ticks_per_second > HIT_AGAIN_S):
		r = {}  # (shot some other day, and about again since)
	var beside := {}
	if r.is_empty():
		r = _record_near(at, SAME_S)
		if ours and r.is_empty() and actor is Node3D and is_instance_valid(actor):
			r = _record_near((actor as Node3D).global_position, SAME_S)  # (hit from further off than SAME_M: that shot's record, not a second)
		if ours and not r.is_empty() and r.whom != &"" and r.whom != whom:
			beside = r  # (a second townsman hit in the same fight: his own record, who fired first as it was)
			r = {}
	if r.is_empty():
		r = _new_record(&"shooting", at)
		if not beside.is_empty():
			r.first = beside.first
	if r.whom == &"":
		r.whom = whom
		r.body = target
	var who := id_of(actor) if actor != null and is_instance_valid(actor) else &""
	if r.who == &"" or (kind == &"kill" and who != &""):
		r.who = who if who != &"" else r.who
	if r.first == &"":
		r.first = r.who
	if who != &"" and _is_story(who):
		r.story = true
	if kind == &"kill":
		r.what = &"killing"
	elif r.what in [&"shots", &"down"]:
		r.what = &"shooting"
	if ours and kind == &"hit" and not SceneHold.answers_for(kind, target):
		_saw_hit(r, target as HumanBody, actor, beside)


## A man of the town's own, not a scene's just now: his being shot is news on his feet or off them.
func _a_townsman(id: StringName) -> bool:
	if id == &"" or id == HARLAN or _is_story(id):
		return false
	return folk == null or TownStrangers.is_one(id) or (not folk._person(id).is_empty() and folk.state.get(id) != &"act")


## `man` took a ball: he knows it, and so does each townsman who has him in sight. Who fired it only if he saw him
## fire (`_heard_now`) or has him in sight as it lands. `beside`: the fight's other record, what he knows of who
## fired first in it.
func _saw_hit(r: Dictionary, man: HumanBody, by: Node, beside: Dictionary) -> void:
	_take_heard()  # (the shot itself, before the ball)
	for b: CivilianBrain in brains:
		if not is_instance_valid(b) or b.body == null or not b.body.physiology.is_conscious() or b.senses == null:
			continue
		if b.body != man and (b.body.global_position.distance_to(man.global_position) > HIT_SEEN_M or not b.senses.sees(man)):
			continue
		var pid := b.body.person_id
		var v := _version(pid, r, &"saw")
		v.how = &"saw"
		v.whom = r.whom
		v["hit"] = true
		var was := version_of(pid, int(beside.id)) if not beside.is_empty() else {}
		if v.first == &"" and not was.is_empty():
			v.first = was.first
		if v.who == &"" and by is Node3D and is_instance_valid(by) and by != b.body and b.senses.sees(by):
			v.who = id_of(by)
		if v.where == "":
			v.where = _place(man.global_position)


## A version with a man shot in it: down by it, or seen to take the ball.
static func has_shot(v: Dictionary) -> bool:
	return bool(v.get("down", false)) or bool(v.get("hit", false))


## Harlan did `verb` at the card table (#1279): a record if it's news (TABLE_NEWS), a version for each
## man at the table (`info.men`) and each townsman who saw him do it.
func table(verb: StringName, info: Dictionary, at: Vector3) -> void:
	if not verb in TABLE_NEWS:
		return
	var accused := info.get("accused", info.get("by")) as HumanBody
	var r := _new_record(&"rough", at)
	r["rough"] = true
	r["cards"] = verb
	r.who = HARLAN
	r.whom = id_of(accused) if accused != null else &""
	var men: Array = info.get("men", [])
	if verb == &"won_pot":
		# The pot's own facts (#1529): whom it came off (the men sat at it, alive to lose it) and whether
		# it cleaned the table out; the wording a teller picks must fit them (TownScript `need`).
		r["off"] = men.filter(func(m: Variant) -> bool: return m is HumanBody and is_instance_valid(m)) \
				.map(func(m: HumanBody) -> String: return String(m.person_id))
		r["cleaned"] = bool(info.get("cleaned", false))
	# Your cheat (#1483): only the men who saw it, unless it was called out loud for the table and the room.
	var quiet := verb == &"cheated" and not bool(info.get("loud", false))
	if verb == &"cheated" and not quiet:
		men = men + info.get("table", [])
	var harlan: Node3D = null
	if folk != null and folk.is_inside_tree():
		harlan = folk.get_tree().get_first_node_in_group(&"player") as Node3D
	for b: CivilianBrain in brains:
		if not is_instance_valid(b) or b.body == null or not b.body.physiology.is_conscious():
			continue
		if not men.has(b.body) and (quiet or harlan == null or b.body.global_position.distance_to(at) > ROUGH_SEEN_M \
				or b.senses == null or not b.senses.sees(harlan)):
			continue
		var v := _version(b.body.person_id, r, &"saw")
		v["rough"] = true
		v["cards"] = verb
		v.who = HARLAN
		v.whom = r.whom
		if r.has("off"):
			v["off"] = r.off
			v["cleaned"] = r.cleaned
		if v.where == "":
			v.where = _place(at)


## The bar's news (#1292): `men` hold it, and every man who sees Harlan within `ROUGH_SEEN_M`.
func bar(verb: StringName, men: Array, at: Vector3, whom := &"") -> void:
	if not verb in BAR_NEWS:
		return
	var r := _new_record(&"rough", at)
	r["rough"] = true
	r["bar"] = verb
	r.who = HARLAN
	r.whom = whom  # (the drunk tank's man, #1433; else none)
	var harlan: Node3D = null
	if folk != null and folk.is_inside_tree():
		harlan = folk.get_tree().get_first_node_in_group(&"player") as Node3D
	for b: CivilianBrain in brains:
		if not is_instance_valid(b) or b.body == null or not b.body.physiology.is_conscious():
			continue
		if not men.has(b.body) and (harlan == null or b.body.global_position.distance_to(at) > ROUGH_SEEN_M \
				or b.senses == null or not b.senses.sees(harlan)):
			continue
		var v := _version(b.body.person_id, r, &"saw")
		v["rough"] = true
		v["bar"] = verb
		v.who = HARLAN
		v.whom = whom
		if v.where == "":
			v.where = _place(at)


## No Law's night (#1284): `men` (the room's) hold what Harlan did.
func night(verb: StringName, men: Array, at: Vector3) -> void:
	if not verb in NIGHT_NEWS:
		return
	var r := _new_record(&"rough", at)
	r["rough"] = true
	r["night"] = verb
	r.who = HARLAN
	for b: CivilianBrain in brains:
		if not is_instance_valid(b) or b.body == null or not b.body.physiology.is_conscious() or not men.has(b.body):
			continue
		var v := _version(b.body.person_id, r, &"saw")
		v["rough"] = true
		v["night"] = verb
		v.who = HARLAN
		if v.where == "":
			v.where = _place(at)


## The law's verbs (#1433, TownLaw): Harlan did `verb` (`arrest`) to `man` at `at`; a record `law`, held
## by the man and each townsman who saw Harlan within `ROUGH_SEEN_M`. `info.grave`: the town holds him
## the shooter of a man (LAW_GRAVE: it spreads overnight). Bodiless men (the lab's tokens) the same.
## Merge 2: `jailed`, `let_go` too; `man` null (a townsman kept out of the world) with `info.whom` his id.
func law(verb: StringName, man: HumanBody, harlan: Node3D, at: Vector3, info: Dictionary = {}) -> Dictionary:
	var whom: StringName = StringName(info.get("whom", id_of(man)))
	var r := _new_record(&"rough", at)
	r["rough"] = true
	r["law"] = verb
	r["grave"] = bool(info.get("grave", false))
	r.who = HARLAN
	r.whom = whom
	for b: CivilianBrain in brains:
		if not is_instance_valid(b) or b.body == null or not b.body.physiology.is_conscious():
			continue
		var him := b.body == man
		if not him and (harlan == null or b.body.global_position.distance_to(at) > ROUGH_SEEN_M or b.senses == null \
				or not b.senses.sees(harlan)):
			continue
		var v := _version(b.body.person_id, r, &"saw")
		v.how = &"saw"
		v["rough"] = true
		v["law"] = verb
		v["grave"] = r.grave
		v.who = HARLAN
		v.whom = whom
		if v.where == "":
			v.where = _place(at)
	if man == null and whom != &"" and versions.get(whom, {}).get(int(r.id), {}).is_empty():
		# The man himself, out of the world (a townsman let go off the jail's book): he holds it.
		var v := _version(whom, r, &"saw")
		v.how = &"saw"
		v["rough"] = true
		v["law"] = verb
		v["grave"] = r.grave
		v.who = HARLAN
		v.whom = whom
		v.where = _place(at)
	return r


## Does anybody in town hold `id` the man who shot somebody (a version with him firing and a man down)?
## A rough deed of one townsman at another (not Harlan's, not a scene's, not an act's man): a fight.
func is_fight(actor: Node, kind: StringName, target: Node) -> bool:
	if not kind in ROUGH or actor is Player or not actor is HumanBody or not target is HumanBody or actor == target:
		return false
	var a := id_of(actor)
	var b := id_of(target)
	if folk == null or a == &"" or b == &"" or not [a, b].all(func(id: StringName) -> bool: return TownStrangers.is_one(id) or not folk._person(id).is_empty()):
		return false
	return not SceneHold.answers_for(kind, target) and not _is_story(a) and not _is_story(b)


## Townsman `man` shoved or kicked townsman `whom` (#1433 merge 4): the fight's record (the same one between
## the same two within `SAME_S`), a version for both and for each townsman who saw either. Returns it.
func fight(man: HumanBody, whom: HumanBody, at: Vector3) -> Dictionary:
	var a := id_of(man)
	var b := id_of(whom)
	var r := fight_of(a, b)
	if r.is_empty():
		r = _new_record(&"rough", at)
		r["rough"] = true
		r["fight"] = true
		r.who = a
		r.whom = b
	r.last_frame = Engine.get_physics_frames()
	for br: CivilianBrain in brains:
		if not is_instance_valid(br) or br.body == null or not br.body.physiology.is_conscious():
			continue
		var in_it := br.body == man or br.body == whom
		if not in_it and (br.body.global_position.distance_to(at) > ROUGH_SEEN_M or br.senses == null \
				or not (br.senses.sees(man) or br.senses.sees(whom))):
			continue
		var v := _version(br.body.person_id, r, &"saw")
		v.how = &"saw"
		v["rough"] = true
		v["fight"] = true
		v.who = r.who
		v.whom = r.whom
		if v.where == "":
			v.where = _place(at)
	return r


## The fight between `a` and `b` (either way round) still going (its last blow within `SAME_S`), or {}.
func fight_of(a: StringName, b: StringName) -> Dictionary:
	var now := Engine.get_physics_frames()
	for i in range(records.size() - 1, -1, -1):
		var x: Dictionary = records[i]
		if not x.get("fight", false) or float(now - int(x.last_frame)) / Engine.physics_ticks_per_second >= SAME_S:
			continue
		if (x.who == a and x.whom == b) or (x.who == b and x.whom == a):
			return x
	return {}


## A small happening (#993, TownHappenings): `verb` (`quarrel`, `settled`, `cowed`, `theft`) by townsman `man`
## (who) to or with `whom`, `over` what ("a debt", "his purse"). Held by each of `in_it` (the men in it, an owner
## who saw), and by each townsman who saw one of `seen_of` within ROUGH_SEEN_M (the thief: who saw him at it).
## `harlan` set: he stepped in (`harlan` true in each version; to his face, `.you`). Small, told on (`happen`
## 0.25): those who saw it keep it the next day, the told fade (as a fight). Bodiless men (the lab's) the same.
func happen(verb: StringName, man: HumanBody, whom: HumanBody, at: Vector3, over: String, in_it: Array, seen_of: Array,
		harlan: Node3D = null) -> Dictionary:
	var r := _new_record(&"rough", at)
	r["rough"] = true
	r["happen"] = verb
	r["over"] = over
	r["harlan"] = harlan != null
	r.who = id_of(man)
	r.whom = id_of(whom)
	for br: CivilianBrain in brains:
		if not is_instance_valid(br) or br.body == null or not br.body.physiology.is_conscious():
			continue
		if not in_it.has(br.body):
			if br.body.global_position.distance_to(at) > ROUGH_SEEN_M or br.senses == null:
				continue
			if not seen_of.any(func(n: Node) -> bool: return n != null and is_instance_valid(n) and n != br.body and br.senses.sees(n)):
				continue
		_happen_version(br.body.person_id, r, r.who)
	return r


## `pid` holds the happening `rid` with `who` its doer (&"": he never saw who, a theft found out later).
func happen_to(pid: StringName, rid: int, who: StringName) -> Dictionary:
	var r := record(rid)
	if r.is_empty() or pid == &"":
		return {}
	return _happen_version(pid, r, who)


func _happen_version(pid: StringName, r: Dictionary, who: StringName) -> Dictionary:
	var v := _version(pid, r, &"saw")
	v.how = &"saw"
	v["rough"] = true
	v["happen"] = r.happen
	v["over"] = r.over
	v["harlan"] = r.harlan
	v.who = who
	v.whom = r.whom
	if v.where == "":
		v.where = _place(r.at as Vector3)
	return v


## Weather (`try weather`, #1825; WeatherTown): `verb` (`storm`, `dust`, `flood`, `strike`), `over` what was hit. A
## record of its own like a happening's; who holds it, and whether he was out in it, by `weather_to`. Its id.
## `day` and `hour`: when it was, for one the clock jumped over (slept through); else now.
func weather(verb: StringName, at: Vector3, over := "", day := -1, hour := -1.0) -> int:
	var r := _new_record(&"rough", at)
	if day >= 0:
		r["day"] = day
		r["hour"] = hour
	r["rough"] = true
	r["weather"] = verb
	r["over"] = over
	return int(r.id)


func weather_to(pid: StringName, rid: int, out: bool) -> void:
	var r := record(rid)
	if r.is_empty() or pid == &"":
		return
	var v := _version(pid, r, &"saw")
	v.how = &"saw"
	v["rough"] = true
	v["weather"] = r.weather
	v["over"] = r.over
	v["out"] = out
	v["day"] = r.day
	v["hour"] = r.hour
	if r.weather == &"strike":
		v.where = r.where if String(r.where) != "" else "town"


func held_shooter(id: StringName) -> bool:
	if id == &"":
		return false
	for pid: StringName in versions:
		for rid: int in (versions[pid] as Dictionary):
			var v := version_of(pid, rid)
			if v.who == id and has_shot(v) and not v.get("rough", false):
				return true
	return false


## Harlan shoved or kicked `man`: one record (again within `SAME_S`, the same one), a version for him
## and for each townsman who saw Harlan do it.
func _rough(harlan: Node3D, man: HumanBody, at: Vector3) -> void:
	var whom := id_of(man)
	var r := {}
	var now := Engine.get_physics_frames()
	for i in range(records.size() - 1, -1, -1):
		var x: Dictionary = records[i]
		if x.get("rough", false) and x.whom == whom and float(now - int(x.last_frame)) / Engine.physics_ticks_per_second < SAME_S:
			r = x
			break
	if r.is_empty():
		r = _new_record(&"rough", at)
		r["rough"] = true
		r.who = HARLAN
		r.whom = whom
	r.last_frame = now
	for b: CivilianBrain in brains:
		if not is_instance_valid(b) or b.body == null or not b.body.physiology.is_conscious():
			continue
		var him := b.body == man
		if not him and (b.body.global_position.distance_to(at) > ROUGH_SEEN_M or b.senses == null or not b.senses.sees(harlan)):
			continue
		var v := _version(b.body.person_id, r, &"saw")
		v.how = &"saw"
		v["rough"] = true
		v.who = HARLAN
		v.whom = whom
		if v.where == "":
			v.where = _place(at)


## Harlan went on at `man` when there was no fight left in him (#2231): the record, a version for the man himself and
## for each townsman who saw Harlan. Not a scene's man, nor an act's.
func beaten(harlan: Node3D, man: HumanBody, at: Vector3) -> Dictionary:
	var whom := id_of(man)
	if whom == &"" or not man.physiology.alive or _is_story(whom) or SceneHold.answers_for(&"hit", man):
		return {}
	var now := Engine.get_physics_frames()
	var r := {}
	for i in range(records.size() - 1, -1, -1):
		var x: Dictionary = records[i]
		if x.get("beaten", false) and x.whom == whom and float(now - int(x.last_frame)) / Engine.physics_ticks_per_second < SAME_S:
			r = x
			break
	if r.is_empty():
		r = _new_record(&"rough", at)
		r["rough"] = true
		r["beaten"] = true
		r.who = HARLAN
		r.whom = whom
	r.last_frame = now
	for b: CivilianBrain in brains:
		if not is_instance_valid(b) or b.body == null or not b.body.physiology.is_conscious():
			continue
		if b.body != man and (b.body.global_position.distance_to(at) > ROUGH_SEEN_M or b.senses == null or not b.senses.sees(harlan)):
			continue
		var v := _version(b.body.person_id, r, &"saw")
		v.how = &"saw"
		v["rough"] = true
		v["beaten"] = true
		v.who = HARLAN
		v.whom = whom
		if v.where == "":
			v.where = _place(at)
	return r


## Harlan's ball in a wall at `at` (#1495, ShotHoles): the hole's record (`n` the wall's outward normal,
## `whom` the man it was fired at, if any), and a `saw` version for each townsman who saw him fire, within
## `ROUGH_SEEN_M` (his Senses: the shot's sound alone tells him nothing of where it went).
func hole(harlan: Node3D, at: Vector3, n: Vector3, whom := &"", member := &"") -> Dictionary:
	var r := {}
	var now := Engine.get_physics_frames()
	for i in range(records.size() - 1, -1, -1):
		var x: Dictionary = records[i]
		if x.get("hole", false) and (x.at as Vector3).distance_to(at) <= HOLE_SAME_M \
				and float(now - int(x.last_frame)) / Engine.physics_ticks_per_second < SAME_S:
			r = x
			break
	if r.is_empty():
		r = _new_record(&"rough", at)
		r["rough"] = true
		r["hole"] = true
		r["holes"] = 0
		r["n"] = n
		r["member"] = String(member)
		r.who = HARLAN
		r.whom = whom
	r.holes = int(r.holes) + 1
	r.last_frame = now
	if r.whom == &"" and whom != &"":
		r.whom = whom
	for b: CivilianBrain in brains:
		if not is_instance_valid(b) or b.body == null or not b.body.physiology.is_conscious() or harlan == null:
			continue
		if b.body.global_position.distance_to(harlan.global_position) > ROUGH_SEEN_M or b.senses == null or not b.senses.sees(harlan):
			continue
		var v := _version(b.body.person_id, r, &"saw")
		v.how = &"saw"
		v["hole"] = true
		v["day"] = int(r.day)
		v.who = HARLAN
		v.whom = r.whom
		v.shots = int(r.holes)
		if v.where == "":
			v.where = _place(at)
	return r


## `pid` sees the hole of record `rid` (#1495) and holds nothing of it yet: a `found` version, nothing in it
## but the hole and where (who, at whom and which night are for him to make up, `guess`).
func found_hole(pid: StringName, rid: int) -> Dictionary:
	var r := record(rid)
	if r.is_empty() or not r.get("hole", false) or not version_of(pid, rid).is_empty():
		return {}
	var v := _version(pid, r, &"found")
	v["hole"] = true
	v["day"] = NO_DAY
	v.where = String(r.where)
	return v


## The holes' records (#1495).
func holes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: Dictionary in records:
		if r.get("hole", false):
			out.append(r)
	return out


## What `pid` hasn't of his hole's story he makes up (#1495: a regular telling it), by his seed and `rid`:
## who (a man of `who_from`, never Harlan: he didn't see him), at whom (`whom_from`, or nobody) and which
## night (`nights` back, never the right one). Kept: he tells the same tale again, and it's what he passes on.
func guess(pid: StringName, rid: int, who_from: Array, whom_from: Array, nights := [2, 4]) -> Dictionary:
	var v := version_of(pid, rid)
	var r := record(rid)
	if v.is_empty() or r.is_empty():
		return v
	var rng := RandomNumberGenerator.new()
	rng.seed = TownScript.seed_of(String(pid), "hole:%d" % rid)
	var made: Array[String] = []
	if v.who == &"":
		var can := who_from.filter(func(x: Variant) -> bool: return StringName(String(x)) != pid and StringName(String(x)) != HARLAN)
		if not can.is_empty():
			v.who = StringName(String(can[rng.randi() % can.size()]))
			made.append("who")
	if v.whom == &"" and not whom_from.is_empty():
		var can := whom_from.filter(func(x: Variant) -> bool: return StringName(String(x)) != pid and StringName(String(x)) != v.who)
		if not can.is_empty():
			v.whom = StringName(String(can[rng.randi() % can.size()]))
			made.append("whom")
	if int(v.get("day", NO_DAY)) == NO_DAY:
		v["day"] = int(r.day) - rng.randi_range(int(nights[0]), int(nights[1]))
		made.append("day")
	if not made.is_empty():
		v.wrong = ",".join(made)
	return v


## Which night `day` was, said on town day `today` (#1495).
static func night_of(day: int, today: int) -> String:
	var n := today - day
	if day == NO_DAY:
		return "one night"
	match n:
		0:
			return "tonight"
		1:
			return "last night"
		2:
			return "two nights back"
	return "a few nights back" if n < 7 else "a while back"


func _on_died(p: Node, _cause: StringName) -> void:
	if not p is HumanBody:
		return
	versions.erase(id_of(p))  # dead men tell no tales
	var r := _record_of(id_of(p))
	if r.is_empty():
		r = _record_near((p as Node3D).global_position, SAME_S)
		if r.is_empty() or r.whom != &"":
			return  # died of nothing anyone did here (bled out of old wounds elsewhere): no news
		r.whom = id_of(p)
		r.body = p
	r.what = &"killing"


func _on_fell(p: Node, conscious := false) -> void:
	if not p is HumanBody:
		return
	var whom := id_of(p)
	if not _record_of(whom).is_empty():
		return
	if conscious and (p as HumanBody).physiology.alive:
		return  # (fallen awake: not a man down, #1529; see `not_down`)
	var r := _record_near((p as Node3D).global_position, SAME_S)
	if r.is_empty():
		r = _new_record(&"down", (p as Node3D).global_position)
	if r.whom == &"":
		r.whom = whom
		r.body = p
		if r.what == &"shots":
			r.what = &"shooting"


## The room after a death (#1529: "This town's dead as a doornail till payday." a minute after Earl was
## shot, him being carried out): a man shot or killed within `GRIM_M` of `at` in the last `GRIM_S` (the
## game's seconds). TownBarks holds the idle talk while it's so (ctx `grim`).
const GRIM_S := 600.0
const GRIM_M := 40.0


func grim_near(at: Vector3) -> bool:
	var now := Engine.get_physics_frames()
	for i in range(records.size() - 1, -1, -1):
		var r: Dictionary = records[i]
		if float(now - int(r.frame)) / Engine.physics_ticks_per_second > GRIM_S:
			break  # (records are in the order they happened)
		if r.what in [&"killing", &"shooting"] and r.whom != &"" and (r.at as Vector3).distance_to(at) <= GRIM_M:
			return true
	return false


## A fall that isn't "a man down" (#1529: Earl kicked out of his chair before the shot, and three men said
## "A man went down. I never saw what took him."): a man who fell awake (`person_fell`'s `conscious`) or is
## seen awake on the floor, nothing done to him that's news (no ball, no blow of a record's), has fallen or
## been knocked over, not gone down. He's a man down once he's out or dead, or a shot or blow makes a record.
static func not_down(man: HumanBody) -> bool:
	return man != null and is_instance_valid(man) and man.physiology.alive and man.physiology.is_conscious()


func _new_record(what: StringName, at: Vector3) -> Dictionary:
	var r := {"id": records.size() + 1, "what": what, "who": &"", "whom": &"", "first": &"", "at": at,
			"where": _place(at), "day": _day(), "hour": _hour(), "frame": Engine.get_physics_frames(),
			"last_frame": Engine.get_physics_frames(), "shots": 0, "story": false, "body": null}
	records.append(r)
	_note("record " + String(what), &"", r.id)
	return r


## The latest record whose last shot was within `s` seconds and `SAME_M` of `at`.
func _record_near(at: Vector3, s: float) -> Dictionary:
	var now := Engine.get_physics_frames()
	for i in range(records.size() - 1, -1, -1):
		var r: Dictionary = records[i]
		if r.get("rough", false) or float(now - int(r.last_frame)) / Engine.physics_ticks_per_second > s:
			continue
		if (r.at as Vector3).distance_to(at) <= SAME_M:
			return r
	return {}


func _record_of(whom: StringName) -> Dictionary:
	if whom == &"":
		return {}
	for i in range(records.size() - 1, -1, -1):
		if records[i].whom == whom and not records[i].get("rough", false):
			return records[i]
	return {}


func record(id: int) -> Dictionary:
	return records[id - 1] if id >= 1 and id <= records.size() else {}


func _is_story(id: StringName) -> bool:
	if story_men.has(id):
		return true
	return folk != null and folk._person(id).has("act")


# --- What a man sensed (his CivilianBrain, from Senses) ---------------------------------------------

## A shot he heard: `at` his guess, `maker` only if he saw him fire. Taken in on the next step (his
## Senses hear it inside the same noise signal the record's made from, maybe before it).
func heard(brain: CivilianBrain, at: Vector3, maker: Node) -> void:
	_heard.append([brain, at, maker, Engine.get_physics_frames()])


func _take_heard() -> void:
	var list := _heard
	_heard = []
	for h: Array in list:
		var b: CivilianBrain = h[0] if is_instance_valid(h[0]) else null
		if b != null:
			_heard_now(b, h[1], h[2] if is_instance_valid(h[2]) else null, int(h[3]))


func _heard_now(brain: CivilianBrain, at: Vector3, maker: Node, frame: int) -> void:
	if brain.body == null or not brain.body.physiology.alive:
		return  # he died since: dead men tell no tales
	var r := _record_heard(at, frame)
	if r.is_empty():
		return
	var v := _version(brain.body.person_id, r, &"saw" if maker != null else &"heard")
	v.shots = int(v.shots) + 1
	var by := id_of(maker) if maker != null and is_instance_valid(maker) else &""
	if by != &"":
		v.how = &"saw"
		if v.who == &"" or v.who == v.whom:
			v.who = by
		if int(v.shots) == 1:
			v.first = by  # the first shot he heard, and he saw who fired it
	if v.where == "":
		v.where = _place(at)


## A man he saw fall, or saw lying dead.
func saw_down(brain: CivilianBrain, man: HumanBody) -> void:
	if man == null or not is_instance_valid(man) or not brain.body.physiology.alive:
		return
	var whom := id_of(man)
	var r := _record_of(whom)
	if r.is_empty():
		_on_fell(man, not_down(man))
		r = _record_of(whom)
	if r.is_empty():
		return
	var v := _version(brain.body.person_id, r, &"saw")
	v.how = &"saw"
	v.whom = whom
	v.down = true
	v.dead = v.dead or not man.physiology.alive
	if v.where == "":
		v.where = _place(man.global_position)


## `pid` came on `whom` lying there (the undertaker come for him; no body of his own needed): he has
## him down, dead if `dead`.
func found(pid: StringName, whom: StringName, dead: bool, at: Vector3) -> void:
	var r := _record_of(whom)
	if r.is_empty():
		r = _new_record(&"killing" if dead else &"down", at)
		r.whom = whom
	var v := _version(pid, r, &"saw")
	v.how = &"saw"
	v.whom = whom
	v.down = true
	v.dead = v.dead or dead
	if v.where == "":
		v.where = _place(at)


## The record a heard shot belongs to: one with a shot just now, the nearest to his guess.
func _record_heard(at: Vector3, now: int) -> Dictionary:
	var best := {}
	var best_d := INF
	for r: Dictionary in records:
		if r.get("rough", false) or absf(float(now - int(r.last_frame))) / Engine.physics_ticks_per_second > HEARD_S or int(r.frame) > now:
			continue
		var d := (r.at as Vector3).distance_to(at)
		if d < best_d:
			best_d = d
			best = r
	return best


func _version(pid: StringName, r: Dictionary, how: StringName) -> Dictionary:
	var mine: Dictionary = versions.get(pid, {})
	versions[pid] = mine
	if not mine.has(r.id):
		mine[r.id] = {"how": how, "by": &"", "who": &"", "whom": &"", "first": &"", "shots": 0, "down": false,
				"dead": false, "where": "", "frame": Engine.get_physics_frames(), "wrong": ""}
		_note(String(how), pid, r.id)
	return mine[r.id]


## Who he saw fire the latest shots he has a version of (within `SAW_FIRE_S`), or &"" (#1213).
func saw_fire(pid: StringName) -> StringName:
	var mine: Dictionary = versions.get(pid, {})
	var best := -1
	for rid: Variant in mine:
		if not (mine[rid] as Dictionary).get("rough", false):
			best = maxi(best, int(rid))
	if best < 0:
		return &""
	var v: Dictionary = mine[best]
	var r := record(best)
	if r.is_empty() or Engine.get_physics_frames() - int(r.get("last_frame", 0)) > SAW_FIRE_S * Engine.physics_ticks_per_second:
		return &""
	return v.who if v.how == &"saw" else &""
const SAW_FIRE_S := 600.0


## His version of record `rid`, or {}.
func version_of(pid: StringName, rid: int) -> Dictionary:
	return (versions.get(pid, {}) as Dictionary).get(rid, {})


## What a version holds (killing, shooting, down, shots) and how big it is.
static func kind_of(v: Dictionary) -> StringName:
	if v.is_empty():
		return &""
	if v.dead:
		return &"killing"
	if v.get("hit", false) or (v.down and int(v.shots) > 0):
		return &"shooting"
	if v.down:
		return &"down"
	if v.get("beaten", false):
		return &"beaten"
	if v.get("cards", &"") != &"":
		return &"cheat" if String(v.cards).begins_with("cheat") else &"cards"
	if v.get("bar", &"") != &"":
		return &"bar"
	if v.get("night", &"") != &"":
		return &"night"
	if v.get("law", &"") != &"":
		return &"law"
	if v.get("happen", &"") != &"":
		return &"happen"
	if v.get("weather", &"") != &"":
		return v.weather
	if v.get("fight", false):
		return &"fight"
	if v.get("hole", false):
		return &"hole"
	if v.get("rough", false):
		return &"rough"
	return &"shots" if int(v.shots) > 0 else &""


static func size_of(v: Dictionary) -> float:
	var k := kind_of(v)
	if k == &"law" and v.get("grave", false):
		return LAW_GRAVE
	if k == &"happen" and v.happen in WHOLE_TOWN:
		return OVERNIGHT
	return float(SIZES.get(k, 0.0))


# --- Telling ----------------------------------------------------------------------------------------

## The hearer's version from the teller's: told, by him, and one slot in three gone wrong.
func _told(teller: StringName, hearer: StringName, rid: int, how := &"told") -> bool:
	var tv := version_of(teller, rid)
	if tv.is_empty() or teller == hearer:
		return false
	var hv := version_of(hearer, rid)
	if _has_it(hv, tv):
		return false  # he has it as well already (or saw it himself)
	var v := tv.duplicate()
	v.how = how
	v.by = teller
	v.frame = Engine.get_physics_frames()
	v.wrong = ""
	if _rng.randf() < WRONG:
		_go_wrong(v)
	var mine: Dictionary = versions.get(hearer, {})
	versions[hearer] = mine
	mine[rid] = v
	_note("told", hearer, rid)
	return true


## Does the version `hv` leave nothing to be told by `tv`? What a man saw is his; what he was told, a bigger telling
## betters. Shots he only heard, with nobody's name to them, are no knowledge of who or whom (the blind playtest, #2292:
## the doctor heard the shots from his bed, and so no one ever told him who the deputy had killed).
static func _has_it(hv: Dictionary, tv: Dictionary) -> bool:
	if hv.is_empty():
		return false
	if only_heard(hv):
		return only_heard(tv) or size_of(hv) >= size_of(tv)
	return hv.how != &"told" or size_of(hv) >= size_of(tv)


## Shots in the night and no more: he saw nobody fire and nobody fall.
static func only_heard(v: Dictionary) -> bool:
	return v.get("how", &"") == &"heard" and v.get("who", &"") == &"" and v.get("whom", &"") == &"" and not v.has("hole")


## A thing a man doesn't bring up himself: his own thieving, his own night in the jail, and Sarge what Sarge said (played
## blind, #2292: "Sarge had a go at the deputy again", from Sarge; "I took a watch off Jory", to the deputy).
static func own_shame(pid: StringName, v: Dictionary) -> bool:
	var sarge := pid == TownDrunk.ID
	match StringName(v.get("bar", &"")):
		&"jibe", &"jailed_sarge":
			return sarge
		&"jailed_drunk":
			return v.whom == pid
	return v.get("happen", &"") in [&"theft", &"pester", &"pester_stopped"] and v.who == pid


## One slot dropped, or swapped for a likely wrong one.
func _go_wrong(v: Dictionary) -> void:
	if v.get("hole", false):
		_hole_wrong(v)
		return
	var can: Array[String] = []
	if v.first != &"" and v.whom != &"" and v.who != &"" and v.who != v.whom:
		can.append("first")  # "Earl drew first, I heard" (or the other way about)
	if int(v.shots) > 0:
		can.append("shots")  # "three shots, or two"
	if v.who != &"":
		can.append("who")  # "somebody shot him; I don't know who"
	if v.where != "":
		can.append("where")
	if can.is_empty():
		return
	var slot: String = can[_rng.randi() % can.size()]
	match slot:
		"first":
			v.first = v.whom if v.first == v.who else v.who
		"shots":
			v.shots = maxi(1, int(v.shots) + (1 if _rng.randf() < 0.6 else -1))
		"who":
			v.who = &""
		"where":
			v.where = ""
	v.wrong = slot


## A hole's story told on (#1495): who fired swapped for another man of the town (or lost), at whom
## likewise, or the night moved one or two back.
func _hole_wrong(v: Dictionary) -> void:
	var can: Array[String] = ["day"]
	if v.who != &"":
		can.append("who")
	if v.whom != &"":
		can.append("whom")
	var slot: String = can[_rng.randi() % can.size()]
	var others: Array[StringName] = _town()
	match slot:
		"who", "whom":
			var was: StringName = v[slot]
			var pick := &""
			if not others.is_empty() and _rng.randf() < 0.7:
				pick = others[_rng.randi() % others.size()]
			v[slot] = pick if pick != was else &""
		"day":
			v["day"] = int(v.get("day", _day())) - (1 if _rng.randf() < 0.6 else 2)
	v.wrong = slot


## The runner's hand-over: he tells the man he ran to (the doctor; Harlan's own isn't kept).
func hand_over(runner: StringName, to: StringName, down: HumanBody) -> void:
	if to == HARLAN or to == &"":
		return
	var r := _record_of(id_of(down)) if down != null and is_instance_valid(down) else {}
	if r.is_empty():
		return
	_told(runner, to, int(r.id), &"told")


## The biggest piece `a` holds that `b` lacks (or holds smaller, told), or 0.
func _piece(a: StringName, b: StringName) -> int:
	var best := 0
	var best_s := 0.0
	for rid: int in (versions.get(a, {}) as Dictionary):
		if _too_soon(rid):
			continue
		var av := version_of(a, rid)
		var bv := version_of(b, rid)
		if _has_it(bv, av) or own_shame(a, av):
			continue
		if size_of(av) > best_s:
			best_s = size_of(av)
			best = rid
	return best


## Each frame (ValleyFolk's, or a test's): the talks under way, and every second who's met whom.
func step(delta: float) -> void:
	if not _heard.is_empty():
		_take_heard()
	for t: Dictionary in talks.duplicate():
		t.t -= delta
		# Checked before typing them: a typed var can't take a freed brain (a man sent off mid-talk).
		if not is_instance_valid(t.a) or not is_instance_valid(t.b):
			talks.erase(t)
			continue
		var a: CivilianBrain = t.a
		var b: CivilianBrain = t.b
		if not _may_talk(a) or not _may_talk(b):
			talks.erase(t)  # broken off: trouble, or one of them sent off
			continue
		if a.body.global_position.distance_to(b.body.global_position) > TALK_M + 1.5:
			talks.erase(t)
			continue
		if t.t <= 0.0:
			_told(a.body.person_id, b.body.person_id, int(t.rec))
			talks.erase(t)
	_look -= delta
	if _look > 0.0:
		return
	_look = LOOK_EVERY
	var alive: Array[CivilianBrain] = []
	for x: CivilianBrain in brains:
		if is_instance_valid(x):
			alive.append(x)
	brains = alive
	_found_step()
	for i in brains.size():
		var a := brains[i]
		if not _may_talk(a) or _talking(a):
			continue
		for j in range(i + 1, brains.size()):
			var b := brains[j]
			if not _may_talk(b) or _talking(b) or a.body.global_position.distance_to(b.body.global_position) > TALK_M:
				continue
			var ida := a.body.person_id
			var idb := b.body.person_id
			var rid := _piece(ida, idb) if paced(ida) else 0
			var teller := a
			var hearer := b
			if rid == 0 and paced(idb):
				rid = _piece(idb, ida)
				teller = b
				hearer = a
			if rid == 0:
				continue
			_start_talk(teller, hearer, rid)
			break
	_book_step()


## A man lying where he fell is found (#1051: a body found later is something sensed): any townsman
## who sees him (Senses, within `FOUND_M`) has him down, dead if he is.
func _found_step() -> void:
	for r: Dictionary in records:
		var man: HumanBody = r.body as HumanBody if r.get("body") != null and is_instance_valid(r.body) else null
		if man == null or not man.is_inside_tree() or not (man.limp or not man.physiology.alive):
			continue
		for b: CivilianBrain in brains:
			if b.body == man or b.senses == null or not b.body.physiology.is_conscious():
				continue
			if b.body.global_position.distance_to(man.global_position) > FOUND_M:
				continue
			var v := version_of(b.body.person_id, int(r.id))
			if not v.is_empty() and v.how != &"told" and v.down and (v.dead or man.physiology.alive):
				continue
			if b.senses.sees(man):
				saw_down(b, man)


func _start_talk(a: CivilianBrain, b: CivilianBrain, rid: int) -> void:
	talks.append({"a": a, "b": b, "rec": rid, "t": _rng.randf_range(TALK_S.x, TALK_S.y)})
	a.body.face(b.body.global_position + Vector3.UP * 1.5)
	b.body.face(a.body.global_position + Vector3.UP * 1.5)
	_note("talk", a.body.person_id, rid)
	began_telling(a.body.person_id)
	var r := record(rid)
	if not r.story:
		var you := _player()
		# Out loud in your hearing, unless one who'd hear it has today (#1426: the same sentence from six
		# mouths in a minute): then it's told low, the news passed all the same.
		var who: Array = folk.barks.hearers(String(a.body.person_id)) if folk != null and folk.barks != null else []
		if not who.has(String(b.body.person_id)):
			who.append(String(b.body.person_id))
		if you != null and you.global_position.distance_to(a.body.global_position) < 12.0:
			var text := line_of(a.body.person_id, rid, b.body.person_id)
			if folk != null and folk.barks != null:
				if not folk.barks.news_fresh(who, rid, text, _day()):
					return
				folk.barks.hear_news(who, rid, text, _day())
			if folk != null:
				folk.say_soon(a.body, text, {"key": "news.told", "needs": {"knows": "news.%d" % rid}})  # (the folk step in _process: said on the physics frame; #2078: his own version)
			else:
				a.say_line(text, {"key": "news.told", "needs": {"knows": "news.%d" % rid}})


func _talking(b: CivilianBrain) -> bool:
	for t: Dictionary in talks:
		if t.a == b or t.b == b:
			return true
	return false


## Calm, and no stranger in his face (#2279): free to pass the news on.
func _may_talk(b: CivilianBrain) -> bool:
	return _calm(b) and not (folk != null and folk.happen != null and folk.happen.strangers.leaning_on(b.body.person_id))


static func _calm(b: CivilianBrain) -> bool:
	if b == null or not is_instance_valid(b) or b.body == null or b.held:
		return false
	var p := b.body.physiology
	if not p.is_conscious() or not p.can_speak():
		return false
	return (b.reaction == null or not b.reaction.active()) and b.mood == CivilianBrain.Mood.CALM


## Two on the book in the same house tell each other, once a clock hour.
func _book_step() -> void:
	if folk == null or folk.book == null:
		return
	var h := int(floor(_hour())) + 24 * _day()
	if h == _hour_told:
		return
	_hour_told = h
	var houses := {}
	for id: StringName in folk.book.rows:
		var r: Dictionary = folk.book.row(id)
		if String(r.get("do", "")) == "sleep":
			continue
		var place := StringName(String(r.get("in", "")))
		if place == &"" or String(place).contains("@"):
			continue  # out of town (a way out), not a house
		if not houses.has(place):
			houses[place] = []
		houses[place].append(id)
	for place: StringName in houses:
		var ids: Array = houses[place]
		for a: StringName in ids:
			for b: StringName in ids:
				var rid := _piece(a, b)
				if rid != 0:
					_told(a, b, rid)


# --- Overnight, and the next day ---------------------------------------------------------------------

## The town's day turned: the big news reaches everyone; small, told news fades; the facts the next
## day reads (`news.yesterday`, `news.harlan`, `news.dead.<id>`).
func overnight() -> void:
	_take_heard()
	var everyone := _town()
	var biggest := &""
	var biggest_s := 0.0
	for r: Dictionary in records:
		var rid := int(r.id)
		var holders: Array[StringName] = []
		var best_s := 0.0
		for pid: StringName in versions:
			var v := version_of(pid, rid)
			if v.is_empty():
				continue
			holders.append(pid)
			best_s = maxf(best_s, size_of(v))
		if holders.is_empty():
			continue  # nobody sensed it: it stays unknown
		if best_s >= OVERNIGHT:
			# Those who saw it are believed first.
			var saw := holders.filter(func(p: StringName) -> bool: return version_of(p, rid).how == &"saw")
			var from: Array = saw if not saw.is_empty() else holders
			for pid: StringName in everyone:
				if version_of(pid, rid).is_empty() or only_heard(version_of(pid, rid)):
					_told(StringName(from[_rng.randi() % from.size()]), pid, rid)
			if not r.story and not r.get("rough", false) and best_s > biggest_s and int(r.day) >= _day() - 1:
				biggest_s = best_s
				biggest = &"killing" if best_s >= 1.0 else &"shooting"
		else:
			for pid: StringName in holders:
				if version_of(pid, rid).how == &"told":
					(versions[pid] as Dictionary).erase(rid)
	StoryState.clear("news.yesterday")
	if biggest != &"":
		_fact("news.yesterday", String(biggest))
	var view := town_view_of_harlan()
	StoryState.clear("news.harlan")
	if view != &"":
		_fact("news.harlan", String(view))
	for r: Dictionary in records:
		if r.what == &"killing" and r.whom != &"" and not r.story:
			var said := said_did_it(r.whom)
			if said != &"":
				_fact("news.dead." + String(r.whom), String(said))
	_note("overnight", &"", 0)


## What this man makes of Harlan, by his versions of what Harlan did: "stopped_a_killer" (the man
## he shot fired first, or had shot someone, as he has it), "shot_a_man", or "" (nothing of him).
func view_of_harlan(pid: StringName) -> StringName:
	var view := &""
	for rid: int in (versions.get(pid, {}) as Dictionary):
		var v := version_of(pid, rid)
		if v.who != HARLAN or v.whom == &"" or not has_shot(v):
			continue
		if had_cause(pid, rid):
			view = &"stopped_a_killer"
		elif view == &"":
			view = &"shot_a_man"
	return view


## As `pid` has record `rid`, had whoever's down it coming: he fired first, or had shot somebody else?
func had_cause(pid: StringName, rid: int) -> bool:
	var v := version_of(pid, rid)
	if v.is_empty() or v.whom == &"":
		return false
	if v.first == v.whom:
		return true
	for rid2: int in (versions.get(pid, {}) as Dictionary):
		var w := version_of(pid, rid2)
		if rid2 != rid and w.who == v.whom and (has_shot(w) or w.get("happen", &"") in GUN_ON):
			return true
		if rid2 != rid and w.get("happen", &"") in GUN_ON and TownStrangers.is_one(v.whom) and int(record(rid2).get("day", -1)) == int(record(rid).get("day", -2)):
			return true  # (one of the lot that had their guns out that night: nobody asks which)
	return false


## The town's: the most say it; "split" when it's near even.
func town_view_of_harlan() -> StringName:
	var n := {&"stopped_a_killer": 0, &"shot_a_man": 0}
	for pid: StringName in versions:
		var v := view_of_harlan(pid)
		if n.has(v):
			n[v] += 1
	var a: int = n[&"stopped_a_killer"]
	var b: int = n[&"shot_a_man"]
	if a + b == 0:
		return &""
	if absf(a - b) <= 0.2 * (a + b):
		return &"split"
	return &"stopped_a_killer" if a > b else &"shot_a_man"


## Who the town says killed `whom` (most versions), or "".
func said_did_it(whom: StringName) -> StringName:
	var r := _record_of(whom)
	if r.is_empty():
		return &""
	var n := {}
	for pid: StringName in versions:
		var v := version_of(pid, int(r.id))
		if not v.is_empty() and v.who != &"":
			n[v.who] = int(n.get(v.who, 0)) + 1
	var best := &""
	for w: StringName in n:
		if best == &"" or n[w] > n[best]:
			best = w
	return best


## Does anyone in town know `whom` is dead (or down: his body's been seen)?
func known_down(whom: StringName) -> bool:
	var r := _record_of(whom)
	if r.is_empty():
		return false
	for pid: StringName in versions:
		var v := version_of(pid, int(r.id))
		if not v.is_empty() and v.down:
			return true
	return false


## Does `pid` know `whom` is dead (#1991: a mourner mourns, and a man speaks of, only a death he knows of):
## a version of his death that holds him dead (saw him, found him, or was told).
func knows_dead(pid: StringName, whom: StringName) -> bool:
	for r: Dictionary in records:
		if r.whom == whom:
			var v := version_of(pid, int(r.id))
			if not v.is_empty() and v.dead:
				return true
	return false


## Does `pid` know `fact` (#2078: Speech's `knows`, a man speaks only of what he could know): from his own
## version, what he saw, heard or was told. The facts:
##   `dead.<id>` he knows the man's dead (BodyStages.knows: #2082's, a version holding him dead, or a town day
##     turned since he was taken, the overnight rule); `down.<id>` down or dead; `killer.<id>` who did it (his
##     version of the man's shooting names a doer); `news.<rid>` he holds record rid; `theft` a theft
##     (`theft.who`: and who took it); `harlan` a deed of Harlan's (`harlan.<what>`: a record of that what, or
##     its happening's or the bar's verb; `harlan.shot`: a killing or a shooting).
## Anything else is false: never guess (a fire isn't news yet: no record of one).
func knows(pid: StringName, fact: String) -> bool:
	var kind := fact.get_slice(".", 0)
	var arg := fact.substr(kind.length() + 1) if fact.contains(".") else ""
	match kind:
		"dead":
			if folk != null and folk.stages != null:
				return folk.stages.knows(pid, arg)
			return knows_dead(pid, StringName(arg))
		"down", "killer":
			for r: Dictionary in records:
				if String(r.whom) != arg or r.get("rough", false):
					continue
				var v := version_of(pid, int(r.id))
				if v.is_empty():
					continue
				if kind == "down" and (v.down or v.dead):
					return true
				if kind == "killer" and v.who != &"":
					return true
			return false
		"news":
			return arg.is_valid_int() and not version_of(pid, int(arg)).is_empty()
		"theft":
			for rid: Variant in versions.get(pid, {}):
				var v: Dictionary = versions[pid][rid]
				if v.get("happen", &"") == &"theft" and (arg != "who" or v.who != &""):
					return true
			return false
		"harlan":
			for rid: Variant in versions.get(pid, {}):
				var v: Dictionary = versions[pid][rid]
				var r := record(int(rid))
				if v.who != HARLAN and not (r.get("harlan", false) and v.get("harlan", false)):
					continue
				if arg == "" or String(r.get("what", "")) == arg or String(v.get("happen", "")) == arg or String(v.get("bar", "")) == arg \
						or (arg == "shot" and kind_of(v) in [&"killing", &"shooting"]):
					return true
			return false
	return false


# --- What he says of it -----------------------------------------------------------------------------

## Proper names the town uses (the rest by what they do: "the storekeeper").
const PROPER := {&"earl": "Earl", &"cody": "Cody", &"doctor": "Doc", &"town_drunk": "Sarge"}


func name_of(id: StringName) -> String:
	if id == &"":
		return "somebody"  # (a version whose `who` he's lost, _rough's "who": "The  sat in Earl's chair", #1274's bench)
	if id == HARLAN:
		return "the deputy" if StoryState.get_fact("nolaw.deputy", false) == true else "the new man"
	if PROPER.has(id):
		return String(PROPER[id])
	if TownStrangers.is_one(id):
		return "one of them that rode in"  # (nobody here has his name, #2279)
	var n := String(id).replace("_", " ")
	if folk != null and not folk._person(id).is_empty():
		n = String(folk._person(id).get("name", n))
	return "the " + n.to_lower()


## His version of record `rid` in his own words: the town's script's (TownScript, scene `news` of
## docs/scripts/town.json; PROPOSED, voiced after Sean's Script OK), the wordings by his seed; the built
## words below only where the script hasn't the line.
func line_of(pid: StringName, rid: int, to := &"") -> String:
	var v := version_of(pid, rid)
	if v.is_empty():
		return ""
	if v.get("hole", false) and folk != null and folk.holes != null:
		folk.holes.fill(pid, rid)  # (a hole's story: what he didn't see he makes up as he tells it, #1495)
	var here := _here(pid, rid)
	var slots := {"who": "you" if v.who == HARLAN and to == HARLAN else name_of(v.who), "whom": "me" if v.whom == pid else _whom(v),
			"Whom": "I" if v.whom == pid else _cap(_whom(v)),
			"where": v.where if v.where != "" else "the street", "shots": _count(int(v.shots)).to_lower(),
			"teller": name_of(v.by) if v.by != &"" else "somebody",
			"at": "right here" if here else "by " + (v.where if v.where != "" else "the street"),
			"Who": _cap(name_of(v.who)), "when": night_of(int(v.get("day", NO_DAY)), _day()),
			"over": String(v.get("over", "something")), "Over": _cap(String(v.get("over", "something")))}
	var parts: Array[String] = []
	var k := kind_of(v)
	var head: Array = []
	if k == &"killing" or k == &"shooting":
		var base := "news." + String(k)
		head = [base + ".you"] if v.who == HARLAN and to == HARLAN else ([base] if v.who != &"" else [base + ".nobody"])
	elif k == &"down":
		head = ["news.down"]
	elif k == &"cards" or k == &"cheat":
		# The card table (#1279): news.cards.<verb>, ".you" to his face (the man called a cheat: "me").
		var base := "news.cards." + String(v.cards)
		head = [base + ".you"] if v.who == HARLAN and to == HARLAN else ([base] if v.who != &"" else [base + ".nobody"])
	elif k == &"bar":
		# The bar (#1292): news.bar.<verb>, ".you" to his face.
		var base := "news.bar." + String(v.bar)
		head = [base + ".you"] if v.who == HARLAN and to == HARLAN else [base]
	elif k == &"night":
		# No Law's night (#1284): news.night.<verb>, ".you" to his face.
		var base := "news.night." + String(v.night)
		head = [base + ".you"] if v.who == HARLAN and to == HARLAN else [base]
	elif k == &"law":
		# The law's verbs (#1433): news.<verb>[.you|.nobody]; a shooter's (`grave`) news.<verb>.shooter first.
		var base := "news." + String(v.law)
		if v.who == HARLAN and to == HARLAN:
			head = [base + ".you"]
		elif v.who != &"":
			head = [base + ".shooter", base] if v.get("grave", false) else [base]
		else:
			head = [base + ".nobody"]
	elif k == &"happen":
		# A small happening (#993): news.happen.<verb>; to his face when he stepped in, `.you`; who unseen, `.nobody`;
		# the doer telling it, "I".
		var base := "news.happen." + String(v.happen)
		if v.who == pid and v.happen == &"theft" and to == HARLAN:
			return ""  # (a thief doesn't tell the deputy what he took; playtest 2026-12-10)
		if v.who == pid and String(v.happen).begins_with("pester"):
			return ""  # (#2038: the man who pestered her doesn't tell it, told it back or not)
		if v.who == pid and v.happen == &"theft":
			slots.who = "I"
			slots.Who = "I"
		elif v.who == pid:
			# (the man who started it telling it: "Rufe and me", never "I and Rufe")
			slots.who = name_of(v.whom)
			slots.Who = _cap(name_of(v.whom))
			slots.whom = "me"
			slots.Whom = "I"
		elif v.whom == pid:
			slots.whom = "me"  # (#2038: the woman pestered telling it)
			slots.Whom = "I"  # (a sentence's subject, as #1529's; #1879: "Me had to send the rancher home himself")
		if v.get("harlan", false) and to == HARLAN:
			head = [base + ".you", base]
		elif v.who != &"":
			head = [base]
		else:
			head = [base + ".nobody"]
	elif k == &"fight":
		# A townsmen's fight (#1433 merge 4): the man it was done to says "me", the man who did it "I".
		if v.who == pid:
			slots.who = "I"
			slots.Who = "I"
		head = ["news.fight"]
	elif k == &"hole":
		# A hole in a wall (#1495): to his face, "you"; the wall's keeper's own ".mine"; whoever fired, else nobody.
		var mine := String(record(rid).get("keeper", "")) == String(pid)
		var base := "news.hole.mine" if mine else "news.hole"
		if v.who == HARLAN and to == HARLAN:
			head = [base + ".you", "news.hole.you"]
		elif v.who != &"":
			head = [base + ".who", "news.hole.who"] if v.whom == &"" else [base + ".whom", "news.hole.whom", "news.hole.who"]
		else:
			head = [base + ".nobody", "news.hole.nobody"]
	elif k == &"beaten":
		# A man hit when he'd no fight left (#2231).
		head = ["news.beaten.you"] if v.who == HARLAN and to == HARLAN else (["news.beaten"] if v.who != &"" else ["news.beaten.nobody"])
	elif k == &"rough":
		# A shove (#1272): to his face, "you"; the man it was done to says "me".
		head = ["news.rough.you"] if v.who == HARLAN and to == HARLAN else (["news.rough"] if v.who != &"" else ["news.rough.nobody"])
	elif k == &"shots":
		# Who fired, if he saw it (#1213: the liveryman, in the room, said "Damn fool, whoever it was"; the
		# barkeep told "Shooting, down by the saloon" from inside it): "you" to his face; "right here" at it.
		if v.who == HARLAN and to == HARLAN:
			head = ["news.shots.you"]
		elif v.who != &"":
			head = ["news.shots.who"]
		else:
			head = ["news.shots.here"] if here else ["news.shots"]
	elif v.get("weather", &"") != &"":
		parts.append(WeatherTown.words(pid, v, _day()))
	if not head.is_empty():
		parts.append(_worded(pid, rid, head, slots, _built_head(v, to, here), facts_of(v, pid)))
	if v.first != &"" and v.first == v.whom and v.who != &"":
		var how := "saw" if v.how == &"saw" else ("told" if v.how == &"told" else "heard")
		parts.append(_worded(pid, rid, ["news.first." + how, "news.first.heard"], slots,
				"%s drew first, %s." % [_cap(_whom(v)), "I saw it" if v.how == &"saw" else "I heard"]))
	elif int(v.shots) > 1 and k != &"shots" and k != &"hole":
		parts.append(_worded(pid, rid, ["news.count.told"] if v.how == &"told" else ["news.count"], slots,
				_count(int(v.shots)) + ", " + ("I counted." if v.how != &"told" else "they say.")))
	if v.how == &"told" and v.by != &"" and v.by != v.whom:  # (his own story, told by him: "Mr. Hollis came down to ...", no more)
		parts.append(_worded(pid, rid, ["news.told_by"], slots, "%s told me." % _cap(name_of(v.by))))
	return " ".join(parts)


## One part of his line: the script's wording by his seed (of those his version's `facts` fit), else `built`.
func _worded(pid: StringName, rid: int, ids: Array, slots: Dictionary, built: String, facts: Array = []) -> String:
	var t := TownScript.pick(ids, TownScript.seed_of(String(pid), "%d:%s" % [rid, ids[0]]), slots, facts)
	return _once_by_the_jail(_own_grammar(t if t != "" else built, version_of(pid, rid), pid))


## "He walked me into the jail, by the jail." (played blind, #2292): the jail's said once.
static func _once_by_the_jail(t: String) -> String:
	var i := t.find("by the jail")
	if i <= 0 or not t.substr(0, i).contains("the jail"):
		return t
	return t.replace(", by the jail, I heard", ", I heard").replace(", by the jail,", "").replace(", by the jail", "").replace(" by the jail", "")


## Told by a man who was in it: "Me got knocked about" is "I got", and what settled the two of them settled "us".
static func _own_grammar(t: String, v: Dictionary, pid: StringName) -> String:
	if pid == &"" or not pid in [v.get("who", &""), v.get("whom", &"")]:
		return t
	if t.begins_with("Me got "):
		t = "I got " + t.substr(7)
	return t.replace(" settled them", " settled us").replace(" parted them", " parted us")


## What a version holds that a wording may need (#1529; the script's `need`): a pot's "cleaned" (it
## cleaned the table out), "off_<id>" each man it came off, and "off_me" if one was the teller `pid`.
static func facts_of(v: Dictionary, pid := &"") -> Array:
	var out := []
	if TownBadge.worn():
		out.append("badge")  # ("{who} wears the badge and drinks on duty": while he does, #2231)
	if bool(v.get("cleaned", false)):
		out.append("cleaned")
	for id: Variant in v.get("off", []):
		out.append("off_" + String(id))
		if pid != &"" and String(id) == String(pid):
			out.append("off_me")
	return out


## The built head line (no script).
func _built_head(v: Dictionary, to: StringName, here := false) -> String:
	var where: String = v.where if v.where != "" else "the street"
	var at := "right here" if here else "by " + where
	match kind_of(v):
		&"killing":
			if v.who != &"":
				return "%s shot %s dead, out by %s." % [_doer(v, to), _whom(v), where]
			return "Somebody's killed %s, by %s." % [_whom(v), where]
		&"shooting":
			if v.who != &"":
				return "%s shot %s by %s." % [_doer(v, to), _whom(v), where]
			return "%s's been shot, by %s." % [_cap(_whom(v)), where]
		&"down":
			return "There's a man down by %s." % where
		&"cards", &"cheat":
			var doer := _doer(v, to) if v.who != &"" else "Somebody"
			match StringName(v.cards):
				&"won_pot":
					return "%s took a pot off the table at cards, %s." % [doer, at]
				&"bluff_called":
					return "%s tried a bluff at cards, %s, and got caught at it." % [doer, at]
				&"cheat_true":
					return "%s caught %s dealing off the bottom, %s." % [doer, _whom(v), at]
				&"cheated":
					return "%s got caught dealing off the bottom at cards, %s." % [doer, at]
			return "%s called %s a cheat at cards, %s." % [doer, _whom(v), at]
		&"bar":
			match StringName(v.bar):
				&"round":
					return "%s stood the house a round, %s." % [_doer(v, to), at]
				&"drunk":
					return "%s got good and drunk, %s." % [_doer(v, to), at]
				&"jibe":
					return "Sarge had a go at %s again, %s." % ["you" if v.who == HARLAN and to == HARLAN else name_of(v.who), at]
				&"stood_sarge":
					return "%s stood Sarge a drink, %s." % [_doer(v, to), at]
				&"jailed_sarge":
					return "%s walked Sarge to the jail to sleep it off, %s." % [_doer(v, to), at]
				&"jailed_drunk":
					return "%s walked %s to the jail to sleep it off, %s." % [_doer(v, to), _whom(v), at]
				&"earls_chair":
					return "%s sat himself in Earl's chair, %s." % [_doer(v, to), at]
				&"empty_chair":
					return "%s sat in Earl's chair, %s, and Earl not cold." % [_doer(v, to), at]
				&"tracked":
					return "%s tracked half the street in on his boots, %s." % [_doer(v, to), at]
				&"wreck":
					return "%s broke up the furniture, %s." % [_doer(v, to), at]
			return "%s took a drink on duty, %s." % [_doer(v, to), at]
		&"night":
			var doer := _doer(v, to)
			match StringName(v.night):
				&"warned_earl":
					return "%s hollered to Earl when Cody come for him, %s." % [doer, at]
				&"grabbed_cody":
					return "%s went for Cody bare-handed, %s, and him with his iron out." % [doer, at]
				&"threw_at_cody":
					return "%s threw a glass at Cody, %s." % [doer, at]
			return "%s sat at the table and watched Cody do it, %s." % [doer, at]
		&"law":
			var doer := _doer(v, to) if v.who != &"" else "Somebody"
			match StringName(v.law):
				&"jailed":
					return "%s put %s in the jail, %s." % [doer, _whom(v), at]
				&"let_go":
					return "%s let %s go, %s." % [doer, _whom(v), at]
				&"looked_away":
					return "%s stood there and watched %s get knocked about, %s." % [doer, _whom(v), at]
				&"round":
					return "%s walked the street last thing, trying the doors." % doer
				&"door_left":
					return "%s found the door standing open in the morning." % _cap(_whom(v))
				&"lied":
					return "%s told %s a thing was done, and it wasn't." % [doer, _whom(v)]
				&"served":
					return "%s served a paper on %s, %s." % [doer, _whom(v), at]
				&"fined":
					return "%s fined %s for fighting, %s." % [doer, _whom(v), at]
				&"table_paid":
					return "%s had the county's money off %s, %s." % [doer, _whom(v), at]
				&"kept":
					return "%s had money off %s for the county, and kept it." % [doer, _whom(v)]
				&"robbed":
					return "%s held a gun on %s, %s, and took the money." % [doer, _whom(v), at]
				&"not_served":
					return "%s went to the doctor about a paper, and it was never served." % _cap(_whom(v))
				&"badge_taken":
					return "Doc's had the badge off %s." % ("you" if v.who == HARLAN and to == HARLAN else name_of(v.who))
			return "%s arrested %s, %s." % [doer, _whom(v), at]
		&"fight":
			return "%s went for %s, %s." % [_cap(name_of(v.who)), _whom(v), at]
		&"happen":
			var over := String(v.get("over", "something"))
			match StringName(v.happen):
				&"theft":
					if v.who == &"":
						return "Somebody took %s off %s, %s." % [over, _whom(v), at]
					return "%s took %s off %s, %s." % [_cap(name_of(v.who)), over, _whom(v), at]
				&"settled":
					return "%s and %s were at it over %s, %s, and the deputy settled them." % [_cap(name_of(v.who)), _whom(v), over, at]
				&"cowed":
					return "%s and %s were at it over %s, %s, till the deputy put his hand to his gun." % [_cap(name_of(v.who)), _whom(v), over, at]
			return "%s and %s had words over %s, %s." % [_cap(name_of(v.who)), _whom(v), over, at]
		&"hole":
			var when := night_of(int(v.get("day", NO_DAY)), _day())
			if v.who == &"":
				return "Somebody put a ball in that wall, %s." % when
			if v.whom != &"":
				return "%s put that hole there, %s, shooting at %s." % [_doer(v, to), when, _whom(v)]
			return "%s put that hole there, %s." % [_doer(v, to), when]
		&"beaten":
			return "%s went on hitting %s with the fight gone out of him, %s." % [_doer(v, to) if v.who != &"" else "Somebody", _whom(v), at]
		&"rough":
			if v.who != &"":
				return "%s shoved %s about, %s." % [_doer(v, to), _whom(v), at]
			return "Somebody shoved %s about, %s." % [_whom(v), at]
	if v.who == HARLAN and to == HARLAN:
		return "You let that iron off %s. %s." % [at, _count(int(v.shots))]
	if v.who != &"":
		return "%s let off his iron %s. %s." % [_cap(name_of(v.who)), at, _count(int(v.shots))]
	if here:
		return "Shooting, right here. %s." % _count(int(v.shots))
	return "Shooting, down by %s. %s." % [where, _count(int(v.shots))]


## The teller's where it happened (within `HERE_M` of record `rid`'s place): "right here", not "by the
## saloon" (#1213).
func _here(pid: StringName, rid: int) -> bool:
	var r := record(rid)
	var man := folk.folk_man(pid) if folk != null else null
	return not r.is_empty() and man != null and man.global_position.distance_to(r.at as Vector3) < HERE_M
const HERE_M := 15.0


## Who did it, said to `to` ("You" to Harlan's face).
func _doer(v: Dictionary, to: StringName) -> String:
	return "You" if v.who == HARLAN and to == HARLAN else _cap(name_of(v.who))


func _whom(v: Dictionary) -> String:
	if v.whom == &"":
		return "a man"
	# The man hit by what the town calls him (#2003: "Somebody's killed the townsman" of Lyman Peck).
	var c := BodyStages.called_of(String(v.whom)) if not PROPER.has(v.whom) and v.whom != HARLAN else ""
	return c if c != "" else name_of(v.whom)


static func _cap(t: String) -> String:
	return t.substr(0, 1).to_upper() + t.substr(1)


static func _count(n: int) -> String:
	return ["No shots", "One shot", "Two shots", "Three shots", "Four shots", "Five shots"][clampi(n, 0, 5)] if n <= 5 else "A lot of shots"


## The biggest news he holds that isn't the story's (for the folk's talk when you pass), once each: its
## record id, or 0.
func to_say(pid: StringName) -> int:
	var best := 0
	var best_s := 0.0
	for rid: int in (versions.get(pid, {}) as Dictionary):
		var r := record(rid)
		if r.is_empty() or r.story or _said.has("%s:%d" % [pid, rid]) or _too_soon(rid) or own_shame(pid, version_of(pid, rid)):
			continue
		var s := size_of(version_of(pid, rid))
		if s > best_s:
			best_s = s
			best = rid
	return best


## A shove's news still fresh (`ROUGH_TELL_S`): not talked of yet.
func _too_soon(rid: int) -> bool:
	var r := record(rid)
	return not r.is_empty() and r.get("rough", false) \
			and float(Engine.get_physics_frames() - int(r.last_frame)) / Engine.physics_ticks_per_second < ROUGH_TELL_S


func said(pid: StringName, rid: int) -> void:
	_said["%s:%d" % [pid, rid]] = true


## May `pid` begin telling an item now (`TELL_GAP_S` since he last began one)?
func paced(pid: StringName) -> bool:
	return _now() - float(_began.get(pid, -INF)) >= TELL_GAP_S


func began_telling(pid: StringName) -> void:
	_began[pid] = _now()


## The folk's seconds (the lab sets them), else the physics frames'.
func _now() -> float:
	return folk._ran if folk != null else float(Engine.get_physics_frames()) / Engine.physics_ticks_per_second


# --- Helpers ----------------------------------------------------------------------------------------

func _town() -> Array[StringName]:
	if folk == null:
		return town
	var out: Array[StringName] = []
	for p: Dictionary in folk.data.get("people", []):
		var id := StringName(p.id)
		if p.has("day") and not p.has("act") and not folk.gone_for_good.has(id) and folk.state.get(id) != &"dead":
			out.append(id)
	return out


func _place(at: Vector3) -> String:
	return folk.fetch.place_name(at) if folk != null and folk.fetch != null else "the street"


func _day() -> int:
	return folk.town_day() if folk != null else 1


func _hour() -> float:
	return folk.hour() if folk != null else 12.0


func _fact(key: String, value: Variant) -> void:
	StoryState.set_fact(key, value, _day(), _hour())


func _player() -> Node3D:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.get_first_node_in_group(&"player") as Node3D if tree else null


func _note(what: String, who: StringName, rid: int) -> void:
	trail.append([Engine.get_physics_frames(), what, String(who), rid])
	if trail.size() > 400:
		trail.pop_front()


## The town day `pid` last caught Harlan cheating at cards, or heard him called for it (#1483: his version
## of a `cheated` record), -1 if never. Asked as Harlan sits at the cards (ValleyFolk.refuses_you).
func caught_cheating(pid: StringName) -> int:
	var mine: Dictionary = versions.get(pid, {})
	var day := -1
	for r: Dictionary in records:
		if String(r.get("cards", "")) == "cheated" and (mine.has(r.id) or mine.has(str(r.id)) or mine.has(int(r.id))):
			day = maxi(day, int(r.day))
	return day


## For the bridge's `read news` and the tests: the records (the truth) and every version.
func report() -> Dictionary:
	var recs := []
	for r: Dictionary in records:
		recs.append({"id": r.id, "what": String(r.what), "who": String(r.who), "whom": String(r.whom), "first": String(r.first),
				"where": r.where, "day": r.day, "hour": snappedf(float(r.hour), 0.01), "shots": r.shots, "story": r.story})
	var vs := {}
	for pid: StringName in versions:
		var mine := {}
		for rid: int in (versions[pid] as Dictionary):
			var v := version_of(pid, rid)
			mine[str(rid)] = {"how": String(v.how), "by": String(v.by), "who": String(v.who), "whom": String(v.whom),
					"first": String(v.first), "shots": v.shots, "down": v.down, "dead": v.dead, "where": v.where, "wrong": v.wrong,
					"kind": String(kind_of(v))}
		vs[String(pid)] = mine
	return {"records": recs, "versions": vs, "talks": talks.size(), "yesterday": StoryState.get_fact("news.yesterday", ""),
			"harlan": StoryState.get_fact("news.harlan", "")}


# --- Saved (SaveGame, #1138) -------------------------------------------------------------------

## What a save keeps of the news: every record, everyone's version of each, what's been said. (The
## talks under way aren't: nobody's mid-sentence when you sleep.) Frames are kept as how long ago.
func save_dict() -> Dictionary:
	return {"records": HumanBody.plain(records), "versions": versions.duplicate(true), "said": HumanBody.plain(_said),
			"hour_told": _hour_told, "frame": Engine.get_physics_frames(), "rng": _rng.state,
			"began": _began.duplicate()}


func load_dict(d: Dictionary) -> void:
	var shift := Engine.get_physics_frames() - int(d.frame)
	records.clear()
	for saved: Dictionary in d.records:
		var r := saved.duplicate(true)
		r["frame"] = int(r.frame) + shift
		r["last_frame"] = int(r.last_frame) + shift
		r["body"] = null
		records.append(r)
	versions = (d.versions as Dictionary).duplicate(true)
	for pid: StringName in versions:
		for rid: Variant in versions[pid]:
			versions[pid][rid]["frame"] = int(versions[pid][rid].frame) + shift
	_said = (d.said as Dictionary).duplicate(true)
	_hour_told = int(d.hour_told)
	if d.has("rng"):  # the dice where they were (#1430), not reseeded: who gets which slot wrong goes on the same
		_rng.state = int(d.rng)
	_began = (d.get("began", {}) as Dictionary).duplicate()  # who's just told something (paced, on the folk's _ran)
	talks.clear()
