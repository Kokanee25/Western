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
## effects made by their own code (a smoke puff, a blood burst, the fuse's sparks, a flame sheet), as
## play draws them. Last, the guard: a `.gdshader` under `SHADER_ROOTS` that nothing before it drew
## (the world, the effects, the members, what breaks) is drawn on a box, so a new shader is never
## cold (#1812: drawing every shader on a box was 227 pipelines and 57 s of a cold start on the GPU,
## nearly all of them in a box's layout nothing in play draws). `last.guard` says which it drew.
## A new effect made in play must be listed in `EFFECT_SOURCES` (test_shader_warmup fails if not).
##
## Its cost (the load's): `[warm-up]` in the log, and `last` (frames, ms, the compiles it caused).

## Folders whose `.gdshader` files are each drawn at least once (by the guard if by nothing else: a box per
## spatial shader, a rect per canvas one).
const SHADER_ROOTS := ["res://src"]
## Shaders the guard doesn't draw, and why: the sky and screen passes are drawn every frame from the
## first; a world's or a look's own are in that world from its load, so the world kind draws them
## wherever they're used (on the guard's box in the town they were pipelines nothing used, #1812).
const SKIP_SHADERS := {
	"res://src/art/foliage.gdshader": "the valley's trees: in the valley's world from its load",
	"res://src/art/scatter_plant.gdshader": "the valley's plants: in the valley's world from its load",
	"res://src/art/valley_ground.gdshader": "the valley's ground: in the valley's world from its load",
	"res://src/render/far_land.gdshader": "the valley's far land (RealSky): in the valley's world from its load",
	"res://src/render/texel_grid_blocks.gdshader": "the blocks look's woods: the world's from the load when it's in force",
	"res://src/structures/member_holes_blocks.gdshader": "the blocks look's holes: the members kind draws PixelArt.hole_material on the look in force",
	"res://src/render/lamp_air.gdshader": "a fog shader (no box draws it): LampAir's volume is in the world from the load under the real look",
	"res://src/try/weather/bolt.gdshader": "try weather's (#1825): made as its switch goes on (WeatherSky._ready, WeatherWash, WeatherCreek); off, none of it's there",
	"res://src/try/weather/dust.gdshader": "try weather's: as its bolt",
	"res://src/try/weather/flood.gdshader": "try weather's: as its bolt",
	"res://src/try/weather/grit.gdshader": "try weather's: as its bolt",
	"res://src/try/weather/linen.gdshader": "try weather's: as its bolt",
	"res://src/try/weather/rain.gdshader": "try weather's: as its bolt",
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
	"res://src/structures/door_kick.gd": "DoorKick._dust: a kicked door's dust puffs",
	"res://src/effects/blood.gd": "Blood.burst: the drops' trails; a splat decal",
	"res://src/effects/blood_jet.gd": "Blood.drop_particles, as the jet makes them",
	"res://src/weapons/muzzle_flash.gd": "a MuzzleFlash fired",
	"res://src/fire/fire_fx.gd": "smoke and steam particles (its flames are FireLook's)",
	"res://src/fire/fire_look.gd": "its three batches: flames and smoke, embers, shimmer",
	"res://src/fire/smoke_field.gd": "a FogVolume with a FogMaterial and a density texture",
	"res://src/blast/dynamite_stick.gd": "DynamiteStick.build_model: the stick and its fuse's sparks",
	"res://src/blast/blast_effects.gd": "a scorch decal",
	"res://src/structures/structure.gd": "the char overlay and the char batch on a member's own mesh",
	"res://src/structures/structure_member.gd": "member_holes on a member's own mesh",
	"res://src/structures/sash_window.gd": "the pane's glass shader (window_glass.gdshader: the town's panes, else the guard)",
	"res://src/player/player_wounds.gd": "wound_overlay and blast_grit (canvas: by the guard, on a rect)",
	"res://src/bodies/wound_signs.gd": "WoundSigns.swarm_particles: the flies over the dead",
	"res://src/weapons/bucket_viewmodel.gd": "BucketViewmodel.spray_particles: a bucket's water",
	"res://src/people/book_lights.gd": "BookLights._smoke: a lamp's smoke",
	"res://src/render/sun_shafts.gd": "SunShafts.shaft_mesh with its shaft shader; a mote emitter as _build_motes makes it; a hole's motes (hole_motes_warm)",
	"res://src/render/lamp_air.gd": "its fog volume is in the world from the load under the real look; fog by the fog pass",
	"res://src/art/floor_dust.gd": "in the rooms from the load (CPU particles: no particle shader)",
	"res://src/structures/false_front_building.gd": "its haze is in the world from the load; fog by the fog pass",
	"res://src/try/weather/weather_sky.gd": "WeatherSky._ready makes its rain, grit and dust as the switch goes on; off, none of it's there",
	"res://src/structures/spec_building.gd": "its haze is in the world from the load; fog by the fog pass",
}
## What the test looks for: a script making these makes an effect that needs its own shader or
## pipeline. (Decals don't: they're drawn in the scene shader's own decal path.)
const EFFECT_MAKERS := ["GPUParticles3D.new()", "CPUParticles3D.new()", "ParticleProcessMaterial.new()",
		"FogVolume.new()", "FogMaterial.new()"]
## Every script that fades a drawn thing by its node's `transparency`, and why it's warmed or needn't
## be: Godot draws an opaque surface faded with its own (alpha) pipelines, so a fade's first frame
## compiles them. test_shader_warmup fails on one not listed.
const FADES := {
	"res://src/weapons/muzzle_flash.gd": "nothing new: its star and flames are alpha-blended already (a MuzzleFlash is drawn)",
	"res://src/train/engine_model.gd": "not warmed: the train's smoke puffs (the valley's; not measured, the town has no train)",
	"res://src/bodies/human_body.gd": "not warmed: X-ray, a debug view",
}
## What's drawn, kind by kind ("world": nothing, the world's own first frames; "shaders", the guard,
## last: what nothing before it drew).
const KINDS := ["world", "effects", "members", "breakage", "shaders"]
## Frames drawn at least for each kind, and the most (a pipeline is asked for as a surface is first
## drawn, and its specialised versions as it's drawn: it waits while the renderer's compile counters
## still move, `QUIET` frames still ending it; the compiles themselves run on worker threads).
const MIN_FRAMES := 2
const MAX_FRAMES := 240
const QUIET := 2
## How far in front of the camera the things are drawn (in view, so every pass draws them).
const AHEAD := 2.0

## The last warm-up's numbers: frames, ms, items, compiles, kinds, guard.
static var last := {}
## The load card is up (the notebook's cue waits under it, #1847).
static var covering := false
## The shaders the last guard drew on a box (nothing else in the warm-up drew them).
static var guarded := PackedStringArray()
## What was drawn by the end of the last warm-up (the world and the warm-up's things): `draw_keys`.
static var drawn := {}
## Every material the warm-up drew, kept for the game: a shader's pipelines live as long as the
## shader, and a built-in material's shader only as long as some material of its kind (Godot frees
## it with its last user), so an effect's material made fresh in play would build its shader and
## compile its pipelines again. A few hundred small resources; the pipelines exist once anyway.
static var kept := {}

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


## The warm-up is part of the load, for the freeze watchdog (#2168): its frames compile hundreds of
## pipelines, over 60 s each on a slow CPU, and the load itself counts as over at the third frame drawn
## (CrashReports.FIRST_FRAMES), so the watchdog ended a game still behind its load card. Held from
## entering the tree to leaving it, so one cut off with its world (a reset) lets go too.
func _enter_tree() -> void:
	CrashReports.loading(true, "the shader warm-up")


func _exit_tree() -> void:
	CrashReports.loading(false, "")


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
	covering = true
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
	# By kind, each drawn till the counters are quiet: the world's own first (what it costs anyway,
	# warm-up or not; after its heavy frames, so the effects that free themselves on a timer are drawn
	# before they go), the effects, the members, what breaks, and the guard's shaders.
	var world := get_parent() as Node3D
	var kinds := {}
	var frames := 0
	var seen := before
	var skip := []  # (`-- --warmup-skip=shaders,effects`: what a kind buys, for the stutter lab)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--warmup-skip="):
			skip = arg.get_slice("=", 1).split(",")
	for kind: String in KINDS:
		if kind in skip:
			continue
		var k0 := Time.get_ticks_usec()
		var c0 := seen
		match kind:
			"shaders":
				drawn.merge(draw_keys(world, true, kept))
				_shaders(_have(world))
			"effects": _effects(world, camera, global_position)
			"members": _members()
			"breakage": _breakage()
		var f := 0
		var quiet := 0
		while f < MAX_FRAMES:
			await get_tree().process_frame
			f += 1
			if f == 1:
				drawn.merge(draw_keys(world, true, kept))  # (some of the game's effects free themselves soon)
			var now := _counters()
			quiet = quiet + 1 if now == seen else 0
			seen = now
			if f >= MIN_FRAMES and quiet >= QUIET:
				break
		frames += f
		kinds[kind] = {"compiles": seen - c0, "ms": roundi((Time.get_ticks_usec() - k0) / 1000.0), "frames": f}
	drawn.merge(draw_keys(world, true, kept))
	for n in _made:
		if is_instance_valid(n):
			n.queue_free()
	if is_instance_valid(_canvas):
		_canvas.queue_free()
	if is_instance_valid(_screen):
		_screen.visible = shown
	card.queue_free()
	covering = false
	last = {"frames": frames, "ms": roundi((Time.get_ticks_usec() - t0) / 1000.0), "items": _made.size(),
			"compiles": seen - before, "kinds": kinds, "guard": guarded}
	print("[warm-up] %d things drawn behind the load card over %d frames, %d ms, %d pipelines compiled (%s)" % [
			last.items, last.frames, last.ms, last.compiles, ", ".join(PackedStringArray(kinds.keys().map(
			func(k: String) -> String: return "%s %d in %d ms" % [k, kinds[k].compiles, kinds[k].ms])))])
	print("[warm-up] the guard drew %d shaders nothing else drew: %s" % [guarded.size(), ", ".join(guarded)])
	queue_free()


## Make every warmed thing, in front of this node (placed in view). `world`: where the effects go,
## as the game puts them. Returns what was made (each freed by `_run`; a test frees them itself).
## (`_run` draws them kind by kind, KINDS.)
func build(world: Node3D, camera: Camera3D) -> Array[Node]:
	var at := global_position
	_effects(world, camera, at)
	_members()
	_breakage()
	_shaders(_have(world))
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


## The guard: every shader file under SHADER_ROOTS not in `have` (drawn already), drawn by its kind.
func _shaders(have: Dictionary) -> void:
	var i := 0
	guarded = PackedStringArray()
	if "--warmup-guard=all" in OS.get_cmdline_user_args():
		have = {}  # (the stutter lab: every shader on a box, as before #1812, to measure the guard)
	for path in shader_paths():
		if have.has(path):
			continue
		var shader := load(path) as Shader
		if shader == null or shader.get_mode() == Shader.MODE_SKY:
			continue  # (a sky's is drawn by the environment that has it)
		guarded.append(path)
		var mat := ShaderMaterial.new()
		mat.shader = shader
		match shader.get_mode():
			Shader.MODE_SPATIAL:
				_box(mat, i)  # (a box: a primitive mesh's layout, a quad's and a cylinder's too)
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


## The shader files on the geometry under `world`, hidden too (a hidden thing's pipelines are made as
## it's added, like a shown one's: #1624's F8 traces), and every one kept.
static func _have(world: Node) -> Dictionary:
	var mats := {}
	draw_keys(world, true, mats, true)
	mats.merge(kept)
	return shaders_drawn(mats)


## The shader files the materials in `mats` (draw_keys' `keep`: their next passes too) draw with.
static func shaders_drawn(mats: Dictionary) -> Dictionary:
	var out := {}
	for m in mats.values():
		if m is ShaderMaterial and (m as ShaderMaterial).shader and (m as ShaderMaterial).shader.resource_path != "":
			out[(m as ShaderMaterial).shader.resource_path] = true
	return out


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
	# A kicked door's dust (#1882, DoorKick._dust: the blast's puff on its own particles).
	_keep(DoorKick._dust(world, at, Vector3.UP, Color(0.62, 0.56, 0.47), 2, 0.2, 0.2, 0.5))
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
	# Fire: FireLook's three batches (flames and smoke, embers, the shaking air), each as it draws them; the
	# smoke and steam particles.
	for m: ShaderMaterial in [FireLook.cards_material(), FireLook.embers_material(), FireLook.shimmer_material()]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = QuadMesh.new()
		mm.instance_count = 1
		# (the numbers its shader reads: a tenth of a metre across and up, the first sheet, alight)
		mm.set_instance_transform(0, Transform3D(Vector3(0.1, 0.1, 0.0), Vector3(1.0, 0.5, 0.0), Vector3.ZERO, Vector3.ZERO))
		mm.custom_aabb = AABB(Vector3.ONE * -1.0, Vector3.ONE * 2.0)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.position = _spot(65)
		_keep(mi)
	for mat: Material in [FireFX._smoke_material(), FireFX._steam_material()]:
		var p := FireFX._particles(2, 0.5, mat, 0.05)
		add_child(p)
		p.position = _spot(66)
		_keep(p)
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
	# A bullet hole's motes in its pencil of sun (art's, #2163: a MultiMesh with custom data, its own shader).
	var hole_motes := SunShafts.hole_motes_warm()
	add_child(hole_motes)
	hole_motes.position = _spot(57)
	_keep(hole_motes)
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
		# A shot's hole (#2020): its faces as a board in the library shader's raw wood (CarvedSkin.inner's
		# layout), and the chips and torn faces on a box in it.
		var cube := MemberMesh.box(Vector3(0.1, 0.05, 0.02))
		var hole_faces := ArrayMesh.new()
		hole_faces.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, CarvedSkin.inner(MemberMesh.arrays_of(cube),
				CarvedSkin.box_frame(Vector3(0.1, 0.05, 0.02)), Vector3(0.1, 0.05, 0.02), []), [], {}, CarvedSkin.INNER_FORMAT)
		draws.append([hole_faces, member._fresh_material(), false])
		draws.append([cube, member._fresh_material(), false])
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
		_at(d[0], d[1], i, d[2])
		i += 1


## What breaks in play and is drawn in a layout nothing at rest has: glass shards (a pane's, as
## StructureMember._make_shards makes them; a lamp's or a bottle's on MemberMesh.box in its own glass,
## as GlassProp._shards_from: every material on the glass props' models, so no lookup of theirs is
## copied), and the ground dug (a GroundTile's mesh, made by its own code, and a clod's box in the
## ground's material). #1624's first blast made these.
func _breakage() -> void:
	var i := 80
	var pane := BoxMesh.new()
	pane.size = Vector3(0.05, 0.05, 0.004)
	_at(pane, WoodMaterials.glass(), i)
	var seen := {}
	var shard := MemberMesh.box(Vector3(0.03, 0.03, 0.004))
	for g in get_tree().get_nodes_in_group(&"glass_props"):
		for mi in (g as Node).find_children("*", "MeshInstance3D", true, false):
			var mat := (mi as MeshInstance3D).material_override
			if mat == null or seen.has(mat_key(mat)):
				continue
			seen[mat_key(mat)] = true
			i += 1
			_at(shard, mat, i)
	var ground := Ground.of(get_tree())
	if ground and ground.material:
		var tile := GroundTile.make(ground, Vector2i(-100000, -100000))
		_at(tile._grid_mesh(ground.material), null, i + 1)
		tile.free()
		var clod := BoxMesh.new()
		clod.size = Vector3.ONE * 0.05
		_at(clod, ground.material, i + 2)


## `mesh` in `mat` (its own if null), scaled to a spot in front.
func _at(mesh: Mesh, mat: Material, i: int, overlay := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if overlay:
		mi.material_overlay = mat
	elif mat:
		mi.material_override = mat
	var aabb := mesh.get_aabb()
	mi.scale = Vector3.ONE * (0.1 / maxf(aabb.get_longest_axis_size(), 0.01))
	add_child(mi)
	mi.position = _spot(i) - aabb.get_center() * mi.scale.x
	return _keep(mi) as MeshInstance3D


## What under `root` is drawn (visible), as the renderer's pipelines tell it apart (Godot 4.7's
## `_mesh_compile_pipelines_for_surface`: a pipeline is a shader by a surface's vertex format, its
## primitive, whether it's skinned or morphed (`instanced`) and whether it's drawn faded): each
## surface's material (its shader file, or a built-in material's every switch), the overlay's, the
## mesh's vertex layout, and `i` (skinned/morphed) and `f` (faded). Not the node's kind: a mesh, a
## MultiMesh's and particles' draw passes are drawn with the same pipelines. The stutter lab
## compares an event's new keys with `drawn`. `deep` false: `root` alone. `keep`: each material found, by its key (the first of each kind). `hidden`: hidden ones too.
static func draw_keys(root: Node, deep := true, keep: Variant = null, hidden := false) -> Dictionary:
	var out := {}
	if root == null:
		return out
	var mats := {}
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if deep:
			for c in n.get_children(true):
				stack.append(c)
		if not n is GeometryInstance3D or not hidden and not (n as GeometryInstance3D).is_visible_in_tree():
			continue
		var g := n as GeometryInstance3D
		var over := mat_key(g.material_overlay, mats)
		if keep is Dictionary:
			for m: Material in _materials_of(g):
				var mk := mat_key(m, mats)
				if not (keep as Dictionary).has(mk):
					keep[mk] = m
		var mesh: Mesh = null
		var flags := ""
		if g.transparency > 0.0 or g.visibility_range_fade_mode != GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED:
			flags += "f"
		if g is MeshInstance3D:
			var mi := g as MeshInstance3D
			mesh = mi.mesh
			if mesh is ArrayMesh and (mi.skin != null or (mesh as ArrayMesh).get_blend_shape_count() > 0
					or mesh.get_surface_count() > 0 and (mesh as ArrayMesh).surface_get_format(0) & Mesh.ARRAY_FORMAT_BONES):
				flags += "i"
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			mesh = (g as MultiMeshInstance3D).multimesh.mesh
		elif g is GPUParticles3D:
			mesh = (g as GPUParticles3D).draw_pass_1
		if mesh == null:
			out["%s|%s|%s" % [g.get_class(), mat_key(g.material_override, mats), over]] = true
			continue
		for i in mesh.get_surface_count():
			var m: Material = g.material_override
			if m == null and g is MeshInstance3D:
				m = (g as MeshInstance3D).get_active_material(i)
			elif m == null:
				m = mesh.surface_get_material(i)
			var fmt: int = mesh.surface_get_format(i) if mesh is ArrayMesh else -1
			var prim: int = (mesh as ArrayMesh).surface_get_primitive_type(i) if mesh is ArrayMesh else Mesh.PRIMITIVE_TRIANGLES
			out["%s|%s|%s|%d|p%d%s" % [mesh.get_class() if fmt < 0 else "fmt", mat_key(m, mats), over, fmt,
					prim, flags]] = true
	return out


## Every material `g` draws with: its override and overlay, its mesh's (or draw pass's) surfaces,
## a particle's process material, and each one's next passes.
static func _materials_of(g: GeometryInstance3D) -> Array[Material]:
	var out: Array[Material] = []
	var mesh: Mesh = null
	if g is MeshInstance3D:
		mesh = (g as MeshInstance3D).mesh
	elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
		mesh = (g as MultiMeshInstance3D).multimesh.mesh
	elif g is GPUParticles3D:
		mesh = (g as GPUParticles3D).draw_pass_1
		out.append((g as GPUParticles3D).process_material)
	out.append(g.material_override)
	out.append(g.material_overlay)
	if mesh:
		for i in mesh.get_surface_count():
			out.append(mesh.surface_get_material(i))
			if g is MeshInstance3D:
				out.append((g as MeshInstance3D).get_surface_override_material(i))
	var all: Array[Material] = []
	for m in out:
		while m != null and not m in all:
			all.append(m)
			m = m.next_pass
	return all


## A material as its shader tells it apart: a shader material by its shader file; a built-in one by
## every switch and mode it has and which textures it has (what picks its generated shader).
## `seen`: keys already made in this call, by the material's id.
static func mat_key(m: Material, seen := {}) -> String:
	if m == null:
		return "-"
	if seen.has(m.get_instance_id()):
		return seen[m.get_instance_id()]
	var k := m.get_class()
	if m is ShaderMaterial:
		var sh := (m as ShaderMaterial).shader
		k = "shader:%s" % (sh.resource_path.get_file() if sh and sh.resource_path != "" else "inline%d" % (hash(sh.code) if sh else 0))
	elif m is BaseMaterial3D or m is ParticleProcessMaterial:  # (a shader made for each set of switches)
		var bits := PackedStringArray()
		for p: Dictionary in m.get_property_list():
			if not (int(p.usage) & PROPERTY_USAGE_STORAGE):
				continue
			match int(p.type):
				TYPE_BOOL, TYPE_INT:
					bits.append(str(int(m.get(p.name))))
				TYPE_OBJECT:
					bits.append("1" if m.get(p.name) != null else "0")
		k = "std:%x" % hash("".join(bits))
	seen[m.get_instance_id()] = k
	return k
