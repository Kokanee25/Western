extends BridgeLab
## The long run's bridge commands (#2206): an evening of free roam played through the dev bridge.
## `lr_eval` reads the running game (debug builds only, as the whole bridge is); `lr_evening` is the
## evening at a glance for the play log (docs/playtests/long-run/).

const HELP := {
	"lr_eval": "lr_eval EXPR -> a GDScript expression's value against the running game (names: player, folk, main, tree, story, bridge); for finding out why, never for play",
	"lr_badge": "lr_badge [off] -> the deputy's badge on you (the story's fact `nolaw.deputy`, as free roam has it after the sheriff's death; the bridge runs with the missions off, so it's never given)",
	"lr_fight": "lr_fight MAN STYLE [MAX_S] -> a fist fight with MAN (`try brawl`) played by a fixed style and timed tick by tick: jab (a tap each 0.6 s), hay (wound haymakers), jabhay (a jab, then haymakers at a man who's fighting), guard (cover through his swing, jab in the opening after it), still (one jab, then nothing), cover (one jab, then the guard held). Answers its length, how it ended, press-to-hit times, blows each way and the events in order. Stand in reach of him first (walk MAN)",
	"lr_way": "lr_way X Y Z X2 Y2 Z2 -> what the town's walk test says of the straight way between two points (walkable, its three parts, the ground's height along it each metre, and the route the places give): why a man took the way he did",
	"lr_refused": "lr_refused [N] -> the last N lines Speech turned down (who, the line's key, why): a line the town's log calls said that nobody heard",
	"lr_silences": "lr_silences [all|table|KIND|off|on|clear] [N] -> what someone saw and nobody spoke to within a few seconds (#2233, TownMoments): the last N silences (what, the hour, who did it to whom, where, who saw), `all` the answered ones too, or one KIND; `table` each kind's count against how often it met a line; `off`|`on`: TownSilences' own lines (off: the town as it was); `clear`: the list from now",
	"lr_table": "lr_table TO [EVERY_MIN] -> run the clock from now to the hour TO (past midnight: 25.5), a row each EVERY_MIN clock minutes (10): who's out of doors on Main Street (and doing what, by whose door), who's in the bar room, what happened (TownHappenings' log) and how many lines were said since the last row; you stand where you are (#2238)",
	"lr_evening": "lr_evening -> the evening at a glance: day, weekday, hour, who's in the saloon and on the street, what's running, what's planned, the lines said since the last call",
}

var _heard_from := 0


func _folk() -> ValleyFolk:
	return get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk


func _cmd_lr_eval(a: Array) -> Dictionary:
	var src := " ".join(a)
	var e := Expression.new()
	var names := PackedStringArray(["player", "folk", "main", "tree", "story", "bridge"])
	if e.parse(src, names) != OK:
		return {"ok": false, "error": e.get_error_text()}
	var v: Variant = e.execute([player, _folk(), main, get_tree(), StoryState, bridge], self, true)
	if e.has_execute_failed():
		return {"ok": false, "error": e.get_error_text()}
	return {"value": _plain(v)}


func _cmd_lr_way(a: Array) -> Dictionary:
	if a.size() < 6:
		return {"ok": false, "error": "lr_way X Y Z X2 Y2 Z2"}
	var folk := _folk()
	var from := Vector3(float(a[0]), float(a[1]), float(a[2]))
	var to := Vector3(float(a[3]), float(a[4]), float(a[5]))
	var space := folk.get_world_3d().direct_space_state
	var none: Array[RID] = []
	var low := minf(from.y, to.y)
	var ground: Array = []
	var n := maxi(1, int(ceil(from.distance_to(to))))
	for i in n + 1:
		var p := from.lerp(to, float(i) / n)
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 8.0, p.z), Vector3(p.x, p.y - 1.0, p.z), Layers.STAND, none)
		var hit := space.intersect_ray(q)
		ground.append(snappedf((hit.position as Vector3).y, 0.01) if not hit.is_empty() else -99.0)
	var route: Array = []
	for v: Vector3 in folk.places.route_to_point(space, from, to, none):
		route.append([snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)])
	return {"walkable": Waypoints._walkable(space, from, to, none),
			"centre_blocked": Waypoints._centre_blocked(space, Vector3(from.x, low, from.z), Vector3(to.x, low, to.z), none),
			"path_clear": Cover.path_clear(space, Vector3(from.x, low, from.z), Vector3(to.x, low, to.z), none, Waypoints.WIDTH),
			"no_step_up": Waypoints._no_step_up(space, from, to, none), "ground_from_above": ground, "route": route}


func _cmd_lr_refused(a: Array) -> Dictionary:
	var n := int(a[0]) if a.size() > 0 else 10
	var rows: Array = []
	for r: Dictionary in Speech.refused.slice(-n):
		rows.append("%.1f %s %s: %s" % [float(r.t), r.who, r.key, r.why])
	return {"refused": rows, "of": Speech.refused.size()}


func _cmd_lr_silences(a: Array) -> Dictionary:
	var vf := _folk()
	if vf == null or vf.moments == null:
		return {"ok": false, "error": "no valley folk (the valley: --world=valley)"}
	var what := String(a[0]) if a.size() > 0 else ""
	if what in ["on", "off", "clear"]:
		if what == "clear":
			vf.moments.log.clear()
		elif vf.moments.silences != null:
			vf.moments.silences.on = what == "on"
		return {"silences": what}
	var n := int(a[1]) if a.size() > 1 else (int(what) if what.is_valid_int() else 30)
	var done: Array = vf.moments.log.filter(func(m: Dictionary) -> bool: return m.done)
	if what == "table":
		return {"moments": done.size(), "table": TownMoments.table_of(done).map(func(r: Dictionary) -> String:
				return "%s%s | seen %d | spoke %d | silent %d (other talk %d) | %s" % [r.kind, "" if r.sub == "" else " (%s)" % r.sub, r.seen, r.spoke, r.silent, r.talk, ", ".join((r["keys"] as Dictionary).keys())])}
	var rows := done.filter(func(m: Dictionary) -> bool:
		return what == "all" or (m.line == "" if what == "" or what.is_valid_int() else m.kind == what))
	return {"moments": done.size(), "rows": rows.slice(-n).map(TownMoments.row_text)}


func _cmd_lr_badge(a: Array) -> Dictionary:
	if a.size() > 0 and String(a[0]) == "off":
		StoryState.clear("nolaw.deputy")
	else:
		StoryState.set_fact("nolaw.deputy", true)
	return {"deputy": StoryState.has_fact("nolaw.deputy")}


func _plain(v: Variant, depth := 0) -> Variant:
	if depth > 4:
		return str(v)
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[str(k)] = _plain(v[k], depth + 1)
		return out
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return _plain(x, depth + 1))
	if v is Vector3:
		return arr(v)
	if v is bool or v is int or v is float or v is String or v == null:
		return v
	return str(v)


func _cmd_lr_evening(_a: Array) -> Dictionary:
	var vf := _folk()
	if vf == null:
		return {"ok": false, "error": "no valley folk (the valley: --world=valley)"}
	var day := vf.town_day()
	var out := {"day": day, "hour": snappedf(vf.hour(), 0.01), "weekday": Calendar.weekday_name(day), "kind": String(vf.day_kind(day))}
	var bodies: Array = []
	for n: Node in get_tree().get_nodes_in_group(&"people"):
		var m := n as HumanBody
		if m != null:
			bodies.append("%s%s" % [m.name, "" if m.physiology.alive else " (dead)"])
	out["bodies"] = bodies
	out["in_room"] = (vf.room.ins as Array).map(func(x: StringName) -> String: return String(x)) if vf.room != null else []
	if vf.happen != null:
		out["running"] = (vf.happen.running as Array).map(func(h: Dictionary) -> String: return String(h.kind))
		out["due"] = (vf.happen.due as Array).map(func(x: Dictionary) -> String: return "%s@%.1f" % [x.kind, float(x.h)])
	var said: Array = (vf.heard as Array).slice(_heard_from)
	_heard_from = (vf.heard as Array).size()
	out["said"] = said.map(func(e: Variant) -> String: return str(e))
	return out


## A fist fight played by a fixed style, measured (#2206: the brawl judged by what can be measured).
func _cmd_lr_fight(a: Array) -> Dictionary:
	var man := person(String(a[0])) if a.size() > 0 else null
	var style := String(a[1]) if a.size() > 1 else "jab"
	var max_s := float(a[2]) if a.size() > 2 else 60.0
	var b: TryBrawl = player.brawl
	if man == null or b == null or not style in ["jab", "hay", "jabhay", "guard", "still", "cover"]:
		return {"ok": false, "error": "lr_fight MAN jab|hay|jabhay|guard|still|cover [MAX_S] (needs --try=brawl)"}
	var dt := 1.0 / Engine.physics_ticks_per_second
	var t := 0.0
	var seen := b.log.size()
	var ev: Array = []
	var release := {"fire": -1.0, "crouch": -1.0}
	var next := 0.3
	var press_t := -1.0
	var hits: Array = []
	var count := {"landed": 0, "miss": 0, "hit_you": 0, "blocked": 0, "his_swings": 0, "friend": 0, "laid_out": 0, "put_down": 0}
	var engaged := false
	var over_at := -1.0
	var swinging := false
	var opened := false
	var first := true
	var said_from := _folk().heard.size() if _folk() != null else 0
	while t < max_s:
		if is_instance_valid(man) and not man.limp and man.parts.has(&"head"):
			bridge._face((man.parts[&"head"] as Node3D).global_position)
		var foe: TryBrawlFoe = b.foes.get(man.get_instance_id())
		var his := foe != null and foe.swing_t >= 0.0
		if his and not swinging:
			count.his_swings += 1
			ev.append([snappedf(t, 0.01), "his_swing"])
		if swinging and not his:
			opened = true  # his swing's done (or knocked out of him): the opening
		swinging = his
		for k: String in release:
			if float(release[k]) >= 0.0 and t >= float(release[k]):
				Input.action_release(k)
				release[k] = -1.0
		var can := float(release.fire) < 0.0 and t >= next and b.up > 0.5 and not (is_instance_valid(man) and man.limp)
		var act := ""
		match style:
			"jab":
				act = "tap" if can else ""
			"hay":
				act = "hold" if can else ""
			"jabhay":
				act = ("tap" if first else "hold") if can else ""
			"still", "cover":
				act = "tap" if can and first else ""
				if style == "cover" and not first and float(release.crouch) < 0.0:
					Input.action_press(&"crouch")
					release.crouch = max_s + 1.0
			"guard":
				if his and float(release.crouch) < 0.0:
					Input.action_press(&"crouch")
					release.crouch = t + 5.0
				elif not his and float(release.crouch) >= 0.0:
					release.crouch = t  # up out of it as his swing ends
				act = "tap" if can and (first or opened) and not his and not player.is_crouching else ""
		if act != "":
			Input.action_press(&"fire")
			release.fire = t + (0.05 if act == "tap" else 0.6)
			next = t + (0.6 if act == "tap" else 1.3)
			press_t = t
			first = false
			opened = false
		await physics_frames(1)
		t += dt
		while seen < b.log.size():
			var e: Array = b.log[seen]
			seen += 1
			ev.append([snappedf(t, 0.01)] + e.map(func(x: Variant) -> Variant: return _plain(x)))
			var k := String(e[0])
			if count.has(k):
				count[k] += 1
			if k in ["landed", "miss", "knuckles", "pulled"] and press_t >= 0.0:
				hits.append(snappedf(t - press_t, 0.001))
				press_t = -1.0
			if k == "engaged":
				engaged = true
		if engaged and b.foes.is_empty():
			if over_at < 0.0:
				over_at = t
			if t - over_at > 2.0:
				break
		elif not b.foes.is_empty():
			over_at = -1.0
	for k: String in release:
		Input.action_release(k)
	var foe_now: TryBrawlFoe = b.foes.get(man.get_instance_id())
	var said: Array = []
	if _folk() != null:
		for h: Array in _folk().heard.slice(said_from):
			said.append("%s: %s" % [h[0], h[2]])
	return {"man": String(a[0]), "style": style, "ended": over_at >= 0.0, "length_s": snappedf(over_at if over_at >= 0.0 else t, 0.1),
			"press_to_hit_s": hits, "count": count, "his_will": snappedf(foe_now.will, 0.01) if foe_now != null else -1.0,
			"his_state": String(foe_now.state) if foe_now != null else "out of it",
			"him": "down" if man.limp else ("out cold" if not man.physiology.is_conscious() else "standing"),
			"you": "on the floor" if player.wounds != null and not player.wounds.physiology.is_conscious() else "standing", "head_j": snappedf(b.head_j, 1.0),
			"said": said, "events": ev.slice(0, 80)}


## Who's out of doors and who's in the bar room, every so many clock minutes (#2238: the street at dusk, the
## saloon's last hour). A row's people are who was seen there at any look (each half second) since the row before.
func _cmd_lr_table(a: Array) -> Dictionary:
	var vf := _folk()
	if vf == null or a.is_empty():
		return {"ok": false, "error": "lr_table TO [EVERY_MIN] (the valley: --world=valley)"}
	var every := (float(a[1]) if a.size() > 1 else 10.0) / 60.0
	var base := vf.hour()
	var to := float(a[0]) - base
	if to <= 0.0:
		to += 24.0
	var rows: Array = []
	var log_from := vf.happen.log.size()
	var said_from := vf.heard.size()
	var ran := 0.0
	var row_at := 0.0
	var last := base
	var street := {}
	var room := {}
	while ran < to:
		await physics_frames(30)
		var h := vf.hour()
		ran += fposmod(h - last, 24.0)
		last = h
		for id: StringName in vf.people:
			var m := vf.folk_man(id)
			if m == null or not m.visible or not m.is_inside_tree():
				continue
			var by := _by(vf, m.global_position)
			if by == "bar room":
				room[String(id)] = true
			elif by != "":
				street[String(id)] = "%s %s" % ["%s" % vf.state.get(id), by]
		if ran >= row_at + every or ran >= to:
			var said: Array = vf.heard.slice(said_from)
			rows.append({"from": snappedf(fposmod(base + row_at, 24.0), 0.01), "street": street.duplicate(), "room": room.keys(),
					"happened": (vf.happen.log as Array).slice(log_from).map(func(e: Variant) -> String: return str(e)),
					"lines": said.size(), "said": said.map(func(e: Variant) -> String: return "%s: %s" % [e[0], e[2]] if e is Array and (e as Array).size() > 2 else str(e))})
			print("[lr_table] ", JSON.stringify(rows[-1]))  # (as it goes, to build/bridge/godot.log)
			log_from = vf.happen.log.size()
			said_from = vf.heard.size()
			row_at += every
			street.clear()
			room.clear()
	return {"day": vf.town_day(), "weekday": Calendar.weekday_name(vf.town_day()), "rows": rows}


## Where a man stands: "bar room", the lot whose door he's nearest on Main Street, or "" (indoors, or off it).
func _by(vf: ValleyFolk, at: Vector3) -> String:
	if vf.room != null and vf.room.inside(at, 0.3):
		return "bar room"
	var best := 9.0
	var by := ""
	for lot: String in ["hotel", "saloon", "undertaker", "general_store", "livery", "blacksmith", "doctor", "jail", "hardware",
			"carpenter", "bakery", "butcher", "barber", "bank", "land_office", "wagonwright"]:
		for along: float in [2.0, 6.0, 10.0, 16.0, 22.0]:
			var p := vf.lot_point(lot, along, -1.0)
			var far := Vector2(p.x - at.x, p.z - at.z).length()
			if far < best:
				best = far
				by = lot
	return by
