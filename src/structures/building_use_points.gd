class_name BuildingUsePoints
extends RefCounted
## The builder's use points (#1379, split from spec_building.gd, moves only): the spec's use points as
## markers (seats, beds, work) and the ways people walk through the building (`traffic_ways`).

const SpecBuilding := preload("res://src/structures/spec_building.gd")

## The building it works for: the builder, which holds the state.
var bu: SpecBuilding


func _init(building: SpecBuilding) -> void:
	bu = building


func _use_points() -> void:
	var root := Node3D.new()
	root.name = "UsePoints"
	bu._furnish.add_child(root)
	for u: Dictionary in bu.spec.use_points:
		if u.has("seats"):
			continue  # the kit's seats are its use points (KitProp.sit)
		var m := Marker3D.new()
		m.name = String(u.id)
		m.position = Vector3(u.at[0], u.at[1], u.at[2])
		m.rotation.y = deg_to_rad(float(u.get("facing", 0.0)))
		m.set_meta(&"use", u.use)
		m.set_meta(&"who", u.who)
		if String(u.use) == "sleep":
			m.add_to_group(&"beds")  # the player can sleep here (PlayerSleep, #1148)
		if u.has("prop"):
			# The dressing entry he sits or lies on (#844): the fit check leaves it out.
			m.set_meta(&"prop", StringName("%s_dress_%s" % [bu.structure_id, u.prop]))
		root.add_child(m)


## The ground floor's ways (#825), for its floor's traffic map: in each room, from every door to every
## other (through traffic) and from each use point on the floor to its nearest door and to the room's
## nearest outside door (where callers come in), heavier where someone works or serves. Doors are the walls' door openings on the ground level; rooms their
## rects. {ways: [[Vector2, Vector2, weight]], rooms: [[x0, z0, x1, z1]], size: Vector2} in the
## building's own x, z.
func traffic_ways() -> Dictionary:
	var ground := float(bu._lv.get("ground", 0.0))
	var rooms := []
	var size := Vector2.ZERO
	for r: Dictionary in bu.spec.get("rooms", []):
		if String(r.get("level", "ground")) != "ground":
			continue
		var rc: Array = r.rect
		rooms.append([float(rc[0]), float(rc[1]), float(rc[2]), float(rc[3])])
		size = Vector2(maxf(size.x, float(rc[2]) + 0.1), maxf(size.y, float(rc[3]) + 0.1))
	var doors := []
	var outer := []
	for w: Dictionary in bu.spec.get("walls", []):
		var a := Vector2(w.line[0][0], w.line[0][1])
		var e := Vector2(w.line[1][0], w.line[1][1])
		var dir := (e - a).normalized()
		for o: Dictionary in w.get("openings", []):
			if String(o.get("type", "")) in ["door", "arch"] and String(o.get("level", w.get("level", "ground"))) in ["ground", "<null>"]:
				doors.append(a + dir * float(o.at))
				if w.has("out"):
					outer.append(a + dir * float(o.at))
	if bu.spec.has("corner"):
		var cf: Array = bu.spec.corner.from
		var ct: Array = bu.spec.corner.to
		var mid := Vector2((float(cf[0]) + float(ct[0])) * 0.5, (float(cf[1]) + float(ct[1])) * 0.5)
		doors.append(mid)
		outer.append(mid)
	var heavy := ["work", "serve", "operate", "buy"]
	var ways := []
	for rc: Array in rooms:
		var ds := doors.filter(func(d: Vector2) -> bool:
			return d.x > rc[0] - 0.3 and d.x < rc[2] + 0.3 and d.y > rc[1] - 0.3 and d.y < rc[3] + 0.3)
		for i in ds.size():
			for j in range(i + 1, ds.size()):
				ways.append([ds[i], ds[j], 0.8])
		if ds.is_empty():
			continue
		for u: Dictionary in bu.spec.get("use_points", []):
			if not u.has("at"):
				continue  # a kit's seats (the card tables')
			var at: Array = u.at
			var p := Vector2(at[0], at[2])
			if absf(float(at[1]) - ground) > 0.2 or p.x < rc[0] or p.x > rc[2] or p.y < rc[1] or p.y > rc[3]:
				continue
			var near: Vector2 = ds[0]
			for d: Vector2 in ds:
				if d.distance_to(p) < near.distance_to(p):
					near = d
			var k := 1.0 if String(u.get("use", "")) in heavy else 0.7
			ways.append([near, p, k])
			var near_out := Vector2.INF
			for d: Vector2 in ds:
				if outer.has(d) and d.distance_to(p) < near_out.distance_to(p):
					near_out = d
			if near_out != Vector2.INF and near_out != near:
				ways.append([near_out, p, k * 0.8])
	return {"ways": ways, "rooms": rooms, "size": size}
