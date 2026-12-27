extends RefCounted
## The floor of a far building (#2209, Sean): what a resting building costs today against what it
## needs to be drawn and solid. `tools/town_memory_run.gd -- --stand-ins --no-run --floor` loads the
## planned town, then this takes every far, resting building (past TownMemory's `release_m` of where
## you stand) down in two goes, each drop in Godot's static memory the cost of what went:
##
##   1. stripped to the floor: the batches' kept arrays and the boards' shadow boxes let go; its
##      furniture (kit props, structures of their own) rested as rows and cells the way the building
##      is, their own batch meshes let go where PropBatch draws them; the boards the furniture's
##      feet pinned rested too; every resting member's own mesh let go; then the mesh caches.
##      What's left is what draws it (its batches' meshes, its shadows, the furniture's joined mesh),
##      what makes it solid (its cells), its packed rows, what its analysis found, the members that
##      stay nodes by part 1's rules (panes, doors, what a lamp or bottle stands on), its lamps and
##      dressing, and the structure's own lists.
##   2. the floor itself taken apart, a part at a time, till the building is gone.
##
## Nothing is ticked between: it ends by quitting with the far town freed. A measure, not a way to
## rest a building: the furniture's feet and PropBatch's parts are simply dropped.


static func kb() -> float:
	return OS.get_static_memory_usage() / 1024.0


class Meter:
	var at := 0.0
	var parts := {}

	func _init() -> void:
		at = OS.get_static_memory_usage() / 1024.0

	func step(part: String) -> float:
		var now := OS.get_static_memory_usage() / 1024.0
		var d := at - now
		parts[part] = float(parts.get(part, 0.0)) + d
		at = now
		return d


static func _wait(st: Structure) -> void:
	st.wait_analysis()
	if st._shadow_task >= 0:
		WorkerThreadPool.wait_for_task_completion(st._shadow_task)
		st._shadow_task = -1
	if st._batch_task >= 0:
		WorkerThreadPool.wait_for_task_completion(st._batch_task)
		st._batch_task = -1


## The members other things hold by the node once the furniture rests: stairs' stringers, what a lamp
## or a bottle stands on or hangs from, a door's boards, a stick of dynamite's board (StructureSleep's
## pins without the kit props' feet).
static func _pins(tree: SceneTree, of: Structure) -> Dictionary:
	var out := {}
	for s: Node in tree.get_nodes_in_group(&"structures"):
		var ramps: Variant = s.get(&"ramps")
		if ramps is Array:
			for r: Variant in ramps:
				if r is Array and (r as Array).size() > 1 and r[1] is Array:
					for m: Variant in r[1]:
						out[m] = true
	StructureSleep.pins_last(of, out)
	return out


static func _rows_meshes_go(st: Structure) -> void:
	if st.sleep == null or st.sleep.rows == null:
		return
	var rows := st.sleep.rows
	for i in rows._objs.size():
		if rows._objs[i] is Mesh:
			rows._objs[i] = null
	rows._obj_i.clear()


## Every far building (and its furniture) stripped to the floor, then taken apart. Returns the table.
static func run(tree: SceneTree, tm: Node) -> Dictionary:
	var at: Vector3 = tm.focus()
	var far: Array[Structure] = []
	var near_n := 0
	for st: Structure in tm._all:
		if is_instance_valid(st) and st.sleep != null and st.sleep.asleep_n() > 0 and st.bounds_distance(at) > tm.release_m:
			far.append(st)
		else:
			near_n += 1
	# Each far building's nested structures (its furniture), the deepest first.
	var kits := {}
	for st in far:
		kits[st] = []
	for s: Node in tree.get_nodes_in_group(&"structures"):
		var top: Node = null
		var p := s.get_parent()
		while p != null:
			if p.is_in_group(&"structures"):
				top = p
			p = p.get_parent()
		if top != null and kits.has(top):
			(kits[top] as Array).append(s)
	var rows_out: Array = []
	var start := kb()
	var of := {}
	for st in far:
		_wait(st)
		for k: Structure in kits[st]:
			_wait(k)
	var census := _census(far)
	var all_kits: Array = []
	for st in far:
		all_kits.append_array(kits[st])
	census.merge(_kit_census(all_kits))
	var cache_first := Meter.new()
	MemberMesh.forget()
	PropKit._made.clear()
	cache_first.step("x")
	census["(the mesh caches' own: meshes nothing else held, MB)"] = {"meshes": 0, "rows": 0, "verts": 0, "bytes": int(float(cache_first.parts.x) * 1024.0)}
	# --- 1. stripped to the floor ---
	for st in far:
		var r := {"name": String(st.name).trim_prefix("Building_"), "members": st.member_count(), "kits": (kits[st] as Array).size(),
				"kit_members": 0, "rows_before": st.sleep.asleep_n(), "kit_rows": 0, "kit_nodes_why": {}, "strip": {}, "left": {}}
		var m := Meter.new()
		st._batch_arrays.clear()
		m.step("the batches' kept arrays")
		st._inst_shadow.clear()
		m.step("the boards' shadow boxes (kept floats)")
		for k: Structure in kits[st]:
			r.kit_members += k.member_count()
			k._batch_arrays.clear()
			m.step("the batches' kept arrays")
			k._inst_shadow.clear()
			m.step("the boards' shadow boxes (kept floats)")
			# Its own batch meshes, where PropBatch draws it with its neighbours.
			var pb: Variant = k.get(&"_prop_batch")
			if pb != null and is_instance_valid(pb) and pb.has(k):
				for part: Array in pb._props[k].parts:
					part[1] = null
				for mi: MeshInstance3D in k.batch_nodes():
					mi.mesh = null
				m.step("furniture: its own batch meshes while PropBatch draws it")
			# Its members to rows and cells, as the building's are.
			if k.sleep == null:
				k.sleep = StructureSleep.new(k)
			# (A kit prop hears each member's `damaged` by the node, so none of them can be a row today:
			# let go here, as resting furniture would have to hear it another way.)
			for km: StructureMember in k.members.values():
				for c: Dictionary in km.damaged.get_connections():
					km.damaged.disconnect(c.callable)
				km.remove_meta(&"kit")  # (its spec, a Dictionary: found again by its id in the kit's definition)
			k.sleep.sleep_now(_pins(tree, k))
			var feet: Variant = k.get(&"_feet")
			if feet is Dictionary:
				(feet as Dictionary).clear()
			m.step("furniture: its members to rows and cells")
			r.kit_rows += k.sleep.asleep_n()
			var why := k.sleep.why_awake()
			for w: String in why:
				r.kit_nodes_why[w] = int(r.kit_nodes_why.get(w, 0)) + int(why[w])
			_rows_meshes_go(k)
			m.step("furniture: resting members' own meshes")
		# The boards its furniture's feet held, now nobody's.
		st.sleep.sleep_now(_pins(tree, st))
		m.step("the boards under the furniture to rows")
		r.rows_unpinned = st.sleep.asleep_n()
		# And the boards touched in the last day: nearly all what its furniture stands on (woken as it found its
		# feet), a few a window's ray went on past (#2283).
		st.sleep.touched_hold_s = 0.0
		st.sleep.sleep_now(_pins(tree, st))
		m.step("the boards touched in the last day (the furniture's floor) to rows")
		_rows_meshes_go(st)
		m.step("resting members' own meshes")
		r.rows_after = st.sleep.asleep_n()
		r.nodes_why = st.sleep.why_awake()
		r.strip = m.parts
		of[st] = r
		rows_out.append(r)
	var caches := Meter.new()
	MemberMesh.forget()
	PropKit._made.clear()
	caches.step("meshes only the caches held (MemberMesh, PropKit)")
	var stripped := kb()
	# --- 2. the floor taken apart ---
	for st in far:
		var r: Dictionary = of[st]
		var m := Meter.new()
		var all: Array = (kits[st] as Array).duplicate()
		all.append(st)
		for s: Structure in all:
			var furn := "furniture: " if s != st else ""
			for n: Variant in s._batches.values():
				if is_instance_valid(n):
					(n as Node).free()
			s._batches.clear()
			var dress: Variant = s.get(&"_dress")
			if dress is Dictionary:
				for n: Variant in (dress as Dictionary).values():
					if is_instance_valid(n):
						(n as Node).free()
				(dress as Dictionary).clear()
			if s._shadow and is_instance_valid(s._shadow):
				s._shadow.free()
			if s._inst_shadow_node and is_instance_valid(s._inst_shadow_node):
				s._inst_shadow_node.free()
			for g: String in s._wood_shadows:
				if is_instance_valid(s._wood_shadows[g].node):
					(s._wood_shadows[g].node as Node).free()
			s._wood_shadows.clear()
			s._wood_rows.clear()
			s._batch_inst.clear()
			s._inst_box.clear()
			m.step(furn + "drawn: its batches' meshes and shadows")
			for c: Variant in s.sleep.cells.values():
				if is_instance_valid(c):
					(c as Node).free()
			s.sleep.cells.clear()
			m.step(furn + "solid: its cells")
			s._batch_members.clear()
			s._batched.clear()
			m.step(furn + "rows: the batches' lists of them")
			if s.sleep.rows != null:
				s.sleep.rows._rare.clear()
				m.step(furn + "rows: what few have (metas, names, links of their own)")
				s.sleep.rows._objs.clear()
				s.sleep.rows._obj_i.clear()
				m.step(furn + "rows: the shapes and materials only they held")
			s.sleep.drop()
			m.step(furn + "rows: the packed columns and ids")
			s.last_analysis = null
			m.step(furn + "what its analysis found")
			s.support_graph = null
			m.step(furn + "the support graph")
			s._records.clear()
			s._record_stale.clear()
			s._by_stack.clear()
			m.step(furn + "load records and the stack's order")
			var nodes: Array = s.members.values()
			r["nodes_left"] = int(r.get("nodes_left", 0)) + nodes.size()
			for mm: StructureMember in nodes:
				s.remove_child(mm)
			s.members.clear()
			s._order.clear()
			for mm: StructureMember in nodes:
				mm.free()
			nodes.clear()
			m.step(furn + "members that stay nodes (panes, doors, what a lamp stands on, the touched)")
			if s != st:
				s.free()
				m.step("furniture: the props themselves (their lists, contents, fittings)")
		for c in st.get_children(true):
			c.free()
		m.step("its other children (lamps, dressing, glass and loose props)")
		var lib_mats: Variant = st.get("_lib_mats")
		if lib_mats is Dictionary:
			(lib_mats as Dictionary).clear()
		m.step("finish textures only it used")
		st.free()
		m.step("the structure itself (its lists and spec)")
		r.left = m.parts
	# The furniture's joined meshes: PropBatch's cells no prop is left in.
	var pbm := Meter.new()
	for pb: Node in tree.root.find_children("*", "PropBatch", true, false):
		var live := {}
		for p: Variant in pb._props:
			if is_instance_valid(p):
				live[pb._props[p].cell] = true
		for cell: Vector3i in pb._cells.keys():
			if not live.has(cell):
				for n: Variant in (pb._cells[cell] as Dictionary).values():
					if is_instance_valid(n):
						(n as Node).free()
				pb._cells.erase(cell)
				pb._ranges.erase(cell)
		for p: Variant in pb._props.keys():
			if not is_instance_valid(p):
				pb._props.erase(p)
	pbm.step("furniture drawn together: PropBatch's cells of the far buildings alone")
	var gone := kb()
	var members := 0
	for r: Dictionary in rows_out:
		members += int(r.members) + int(r.kit_members)
	return {"census": census, "far": far.size(), "near": near_n, "members": members, "start_kb": start, "stripped_kb": stripped, "gone_kb": gone,
			"caches_kb": caches.parts, "prop_batch_kb": pbm.parts, "buildings": rows_out}


## The far buildings' resting members' own meshes, by what they carry (their metas: who made them):
## how many meshes, how many rows draw with them, and their arrays' bytes.
## A mesh's arrays in bytes (every surface; the rendering server holds as much again headless, and a
## mesh with meta `arrays` a third time).
static func _mesh_bytes(mesh: Mesh) -> int:
	var n := 0
	for s in mesh.get_surface_count():
		for a: Variant in mesh.surface_get_arrays(s):
			if a != null:
				n += var_to_bytes(a).size()
	return n


static func _mesh_kind(mesh: Variant) -> String:
	if mesh is MeshRecipe:
		return "a recipe"
	if mesh == null:
		return "no mesh"
	var m := mesh as Mesh
	if m.has_meta(&"board_shared"):
		return "a shared board"
	if m.has_meta(&"strips_shared"):
		return "shared strips"
	var metas := m.get_meta_list()
	metas.sort()
	if metas == [&"arrays"] and m.get_surface_count() == 1 and m.surface_get_array_len(0) == 24:
		return "a box"
	return "its own (%s)" % ",".join(metas)


## The furniture's members (kit props in the far buildings), by how each is held: at rest as data in
## its prop's batch (by its mesh's kind: unique meshes, members, the meshes' bytes), or a node (by why
## it can't rest: its mesh and its dress layers' bytes).
static func _kit_census(kits: Array) -> Dictionary:
	var out := {}
	var seen := {}
	for k: Structure in kits:
		for m: StructureMember in k.awake_members():
			var key := ""
			var meshes: Array = []
			if m._rest_data != null:
				var kept: Variant = m._rest_data[StructureMember._R_MESH]
				key = "furniture at rest in its batch: %s" % _mesh_kind(kept)
				if kept is Mesh:
					meshes.append(kept)
			else:
				var why := "its nodes kept aside" if m._rest_nodes != null else "drawn on its own"
				var mi: MeshInstance3D = m._rest_nodes[0] if m._rest_nodes != null else (m.get_child(0) as MeshInstance3D if m.get_child_count() > 0 else null)
				var layers := 0
				if mi != null:
					if mi.mesh != null:
						meshes.append(mi.mesh)
					for c in mi.get_children():
						if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
							meshes.append((c as MeshInstance3D).mesh)
							layers += 1
				key = "furniture a node (%s, %s): %s" % [why, "dressed" if layers > 0 else "plain", _mesh_kind(mi.mesh if mi else null)]
			var e: Dictionary = out.get_or_add(key, {"meshes": 0, "rows": 0, "bytes": 0, "verts": 0})
			e.rows += 1
			for mesh: Mesh in meshes:
				if seen.has(mesh):
					continue
				seen[mesh] = true
				e.meshes += 1
				e.bytes += _mesh_bytes(mesh)
				for sf in mesh.get_surface_count():
					e.verts += mesh.surface_get_array_len(sf)
	# Why a member at rest in its batch couldn't be a row, the listening and the spec aside.
	for k: Structure in kits:
		for m: StructureMember in k.awake_members():
			if m._rest_data == null:
				continue
			var why := ""
			if m.get_child_count(true) > 0:
				why = "has a child"
			elif not m.get_groups().is_empty():
				why = "in a group"
			elif m.kind == &"glass":
				why = "glass"
			else:
				for mk: StringName in m.get_meta_list():
					if mk == &"kit":
						continue
					if mk in MemberRows.MARKS:
						why = "marked %s" % mk
						break
					if not typeof(m.get_meta(mk)) in MemberRows.PLAIN_TYPES:
						why = "meta %s" % mk
						break
			if why == "":
				var others := []
				for mk: StringName in m.get_meta_list():
					if mk != &"kit":
						others.append(String(mk))
				others.sort()
				why = "could rest (its metas: %s)" % ",".join(others)
			var e: Dictionary = out.get_or_add("furniture at rest in its batch, as a row: %s" % why, {"meshes": 0, "rows": 0, "bytes": 0, "verts": 0})
			e.rows += 1
	return out


static func _census(far: Array[Structure]) -> Dictionary:
	var seen := {}
	var out := {}
	for st in far:
		var rows := st.sleep.rows
		if rows == null:
			continue
		var uses := {}
		for row in rows.size():
			if rows.asleep[row] == 1 and rows._mesh[row] >= 0:
				uses[rows._mesh[row]] = int(uses.get(rows._mesh[row], 0)) + 1
		for i: int in uses:
			if rows._objs[i] is MeshRecipe:
				var re: Dictionary = out.get_or_add("(a recipe: the shared mesh not held)", {"meshes": 0, "rows": 0, "bytes": 0, "verts": 0})
				re.rows += int(uses[i])
				if not seen.has(rows._objs[i]):
					seen[rows._objs[i]] = true
					re.meshes += 1
				continue
			var mesh := rows._objs[i] as Mesh
			if mesh == null:
				continue
			if mesh.get_meta_list().is_empty():
				# (unshared, never merged from arrays: by its member's kind, with the bytes of its surface)
				for row in rows.size():
					if rows.asleep[row] == 1 and rows._mesh[row] == i:
						var pk := "  plain mesh of a %s" % rows.kind_of(row)
						var pe: Dictionary = out.get_or_add(pk, {"meshes": 0, "rows": 0, "bytes": 0, "verts": 0})
						pe.meshes += 1
						pe.rows += 1
						pe.verts += mesh.surface_get_array_len(0) if mesh.get_surface_count() > 0 else 0
						for a: Variant in (mesh.surface_get_arrays(0) if mesh.get_surface_count() > 0 else []):
							if a != null:
								pe.bytes += var_to_bytes(a).size()
						break
			var metas := mesh.get_meta_list()
			metas.sort()
			var kind := "%s %s" % [mesh.get_class(), ",".join(metas)]
			var e: Dictionary = out.get_or_add(kind, {"meshes": 0, "rows": 0, "bytes": 0, "verts": 0})
			e.rows += int(uses[i])
			if seen.has(mesh):
				continue
			seen[mesh] = true
			e.meshes += 1
			var arrays: Variant = mesh.get_meta(&"arrays") if mesh.has_meta(&"arrays") else null
			if arrays is Array:
				for a: Variant in arrays:
					if a != null:
						e.bytes += var_to_bytes(a).size()
				e.verts += (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	# What the rows keep a dictionary a row for (MemberRows._rare), by key.
	for st in far:
		var rows := st.sleep.rows
		if rows == null:
			continue
		for row: int in rows._rare:
			var rare: Dictionary = rows._rare[row]
			var any: Dictionary = out.get_or_add("  rows with a dictionary of their own", {"meshes": 0, "rows": 0, "bytes": 0, "verts": 0})
			any.rows += 1
			for k: StringName in rare:
				var names := String(k)
				if rare[k] is Dictionary:
					var ks: Array = (rare[k] as Dictionary).keys()
					ks.sort()
					names += " {%s}" % ",".join(ks)
				elif k == &"rest_metas":
					var ns := []
					for j in range(0, (rare[k] as Array).size(), 2):
						ns.append(String(rare[k][j]))
					names += " [%s]" % ",".join(ns)
				var e: Dictionary = out.get_or_add("  rare: " + names, {"meshes": 0, "rows": 0, "bytes": 0, "verts": 0})
				e.rows += 1
				e.bytes += var_to_bytes(rare[k]).size()
	return out


static func report(t: Dictionary, over_mb: float) -> void:
	print("\nresting members' own meshes, by their metas: meshes, rows that draw with them, vertices, their kept arrays' MB")
	for k: String in t.census:
		var e: Dictionary = t.census[k]
		print("    %-60s %6d meshes %6d rows %8d verts %7.1f MB" % [k, e.meshes, e.rows, e.verts, float(e.bytes) / 1048576.0])
	var n := float(maxi(int(t.members), 1))
	var now_kb: float = float(t.start_kb) - float(t.gone_kb)
	var floor_kb: float = float(t.stripped_kb) - float(t.gone_kb)
	print("\nTHE FLOOR (#2209): %d far resting buildings, %d members with their furniture (%d buildings near, left alone)" % [t.far, t.members, t.near])
	print("  they hold now:      %7.1f MB  %5.2f KB a member" % [now_kb / 1024.0, now_kb / n])
	print("  stripped, they hold %7.1f MB  %5.2f KB a member  (what draws them, their cells, rows, analyses, the nodes that stay)" % [floor_kb / 1024.0, floor_kb / n])
	print("  given back:         %7.1f MB  against %.0f MB the town is over" % [(now_kb - floor_kb) / 1024.0, over_mb])
	var strip := {}
	var left := {}
	for r: Dictionary in t.buildings:
		for k: String in r.strip:
			strip[k] = float(strip.get(k, 0.0)) + float(r.strip[k])
		for k: String in r.left:
			left[k] = float(left.get(k, 0.0)) + float(r.left[k])
	for k: String in t.caches_kb:
		strip[k] = float(t.caches_kb[k])
	for k: String in t.prop_batch_kb:
		left[k] = float(t.prop_batch_kb[k])
	for pair: Array in [["what goes (MB, KB a member):", strip], ["what's left, the floor (MB, KB a member):", left]]:
		print("  %s" % pair[0])
		var d: Dictionary = pair[1]
		var keys := d.keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return d[a] > d[b])
		for k: String in keys:
			print("    %-78s %8.1f  %6.2f" % [k, float(d[k]) / 1024.0, float(d[k]) / n])
	print("  by building: members (+ furniture's, in how many props), now and floor in KB a member, MB given back; rows of its own before > with the furniture's feet off > with what was touched in the last day let go, furniture's rows")
	for r: Dictionary in t.buildings:
		var bn := float(maxi(int(r.members) + int(r.kit_members), 1))
		var s := 0.0
		for k: String in r.strip:
			s += float(r.strip[k])
		var l := 0.0
		for k: String in r.left:
			l += float(r.left[k])
		print("    %-26s %6d (+%5d in %3d)  now %6.2f  floor %6.2f  back %6.1f MB   rows %d > %d > %d of %d; furniture %d of %d; %d nodes stay" % [
				r.name, r.members, r.kit_members, r.kits, (s + l) / bn, l / bn, s / 1024.0, r.rows_before, r.rows_unpinned, r.rows_after, r.members,
				r.kit_rows, r.kit_members, r.get("nodes_left", 0)])
	var why := {}
	var kwhy := {}
	for r: Dictionary in t.buildings:
		for w: String in r.nodes_why:
			why[w] = int(why.get(w, 0)) + int(r.nodes_why[w])
		for w: String in r.kit_nodes_why:
			kwhy[w] = int(kwhy.get(w, 0)) + int(r.kit_nodes_why[w])
	print("  why the buildings' own nodes stay: %s" % [why])
	print("  why the furniture's nodes stay:    %s" % [kwhy])
