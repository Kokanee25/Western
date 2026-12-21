class_name ContinuityLedger
extends RefCounted
## The continuity soak's ledger (#2078; tools/continuity_soak.gd, docs/layout/the-soak.md "The continuity soak"):
## what the world holds before you sleep, written down, and checked against the world after the night, the save and
## the reload. Each rule is DESIGN's or Sean's:
##   - `dead`: the dead stay dead (no living body with his id, his folk state dead or buried, his stage not lost,
##     his grave the same) and nobody's back who shouldn't be (`gone` kept);
##   - `wounds`: a man's wounds stay (#2025 A2: NPCs keep theirs; a man dead in the night is in `dead`); the player
##     heals (A2: no more wounds than he went to bed with) and is alive;
##   - `teeth`: a lost tooth stays till the morning sweep (#2025 B2): none on the ground by morning;
##   - `structures`: broken members and holes stay broken (DESIGN §7: nothing mends; a fire may take more);
##   - `news`: every record the town held, and each man's version of it (who, whom, dead), the same; small news
##     he was only told may fade overnight (TownNews.overnight);
##   - `book`: people where their day book puts them (a man the book has out is in the world; each man in the
##     world is out on the book).
## `take` reads a live world; `check(before, after)` gives the failures, each [rule, who, what].

## A version's slots that must come back as they were.
const VERSION_SLOTS := ["how", "who", "whom", "down", "dead"]


static func take(tree: SceneTree) -> Dictionary:
	var folk := tree.get_first_node_in_group(&"valley_folk") as ValleyFolk
	var out := {"dead": {}, "alive": {}, "gone": [], "player": {}, "teeth": 0, "structures": {}, "records": {}, "versions": {},
			"book_out": [], "in_world": []}
	var clock := tree.get_first_node_in_group(&"day_cycle") as DayCycle
	if clock:
		out["day"] = clock.day
		out["hour"] = clock.time_of_day
	# The people: in the world, and on the folk's book.
	for n: Node in tree.get_nodes_in_group(&"people"):
		var man := n as HumanBody
		if man == null or not man.is_inside_tree() or man.is_queued_for_deletion() or man.person_id == &"":
			continue
		var id := String(man.person_id)
		if man.physiology != null and not man.physiology.alive:
			out.dead[id] = {"body": true}
		else:
			out.alive[id] = {"wounds": man.wounds.size()}
			out.in_world.append(id)
	if folk != null:
		for id: StringName in folk.state:
			var st := String(folk.state[id])
			if st in ["dead", "buried"]:
				var d: Dictionary = out.dead.get(String(id), {})
				d["state"] = st
				d["stage"] = BodyStages.stage_of(String(id))
				d["grave"] = not BodyStages.grave(String(id)).is_empty()
				out.dead[String(id)] = d
			elif st in ["in", "coming"]:
				out.book_out.append(String(id))
		for id: StringName in folk.kept:  # (hurt men indoors: their bodies on the book)
			var body: Variant = (folk.kept[id] as Dictionary).get("body") if folk.kept[id] is Dictionary else null
			if body is Dictionary and not out.alive.has(String(id)):
				out.alive[String(id)] = {"wounds": ((body as Dictionary).get("wounds", []) as Array).size(), "kept": true}
		out.gone = folk.gone_for_good.keys().map(func(x: Variant) -> String: return String(x))
		if folk.news != null:
			for r: Dictionary in folk.news.records:
				var best := 0.0
				for pid: StringName in folk.news.versions:
					var v := folk.news.version_of(pid, int(r.id))
					if not v.is_empty():
						best = maxf(best, TownNews.size_of(v))
				out.records[str(r.id)] = {"what": String(r.what), "who": String(r.who), "whom": String(r.whom), "happen": String(r.get("happen", "")),
						"small": best < TownNews.OVERNIGHT}
			for pid: StringName in folk.news.versions:
				var mine := {}
				for rid: Variant in folk.news.versions[pid]:
					var v: Dictionary = folk.news.versions[pid][rid]
					var slots := {}
					for k: String in VERSION_SLOTS:
						slots[k] = str(v.get(k, ""))
					mine[str(rid)] = slots
				out.versions[String(pid)] = mine
	var p := tree.get_first_node_in_group(&"player") as Player
	if p != null and p.wounds != null:
		out.player = {"alive": p.wounds.physiology.alive, "wounds": int(p.wounds.physiology.wounds)}
	for t: Node in tree.root.find_children("Tooth", "RigidBody3D", true, false):
		if t.is_inside_tree() and not t.is_queued_for_deletion():
			out.teeth = int(out.teeth) + 1
	for s: Node in tree.get_nodes_in_group(&"structures"):
		if s is Structure and (s as Structure).maybe_changed():
			var sd := (s as Structure).to_dict()
			if not Structure.untouched(sd):
				out.structures[String(sd.id)] = {"broken": (sd.broken as Array).map(func(x: Variant) -> String: return String(x)),
						"holes": (sd.holes as Dictionary).keys().map(func(x: Variant) -> String: return String(x))}
	return out


## The failures, [rule, who, what]: `after` the world after the night and the reload (and the next day's start).
## `morning`: the sweep's had its hour (teeth). `book`: check the day book (after the folk have stepped).
static func check(before: Dictionary, after: Dictionary, morning := true, book := true) -> Array:
	var out := []
	# The dead stay dead; nobody back.
	for id: String in before.dead:
		var b: Dictionary = before.dead[id]
		var a: Dictionary = after.dead.get(id, {})
		if after.alive.has(id) and not (after.alive[id] as Dictionary).get("kept", false):
			out.append(["dead", id, "dead before the night, alive in the world after it"])
		elif a.is_empty():
			out.append(["dead", id, "dead before the night, not on the book after it"])
		elif b.has("state") and not String(a.get("state", "")) in ["dead", "buried"]:
			out.append(["dead", id, "the book has him %s" % a.get("state", "?")])
		else:
			if String(b.get("stage", "")) != "" and String(a.get("stage", "")) == "":
				out.append(["dead", id, "his body's stage (%s) lost" % b.stage])
			if bool(b.get("grave", false)) and not bool(a.get("grave", false)):
				out.append(["dead", id, "his grave lost"])
	for id: String in before.gone:
		if not (after.gone as Array).has(id):
			out.append(["dead", id, "gone for good before the night, not after"])
		if (after.in_world as Array).has(id):
			out.append(["dead", id, "gone for good, back in the world"])
	# Wounds: kept on the town's men; the player alive, not worse.
	for id: String in before.alive:
		var n := int((before.alive[id] as Dictionary).get("wounds", 0))
		if n == 0 or after.dead.has(id):
			continue
		if not after.alive.has(id):
			continue  # (on the book and not out: nothing to see of him; his body's kept: test_sleep)
		var m := int((after.alive[id] as Dictionary).get("wounds", 0))
		if m < n:
			out.append(["wounds", id, "%d wounds before the night, %d after (#2025 A2: NPCs keep theirs)" % [n, m]])
	if not (before.player as Dictionary).is_empty():
		if not bool((after.player as Dictionary).get("alive", false)):
			out.append(["wounds", "harlan", "dead after the night"])
		elif int((after.player as Dictionary).get("wounds", 0)) > int(before.player.wounds):
			out.append(["wounds", "harlan", "more wounds after the night (%d) than before (%d)" % [after.player.wounds, before.player.wounds]])
	if morning and int(after.teeth) > 0:
		out.append(["teeth", "", "%d teeth still on the ground in the morning (#2025 B2: swept)" % after.teeth])
	# Structures: nothing mends.
	for sid: String in before.structures:
		var b: Dictionary = before.structures[sid]
		var a: Dictionary = after.structures.get(sid, {"broken": [], "holes": []})
		for mid: String in b.broken:
			if not (a.broken as Array).has(mid):
				out.append(["structures", sid, "%s broken before the night, whole after" % mid])
		for mid: String in b.holes:
			if not (a.holes as Array).has(mid) and not (a.broken as Array).has(mid):
				out.append(["structures", sid, "%s's holes gone" % mid])
	# The news, and each man's memory of it.
	for rid: String in before.records:
		var r: Dictionary = before.records[rid]
		var a: Dictionary = after.records.get(rid, {})
		if a.is_empty():
			out.append(["news", "", "record %s (%s) lost" % [rid, r.what]])
			continue
		for k: String in ["who", "whom", "happen"]:
			if String(a.get(k, "")) != String(r.get(k, "")):
				out.append(["news", "", "record %s's %s: %s, then %s" % [rid, k, r.get(k), a.get(k)]])
		if String(r.what) == "killing" and String(a.what) != "killing":
			out.append(["news", "", "record %s a killing, then %s" % [rid, a.what]])
	for pid: String in before.versions:
		if before.dead.has(pid):
			continue  # (dead men tell no tales: TownNews drops theirs)
		for rid: String in before.versions[pid]:
			var v: Dictionary = before.versions[pid][rid]
			var w: Dictionary = (after.versions.get(pid, {}) as Dictionary).get(rid, {})
			if w.is_empty():
				if String(v.get("how", "")) == "told" and bool((before.records.get(rid, {}) as Dictionary).get("small", false)):
					continue  # (small news, only told, fades overnight: TownNews.overnight's rule)
				out.append(["news", pid, "forgot record %s" % rid])
				continue
			for k: String in ["who", "whom", "dead"]:
				if String(w.get(k, "")) != String(v.get(k, "")):
					out.append(["news", pid, "record %s's %s: %s, then %s" % [rid, k, v.get(k), w.get(k)]])
	# The day book.
	if book:
		for id: String in after.book_out:
			if not (after.in_world as Array).has(id) and not after.alive.has(id):
				out.append(["book", id, "out on his day book, not in the world"])
			if after.dead.has(id):
				out.append(["book", id, "out on his day book, and dead"])
	return out


## The failures by rule: {rule: count}.
static func counts(failures: Array) -> Dictionary:
	var out := {}
	for f: Array in failures:
		out[f[0]] = int(out.get(f[0], 0)) + 1
	return out
