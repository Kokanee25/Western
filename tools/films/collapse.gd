extends SceneTree
## A building coming down in the valley, to its end (#2326): a charge set against it (or its corner let go, as
## tools/loads_time.gd does in the lab), and then what the game itself makes of it, tick by tick: what the
## structures take of a frame, the world's bodies at the worst, when the last piece broke and what's left over its
## limit or hanging. Drawn (xvfb), a still at each of `--at`'s seconds after it too. A film's and a measure's tool,
## not the game's.
##
##   godot --headless --path . --fixed-fps 60 -s res://tools/films/collapse.gd -- [--building=saloon_b]
##       [--sticks=20 --by=-0.4,-0.4] | [--corner | --far]      a bundle by the building's own x,z (m; its front's least corner is 0,0)
##   xvfb-run -a godot --path . --rendering-driver vulkan --fixed-fps 60 -s res://tools/films/collapse.gd -- ... \
##       --region=saloon,24 --out=build/collapse [--size=960x540] [--at=0,1,3,6,10] [--hour=10]
##       [--from=-9,2.2,-15 --look=5,4.5,4]      the camera, in the building's own space (x along its front, up, z back from it);
##                                                several with `;` between, a still from each
##
## Without `--region` the whole valley (one game at a time); headless it's the numbers only. Untyped where it names
## the game's classes: -s scripts compile before the autoloads exist.

var opts := {"building": "saloon_b", "sticks": "20", "by": "-0.4,-0.4", "out": "build/collapse", "size": "960x540",
		"at": "0,1,3,6,10", "hour": "10", "from": "-9,2.2,-15", "look": "5,4.5,4", "most": "60", "warm": "3"}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		opts[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1) if "=" in a else "1"
	_run.call_deferred()


func _vec(s: String) -> Vector3:
	var p := s.split_floats(",")
	return Vector3(p[0], p[1], p[2])


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _bodies(valley: Node) -> int:
	return valley.find_children("*", "CollisionObject3D", true, false).size()


func _run() -> void:
	var drawn := DisplayServer.get_name() != "headless"
	var settings := root.get_node(^"Settings")
	settings.autosave = false
	settings.set_world(&"valley")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var vp: SubViewport = main.get_node(^"GameViewport")
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var valley: Node3D = main.find_child("Valley", true, false)
	await _ticks(60)
	var b: Node3D = null
	for st: Node in get_nodes_in_group(&"structures"):
		if "spec_path" in st and String(st.spec_path).get_file().get_basename() == opts.building:
			b = st
	if b == null:
		print("RESULT no %s standing here" % opts.building)
		quit(1)
		return
	var clock: Node = valley.find_child("DayCycle", true, false)
	clock.set_time(float(opts.hour))
	clock.set_physics_process(false)
	var box := AABB()
	for m: Object in b.get_members():
		box = m.structure_aabb() if box.size == Vector3.ZERO else box.merge(m.structure_aabb())
	var size := String(opts.size).split_floats("x")
	# You across the street from it, out of the blast's way, seeing it (it's whole and awake as it is for you).
	var player: Node3D = valley.get_node_or_null(^"Player")
	var views: Array = []
	var looks := String(opts.look).split(";")
	for v in String(opts.from).split(";"):
		views.append([b.to_global(_vec(v)), b.to_global(_vec(looks[mini(views.size(), looks.size() - 1)]))])
	var eye: Vector3 = views[0][0]
	var cam: Camera3D = null
	if player:
		player.global_position = eye - Vector3.UP * 1.6
		player.look_at(Vector3(views[0][1].x, player.global_position.y, views[0][1].z))
		if drawn:
			player.set_physics_process(false)
			player.visible = false
	if drawn:
		for n in main.find_children("*", "CanvasLayer", true, false):
			n.visible = false
		for n in valley.find_children("*", "Label3D", true, false) + valley.find_children("Posts", "MultiMeshInstance3D", true, false):
			n.visible = false
		vp.size = Vector2i(int(size[0]), int(size[1]))
		cam = Camera3D.new()
		cam.far = 4000.0
		cam.fov = 62.0
		valley.add_child(cam)
		cam.current = true
		DirAccess.make_dir_recursive_absolute(opts.out)
	print("RESULT %s at %s, its box %s; the camera at %s" % [b.structure_id, b.global_position, box, eye])
	await _ticks(300)  # (it wakes whole, a slice a tick, with you there)
	while b.last_analysis == null or b.last_analysis.running():
		await physics_frame
	var q: Object = load("res://src/structures/settle_queue.gd").find(self)
	var before := _bodies(valley)
	var pieces_before: int = b.rubble.size()
	var broken := [0, 0, 0]  # how many, the last's tick, the tick now
	var where := {}  # part of the building -> how many of it broke, and their middles summed
	var bus := root.get_node(^"Events")
	bus.member_broken.connect(func(id: StringName) -> void:
		if b.members.has(id):
			broken[0] += 1
			broken[1] = broken[2]
			var e: Array = where.get_or_add("/".join(String(id).split("/").slice(1, 3)), [0, Vector3.ZERO])
			e[0] += 1
			e[1] += b.members[id].structure_aabb().get_center())
	var Prof: GDScript = load("res://src/debug/prof.gd")
	var row: Array = load("res://config/frame_budget.tres").parts[&"structures"]
	Prof.on = true
	var at := {}
	for k: StringName in row + [&"settle_queue"]:
		at[k] = int(Prof._sum.get(k, 0))
	var sum_of := func(k: StringName) -> int: return int(Prof._sum.get(k, 0))
	var shots := Array(String(opts.at).split_floats(","))
	if opts.has("corner") or opts.has("far"):
		var list: Array = load("res://tools/loads_time_lib.gd").corner_of(b, opts.has("far"))
		var pushes: Array[Vector3] = []
		b.break_members(list, pushes)
		print("RESULT %d of the corner's ground members let go" % list.size())
	else:
		var by := String(opts.by).split_floats(",")
		var p: Vector3 = b.to_global(Vector3(by[0], 0.0, by[1]))
		p.y = float(by[2]) + b.global_position.y if by.size() > 2 else b.global_position.y + 0.15
		var s: Node = load("res://src/blast/dynamite_stick.gd").make(valley, p, Vector3.ZERO, 0.02, int(opts.sticks))
		s.light()
		print("RESULT %d sticks at %s" % [int(opts.sticks), p])
	var total := 0
	var took := {}  # the row's timers while the queue worked
	var worst := [0, 0]
	var idle := 0
	var busy := 0
	var most_bodies := before
	var by_s: Array[String] = []
	var in_s := 0
	var t := 0
	while t < int(float(opts.most) * 60.0):
		if not shots.is_empty() and t >= int(float(shots[0]) * 60.0):
			var s_at: float = shots.pop_front()
			if drawn:
				vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
				for v in views.size():
					cam.look_at_from_position(views[v][0], views[v][1])
					for i in int(opts.warm):  # (the light inside takes a few frames to come down to the room's)
						await process_frame
						t += 1
					vp.get_texture().get_image().save_png("%s/%05.1f_%d.png" % [opts.out, s_at, v])
				vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		await physics_frame
		t += 1
		broken[2] = t
		var tick := 0
		for k: StringName in row:
			var v: int = sum_of.call(k)
			tick += v - int(at[k])
			took[k] = int(took.get(k, 0)) + v - int(at[k]) if idle == 0 else int(took.get(k, 0))
			at[k] = v
		total += tick if idle == 0 else 0
		in_s += tick
		if tick > worst[0]:
			worst = [tick, t]
		if t % 60 == 0:
			by_s.append("%.2f" % (in_s / 60000.0))
			in_s = 0
			if t % 180 == 0 or t == 60:
				most_bodies = maxi(most_bodies, _bodies(valley))
		idle = idle + 1 if q == null or q.idle() else 0
		if idle == 0:
			busy = t
		if idle > 120 and shots.is_empty():
			break
	var settled: int = busy
	most_bodies = maxi(most_bodies, _bodies(valley))
	var game_over: Array = b.last_analysis.overloaded()
	var left: Object = b.start_analysis(true)
	left.advance(left.left())
	for id: StringName in left.overloaded().slice(0, 5):
		var m: Object = b.members[id]
		print("RESULT over: %s (%s), %.3f of its limit summed from the top; %s in the game's own last sums; %s, %.1f mm charred" % [id, m.kind,
				left.utilisation[id], "over" if id in game_over else "not over", "burning" if m.burning else "not burning", m.char_depth * 1000.0])
	var limit := int(ProjectSettings.get_setting("physics/jolt_physics_3d/limits/max_bodies", 0))
	print("RESULT %d members broke, the last %.1f s after; the queue done at %.1f s; %d over their limit, %d hanging; %d pieces" % [
			broken[0], broken[1] / 60.0, settled / 60.0, left.overloaded().size(), left.falling.size(), b.rubble.size() - pieces_before])
	var parts := where.keys()
	parts.sort_custom(func(x: String, y: String) -> bool: return where[x][0] > where[y][0])
	print("RESULT most of it: %s" % ", ".join(parts.slice(0, 12).map(func(k: String) -> String:
			return "%s %d at (%.0f, %.0f, %.0f)" % [k, where[k][0], where[k][1].x / where[k][0], where[k][1].y / where[k][0], where[k][1].z / where[k][0]])))
	print("RESULT structures (the budget's row) %.2f ms a tick over the %.1f s it took, the worst %.1f on tick %d; each second's mean: %s" % [
			total / 1000.0 / maxf(settled, 1.0), settled / 60.0, worst[0] / 1000.0, worst[1], ", ".join(by_s)])
	var names := took.keys()
	names.sort_custom(func(x: StringName, y: StringName) -> bool: return took[x] > took[y])
	print("RESULT   of it: %s" % ", ".join(names.map(func(k: StringName) -> String: return "%s %.2f" % [k, took[k] / 1000.0 / maxf(settled, 1.0)])))
	print("RESULT bodies: %d before, %d at the most, %.1f%% of max_bodies %d" % [before, most_bodies, 100.0 * most_bodies / limit, limit])
	quit()
