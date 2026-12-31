extends RefCounted
## tools/structure_core/capture.gd's work (#2321), loaded at run time (the structures need the autoloads).
## One spec building, built alone in the building lab with the valley's settle queue, seeded
## (World.deterministic), four times over: once to write it out, then once a scenario, so each starts
## from the building as built.
##
## What's written (the names and fields are the ones the core's importer and its comparison read:
## SaltCreekEngine simulation/src/western/import.rs, examples/western_scale.rs):
##   members.json, materials.json, graph.json, scene.json, loads.json   the building, intact
##   rays.json, shots.json, shots_after.json    six balls, 36 ticks apart, 246 ticks
##   anchors.json, start.txt, corner.json, launches.json   a corner's ground members released, 661 ticks
##   forced.json                                 the first board a ball met, broken outright, 121 ticks
##   wide_anchors.json, wide.json                the far corner's 60 ground members released, 661 ticks
##   hung.json                                   the one support of the most members broken, 241 ticks
## Ticks count from the scenario's first frame. A ball fired on tick t is met on tick t + 1 (the
## core's count). The corner is released after that frame's settle queue has run, so the queue takes
## it up on the next (the core's "one immediate round").

const Lab := preload("res://experiments/building_lab/lab.gd")
## The core's own ball (shots.rs: MASS, RADIUS, 260 m/s): No Justice's camp fires nearly this one.
const SPEED := 260.0
const MASS := 0.0146
const DIAMETER := 0.0114
const SHOT_GAP := 36
const SHOT_TICKS := 246
const CORNER_TICKS := 661
const ANCHORS := 25
const FORCED_TICKS := 121
const WIDE_ANCHORS := 60
const HUNG_TICKS := 241


## Runs what's handed to it after everything else in the tree this physics frame (the settle queue,
## the balls), before the physics step.
class Late:
	extends Node
	var todo: Array[Callable] = []

	func _init() -> void:
		process_physics_priority = 1000

	func _physics_process(_delta: float) -> void:
		var now := todo
		todo = []
		for c in now:
			c.call()


var _tree: SceneTree
var _spec := ""
var _dir := ""
var _lab: Node3D
var _b: Structure
var _late: Late
var _tick := 0
var _events: Array = []
var _launches: Array = []
var _seen_rubble := {}
var _scan_queued := false
var _hits: Array = []
var _balls := {}


func run(tree: SceneTree, spec: String, dir: String) -> bool:
	_tree = tree
	_spec = spec
	_dir = dir
	World.deterministic = true
	DirAccess.make_dir_recursive_absolute(dir)
	_late = Late.new()
	tree.root.add_child(_late)
	Events.member_broken.connect(_on_broken)
	Events.bullet_hit.connect(_on_hit)
	await _build()
	var graph := _write_building()
	var rays := _rays()
	await _free()
	await _build()
	var first := await _shots(rays)
	await _free()
	await _build()
	await _corner(graph, "corner", ANCHORS, false)
	await _free()
	await _build()
	await _corner(graph, "wide", WIDE_ANCHORS, true)
	await _free()
	await _build()
	var only := _only_support()
	if only != &"":
		await _forced(only, graph, "hung", HUNG_TICKS)
	await _free()
	if first != &"":
		await _build()
		await _forced(first, graph, "forced", FORCED_TICKS)
		await _free()
	Events.member_broken.disconnect(_on_broken)
	Events.bullet_hit.disconnect(_on_hit)
	_late.queue_free()
	print("structure_core: %s written to %s" % [spec, dir])
	return true


func _build() -> void:
	seed(7)
	Lab.spec_path = "res://config/buildings/%s.json" % _spec
	Lab.settles_with = &"queue"
	_lab = Lab.new()
	_tree.root.add_child(_lab)
	_tree.root.move_child(_late, -1)
	Lab.spec_path = ""
	Lab.settles_with = &"fire"
	for i in 10:
		await _tree.physics_frame
	_b = _lab.building
	# Its first analysis, whole, before anything's done to it (the valley warms each building's after the
	# load; the lab's queue begins a routine look a slice a frame, which a settle would find half done
	# and hand straight to the queue: no round on the frame of the break).
	var q := SettleQueue.find(_tree)
	for i in 900:
		if q == null or q.idle():
			break
		await _tree.physics_frame
	_b.warm_now()
	if _b.last_analysis == null or _b.last_analysis.left() > 0:
		var a := _b.start_analysis(true)
		a.advance(a.left())
	_tick = 0
	_events = []
	_launches = []
	_seen_rubble = {}
	_hits = []
	_balls = {}
	for rb in _b.rubble:
		_seen_rubble[rb] = true


func _free() -> void:
	var q := SettleQueue.find(_tree)
	for i in 600:
		if q == null or not q.check_running():
			break
		await _tree.physics_frame
	_b = null
	_lab.queue_free()
	_lab = null
	for i in 4:
		await _tree.physics_frame


static func _v(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


static func _pose(t: Transform3D) -> Dictionary:
	return {"basis": [_v(t.basis.x), _v(t.basis.y), _v(t.basis.z)], "p": _v(t.origin)}


func _save(name: String, data: Variant) -> void:
	var f := FileAccess.open(_dir.path_join(name), FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "", false, true))
	f.close()


static func _names(list: Array[StringName]) -> Array:
	var out := []
	for id in list:
		out.append(String(id))
	return out


# --- The building, intact ---------------------------------------------------------------------------

## members, materials, graph, scene, loads. Returns the graph's edges [[upper, lower], ...].
func _write_building() -> Array:
	var t := _b.tuning
	var a := _b.last_analysis
	var rows := []
	var rests := []
	var edges := []
	var touches := {}
	var holds := {}
	var loads := {}
	var woods := {}
	var kinds := {}
	for m in _b.get_members():
		m.realise()
		var id := String(m.member_id)
		var colliders := []
		for c in m.get_children():
			if c is CollisionShape3D:
				var cs := c as CollisionShape3D
				var row := {"shape": cs.shape.get_class() if cs.shape else "", "local": _pose(cs.transform), "disabled": cs.disabled}
				if cs.shape is BoxShape3D:
					row["size"] = _v((cs.shape as BoxShape3D).size)
				colliders.append(row)
		var points := []
		for ep in m.extra_points:
			points.append([ep.x, ep.y])
		var metas := []
		for k in m.get_meta_list():
			metas.append(String(k))
		rows.append({"id": id, "kind": String(m.kind), "wood": String(m.wood), "size": _v(m.size),
				"transform": _pose(m.transform), "axis_index": m.axis_index(), "grounded": m.grounded,
				"stack_key": m.stack_key, "self_weight_N": m.weight(t), "colliders": colliders,
				"section_left": m.section_left(t), "broken": m.broken, "holes": m.holes.size() if not m.holes.is_empty() else [],
				"extra_load_N": m.extra_load, "extra_points": points,
				# Past what the importer reads: what the core has no notion of.
				"masonry": m.is_masonry(), "upright": m.is_upright(), "metas": metas})
		woods[m.wood] = true
		kinds[String(m.kind)] = int(kinds.get(String(m.kind), 0)) + 1
		var on := m.rests_on()
		for k in on.size():
			var box := m.bearing_box(k)
			rests.append({"from": id, "to": String(on[k]), "index": k, "at": _v(m.bearing_point(k)),
					"box": [_v(box.position), _v(box.size)] if box.size.x >= 0.0 else null})
			edges.append([id, String(on[k])])
		touches[id] = _names(m.touches())
		holds[id] = _names(m.holds_up())
		loads[id] = {"load_N": a.load_of(m.member_id), "utilisation": a.utilisation_of(m.member_id),
				"mode": String(a.mode_of(m.member_id)), "critical_t": a.critical_t_of(m.member_id)}
	var wood_parameters := {}
	for w: StringName in woods:
		var p: Dictionary = {}
		if not MasonryMaterials.is_masonry(w) or w == MasonryMaterials.OLD_STONE:
			var tw := t.wood(w)
			for k in [&"stiffness", &"compression", &"bending", &"density"]:
				p[String(k)] = tw.get(k, 0.0)
		wood_parameters[String(w)] = p
	var bal: Ballistics = _lab.ballistics
	var resistance := {}
	for w: StringName in woods:
		resistance[String(w)] = bal.tuning.resistance_by_wood.get(w, bal.tuning.default_resistance)
	_save("members.json", rows)
	_save("materials.json", {"wood_parameters": wood_parameters, "free_buckling_factor": t.free_buckling_factor,
			"braced_buckling_factor": t.braced_buckling_factor, "joint_moment_Nm": t.joint_moment,
			"joint_uplift_N": t.joint_uplift, "hole_weakening": t.hole_weakening, "resistance_by_wood": resistance})
	_save("graph.json", {"rests_on": rests, "touches": touches, "holds_up": holds})
	_save("scene.json", {"origin": _pose(_b.global_transform), "tick_hz": Engine.physics_ticks_per_second,
			"spec": _spec, "structure_id": String(_b.structure_id), "build_seed": _b.build_seed,
			"godot": Engine.get_version_info().string, "members": rows.size(), "bearings": rests.size(), "kinds": kinds})
	_save("loads.json", {"members": loads, "ground_load_N": a.ground_load, "falling": _names(a.falling)})
	# Godot's own analysis from the top, best of three (ms, this machine): what the core's first solve stands beside.
	var best := INF
	for i in 3:
		var t0 := Time.get_ticks_usec()
		StructuralAnalysis.new(t).analyse(_b)
		best = minf(best, (Time.get_ticks_usec() - t0) / 1000.0)
	_save("godot_ms.json", {"analysis_from_the_top_ms": best})
	print("  %s: %d members, %d bearings, ground %.2f N" % [_spec, rows.size(), rests.size(), a.ground_load])
	return edges


# --- Six shots --------------------------------------------------------------------------------------

## Six rays in the building's own space, each from 4 m outside at a member of one kind (the middle
## one by id): a wall board, a stud, a post, a joist, a roof board from above, a pane of glass.
## [[origin, direction], ...]; a kind it hasn't is left out.
func _rays() -> Array:
	var box := AABB()
	var first := true
	var by_kind := {}
	for m in _b.get_members():
		box = m.structure_aabb() if first else box.merge(m.structure_aabb())
		first = false
		if not by_kind.has(m.kind):
			by_kind[m.kind] = []
		(by_kind[m.kind] as Array).append(m)
	var centre := box.get_center()
	var out := []
	var aims := []
	for kind: StringName in [&"board", &"stud", &"post", &"joist", &"roof_board", &"glass"]:
		var list: Array = by_kind.get(kind, [])
		if list.is_empty():
			continue
		list.sort_custom(func(x: StructureMember, y: StructureMember) -> bool: return String(x.member_id) < String(y.member_id))
		var m: StructureMember = list[list.size() / 2]
		var at := m.transform.origin
		var from: Vector3
		if kind == &"roof_board":
			from = at + Vector3(0.8, 3.0, 0.5)
		else:
			var away := Vector3(at.x - centre.x, 0.0, at.z - centre.z)
			away = away.normalized() if away.length() > 0.01 else Vector3.RIGHT
			from = at + away * 4.0 + Vector3(away.z, 0.0, -away.x) * 0.15 + Vector3(0.0, 0.1, 0.0)
		out.append([_v(from), _v((at - from).normalized())])
		aims.append({"kind": String(kind), "at": String(m.member_id)})
	_save("rays.json", out)
	_save("aims.json", aims)
	return out


func _on_hit(info: Dictionary) -> void:
	if _b == null or not _balls.has(info.get("ball", 0)):
		return
	var col: Object = info.collider
	var ours := col is StructureMember and (col as StructureMember).get_parent() == _b
	var row := {"command": _balls[info.ball], "tick_observed": _tick + 1, "ours": ours,
			"collider": col.get_class() if col else "", "member_id": String(info.member_id),
			"through": bool(info.penetrated), "before_J": float(info.energy_before), "after_J": float(info.energy_after),
			"ricochet": bool(info.get("ricochet", false))}
	if col is StructureMember:
		var m := col as StructureMember
		row["kind"] = String(m.kind)
		row["wood"] = String(m.wood)
		row["structure"] = String((m.get_parent() as Structure).structure_id) if m.get_parent() is Structure else ""
		var inv := m.global_transform.affine_inverse()
		var dir: Vector3 = info.direction
		row["entry_local"] = _v(inv * (info.position as Vector3))
		row["dir_local"] = _v(inv.basis * dir)
		row["holes"] = m.holes.size()
		if not m.holes.is_empty():
			var h: Dictionary = m.holes[m.holes.size() - 1]
			row["hole_local"] = {"entry": _v(h.entry), "exit": _v(h.exit) if h.get("exit") != null else null}
			row["hole_through"] = bool(h.get("through", false))
	_hits.append(row)


## The balls, one every SHOT_GAP ticks; what each met; then the loads from the top. Returns the first
## of the building's members a ball met (for the forced break).
func _shots(rays: Array) -> StringName:
	var bal: Ballistics = _lab.ballistics
	var at := _b.global_transform
	for t in SHOT_TICKS:
		await _tree.physics_frame
		_tick = t
		if t % SHOT_GAP == 0 and t / SHOT_GAP < rays.size():
			var r: Array = rays[t / SHOT_GAP]
			var o := at * Vector3(r[0][0], r[0][1], r[0][2])
			var dir := at.basis * Vector3(r[1][0], r[1][1], r[1][2])
			var ball := bal.fire(o, dir, SPEED, MASS, DIAMETER)
			_balls[ball.get_instance_id()] = t / SHOT_GAP
	await _tree.physics_frame
	var commands := []
	for i in rays.size():
		commands.append({"tick": i * SHOT_GAP, "hits": _hits.filter(func(h: Dictionary) -> bool: return h.command == i)})
	var broken := []
	for m in _b.get_members():
		if m.broken:
			broken.append(String(m.member_id))
	_save("shots.json", {"tick_hz": 60, "commands": commands, "broken_ids": broken, "events": _events,
			"ball": {"speed": SPEED, "mass": MASS, "diameter": DIAMETER}})
	# The loads again, from the top, with the holes in: what a hole does to the member it's in.
	var q := SettleQueue.find(_tree)
	for i in 600:
		if q == null or q.idle():
			break
		await _tree.physics_frame
	var a := _b.start_analysis(true)
	a.advance(a.left())
	var after := {}
	var hit := {}
	var first := &""
	for h: Dictionary in _hits:
		if h.ours:
			hit[StringName(h.member_id)] = true
			if first == &"" and h.get("kind", "") != "glass":
				first = StringName(h.member_id)
	for id: StringName in hit:
		var m := _b.get_member(id)
		if m == null:
			continue
		after[String(id)] = {"load_N": a.load_of(id), "utilisation": a.utilisation_of(id), "section_left": m.section_left(_b.tuning),
				"weight_N": m.weight(_b.tuning), "solid_share": m.solid_share, "voxels": m.voxels != null,
				"weakest_t": m.weakest_t(), "broken": m.broken, "holes": m.holes.size()}
	_save("shots_after.json", {"members": after, "ground_load_N": a.ground_load, "over": _names(a.overloaded()),
			"falling": _names(a.falling)})
	print("  shots: %d hits (%d on the building), %d broken" % [_hits.size(), _hits.filter(func(h: Dictionary) -> bool: return h.ours).size(), broken.size()])
	return first


# --- Breaks ------------------------------------------------------------------------------------------

func _on_broken(id: StringName) -> void:
	if _b == null:
		return
	var m: StructureMember = _b.members.get(id)
	if m == null:
		return
	_events.append({"tick": _tick, "id": String(id), "kind": String(m.kind)})
	if not _scan_queued:
		_scan_queued = true
		_scan.call_deferred()


## The bodies made since the last look, as they're launched (before the physics step moves them).
func _scan() -> void:
	_scan_queued = false
	if _b == null:
		return
	for rb in _b.rubble:
		if _seen_rubble.has(rb) or not is_instance_valid(rb):
			continue
		_seen_rubble[rb] = true
		var ids: Array[StringName] = []
		ids.assign(rb.get_meta(&"members", []))
		var shapes := []
		for c in rb.get_children():
			if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
				shapes.append({"size": _v(((c as CollisionShape3D).shape as BoxShape3D).size), "local": _pose((c as CollisionShape3D).transform)})
		_launches.append({"id": String(ids[0]) if not ids.is_empty() else "", "members": _names(ids), "first": _tick,
				"mass": rb.mass, "pose": _pose(rb.global_transform), "linear": _v(rb.linear_velocity),
				"angular": _v(rb.angular_velocity), "shapes": shapes})


## What's left when a breaking scenario's ticks are run: the failures by tick, what's broken, the
## bearings lost (a bearing either end of which is broken), the bodies, and what the settle left undone.
func _end_state(graph: Array, ticks: int) -> Dictionary:
	var broken := {}
	for m in _b.get_members():
		if m.broken:
			broken[String(m.member_id)] = true
	var by_tick := {}
	var order := []
	for e: Dictionary in _events:
		if not by_tick.has(e.tick):
			by_tick[e.tick] = []
			order.append(e.tick)
		(by_tick[e.tick] as Array).append(e.id)
	var events := []
	for t: int in order:
		events.append({"tick": t, "failed": by_tick[t]})
	var losses := []
	for e: Array in graph:
		if broken.has(e[0]) or broken.has(e[1]):
			losses.append(e)
	var q := SettleQueue.find(_tree)
	var idle := q == null or q.idle()
	_b.wait_analysis()
	var a := _b.last_analysis
	var over: Array[StringName] = []
	var falling: Array[StringName] = []
	if a != null and idle:
		a.wait()
		over = a.overloaded()
		falling = a.falling
	var debris := []
	for l: Dictionary in _launches:
		debris.append({"members": l.members, "shapes": l.shapes, "first": l.first})
	return {"tick_hz": 60, "last_tick": ticks - 1, "events": events, "sequence": _events, "support_losses": losses,
			"debris": debris, "broken_ids": broken.keys(), "queue_idle": idle,
			"left_overloaded": _names(over), "left_falling": _names(falling)}


## A corner's `n` ground members (the nearest to the building's least x and z; `far`: its greatest)
## released at once. "corner" writes the files the core's own comparison reads; any other name one file.
func _corner(graph: Array, name: String, n: int, far: bool) -> void:
	var grounded: Array[StructureMember] = []
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for m in _b.get_members():
		var box := m.structure_aabb()
		lo = Vector2(minf(lo.x, box.position.x), minf(lo.y, box.position.z))
		hi = Vector2(maxf(hi.x, box.end.x), maxf(hi.y, box.end.z))
		if m.grounded and m.kind != &"glass":
			grounded.append(m)
	var corner := hi if far else lo
	grounded.sort_custom(func(x: StructureMember, y: StructureMember) -> bool:
		var dx := Vector2(x.transform.origin.x, x.transform.origin.z).distance_squared_to(corner)
		var dy := Vector2(y.transform.origin.x, y.transform.origin.z).distance_squared_to(corner)
		return dx < dy if dx != dy else String(x.member_id) < String(y.member_id))
	var list: Array[StructureMember] = []
	list.assign(grounded.slice(0, mini(n, grounded.size() * 3 / 4)))  # (never all of a small building's footing)
	var ids := list.map(func(m: StructureMember) -> String: return String(m.member_id))
	await _breaking(list, CORNER_TICKS, name == "corner")
	var end := _end_state(graph, CORNER_TICKS)
	if name == "corner":
		_save("anchors.json", ids)
		_save("corner.json", end)
		_save("launches.json", _launches)
	else:
		end["anchors"] = ids
		end["launches"] = _launches
		_save(name + ".json", end)
	print("  %s: %d released, %d failures in all, %d bodies, %d bearings lost; left: %d over, %d hanging, queue idle %s" % [
			name, list.size(), _events.size(), _launches.size(), (end.support_losses as Array).size(),
			(end.left_overloaded as Array).size(), (end.left_falling as Array).size(), end.queue_idle])


## The member that is the one support of the most others (none on the ground, no glass): broken, what
## it alone held has no way down. "" if the building has none.
func _only_support() -> StringName:
	var holds := {}
	for m in _b.get_members():
		var on := m.rests_on()
		if m.grounded or m.kind == &"glass" or on.size() != 1:
			continue
		var s := _b.get_member(on[0])
		if s != null and s.kind != &"glass":
			holds[on[0]] = int(holds.get(on[0], 0)) + 1
	var best := &""
	for id: StringName in holds:
		if best == &"" or holds[id] > holds[best] or (holds[id] == holds[best] and String(id) < String(best)):
			best = id
	return best


## One member broken outright (Structure.break_member: an axe, the debug key).
func _forced(id: StringName, graph: Array, name: String, ticks: int) -> void:
	var m := _b.get_member(id)
	var list: Array[StructureMember] = [m]
	await _breaking(list, ticks, false)
	var end := _end_state(graph, ticks)
	end["id"] = String(id)
	end["kind"] = String(m.kind)
	end["launches"] = _launches
	_save(name + ".json", end)
	print("  %s: %s, %d failures, %d bodies (%d of several members); left: %d hanging" % [name, id, _events.size(), _launches.size(),
			_launches.filter(func(l: Dictionary) -> bool: return (l.members as Array).size() > 1).size(), (end.left_falling as Array).size()])


func _breaking(list: Array[StructureMember], ticks: int, write_start: bool) -> void:
	await _tree.physics_frame
	_tick = 0
	var b := _b
	var dir := _dir
	_late.todo.append(func() -> void:
		if write_start:
			var f := FileAccess.open(dir.path_join("start.txt"), FileAccess.WRITE)
			f.store_string(str(b._rng.state) + "\n")
			f.close()
		if list.size() == 1:
			b.break_member(list[0])
		else:
			var pushes: Array[Vector3] = []
			b.break_members(list, pushes))
	for t in range(1, ticks):
		await _tree.physics_frame
		_tick = t
	await _tree.physics_frame
