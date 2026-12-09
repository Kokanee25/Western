extends BridgeLab
## The gunfight lab's bridge commands (README.md beside this file; docs/briefs/labs.md "Gunfight
## lab"). run.py starts one game per fight with `gf_fight ...` as its --bridge-script, so the fight
## starts on the same frame every time (a seed gives the same fight).

const Fight := preload("res://experiments/gunfight_lab/fight.gd")
const SpecSaloon := preload("res://experiments/gunfight_lab/spec_saloon.gd")

const HELP := {
	"gf_fight": "gf_fight SCENARIO [hour=golden|night|H] [weapon=revolver|shotgun] [style=hold|cover|push] [variant=A|B|C|D] [fixes=all|none|a+b|-a] [opening=draw|shoot] [bodies=studio|outlaw|game] [seed=N] [aim=DEGREES] [falls=1] [momentum=on] [cap=off] [tick=off] [pose=off] [look=off] [leans=off] [threads=off] [max=S] [out=FILE.json] [shots=DIR every=S] -> one fight to its end, its numbers",
	"gf_lineup": "gf_lineup PATH [holstered] [studio|outlaw|MODEL...] -> the men side by side, guns up (or holstered), facing a camera: a picture (drawn runs)",
	"gf_cover": "gf_cover X Y Z [FROM_X FROM_Y FROM_Z] -> is there cover within 1.5 m of X Y Z from that eye (default: the street's trough), as the gang judges it",
	"gf_bodies": "gf_bodies [studio|outlaw|MODEL...] -> each man stood up alone: his hat's hitbox, his gun, and how much of what you see of him no hitbox covers",
	"gf_coverwhy": "gf_coverwhy X Y Z EYE_X EYE_Y EYE_Z [TRAVEL] -> the gang's cover search from X Y Z against that eye: how many spots, and why each was turned down",
	"gf_ways": "gf_ways [PREFIX] [dress=NAME] -> the spec saloon built (its hall dressed as dressing.json's NAME) and its places added; a man walked along every link between places named PREFIX* (spec_ by default): which he gets along and which he doesn't",
	"gf_what": "gf_what X Y Z [R] -> what a walker would touch in a sphere of R m (0.3) at X Y Z in the spec saloon's own space",
	"gf_play": "gf_play SETUP [seed=N] [variant=A|B|C|D] -> the three gunmen in the new saloon, set up as the Y key does (spec_hall, spec_stair, spec_gallery, spec_back, spec_front), your gun away: it starts when you shoot or after 6 s; returns once they're in (play it with the usual commands)",
	"gf_result": "gf_result -> the played fight so far: started, over, seconds, how it ended, each man's state",
	"gf_aim": "gf_aim NAME SEGMENT -> turn to face that part of him (upper_arm_l, thigh_r, chest...): a shot there, for a film",
	"gf_hit": "gf_hit NAME SEGMENT -> a revolver ball from your eye straight at that part of him (the lab's sure shot, for a film: no sway, no spread)",
	"gf_minds": "gf_minds -> each of the gang's last decision and why, his fear and nerve (as F3 shows them)",
	"gf_trace": "gf_trace NAME [SECONDS] -> every 0.1 s of game time: where he is, his speed, gait, pose, stumbling, tactic, mood, reaction and stagger left, whether he's looking for cover, his decision",
	"gf_watch": "gf_watch NAME [DIST] [DEG] [HEIGHT] [FOV] -> a free camera following him, DIST m (3) off on his side away from you, DEG (40) round from there, HEIGHT m (1.5) up, on his chest, short of walls; `camera player` to come back",
	"gf_postcam": "gf_postcam [DIST] [DEG] [HEIGHT] [HOLD] | off -> a film camera on whichever of the gang is at a post (narrow cover), DIST m (3.2) off behind his shoulder on the side he steps out to, DEG (50) round from straight behind, HEIGHT m (1.7) up; back to your eyes HOLD s (1.5) after he leaves it; prints `postcam FRAME T NAME on|off` to cut the film by",
	"gf_climbwhy": "gf_climbwhy X Y Z EYE_X EYE_Y EYE_Z -> in the spec saloon's own space: the climb search (variant D's `climb`, #572) from X Y Z against that eye: its spots over the floor above, why each was turned down, and the one it picks with its way up",
	"gf_climbcam": "gf_climbcam [DIST] [HEIGHT] [HOLD] | off -> a film camera on whichever of the gang goes up for height (#572): behind him, DIST m (2.6) back and HEIGHT m (0.7) over his chest, as he runs for the stair and up it, then behind his shoulder looking down at you; back to your eyes HOLD s (3) after he leaves that spot; prints `climbcam FRAME T NAME on|off` to cut the film by",
	"gf_map": "gf_map [X Z R] -> what stands near the arena (cover props, troughs, lamps, places) within R m of X Z",
}


func _cmd_gf_fight(a: Array) -> Dictionary:
	if a.is_empty():
		return {"ok": false, "error": HELP.gf_fight}
	var opts := {"scenario": a[0], "hour": "golden", "weapon": "revolver", "style": "hold", "variant": "C", "bodies": "studio", "seed": 1,
		"aim": 1.0, "max": 180.0, "out": "", "shots": "", "every": 4.0}
	for w: String in a.slice(1):
		var kv := w.split("=", true, 1)
		if kv.size() == 2:
			opts[kv[0]] = kv[1]
	var fight := Fight.new(self, opts)
	add_child(fight)
	var err: String = await fight.setup()
	if err != "":
		fight.queue_free()
		return {"ok": false, "error": err}
	while not fight.done:
		await get_tree().physics_frame
	await get_tree().physics_frame
	# The last man down is followed to the end of his fall (FallLog.TRACK_S at most).
	var wait := 0
	while fight.falls and not fight.falls.finished() and wait < 300:
		await get_tree().physics_frame
		wait += 1
	if fight.falls:
		fight.record["falls"] = fight.falls.falls
	while fight.capturing > 0:
		await get_tree().process_frame
	var rec: Dictionary = fight.record
	if opts.out != "":
		DirAccess.make_dir_recursive_absolute(String(opts.out).get_base_dir())
		var f := FileAccess.open(opts.out, FileAccess.WRITE)
		f.store_string(JSON.stringify(rec, " "))
		f.close()
	fight.queue_free()
	# The answer is the headline; the file has the timeline and the track.
	var head := rec.duplicate()
	head.erase("timeline")
	head.erase("track")
	head.erase("men")
	return head


func _cmd_gf_cover(a: Array) -> Dictionary:
	if a.size() < 3:
		return {"ok": false, "error": HELP.gf_cover}
	var eye := vec(a, 3) if a.size() >= 6 else Vector3(3.6, 1.64, -5.2)
	var fight := Fight.new(self, {})
	fight.player = player
	var space := World.space(player)
	var c: Dictionary = fight._cover_near(space, vec(a, 0), eye, null)
	fight.free()
	if c.is_empty():
		# Why not, at the spot itself.
		var ex: Array[RID] = [player.get_rid()]
		var g: Variant = Cover._ground(space, vec(a, 0), ex)
		var why := "no ground" if g == null else "in plain view" if not Cover._blocked(space, g, eye, Cover.LIE_CHEST, ex) \
				else "no room" if not Cover._room(space, g, ex) \
				else "too low to hide him" if not (Cover.hidden_at(space, g, eye, Cover.HIDE_HEAD, ex) and Cover.hidden_at(space, g, eye, Cover.CHEST, ex)) \
				else "no peek"
		var parts := {}
		if g != null:
			for h in [Cover.LIE_CHEST, Cover.CHEST, Cover.HIDE_HEAD, Cover.CROUCH_HEAD, Cover.STAND_HEAD]:
				var q := PhysicsRayQueryParameters3D.create(eye, (g as Vector3) + Vector3.UP * h, Layers.WORLD)
				q.exclude = ex
				var hit := space.intersect_ray(q)
				parts[str(h)] = "clear" if hit.is_empty() else "%s at %.2f m from him" % [String((hit.collider as Node).name), (hit.position as Vector3).distance_to((g as Vector3) + Vector3.UP * h)]
		return {"cover": false, "why": why, "rays": parts}
	return {"cover": true, "at": arr(c.at), "peek": arr(c.peek) if c.peek != Vector3.INF else null, "low": c.low, "lie": c.lie, "crouch_ok": c.crouch_ok}


func _models(words: Array) -> Array:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fight.SCENARIOS))
	var models: Array = []
	for w: String in (words if not words.is_empty() else ["studio", "outlaw"]):
		for m: String in ((data.gang_models[w] as Dictionary).values() if (data.gang_models as Dictionary).has(w) else [w]):
			if not m in models:
				models.append(m)
	return models


func _cmd_gf_lineup(a: Array) -> Dictionary:
	if a.is_empty() or DisplayServer.get_name() == "headless":
		return {"ok": false, "error": "gf_lineup PATH [bodies...] (a drawn run)"}
	var holstered := "holstered" in a
	var models := _models(a.slice(1).filter(func(w: String) -> bool: return w != "holstered"))
	var men: Array[HumanBody] = []
	var cam_at := Vector3(36.0 + (models.size() - 1) * 0.6, 1.35, -12.6)
	for i in models.size():
		var man := HumanBody.new()
		man.person_id = StringName("lineup_%d" % i)
		man.body_model = StringName(models[i])
		var at := Vector3(36.0 + i * 1.2, 0.0, -8.4)
		man.enter(street, at, HumanBody.yaw_toward(at, cam_at))
		men.append(man)
	await physics_frames(3)
	if not holstered:
		for man in men:
			man.draw_gun()
		await seconds(1.2)
		for man in men:
			man.set_pose(&"aim")
			man.face(cam_at + Vector3(0.6, 0.0, 0.0))
	await seconds(0.8)
	var cam := Camera3D.new()
	street.add_child(cam)
	cam.global_position = cam_at
	cam.look_at(Vector3(cam_at.x, 1.0, -8.4))
	cam.fov = 50.0
	cam.attributes = player.camera.attributes
	cam.make_current()
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	player.camera.make_current()
	cam.queue_free()
	for man in men:
		man.queue_free()
	return {"path": a[0], "models": models}


func _cmd_gf_bodies(a: Array) -> Dictionary:
	var models := _models(a)
	var out := {}
	for model: String in models:
		if out.has(model):
			continue
		var man := HumanBody.new()
		man.person_id = StringName("probe_" + model)
		man.body_model = StringName(model)
		man.enter(street, Vector3(60.0, 0.0, 25.0), 0.0)
		await physics_frames(3)
		out[model] = _surface_outside(man)
		man.queue_free()
		await physics_frames(2)
	return {"bodies": out}


## How much of a man's surface (his skinned meshes' vertices, at rest; his hat aside) lies outside
## every hitbox capsule (the anatomy's, the same for every man): what you can see of him and shoot
## through without touching him.
func _surface_outside(man: HumanBody) -> Dictionary:
	var caps: Array = []
	for sid: StringName in man.anatomy.segments:
		for c: Array in man.anatomy.segments[sid].capsules:
			caps.append(c)
	var n := 0
	var out3 := 0
	var out8 := 0
	var worst := 0.0
	var by_shape := {}
	var top := 0.0
	for key: String in man.skin_meshes:
		var mi := man.skin_meshes[key] as MeshInstance3D
		var shape := key.get_slice("/", 0)
		if shape in HumanBody.HAT_SHAPES:
			continue  # a hat has its own hitbox (hat_hitbox)
		for si in mi.mesh.get_surface_count():
			var verts: PackedVector3Array = mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
			for vi in range(0, verts.size(), 7):
				var v := verts[vi]
				top = maxf(top, v.y)
				var best := INF
				for c: Array in caps:
					var a: Vector3 = c[0]
					var b: Vector3 = c[1]
					var ab := b - a
					var u := clampf((v - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
					best = minf(best, v.distance_to(a + ab * u) - float(c[2]))
				n += 1
				if best > 0.03:
					out3 += 1
					var e: Array = by_shape.get_or_add(shape, [0, 0])
					e[0] += 1
				if best > 0.08:
					out8 += 1
					(by_shape[shape] as Array)[1] += 1
				worst = maxf(worst, best)
	var shapes := {}
	for k: String in by_shape:
		shapes[k] = {"over_3cm": by_shape[k][0], "over_8cm": by_shape[k][1]}
	return {"loaded": PeopleBodies.has_model(man.body_model), "whole": PeopleBodies._is_whole(man.body_model),
		"hat_hitbox": man.hat_body != null, "gun": man.held_gun != null, "holstered": man.gun_holstered,
		"mesh_top_m": snappedf(top, 0.01), "anatomy_height_m": snappedf(man.anatomy.height, 0.01), "vertices": n,
		"outside_hitboxes_over_3cm_pct": snappedf(100.0 * out3 / maxf(n, 1), 0.1),
		"outside_hitboxes_over_8cm_pct": snappedf(100.0 * out8 / maxf(n, 1), 0.1), "furthest_outside_m": snappedf(worst, 0.01),
		"by_shape": shapes}


func _cmd_gf_coverwhy(a: Array) -> Dictionary:
	if a.size() < 6:
		return {"ok": false, "error": HELP.gf_coverwhy}
	var from := vec(a, 0)
	var eye := vec(a, 3)
	var travel := float(a[6]) if a.size() > 6 else 11.0
	var levels := "levels" in a  # candidates dropped to whatever ground is under them, any height
	var space := World.space(player)
	var ex: Array[RID] = [player.get_rid()]
	var rng := RandomNumberGenerator.new()
	var cands: Array[Vector3] = []
	for r: float in Cover.RADII:
		if r > travel:
			break
		for i in Cover.DIRECTIONS:
			var ang := TAU * i / Cover.DIRECTIONS
			cands.append(from + Vector3(cos(ang), 0.0, sin(ang)) * r)
	var shadows := Cover._shadows(space, from, eye, ex, travel)
	cands.append_array(shadows)
	cands = Cover._dedupe(cands)
	var why := {}
	var good: Array = []
	var flat := Vector3(eye.x, from.y, eye.z)
	for p0 in cands:
		var p := p0
		if levels:
			var q := PhysicsRayQueryParameters3D.create(p0 + Vector3.UP * 2.0, p0 + Vector3.DOWN * 2.0, Layers.WORLD)
			q.exclude = ex
			var hit := space.intersect_ray(q)
			if not hit.is_empty() and (hit.normal as Vector3).y > 0.7:
				p = (hit.position as Vector3) + Vector3.UP * 0.05
		var reason := ""
		var g: Variant = Cover._ground(space, p, ex)
		if g == null:
			reason = "no ground"
		elif absf((g as Vector3).y - p.y) > 0.5:
			reason = "step up or down"
		elif not Cover._blocked(space, g, eye, Cover.LIE_CHEST, ex):
			reason = "in plain view (nothing near him in the way)"
		elif not Cover._room(space, g, ex):
			reason = "no room"
		else:
			var spot := Cover.evaluate(space, p, eye, ex)
			if spot.is_empty():
				var hid := Cover.hidden_at(space, g, eye, Cover.HIDE_HEAD, ex) and Cover.hidden_at(space, g, eye, Cover.CHEST, ex)
				var lay := Cover.hidden_at(space, g, eye, Cover.LIE_HEAD, ex) and Cover.hidden_at(space, g, eye, Cover.LIE_CHEST, ex)
				reason = "no peek to shoot from" if hid or lay else "too low to hide him"
			elif not levels and Cover.route(space, from, spot.at, ex).is_empty():
				reason = "no way there"
			elif (spot.at as Vector3).distance_to(flat) < 5.0 or ((spot.at as Vector3) - from).dot((flat - from).normalized()) > 3.0:
				reason = "toward you, or within 5 m of you"
			else:
				good.append(arr(spot.at))
		if reason != "":
			why[reason] = int(why.get(reason, 0)) + 1
	# And what the gang's own search picks (with the town's ways, as their brains call it).
	var places := (street.get_node_or_null(^"TownLife") as TownLife).places
	rng.seed = 7
	var t0 := Time.get_ticks_usec()
	Cover.find(street, from, eye, ex, rng, Vector3.INF, travel)
	var t_plain := Time.get_ticks_usec() - t0
	rng.seed = 7
	t0 = Time.get_ticks_usec()
	var pick := Cover.find(street, from, eye, ex, rng, Vector3.INF, travel, places)
	var t_town := Time.get_ticks_usec() - t0
	var picked: Variant = null
	if not pick.is_empty():
		picked = {"at": arr(pick.at), "low": pick.low, "lie": pick.lie, "way": (pick.route as Array).map(func(w: Vector3) -> Array: return arr(w))}
	return {"candidates": cands.size(), "shadow_points": shadows.size(), "good": good.size(), "good_spots": good.slice(0, 8), "turned_down": why,
		"picked": picked, "ms_plain": t_plain / 1000.0, "ms_town": t_town / 1000.0}


func _cmd_gf_climbwhy(a: Array) -> Dictionary:
	if a.size() < 6:
		return {"ok": false, "error": HELP.gf_climbwhy}
	var places := (street.get_node_or_null(^"TownLife") as TownLife).places
	SpecSaloon.ensure(street, places)
	await physics_frames(2)
	var from := SpecSaloon.at(vec(a, 0))
	var eye := SpecSaloon.at(vec(a, 3))
	var feet := eye + Vector3.DOWN * 1.6
	var space := World.space(player)
	var ex: Array[RID] = [player.get_rid()]
	var tune := OutlawBrain.climb_tuning()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var s := Cover.climb_search(street, from, eye, feet, ex, rng, places, tune)
	var why := {}
	var good: Array = []
	var flat := Vector3(eye.x, from.y, eye.z)
	var first := Cover._first_lines(space, s._cands, eye, ex)
	var shares := {}
	for i in s._cands.size():
		var reason := ""
		if first[i][0] == null:
			reason = "no floor"
		else:
			var spot := Cover.evaluate(space, first[i][0], eye, ex, true, first[i], true, tune.screen, feet.y + tune.rise)
			if spot.is_empty() and first[i][0] != null:
				var sh := Cover.screen_share(space, first[i][0], eye, ex)
				var key := "share %.1f" % snappedf(sh, 0.1)
				shares[key] = int(shares.get(key, 0)) + 1
			if spot.is_empty():
				var g: Variant = first[i][1] if (first[i] as Array).size() > 1 else null
				if g == null:
					reason = "no ground"
				elif not Cover._blocked(space, g, eye, Cover.LIE_CHEST, ex, true):
					reason = "in plain view"
				elif not Cover._room(space, g, ex):
					reason = "no room"
				else:
					var hid := Cover.hidden_at(space, g, eye, Cover.HIDE_HEAD, ex, true) and Cover.hidden_at(space, g, eye, Cover.CHEST, ex, true)
					reason = "no peek to shoot from" if hid else "too low to hide him"
			elif (spot.at as Vector3).distance_to(flat) < 5.0 or ((spot.at as Vector3) - from).dot((flat - from).normalized()) > 3.0:
				reason = "toward you, or within 5 m of you"
			else:
				var c := {"routes": s._ctx.routes, "way_extra": tune.max_way}
				var way := Cover._town_way(space, from, spot.at, ex, places, 0.0, c)
				if way.is_empty():
					reason = "no way up within %.0f m" % tune.max_way
				elif not Cover._way_clear_of(from, way, feet, tune.way_clear):
					reason = "the way passes you"
				else:
					good.append([arr(SpecSaloon.at(Vector3.ZERO) * -1.0 + spot.at), snappedf(Cover._run_length(from, way), 0.1), spot.low, spot.get("narrow", false), spot.get("screen", false)])
		if reason != "":
			why[reason] = int(why.get(reason, 0)) + 1
	s._ctx["narrow"] = true
	while not s.step(40):
		pass
	var picked: Variant = null
	if not s.result.is_empty():
		var o := SpecSaloon.at(Vector3.ZERO)
		picked = {"at": arr(s.result.at - o), "low": s.result.low, "narrow": s.result.get("narrow", false), "screen": s.result.get("screen", false), "way_m": s.result.way_m,
			"way": (s.result.route as Array).map(func(w: Vector3) -> Array: return arr(w - o))}
	return {"candidates": s._cands.size(), "good": good.size(), "good_spots": good.slice(0, 12), "turned_down": why, "picked": picked,
		"turned_down_screen_shares": shares}


func _cmd_gf_map(a: Array) -> Dictionary:
	var c := Vector3(float(a[0]), 0.0, float(a[1])) if a.size() >= 2 else Vector3(8.0, 0.0, -4.0)
	var r := float(a[2]) if a.size() >= 3 else 20.0
	var out := {"props": [], "structures": [], "lamps": [], "places": {}}
	for n in street.find_children("*", "Node3D", true, false):
		var n3 := n as Node3D
		var p := n3.global_position
		if Vector2(p.x - c.x, p.z - c.z).length() > r:
			continue
		var nm := String(n3.name)
		if n3 is OilLamp:
			out.lamps.append({"name": nm, "at": arr(p), "lit": (n3 as OilLamp).lit, "path": String(street.get_path_to(n3))})
		elif n3 is Structure:
			out.structures.append({"name": nm, "at": arr(p), "script": (n3.get_script() as Script).resource_path.get_file() if n3.get_script() else ""})
		elif nm.begins_with("Crate") or nm.begins_with("Barrel") or nm.begins_with("Hay") or nm.begins_with("Horse") \
				or nm.to_lower().contains("rail") or nm.to_lower().contains("table") or nm.to_lower().contains("chair"):
			out.props.append({"name": nm, "at": arr(p), "parent": String(n3.get_parent().name)})
	var places := (street.get_node_or_null(^"TownLife") as TownLife).places
	for k: StringName in places.points:
		var p: Vector3 = places.points[k]
		if Vector2(p.x - c.x, p.z - c.z).length() <= r:
			out.places[String(k)] = arr(p)
	return out


## Every link between the spec saloon's places walked by a man (built and joined in first): along
## each link from one end, at a run, until he's there, stuck (0.8 s without moving 5 cm) or 12 s.
func _cmd_gf_ways(a: Array) -> Dictionary:
	var prefix := String(a[0]) if a.size() > 0 and not String(a[0]).begins_with("dress=") else "spec_"
	var places := (street.get_node_or_null(^"TownLife") as TownLife).places
	var extra: Array = []
	for w: String in a:
		if w.begins_with("dress="):
			var dressing: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://experiments/gunfight_lab/dressing.json"))
			extra = dressing.get(w.substr(6), [])
	SpecSaloon.ensure(street, places, extra)
	await physics_frames(10)
	var done := {}
	var ok := []
	var bad := []
	var man := HumanBody.new()
	man.name = "Walker"
	man.person_id = &"walker"
	for n: StringName in places.points:
		if not String(n).begins_with(prefix):
			continue
		for nb: StringName in places.links.get(n, []):
			var key := [String(n), String(nb)]
			key.sort()
			if done.has(str(key)):
				continue
			done[str(key)] = true
			var from: Vector3 = places.points[n]
			var to: Vector3 = places.points[nb]
			if not man.is_inside_tree():
				man.enter(street, from + Vector3.UP * 0.05, HumanBody.yaw_toward(from, to))
				await physics_frames(20)
			else:
				man.global_position = from + Vector3.UP * 0.05
				await physics_frames(3)
			var t := 0.0
			var still := 0.0
			var last := man.global_position
			var arrived := false
			while t < 12.0:
				await get_tree().physics_frame
				var dt := 1.0 / Engine.physics_ticks_per_second
				t += dt
				if man.walk_to(to, 3.8, dt):
					arrived = true
					break
				if man.global_position.distance_to(last) < 0.05:
					still += dt
					if still > 0.8:
						break
				else:
					still = 0.0
					last = man.global_position
			var end := man.global_position
			var line := {"from": String(n), "to": String(nb), "s": snappedf(t, 0.1), "at": arr(end - SpecSaloon.Play.ORIGIN),
				"dy": snappedf(end.y - to.y, 0.01), "left_m": snappedf(Vector2(end.x - to.x, end.z - to.z).length(), 0.01)}
			if arrived and absf(end.y - to.y) < 0.3:
				ok.append(line)
			else:
				bad.append(line)
	man.queue_free()
	return {"walked": ok.size(), "blocked": bad.size(), "bad": bad, "ok": ok.map(func(l: Dictionary) -> String: return "%s -> %s %.1f s" % [l.from, l.to, l.s])}


func _cmd_gf_what(a: Array) -> Dictionary:
	SpecSaloon.ensure(street, (street.get_node_or_null(^"TownLife") as TownLife).places)
	await physics_frames(3)
	var shape := SphereShape3D.new()
	shape.radius = float(a[3]) if a.size() > 3 else 0.3
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = Layers.STAND | Layers.PEOPLE
	q.transform = Transform3D(Basis.IDENTITY, SpecSaloon.at(vec(a, 0)))
	var out := []
	for h: Dictionary in World.space(player).intersect_shape(q, 16):
		var c := h.collider as Node
		out.append(String(c.get("member_id")) if c is StructureMember else String(c.get_path()))
	return {"touches": out}


var _played: Node


func _cmd_gf_play(a: Array) -> Dictionary:
	if a.is_empty():
		return {"ok": false, "error": HELP.gf_play}
	if _played != null:
		# Your wounds, blood and rounds are this game's: a fresh fight needs a fresh game (as the Y key
		# reloads the scene, which the bridge can't follow).
		return {"ok": false, "error": "one fight a game: your wounds and rounds carry over. Restart the game (bridge.py stop, then start) for the next"}
	var opts := {"scenario": a[0], "hour": "golden", "weapon": "revolver", "style": "human", "bodies": "game", "seed": 1,
		"variant": String(OutlawBrain.Variant.keys()[OutlawBrain.default_variant]), "max": 300.0, "count": 6.0, "draw_turns": "false"}
	for w: String in a.slice(1):
		var kv := w.split("=", true, 1)
		if kv.size() == 2:
			opts[kv[0]] = kv[1]
	_played = Fight.new(self, opts)
	add_child(_played)
	var err: String = await _played.setup()
	if err != "":
		_played.queue_free()
		return {"ok": false, "error": err}
	return {"setup": a[0], "count_s": float(opts.count), "say": "your gun's away; they go for theirs when you shoot or in %d s" % int(float(opts.count))}


func _cmd_gf_result(_a: Array) -> Dictionary:
	if not is_instance_valid(_played):
		return {"ok": false, "error": "no played fight (gf_play)"}
	var men := {}
	for id: String in _played.gang_ids:
		var m: Dictionary = _played._men[id]
		men[id] = m.outcome
		# The record stops at the fight's end; what's happened to him since is said after it, so it
		# agrees with read all (the D+ playtest: the Kid "fled" here, "surrendered" there).
		var b = _played.brains.get(id)
		if is_instance_valid(b):  # (mid-fight too: #607, men who'd gone down read "standing")
			var man := (b as OutlawBrain).body
			var now := "dead" if not man.physiology.alive else "surrendered" if (b as OutlawBrain).mood == OutlawBrain.Mood.SURRENDERED \
					else "down" if (man.limp or man.prone) and m.outcome in ["standing", "fled"] else String(m.outcome)
			if now != m.outcome:
				men[id] = "%s, then %s" % [m.outcome, now] if _played.done else now
	var ph: Physiology = _played.player.wounds.physiology
	var you := ("dead (%s)" % String(ph.cause_of_death).replace("_", " ")) if not ph.alive else "out cold" if not ph.is_conscious() else "up"
	return {"started": _played.started, "over": _played.done, "t": snappedf(_played.t, 0.1), "ending": _played.record.get("ending", ""),
		"you": you, "men": men}


func _cmd_gf_aim(a: Array) -> Dictionary:
	var m := person(a[0]) if a.size() >= 2 else null
	if m == null or not m.parts.has(StringName(a[1])):
		return {"ok": false, "error": HELP.gf_aim}
	bridge._face((m.parts[StringName(a[1])] as Node3D).global_position)
	await physics_frames(1)
	return {"aimed": a[1]}


func _cmd_gf_watch(a: Array) -> Dictionary:
	var m := person(a[0]) if a.size() >= 1 else null
	if m == null:
		return {"ok": false, "error": HELP.gf_watch}
	_watch = {"man": m, "dist": float(a[1]) if a.size() > 1 else 3.0, "deg": float(a[2]) if a.size() > 2 else 40.0,
			"h": float(a[3]) if a.size() > 3 else 1.5, "fov": a[4] if a.size() > 4 else ""}
	_follow()
	await physics_frames(1)
	return {"watching": a[0]}


## The film camera (gf_watch): each frame from the side of him away from you, DEG round from there,
## pulled in short of whatever's between, on his chest. `camera player` (the bridge's) ends it.
var _watch := {}


func _physics_process(_delta: float) -> void:
	if not _postcam.is_empty():
		_post_follow(_delta)
	if not _climbcam.is_empty():
		_climb_follow(_delta)
	if not _watch.is_empty():
		if bridge._free_camera == null and _watch.get("placed", false):
			_watch = {}
			return
		_follow()


func _follow() -> void:
	var m := _watch.man as HumanBody
	if not is_instance_valid(m):
		_watch = {}
		return
	var chest := (m.parts[&"chest"] as Node3D).global_position if m.parts.has(&"chest") else m.global_position + Vector3.UP * 1.1
	var away := m.global_position - player.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else -m.global_basis.z
	var to := away.rotated(Vector3.UP, deg_to_rad(float(_watch.deg))) * float(_watch.dist) + Vector3.UP * (float(_watch.h) - (chest.y - m.global_position.y))
	var space := World.space(m)
	var q := PhysicsRayQueryParameters3D.create(chest, chest + to)
	q.exclude = m.parts.values().filter(func(p: Node) -> bool: return p is CollisionObject3D).map(func(p: CollisionObject3D) -> RID: return p.get_rid())
	var hit := space.intersect_ray(q)
	var at := chest + to
	if not hit.is_empty():
		at = chest + to.normalized() * maxf(chest.distance_to(hit.position) - 0.2, 0.5)
	var args := [at.x, at.y, at.z, chest.x, chest.y, chest.z]
	if str(_watch.fov) != "":
		args.append(_watch.fov)
	bridge._cmd_camera(args.map(func(v: Variant) -> String: return str(v)))
	_watch.placed = true


func _cmd_gf_hit(a: Array) -> Dictionary:
	var m := person(a[0]) if a.size() >= 2 else null
	if m == null or not m.parts.has(StringName(a[1])):
		return {"ok": false, "error": HELP.gf_hit}
	var b := get_tree().get_first_node_in_group(&"ballistics") as Ballistics
	var rev := player.revolver() as RevolverViewmodel
	if b == null or rev == null:
		return {"ok": false, "error": "no ballistics or revolver"}
	var eye := player.camera.global_position
	var dir := ((m.parts[StringName(a[1])] as Node3D).global_position - eye).normalized()
	var t := rev.tuning
	var exclude: Array[RID] = [player.get_rid()]
	var ball := b.fire(eye + dir * 0.3, dir, t.muzzle_velocity, t.bullet_mass, t.bullet_diameter, exclude)
	ball.form = t.form_factor
	ball.shooter = player
	GunSmoke.spawn(b.get_parent(), eye + dir * 0.6, dir)
	if GameAudio.enabled():
		GameAudio.gunshot(rev, eye)
	Events.shot_fired.emit(eye, dir, player)
	var wounds := m.wounds.size()
	await physics_frames(3)
	return {"hit": m.wounds.size() > wounds, "wounds": m.wounds.size()}


func _cmd_gf_minds(_a: Array) -> Dictionary:
	var out := {}
	for id: String in ["brody", "lyle", "kid"]:
		var m := person(id)
		var b := m.get_node_or_null(^"Brain") as OutlawBrain if m else null
		if b:
			out[id] = {"decision": b.decision, "fear": snappedf(b.fear, 0.01), "nerve": snappedf(b.nerve_now(), 0.01),
					"pain": snappedf(m.physiology.felt_pain(), 0.01), "bleed": snappedf(m.physiology.total_bleed_rate(), 0.01)}
	return {"men": out}


func _cmd_gf_trace(a: Array) -> Dictionary:
	var m := person(a[0]) if a.size() >= 1 else null
	if m == null:
		return {"ok": false, "error": HELP.gf_trace}
	var b := m.get_node_or_null(^"Brain") as OutlawBrain
	var secs := float(a[1]) if a.size() > 1 else 5.0
	var out: Array = []
	var t := 0.0
	while t < secs:
		var row := [snappedf(t, 0.01), snappedf(m.global_position.x, 0.01), snappedf(m.global_position.z, 0.01),
				snappedf(m.move_speed, 0.01), String(m.gait), String(m.pose), m.stumbling > 0.0, m.limp]
		if b:
			row.append_array([String(OutlawBrain.Tactic.keys()[b.tactic]), String(OutlawBrain.Mood.keys()[b.mood]),
					snappedf(b._react, 0.01), snappedf(b._stagger, 0.01), b._search != null, b.decision,
					arr(b.cover.get("at", Vector3.ZERO)), (b.cover.get("route", []) as Array).map(func(w: Vector3) -> Array: return arr(w))])
		out.append(row)
		await seconds(0.1)
		t += 0.1
	return {"trace": out, "cols": "t x z speed gait pose stumbling limp tactic mood react stagger searching decision"}


## The posts' film camera (gf_postcam, #566): finds a man of the gang at a post (Cover's narrow
## kind) and holds on him from behind his shoulder on the side he steps out to, so the post, the
## man bladed behind it, his steps out past its edge and you beyond are all in the shot; back to
## your eyes `hold` s after he's left it, then the next man at a post. Each cut is printed
## (`postcam FRAME T NAME on|off`: frames drawn, game seconds) to cut the film by.
var _postcam := {}


func _cmd_gf_postcam(a: Array) -> Dictionary:
	if a.size() == 1 and a[0] == "off":
		_postcam = {}
		bridge._cmd_camera(["player"])
		return {"postcam": "off"}
	_postcam = {"dist": float(a[0]) if a.size() > 0 else 3.2, "deg": float(a[1]) if a.size() > 1 else 50.0,
			"h": float(a[2]) if a.size() > 2 else 1.7, "hold": float(a[3]) if a.size() > 3 else 1.5, "man": null, "away": 0.0}
	return {"postcam": "on"}


func _at_post(m: HumanBody) -> OutlawBrain:
	if m == null or not is_instance_valid(m) or m.limp:
		return null
	var b := m.get_node_or_null(^"Brain") as OutlawBrain
	if b == null or not b.cover.get("narrow", false) or not b.tactic in [OutlawBrain.Tactic.HIDDEN, OutlawBrain.Tactic.PEEKING]:
		return null
	return b


func _post_follow(delta: float) -> void:
	var pc := _postcam
	var m: HumanBody = pc.man as HumanBody if is_instance_valid(pc.get("man")) else null
	var b := _at_post(m)
	if m != null and (b == null or (b.cover.post as Vector3).distance_to(pc.post) > 0.05):
		pc.away = float(pc.away) + delta
		if float(pc.away) > float(pc.hold) or not is_instance_valid(m):
			print("postcam %d %.2f %s off" % [Engine.get_frames_drawn(), Engine.get_physics_frames() / 60.0, m.person_id])
			pc.man = null
			bridge._cmd_camera(["player"])
		return
	pc.away = 0.0
	if m == null:
		for id: String in ["brody", "lyle", "kid"]:
			var c := person(id)
			var cb := _at_post(c)
			if cb != null:
				m = c
				b = cb
				pc.man = c
				pc.post = cb.cover.post
				pc.side = Vector3.ZERO
				pc.cam = Vector3.INF
				print("postcam %d %.2f %s on" % [Engine.get_frames_drawn(), Engine.get_physics_frames() / 60.0, id])
				break
		if m == null:
			return
	var post: Vector3 = pc.post
	var fwd := player.camera.global_position - post
	fwd.y = 0.0
	if fwd.length() < 0.3:
		return
	fwd = fwd.normalized()
	var across := Vector3.UP.cross(fwd)
	# The side he steps out to: where the step's going, else the way he faces bladed.
	var side := Vector3.ZERO
	if not b._step.is_empty():
		var o: Vector3 = (b._step.out_at as Vector3) - post
		side = across * signf(o.dot(across)) if absf(o.dot(across)) > 0.01 else Vector3.ZERO
	elif m.pose == &"post":
		var f := (-m.global_basis.z).dot(across)
		side = across * signf(f) if absf(f) > 0.3 else Vector3.ZERO
	if side != Vector3.ZERO:
		pc.side = side
	side = pc.side if pc.side != Vector3.ZERO else across
	var th := deg_to_rad(float(pc.deg))
	var look := post + Vector3.UP * 1.25 + side * 0.25 + fwd * 0.4
	var want := post + (-fwd * cos(th) + side * sin(th)) * float(pc.dist) + Vector3.UP * float(pc.h)
	# Short of a wall between.
	var q := PhysicsRayQueryParameters3D.create(look, want)
	q.exclude = m.parts.values().filter(func(p: Node) -> bool: return p is CollisionObject3D).map(func(p: CollisionObject3D) -> RID: return p.get_rid())
	var hit := World.space(m).intersect_ray(q)
	if not hit.is_empty():
		want = look + (want - look).normalized() * maxf(look.distance_to(hit.position) - 0.2, 0.6)
	var cam: Vector3 = want if pc.cam == Vector3.INF else (pc.cam as Vector3).lerp(want, 0.08)
	pc.cam = cam
	bridge._cmd_camera([str(cam.x), str(cam.y), str(cam.z), str(look.x), str(look.y), str(look.z), "62"])


## The climb's film camera (gf_climbcam, #572): finds a man of the gang going up for height
## (OutlawBrain's variant D `climb`: his cover's a `climb` spot and he's on his way), follows him
## from behind as he runs for the stair and up it, then holds behind his shoulder looking down past
## him at you while he fights from the rail; your eyes again HOLD s after he's left that spot or
## gone down. Prints `climbcam FRAME T NAME on|off` (the cuts).
var _climbcam := {}


func _cmd_gf_climbcam(a: Array) -> Dictionary:
	if a.size() == 1 and a[0] == "off":
		_climbcam = {}
		bridge._cmd_camera(["player"])
		return {"climbcam": "off"}
	_climbcam = {"dist": float(a[0]) if a.size() > 0 else 2.6, "h": float(a[1]) if a.size() > 1 else 0.7,
			"hold": float(a[2]) if a.size() > 2 else 3.0, "man": null, "away": 0.0}
	return {"climbcam": "on"}


func _climbing(m: HumanBody) -> OutlawBrain:
	if m == null or not is_instance_valid(m):
		return null
	var b := m.get_node_or_null(^"Brain") as OutlawBrain
	if b == null or not b.cover.get("climb", false):
		return null
	return b


func _climb_follow(delta: float) -> void:
	var cc := _climbcam
	var m: HumanBody = cc.man as HumanBody if is_instance_valid(cc.get("man")) else null
	var b := _climbing(m)
	if m != null and (b == null or m.limp or (b.cover.at as Vector3).distance_to(cc.spot) > 0.05):
		cc.away = float(cc.away) + delta
		if float(cc.away) > float(cc.hold):
			print("climbcam %d %.2f %s off" % [Engine.get_frames_drawn(), Engine.get_physics_frames() / 60.0, m.person_id])
			cc.man = null
			bridge._cmd_camera(["player"])
			return
	else:
		cc.away = 0.0
	if m == null:
		for id: String in ["brody", "lyle", "kid"]:
			var c := person(id)
			var cb := _climbing(c)
			if cb != null and cb.tactic == OutlawBrain.Tactic.MOVING and not c.limp:
				m = c
				b = cb
				cc.man = c
				cc.spot = cb.cover.at
				cc.cam = Vector3.INF
				print("climbcam %d %.2f %s on" % [Engine.get_frames_drawn(), Engine.get_physics_frames() / 60.0, id])
				break
		if m == null:
			return
	var chest := (m.parts[&"chest"] as Node3D).global_position if m.parts.has(&"chest") else m.global_position + Vector3.UP * 1.1
	# On his way: behind him, the way he runs; up there: behind his shoulder, looking at you.
	var fwd := -m.global_basis.z
	if b != null and b.tactic != OutlawBrain.Tactic.MOVING:
		fwd = player.camera.global_position - chest
	fwd.y = 0.0
	if fwd.length() < 0.1:
		return
	fwd = fwd.normalized()
	var side := Vector3.UP.cross(fwd)
	var look := chest + fwd * 2.0 + Vector3.DOWN * (0.6 if b != null and b.tactic != OutlawBrain.Tactic.MOVING else 0.0)
	var want := chest - fwd * float(cc.dist) + side * 0.6 + Vector3.UP * float(cc.h)
	var q := PhysicsRayQueryParameters3D.create(chest, want)
	q.exclude = m.parts.values().filter(func(p: Node) -> bool: return p is CollisionObject3D).map(func(p: CollisionObject3D) -> RID: return p.get_rid())
	var hit := World.space(m).intersect_ray(q)
	if not hit.is_empty():
		want = chest + (want - chest).normalized() * maxf(chest.distance_to(hit.position) - 0.2, 0.5)
	var cam: Vector3 = want if cc.cam == Vector3.INF else (cc.cam as Vector3).lerp(want, 0.1)
	cc.cam = cam
	bridge._cmd_camera([str(cam.x), str(cam.y), str(cam.z), str(look.x), str(look.y), str(look.z), "62"])
