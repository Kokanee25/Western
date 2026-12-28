extends BridgeLab
## Free roam's small happenings (#993, TownHappenings): drive one, watch it end, read what the town says.
## `each_way.txt` plays each way once (settled, ignored, arrested, let go) and the next day's talk.

const HELP := {
	"hp_start": "hp_start dispute A B | pester MAN WOMAN | fight A B | theft THIEF OWNER [notice=0..1] [ends=walk|shove|fight] -> a happening started now with that cast (TownHappenings.start); notice: the owner's odds of seeing the thief; ends: how a dispute left alone ends",
	"hp_wait": "hp_wait S -> up to S game s till nothing's running (a dispute ended, a theft done); answers the latest history and lines",
	"hp_face": "hp_face [D] -> you D m (3) from the running dispute's middle (or the latest thief), facing it",
	"hp_read": "hp_read -> TownHappenings' report (due, running, open thefts, history, thieves) and the happen lines said lately",
	"hp_town": "hp_town -> what the town says: each townsman holding a happening's news, his line (TownNews.line_of) and his band of Harlan",
	"hp_plan": "hp_plan -> today planned again from its seed (TownHappenings.plan): what's due and when",
	"hp_prof": "hp_prof [S] -> the happenings' ms a frame over S s (Prof), and the top six systems",
	"hp_out": "hp_out [jail] -> out of saloon B's bar room by its corner door (the folk's own points, stepped a few metres at a time, waiting for whoever you're walking in to catch up: `walk` can't route out of a room); jail: on across to the jail's door",
}


func _folk() -> ValleyFolk:
	return get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk


func _hp() -> TownHappenings:
	var vf := _folk()
	return vf.happen if vf != null else null


func _lines(n := 12) -> Array:
	var vf := _folk()
	if vf == null:
		return []
	return (vf.heard as Array).filter(func(e: Array) -> bool:
		return String(e[1]).begins_with("happen.") or String(e[1]).begins_with("react.") or String(e[1]).begins_with("tank.")).slice(-n)


func _cmd_hp_start(a: Array) -> Dictionary:
	var hp := _hp()
	if hp == null or a.size() < 3:
		return {"ok": false, "error": HELP.hp_start}
	for w: String in a.slice(3):
		if w.begins_with("notice="):
			hp.d.theft.notice = float(w.substr(7))
		elif w.begins_with("ends="):
			hp.d.dispute.end_odds = {w.substr(5): 1.0}
	var ok := hp.start(String(a[0]), [StringName(String(a[1])), StringName(String(a[2]))])
	await physics_frames(2)
	if not ok:
		var why := {}
		for id: String in [String(a[1]), String(a[2])]:
			var vf := _folk()
			var m := vf.folk_man(StringName(id))
			why[id] = {"free": hp.is_free(StringName(id)), "state": String(vf.state.get(StringName(id), &"")),
					"block": vf.block_now(vf._person(StringName(id)), vf.hour()),
					"at": arr(m.global_position) if m != null else null}
		return {"ok": false, "error": "no cast", "why": why}
	return {"ok": true, "running": hp.report().running}


func _cmd_hp_wait(a: Array) -> Dictionary:
	var hp := _hp()
	var s := float(a[0]) if a.size() > 0 else 60.0
	var t := 0.0
	while t < s and hp != null and not hp.running.is_empty():
		await seconds(0.5)
		t += 0.5
	return {"waited": t, "running": hp.report().running if hp else [], "history": hp.history.slice(-2) if hp else [],
			"open": hp.open.slice(-1) if hp else [], "lines": _lines()}


func _cmd_hp_face(a: Array) -> Dictionary:
	var hp := _hp()
	if hp == null:
		return {"ok": false}
	var dd := float(a[0]) if a.size() > 0 else 3.0
	var at := Vector3.INF
	for h: Dictionary in hp.running:
		if h.kind in ["dispute", "pester", "fight"]:  # (#2038: the pestering and the fist fight too)
			at = h.at
	if at == Vector3.INF and not hp.open.is_empty():
		var m := _folk().folk_man(StringName(hp.open[-1].thief))
		if m != null:
			at = m.global_position
	if at == Vector3.INF:
		return {"ok": false, "error": "nothing running"}
	var from := player.global_position - at
	from.y = 0.0
	from = from.normalized() if from.length() > 0.1 else Vector3.BACK
	var to := at + from * dd
	to.y = _folk().floor_under(to.x, to.z, at.y)
	player.global_position = to
	player.velocity = Vector3.ZERO
	var look := at + Vector3.UP * 1.3 - (to + Vector3.UP * 1.6)
	player.rotation.y = atan2(-look.x, -look.z)
	await physics_frames(2)
	return {"ok": true, "at": arr(player.global_position), "d": snappedf(player.global_position.distance_to(at), 0.01)}


func _cmd_hp_read(_a: Array) -> Dictionary:
	var hp := _hp()
	if hp == null:
		return {"ok": false}
	var vf := _folk()
	var thieves := []
	for o: Dictionary in hp.open:
		var m := vf.folk_man(StringName(o.thief))
		thieves.append({"thief": o.thief, "known": o.known, "answered": o.answered, "state": String(vf.state.get(StringName(o.thief), &"")),
				"d": snappedf(m.global_position.distance_to(player.global_position), 0.01) if m != null else -1.0,
				"faced": TownLaw.faced(player, m, float(hp.d.theft.lead_m)) if m != null else false})
	return {"happen": hp.report(), "lines": _lines(20), "law": vf.law.report() if vf.law != null else {},
			"thieves": thieves, "g_takes": vf.shout_words(player)}


func _cmd_hp_town(_a: Array) -> Dictionary:
	var vf := _folk()
	if vf == null or vf.news == null:
		return {"ok": false}
	var out := []
	for pid: StringName in vf.news.versions:
		for rid: int in (vf.news.versions[pid] as Dictionary):
			var v: Dictionary = vf.news.version_of(pid, rid)
			var r: Dictionary = vf.news.record(rid)
			if v.is_empty() or (String(r.get("happen", "")) == "" and String(r.get("law", "")) == "" and not r.get("fight", false)):
				continue
			out.append({"who": String(pid), "rid": rid, "kind": String(TownNews.kind_of(v)), "how": String(v.how),
					"says": vf.news.line_of(pid, rid), "to_you": vf.news.line_of(pid, rid, TownNews.HARLAN),
					"band": String(vf.regard.band(pid)) if vf.regard != null and vf.regard.has_method(&"band") else ""})
	return {"day": vf.town_day(), "hour": snappedf(vf.hour(), 0.01), "told": out}


func _cmd_hp_plan(_a: Array) -> Dictionary:
	var hp := _hp()
	if hp == null:
		return {"ok": false}
	hp.due.clear()
	return {"due": hp.plan(_folk().town_day())}


func _cmd_hp_out(a: Array) -> Dictionary:
	var vf := _folk()
	if vf == null or vf.places == null:
		return {"ok": false}
	var pts: Array[Vector3] = []
	for n: String in ["saloonb_front_in", "saloonb_corner_inside", "saloonb_corner_in", "saloonb_corner_out", "saloon"]:
		if vf.places.has(StringName(n)):
			pts.append(vf.places.at(StringName(n)))
	# (From the bar, along the front: straight at the corner is through the card tables, and a bound man keeps to your steps.)
	if vf.places.has(&"saloonb_bar_front") and not pts.is_empty() and player.global_position.distance_to(vf.places.at(&"saloonb_bar_front")) < player.global_position.distance_to(pts[0]) + 2.0:
		pts.push_front(vf.places.at(&"saloonb_bar_front"))
	if a.size() > 0 and String(a[0]) == "jail" and vf.law != null:
		var from: Vector3 = pts[-1] if not pts.is_empty() else player.global_position
		var to := vf.law.jail_door()
		var n := int(ceil(from.distance_to(to) / 3.0))
		for k in range(1, n + 1):
			pts.append(from.lerp(to, float(k) / n))
	var hops: Array[Vector3] = []
	var last := player.global_position
	for at: Vector3 in pts:
		var n := maxi(1, int(ceil(Vector2(at.x - last.x, at.z - last.z).length() / 2.5)))
		for k in range(1, n + 1):
			hops.append(last.lerp(at, float(k) / n))
		last = at
	pts = hops
	var led: Array = vf.law.report().led if vf.law != null else []
	var legs := []
	for at: Vector3 in pts:
		var p := at
		p.y = vf.floor_under(at.x, at.z, at.y + 0.5)
		var back := player.global_position - p
		back.y = 0.0
		player.global_position = p
		player.velocity = Vector3.ZERO
		if back.length() > 0.1:
			player.rotation.y = atan2(back.x, back.z)  # (facing on, the man behind)
		var waited := 0.0
		while waited < 15.0:
			var m := _bound() if led.is_empty() else vf.folk_man(StringName(led[0]))
			if m == null or m.global_position.distance_to(player.global_position) < 3.0:
				break
			await seconds(0.25)
			waited += 0.25
		legs.append([arr(p), waited])
		led = vf.law.report().led
	return {"legs": legs, "at": arr(player.global_position), "led": vf.law.report().led, "kept": vf.law.kept.keys()}


## The man whose hands you've bound and who's following you (an arrest walked in keeps to your steps: #2292), or null.
func _bound() -> HumanBody:
	for m: Node in get_tree().get_nodes_in_group(&"people"):
		var b := m.get_node_or_null(^"Brain") as OutlawBrain
		if b != null and b.mood == OutlawBrain.Mood.SURRENDERED and b.arrested_by == player and b.follow \
				and (m as Node3D).global_position.distance_to(player.global_position) < 40.0:
			return m as HumanBody
	return null


## hp_prof [S] (#2038): the happenings' own cost a frame over S s (Prof, as F3 times it), and the frame's.
func _cmd_hp_prof(a: Array) -> Dictionary:
	var s := float(a[0]) if a.size() > 0 else 3.0
	var was := Prof.on
	Prof.on = true
	Prof.roll()
	var f0 := Engine.get_physics_frames()
	await seconds(s)
	var n := maxi(Engine.get_physics_frames() - f0, 1)
	Prof.roll()  # (with F3 shut nothing counts Prof's frames: its per_frame is the window's sum, divided here)
	Prof.on = was
	return {"physics_frames": n, "happenings_ms": snappedf(float(Prof.per_frame.get(&"happenings", 0.0)) / n, 0.0001),
			"people_ms": snappedf(float(Prof.per_frame.get(&"people", 0.0)) / n, 0.001)}
