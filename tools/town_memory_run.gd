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
	if run and tm != null:
		var player: Node3D = get_first_node_in_group(&"player")
		# Out of town the way you came (behind where you start), until it rests.
		var far: Vector3 = cross - along * 220.0
		player.global_position = Vector3(far.x, player.global_position.y, far.z)
		await _ticks(int((tm.hold_s + 2.0) * 60.0))
		waited = await _settle(tm, 20000)
		counts = tm.counts()
		rss = lib.rss() / 1024.0
		out["away"] = {"static_mb": mb(), "rss_mb": rss.y, "rows": counts.x, "of": counts.y, "ticks": waited}
		print("220 m out of town: static %.0f MB, RSS %.0f; %d of %d are rows (rested in %d ticks)" % [mb(), rss.y, counts.x, counts.y, waited])
		# In at a run, down Main Street and out the far end.
		SS.whole_wakes.clear()
		var single0: int = SS.single_wakes
		var piece0: int = SS.piece_wakes
		var woken0: int = tm.woken
		var near0: int = tm.near_made
		var worst := 0.0
		var sum := 0.0
		var ticks := 0
		var most_rows := 0
		var over := 0
		var lag := 0  # the most rows of buildings within 20 m of you still resting
		var dist := 0.0
		var last_rows: int = counts.x
		while dist < 220.0 + 260.0:
			dist += RUN_SPEED / 60.0
			var at: Vector3 = far + along * dist
			player.global_position = Vector3(at.x, player.global_position.y, at.z)
			await _ticks(1)
			ticks += 1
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
					if st.bounds_distance(at) <= 20.0:
						near_rows += st.sleep.asleep_n()
				lag = maxi(lag, near_rows)
		out["run"] = {"ticks": ticks, "worst_ms": worst, "mean_ms": sum / ticks, "ticks_over_1ms": over, "most_rows_a_tick": most_rows,
				"woken": tm.woken - woken0, "made_at_once_near": tm.near_made - near0, "whole_wakes": SS.whole_wakes.size(),
				"single_wakes": SS.single_wakes - single0, "piece_wakes": SS.piece_wakes - piece0, "resting_within_20m_most": lag}
		print("the run in (%.0f m at %.0f m/s, %d ticks): making members took %.2f ms a tick at worst, %.2f on average, %d ticks over 1 ms; %d members made, %d at most a tick" % [
				dist, RUN_SPEED, ticks, worst, sum / ticks, over, tm.woken - woken0, most_rows])
		print("  made at once because you were on top of them: %d; whole buildings at once: %d %s; one at a time: %d; by the piece: %d; most rows resting in buildings within 20 m of you: %d" % [
				tm.near_made - near0, SS.whole_wakes.size(), SS.whole_wakes, SS.single_wakes - single0, SS.piece_wakes - piece0, lag])
		rss = lib.rss() / 1024.0
		out["end"] = {"static_mb": mb(), "rss_mb": rss.y, "peak_mb": rss.x}
		print("at the end: static %.0f MB, RSS %.0f, peak %.0f" % [mb(), rss.y, rss.x])
	if json_out != "":
		var f := FileAccess.open(json_out, FileAccess.WRITE)
		f.store_string(JSON.stringify(out, "\t"))
		f.close()
	quit()
