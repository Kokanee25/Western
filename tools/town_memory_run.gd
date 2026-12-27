extends SceneTree
## Room for the whole town, measured (#2200 step 4): the valley loaded as the game loads it and warmed, its
## memory read where you start (the crossroads), then a run into town: you're put well out along Main
## Street, the town rests, and you come back in at a run, every tick's cost of making members read.
##
##   godot --headless --fixed-fps 60 -s res://tools/town_memory_run.gd -- --world=valley
##       [--stand-ins]        the planned town's sixteen more buildings stood in (today's specs at about
##                            their member counts, on the lots' line beyond the town's west end)
##       [--no-town-memory]   every building whole, as before (TownMemory's own switch): the before
##       [--no-run]           the memory only
##       [--stages]           each tick of the run in over 1 ms: which of the keeper's calls took it, and
##                            whether the thread was working or waiting for a core
##       [--floor]            then every far resting building stripped to what it needs to be drawn and
##                            solid, and what's left read (tools/town_floor_lib.gd, #2209); it ends there
##       [--guard]            exit 1 if the peak is over the budget's (config/frame_budget.tres:
##                            `town_peak_held_mb` with the stand-ins, `valley_peak_mb` without)
##       [--json=build/town_memory_run.json]
##
## One valley game at a time. Lavapipe and the clock drift: compare runs taken in turn.

const LIB := "res://tools/member_memory_lib.gd"
## The buildings still to come (the issue's list), each stood in by one of today's specs of about its size.
const STAND_INS: Array = [["bank", "jail"], ["blacksmith", "barber"], ["livery", "barber"], ["wagonwright", "barber"],
		["bakery", "barber"], ["butcher", "barber"], ["hardware", "doctor"], ["carpenter", "barber"], ["assay", "harlan_cabin"],
		["land_office", "barber"], ["house_2", "harlan_cabin"], ["house_3", "harlan_cabin"], ["house_4", "harlan_cabin"],
		["house_5", "harlan_cabin"], ["house_6", "harlan_cabin"], ["boarding_house", "jail"]]
const RUN_SPEED := 6.0  # (config/player_tuning.tres's run_speed)

var json_out := ""
var stand_ins := false
var run := true
var guard := false
var floor_of := false


func _initialize() -> void:
	if not NativeGuard.require(self):
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--json="):
			json_out = a.trim_prefix("--json=")
		elif a == "--stand-ins":
			stand_ins = true
		elif a == "--no-run":
			run = false
		elif a == "--guard":
			guard = true
		elif a == "--floor":
			floor_of = true
			run = false
	_run.call_deferred()


static func mb() -> float:
	return OS.get_static_memory_usage() / 1048576.0


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _warm() -> void:
	var quiet := 0
	while quiet < 30:
		await _ticks(1)
		quiet = 0 if get_nodes_in_group(&"structures").any(func(st: Node) -> bool:
				return st.last_analysis != null and st.last_analysis.running()) else quiet + 1
	await _ticks(200)


func _settle(tm: Node, most := 6000) -> int:
	var n := 0
	while tm != null and not tm.settled() and n < most:
		await _ticks(1)
		n += 1
	return n


func _run() -> void:
	var lib: GDScript = load(LIB)
	var out := {}
	await _ticks(3)
	root.get_node(^"Settings").autosave = false
	load("res://src/world/valley_terrain.gd").main()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _ticks(3)
	var valley: Node = main.find_child("Valley", true, false)
	var tm: Node = get_first_node_in_group(&"town_memory")
	var layout: Object = valley.layout
	var cross: Vector3 = layout.crossroads()
	var heading: float = layout.main_street_heading()
	var along := Vector3(-sin(heading), 0.0, -cos(heading))  # (the way you face at the start: down Main Street)
	if stand_ins:
		var side := along.cross(Vector3.UP)
		var total := 0
		for i in STAND_INS.size():
			var b: Node3D = load("res://src/structures/spec_building.gd").new()
			b.set(&"spec_path", "res://config/buildings/%s.json" % STAND_INS[i][1])
			b.set(&"structure_id", StringName("stand_in_" + String(STAND_INS[i][0])))
			b.name = "StandIn_" + String(STAND_INS[i][0])
			# Past the town's west end, a lot's width apart, either side of the street's line.
			b.position = cross + along * (260.0 + 16.0 * (i / 2)) + side * (14.0 if i % 2 == 0 else -26.0)
			valley.add_child(b)
			total += b.member_count()
			if tm != null:
				tm.add(b, true)
			await _ticks(1)
		out["stand_ins"] = STAND_INS.size()
		out["stand_in_members"] = total
		print("stand-ins: %d buildings, %d members" % [STAND_INS.size(), total])
	await _warm()
	var waited := await _settle(tm)
	var rss: Vector2 = lib.rss() / 1024.0
	var counts: Vector2i = tm.counts() if tm != null else Vector2i.ZERO
	var members := 0
	for st: Node in get_nodes_in_group(&"structures"):
		members += st.member_count()
	out["warmed"] = {"static_mb": mb(), "rss_mb": rss.y, "peak_mb": rss.x, "rows": counts.x, "of": counts.y, "members": members}
	print("warmed at the crossroads: static %.0f MB, RSS %.0f, peak %.0f; %d of the buildings' %d members are rows (%d members in all); settled in %d ticks" % [
			mb(), rss.y, rss.x, counts.x, counts.y, members, waited])
	var SS: GDScript = load("res://src/structures/structure_sleep.gd")
	print("  whole wakes so far: %s" % [SS.whole_wakes])
	if tm != null:
		out["warmed"]["load_analyses_ms"] = tm.warmed_ms
		print("  first analyses of the buildings rested in the load: %.0f ms of the load" % tm.warmed_ms)
	_table(tm)
	if floor_of and tm != null:
		var floor_lib: GDScript = load("res://tools/town_floor_lib.gd")
		var fb: Resource = load("res://config/frame_budget.tres")
		var t: Dictionary = floor_lib.run(self, tm)
		floor_lib.report(t, rss.x - float(fb.valley_peak_mb))
		out["floor"] = t
		if json_out != "":
			var f := FileAccess.open(json_out, FileAccess.WRITE)
			f.store_string(JSON.stringify(out, "\t"))
			f.close()
		quit(0)
		return
	if run and tm != null:
		var player: Node3D = get_first_node_in_group(&"player")
		# Out of town along Main Street's line (back from the start till no town building is within
		# 100 m), until it rests.
		var town: Array = tm._all.filter(func(st: Node) -> bool: return st.bounds_distance(cross) < 400.0)
		var clear := func(p: Vector3) -> float:
			var least := INF
			for st: Node in town:
				least = minf(least, st.bounds_distance(p))
			return least
		var back := 60.0
		while clear.call(cross - along * back) < 100.0 and back < 900.0:
			back += 20.0
		var fore := 60.0
		while clear.call(cross + along * fore) < 100.0 and fore < 900.0:
			fore += 20.0
		var far: Vector3 = cross - along * back
		print("the run: from %.0f m back of the crossroads to %.0f m past it" % [back, fore])
		var y: float = player.global_position.y
		waited = 0
		var held := 0
		while waited < 20000 and (held < int((tm.hold_s + 2.0) * 60.0) or not tm.settled()):
			# (held there every tick: the game walks a man it finds off the ground back)
			player.global_position = Vector3(far.x, y, far.z)
			if player is CharacterBody3D:
				player.velocity = Vector3.ZERO
			await _ticks(1)
			waited += 1
			held += 1
		counts = tm.counts()
		rss = lib.rss() / 1024.0
		out["away"] = {"static_mb": mb(), "rss_mb": rss.y, "rows": counts.x, "of": counts.y, "ticks": waited}
		print("out of town: static %.0f MB, RSS %.0f; %d of %d are rows (rested in %d ticks)" % [mb(), rss.y, counts.x, counts.y, waited])
		_table(tm)
		# In at a run, down Main Street and out the far end.
		SS.whole_wakes.clear()
		var single0: int = SS.single_wakes
		var piece0: int = SS.piece_wakes
		var looks0: int = SS.looks
		var mr: GDScript = load("res://src/structures/mesh_recipe.gd")  # (by path: a tool's script is read before the game's autoloads are)
		var recipes0: int = mr.made
		var recipes_us0: int = mr.made_us
		var dear: Array[String] = []
		var woken0: int = tm.woken
		var stc: GDScript = load("res://src/structures/structure.gd")
		var shared0: Array = [stc.shared_made, stc.shared_found, stc.shared_us, stc.shared_copied, stc.shared_copy_us]
		var shared_worst := 0
		var worst := 0.0
		var sum := 0.0
		var ticks := 0
		var most_rows := 0
		var over := 0
		var lag := 0  # the most members still resting in pieces within 10 m of you
		var made_worst := 0.0
		var made_over := 0
		var dist := 0.0
		var last_rows: int = counts.x
		var control := PackedInt32Array()
		tm.worst_whole_ms = 0.0
		tm.worst_wake_ms = 0.0
		tm.worst_rest_ms = 0.0
		for a in OS.get_cmdline_user_args():
			if a == "--stages" or a.begins_with("--stages="):
				SS.timing = true
				if a.contains("="):
					tm.slow_over_ms = float(a.get_slice("=", 1))  # (--stages=0.8: the near misses too)
		tm.slow_ticks.clear()
		while dist < back + fore:
			dist += RUN_SPEED / 60.0
			var at: Vector3 = far + along * dist
			player.global_position = Vector3(at.x, y, at.z)
			SS.made_us = 0
			var looks_at: int = SS.looks
			var meshes_at: int = mr.made
			var meshes_us_at: int = mr.made_us
			var woken_at: int = tm.woken
			var shared_at: int = stc.shared_us + stc.shared_copy_us
			if SS.timing:
				# The control: the same sum every tick, about as long as the keeper's share (no memory asked
				# for, nothing of the engine's called). What it takes over its usual is the machine's doing
				# (the host taking the processor), not the game's: a run whose control is late can't be
				# held against the keeper.
				var c0 := Time.get_ticks_usec()
				var acc := 0.0
				for k in 10000:
					acc += float(k) * 0.5
				control.append(Time.get_ticks_usec() - c0)
			await _ticks(1)
			ticks += 1
			shared_worst = maxi(shared_worst, stc.shared_us + stc.shared_copy_us - shared_at)
			var made_ms: float = SS.made_us / 1000.0
			made_worst = maxf(made_worst, made_ms)
			if made_ms > 1.0:
				made_over += 1
			if made_ms > 1.0 or tm.last_ms > 1.0:
				# (which ticks, and what was in them: a light's looks, the slices, boards' meshes made again)
				dear.append("%.0f m: %.2f ms making (%d looked at, %d in slices; %d meshes made again, %.2f ms), town memory's share %.2f" % [
						dist, made_ms, SS.looks - looks_at, tm.woken - woken_at, mr.made - meshes_at,
						(mr.made_us - meshes_us_at) / 1000.0, tm.last_ms])
			worst = maxf(worst, tm.last_ms)
			sum += tm.last_ms
			if tm.last_ms > 1.0:
				over += 1
			var rows_now: int = tm.counts().x
			most_rows = maxi(most_rows, last_rows - rows_now)
			last_rows = rows_now
			if ticks % 30 == 0:
				var near_rows := 0
				for st: Node in tm._all:
					if st.bounds_distance(at) <= 10.0:
						near_rows += st.sleep.resting_near(at, 10.0)
				lag = maxi(lag, near_rows)
		out["run"] = {"ticks": ticks, "worst_ms": worst, "mean_ms": sum / ticks, "ticks_over_1ms": over, "most_rows_a_tick": most_rows,
				"woken": tm.woken - woken0, "whole_wakes": SS.whole_wakes.size(),
				"single_wakes": SS.single_wakes - single0, "piece_wakes": SS.piece_wakes - piece0, "resting_within_10m_most": lag, "made_worst_ms": made_worst, "made_ticks_over_1ms": made_over}
		print("the run in (%.0f m at %.0f m/s, %d ticks): making members took %.2f ms a tick at worst, %.2f on average, %d ticks over 1 ms; %d members made, %d at most a tick" % [
				dist, RUN_SPEED, ticks, worst, sum / ticks, over, tm.woken - woken0, most_rows])
		out["run"]["looks"] = SS.looks - looks0
		print("  resting boards a light's rays read, none made: %d" % (SS.looks - looks0))
		out["run"]["meshes_made"] = mr.made - recipes0
		out["run"]["meshes_made_ms"] = (mr.made_us - recipes_us0) / 1000.0
		out["run"]["dear_ticks"] = dear
		print("  shared boards' meshes made again (MeshRecipe): %d, %.1f ms in all" % [mr.made - recipes0, (mr.made_us - recipes_us0) / 1000.0])
		out["run"]["shared_meshes"] = {"made": stc.shared_made - shared0[0], "found": stc.shared_found - shared0[1],
				"ms": (stc.shared_us - shared0[2]) / 1000.0, "copied": stc.shared_copied - shared0[3],
				"copy_ms": (stc.shared_copy_us - shared0[4]) / 1000.0, "worst_tick_ms": shared_worst / 1000.0}
		print("  kit props' meshes asked for by what they hold (Structure.shared_mesh): %d made, %d found, %.1f ms; copied to be changed in place: %d, %.1f ms; %.2f ms a tick at worst" % [
				stc.shared_made - shared0[0], stc.shared_found - shared0[1], (stc.shared_us - shared0[2]) / 1000.0,
				stc.shared_copied - shared0[3], (stc.shared_copy_us - shared0[4]) / 1000.0, shared_worst / 1000.0])
		for line in dear.slice(0, 24):
			print("    over 1 ms at " + line)
		print("  whole buildings made at once: %d %s; members made one at a time: %d; batch pieces at once: %d; most members resting in cells within 10 m of you: %d" % [
				SS.whole_wakes.size(), SS.whole_wakes, SS.single_wakes - single0, SS.piece_wakes - piece0, lag])
		print("  every member made on a tick, whoever asked (a light's ray, a foot, the slices): %.2f ms at worst, %d ticks over 1 ms" % [made_worst, made_over])
		print("  the worst tick's share: waking %.2f ms (of it a building's analysis beginning: %.2f), resting %.2f ms" % [tm.worst_wake_ms, tm.worst_whole_ms, tm.worst_rest_ms])
		if SS.timing:
			SS.timing = false
			var sorted := control.duplicate()
			sorted.sort()
			var usual: int = sorted[sorted.size() / 2]
			var late := [0, 0, 0]
			for c in control:
				for j in 3:
					if c - usual > [300, 700, 1000][j]:
						late[j] += 1
			var control_over := 0
			for c in control:
				if c > 1000:
					control_over += 1
			out["run"]["control"] = {"usual_ms": usual / 1000.0, "worst_ms": sorted[-1] / 1000.0, "late_over_0_3": late[0], "late_over_0_7": late[1],
					"late_over_1": late[2], "ticks_over_1": control_over}
			print("  the control (the same sum every tick, %.2f ms as a rule): %.2f ms at worst, %d ticks over 1 ms; late by over 0.3 ms on %d ticks, over 0.7 on %d, over 1.0 on %d" % [
					usual / 1000.0, sorted[-1] / 1000.0, control_over, late[0], late[1], late[2]])
			out["run"]["slow_ticks"] = tm.slow_ticks
			for e: Dictionary in tm.slow_ticks:
				var parts: Array = []
				for k: StringName in e.stages:
					if int(e.stages[k]) >= 50:
						parts.append([-int(e.stages[k]), "%s %.2f" % [k, int(e.stages[k]) / 1000.0]])
				parts.sort()
				print("    a %s tick of %.2f ms: waiting for a core %.2f ms (taken off %d times), %d pages touched for the first time; %s" % [e.what, e.ms,
						e.queued_us / 1000.0, e.switches, e.new_pages, ", ".join(parts.map(func(x: Array) -> String: return x[1]))])
		out["run"]["worst_wake_ms"] = tm.worst_wake_ms
		out["run"]["worst_rest_ms"] = tm.worst_rest_ms
		_table(tm)
		rss = lib.rss() / 1024.0
		out["end"] = {"static_mb": mb(), "rss_mb": rss.y, "peak_mb": rss.x}
		print("at the end: static %.0f MB, RSS %.0f, peak %.0f" % [mb(), rss.y, rss.x])
	if run and tm == null:
		# The same walk with every building whole (the before): what the memory does over it.
		var player: Node3D = get_first_node_in_group(&"player")
		var y: float = player.global_position.y
		var back := 160.0
		var fore := 200.0
		var dist := -12.0 * RUN_SPEED  # (twelve seconds stood out of town first)
		while dist < back + fore:
			dist += RUN_SPEED / 60.0
			var at: Vector3 = cross - along * back + along * maxf(dist, 0.0)
			player.global_position = Vector3(at.x, y, at.z)
			if player is CharacterBody3D:
				player.velocity = Vector3.ZERO
			await _ticks(1)
		rss = lib.rss() / 1024.0
		out["end"] = {"static_mb": mb(), "rss_mb": rss.y, "peak_mb": rss.x}
		print("at the end (every building whole, the same run from %.0f m back to %.0f m past): static %.0f MB, RSS %.0f, peak %.0f" % [back, fore, mb(), rss.y, rss.x])
	var code := 0
	if guard:
		var fb: Resource = load("res://config/frame_budget.tres")
		var limit: float = fb.town_peak_held_mb if stand_ins else fb.valley_peak_mb
		var peak: float = (lib.rss() / 1024.0).x
		var over := peak > limit
		out["guard"] = {"peak_mb": peak, "limit_mb": limit, "over": over}
		print("guard: the %s peak RSS %.0f MB of %.0f%s" % ["town's (the planned buildings stood in)" if stand_ins else "valley's", peak, limit, " OVER" if over else ""])
		code = 1 if over else 0
	if json_out != "":
		var f := FileAccess.open(json_out, FileAccess.WRITE)
		f.store_string(JSON.stringify(out, "\t"))
		f.close()
	quit(code)


func _table(tm: Node) -> void:
	if tm == null:
		return
	var line := ""
	for st: Node in tm._all:
		var why := String(st.unquiet())
		line += "%s %d/%d%s%s  " % [String(st.name).trim_prefix("Building_"), st.sleep.asleep_n(), st.member_count(), "" if st.analysed() else "*",
				"" if why == "" else " (%s)" % why]
	print("  rows/members a building (* not analysed yet): %s" % line)
	for st: Node in tm._all:
		if st.sleep.asleep_n() * 2 < st.member_count():
			print("    %s's nodes: %s; far since %s, rested at wakes %s (wakes %d)" % [String(st.name).trim_prefix("Building_"), st.sleep.why_awake(),
					tm._far_since.get(st, "never"), tm._rested.get(st, "never"), st.sleep.wakes])
