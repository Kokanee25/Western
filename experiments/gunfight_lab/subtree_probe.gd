class_name SubtreeProbe
extends Node
## A frame profile by subtree, for the lab only (C2, #1374): marker nodes slipped into the tree before
## each child of the busy branches (and one a priority for nodes processed out of tree order), so the
## wall time between one marker's tick and the next is what the nodes between them cost, timer or not.
## Physics ticks are keyed "p:<path>", the idle process "i:<path>"; "p:END" is from the last physics
## node to the idle process (the engine's step, deferred calls), "i:END" the rest of the frame.
## Nothing it does changes a tick: it only reads the clock. Turned on by GF_PROBE=1 in fight.gd.

const START := -2000000
const END := 2000000

static var _last_us := 0
static var _last_key := ""
static var _frame := {}
## The frame before's costs, key -> microseconds (read by the lab each tick).
static var last_frame := {}
## The whole fight's, key -> microseconds.
static var total := {}

var key := ""
var physics := true


static func install(root: Node, max_depth := 5) -> int:
	var n := 0
	var prios := {}
	_walk_prios(root, prios)
	for phys in [true, false]:
		var s := SubtreeProbe.new()
		s.key = "START"
		s.physics = phys
		s.name = "ProbeStart%s" % ("P" if phys else "I")
		_set_prio(s, START)
		root.add_child.call_deferred(s)
		var e := SubtreeProbe.new()
		e.key = "END"
		e.physics = phys
		e.name = "ProbeEnd%s" % ("P" if phys else "I")
		_set_prio(e, END)
		root.add_child.call_deferred(e)
		for pr: int in prios.get(phys, {}):
			var q := SubtreeProbe.new()
			q.key = "prio%d" % pr
			q.physics = phys
			q.name = "ProbePrio%s%d" % ["P" if phys else "I", absi(pr)]
			_set_prio(q, pr)
			root.add_child.call_deferred(q)
			n += 1
	n += _insert(root, "", 0, max_depth)
	return n


static func _set_prio(s: SubtreeProbe, p: int) -> void:
	if s.physics:
		s.process_physics_priority = p
	else:
		s.process_priority = p


static func _walk_prios(node: Node, out: Dictionary) -> void:
	for c in node.get_children():
		if c is SubtreeProbe:
			continue
		if c.is_physics_processing() and c.process_physics_priority != 0:
			if not out.has(true):
				out[true] = {}
			out[true][c.process_physics_priority] = true
		if c.is_processing() and c.process_priority != 0:
			if not out.has(false):
				out[false] = {}
			out[false][c.process_priority] = true
		_walk_prios(c, out)


## How many nodes under `node` (itself too) are processing either way.
static func _busy(node: Node) -> int:
	var n := 1 if (node.is_physics_processing() or node.is_processing() or node.is_physics_processing_internal() or node.is_processing_internal()) else 0
	for c in node.get_children():
		n += _busy(c)
	return n


static func _insert(parent: Node, path: String, depth: int, max_depth: int) -> int:
	if depth >= max_depth:
		return 0
	var kids := parent.get_children().filter(func(c: Node) -> bool: return not (c is SubtreeProbe))
	var busy := []
	for c: Node in kids:
		var b := _busy(c)
		if b > 0:
			busy.append([c, b])
	if busy.size() > 300:
		return 0
	var n := 0
	for pair in busy:
		var c: Node = pair[0]
		var cp := path + "/" + String(c.name)
		for phys in [true, false]:
			var s := SubtreeProbe.new()
			s.key = cp
			s.physics = phys
			s.name = "Probe%s_%s" % ["P" if phys else "I", c.name]
			parent.add_child(s)
			parent.move_child(s, c.get_index())
			n += 1
		if int(pair[1]) > 1:
			n += _insert(c, cp, depth + 1, max_depth)
	return n


func _ready() -> void:
	set_physics_process(physics)
	set_process(not physics)


func _physics_process(_d: float) -> void:
	_tick("p:")


func _process(_d: float) -> void:
	_tick("i:")


func _tick(kind: String) -> void:
	var now := Time.get_ticks_usec()
	if key == "START" and physics:
		# A new frame: the one before closes (its idle part's END runs up to here).
		if _last_key != "":
			_frame[_last_key] = int(_frame.get(_last_key, 0)) + now - _last_us
		last_frame = _frame
		for k: String in _frame:
			total[k] = int(total.get(k, 0)) + int(_frame[k])
		_frame = {}
	elif _last_key != "":
		_frame[_last_key] = int(_frame.get(_last_key, 0)) + now - _last_us
	_last_us = now
	_last_key = kind + key
