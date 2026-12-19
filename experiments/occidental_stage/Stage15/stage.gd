extends Node3D

const Cast=preload("cast.gd")
const Sheet=preload("sheet.gd")
const Contact=preload("contact.gd")
const LAST=300
var doctor=Cast.new()
var patient=Cast.new()
var sheet
var camera=Camera3D.new()
var frame=0
var clock_time=0.
var paused=false
var detail=false
var manual=false
var slow=false
var zoom=1.
var orbit=.28
var pitch=.46
var testing=false
var frozen_ticks=0
var frozen_uploads=0
var held_frames=0
var unchanged=true
var args=[]
var folder
var state_label

func _ready():
	args=OS.get_cmdline_user_args()
	testing="test" in args
	detail="detail" in args
	folder=ProjectSettings.globalize_path("res://assets")
	if not FileAccess.file_exists(folder+"/people/doctor_s2_talking.glb"):
		folder=ProjectSettings.globalize_path("res://../Kett04Game/assets")
	add_child(patient)
	add_child(doctor)
	if not patient.load_actor(folder,"sean_s3_talking") or not doctor.load_actor(folder,"doctor_s2_talking"):
		push_error("Missing Western actors")
		get_tree().quit(1)
		return
	patient.lay_out()
	add_child(camera)
	camera.current=true
	if DisplayServer.get_name()!="headless":
		var room=load("res://room.gd").new()
		add_child(room)
		room.build(folder,camera)
	start()
	if testing or "sample" in args or "film" in args:
		set_process(false)
		call_deferred("capture")

func start():
	if is_instance_valid(sheet):
		sheet.free()
		# Recreate the hand rig with its original imported local transforms.
		doctor.free()
		doctor=Cast.new()
		add_child(doctor)
		if not doctor.load_actor(folder,"doctor_s2_talking"):
			get_tree().quit(1)
			return
	var field=Contact.new()
	field.prepare(patient)
	sheet=Sheet.new()
	add_child(sheet)
	sheet.prepare(field)
	print("GRIPS ",sheet.grips)
	frame=0
	clock_time=0.
	paused=false
	frozen_ticks=0
	frozen_uploads=0
	held_frames=0
	unchanged=true
	pose(0)

func pose(i):
	var t=i/30.
	var pins=doctor.perform(t,sheet.grips)
	if testing:doctor.check_rail(i)
	if sheet.state!=Sheet.State.STATIC:
		sheet.advance(t,pins,testing)
		if sheet.state==Sheet.State.STATIC:
			frozen_ticks=sheet.ticks
			frozen_uploads=sheet.uploads
	elif testing:
		held_frames+=1
		unchanged=unchanged and sheet.ticks==frozen_ticks and sheet.uploads==frozen_uploads and sheet.mesh==sheet.frozen_mesh and sheet.pos.is_empty() and sheet.prev.is_empty() and sheet.support.is_empty() and sheet.surface==null
	view(t)
	if testing and i%15==0:
		print("STEP ",i," ",sheet.state," max mm ",snappedf(sheet.last_motion*1000.,.001)," quiet ",sheet.quiet," hand ",pins[0]," far ",pins[1]," middle ",sheet.pos[64*45+22] if not sheet.pos.is_empty() else Vector3.ZERO)

func view(t):
	var u=smoothstep(0.,9.88,t)
	var aim=Vector3(.042+.19*sin(u*PI),1.079+.014*sin(t*.57),0.)
	var angle=-.46+.75*u
	var rise=.267+.133*u
	var distance=3.65-.24*sin(u*PI)
	if detail:
		var pan=smoothstep(1.8,5.22,t)
		aim=Vector3(.432+.209*pan,1.193+.103*sin(pan*PI),0.)
		angle=-.47+.615*u
		distance=2.05+.18*u
		rise=.54+.18*u
	if manual:
		angle=orbit
		distance=3.04*zoom
		rise=pitch
		aim=Vector3(.15,1.02,0.)
	camera.fov=34.
	camera.position=aim+distance*Vector3(sin(angle)*cos(rise),sin(rise),cos(angle)*cos(rise))
	camera.look_at(aim)
	if state_label:
		state_label.text="%s    /    %03d cloth steps"%[["READY","HELD","SETTLING","STATIC"][sheet.state],sheet.ticks]

func capture():
	var sample="sample" in args
	var film="film" in args
	var dir="work" if sample else "take"
	if sample or film:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://"+dir))
	for i in range(LAST+1):
		if i!=0:pose(i)
		if film or (sample and i in [0,24,30,36,47,56,69,81,95,105,116,132,150,158,163,168,175,180,185,190,213,260]):
			await RenderingServer.frame_post_draw
			var path="res://%s/%s%04d.jpg"%[dir,"d" if detail else "s",i]
			if get_viewport().get_texture().get_image().save_jpg(path,.96)!=OK:
				get_tree().quit(1)
				return
	print("ELBOW max step mm ",doctor.elbow_delta*1000.," frame ",doctor.elbow_frame)
	print("RAIL clearance mm ",doctor.rail_gap*1000.," frame ",doctor.closest_frame," part ",doctor.closest_part)
	print("COVERAGE ",sheet.audit)
	print("REACH ",doctor.worst_reach," bone ",doctor.bone_error," grip ",sheet.pin_error," face lift ",sheet.lift_clear," samples ",sheet.sample_clear)
	print("STATIC at ",sheet.sleep_time," ticks ",sheet.ticks," uploads ",sheet.uploads," held frames ",held_frames," same mesh and zero new steps ",unchanged)
	var ok=sheet.state==Sheet.State.STATIC and unchanged and held_frames>=30 and doctor.worst_reach<.007 and doctor.bone_error<.0001 and sheet.pin_error<.001 and sheet.sample_clear>=3 and sheet.lift_clear>.025
	if testing:ok=ok and doctor.rail_gap>0. and sheet.audit.get("tested",0)>0 and sheet.audit.get("covered",-1)==sheet.audit.get("tested",0)
	if testing:print("PASS" if ok else "FAIL")
	get_tree().quit(1 if testing and not ok else 0)

func _process(delta):
	if paused or frame>=LAST:return
	clock_time+=minf(.09,delta)*(.37 if slow else 1.)
	while frame<LAST and (frame+1)*Sheet.DT<=clock_time:
		frame+=1
		pose(frame)
	if frame>=LAST:set_process(false)

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:get_tree().quit()
			KEY_SPACE:paused=not paused
			KEY_S:slow=not slow
			KEY_R:
				start()
				set_process(true)
			KEY_RIGHT:
				paused=true
				if frame<LAST:
					frame+=1
					clock_time=frame*Sheet.DT
					pose(frame)
			KEY_C:
				detail=not detail
				manual=false
				view(frame*Sheet.DT)
			KEY_I:
				if not state_label:
					state_label=Label.new()
					add_child(state_label)
					state_label.position=Vector2(27,22)
					state_label.add_theme_font_size_override("font_size",19)
					state_label.add_theme_constant_override("outline_size",6)
					view(frame*Sheet.DT)
				else:state_label.visible=not state_label.visible
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		manual=true
		orbit-=event.relative.x*.007
		pitch=clampf(pitch+event.relative.y*.006,-.2,1.52)
		view(frame*Sheet.DT)
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		manual=true
		zoom=clampf(zoom*(.9 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.11),.27,1.63)
		view(frame*Sheet.DT)
