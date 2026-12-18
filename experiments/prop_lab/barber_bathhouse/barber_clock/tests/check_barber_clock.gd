extends SceneTree
var held=[]
var passed=0
var failed=0
var world
var day
var kit
var bus
var output
var stage
func _initialize():
 call_deferred("inspect")
func check(ok,label):
 if ok:
  passed+=1
  print("PASS ",label)
 else:
  failed+=1
  print("FAIL ",label)
func hang(x):
 var prop=kit.spawn(&"barber_clock")
 prop.position=Vector3(x,1.865,0)
 world.add_child(prop)
 return prop
func inspect():
 var args=OS.get_cmdline_user_args()
 output=args[0]
 if args.has("mount"):
  check(ProjectSettings.load_resource_pack(output.path_join("mounted.zip"),false),"Isolated project overlay")
  var walnut="res://assets/textures/walnut.png"
  var source=Image.load_from_file(ProjectSettings.globalize_path(walnut))
  source.generate_mipmaps()
  var tex=ImageTexture.create_from_image(source)
  tex.take_over_path(walnut)
  held.append(tex)
 bus=root.get_node("Events")
 kit=load("res://src/props/prop_kit.gd")
 check(kit.has(&"barber_clock"),"New kit ID available")
 check(kit.definition(&"wall_clock").clock.model=="wall_clock","Saloon ID preserved")
 for tail in [".glb","_albedo.png","_orm.png"]:
  var path="res://assets/props/models/barber_clock"+tail
  var resource=load(path)
  check(resource!=null,"Imported "+tail)
  if resource==null:
   quit(3)
   return
  held.append(resource)
 world=Node3D.new()
 root.add_child(world)
 day=load("res://src/world/day_cycle.gd").new()
 world.add_child(day)
 day.held=true
 day.set_time(10.15)
 var wall=StaticBody3D.new()
 wall.collision_layer=1
 wall.position=Vector3(0,1.5,-.045)
 var box=CollisionShape3D.new()
 box.shape=BoxShape3D.new()
 box.shape.size=Vector3(6,3,.09)
 wall.add_child(box)
 world.add_child(wall)
 var prop=hang(0)
 var other=hang(1.36)
 var third=hang(-1.36)
 for i in 12:await physics_frame
 var clock=prop.get_node("WallClock")
 var c2=other.get_node("WallClock")
 var c3=third.get_node("WallClock")
 check(prop.hung() and not prop.loose and not clock.is_stopped,"Two nails support clock")
 check(prop.member_count()==11,"Eleven structural members including both panes")
 check(clock.get_script().resource_path=="res://src/props/wall_clock.gd","Stock WallClock script")
 check(clock.get_node("Pendulum").get_child_count()==4 and clock.get_node("Minute").get_child_count()==2,"Moving parts assembled")
 for n in ["Hour","Minute","Seconds","Pendulum"]:
  var m=clock.get_node(n).get_child(0)
  check(m.mesh!=null and m.material_override.albedo_texture!=null and m.material_override.roughness_texture!=null,n+" mesh and PBR")
 var fallen=prop.settle()
 print("SETTLE ",fallen)
 check(fallen.is_empty(),"Intact kit remains assembled under load")
 for h in [0.0,3.25,10.15,14.6,21.75]:
  day.set_time(h)
  clock.update_now()
  var angles=clock.shown_angles()
  check(abs(angle_difference(deg_to_rad(angles.x),deg_to_rad(h*30)))<.001 and abs(angle_difference(deg_to_rad(angles.y),deg_to_rad(h*360)))<.001,"DayCycle "+str(h))
 clock.swing_time=.277
 clock.update_now()
 check(abs(clock.get_node("Pendulum").rotation_degrees.z-4.2)<.01,"Pendulum amplitude")
 clock.swing_time=.554
 clock.update_now()
 check(abs(clock.get_node("Seconds").rotation_degrees.z+3.318)<.02,"Seconds advance on beat")
 check(clock.spec.tick.hear_within==6 and clock.spec.tick.volume_db==-8,"Local tick settings")
 var tick=load("res://src/audio/synth_sounds.gd").get_sound(&"clock_tick")
 check(tick!=null and tick.get_length()>0,"Game clock tick available")
 if args.has("mount"):tick.save_to_wav(output.path_join("clock_tick.wav"))
 day.set_time(10.15)
 if args.has("render"):await render(prop,clock,args.has("film"))
 day.set_time(14.6)
 bus.bullet_hit.emit({"position":prop.to_global(Vector3(0,-.19,.094)),"collider":null})
 check(not clock.is_stopped,"Lower pane hit misses works")
 for pane in ["glass_lower","glass_face"]:
  var glass=prop.get_member(StringName(str(prop.structure_id)+"/"+pane))
  prop.break_member(glass)
  check(glass.broken and not clock.is_stopped,pane+" shatters independently")
 bus.bullet_hit.emit({"position":prop.to_global(Vector3(0,.085725,.052)),"collider":null})
 day.set_time(18)
 clock.update_now()
 check(clock.is_stopped and abs(clock.stopped_hour-14.6)<.001 and abs(clock.shown_angles().y-216)<.1 and clock.pendulum_angle()==0.0,"Works hit freezes 14:36")
 check(not c2.is_stopped and not c3.is_stopped,"Nearby clocks unaffected")
 other.break_member(other.get_member(StringName(str(other.structure_id)+"/dial_board")))
 for i in 4:await physics_frame
 check(c2.is_stopped and not c2.get_node("Hour").visible,"Broken dial board removes hands")
 third.go_loose()
 for i in 3:await physics_frame
 check(c3.is_stopped and abs(c3.stopped_hour-18)<.01,"Fall stops clock")
 print("RESULT ",passed," passed ",failed," failed")
 quit(1 if failed else 0)
func render(prop,clock,film):
 var env=Environment.new()
 env.background_mode=Environment.BG_SKY
 var sky=Sky.new()
 sky.sky_material=ProceduralSkyMaterial.new()
 env.sky=sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("efe5d9")
 env.ambient_light_energy=.34
 var we=WorldEnvironment.new()
 we.environment=env
 world.add_child(we)
 var lamp=DirectionalLight3D.new()
 lamp.rotation_degrees=Vector3(-38,-35,0)
 lamp.light_energy=.74
 lamp.light_color=Color("ffe3bd")
 lamp.shadow_enabled=true
 lamp.directional_shadow_max_distance=4
 lamp.shadow_bias=.07
 world.add_child(lamp)
 for i in range(-8,9):
  var wall=MeshInstance3D.new()
  wall.mesh=BoxMesh.new()
  wall.mesh.size=Vector3(.144,3,.05)
  wall.position=Vector3(i*.146+.03,1.5,-.025)
  var paint=StandardMaterial3D.new()
  paint.albedo_color=Color(["889881","899784","879882"][abs(i)%3])
  wall.material_override=paint
  world.add_child(wall)
 stage=SubViewport.new()
 stage.size=Vector2i(912,1140)
 stage.msaa_3d=Viewport.MSAA_4X
 stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(stage)
 var cam=Camera3D.new()
 stage.add_child(cam)
 cam.current=true
 cam.position=prop.position+Vector3(.105,-.11,.887)
 cam.look_at(prop.position+Vector3(0,0,.05))
 cam.fov=45
 clock.set_physics_process(false)
 clock.set_process(false)
 clock.swing_time=23.5
 clock.update_now()
 for i in 5:await process_frame
 await RenderingServer.frame_post_draw
 stage.get_texture().get_image().save_png(output.path_join("running.png"))
 if not film:return
 stage.size=Vector2i(720,900)
 for i in 144:
  var t=i/24.0
  clock.swing_time=23.5+t
  day.set_time(10.15+t/3600)
  clock.update_now()
  await RenderingServer.frame_post_draw
  stage.get_texture().get_image().save_jpg(output.path_join("film/%03d.jpg"%i),.958)
