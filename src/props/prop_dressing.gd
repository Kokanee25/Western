class_name PropDressing
extends RefCounted
## A building's furniture and props laid into its rooms (#844): its spec's `dressing` (the doctor's,
## config/buildings/doctor.json), placed by the building's own build
## (SpecBuilding._dressing), so the game and the labs that judge them read one placement and can't
## drift. Each entry is a kit prop at [x, y over the floor, z] in the building's space, turned
## `facing` degrees about Y (a prop faces +Z):
##   `on`         stands it on another entry's top (that kit's top board, or a glass prop's size);
##   `lift`       raises it a little more;
##   `fit`        a fixture fitted to a size [w, h, d] (PropKit.spawn_fitted);
##   `cloth_over` a cloth hung over that entry's `towel_bar` member (ClothProp.hang_over);
##   `light`      an OilLamp at that height in it, lit by the clock (`energy`, `reach`, `shadows` its own);
##   `flame`      that lamp's own flame shown at that scale (its model hidden): a candle's wick (#1794);
##   `unlit`      the prop's meshes that lamp's own light leaves alone (a shade's white inside, #2163);
##   `flame_size` that lamp's flame's width in metres: soft edges from what stands close to it (#2163);
##   `open`       a hinge opened (KitProp.open_hinge: a trunk's "lid", #1030);
##   `row`        {kits, count, step, skip, jitter, variants}: a row along `step` from `at`, the kits in
##                turn (a shelf of bottles), `skip` leaving gaps, each set down a little off by its id;
##                `variants` in turn as the kits are (a row of bottles' brands, #1222);
##   `tilt`       degrees about its own z after `facing` (a coffin stood up on its foot, #1857);
##   `variant`    a glass prop's variant (which of its kit's labels it wears: a brand, #1222), else
##                the Nth made's.
## Member props (KitProp) get the building's structure id and the entry's (`<building>_dress_<id>`),
## the same every build; at rest they join the street's PropBatch by themselves.

## The render layer of what a prop's own lamp leaves unlit (an entry's `unlit`; OilLamp.cull_out).
const OWN_LAMP_LAYER := 1 << 11


## The entries with every `row` laid out as single props.
static func expand(entries: Array) -> Array:
	var out: Array = []
	for e: Dictionary in entries:
		if not e.has("row"):
			out.append(e)
			continue
		var row: Dictionary = e.row
		var skip: Array = row.get("skip", [])
		for k in int(row.count):
			if skip.has(float(k)) or skip.has(k):
				continue
			var one := e.duplicate(true)
			one.erase("row")
			one.id = "%s_%d" % [e.id, k]
			one.kit = (row.kits as Array)[k % (row.kits as Array).size()]
			if row.has("variants") and not (row.variants as Array).is_empty():
				one.variant = (row.variants as Array)[k % (row.variants as Array).size()]
			one.at = [float(e.at[0]) + float(row.step[0]) * k, float(e.at[1]) + float(row.step[1]) * k, float(e.at[2]) + float(row.step[2]) * k]
			# Set down by hand, not on a ruler (the prop lab's round 1 critic: rows like wallpaper):
			# each a little off its place and turned, by its id (the same every run).
			var j: Array = row.get("jitter", [0.0, 0.0, 0.0])
			if not j.is_empty():
				var h := hash(String(one.id))
				one.at[0] += float(j[0]) * (float(h % 1000) / 500.0 - 1.0)
				one.at[2] += float(j[1]) * (float((h / 1000) % 1000) / 500.0 - 1.0)
				one.facing = float(e.get("facing", 0.0)) + float(j[2]) * (float((h / 1000000) % 1000) / 500.0 - 1.0)
			out.append(one)
	return out


## `entries` laid into `parent` (a node in the building's space, already in the tree), the floor at
## `floor_y`; member props named from `structure_id`. Returns entry id -> its node.
static func place(parent: Node3D, entries: Array, floor_y: float, structure_id := "") -> Dictionary:
	var placed := {}
	var tops := {}
	for e: Dictionary in expand(entries):
		var id := StringName(e.kit)
		var def := PropKit.definition(id)
		var sid := StringName("%s_dress_%s" % [structure_id, e.id]) if structure_id != "" else &""
		if e.has("cloth_over"):
			var under: Node3D = placed[e.cloth_over]
			var cloth: Node3D = PropKit.make(id)
			parent.add_child(cloth)
			# `over` (#2060, the barber's baths): the member it hangs on, a towel bar by default; a peg (out of
			# the wall along its z) takes the towel across it as a bar along x does.
			var over := String(e.get("over", "towel_bar"))
			var bar = under.call(&"get_member", StringName("%s/%s" % [under.get(&"structure_id"), over]))
			if bar:
				var top: Vector3 = bar.global_position + Vector3.UP * (float(bar.size.y) * 0.5 + 0.005)
				var along: Vector3 = bar.global_basis.z if over == "towel_bar" else bar.global_basis.x
				cloth.call(&"hang_over", bar, along, top)
			placed[e.id] = cloth
			continue
		var node: Node3D
		if e.has("fit"):
			node = PropKit.spawn_fitted(id, sid if sid != &"" else StringName("dress_%s" % e.id), Vector3(e.fit[0], e.fit[1], e.fit[2]))
		elif String(def.get("kind", "members")) == "members" and sid != &"":
			node = PropKit.spawn(id, sid)
		else:
			node = PropKit.make(id)
			if e.has("variant") and node is GlassProp:
				(node as GlassProp).variant = int(e.variant)
		# `out` (a lean-to's: the line shack's saddle rack, #1271): out of doors, on the ground the
		# building stands on (its foot, y 0), not on its floor: put on the floor's height there it stood
		# in the air, went loose and fell, and a saddle off it crashing was the hideout's alarm (#1279).
		var y := (0.0 if e.has("out") else floor_y) + float(e.at[1]) + float(e.get("lift", 0.0))
		if e.has("on"):
			y = float(tops[e.on]) + float(e.get("lift", 0.0))
		# `tilt` (#1857, the undertaker's window: coffins stood up on their feet): degrees about the prop's own z after its
		# facing, its +x end up (its `at` y lifted by the spec so its foot is on the floor).
		var basis := Basis(Vector3.UP, deg_to_rad(float(e.get("facing", 0.0))))
		if e.has("tilt"):
			basis = basis * Basis(Vector3.BACK, deg_to_rad(float(e.tilt)))
		# `roll` (#2060, a strop laid down on the marble): degrees about the prop's own x after its facing, its +y end
		# toward its +z (its `at` y lifted by the spec by half its thickness).
		if e.has("roll"):
			basis = basis * Basis(Vector3.RIGHT, deg_to_rad(float(e.roll)))
		node.transform = Transform3D(basis, Vector3(e.at[0], y, e.at[2]))
		parent.add_child(node)
		if e.has("open") and node.has_method(&"open_hinge"):
			node.call_deferred(&"open_hinge", String(e.open))
		tops[e.id] = y + top_of(e, def)
		if e.has("light"):
			var lamp := OilLamp.new()
			lamp.name = "Light"
			lamp.set_meta(&"dress_id", String(e.id))
			lamp.show_mesh = false
			# `lit` [from, until] hours (#1474: the undertaker's cellar lantern burns day and night); the evening's by default.
			var lit: Array = e.get("lit", [17, 4])
			lamp.lit_from_hour = int(lit[0])
			lamp.lit_until_hour = int(lit[1])
			# (a reflector lamp throws more of its light one way: a little over the sconces' 1.1)
			lamp.energy = float(e.get("energy", 1.6))
			lamp.light_range = float(e.get("reach", 7.0))
			# `shadows`: false for a row of small lights (#902, a stage's footlights: a shadowed lamp
			# redraws the room into its cube, ~800 draws each in saloon B's dance hall).
			lamp.casts_shadows = bool(e.get("shadows", true))
			# `halves` (#1786): a hung lamp's shadow in two passes split at its horizon (OilLamp.shadow_halves).
			lamp.shadow_halves = bool(e.get("halves", false))
			# (`light` is the OilLamp's foot: its light burns 0.22 over it. A kit's `light_height` given as it stands
			# puts the light 0.22 over the flame, which only shows under a shade: #2163, saloon B's gaming lamps.)
			lamp.position = Vector3(0, float(e.light), 0)
			# `unlit` (#2163): the prop's meshes of these names take none of this lamp's own light. The white inside of
			# a shade stands centimetres from the flame: under a point light it burns to a flat disc and the lamp
			# reads as an electric globe (the blind critic; an OilLamp's own chimney takes none of its light for the
			# same reason). They still cast its shadow and take every other light.
			if e.has("unlit"):
				for mi: Node in node.find_children("*", "MeshInstance3D", true, false):
					if String(mi.name) in (e.unlit as Array):
						(mi as MeshInstance3D).layers = OWN_LAMP_LAYER
				lamp.cull_out |= OWN_LAMP_LAYER
			node.add_child(lamp)
			# `flame_size` (#2163, metres): the flame's own width, so what stands close to it (a shade's rim) throws a
			# soft edge and not a ruled line round the room.
			if e.has("flame_size") and lamp.get(&"_light") is OmniLight3D:
				(lamp.get(&"_light") as OmniLight3D).light_size = float(e.flame_size)
			# `flame` (#1794, the viewing room's candles): the lamp's own flame shown at that scale over its light's foot
			# (0.17 over the lamp; its light 0.05 over that), for a prop whose wick is its own (a candle, no chimney).
			if e.has("flame"):
				var fl := lamp.get(&"_flame") as MeshInstance3D
				if fl:
					fl.visible = true
					fl.scale = Vector3.ONE * float(e.flame)
		placed[e.id] = node
	return placed


## How high over its foot an entry's top is: a fitted fixture's height, a member prop's highest top
## board (not a splashback over it), a glass or loose prop's size.
static func top_of(e: Dictionary, def: Dictionary) -> float:
	if e.has("fit"):
		return float(e.fit[1])
	if String(e.kit) == "wash_basin":
		return 0.014  # (its floor: the pitcher stands in it)
	if not def.has("members"):
		return float((def.get("size", [0, 0.1, 0]) as Array)[1])
	var tb := 0.0
	for m: Dictionary in PropKit.expand(def):
		if String(m.kind) == "furniture_top":
			tb = maxf(tb, float(m.at[1]) + float(m.size[1]) * 0.5)
	return tb if tb > 0.0 else PropKit.bounds(def).end.y
