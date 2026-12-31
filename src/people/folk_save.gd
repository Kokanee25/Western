class_name FolkSave
extends RefCounted
## ValleyFolk's save (#1365, split from valley_folk.gd, moves only): what a save keeps of the town's
## day (`save_dict`) and putting it back (`load_dict`, `load_laid`); the shape unchanged.

## The town's people it works for: the node others call, which holds the state.
var vf: ValleyFolk


func _init(folk: ValleyFolk) -> void:
	vf = folk


# --- Saved (SaveGame, #1138) -------------------------------------------------------------------

## What a save keeps of the town's day: who's a body in the world and who's a row on the book, the
## dead and the buried, who's laid out where, who an act sent off, the hands you've played. (The
## acts themselves aren't kept: nobody sleeps in the middle of one; a man an act had goes back to
## his day.)
func save_dict() -> Dictionary:
	var lay := {}
	for id: StringName in vf.laid:
		lay[id] = {"place": String(vf.laid[id].place), "at": vf.laid[id].at}
	var here: Array[StringName] = []
	for id: StringName in vf.people:
		if vf.roster.folk_man(id) != null:
			here.append(id)
	# (The order men came into the world isn't kept: a load brings them in its own. By name: a
	# StringName's own order is its pointer's.)
	here.sort_custom(func(x: StringName, y: StringName) -> bool: return String(x) < String(y))
	# The dead not yet taken away (#1051): since when, and whether anyone's seen them.
	var dead := {}
	for id: StringName in vf.dead_out:
		dead[id] = {"since": vf.dead_out[id].since, "day": vf.dead_out[id].day, "seen": vf.dead_out[id].seen}
	var out := {"state": vf.state.duplicate(), "here": here, "book": vf.book.rows.duplicate(true), "laid": lay,
			"gone_for_good": vf.gone_for_good.duplicate(), "kept_out": vf.kept_out.duplicate(), "hands": vf._your_hands,
			"news": vf.news.save_dict() if vf.news else {}, "news_day": vf._news_day, "dead_out": dead,
			"kept": vf.kept.duplicate(true), "regard": vf.regard.save_dict() if vf.regard else {},
			"overheard": vf.overheard.save_dict() if vf.overheard else {},
			"drunk": vf.drunk.to_dict() if vf.drunk else {}, "law": vf.law.to_dict() if vf.law else {}, "happen": vf.happen.to_dict() if vf.happen else {},
			"manners": vf.manners.to_dict() if vf.manners else {}, "notes": vf.notes.to_dict() if vf.notes else {},
			"barks": vf.barks.to_dict() if vf.barks else {}, "badge": vf.badge.to_dict() if vf.badge else {},
			"quirks": vf.quirks.to_dict() if vf.quirks else {},
			# What a load needs to go on as the day would have (#1430): the folk's clock (the stamps in
			# the rounds, the barks and the drunk are on it), the run's seed (stays, the barks' timing),
			# where each man is in his round, how far each talk set has got, how often each man spoke.
			"ran": vf._ran, "run_seed": vf.run_seed, "legs": vf._legs.duplicate(true),
			"said_n": vf._said_n.duplicate(), "said_by": vf._said_by.duplicate()}
	# The holes told and held against you (#1495), only once there are any (an older save's shape kept).
	if vf.holes and not (vf.holes.told.is_empty() and vf.holes.charged.is_empty()):
		out["holes"] = vf.holes.save_dict()
	return out


## A save's town day put back on a fresh town, before its people's bodies are (`SaveGame.apply`):
## the same men in the world (each at his spot: the body's own place follows) and on the book.
func load_dict(d: Dictionary) -> void:
	if not vf.daybook._ready_once():
		vf.roster._prebuild()
	load_minds(d)
	vf.dead_out.clear()
	for id: StringName in d.get("dead_out", {}):
		var e: Dictionary = d.dead_out[id]
		vf.dead_out[id] = {"since": e.since, "day": e.day, "seen": e.seen, "undertaker": false, "sent": 0.0}
	vf._last_hour = NAN
	vf._look = 0.0
	vf.daybook._step(0.0)
	var here: Array = d.here
	for id: StringName in vf.people.keys():
		if not here.has(id):
			vf.roster._gone(id, true)
	for id: StringName in here:
		if vf.roster.folk_man(id) == null and not vf.roster._person(id).is_empty():
			if vf.roster._person(id).has("act"):
				vf.roster.take(id, vf.roster.door(FolkRoster.home_of(vf.roster._person(id))), Vector3.FORWARD)
			else:
				vf.roster._bring(vf.roster._person(id), false)
	for id: StringName in vf.gone_for_good:
		var man := vf.roster.folk_man(id)
		vf.people.erase(id)
		if man:
			man.queue_free()
	for id: StringName in d.state:
		var st: StringName = d.state[id]
		if st in [&"act", &"called"]:
			st = &"in" if here.has(id) else &"out"
		vf.state[id] = st
	vf.book.rows = (d.book as Dictionary).duplicate(true)


## The town's minds from a save (`load_dict`'s first half; the social lab's save check calls it too,
## #1430): the news, regard, barks, the drunk, the law, manners, the folk's clock, rounds and talk.
## A key an older save lacks loads as a fresh town has it.
func load_minds(d: Dictionary) -> void:
	if d.has("run_seed"):
		vf.run_seed = int(d.run_seed)
		if vf.room:
			vf.room.rng.seed = 1157 + vf.run_seed
	if d.has("ran"):
		vf._ran = float(d.ran)  # the clock last_said, the legs and the drunk's times are stamped on
	vf._legs = (d.get("legs", {}) as Dictionary).duplicate(true)
	vf._said_n = (d.get("said_n", {}) as Dictionary).duplicate()
	vf._said_by = (d.get("said_by", {}) as Dictionary).duplicate()
	vf.gone_for_good = (d.gone_for_good as Dictionary).duplicate()
	vf.kept_out = (d.kept_out as Dictionary).duplicate()
	vf._your_hands = int(d.hands)
	if vf.news and not (d.get("news", {}) as Dictionary).is_empty():
		vf.news.load_dict(d.news)
	vf._news_day = int(d.get("news_day", -1))
	if vf.regard:
		vf.regard.load_dict(d.get("regard", {}))
	if vf.overheard:
		vf.overheard.load_dict(d.get("overheard", {}))
	if vf.barks:  # an older save without it: nothing said or heard yet
		vf.barks.from_dict(d.get("barks", {}))  # who's said and heard what today (#1426); before the drunk's own said_ever
	if vf.drunk:
		vf.drunk.from_dict(d.get("drunk", {}))
	if vf.law:
		vf.law.from_dict(d.get("law", {}))  # the jail's book (#1433)
	if vf.happen:
		vf.happen.from_dict(d.get("happen", {}))  # the thieves' tally, what happened (#993)
	if vf.manners:
		vf.manners.from_dict(d.get("manners", {}))  # who holds what manners against whom (#1274)
	if vf.badge:
		vf.badge.from_dict(d.get("badge", {}))  # what the doctor's heard of you (#2231)
	if vf.quirks:
		vf.quirks.from_dict(d.get("quirks", {}))  # the barrel, payday's droppings (#2154)
	if vf.notes:
		vf.notes.from_dict(d.get("notes", {}))
	if vf.holes:
		vf.holes.load_dict(d.get("holes", {}))  # the holes told and held against you (#1495)
	vf.kept = (d.get("kept", {}) as Dictionary).duplicate(true)


## The save's dead laid out again under their sheets, once their bodies lie as saved.
func load_laid(d: Dictionary) -> void:
	for id: StringName in d.laid:
		if vf.roster.folk_man(id) != null:
			vf.indoors.lay_out(id, StringName(String(d.laid[id].place)))
