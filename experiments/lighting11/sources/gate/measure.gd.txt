extends RefCounted
const BAR := [Vector3(9.9,2.52,3.),Vector3(2.55,2.4,9.6),63.]
const WALL := [Vector3(7.85,2.55,8.65),Vector3(11.40,2.05,5.70),73.]
const DOOR := [Vector3(11.46,2.52,1.38),Vector3(2.55,2.4,9.6),72.]
var field
var program: GDScript
var daylight: String
var live: Compositor
var old: Compositor
var rows := []
var shot_api
var path_length := 120
var interval := 60
var why := ""
var side := ""
var poses := []
var shots := []

func pose(h, t: float) -> void:
	var a: Array = DOOR if t<.5 else BAR
	var z: Array = BAR if t<.5 else WALL
	var u := smoothstep(0.,.5,t if t<.5 else t-.5)
	h.cam.global_position = h.b.to_global(a[0].lerp(z[0],u))
	h.cam.look_at(h.b.to_global(a[1].lerp(z[1],u)),Vector3.UP)
	h.cam.fov = lerpf(a[2],z[2],u)

func build(h):
	var f = program.new()
	f.gate = true
	f.passes = 8
	f.moving = true
	f.gather = true
	f.temporal = true
	f.adaptive = true
	f.mode = 4
	var sun: DirectionalLight3D = h.clock.sun
	var color: Color = sun.light_color.srgb_to_linear()*sun.light_energy
	var v: Vector3 = (h.b.global_basis.inverse()*sun.global_basis.z).normalized()
	if h.night or not sun.is_visible_in_tree():
		color = Color.BLACK
	f.sun_params = PackedFloat32Array([v.x,v.y,v.z,0.,color.r,color.g,color.b,0.]).to_byte_array()
	f.prepare(daylight,h.b,h.cam,h.vp.size)
	f.dirty.resize(128)
	return f

func draw(h,count: int) -> void:
	for i in count:
		await RenderingServer.frame_post_draw
		await h.process_frame

func snapshot(h,key: String,t: float) -> void:
	pose(h,t)
	var expected: Transform3D = h.cam.global_transform
	await draw(h,12)
	if not expected.is_equal_approx(h.cam.global_transform) or h.vp.get_camera_3d()!=h.cam:
		why = "Capture camera moved"
		return
	var local: Transform3D = h.b.global_transform.affine_inverse()*h.cam.global_transform
	poses.append([key,str(local),h.cam.fov,h.env.tonemap_exposure,h.cam.has_node("LightFinish")])
	var image: Image = h.vp.get_texture().get_image()
	if image.get_size()!=h.vp.size or image.save_jpg(h.out.path_join(key+".jpg"),.96)!=OK:
		why = "Capture "+key
	print("GATE PICTURE ",key," ",image.get_size())

func value(i: int,k: String) -> float:
	if field==null:
		return 0.
	return field.timings.get("solar-%d-"%i+k,-1.)

func hud(h,i: int) -> void:
	if not h.candidate:
		h.hud.text = "Western • "+side+"    frame %.2f ms    /    %d"%[rows[i].frame_ms,i+1]
		return
	var j := i
	while j>=0 and value(j,"total")<0.:
		j -= 1
	if j<0:
		return
	var last := j
	while last>=0 and not rows[last].hit:
		last -= 1
	var update := "waiting"
	if last>=0:
		update = "%.2f CPU + %.2f GPU ms"%[rows[last].rebuild_ms+field.gate_cpu.get(last,0.),value(last,"upload")]
	h.hud.text = ("Lighting 09 • "+side+"   %d   frame %.2f ms   pass %.2f ms\n"%[j,rows[j].frame_ms,value(j,"total")]
		+"Probes %.2f   trace %.2f   extract %.2f   resolve %.2f ms\n"%[maxf(0.,value(j,"probes")),value(j,"trace"),value(j,"extract"),value(j,"resolve")]
		+"Last board update   "+update)

func measure(h,attrs) -> void:
	var n := path_length+interval*2
	await h.physics_frame
	var start_frames: int = field.frames if field else 0
	var exposure: Array = h.run_data.exposure
	var then := Time.get_ticks_usec()
	for i in n:
		var hit := i==path_length or i==path_length+interval
		var phase := "intact" if i<path_length else ("siding" if i<path_length+interval else "lining")
		pose(h,minf(1.,float(i)/(path_length-1)))
		var wanted: Transform3D = h.cam.global_transform
		var rebuild := 0.
		var break_ms := 0.
		if field:
			RenderingServer.call_on_render_thread(field.collect)
			field.gate_index = i
		if hit:
			var tick := Time.get_ticks_usec()
			if not shot_api.shot(h,i==path_length):
				why = "Unexpected shot"
				return
			break_ms = (Time.get_ticks_usec()-tick)*.001
			if field:
				tick = Time.get_ticks_usec()
				var next = build(h)
				if next.error!="":
					why = next.error
					return
				field.gate_update = next
				rebuild = (Time.get_ticks_usec()-tick)*.001
			print("GATE HIT ",phase," ",i," stamp ",rebuild)
		await RenderingServer.frame_post_draw
		if h.cam.has_node("LightFinish")!=h.run_data.finish:
			why = "Finish changed"
			return
		if not h.cam.global_transform.is_equal_approx(wanted) or h.vp.get_camera_3d()!=h.cam or not h.rl.active:
			why = "Camera or RoomLight drift"
			return
		if h.env.tonemap_exposure!=exposure[0] or (attrs and attrs.exposure_multiplier!=exposure[1]):
			why = "Exposure drift"
			return
		if field and (field.error!="" or field.frames!=start_frames+i+1):
			why = "Missing solve "+field.error
			return
		if field:
			RenderingServer.call_on_render_thread(field.collect)
		await h.physics_frame
		var now := Time.get_ticks_usec()
		rows.append({"i":i,"phase":phase,"hit":hit,"frame_ms":(now-then)*.001,"break_ms":break_ms,"rebuild_ms":rebuild})
		then = now
		hud(h,i)
	if field:
		field.gate_index = -1
	await draw(h,10)
	for row in rows:
		var i: int = row.i
		var active_probe: bool = field!=null and row.phase!="intact" and (i-path_length)%interval<8
		if field and (field.gate_probes.has(i)!=active_probe or field.gate_cpu.has(i)!=row.hit):
			why = "Wrong update sequence"
			return
		for k in ["total","trace","extract","resolve","probes","upload"]:
			var active: bool = (active_probe if k=="probes" else (row.hit if k=="upload" else true))
			var ms := value(i,k) if active else 0.
			if ms<0. or (field and active and ms==0. and k!="upload"):
				why = "Missing GPU interval %s %d (%d timestamps)"%[k,i,field.timings.size()]
				print("GATE CLOCK ",field.timings.keys().filter(func(k): return k.ends_with("-total")))
				return
			row[k+"_gpu_ms"] = ms
		row["upload_cpu_ms"] = field.gate_cpu.get(i,0.) if field else 0.
		row["lighting_ms"] = row.total_gpu_ms+row.rebuild_ms+row.upload_cpu_ms
		if row.hit:
			shots.append({"i":i,"id":shot_api.OUTER if i==path_length else shot_api.INNER})
	var missing := {}
	for m in h.b.get_members():
		if not m.broken:
			missing[String(m.member_id)] = true
	if missing.has(shot_api.OUTER) or missing.has(shot_api.INNER) or shots.size()!=2:
		why = "Wall failed to open"

func run(h,attrs) -> void:
	if h.check:
		path_length = 16
		interval = 12
	side = "lamplight" if h.night else "day"
	daylight = h.base.path_join("../daylight").simplify_path()
	program = h.script_at("../daylight/field.gd")
	shot_api = h.script_at("../sun/study.gd").new()
	if program==null or shot_api==null:
		h.finish("Missing shaders or shot fixture")
		return
	old = h.cam.compositor
	if h.candidate:
		field = build(h)
		if field.error!="":
			h.finish(field.error)
			return
		live = Compositor.new()
		var effects: Array[CompositorEffect] = []
		if old:
			effects.assign(old.compositor_effects)
		effects.append(field)
		live.compositor_effects = effects
		h.cam.compositor = live
	h.hud.text = "Occidental    /    "+side+"    /    warming up"
	h.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await snapshot(h,"bar",.5)
	await snapshot(h,"wall",1.)
	pose(h,0.)
	await draw(h,14)
	if why=="":
		await measure(h,attrs)
	if why=="":
		await snapshot(h,"open",1.)
		await snapshot(h,"return",.5)
	if field:
		h.cam.compositor = old
		await draw(h,4)
		RenderingServer.call_on_render_thread(field.release)
		await draw(h,3)
		live.compositor_effects = []
		live = null
		field = null
	h.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if why=="":
		h.run_data["frames"] = rows
		h.run_data["shots"] = shots
		h.run_data["poses"] = poses
		FileAccess.open(h.out.path_join("run.json"),FileAccess.WRITE).store_string(JSON.stringify(h.run_data))
	# Let Western's workers drain before disposing the test scene. Give RD
	# delayed frees actual frames while the device and viewport still exist.
	var shutdown = load("res://src/main/game_quit.gd")
	h.paused = true
	for wait in 180:
		if shutdown.in_flight(h).is_empty():
			break
		await h.process_frame
	if shutdown.in_flight(h).is_empty():
		# Drop the 3D render buffers while the rendering device can still
		# reclaim their attachments. This happens after all timed rows.
		h.vp.disable_3d = true
		h.vp.size = Vector2i(64,64)
		h.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await draw(h,5)
		h.main.queue_free()
		await draw(h,12)
	h.finish(why)
