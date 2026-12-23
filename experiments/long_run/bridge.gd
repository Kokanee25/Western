extends BridgeLab
## The long run's bridge commands (#2206): an evening of free roam played through the dev bridge.
## `lr_eval` reads the running game (debug builds only, as the whole bridge is); `lr_evening` is the
## evening at a glance for the play log (docs/playtests/long-run/).

const HELP := {
	"lr_eval": "lr_eval EXPR -> a GDScript expression's value against the running game (names: player, folk, main, tree, story, bridge); for finding out why, never for play",
	"lr_badge": "lr_badge [off] -> the deputy's badge on you (the story's fact `nolaw.deputy`, as free roam has it after the sheriff's death; the bridge runs with the missions off, so it's never given)",
	"lr_evening": "lr_evening -> the evening at a glance: day, weekday, hour, who's in the saloon and on the street, what's running, what's planned, the lines said since the last call",
}

var _heard_from := 0


func _folk() -> ValleyFolk:
	return get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk


func _cmd_lr_eval(a: Array) -> Dictionary:
	var src := " ".join(a)
	var e := Expression.new()
	var names := PackedStringArray(["player", "folk", "main", "tree", "story", "bridge"])
	if e.parse(src, names) != OK:
		return {"ok": false, "error": e.get_error_text()}
	var v: Variant = e.execute([player, _folk(), main, get_tree(), StoryState, bridge], self, true)
	if e.has_execute_failed():
		return {"ok": false, "error": e.get_error_text()}
	return {"value": _plain(v)}


func _cmd_lr_badge(a: Array) -> Dictionary:
	if a.size() > 0 and String(a[0]) == "off":
		StoryState.clear("nolaw.deputy")
	else:
		StoryState.set_fact("nolaw.deputy", true)
	return {"deputy": StoryState.has_fact("nolaw.deputy")}


func _plain(v: Variant, depth := 0) -> Variant:
	if depth > 4:
		return str(v)
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[str(k)] = _plain(v[k], depth + 1)
		return out
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return _plain(x, depth + 1))
	if v is Vector3:
		return arr(v)
	if v is bool or v is int or v is float or v is String or v == null:
		return v
	return str(v)


func _cmd_lr_evening(_a: Array) -> Dictionary:
	var vf := _folk()
	if vf == null:
		return {"ok": false, "error": "no valley folk (the valley: --world=valley)"}
	var day := vf.town_day()
	var out := {"day": day, "hour": snappedf(vf.hour(), 0.01), "weekday": Calendar.weekday_name(day), "kind": String(vf.day_kind(day))}
	var bodies: Array = []
	for n: Node in get_tree().get_nodes_in_group(&"people"):
		var m := n as HumanBody
		if m != null:
			bodies.append("%s%s" % [m.name, "" if m.physiology.alive else " (dead)"])
	out["bodies"] = bodies
	out["in_room"] = (vf.room.ins as Array).map(func(x: StringName) -> String: return String(x)) if vf.room != null else []
	if vf.happen != null:
		out["running"] = (vf.happen.running as Array).map(func(h: Dictionary) -> String: return String(h.kind))
		out["due"] = (vf.happen.due as Array).map(func(x: Dictionary) -> String: return "%s@%.1f" % [x.kind, float(x.h)])
	var said: Array = (vf.heard as Array).slice(_heard_from)
	_heard_from = (vf.heard as Array).size()
	out["said"] = said.map(func(e: Variant) -> String: return str(e))
	return out
