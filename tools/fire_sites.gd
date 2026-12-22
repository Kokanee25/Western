extends RefCounted
## Fires set by hand on the valley's real buildings (#2166, docs/briefs/flames.md), for looking at fire and for
## measuring it while it doesn't spread there yet: a lamp spilt in saloon B's bar room, a room burning out
## of the barber's windows, the general store's roof alight, and Main Street's west side all burning at once.
## tools/fire_views.gd draws them, perf_bench's `--scene=west_fire` times the last. Nothing here is the game's.
## Untyped where it names game classes: -s scripts compile before autoloads.

## site -> {lot: whose ground, eye, at (its building's space: x from the east front corner, z back from the
## front, y up), fov, hour, to: where the camera's got to at a film's end}
const SITES := {
	"spill": {"lot": "saloon", "eye": Vector3(10.3, 2.5, 1.7), "at": Vector3(7.2, 1.55, 4.6), "fov": 62.0, "hour": 21.5, "to": Vector3(9.5, 2.35, 2.5)},
	"window": {"lot": "barber", "eye": Vector3(0.4, 1.8, -9.0), "at": Vector3(3.6, 4.3, 0.0), "fov": 58.0, "hour": 20.6, "to": Vector3(2.0, 1.8, -7.5)},
	"roof": {"lot": "general_store", "eye": Vector3(-13.0, 1.75, -13.0), "at": Vector3(7.0, 7.4, 4.0), "fov": 60.0, "hour": 18.2, "to": Vector3(-8.0, 1.75, -14.0)},
	"street": {"lot": "", "eye": Vector3(4.0, 2.2, 3.0), "at": Vector3(-60.0, 4.5, 0.0), "fov": 65.0, "hour": 19.4, "to": Vector3(-4.0, 2.2, 2.0)},
}


## The site's fires, for FireLook.set_fire: [{kind, at, ...}], in the world. Chars what they've burnt.
static func fires(valley: Node3D, site: String) -> Array:
	var out: Array = []
	var FL = load("res://src/fire/fire_look.gd")
	var K: Dictionary = FL.Kind
	var F: Dictionary = FL.Fuel
	if site == "street":
		return _west(K, F)
	var b: Node3D = valley.get(&"buildings").get(SITES[site].lot)
	var front: Vector3 = (b.global_basis * Vector3(0, 0, -1)).normalized()
	var along: Vector3 = (b.global_basis * Vector3(1, 0, 0)).normalized()
	match site:
		"spill":
			out.append({"kind": K.SPILL, "at": b.to_global(Vector3(8.95, 0.97, 4.6)), "height": 1.5, "fuel": F.OIL, "smoke": 0.8, "smoke_top": 3.0})
			out.append({"kind": K.SPILL, "at": b.to_global(Vector3(9.3, 0.97, 4.9)), "height": 0.8, "fuel": F.OIL, "smoke": 0.0})
			_scorch(b, b.to_global(Vector3(9.0, 1.0, 4.65)), 0.55, 0.35)
		"window":
			for at: Array in [[Vector3(4.1, 1.05, 0.9), 2.9], [Vector3(2.4, 1.05, 1.6), 2.6], [Vector3(3.1, 4.7, 0.7), 2.3]]:
				out.append({"kind": K.ROOF, "at": b.to_global(at[0]), "height": at[1], "fuel": F.PAINT, "smoke": 0.0})
			for x: float in [3.6, 4.3]:  # (tall in the shop's own window)
				out.append({"kind": K.WINDOW, "at": b.to_global(Vector3(x, 1.5, 0.5)), "height": 3.0 + (x - 3.6), "fuel": F.PAINT, "smoke": 0.0})
			out.append({"kind": K.WINDOW, "at": b.to_global(Vector3(3.05, 5.2, -0.3)), "height": 4.3, "facing": front, "fuel": F.PAINT, "smoke": 1.0, "smoke_top": 13.0})
			_open(b, Vector3(4.1, 2.7, 0.0), 1.3)
			_open(b, Vector3(3.05, 6.0, 0.0), 1.0)
			_scorch(b, b.to_global(Vector3(3.05, 7.2, 0.0)), 2.4, 0.3)
			_scorch(b, b.to_global(Vector3(3.5, 2.6, 0.9)), 1.4, 0.4)
		"roof":
			var tops: Array = []
			for m in b.get_members():
				if m.kind in [&"rafter", &"ridge", &"roof_board"]:
					tops.append(m)
			var step := maxi(tops.size() / 26, 1)
			for i in range(0, tops.size(), step):
				var box: AABB = tops[i].world_aabb()
				out.append({"kind": K.ROOF, "at": box.get_center(), "along": along * 0.8, "height": 3.8 + 2.4 * fposmod(i * 0.618, 1.0), "fuel": F.PINE, "smoke": 1.0, "merge": true})
			for x: float in [3.662, 8.38, 13.098]:
				out.append({"kind": K.WINDOW, "at": b.to_global(Vector3(x, 6.9, -0.25)), "height": 2.8, "facing": front, "fuel": F.PAINT, "smoke": 0.7, "smoke_top": 14.0})
				out.append({"kind": K.ROOF, "at": b.to_global(Vector3(x, 5.05, 1.4)), "height": 1.9, "fuel": F.PINE, "smoke": 0.0})
				_open(b, Vector3(x, 6.4, 0.0), 1.0)
				_scorch(b, b.to_global(Vector3(x, 8.0, 0.0)), 1.9, 0.3)
			_scorch(b, b.to_global(Vector3(8.4, 10.2, 1.0)), 7.5, 0.3)
	return out


## Main Street's lots west of the crossroads, both sides, each with sixty members alight: its front at three
## heights, its roof, and flames out of two openings.
static func _west(K: Dictionary, F: Dictionary) -> Array:
	var out: Array = []
	var land = load("res://src/world/valley_terrain.gd").main()
	var town: Dictionary = load("res://src/world/valley_layout.gd").main().town()
	for side: String in ["north", "south"]:
		var way := -1.0 if side == "north" else 1.0
		for lot: Dictionary in town[side]:
			var name_ := String(lot.id)
			if float(lot.get("x1", 1.0)) > 0.0 or name_.begins_with("lane") or name_.begins_with("gap") or name_.begins_with("alley") \
					or name_.begins_with("yards") or name_.begins_with("vacant"):
				continue
			var x0 := float(lot.x0) + 0.8
			var wide := float(lot.x1) - 0.8 - x0
			for i in 58:
				var row := i % 4
				var x := x0 + wide * fposmod(i * 0.618034, 1.0)
				var ground: float = land.height(x, way * 10.0)
				out.append({"kind": K.ROOF if row == 3 else K.BOARD, "at": Vector3(x, ground + [0.9, 2.4, 4.2, 6.2][row], way * (10.2 + (4.0 * fposmod(i * 0.77, 1.0) if row == 3 else 0.0))),
						"along": Vector3(0.6, 0, 0), "height": 1.6 if row < 3 else 3.4, "fuel": F.PAINT if row == 0 else F.PINE, "smoke": 0.6, "merge": true})
			for k: float in [0.3, 0.7]:
				out.append({"kind": K.WINDOW, "at": Vector3(x0 + wide * k, land.height(x0 + wide * k, way * 10.0) + 3.0, way * 9.9), "height": 2.8, "facing": Vector3(0, 0, -way), "fuel": F.PAINT, "smoke": 0.0})
	return out


## The glass out of the opening nearest `at` (the building's space).
static func _open(b: Node3D, at: Vector3, near: float) -> void:
	var p := b.to_global(at)
	for m in b.get_members():
		if m.kind == &"glass" and (m.world_aabb() as AABB).get_center().distance_to(p) < near:
			b.unbatch(m)
			m.visible = false


## The wood round a fire charred, blackest over it, still glowing where it's hottest.
static func _scorch(b: Node3D, at: Vector3, reach: float, glow: float) -> void:
	for m in b.get_members():
		if m.kind == &"glass" or String(m.wood) in ["stone", "brick", "iron"]:
			continue
		var box: AABB = m.world_aabb()
		var near := at.clamp(box.position, box.end)
		var k := 1.0 - clampf(near.distance_to(at) / reach, 0.0, 1.0)
		if k > 0.05:
			b.unbatch(m)  # (the valley's board batches draw no char: FireSystem takes a burning member out too)
			b.show_fire(m, clampf(k * 1.5, 0.0, 1.0), glow * k * k)


## Lights the site with FireLook, its lights with it, fully grown.
static func light(valley: Node3D, site: String) -> Array:
	var got := fires(valley, site)
	var look = load("res://src/fire/fire_look.gd").of(valley)
	look.lights = true
	for i in got.size():
		got[i]["heat"] = 1.0
		look.set_fire("%s%d" % [site, i], got[i])
	return got
