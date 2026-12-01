class_name RouteBench
## The ways' cost in the valley, for C2 (#1374): fixed routes in and round saloon B (each man's start
## to every other, to you, out of the door, to the street's places), each asked REPEAT times, timed,
## and every answer written out, so a change to Waypoints can be held to the same answers and its
## time compared. The lab's (fight.gd) with GF_ROUTE_BENCH=<tag>: writes build/route_bench_<tag>.json
## and quits.

const REPEAT := 3


static func run(places: Waypoints, space: PhysicsDirectSpaceState3D, starts: Array[Vector3], exclude: Array[RID], tag: String) -> void:
	var ends: Array[Vector3] = starts.duplicate()
	var names := places.points.keys()
	names.sort()
	# A spread of the town's places: every 40th by name (the street, the doors, other buildings).
	for i in range(0, names.size(), 40):
		ends.append(places.points[names[i]])
	var out := {"routes": [], "to_point_ms": 0.0, "route_ms": 0.0, "routes_from_ms": 0.0, "points": names.size()}
	for a: Vector3 in starts:
		for b: Vector3 in ends:
			if a == b:
				continue
			var way: Array[Vector3] = []
			var t0 := Time.get_ticks_usec()
			for k in REPEAT:
				way = places.route_to_point(space, a, b, exclude)
			out.to_point_ms += float(Time.get_ticks_usec() - t0) / 1000.0 / REPEAT
			out.routes.append(["p", _v(a), _v(b), way.map(_v)])
		for i in range(0, names.size(), 60):
			var way: Array[Vector3] = []
			var t0 := Time.get_ticks_usec()
			for k in REPEAT:
				way = places.route(space, a, names[i], exclude)
			out.route_ms += float(Time.get_ticks_usec() - t0) / 1000.0 / REPEAT
			out.routes.append(["r", _v(a), String(names[i]), way.map(_v)])
		var t1 := Time.get_ticks_usec()
		var all := {}
		for k in REPEAT:
			all = places.routes_from(space, a, exclude, 12.0)
		out.routes_from_ms += float(Time.get_ticks_usec() - t1) / 1000.0 / REPEAT
		var ks := all.keys()
		ks.sort()
		out.routes.append(["f", _v(a), ks.map(func(k: StringName) -> Array: return [String(k), (all[k] as Array).map(_v)])])
	for k in ["to_point_ms", "route_ms", "routes_from_ms"]:
		out[k] = snappedf(out[k], 0.01)
	# A sweep (Cover.path_clear) against a ray (Sight.cast, the cover search's lines), from each start
	# to each end: what one query of each costs here.
	var n_q := 0
	var t3 := Time.get_ticks_usec()
	for a: Vector3 in starts:
		for b: Vector3 in ends:
			Cover.path_clear(space, a, b, exclude)
			n_q += 1
	out["sweep_ms"] = snappedf(float(Time.get_ticks_usec() - t3) / 1000.0 / n_q, 0.001)
	t3 = Time.get_ticks_usec()
	for a: Vector3 in starts:
		for b: Vector3 in ends:
			Sight.cast(space, a + Vector3.UP * 0.75, b + Vector3.UP * 0.75, Layers.WORLD, exclude)
	out["ray_ms"] = snappedf(float(Time.get_ticks_usec() - t3) / 1000.0 / n_q, 0.001)
	t3 = Time.get_ticks_usec()
	for a: Vector3 in starts:
		for b: Vector3 in ends:
			Waypoints._walkable(space, a, b, exclude)
	out["walkable_ms"] = snappedf(float(Time.get_ticks_usec() - t3) / 1000.0 / n_q, 0.001)
	t3 = Time.get_ticks_usec()
	for a: Vector3 in starts:
		for b: Vector3 in ends:
			Cover._ground(space, b, exclude)
	out["ground_ms"] = snappedf(float(Time.get_ticks_usec() - t3) / 1000.0 / n_q, 0.001)
	print("route_bench %s: a sweep %.3f ms, a ray %.3f ms, a walk %.3f ms, a ground look %.3f ms (%d each)" % [tag, out.sweep_ms, out.ray_ms, out.walkable_ms, out.ground_ms, n_q])
	var tree := (Engine.get_main_loop() as SceneTree)
	var t2 := Time.get_ticks_usec()
	var pos := {}
	for k in 5:
		pos = BugRecorder.positions(tree)
	out["positions_ms"] = snappedf(float(Time.get_ticks_usec() - t2) / 5000.0, 0.01)
	out["people"] = pos.size()
	out["in_group"] = tree.get_nodes_in_group(&"people").size()
	t2 = Time.get_ticks_usec()
	BugRecorder.snapshot(tree, 0)
	out["snapshot_ms"] = snappedf(float(Time.get_ticks_usec() - t2) / 1000.0, 0.01)
	out["nodes"] = tree.get_node_count()
	print("route_bench %s: positions %.2f ms (%d people of %d), snapshot %.2f ms, %d nodes" % [tag, out.positions_ms, out.people, out.in_group, out.snapshot_ms, out.nodes])
	var f := FileAccess.open("res://build/route_bench_%s.json" % tag, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, " ", false))
	f.close()
	print("route_bench %s: to_point %.1f ms, route %.1f ms, routes_from %.1f ms over %d routes" % [tag, out.to_point_ms, out.route_ms, out.routes_from_ms, out.routes.size()])


static func _v(p: Vector3) -> Array:
	return [snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001)]
