extends RefCounted
## Lighting 06. Preserve the Western direct light and the Lab 02 skylight.
## Compare only the added solar bounce with independent paths at matched hits.
const CASES := [["morning",8.0],["noon",12.0],["late",16.75],["board",16.75],["slot",16.75],["breach",16.75]]
const MODES := ["western","sky","sun","trace","reset"]
const OUTER := "valley_saloon/side/siding/c24_0"
const INNER := "valley_saloon/side/in_ground/board/012_0"
var samples := PackedByteArray()
var uploaded := false

func arr(v: Vector3) -> Array:
	return [v.x,v.y,v.z]

func save(path: String,data) -> void:
	FileAccess.open(path,FileAccess.WRITE).store_string(JSON.stringify(data))

# A repeatable horizontal ray selects the first remaining wall member. Use
# Western's forced break to isolate the light response from projectile tuning.
func shot(h,outer: bool) -> bool:
	var start := Vector3(12.97,2.42,6.10)
	var end := Vector3(12.50,2.42,6.10)
	var distance := INF
	var target
	for m in h.b.get_members():
		if m.broken:
			continue
		var inv: Transform3D = m.transform.affine_inverse()
		var hit = AABB(-m.size*.5,m.size).intersects_segment(inv*start,inv*end)
		if hit!=null:
			var d := start.distance_to(m.transform*Vector3(hit))
			if d<distance:
				distance = d
				target = m
	if not target or String(target.member_id)!=(OUTER if outer else INNER):
		push_error("Unexpected ray selection")
		return false
	var list := Array([],TYPE_OBJECT,StringName(target.get_class()),target.get_script())
	list.append(target)
	var forces: Array[Vector3] = [h.b.global_basis*Vector3(-3.,.1,0.)]
	h.b.break_members(list,forces)
	h.broken += 1
	print("OCC ray ",target.member_id)
	return true

func read(f,freeze := false) -> void:
	# Stop the resolve pass from recording the next subpixel phase before
	# taking the CPU copy. Keep that exact GPU buffer for both trials.
	if freeze:
		f.mode = 4
	samples = f.rd.buffer_get_data(f.samples)

func upload(f,data: PackedByteArray) -> void:
	uploaded = f.rd.buffer_update(f.samples,0,data.size(),data)==OK

func snapshot(h,dir: String,to_sun: Vector3,energy: Vector3) -> Dictionary:
	var members := []
	var missing := []
	for m in h.b.get_members():
		if m.broken:
			missing.append(String(m.member_id))
			continue
		var t: Transform3D = m.transform
		var q := t.basis.get_rotation_quaternion()
		members.append({"id":String(m.member_id),"kind":String(m.kind),"broken":false,
			"wood":String(m.wood),"size":arr(m.size),"transform":{"p":arr(t.origin),"q":[q.x,q.y,q.z,q.w]}})
	var scene := {"width":h.vp.size.x,"height":h.vp.size.y,"members":members,"direction":arr(to_sun),
		"radiance":arr(energy),"spp":64 if h.quick else 512,"missing":missing}
	save(dir.path_join("scene.json"),scene)
	return {"remaining":members.size(),"broken":missing.size(),"outer":missing.has(OUTER),"inner":missing.has(INNER)}

func run(h,program: GDScript,path: String,attrs) -> void:
	var gather := OS.get_environment("OCC_GATHER")=="1"
	var modes := ["western","sky","sun","gather","trace","reset"] if gather else MODES
	h.report.method = "sun-v2" if gather else "sun-v1"
	h.report["scenes"] = {}
	var ss = h.shafts_api.find(h)
	for person in h.get_nodes_in_group("people"):
		if person is Node3D:
			h._edit(person,"visible",false)
	var folk = h.valley.get("folk")
	if folk!=null:
		for mesh in folk.find_children("*","VisualInstance3D",true,false):
			h._edit(mesh,"visible",false)
	for item in CASES:
		var key: String = item[0]
		var hour: float = item[1]
		var dir: String = h.out.path_join(key)
		DirAccess.make_dir_absolute(dir)
		h.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		h.paused = false
		h._frame([Vector3(6.45,2.53,7.8),Vector3(2.7,2.05,3.75),66.] if key=="morning" else (h.BAR if key=="noon" else h.SIDE))
		h.clock.set_time(hour)
		if key in ["board","slot","breach"]:
			await h.physics_frame
			var ok: bool = h._break_wall() if key=="breach" else shot(h,key=="board")
			if not ok:
				h.quit(17)
				return
			await h._ticks(180)
		h.rl.redo()
		if ss:
			ss.redo()
		await h._ticks(90)
		await h.room_api.settle(h)
		h.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		await h._draw(18 if key=="morning" else 6)
		h.paused = true
		h.env.tonemap_exposure = h.report.exposure[0]
		if attrs:
			attrs.auto_exposure_enabled = false
			attrs.exposure_multiplier = h.report.exposure[1]
		var source: DirectionalLight3D = h.clock.sun
		var light: Color = source.light_color.srgb_to_linear()*source.light_energy
		var energy := Vector3(light.r,light.g,light.b)
		var direction: Vector3 = (h.b.global_basis.inverse()*source.global_basis.z).normalized()
		var info := snapshot(h,dir,direction,energy)
		var field = program.new()
		field.passes = 2 if h.quick else 8
		field.moving = true
		field.gather = gather
		field.sun_params = PackedFloat32Array([direction.x,direction.y,direction.z,0.,energy.x,energy.y,energy.z,0.]).to_byte_array()
		info["grid"] = field.prepare(path,h.b,h.cam,h.vp.size)
		info["direction"] = arr(direction)
		info["energy"] = arr(energy)
		info["paths"] = 64*field.passes
		h.report.scenes[key] = info
		print("OCC sun ",key," ",info)
		var live := Compositor.new()
		live.compositor_effects = [field]
		h.cam.compositor = live
		await h._draw(field.passes+9)
		if field.error!="" or field.done!=field.passes:
			push_error("Sunlight field failed "+field.error)
			h.quit(18)
			return
		for mode in modes:
			var pass_id := int({"western":0,"sky":1,"sun":2,"trace":3,"gather":4,"reset":0}[mode])
			RenderingServer.call_on_render_thread(field.set.bind("mode",pass_id))
			await h._draw(6 if gather and not h.quick else 14)
			await h._capture(key,mode,hour)
			var row: Dictionary = h.shots.back()
			row["exposure"] = [h.env.tonemap_exposure,attrs.exposure_multiplier if attrs else 1.]
			row["mode_id"] = field.mode
			row["phase"] = field.frames%8
			if mode=="sun":
				samples.clear()
				RenderingServer.call_on_render_thread(read.bind(field,gather))
				await h._draw(4)
				if samples.size()!=field.sample_bytes:
					h.quit(19)
					return
				FileAccess.open(dir.path_join("samples.bin"),FileAccess.WRITE).store_buffer(samples)
				if gather:
					# Freeze the receiver buffer. The two trials overwrite the fourth
					# vec4 only. The CPU reference has not been generated yet.
					for trial in ["voxel","gather"]:
						RenderingServer.call_on_render_thread(field.gather_slice.bind(0,field.sample_bytes>>6,trial=="voxel",2))
						RenderingServer.call_on_render_thread(read.bind(field))
						await h._draw(2)
						FileAccess.open(dir.path_join(trial+".bin"),FileAccess.WRITE).store_buffer(samples)
			if (mode=="sun" and not gather) or mode=="gather":
				var lines := []
				var then := Time.get_ticks_msec()
				var status := OS.execute(OS.get_environment("OCC_SUN"),["sun-reference",dir],lines,true,false)
				info["offline_ms"] = Time.get_ticks_msec()-then
				print("OCC path ",status," ",lines)
				if status!=0:
					h.quit(20)
					return
				var data := FileAccess.get_file_as_bytes(dir.path_join("traced.bin"))
				if data.size()!=field.sample_bytes:
					h.quit(21)
					return
				uploaded = false
				RenderingServer.call_on_render_thread(field.set.bind("mode",3))
				RenderingServer.call_on_render_thread(upload.bind(field,data))
				await h._draw(8 if gather else 4)
				if not uploaded:
					h.quit(22)
					return
		h.cam.compositor = null
		await h._draw(3)
		RenderingServer.call_on_render_thread(field.release)
		await h._draw(3)
		save(h.out.path_join("metrics.json"),h.report)
	print("OCC COMPLETE")
	load("res://src/main/game_quit.gd").quit(h)
