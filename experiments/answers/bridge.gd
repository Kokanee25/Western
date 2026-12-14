extends BridgeLab
## The answers bench (#1272, DESIGN §2 pillar 6 "Everything you do gets an answer"): what the saloon's
## people did about one thing the player did. `ans_snap` is everyone the valley's folk has in play
## now (who sees you, his Reaction, mood, look, regard); `ans_watch S` watches S seconds of game time
## and says, for each man, when he first answered and how (a line, a Reaction stage, a look, a
## flinch, a mood). `run.py` drives a fresh game a verb and makes the table.

const HELP := {
	"ans_snap": "ans_snap -> each valley man in play: sees you, distance, Reaction stage/kind, mood, look shown, regard numbers and band",
	"ans_pot": "ans_pot MAX_S -> waits (at most MAX_S game s) till you win a hand at the valley's table; answers the hand",
	"ans_close": "ans_close PERSON D -> you put D m in front of PERSON, facing him",
	"ans_turn": "ans_turn [any|bet|weak|strong] MAX_S -> waits (at most MAX_S game s) till it's your turn at the valley's table (bet: with a bet open to you; weak/strong: your hand under or over the table's call_at; answers your hand",
	"ans_lose": "ans_lose MAX_S -> waits till a hand you played to the end is won by another man; answers the hand",
	"ans_murder": "ans_murder in|at|over MAX_S -> waits (at most MAX_S game s) till No Law's murder has Cody in the room (in), at Earl's chair (at: his turn to the kick, the kick, the draw) or Earl shot (over); answers its state",
	"ans_face": "ans_face PERSON -> your view on PERSON's chest (the valley folk's act men too: cody, stranger); sat, as far as the chair turns",
	"ans_badge": "ans_badge -> the deputy's badge on (StoryState nolaw.deputy, as No Law's step gives it): the law's verbs (#1433)",
	"ans_outlaw": "ans_outlaw D -> a stranger (an outlaw, spawned; id saddle_tramp) D m before you, facing you, given up (hands up, his gun dropped)",
	"ans_drunk": "ans_drunk PERSON -> PERSON past the drunk tank's line (the meta `drunk`, as TownLaw.drunk reads it)",
	"ans_fight": "ans_fight A B -> townsman A shoves townsman B (Events.deed, the game's door: no townsman starts a fight yet)",
	"ans_law": "ans_law -> TownLaw's report: its log, the book (kept), bound, led, the crimes' windows",
	"ans_cheat": "ans_cheat [as_is|sure] MAX_S -> the next hand dealt by you, the cheat key held (#1483): your last card off the bottom; sure: every man who sees you and has your hands in view catches it (`notice` high, nothing hidden); answers who had a chance, who saw it and the answer",
	"ans_wall": "ans_wall -> you face the nearest wall of saloon B's bar room, 2.4 m up (over the heads): `shoot 1` puts a hole in it (#1495)",
	"ans_hole": "ans_hole MAX_S -> the next evening (20:00, a day on), you 2.5 m before the latest hole you shot; watches MAX_S game s for a man to point at it and tell it (ShotHoles.log); answers who holds it and how, and the tellings",
	"ans_watch": "ans_watch S -> S seconds watched: each man's first answer (said / reaction / look / flinch / mood) and when, the lines said",
	"ans_spot": "ans_spot SPOT -> you stood at a valley spot (bar_north: the rancher's at the bar), facing as he would (#1274)",
	"ans_knock_chair": "ans_knock_chair C [break] -> the card table's C chair (n e s w) kicked over by you (a damage deed and a blow); break: a leg broken first (#1274)",
	"ans_stare": "ans_stare PERSON -> your view on PERSON's face, close enough to be a stare (PlayerDeeds, #1274)",
	"ans_fact": "ans_fact KEY VALUE -> a story fact set (#1274: nolaw.earl undertaker for Earl's empty chair)",
	"ans_manners": "ans_manners -> TownManners' report: who holds what against whom, its log, the acts going (#1274)",
	"ans_trace": "ans_trace S [EVERY] -> S game s sampled each EVERY (5) s: what held the hole's telling back (ShotHoles.why), the room's calm, and each man in it near you: free to (SaloonRoom.can_do) or why not, his band, what he shows (#1679)",
}


func _folk() -> ValleyFolk:
	return get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk


func _men() -> Dictionary:
	var out := {}
	var vf := _folk()
	if vf == null:
		return out
	for pid: StringName in vf.people:
		var man: HumanBody = vf.people[pid]
		if man == null or not is_instance_valid(man) or not man.is_inside_tree():
			continue
		if man.global_position.distance_to(player.global_position) > 30.0:
			continue
		out[pid] = man
	return out


func _cmd_ans_snap(_a: Array) -> Dictionary:
	var vf := _folk()
	var out := {}
	for pid: StringName in _men():
		var man: HumanBody = _men()[pid]
		var b := man.get_node_or_null(^"Brain") as CivilianBrain
		var r := {"d": snappedf(man.global_position.distance_to(player.global_position), 0.01),
				"state": String(vf.state.get(pid, &"")), "alive": man.physiology.alive}
		if b != null:
			r["sees"] = b.senses != null and b.senses.sees(player)
			r["mood"] = String(CivilianBrain.Mood.keys()[b.mood]).to_lower()
			r["stage"] = String(Reaction.Stage.keys()[b.reaction.stage]).to_lower() if b.reaction else "none"
			r["kind"] = String(b.reaction.kind) if b.reaction else ""
			r["fear"] = snappedf(b.fear, 0.01)
			r["shown"] = String(b.last_shown)
		# At the card table (#1279): sat at it, the verbs there are done to his face.
		r["table"] = vf.cards != null and vf.cards.sat().any(func(x: Array) -> bool: return x[1] == man)
		if vf.regard != null and vf.regard.people().has(pid):
			var o := vf.regard.opinions(pid)
			for k: String in o:
				r[k] = snappedf(o[k], 0.001)
			r["band"] = String(vf.regard.band_of(o))
		out[String(pid)] = r
	return {"men": out, "barks": vf.barks.log.size() if vf.barks else 0}


func _cmd_ans_watch(a: Array) -> Dictionary:
	var s := float(a[0]) if a.size() > 0 else 3.0
	var men := _men()
	var first := {}
	var lines: Array = []
	var t0 := Time.get_ticks_msec()
	var game0 := bridge._game_seconds()
	var on_spoke := func(who: Node, text: String) -> void:
		var pid := _pid_of(who, men)
		var at := snappedf(bridge._game_seconds() - game0, 0.01)
		lines.append([pid, text, at])
		if pid != "" and not first.has(pid):
			first[pid] = {"how": "said", "s": at, "text": text}
	Events.spoke.connect(on_spoke)
	var base := {}
	for pid: StringName in men:
		var b := (men[pid] as HumanBody).get_node_or_null(^"Brain") as CivilianBrain
		if b != null:
			# Calm, no stage, no look: what a man at his drink is (ans_snap before says he was). A look or a
			# fright already on when the watch starts began in the verb's own frame: it counts.
			base[pid] = [CivilianBrain.Mood.CALM, Reaction.Stage.NONE, &""]
	while bridge._game_seconds() - game0 < s:
		await physics_frames(3)
		var at := snappedf(bridge._game_seconds() - game0, 0.01)
		for pid: StringName in base:
			if first.has(String(pid)) or not is_instance_valid(men[pid]):
				continue  # (gone out in a long watch: freed)
			var b := (men[pid] as HumanBody).get_node_or_null(^"Brain") as CivilianBrain
			if b == null or not is_instance_valid(b):
				continue
			var how := ""
			if b.reaction and b.reaction.stage != Reaction.Stage.NONE and b.reaction.stage != base[pid][1]:
				how = "reaction:" + String(b.reaction.kind) + ":" + String(Reaction.Stage.keys()[b.reaction.stage]).to_lower()
			elif b.showing.get("what", &"") != &"" and b.showing.get("what", &"") != base[pid][2]:
				how = "look:" + String(b.showing.get("what"))
			elif b._flinch > 0.0:
				how = "flinch"
			elif b.mood != base[pid][0]:
				how = "mood:" + String(CivilianBrain.Mood.keys()[b.mood]).to_lower()
			if how != "":
				first[String(pid)] = {"how": how, "s": at}
	Events.spoke.disconnect(on_spoke)
	return {"first": first, "lines": lines, "real_ms": Time.get_ticks_msec() - t0}


func _pid_of(who: Node, men: Dictionary) -> String:
	for pid: StringName in men:
		if men[pid] == who:
			return String(pid)
	return String(who.get("person_id")) if who != null and who.get("person_id") != null else ""


func _cmd_ans_pot(a: Array) -> Dictionary:
	var g := get_tree().get_first_node_in_group(&"card_game") as CardGame
	if g == null:
		return {"ok": false, "error": "no card game"}
	var won := [false]
	var f := func(w: String, _p: int, _h: String) -> void:
		if w == CardGame.YOU:
			won[0] = true
	g.hand_done.connect(f)
	var game0 := bridge._game_seconds()
	while not won[0] and bridge._game_seconds() - game0 < (float(a[0]) if a.size() > 0 else 240.0):
		await physics_frames(1)
	g.hand_done.disconnect(f)
	return {"won": won[0], "after_s": snappedf(bridge._game_seconds() - game0, 0.1), "hands": g.hands}


## Your deal, the cheat held (#1483): the dealer set to the man before you, a fresh hand, till your last card.
func _cmd_ans_cheat(a: Array) -> Dictionary:
	var g := get_tree().get_first_node_in_group(&"card_game") as CardGame
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if g == null or p == null or not g._you_seated:
		return {"ok": false, "error": "not sat at the card game"}
	if a.size() > 0 and String(a[0]) == "sure":
		var c: Dictionary = g.data.you_cheat
		c.notice = 100.0
		for f: String in c.forms:
			c.forms[f].hide = 0.0
	var order: Array = g.sat().map(func(x: Array) -> String: return CardGame.id_of(x[1]))
	var at := order.find(CardGame.YOU)
	g.dealer_id = String(order[(at - 1 + order.size()) % order.size()])
	g.state = &"idle"
	g._clear_table()
	g._start_hand()
	p.cards.force_cheat = true
	var n0 := g.cheats_by_you
	var game0 := bridge._game_seconds()
	while g.cheats_by_you == n0 and bridge._game_seconds() - game0 < (float(a[1]) if a.size() > 1 else 60.0):
		await physics_frames(1)
	p.cards.force_cheat = false
	return {"cheated": g.cheats_by_you > n0, "dealer": g.dealer_id, "cheat": g.report().last_cheat}


## A man by id: the bridge's, else the valley folk's (an act's man: Cody, the stranger).
func _who(id: String) -> HumanBody:
	var man := person(id)
	if man == null and _folk() != null:
		man = _folk().people.get(StringName(id)) as HumanBody
	return man


func _cmd_ans_close(a: Array) -> Dictionary:
	var man := _who(String(a[0])) if a.size() > 0 else null
	if man == null:
		return {"ok": false, "error": "ans_close PERSON D"}
	var d := float(a[1]) if a.size() > 1 else 0.6
	var to := player.global_position - man.global_position
	to.y = 0.0
	to = to.normalized() if to.length() > 0.01 else Vector3.FORWARD
	player.global_position = man.global_position + to * d
	player.velocity = Vector3.ZERO
	player.rotation.y = atan2(to.x, to.z)
	await physics_frames(2)
	return {"d": snappedf(player.global_position.distance_to(man.global_position), 0.01)}


func _cmd_ans_turn(a: Array) -> Dictionary:
	var g := get_tree().get_first_node_in_group(&"card_game") as CardGame
	if g == null:
		return {"ok": false, "error": "no card game"}
	var want := String(a[0]) if a.size() > 0 else "any"
	var game0 := bridge._game_seconds()
	var limit := float(a[1]) if a.size() > 1 else 240.0
	while bridge._game_seconds() - game0 < limit:
		await physics_frames(1)
		if not g._you_turn:
			continue
		var you := g._seat(CardGame.YOU)
		if you.is_empty():
			continue
		var st := Poker.strength(you.cards)
		var weak := st < g._play("call_at")
		var to_call := g._round_bet - int(you.put)
		if want == "any" or (want == "bet" and to_call > 0) or (want in ["weak", "strong"] and (want == "weak") == weak):
			return {"turn": true, "hand": Poker.name(you.cards), "strength": snappedf(st, 0.01), "weak": weak,
					"to_call": to_call, "pot": g.pot, "after_s": snappedf(bridge._game_seconds() - game0, 0.1)}
		# Not the turn wanted: waiting for a bet, check (a nod) and play on; else fold it (a shake) and wait
		# for the next hand.
		if want == "bet":
			await bridge._cmd_nod([])
		else:
			await bridge._cmd_shake([])
	return {"turn": false, "after_s": snappedf(bridge._game_seconds() - game0, 0.1)}


func _cmd_ans_lose(a: Array) -> Dictionary:
	var g := get_tree().get_first_node_in_group(&"card_game") as CardGame
	if g == null:
		return {"ok": false, "error": "no card game"}
	var lost := [false]
	var f := func(w: String, _p: int, _h: String) -> void:
		var you := g._seat(CardGame.YOU)
		if w != CardGame.YOU and not you.is_empty() and bool(you.in):
			lost[0] = true
	g.hand_done.connect(f)
	var game0 := bridge._game_seconds()
	while not lost[0] and bridge._game_seconds() - game0 < (float(a[0]) if a.size() > 0 else 240.0):
		await physics_frames(1)
		# Stay in every hand to the end: nod on your turn (a call).
		if g._you_turn:
			await bridge._cmd_nod([])
	g.hand_done.disconnect(f)
	return {"lost": lost[0], "after_s": snappedf(bridge._game_seconds() - game0, 0.1), "hands": g.hands}


## No Law's murder night (#1284): wait for its beat. `in` Cody's come in (shouting) and Earl still in his
## chair; `at` Cody at Earl's chair (3.5 m from the south chair); `over` Earl shot.
func _cmd_ans_murder(a: Array) -> Dictionary:
	var want := String(a[0]) if a.size() > 0 else "in"
	var limit := float(a[1]) if a.size() > 1 else 120.0
	var game0 := bridge._game_seconds()
	while bridge._game_seconds() - game0 < limit:
		await physics_frames(1)
		var vf := _folk()
		var m := vf.murder as NoLawMurder if vf != null else null
		if m == null or not is_instance_valid(m) or m.victim == null or not is_instance_valid(m.victim):
			continue
		var d := m.victim.global_position.distance_to(player.global_position)
		var hit := (want == "in" and m.state == &"come" and d < 9.0) or (want == "at" and m.state in [&"turn", &"kick", &"after_kick", &"draw"] and m.shots == 0) \
				or (want == "over" and m.shots > 0)
		if hit:
			return {"at": want, "state": String(m.state), "cody_d": snappedf(d, 0.01), "after_s": snappedf(bridge._game_seconds() - game0, 0.1)}
	return {"ok": false, "error": "not met in %.0f s" % limit}


func _cmd_ans_face(a: Array) -> Dictionary:
	var man := _who(String(a[0])) if a.size() > 0 else null
	if man == null:
		return {"ok": false, "error": "ans_face PERSON"}
	var to := man.global_position + Vector3.UP * 1.1 - player.camera.global_position
	var yaw := rad_to_deg(angle_difference(player.rotation.y, atan2(-to.x, -to.z)))
	var pitch := rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()))
	var was := player.input_enabled
	player.input_enabled = true
	player.add_look(Vector2(-yaw, pitch - player.get_pitch_degrees()), false)
	player.input_enabled = was
	await physics_frames(2)
	return {"d": snappedf(player.global_position.distance_to(man.global_position), 0.01),
			"off_deg": snappedf(rad_to_deg((-player.camera.global_basis.z).angle_to(to)), 0.1)}


# --- A hole in the wall (#1495) -------------------------------------------------------------------------------

func _cmd_ans_wall(_a: Array) -> Dictionary:
	var vf := _folk()
	var room := vf.room if vf != null else null
	if room == null:
		return {"ok": false, "error": "no room"}
	var eye := player.camera.global_position
	var space := player.get_world_3d().direct_space_state
	var best := {}
	for i in 16:
		var ang := TAU * float(i) / 16.0
		var aim := Vector3(eye.x, player.global_position.y + 2.4, eye.z) + Vector3(cos(ang), 0.0, sin(ang)) * 14.0
		var q := PhysicsRayQueryParameters3D.create(eye, aim)
		q.exclude = [player.get_rid()]
		var hit := space.intersect_ray(q)
		if hit.is_empty() or not hit.collider is StructureMember or (hit.collider as StructureMember).kind == &"glass" \
				or not room.inside(hit.position, 0.6):
			continue
		var d := eye.distance_to(hit.position)
		if best.is_empty() or d < float(best.d):
			best = {"d": d, "at": hit.position, "member": String((hit.collider as StructureMember).member_id)}
	if best.is_empty():
		return {"ok": false, "error": "no wall in sight"}
	var to: Vector3 = (best.at as Vector3) - eye
	var yaw := rad_to_deg(angle_difference(player.rotation.y, atan2(-to.x, -to.z)))
	var pitch := rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()))
	var was := player.input_enabled
	player.input_enabled = true
	player.add_look(Vector2(-yaw, pitch - player.get_pitch_degrees()), false)
	player.input_enabled = was
	await physics_frames(2)
	return {"d": snappedf(float(best.d), 0.01), "member": best.member}


func _cmd_ans_hole(a: Array) -> Dictionary:
	var vf := _folk()
	if vf == null or vf.holes == null or vf.news.holes().is_empty():
		return {"ok": false, "error": "no hole"}
	var r: Dictionary = vf.news.holes()[-1]
	var rid := int(r.id)
	var held := func() -> Dictionary:
		var out := {}
		for pid: Variant in vf.news.versions:
			var v := vf.news.version_of(StringName(String(pid)), rid)
			if not v.is_empty():
				out[String(pid)] = {"how": String(v.how), "who": String(v.who), "whom": String(v.whom),
						"night": int(v.get("day", TownNews.NO_DAY)), "wrong": String(v.wrong)}
		return out
	var that_night: Dictionary = held.call()
	var clock := get_tree().get_first_node_in_group(&"day_cycle") as DayCycle
	if clock == null:
		clock = get_tree().root.find_child("DayCycle", true, false) as DayCycle
	clock.day += 1
	clock.set_time(20.0)
	await physics_frames(60)
	var n: Vector3 = r.n
	n.y = 0.0
	player.global_position = Vector3((r.at as Vector3).x, player.global_position.y, (r.at as Vector3).z) + n.normalized() * 2.5
	player.velocity = Vector3.ZERO
	var from: int = vf.holes.log.size()
	var game0 := bridge._game_seconds()
	while vf.holes.log.size() == from and bridge._game_seconds() - game0 < (float(a[0]) if a.size() > 0 else 300.0):
		await physics_frames(10)
	return {"hole": {"day": int(r.day), "where": String(r.where), "at": r.at, "whom": String(r.whom), "keeper": String(r.get("keeper", ""))},
			"that_night": that_night, "next_evening": held.call(), "told": vf.holes.log.slice(from),
			"after_s": snappedf(bridge._game_seconds() - game0, 0.1), "day": clock.day, "why_not": vf.holes.why,
			"barkeep": vf.regard.deeds.get(&"barkeep", {}) if vf.regard else {}}


# --- The manners list (#1274) ---------------------------------------------------------------------------------

func _cmd_ans_spot(a: Array) -> Dictionary:
	var vf := _folk()
	var sp := vf.roster.spot(String(a[0]) if a.size() > 0 else "bar_north") if vf else {}
	if sp.is_empty():
		return {"ok": false, "error": "ans_spot SPOT"}
	var pt: Array = vf.roster.spot_point(sp)
	player.global_position = pt[0]
	player.velocity = Vector3.ZERO
	var to: Vector3 = (pt[1] as Vector3) - (pt[0] as Vector3)
	player.rotation.y = atan2(-to.x, -to.z)
	await physics_frames(2)
	return {"at": player.global_position}


func _cmd_ans_knock_chair(a: Array) -> Dictionary:
	var vf := _folk()
	var chair := vf.props.get("chair_" + (String(a[0]) if a.size() > 0 else "n")) as KitProp if vf else null
	if chair == null or chair.loose:
		return {"ok": false, "error": "ans_knock_chair C [break]: no standing chair"}
	await physics_frames(int(60 * 1.2))  # (its home noted on a look first)
	player.global_position = chair.global_position + chair.global_basis.z.normalized() * 1.1
	player.velocity = Vector3.ZERO
	var to := chair.global_position - player.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	await physics_frames(2)
	if a.size() > 1 and String(a[1]) == "break":
		for m: StructureMember in chair.get_members():
			if String(m.member_id).contains("leg"):
				chair.break_member(m)
				break
	Events.deed.emit(player, &"damage", chair, chair.global_position)  # (as PlayerShove names a prop it knocks over, #1677)
	chair.go_loose(Vector3.ZERO, -chair.global_basis.z * 25.0, chair.global_position + Vector3.UP * 0.6)
	await physics_frames(2)
	return {"loose": chair.loose}


func _cmd_ans_stare(a: Array) -> Dictionary:
	var man := _who(String(a[0])) if a.size() > 0 else null
	if man == null:
		return {"ok": false, "error": "ans_stare PERSON"}
	var head := (man.parts[&"head"] as Node3D).global_position if man.parts.has(&"head") else man.global_position + Vector3.UP * 1.6
	var to := head - player.camera.global_position
	var yaw := rad_to_deg(angle_difference(player.rotation.y, atan2(-to.x, -to.z)))
	var pitch := rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()))
	var was := player.input_enabled
	player.input_enabled = true
	player.add_look(Vector2(-yaw, pitch - player.get_pitch_degrees()), false)
	player.input_enabled = was
	await physics_frames(2)
	return {"off_deg": snappedf(rad_to_deg((-player.camera.global_basis.z).angle_to(head - player.camera.global_position)), 0.1)}


func _cmd_ans_fact(a: Array) -> Dictionary:
	if a.size() < 2:
		return {"ok": false, "error": "ans_fact KEY VALUE"}
	StoryState.set_fact(String(a[0]), String(a[1]))
	return {"fact": String(a[0]), "value": String(a[1])}


func _cmd_ans_trace(a: Array) -> Dictionary:
	var vf := _folk()
	if vf == null or vf.room == null:
		return {"ok": false, "error": "no room"}
	var room := vf.room
	var span := float(a[0]) if a.size() > 0 else 60.0
	var every := float(a[1]) if a.size() > 1 else 5.0
	var out: Array = []
	var g0 := bridge._game_seconds()
	while bridge._game_seconds() - g0 < span:
		var men := {}
		for id: StringName in room.ins:
			var man := vf.folk_man(id)
			var b := man.get_node_or_null(^"Brain") as CivilianBrain if man else null
			if b == null or man.global_position.distance_to(player.global_position) > 9.0:
				continue
			var not_free: Array = []
			if not room.is_calm(b):
				not_free.append("mood")
			if not b.may_speak():
				not_free.append("hushed")
			if not b.bit.is_empty():
				not_free.append("bit " + String(b.bit.get("what", "")))
			if not b.showing.is_empty():
				not_free.append("showing " + String(b.showing.get("what", "")))
			if b.returning:
				not_free.append("returning")
			if vf._person(id).has("plays"):
				not_free.append("plays")
			if b.chore == null or not bool(b.chore.call(&"busy")):
				not_free.append("no chore")
			men[String(id)] = {"d": snappedf(man.global_position.distance_to(player.global_position), 0.1),
					"band": String(vf.regard.band(id)) if vf.regard else "", "not_free": ", ".join(not_free),
					"shown": vf.regard.shown.has(id) if vf.regard else false}
		var later := {}  # TownManners: each man holding a row against you, and what keeps its later line back
		if vf.manners != null:
			for pid: String in vf.manners.held:
				if not (vf.manners.held[pid] as Dictionary).has(TownManners.HARLAN):
					continue
				var m := vf.folk_man(StringName(pid))
				var bb := m.get_node_or_null(^"Brain") as CivilianBrain if m else null
				if bb == null:
					continue
				later[pid] = {"d": snappedf(m.global_position.distance_to(player.global_position), 0.1), "held": bb.held,
						"speak": bb.may_speak(), "calm": bb.mood == CivilianBrain.Mood.CALM,
						"sees": vf.manners.notices(m, player, player.global_position),
						"rows": (vf.manners.held[pid][TownManners.HARLAN] as Dictionary).duplicate(true)}
		out.append({"s": snappedf(bridge._game_seconds() - g0, 0.1), "why": vf.holes.why if vf.holes else "", "later": later,
				"since_trouble": snappedf(room.since_trouble, 0.1), "hour": snappedf(vf.hour(), 0.01), "men": men})
		await physics_frames(maxi(1, int(every * 60.0)))
	return {"trace": out}


func _cmd_ans_manners(_a: Array) -> Dictionary:
	var vf := _folk()
	return vf.manners.report() if vf and vf.manners else {}


# --- The law's verbs (#1433) ------------------------------------------------------------------------------

func _cmd_ans_badge(_a: Array) -> Dictionary:
	StoryState.set_fact("nolaw.deputy", true)
	return {"deputy": StoryState.has_fact("nolaw.deputy")}


func _cmd_ans_outlaw(a: Array) -> Dictionary:
	var d := float(a[0]) if a.size() > 0 else 1.8
	var fwd := -player.camera.global_basis.z
	fwd.y = 0.0
	var at := player.global_position + fwd.normalized() * d
	var r: Dictionary = await bridge._cmd_spawn(["outlaw", str(at.x), str(at.y), str(at.z)])
	var man := person(String(r.get("person", "")))
	if man == null:
		return {"ok": false, "error": "no outlaw spawned"}
	# Named as the town would name a drifter it doesn't know (TownNews.name_of: "the saddle tramp"), not the
	# bridge's `outlaw1` ("The outlaw1, in irons.").
	man.person_id = &"saddle_tramp"
	man.face(player.global_position)
	var b := man.get_node(^"Brain") as OutlawBrain
	b._surrender()
	await physics_frames(3)
	return {"person": String(man.person_id), "mood": String(OutlawBrain.Mood.keys()[b.mood]).to_lower(),
			"d": snappedf(man.global_position.distance_to(player.global_position), 0.01)}


func _cmd_ans_drunk(a: Array) -> Dictionary:
	var man := _who(String(a[0])) if a.size() > 0 else null
	if man == null:
		return {"ok": false, "error": "ans_drunk PERSON"}
	man.set_meta(&"drunk", true)
	var vf := _folk()
	return {"drunk": vf != null and vf.law != null and vf.law.drunk(man)}


func _cmd_ans_fight(a: Array) -> Dictionary:
	var m1 := _who(String(a[0])) if a.size() > 0 else null
	var m2 := _who(String(a[1])) if a.size() > 1 else null
	if m1 == null or m2 == null:
		return {"ok": false, "error": "ans_fight A B"}
	Events.deed.emit(m1, &"shove", m2, m2.global_position + Vector3.UP * 1.2)
	await physics_frames(2)
	var vf := _folk()
	return {"windows": vf.law.windows() if vf != null and vf.law != null else [],
			"d": snappedf(m2.global_position.distance_to(player.global_position), 0.01)}


func _cmd_ans_law(_a: Array) -> Dictionary:
	var vf := _folk()
	if vf == null or vf.law == null:
		return {"ok": false, "error": "no TownLaw"}
	return vf.law.report()
