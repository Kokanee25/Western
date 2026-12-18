extends "res://shop.gd"

# Geometry is in the intact sign's coordinate frame. Each new body has its
# own centre of mass, so the group can inherit any pose and angular velocity.
var live:Node3D
var upright:RigidBody3D
var ball:RigidBody3D
var log_body:RigidBody3D
var marks=PackedVector3Array()
var mode=0
var tick=0
var sequence=true
var broken=false
var impact_tick=-1000
var flash:OmniLight3D
var shake=0.
var sound_count=0
var last_clack=-100
var frames=0
var slow=false
var completed=false
const UP=Vector3.UP
const ZERO=Vector3.ZERO
const TIMES=[396,624,600]
const CENTRE=Vector3(0,.87,0)

func _ready():
 capture="--film" in OS.get_cmdline_user_args()
 rng.seed=9307
 load_art()
 build_set()
 start(0)

func start(index):
 if live:
  remove_child(live)
  live.queue_free()
 live=Node3D.new()
 add_child(live)
 mode=index
 rng.seed=437+mode
 tick=0
 sound_count=0
 last_clack=-100
 impact_tick=-1000
 broken=false
 shake=0
 completed=false
 flash=OmniLight3D.new()
 flash.light_color=Color("ffbb64")
 flash.omni_range=1.8
 flash.light_energy=0
 live.add_child(flash)
 marks.clear()
 marks.resize(6)
 wound.set_shader_parameter("marks",marks)
 tag.text="SALT CREEK    /    BARBER POLE     0"+str(mode+1)
 caption.text=["Bullet strikes","Side impact","Full break"][mode]
 upright=body("Sign",27,CENTRE,Transform3D.IDENTITY,ZERO,ZERO)
 upright.freeze=true
 for key in ["base","pole","ball"]:
  var part=draw_mesh(upright,geo[key],-CENTRE)
  if key=="pole":part.material_override=wound
 shape(upright,Vector3(0,.249,0)-CENTRE,Vector3(.455,.498,.455))
 shape(upright,Vector3(0,1.20,0)-CENTRE,Vector3(.153,1.40,.153),1)
 shape(upright,Vector3(0,2.021,0)-CENTRE,Vector3(.226,0,0),2)
 view()
 print("START ",mode," ",frames)

func body(key,mass_kg,offset,pose,lin,spin):
 var b=RigidBody3D.new()
 b.name=key
 b.mass=mass_kg
 b.transform=Transform3D(pose.basis,pose*offset)
 b.linear_velocity=lin
 b.angular_velocity=spin
 b.continuous_cd=true
 b.physics_material_override=PhysicsMaterial.new()
 b.physics_material_override.friction=.57
 b.physics_material_override.bounce=.18
 live.add_child(b)
 return b

func shape(b,offset,size,type=0,angle=0.):
 var cs=CollisionShape3D.new()
 var s
 if type==1:
  s=CylinderShape3D.new()
  s.height=size.y
  s.radius=size.x*.5
 elif type==2:
  s=SphereShape3D.new()
  s.radius=size.x*.5
 else:
  s=BoxShape3D.new()
  s.size=size
 cs.shape=s
 cs.position=offset
 cs.rotation.y=angle
 b.add_child(cs)

func contact(other,b):
 if tick-last_clack<4 or sound_count>20 or tick-impact_tick<5:return
 if other.name!="Boardwalk" and tick-impact_tick<14:return
 if b.linear_velocity.length()+.2*b.angular_velocity.length()<.44:return
 last_clack=tick
 sound_count+=1
 play_fx("thump" if b.mass>1.0 else "chip",maxf(-23,-6.-sound_count*.93),rng.randf_range(.84,1.28))

func part(key,off,pose,lin,spin,m):
 var b=body(key,m,off,pose,lin,spin)
 draw_mesh(b,geo[key],-off)
 b.contact_monitor=true
 b.max_contacts_reported=3
 b.body_entered.connect(contact.bind(b))
 return b

func fibre_mesh(size):
 # Shaved slivers with two unequal ragged ends.
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 st.set_smooth_group(-1)
 var v=[Vector3(-.5,-.22,-.23),Vector3(-.32,-.12,.36),Vector3(.5,-.09,.19),Vector3(.38,-.15,-.33),Vector3(.26,.58,-.14),Vector3(-.31,-.47,.22)]
 for j in 4:
  for k in [j,4,(j+1)%4,(j+1)%4,5,j]:
   st.set_uv(Vector2(.45+v[k].x*.14,.5+v[k].y*.12))
   st.add_vertex(v[k]*size)
 st.generate_normals()
 return st.commit()

func splinters(at,vel,count,scale_factor):
 for i in count:
  var w=rng.randf_range(.003,.012)*scale_factor
  var size=Vector3(w,w*rng.randf_range(3,10),w*.64)
  var p=at+Vector3(rng.randf_range(-.025,.025),rng.randf_range(-.047,.047),rng.randf_range(0,.045))
  var fly=vel+Vector3(rng.randf_range(-1.9,1.9),rng.randf_range(-.3,2.2),rng.randf_range(-.4,1.8))
  var chip=body("Fibre",.007,p,Transform3D.IDENTITY,fly,Vector3(rng.randf_range(-20,20),0,rng.randf_range(-24,24)))
  chip.collision_layer=0
  chip.collision_mask=1
  chip.linear_damp=1.2
  chip.rotation=Vector3(rng.randf_range(-.5,.5),0,rng.randf_range(-.6,.6))
  var mesh=fibre_mesh(size)
  var obj=draw_mesh(chip,mesh,ZERO)
  obj.material_override=pine
  if i%4==0:obj.material_override=mat("983831" if i%8 else "ceba94")
  shape(chip,ZERO,Vector3(maxf(w,.009),size.y,maxf(.008,w*.64)))

func shoot(at):
 marks.remove_at(0)
 marks.push_back(at)
 wound.set_shader_parameter("marks",marks)
 flash.position=at+Vector3(-.16,0,.25)
 flash.light_energy=1.55
 shake=.023
 play_fx("shot",-5,rng.randf_range(.9,1.04))
 play_fx("chip",-9)
 splinters(at+Vector3(0,0,.02),Vector3(.35,.2,.36),20,.55)
 print("STRIKE ",tick," ",at)

func topple():
 upright.freeze=false
 upright.apply_impulse(Vector3(36,1.5,-2),Vector3(0,.62,0))
 play_fx("thump",-2,.78)
 shake=.037

func snap():
 broken=true
 impact_tick=tick
 var pose=upright.transform*Transform3D(Basis.IDENTITY,-CENTRE)
 var omega=upright.angular_velocity
 var lin=upright.linear_velocity
 var lower=Vector3(0,.29,0)
 var upper=Vector3(0,1.269,0)
 var finial=Vector3(0,2.021,0)
 var base=part("base",lower,pose,lin+omega.cross(pose.basis*(lower-CENTRE)),omega,12)
 draw_mesh(base,geo.heel,-lower)
 shape(base,Vector3(0,.249,0)-lower,Vector3(.456,.498,.456))
 shape(base,Vector3(0,.55,0)-lower,Vector3(.17,.102,.17),1)
 var forward=pose.basis.y
 log_body=part("log",upper,pose,lin+omega.cross(pose.basis*(upper-CENTRE))+forward*.58+Vector3(0,0,.38),omega,12.3)
 shape(log_body,ZERO,Vector3(.17,1.276,.17),1)
 log_body.angular_damp=1.5
 log_body.linear_damp=.72
 ball=part("ball",finial,pose,lin+omega.cross(pose.basis*(finial-CENTRE))+forward*1.25+Vector3(0,0,-.28),omega,2.7)
 free_ball()
 splinters(pose*Vector3(0,.613,0),Vector3(.58,.83,.13),24,1.21)
 play_fx("crack",-2,.95)
 play_fx("thump",-1,.77)
 shake=.054
 upright.queue_free()
 print("SNAP ",tick," ball ",ball.position," velocity ",ball.linear_velocity," lower ",base.position)

func free_ball():
 shape(ball,ZERO,Vector3(.226,0,0),2)
 ball.physics_material_override.bounce=.42
 ball.angular_damp=.93
 ball.linear_damp=.46

func burst():
 broken=true
 impact_tick=tick
 upright.queue_free()
 var pose=Transform3D.IDENTITY
 var sole=part("sole",Vector3(0,.0375,0),pose,Vector3(.14,.04,0),ZERO,3.3)
 shape(sole,ZERO,Vector3(.452,.075,.452))
 var lid=part("lid",Vector3(0,.476,0),pose,Vector3(-1.33,1.24,.18),Vector3(.6,.58,3.3),3.6)
 draw_mesh(lid,geo.heel,Vector3(0,-.476,0))
 shape(lid,Vector3(0,-.014,0),Vector3(.455,.07,.455))
 shape(lid,Vector3(0,.078,0),Vector3(.174,.105,.174),1)
 for i in 12:
  var yaw=floori(i/3.)*PI*.5
  var normal=Vector3(sin(yaw),0,cos(yaw))
  var tangent=Vector3(cos(yaw),0,-sin(yaw))
  var off=normal*.1805+tangent*(i%3-1)*.125+UP*.251
  var vel=normal*rng.randf_range(.9,2.35)+tangent*(i%3-1)*.52+UP*rng.randf_range(.46,1.36)
  var spin=tangent*rng.randf_range(3.,9.)+UP*rng.randf_range(-3,3)
  var board=part("board"+str(i),off,pose,vel,spin,.51)
  shape(board,ZERO,Vector3(.116,.348,.024),0,yaw)
 for i in 4:
  var yaw=[-2.43,-.96,.69,2.36][i]
  var radial=Vector3(sin(yaw),0,cos(yaw))
  var off=UP*1.264+radial*.047
  var vel=radial*[1.37,1.12,1.52,2.05][i]+Vector3(.4,.62+i*.22,0)
  var spin=Vector3(radial.z*4.9,rng.randf_range(-4.5,4.5),-radial.x*4.9)
  var shard=part("log"+str(i),off,pose,vel,spin,2.81)
  shape(shard,ZERO,Vector3(.068,1.244,.058),0,yaw)
  if i==2:log_body=shard
 ball=part("ball",Vector3(0,2.021,0),pose,Vector3(1.94,1.82,-.28),Vector3(-1,2,-11),2.7)
 free_ball()
 splinters(Vector3(0,.624,.08),Vector3(.1,1.05,0),43,1.47)
 splinters(Vector3(0,1.32,.06),Vector3(.45,1.05,0),30,.94)
 shake=.077
 play_fx("thump",-2,.68)
 play_fx("crack",-2,.74)
 print("BURST ",tick," bodies ",live.get_child_count())

func view():
 var t=tick/120.
 var target=Vector3(0,1.06,0)
 var eye=Vector3(1.1,1.50,3.42)
 cam.fov=40
 if mode==0:
  var a=smoothstep(.10,1.05,t)
  target=target.lerp(Vector3(0,1.34,0),a)
  eye=eye.lerp(Vector3(.24-.13*t,1.45,1.04),a)
 elif mode==1:
  var a=smoothstep(.66,1.94,t)
  var drift=clampf(t-1.5,0,3.7)*.19
  target=Vector3(lerpf(.44,1.73,a)+drift,lerpf(1.05,.26,a),.3*a)
  eye=Vector3(1.03+drift,lerpf(1.39,1.77,a),lerpf(3.89,3.76,a))
 elif mode==2:
  var a=smoothstep(.64,2.23,t)
  var orbit=clampf(t-2.,0,3.)
  target=Vector3(.24*a,lerpf(1.07,.31,a),0)
  eye=Vector3(1.18-.62*orbit,lerpf(1.63,2.76,a),lerpf(3.68,3.36,a))
 if shake>.0001:
  eye+=shake*Vector3(sin(tick*1.61),cos(tick*1.37),sin(tick*1.93))
 cam.position=eye
 cam.look_at(target,UP)
 if capture:
  footer.text=""
 else:
  footer.text="1   Shoot       2   Knock over       3   Break apart       R   Reset       Space   Replay all       S   Slow motion"+("    •    ½ speed" if slow else "")

func _physics_process(_delta):
 if completed:return
 tick+=1
 frames+=1
 if capture and mode>0:
  if tick==(132 if mode==1 else 104):
   Engine.physics_ticks_per_second=60
   Engine.time_scale=.5
   caption.text+= "   /   ½×"
  if tick==(236 if mode==1 else 248):
   Engine.physics_ticks_per_second=120
   Engine.time_scale=1.
   caption.text=["","Side impact","Full break"][mode]
 shake*=.892
 flash.light_energy*=.56
 if mode==0 and sequence:
  if tick==148:shoot(Vector3(-.027,1.405,.07125))
  if tick==226:shoot(Vector3(.029,1.231,.07046))
 if mode==1:
  if tick==103:topple()
  if tick>106 and not broken:
   var y=(upright.transform*Vector3(0,2.021-.87,0)).y
   if y<=.172:snap()
 if mode==2 and tick==112:burst()
 if tick-impact_tick==36 and broken:play_fx("rattle",-10)
 view()
 if tick==TIMES[mode]:
  if mode!=0:
   if not broken:
    push_error("No fracture in test "+str(mode))
   else:
    print("END ",mode," ball ",ball.position," log ",log_body.position)
    for ch in live.get_children():
     if ch is RigidBody3D and ch.mass>.1:
      print("POSE ",ch.name," ",ch.position)
  if sequence:
   if mode<2:start(mode+1)
   else:
    completed=true
    print("PASS ",frames," ticks")
    if capture:get_tree().quit()

func _unhandled_input(event):
 if capture:return
 if event is InputEventKey and event.pressed and not event.echo:
  match event.keycode:
   KEY_1,KEY_2,KEY_3:
    sequence=false
    start(event.keycode-KEY_1)
   KEY_R:
    sequence=false
    start(mode)
   KEY_SPACE:
    sequence=true
    start(0)
   KEY_S:
    slow=not slow
    Engine.physics_ticks_per_second=60 if slow else 120
    Engine.time_scale=.5 if slow else 1.
   KEY_ESCAPE:get_tree().quit()
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and mode==0:
  var origin=cam.project_ray_origin(event.position)
  var ray=cam.project_ray_normal(event.position)
  var u=Vector2(origin.x,origin.z)
  var d=Vector2(ray.x,ray.z)
  var disc=pow(u.dot(d),2)-d.length_squared()*(u.length_squared()-.0762*.0762)
  if disc>=0:
   var point=origin+ray*((-u.dot(d)-sqrt(disc))/d.length_squared())
   if point.y>.756 and point.y<1.73:shoot(point)
