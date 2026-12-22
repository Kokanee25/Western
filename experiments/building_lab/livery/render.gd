extends SceneTree
## The livery's layouts drawn in the game's own sky and light (#2189), each on its lot with its corral, trough,
## rigs and horses, on the flat desert south of the old street: for comparing the three only (nothing is in the
## valley). As line_shack/render_lab.gd; untyped where it names game classes (a -s script compiles before the
## autoloads). Minutes a view under lavapipe; never two at once.
##
##   xvfb-run -a godot --rendering-driver vulkan -s res://experiments/building_lab/livery/render.gd -- \
##       --site=a --out=DIR [--views=corner,inside] [--size=960x540]

const HERE := "res://experiments/building_lab/livery/"
const ORIGIN := Vector3(0.0, 0.0, 45.0)
## Each layout's views in site metres: from, to, field of view, hour. The corner view is the same for all three:
## a man across Main Street, near the corner.
const CORNER := [Vector3(23.5, 1.7, -17.0), Vector3(13.4, 3.1, 4.0), 60.0, 9.0]
const VIEWS := {
	"a": {"corner": CORNER, "inside": [Vector3(11.3, 1.7, 6.6), Vector3(13.7, 1.35, 15.0), 74.0, 11.0]},
	"b": {"corner": CORNER, "inside": [Vector3(21.3, 1.7, 5.9), Vector3(12.0, 1.35, 3.0), 74.0, 11.0]},
	"c": {"corner": CORNER, "inside": [Vector3(12.9, 1.7, -1.5), Vector3(14.0, 1.9, 14.0), 72.0, 11.0]},
}

var out_dir := "build/livery_renders"
var site_id := "a"
var only: PackedStringArray = []
var size := Vector2i(960, 540)


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--site="):
			site_id = a.substr(7)
		elif a.begins_with("--views="):
			only = a.substr(8).split(",")
		elif a.begins_with("--size="):
			var p := a.substr(7).split("x")
			size = Vector2i(int(p[0]), int(p[1]))
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.get_node(^"Settings").autosave = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	(main.get_node(^"DebugOverlay") as CanvasLayer).visible = false
	var street: Node3D = main.get_node(^"GameViewport/TestStreet")
	var vp: SubViewport = main.get_node(^"GameViewport")
	vp.size = size
	var clock = street.get_node(^"DayCycle")
	clock.set_physics_process(false)
	var player = street.get_node(^"Player")
	player.input_enabled = false
	for w in player.weapons:
		w.visible = false
	player.global_position = Vector3(0, -50, 0)
	var lot := Node3D.new()
	lot.position = ORIGIN
	street.add_child(lot)
	_site(lot)
	var cam := Camera3D.new()
	cam.far = 900.0
	street.add_child(cam)
	cam.current = true
	for i in 40:
		await physics_frame
	for v: String in VIEWS[site_id]:
		if not only.is_empty() and not only.has(v):
			continue
		var view: Array = VIEWS[site_id][v]
		clock.set_time(float(view[3]))
		cam.global_position = ORIGIN + (view[0] as Vector3)
		cam.look_at(ORIGIN + (view[1] as Vector3), Vector3.UP)
		cam.fov = float(view[2])
		for i in 16:
			await process_frame
		await create_timer(5.0).timeout
		await load("res://src/render/room_light.gd").settle(self)
		for i in 8:
			await process_frame
		var path := "%s/%s_%s.png" % [out_dir, site_id, v]
		vp.get_texture().get_image().save_png(path)
		print("saved %s" % path)
	quit()


func _site(lot: Node3D) -> void:
	var sites: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(HERE + "options/sites.json"))
	var site: Dictionary = sites[site_id]
	var barns := {}
	for b: Dictionary in site.buildings:
		var n = load(HERE + "livery_barn.gd").new()
		n.spec_path = HERE + "options/%s.json" % b.spec
		n.structure_id = StringName(b.spec)
		n.position = Vector3(b.at[0], 0, b.at[1])
		n.rotation_degrees.y = float(b.turn)
		lot.add_child(n)
		barns[b.spec] = n
	var c: Dictionary = site.corral
	var corral = load("res://src/structures/corral.gd").new()
	corral.structure_id = &"livery_corral"
	corral.size = Vector2(c.size[0], c.size[1])
	corral.gate_at = float(c.gate_at)
	corral.position = Vector3(c.at[0], 0, c.at[1])
	lot.add_child(corral)
	var k := 0
	for t: Array in site.troughs:
		var tr = load("res://src/structures/water_trough.gd").new()
		tr.structure_id = StringName("livery_trough_%d" % k)
		tr.length = 2.4
		tr.position = Vector3(t[0], 0, t[1])
		lot.add_child(tr)
		k += 1
	for r: Array in site.rigs:
		var p = load("res://src/props/prop_library.gd").spawn(StringName(r[0]))
		p.position = Vector3(r[1], 0, r[2])
		p.rotation_degrees.y = float(r[3])
		lot.add_child(p)
	for h: Array in site.horses:
		_horse(lot, Vector3(h[0], 0, h[1]), float(h[2]) + 180.0, false)
	for s: Array in site.stall_horses:
		var b = barns[s[0]]
		for row: Dictionary in b.spec.barn.stalls:
			if row.id != s[1]:
				continue
			var z := lerpf(row.z[0], row.z[1], (float(s[2]) + 0.5) / float(row.n))
			var x: float = {"west": 1.95, "east": b.width - 1.95, "west_out": -1.95}[row.side]
			_horse(b, Vector3(x, 0.09, z), 0.0 if row.side == "west" else 180.0, false)
	for f: Dictionary in site.fences:
		_fence(lot, Vector3(f.from[0], 0, f.from[1]), Vector3(f.to[0], 0, f.to[1]))
	if site.has("gate"):
		var g: Dictionary = site.gate
		for e: float in [-0.5, 0.5]:
			_box(lot, Vector3(0.22, g.height, 0.22), Vector3(g.at[0] + e * g.width, g.height * 0.5, g.at[1]))
		_box(lot, Vector3(g.width + 0.6, 0.16, 0.16), Vector3(g.at[0], g.height, g.at[1]))
		_sign(lot, g.text, Vector2(4.0, 0.7), Vector3(g.at[0], g.height - 0.45, g.at[1] - 0.12))
	if site.has("wall_sign"):
		var w: Dictionary = site.wall_sign
		_sign(lot, w.text, Vector2(4.8, float(w.y[1]) - float(w.y[0])), Vector3(w.at[0], (float(w.y[0]) + float(w.y[1])) * 0.5, w.at[1] - 0.06))


func _horse(at: Node3D, pos: Vector3, yaw: float, tacked: bool) -> void:
	var h = load("res://src/creatures/horse.gd").new()
	h.position = pos
	h.rotation_degrees.y = yaw
	at.add_child(h)
	if tacked:
		return
	for t in h.TACK:
		if h.parts.has(t):
			h.parts[t].visible = false


func _sign(lot: Node3D, text: String, sz: Vector2, at: Vector3) -> void:
	var art = load("res://src/art/sign_art.gd")
	var b = art.board(art.board_id(text), sz)
	if b == null:
		return
	b.position = at
	b.rotation_degrees.y = 180.0
	lot.add_child(b)


## The street fence and the gate's posts: stand-ins for the picture only (boxes).
func _fence(lot: Node3D, a: Vector3, b: Vector3) -> void:
	var l := a.distance_to(b)
	var n := maxi(1, roundi(l / 2.4))
	for i in n + 1:
		_box(lot, Vector3(0.14, 1.5, 0.14), a.lerp(b, float(i) / n) + Vector3.UP * 0.75)
	for y: float in [0.5, 0.95, 1.4]:
		var s := Vector3(l, 0.1, 0.05) if absf(b.x - a.x) > absf(b.z - a.z) else Vector3(0.05, 0.1, l)
		_box(lot, s, (a + b) * 0.5 + Vector3.UP * y)


func _box(lot: Node3D, sz: Vector3, at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.33, 0.29, 0.24)
	mat.roughness = 0.95
	mi.material_override = mat
	mi.position = at
	lot.add_child(mi)
