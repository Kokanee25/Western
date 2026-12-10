class_name ShaderWarmup
extends Node3D
## No stutter (#1624): every shader and effect the game draws in play is drawn once behind a black
## load card in the game's first frames, so the renderer compiles their shaders and pipelines then,
## not on the first shot, fire, blood, glass or blast. Godot 4.7 already never stalls a draw on a
## pipeline (ubershaders: `draw` compiles stay 0); what hitched was the new pipelines each first
## effect set off (the stutter lab's cold run: the first fire 31, the first man shot 14, the gun
## coming up 12, `experiments/stutter_lab/`), and the shader compiles under them.
##
## Nothing here is seen: the screen shows black while it draws (main's `screen` is hidden: the window's clear colour, black), and
## every node it made is freed before the picture comes back. The things drawn are the game's own
## effects made by their own code (a smoke puff, a blood burst, the fuse's sparks, a flame sheet) and
## every `.gdshader` under `SHADER_ROOTS` on a box, so a new shader is warmed by being there.
## A new effect made in play must be listed in `EFFECT_SOURCES` (test_shader_warmup fails if not).
##
## Its cost (the load's): `[warm-up]` in the log, and `last` (frames, ms, the compiles it caused).

## Folders whose `.gdshader` files are each drawn once (a box per spatial shader, a rect per canvas one).
const SHADER_ROOTS := ["res://src"]
## Shaders not drawn here, and why: the screen passes are drawn every frame from the first.
const SKIP_SHADERS := {
	"res://src/render/real_sky.gdshader": "the sky: drawn from the first frame",
	"res://src/render/cloud_layer.gdshader": "the sky's clouds: drawn from the first frame",
	"res://src/render/depth_mosaic.gdshader": "a screen pass, drawn every frame",
	"res://src/render/pixel_screen.gdshader": "a screen pass, drawn every frame",
	"res://src/render/light_finish.gdshader": "a screen pass, drawn every frame",
	"res://src/render/outline.gdshader": "a screen pass, drawn every frame",
	"res://src/render/probe_mosaic.gdshader": "a screen pass, drawn every frame",
}
## Every script that makes an effect in play (particles, fog, decals, flashes, materials made on
## the spot), and how it is warmed here. test_shader_warmup lists every script under src/ that makes
## GPUParticles3D, FogMaterial, Decal or a ParticleProcessMaterial and fails on one not in this.
const EFFECT_SOURCES := {
	"res://src/effects/gun_smoke.gd": "GunSmoke.warm_up: the puff, the impact bits, the flash, the hole, the blast",
	"res://src/effects/blast_cloud.gd": "BlastCloud.warm_up (by GunSmoke.warm_up): every pool's materials",
	"res://src/effects/impact_effects.gd": "burst, flash_mesh and muzzle_flash's light",
	"res://src/effects/blood.gd": "Blood.burst: the drops' trails; a splat decal",
	"res://src/effects/blood_jet.gd": "Blood.drop_particles, as the jet makes them",
	"res://src/weapons/muzzle_flash.gd": "a MuzzleFlash fired",
	"res://src/fire/fire_fx.gd": "the flame sheet (flipbook passes), flames, smoke and steam particles",
	"res://src/fire/fire_flipbook.gd": "its passes on the flame sheet's quad",
	"res://src/fire/smoke_field.gd": "a FogVolume with a FogMaterial and a density texture",
	"res://src/blast/dynamite_stick.gd": "DynamiteStick.build_model: the stick and its fuse's sparks",
	"res://src/blast/blast_effects.gd": "a scorch decal",
	"res://src/structures/structure.gd": "the char overlay and the char batch on a member's own mesh",
	"res://src/structures/structure_member.gd": "member_holes on a member's own mesh",
	"res://src/structures/sash_window.gd": "the pane's glass shader (window_glass.gdshader, by the shader pass)",
	"res://src/player/player_wounds.gd": "wound_overlay and blast_grit (canvas, by the shader pass)",
	"res://src/bodies/wound_signs.gd": "WoundSigns.swarm_particles: the flies over the dead",
	"res://src/weapons/bucket_viewmodel.gd": "BucketViewmodel.spray_particles: a bucket's water",
	"res://src/people/book_lights.gd": "BookLights._smoke: a lamp's smoke",
	"res://src/render/sun_shafts.gd": "SunShafts.shaft_mesh with its shaft shader; a mote emitter as _build_motes makes it",
	"res://src/art/floor_dust.gd": "in the rooms from the load (CPU particles: no particle shader)",
	"res://src/structures/false_front_building.gd": "its haze is in the world from the load; fog by the fog pass",
	"res://src/structures/spec_building.gd": "its haze is in the world from the load; fog by the fog pass",
}
## What the test looks for: a script making these makes an effect that needs its own shader or
## pipeline. (Decals don't: they're drawn in the scene shader's own decal path.)
const EFFECT_MAKERS := ["GPUParticles3D.new()", "CPUParticles3D.new()", "ParticleProcessMaterial.new()",
		"FogVolume.new()", "FogMaterial.new()"]
## Frames drawn at least, and the most (the compiles may run on after the first draw: it waits
## while the renderer's compile counters still move, `QUIET` frames still ending it).
const MIN_FRAMES := 3
const MAX_FRAMES := 240
const QUIET := 4
## How far in front of the camera the things are drawn (in view, so every pass draws them).
const AHEAD := 2.0

## The last warm-up's numbers: frames, ms, items, compiles.
static var last := {}
## What was drawn by the end of the last warm-up (the world and the warm-up's things): `draw_keys`.
static var drawn := {}

var _screen: CanvasItem
var _canvas: CanvasLayer
var _made: Array[Node] = []


## Start the warm-up for `world` (the node the player's in) seen by `camera`, hiding `screen`
## while it runs (hides it). Not in a headless run (nothing's drawn). Frees itself when it's done.
static func begin(world: Node3D, camera: Camera3D, screen: CanvasItem) -> ShaderWarmup:
	if DisplayServer.get_name() == "headless" or world == null or camera == null:
		return null
	var w := ShaderWarmup.new()
	w.name = "ShaderWarmup"
	w._screen = screen
	world.add_child(w)
	w._run.call_deferred(camera)
	return w


static func _counters() -> int:
	var n := 0
	for k in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		n += RenderingServer.get_rendering_info(k)
	return n


func _run(camera: Camera3D) -> void:
	var t0 := Time.get_ticks_usec()
	var before := _counters()
	var shown := false
	if is_instance_valid(_screen):
		shown = _screen.visible
		_screen.visible = false  # (the viewport draws on: it updates always)
	var card := CanvasLayer.new()  # a word on the black: a first start's compiles can take minutes
	card.layer = 100
	var word := Label.new()
	word.text = "Loading…"
	word.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.add_child(word)
	if is_instance_valid(_screen):
		_screen.get_parent().add_child(card)  # (in the window, beside the hidden screen)
	else:
		add_child(card)
	global_transform = Transform3D(camera.global_basis, camera.global_position - camera.global_basis.z * AHEAD)
	build(get_parent() as Node3D, camera)
	var frames := 0
	var quiet := 0
	var seen := _counters()
	while frames < MAX_FRAMES:
		await get_tree().process_frame
		frames += 1
		if frames == 1:
			drawn = draw_keys(get_parent())  # (some of the game's effects free themselves soon)
		var now := _counters()
		quiet = quiet + 1 if now == seen else 0
		seen = now
		if frames >= MIN_FRAMES and quiet >= QUIET:
			break
	drawn.merge(draw_keys(get_parent()))
	for n in _made:
		if is_instance_valid(n):
			n.queue_free()
	if is_instance_valid(_canvas):
		_canvas.queue_free()
	if is_instance_valid(_screen):
		_screen.visible = shown
	card.queue_free()
	last = {"frames": frames, "ms": roundi((Time.get_ticks_usec() - t0) / 1000.0), "items": _made.size(),
			"compiles": seen - before}
	print("[warm-up] %d things drawn behind the load card over %d frames, %d ms, %d pipelines compiled" % [
			last.items, last.frames, last.ms, last.compiles])
	queue_free()


## Make every warmed thing, in front of this node (placed in view). `world`: where the effects go,
## as the game puts them. Returns what was made (each freed by `_run`; a test frees them itself).
func build(world: Node3D, camera: Camera3D) -> Array[Node]:
	var at := global_position
	_shaders()
	_effects(world, camera, at)
	_members()
	return _made


func _keep(n: Node) -> Node:
	if n != null:
		_made.append(n)
	return n


## A thing at a spot in a small grid in front of the camera (all in view, none on top of another).
func _spot(i: int) -> Vector3:
	return Vector3((i % 9 - 4) * 0.12, (i / 9 % 7 - 3) * 0.12, 0.0)


func _box(mat: Material, i: int, overlay := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 0.08
	mi.mesh = box
	if overlay:
		mi.material_overlay = mat
	else:
		mi.material_override = mat
	add_child(mi)
	mi.position = _spot(i)
	return _keep(mi) as MeshInstance3D


## Every shader file under SHADER_ROOTS, drawn by its kind.
func _shaders() -> void:
	var i := 0
	for path in shader_paths():
		var shader := load(path) as Shader
		if shader == null:
			continue
		var mat := ShaderMaterial.new()
		mat.shader = shader
		match shader.get_mode():
			Shader.MODE_SPATIAL:
				_box(mat, i)
				var q := MeshInstance3D.new()  # (a quad: one face, culled the other way)
				q.mesh = QuadMesh.new()
				(q.mesh as QuadMesh).size = Vector2.ONE * 0.08
				q.material_override = mat
				add_child(q)
				q.position = _spot(i) + Vector3(0.04, 0.04, 0.05)
				_keep(q)
			Shader.MODE_CANVAS_ITEM:
				if _canvas == null:
					_canvas = CanvasLayer.new()
					_canvas.layer = -100  # under the game's own layers; the screen's black anyway
					add_child(_canvas)  # (a canvas layer draws in its viewport wherever it hangs)
				var r := ColorRect.new()
				r.size = Vector2(8, 8)
				r.material = mat
				_canvas.add_child(r)
			Shader.MODE_PARTICLES:
				var p := GPUParticles3D.new()
				p.amount = 1
				p.process_material = mat
				var q := QuadMesh.new()
				q.size = Vector2.ONE * 0.05
				p.draw_pass_1 = q
				add_child(p)
				p.position = _spot(i)
				_keep(p)
			Shader.MODE_FOG:
				var f := FogVolume.new()
				f.size = Vector3.ONE * 0.1
				f.material = mat
				add_child(f)
				f.position = _spot(i)
				_keep(f)
		i += 1


## Every shader under SHADER_ROOTS but the skipped, sorted.
static func shader_paths() -> PackedStringArray:
	var out := PackedStringArray()
	var stack: Array[String] = []
	stack.assign(SHADER_ROOTS)
	while not stack.is_empty():
		var dir: String = stack.pop_back()
		for d in DirAccess.get_directories_at(dir):
			stack.append(dir.path_join(d))
		for f in DirAccess.get_files_at(dir):
			var path := dir.path_join(f)
			if f.ends_with(".gdshader") and not SKIP_SHADERS.has(path):
				out.append(path)
	out.sort()
	return out


## The game's own effects, made by their own code where they'd be.
func _effects(world: Node3D, camera: Camera3D, at: Vector3) -> void:
	# The gun's: its smoke, the impact bits and flash, the hole's shader, the blast's every material.
	GunSmoke.warm_up(world, camera)  # (frees its own in 0.3 s)
	ImpactEffects.muzzle_flash(world, at, true)  # (frees its own)
	var mf := MuzzleFlash.new()
	add_child(mf)
	mf.position = _spot(60)
	mf.fire()
	_keep(mf)
	# Blood: a burst of drops (trails), a jet's drops, a splat's decal.
	_keep(_last_child(world, func() -> void: Blood.burst(world, at, Vector3.UP, 4, 0.5)))
	var jet := Blood.drop_particles(4, 0.5)
	add_child(jet)
	jet.position = _spot(61)
	_keep(jet)
	var splat := Decal.new()
	splat.texture_albedo = PixelArt.blood("splat0", 40, false, 16)
	splat.size = Vector3(0.1, 0.1, 0.1)
	add_child(splat)
	splat.position = _spot(62)
	_keep(splat)
	var scorch := Decal.new()
	scorch.texture_albedo = PixelArt.blood("scorch", 41, false, 32)
	scorch.size = Vector3(0.1, 0.1, 0.1)
	add_child(scorch)
	scorch.position = _spot(63)
	_keep(scorch)
	# Fire: the flame sheet's passes, the particle flames, the smoke and steam, a spill's flames.
	for p: ShaderMaterial in FireFlipbook.passes():
		_box(p, 64)
	var sheet := MeshInstance3D.new()
	sheet.mesh = FireFX._sheet_mesh()
	sheet.material_override = FireFX._sheet_material()
	sheet.scale = Vector3.ONE * 0.1
	add_child(sheet)
	sheet.position = _spot(65)
	_keep(sheet)
	for mat: Material in [FireFX._flame_material(), FireFX._smoke_material(), FireFX._steam_material()]:
		var p := FireFX._particles(2, 0.5, mat, 0.05)
		add_child(p)
		p.position = _spot(66)
		_keep(p)
	var spill := FireFX.spill_flames(self, at, 0.05)
	_keep(spill)
	# The smoke that fills a burning building: a fog volume with a density texture.
	if GunSmoke.supports_fog_volumes():
		var fog := FogVolume.new()
		fog.size = Vector3.ONE * 0.2
		var fm := FogMaterial.new()
		var tex := ImageTexture3D.new()
		var slices: Array[Image] = []
		for z in 2:
			slices.append(Image.create(2, 2, false, Image.FORMAT_R8))
		tex.create(Image.FORMAT_R8, 2, 2, 2, false, slices)
		fm.density_texture = tex
		fog.material = fm
		add_child(fog)
		fog.position = _spot(67)
		_keep(fog)
	# The flies over the dead, a bucket's water, a lamp's smoke.
	for p: GPUParticles3D in [WoundSigns.swarm_particles(), BucketViewmodel.spray_particles(Vector3.UP),
			BookLights._smoke()]:
		p.emitting = true
		add_child(p)
		p.position = _spot(69)
		_keep(p)
	# The sun's shafts indoors and their dust motes (art's SunShafts, #1576): its own mesh layout
	# (CUSTOM0-3) and shader, and the motes' process features (points emission, turbulence).
	var shaft := SunShafts.shaft_mesh([{"a": Vector3.ZERO, "u": Vector3.RIGHT * 0.05, "v": Vector3.UP * 0.05,
			"e": Vector3.BACK * 0.05}])
	if not shaft.is_empty():
		var sm := ShaderMaterial.new()
		sm.shader = SunShafts.SHAFT_SHADER
		var smi := MeshInstance3D.new()
		smi.mesh = shaft[0]
		smi.material_override = sm
		add_child(smi)
		smi.position = _spot(58)
		_keep(smi)
	var motes := GPUParticles3D.new()
	var mp := ParticleProcessMaterial.new()
	mp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINTS
	var pts := Image.create_empty(1, 1, false, Image.FORMAT_RGBF)
	mp.emission_point_texture = ImageTexture.create_from_image(pts)
	mp.emission_point_count = 1
	mp.turbulence_enabled = true
	mp.damping_max = 0.002
	motes.process_material = mp
	var mq := QuadMesh.new()
	mq.size = Vector2.ONE * 0.01
	var mm := ShaderMaterial.new()
	mm.shader = SunShafts.MOTE_SHADER
	mq.material = mm
	motes.draw_pass_1 = mq
	motes.local_coords = false
	add_child(motes)
	motes.position = _spot(59)
	_keep(motes)
	# Dynamite: the stick and its fuse burning.
	var stick := Node3D.new()
	add_child(stick)
	stick.position = _spot(68)
	var model := DynamiteStick.build_model(stick)
	(model.sparks as GPUParticles3D).emitting = true
	_keep(stick)


## The node `make` adds last to `world` (an effect that doesn't return what it made).
func _last_child(world: Node, make: Callable) -> Node:
	var n := world.get_child_count()
	make.call()
	return world.get_child(n) if world.get_child_count() > n else null


## What a struck, cut, burning or holed member draws, on the meshes members are drawn with (their own
## vertex layout; at the load they're drawn in batches): its own material on its own (a member is
## drawn on its own once something's happened to it), with bullet holes (`PixelArt.hole_material`,
## the real look's version of the shader), a cut's fresh wood, the char overlay; and the batch's
## char. Read without unpacking a resting member (`drawn_mesh`, `drawn_material`).
func _members() -> void:
	var member: StructureMember = null
	var batch_mesh: Mesh = null
	var batch_mat: Material = null
	for s in get_tree().get_nodes_in_group(&"structures"):
		if batch_mesh == null:
			for c in (s as Node).get_children(true):
				if c is MeshInstance3D and c.name.begins_with("Batch") and (c as MeshInstance3D).mesh:
					batch_mesh = (c as MeshInstance3D).mesh
					batch_mat = (c as MeshInstance3D).material_override
					break
		if member == null:
			for m in (s as Node).find_children("*", "StructureMember", true, false):
				var sm := m as StructureMember
				if sm.drawn_mesh() and sm.drawn_material() is ShaderMaterial and PixelArt.is_grid_shader((sm.drawn_material() as ShaderMaterial).shader):
					member = sm
					break
		if member and batch_mesh:
			break
	var draws: Array = []  # [mesh, material, as overlay]
	if member:
		var mesh := member.drawn_mesh()
		var own := member.drawn_material() as ShaderMaterial
		draws.append([mesh, own, false])
		draws.append([mesh, PixelArt.hole_material(own), false])
		draws.append([mesh, member._fresh_material(), false])
		draws.append([mesh, Structure.char_material(Vector2(0.5, 0.5)), true])
	if batch_mesh and batch_mesh is ArrayMesh:
		# A batch with a burning member in it is built with each vertex's place in CUSTOM2
		# (Structure's batches): its own vertex layout, its own material and the char over it.
		var arrays := (batch_mesh as ArrayMesh).surface_get_arrays(0)
		var n := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var places := PackedFloat32Array()
		places.resize(n)
		arrays[Mesh.ARRAY_CUSTOM2] = places
		var fire_batch := ArrayMesh.new()
		fire_batch.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
				Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
		var batch_char := ShaderMaterial.new()
		batch_char.shader = Structure.CHAR_BATCH
		batch_char.set_shader_parameter(&"texels_per_meter", PixelArt.texels_per_meter)
		draws.append([fire_batch, batch_mat if batch_mat else member.drawn_material() if member else null, false])
		draws.append([fire_batch, batch_char, true])
	var i := 70
	for d: Array in draws:
		if d[1] == null:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = d[0]
		if d[2]:
			mi.material_overlay = d[1]
		else:
			mi.material_override = d[1]
		var aabb := (d[0] as Mesh).get_aabb()
		mi.scale = Vector3.ONE * (0.1 / maxf(aabb.get_longest_axis_size(), 0.01))
		add_child(mi)
		mi.position = _spot(i) - aabb.get_center() * mi.scale.x
		_keep(mi)
		i += 1


## What under `root` is drawn (visible), as the renderer's pipelines tell it apart: the kind of node, each
## surface's material (its shader file, or a built-in material's main switches), the overlay's, and
## the mesh's vertex layout. The stutter lab compares an event's new keys with `drawn`.
static func draw_keys(root: Node) -> Dictionary:
	var out := {}
	if root == null:
		return out
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children(true):
			stack.append(c)
		if not n is GeometryInstance3D or not (n as GeometryInstance3D).is_visible_in_tree():
			continue
		var g := n as GeometryInstance3D
		var over := mat_key(g.material_overlay)
		var mesh: Mesh = null
		var pm := ""
		if g is MeshInstance3D:
			mesh = (g as MeshInstance3D).mesh
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			mesh = (g as MultiMeshInstance3D).multimesh.mesh
		elif g is GPUParticles3D:
			mesh = (g as GPUParticles3D).draw_pass_1
			pm = mat_key((g as GPUParticles3D).process_material)
		if mesh == null:
			out["%s|%s|%s" % [g.get_class(), mat_key(g.material_override), over]] = true
			continue
		for i in mesh.get_surface_count():
			var m: Material = g.material_override
			if m == null and g is MeshInstance3D:
				m = (g as MeshInstance3D).get_active_material(i)
			elif m == null:
				m = mesh.surface_get_material(i)
			var fmt: int = mesh.surface_get_format(i) if mesh is ArrayMesh else -1
			out["%s|%s|%s|%s|%s|%d" % [g.get_class(), mesh.get_class() if fmt < 0 else "fmt", mat_key(m), over, pm, fmt]] = true
	return out


## A material as its shader tells it apart.
static func mat_key(m: Material) -> String:
	if m == null:
		return "-"
	if m is ShaderMaterial:
		var sh := (m as ShaderMaterial).shader
		return "shader:%s" % (sh.resource_path.get_file() if sh and sh.resource_path != "" else "inline")
	if m is BaseMaterial3D:
		var b := m as BaseMaterial3D
		return "std:t%d s%d b%d v%d tr%d e%d tex%d" % [b.transparency, b.shading_mode, b.billboard_mode,
				int(b.vertex_color_use_as_albedo), int(b.use_particle_trails), int(b.emission_enabled), int(b.albedo_texture != null)]
	return m.get_class()
