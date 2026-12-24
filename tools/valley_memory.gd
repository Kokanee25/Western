extends SceneTree
## The valley's memory, broken down (#2200 step 0): the valley loaded as the game loads it and warmed (every
## building's first analysis in, as `perf_bench --world=valley --scene=load` waits), then taken apart a part
## at a time, each drop in Godot's static memory that part's cost:
##   - every structure by member_memory_lib's parts (the members' nodes and scripts, their rows, the support
##     graph, meshes, shapes, bodies, batches, what else hangs in it), summed and a building;
##   - then the valley's other children, one at a time (the folk, the ground, the scenery, ...);
##   - what's left when the whole scene is gone (resources still held: scripts, cached meshes and textures).
## The textures are counted apart (every texture a drawn node's materials reach, by its image's bytes):
## headless they're RAM (the dummy renderer keeps each image), on a GPU video memory.
##
##   godot --headless -s res://tools/valley_memory.gd -- [--json=build/valley_memory.json]
##
## One valley game at a time: nothing else running. It ends by quitting with the world half freed.

const LIB := "res://tools/member_memory_lib.gd"

var json_out := ""


func _initialize() -> void:
	if not NativeGuard.require(self):
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--json="):
			json_out = a.trim_prefix("--json=")
	_run.call_deferred()


static func mb() -> float:
	return OS.get_static_memory_usage() / 1048576.0


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	var lib: GDScript = load(LIB)
	await _frames(3)
	var engine_mb := mb()
	root.get_node(^"Settings").autosave = false
	load("res://src/world/valley_terrain.gd").main()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	var loaded := {"static_mb": mb(), "rss": lib.rss() / 1024.0}
	var quiet := 0
	while quiet < 30:
		await _frames(1)
		quiet = 0 if get_nodes_in_group(&"structures").any(func(st: Node) -> bool:
				return st.last_analysis != null and st.last_analysis.running()) else quiet + 1
	await _frames(200)
	var warmed := {"static_mb": mb(), "rss": lib.rss() / 1024.0}
	var valley: Node = main.find_child("Valley", true, false)
	print("loaded: static %.0f MB, RSS %.0f, peak %.0f" % [loaded.static_mb, loaded.rss.y, loaded.rss.x])
	print("warmed: static %.0f MB, RSS %.0f, peak %.0f (engine and autoloads before the load: %.0f MB)" % [
			warmed.static_mb, warmed.rss.y, warmed.rss.x, engine_mb])

	# --- the textures, counted (not freed: shared) ---
	var tex := _textures(root)
	print("textures reached from drawn nodes: %d, %.0f MB (the biggest: %s)" % [tex.n, tex.mb, JSON.stringify(tex.top)])

	# --- the structures, taken apart ---
	var all: Array = get_nodes_in_group(&"structures")
	var top_of := {}
	var depth := {}
	for st: Node in all:
		var top: Node = st
		var d := 0
		var p := st.get_parent()
		while p != null:
			if p.is_in_group(&"structures"):
				top = p
				d += 1
			p = p.get_parent()
		top_of[st] = top
		depth[st] = d
	all.sort_custom(func(a: Node, b: Node) -> bool: return depth[a] > depth[b])  # (the nested first: kit props)
	var parts_sum := {}
	var by_top := {}  # top -> {name, members, kit_members, mb}
	for st: Node in all:
		var top: Node = top_of[st]
		if not by_top.has(top):
			by_top[top] = {"name": String(top.name), "class": _class_of(top), "members": 0, "kit_members": 0, "kits": 0, "mb": 0.0, "parts": {}}
	for st: Node in all:
		var row: Dictionary = by_top[top_of[st]]
		st.wait_analysis()
		if st._shadow_task >= 0:
			WorkerThreadPool.wait_for_task_completion(st._shadow_task)
			st._shadow_task = -1
		if st._batch_task >= 0:
			WorkerThreadPool.wait_for_task_completion(st._batch_task)
			st._batch_task = -1
		var n: int = st.member_count()
		if top_of[st] == st:
			row.members += n
		else:
			row.kit_members += n
			row.kits += 1
		var parts: Dictionary = lib.take_apart(st)
		for k: String in parts:
			var v := float(parts[k]) / 1024.0
			parts_sum[k] = float(parts_sum.get(k, 0.0)) + v
			row.parts[k] = float(row.parts.get(k, 0.0)) + v
			row.mb += v
	var after_structures := mb()
	var rows: Array = by_top.values()
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.mb > b.mb)
	var members := 0
	var kit_members := 0
	for r: Dictionary in rows:
		members += int(r.members)
		kit_members += int(r.kit_members)
	print("\nstructures: %d (%d top), %d members + %d in %s nested (kit props); %.0f MB in all" % [
			all.size(), rows.size(), members, kit_members, "structures", warmed.static_mb - after_structures])
	print("  by part, MB (KB a member):")
	var keys := parts_sum.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return parts_sum[a] > parts_sum[b])
	for k: String in keys:
		print("    %-62s %8.1f  (%.2f)" % [k, parts_sum[k], parts_sum[k] * 1024.0 / maxf(members + kit_members, 1)])
	print("  by building (over 1 MB), MB, members (+ kit props' members), KB a member:")
	var small_mb := 0.0
	var small_n := 0
	var small_members := 0
	for r: Dictionary in rows:
		var n := int(r.members) + int(r.kit_members)
		if float(r.mb) >= 1.0:
			print("    %-34s %-22s %8.1f  %6d (+%5d in %3d)  %6.1f" % [r.name, r["class"], r.mb, r.members, r.kit_members, r.kits, float(r.mb) * 1024.0 / maxf(n, 1)])
		else:
			small_mb += float(r.mb)
			small_n += 1
			small_members += n
	print("    %-34s %-22s %8.1f  %6d" % ["(%d smaller ones)" % small_n, "", small_mb, small_members])

	# --- the valley's other children ---
	var others := []
	var kids: Array = valley.get_children() if valley else []
	for c: Node in kids:
		var nm := String(c.name)
		var cl := _class_of(c)
		var before := mb()
		c.free()
		others.append({"name": nm, "class": cl, "mb": before - mb()})
	others.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.mb > b.mb)
	var after_kids := mb()
	print("\nthe valley's other children: %.0f MB in all; over 2 MB:" % (after_structures - after_kids))
	for o: Dictionary in others:
		if float(o.mb) >= 2.0:
			print("    %-34s %-22s %8.1f" % [o.name, o["class"], o.mb])
	main.free()
	var after_main := mb()
	print("\nthe rest of the scene (main, the HUD, ...): %.0f MB" % (after_kids - after_main))
	print("left with the scene gone: %.0f MB (the engine and autoloads were %.0f before the load: %.0f MB of resources, scripts and caches still held)" % [
			after_main, engine_mb, after_main - engine_mb])
	print("RSS over Godot's static memory when warmed: %.0f MB (Jolt's and the plugin's own, the allocator's slack, the program itself)" % (
			warmed.rss.y - warmed.static_mb))
	if json_out != "":
		var f := FileAccess.open(json_out, FileAccess.WRITE)
		f.store_string(JSON.stringify({"engine_mb": engine_mb, "loaded": {"static_mb": loaded.static_mb, "rss_mb": loaded.rss.y, "peak_mb": loaded.rss.x},
				"warmed": {"static_mb": warmed.static_mb, "rss_mb": warmed.rss.y, "peak_mb": warmed.rss.x}, "textures": tex,
				"members": members, "kit_members": kit_members, "parts_mb": parts_sum, "buildings": rows.map(func(r: Dictionary) -> Dictionary:
					return {"name": r.name, "class": r["class"], "members": r.members, "kit_members": r.kit_members, "mb": r.mb, "parts": r.parts}),
				"others": others, "scene_rest_mb": after_kids - after_main, "left_mb": after_main}, "  "))
	quit(0)


static func _class_of(n: Node) -> String:
	var s: Script = n.get_script()
	if s != null and s.get_global_name() != &"":
		return String(s.get_global_name())
	return n.get_class()


## Every texture a drawn node's materials (and their sub-resources) reach, once each, by its image's bytes.
func _textures(from: Node) -> Dictionary:
	var seen := {}
	var texs := {}
	var stack: Array[Node] = [from]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is GeometryInstance3D or n is Light3D or n is Decal or n is WorldEnvironment or n is CanvasItem:
			_reach(n, seen, texs, 0)
	var total := 0.0
	var sized := []
	for t: Texture in texs:
		var bytes := float(texs[t])
		total += bytes
		sized.append([bytes, t.resource_path.get_file() if t.resource_path != "" else t.get_class()])
	sized.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var top := []
	for i in mini(8, sized.size()):
		top.append("%s %.0f MB" % [sized[i][1], sized[i][0] / 1048576.0])
	return {"n": texs.size(), "mb": total / 1048576.0, "top": top}


func _reach(o: Object, seen: Dictionary, texs: Dictionary, deep: int) -> void:
	if o == null or seen.has(o) or deep > 6:
		return
	seen[o] = true
	if o is Texture:
		texs[o] = _texture_bytes(o as Texture)
		return
	if o is Script or o is Shader:
		return
	for p: Dictionary in o.get_property_list():
		if int(p.type) != TYPE_OBJECT and int(p.type) != TYPE_ARRAY:
			continue
		if not (int(p.usage) & (PROPERTY_USAGE_STORAGE | PROPERTY_USAGE_EDITOR)):
			continue
		var v: Variant = o.get(p.name)
		if v is Resource:
			_reach(v, seen, texs, deep + 1)
		elif v is Array:
			for e: Variant in v:
				if e is Resource:
					_reach(e, seen, texs, deep + 1)


static func _texture_bytes(t: Texture) -> float:
	if t is Texture2D:
		var img := (t as Texture2D).get_image()
		if img != null:
			return float(img.get_data_size())
		return float((t as Texture2D).get_width() * (t as Texture2D).get_height()) * 4.0
	if t is TextureLayered:
		var tl := t as TextureLayered
		var sum := 0.0
		for i in tl.get_layers():
			var img := tl.get_layer_data(i)
			if img != null:
				sum += float(img.get_data_size())
		return sum
	return 0.0
