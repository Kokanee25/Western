extends Node3D
const FX=preload("res://effects.gd")

var path:String
var lab:String
var previous:String
var assets:String
var models={}
var cam:Camera3D
var world=Node3D.new()
var frames={}
var order=[]
var current=0
var t=0.0
var heat=1.0
var fog=0.0
var locked=false
var running=true
var client=false
var damper_open=true
var door_open=false
var case_open=true
var fog_mat
var beads=[]
var drips
var water
var vapor=[]
var hairs=[]
var clock
var timer:AudioStreamPlayer3D
var stove_sound:AudioStreamPlayer3D
var fire:OmniLight3D
var damper
var door
var bolt
var prized_tool
var box_lid
var patrons=[]
var owner_index=0
var patron
var cubby:Vector3
var case_shelf:Node3D
var customer_target=Vector3(-.535,.862,.286)
var ember_mat
var repairs=[]
var hud:Label
var mugs
var lastbeat=0
var next_pop=1.24
var scripted=false
var rng=RandomNumberGenerator.new()



func item(key:String, pos:Vector3, yaw=0.0,parent=null):
 if not models.has(key):
  var f=assets.path_join(key+"/"+key+".glb")
  if not FileAccess.file_exists(f):f=previous.path_join(key+"/"+key+".glb")
  var doc=GLTFDocument.new()
  var st=GLTFState.new()
  if doc.append_from_file(f,st)!=OK:
   push_error("Missing "+f)
   get_tree().quit(3)
   return null
  models[key]=doc.generate_scene(st)
 var obj=models[key].duplicate()
 if parent==null:parent=world
 parent.add_child(obj)
 obj.position=pos
 obj.rotation_degrees.y=yaw
 if key in ["bay_rum","hair_oil","hair_tonic","florida_water"]:
  var b=obj.get_node("bottle")
  var mat=b.get_active_material(0).duplicate()
  mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
  mat.albedo_color.a=.81
  mat.cull_mode=BaseMaterial3D.CULL_DISABLED
  b.material_override=mat

 return obj
func part(shape,p,c,parent=null):
 var node=MeshInstance3D.new()
 node.mesh=shape
 if parent==null:parent=world
 parent.add_child(node)
 node.position=p
 if c is Material:node.material_override=c
 else:
  var m=StandardMaterial3D.new()
  m.albedo_color=Color(c)
  m.roughness=.65
  node.material_override=m
 return node
func board(pos,size,c,parent=null):
 var b=BoxMesh.new()
 b.size=size
 return part(b,pos,c,parent)
func ball(pos,size,c,parent=null):
 var b=SphereMesh.new()
 b.radial_segments=10
 b.rings=5
 b.radius=.5
 b.height=1
 var obj=part(b,pos,c,parent)
 obj.scale=size
 return obj
func panel(pos,size,mat,parent=null):
 var plane=QuadMesh.new()
 plane.size=size
 return part(plane,pos,mat,parent)
func view(tag,eye,target,fov):
 frames[tag]=[eye,target,fov]
 order.append(tag)
func paint_wall(x,w):
 board(Vector3(x,1.3,-.045),Vector3(w,3,.066),"41392f")
 for i in range(int(w/.14)+1):
  board(Vector3(x-w*.5+.07+.14*i,1.3,-.015),Vector3(.1385,2.65,.03),["859486","839384","829182","879684"][i%4])
 for h in [.11,.75,2.53]:
  board(Vector3(x,h,.009),Vector3(w,.095,.028),"405343")
  board(Vector3(x,h+.054,.02),Vector3(w,.018,.036),"c1ac86")
 var raw=FileAccess.get_file_as_bytes(previous.path_join("pole_break/timber.bin"))
 var im=Image.new()
 im.load_png_from_buffer(raw)
 im.generate_mipmaps()
 var boards=ImageTexture.create_from_image(im)
 for i in range(int(w/.155)+1):
  var m=StandardMaterial3D.new()
  m.albedo_texture=boards
  m.uv1_scale=Vector3(.48,1.6,1)
  m.uv1_offset=Vector3(fmod(i*.318,1.),0,0)
  m.albedo_color=Color("c7baa0")
  var plank=board(Vector3(x-w*.5+.0775+.155*i,-.018,1.8),Vector3(.153,.036,3.67),m)
 board(Vector3(x,-.042,1.8),Vector3(w,.01,3.68),"231b16")
func lamp(rot:Vector3,power,color,shadow=false):
 var l=DirectionalLight3D.new()
 l.light_energy=power
 l.rotation_degrees=rot
 l.light_color=Color(color)
 l.shadow_enabled=shadow
 l.shadow_bias=.07
 l.shadow_normal_bias=1.32
 l.directional_shadow_max_distance=7
 add_child(l)
func audio_at(p,metal):
 var s=AudioStreamPlayer3D.new()
 s.stream=FX.tick_sound(19,metal)
 s.unit_size=.46 if metal else .27
 s.max_distance=6
 s.volume_db=-7 if metal else -6
 s.position=p
 world.add_child(s)
 return s
func ready_camera():
 var env=Environment.new()
 env.background_mode=Environment.BG_SKY
 var sky=Sky.new()
 var mat=ProceduralSkyMaterial.new()
 mat.sky_top_color=Color("6b8384")
 mat.sky_horizon_color=Color("d2c9b8")
 mat.ground_horizon_color=Color("867767")
 mat.ground_bottom_color=Color("291e17")
 mat.sun_angle_max=0
 sky.sky_material=mat
 env.sky=sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("e2e4dc")
 env.ambient_light_energy=.33
 var we=WorldEnvironment.new()
 we.environment=env
 add_child(we)
 lamp(Vector3(-39,-34,0),.56,"ffe2bb",true)
 lamp(Vector3(-16,58,0),.18,"dbeaff")
 lamp(Vector3(-34,155,0),.25,"ffe8c7")
 cam=Camera3D.new()
 cam.near=.002
 cam.far=26
 add_child(cam)
 cam.current=true
func add_chair():
 var host=item("barber_chair",Vector3(-.7,0,1.65))
 item("chair_fittings",Vector3(.291,.334,-.063),90,host)
 # Head-rest adjustment notches visible on the back of the iron slide.
 for i in range(9):
  board(Vector3(-.013,.919+.006*i,-.41315),Vector3(.018 if i%3==0 else .01,.0015,.001),"b3aa91",host)
 var patch=board(Vector3(.265,.694,-.02),Vector3(.07,.015,.085),"772b2e",host)
 patch.rotation.z=.049
 for i in range(10):
  ball(Vector3(.232,.704,i*.0084-.056),Vector3(.004,.002,.002),"b9976d",host)
 # Visible leather repair sewn over outside of worn arm front.
 board(Vector3(.3229,.7,.010),Vector3(.004,.036,.069),"702d2b",host)
 for i in range(8):
  for ty in [.686,.714]:
   ball(Vector3(.3254,ty,i*.008-.018),Vector3(.0018,.0015,.005),"c29470",host)
 for z in [-.171,-.101]:
  ball(Vector3(.324,.688,z),Vector3(.007,.013,.013),"dfac50",host)
 board(Vector3(.304,.469,-.264),Vector3(.027,.078,.032),"45392c",host)
 ball(Vector3(.321,.463,-.263),Vector3(.018,.041,.041),"b28e5f",host)
 for j in range(7):
  item("hair_sweep",Vector3(-.88+.064*j,.00036,1.86+.025*cos(j*.78)),rng.randf_range(-28,30))
 for j in range(5):
  item("hair_sweep",Vector3(-.471+.034*j,.00022+.00008*j,1.865-.024*j),-27+j*11).scale=Vector3(.74,1.5,1.45)
 for j in range(4):
  item("hair_sweep",Vector3(-.985+.155*j,.0005,1.64+.06*j),90)
 view("The chair",Vector3(.35,1.03,2.96),Vector3(-.7,.53,1.5),43)
 view("Patent and adjuster",Vector3(-.106,.389,1.673),Vector3(-.406,.343,1.58),24)
 view("A mended arm",Vector3(-.12,.817,1.826),Vector3(-.39,.69,1.625),26)
 view("Headrest",Vector3(-.625,1.02,.945),Vector3(-.7,.948,1.23),25)
 view("Between the boards",Vector3(-.19,.35,2.04),Vector3(-.471,.002,1.849),34)
func mug_wear(mug,id):
 var cup=mug.get_node("cup")
 if id=="miner":
  var ar=cup.mesh.surface_get_arrays(0)
  var v:PackedVector3Array=ar[Mesh.ARRAY_VERTEX].duplicate()
  for i in v.size():
   if v[i].y>.081 and v[i].z>.027 and abs(v[i].x-.023)<.004:
    v[i].y-=.004*clamp((v[i].y-.081)/.005,0.,1.)
  ar[Mesh.ARRAY_VERTEX]=v
  var chipped=ArrayMesh.new()
  chipped.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
  chipped.surface_set_material(0,cup.get_active_material(0))
  cup.mesh=chipped
  ball(Vector3(.023,.085,.04),Vector3(.0063,.0032,.0035),"bca883",mug)
 if id=="liveryman":
  var repair=item("cup_staples",Vector3(0,.055,-.082),0,mug)
  repair.rotation.x=.08
  ball(Vector3(.0056,.055,-.082),Vector3(.001,.001,.009),"725a3b",mug)
 for j in 5:
  var a=1.32+j*.25
  ball(Vector3(.041*cos(a),.038+.001*sin(j),.041*sin(a)),Vector3(.009,.0018,.0037),"d3c3a1",mug)
func add_regulars():
 case_shelf=item("mug_case",Vector3(.959,1.509,.002))
 mugs=load("res://regulars.gd").new()
 if mugs.load_set(lab.path_join("barber_regulars"))!=OK:
  push_error("The regulars are missing")
  return
 var pencil=Image.load_from_file(ProjectSettings.globalize_path("res://pencil.png"))
 pencil.generate_mipmaps()
 var tex=ImageTexture.create_from_image(pencil)
 for i in range(17):
  var id=mugs.owners.keys()[i] if i<16 else "rudd"
  var home=mugs.shelf_point(id) if i<16 else Vector3(.207,.127,.118)
  var mug=mugs.make_mug(id) if i<16 else item("rudd_mug",Vector3.ZERO)
  if i<16:world.add_child(mug)
  mug.position=case_shelf.position+home
  if i<16:mug_wear(mug,id)
  mug.rotation.y=rng.randf_range(-.07,.07)
  if id in ["miner","liveryman"]:repairs.append([mug,mug.position,mug.rotation.y])
  if i<16:patrons.append([mug,mug.position,mug.rotation.y,mugs.owners[id].lettering])
  if id=="depot_agent":
   patron=mug
   cubby=mug.position
  if id=="rudd":mug.position.z-=.012
  var mat=StandardMaterial3D.new()
  mat.albedo_texture=tex
  mat.uv1_scale=Vector3(1,1./17.,1)
  mat.uv1_offset=Vector3(0,i/17.,0)
  panel(case_shelf.position+Vector3(home.x,home.y+.092,.0148),Vector2(.099,.022),mat)
 clock=item("barber_clock",Vector3(1.584,1.815,.003))
 timer=audio_at(clock.position,false)
 view("The regulars",Vector3(1.17,1.56,1.37),Vector3(1.1,1.504,.05),51)
 view("Mr Rudd",Vector3(1.06,1.752,.45),Vector3(1.136,1.677,.13),24)
 view("Tuttle's place",Vector3(.98,1.602,.48),Vector3(.888,1.532,.063),26)
 view("The Lark",Vector3(1.8,1.75,.89),Vector3(1.584,1.804,.04),46)
func counter():
 var desk=item("dressing_case",Vector3(0,0,.199))
 var silver=FX.material(FX.MIRROR)
 silver.set_shader_parameter("worn",1.)
 panel(Vector3(0,1.454,.05345),Vector2(.453,1.010),silver)
 var h=.8615
 item("appointment_book",Vector3(-.281,h,.271),-5)
 item("inkpot",Vector3(-.435,h,.23))
 item("dip_pen",Vector3(-.397,h,.287),83)
 item("bath_receipt",Vector3(-.102,h,.309),5)
 item("shave_ticket",Vector3(-.113,h,.247),-10)
 for k in 4:
  item("dime",Vector3(-.112+.025*k,h,.19+.014*cos(k*4)),k*61)
 item("ring_saucer",Vector3(.021,h,.297))
 item("wedding_band",Vector3(.024,h+.0048,.292))
 box_lid=item("velvet_case",Vector3(.305,h,.281))
 var prized=item("presentation_razor",Vector3(.304,h+.022,.293))
 prized_tool=prized
 prized.rotation.x=-PI*.5
 var tool=item("shop_razor",Vector3(.175,h+.0067,.361))
 tool.rotation.x=-PI*.5
 tool.get_node("blade").rotation.z=PI
 item("shears",Vector3(.191,h,.184),-4)
 item("pocket_comb",Vector3(.45,h,.327),19)
 item("cutting_comb",Vector3(.51,h,.22),90)
 item("lather_brush",Vector3(.065,h,.218))
 item("shaving_soap",Vector3(.441,h,.211))
 item("alum_block",Vector3(.009,h,.132),15)
 item("neck_duster",Vector3(-.281,h,.107))
 item("folded_towels",Vector3(-.468,h,.089),0).scale=Vector3(.91,1,.9)
 item("hair_brush",Vector3(-.153,h,.113),-6)
 item("opening_day",Vector3(.162,h,.102),-8)
 item("brass_nail",Vector3(.25,1.368,.101),0)
 item("hair_clipping",Vector3(.26,1.298,.111),-4).rotation.z=.046
 for i in 4:
  var x=-.531+.066*i
  item(["bay_rum","hair_oil","hair_tonic","florida_water"][i],Vector3(x,1.079,.124),i*6-6)
 for i in range(4):
  item(["hair_oil","florida_water","bay_rum","hair_tonic"][i],Vector3(.339+.066*i,1.079,.111),i*5-8)
 # Bottle stain and the area kept pale under a long-stationary razor.
 var film=FX.material("""shader_type spatial;
 render_mode depth_draw_never;
 void fragment(){
 vec2 p=UV-vec2(.5);
 float stain=(1.-smoothstep(.012,.037,abs(length(p)-.378)))*(.63+.24*sin(p.x*30.));
 ALBEDO=vec3(.23,.105,.039);ROUGHNESS=.81;ALPHA=stain*.67;
 }""")
 panel(Vector3(.424,h+.00022,.291),Vector2(.075,.075),film).rotation.x=-PI/2
 var clean=FX.material("""shader_type spatial;
 render_mode depth_draw_never;
 void fragment(){
 vec2 p=UV-vec2(.5);
 float m=1.-smoothstep(.32,.49,length(vec2(max(abs(p.x)-.349,0.)*4.,p.y)));
 ALBEDO=vec3(.95,.914,.82); ALPHA=m*.64;ROUGHNESS=.32;
 }""")
 panel(Vector3(.11,h+.00014,.315),Vector2(.16,.027),clean).rotation.x=-PI/2
 item("hair_sweep",Vector3(.26,h+.00028,.328),9).scale=Vector3(.46,.65,.65)
 view("Cash Bell's counter",Vector3(.036,1.382,1.408),Vector3(0,1.005,.175),39)
 view("Saturday's book",Vector3(-.251,1.272,.493),Vector3(-.270,.881,.248),34)
 view("Forgotten ring",Vector3(.074,.991,.491),Vector3(.023,.871,.282),28)
 view("Opening day",Vector3(.197,1.01,.461),Vector3(.155,.945,.11),32)
 view("The clipping",Vector3(.161,1.3,.548),Vector3(.251,1.28,.093),38)
 view("On the shelf",Vector3(-.318,1.228,.514),Vector3(-.433,1.158,.102),32)
 view("The velvet case",Vector3(.335,1.108,.555),Vector3(.311,.888,.275),28)
 view("A clean shave",Vector3(.217,1.143,.416),Vector3(.197,.88,.219),35)
 view("Silvering",Vector3(.114,1.446,.316),Vector3(.170,1.432,.056),33)
func baths():
 var x=5.
 var tub=item("bath_tub",Vector3(x,0,.51))
 item("copper_rivets",Vector3.ZERO,0,tub)
 item("duckboard",Vector3(x+.14,0,1.08))
 item("bath_notice",Vector3(x-.444,1.454,.002))
 item("river_bather",Vector3(x+.68,1.517,.001))
 var fresh=item("peg_rail",Vector3(x,2.02,.003))
 var maple=fresh.get_node("peg_05")
 var mm=maple.get_active_material(0).duplicate()
 mm.albedo_color=Color(1.69,1.44,1.24)
 mm.roughness=.7
 maple.material_override=mm
 for j in [-1,1]:
  board(Vector3(x+j*1.39,1.085,.071),Vector3(.811,2.17,.058),"65503b")
  for k in 6:board(Vector3(x+j*1.39+(k-2.5)*.133,1.082,.104),Vector3(.131,2.156,.02),["715944","725c47","795f45"][k%3])
  for h in [.16,1.03,2.0]:board(Vector3(x+j*1.39,h,.121),Vector3(.797,.126,.023),"523c2e")
  for side in [-1,1]:board(Vector3(x+j*1.39+.424*side,1.106,.082),Vector3(.055,2.212,.1),"493828")
  board(Vector3(x+j*1.39,2.223,.082),Vector3(.903,.079,.1),"493828")
  item("bath_number_"+("1" if j<0 else "2"),Vector3(x+j*1.39,1.778,.115))
  var lock=item("privacy_bolt",Vector3(x+j*1.39+.372,1.03,.133))
  if j==1:bolt=lock.get_node("slide")
  item("enamel_hook",Vector3(x+j*1.39-.234,1.625,.115))
 item("braces",Vector3(x+1.45,1.33,.116))
 # Side rails and slightly dull mirror in the bath room.
 var m=Vector3(x+.078,1.412,.022)
 board(m,Vector3(.39,.56,.036),"412a1f")
 for s in [-1,1]:
  board(m+Vector3(.177*s,0,.02),Vector3(.026,.54,.016),"704532")
  board(m+Vector3(0,.258*s,.02),Vector3(.368,.028,.016),"67422c")
 fog_mat=FX.material(FX.MIRROR)
 fog_mat.set_shader_parameter("worn",1.)
 panel(m+Vector3(0,0,.021),Vector2(.334,.497),fog_mat)
 # The water and mineral traces follow the rounded rectangular inner liner.
 water=FX.material(FX.WATER)
 var outline=PackedVector2Array()
 for co in [Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2(-1,-1)]:
  var a=co.angle()-PI*.25
  for i in 12:
   outline.append(co*Vector2(.633,.109)+Vector2.from_angle(a+PI*.5*i/11.)*.119)
 var draw=SurfaceTool.new()
 draw.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(outline.size()):
  for pt in [Vector2.ZERO,outline[i],outline[(i+1)%outline.size()]]:
   draw.set_normal(Vector3.UP)
   draw.set_uv(pt/Vector2(1.50,.46)+Vector2(.5,.5))
   draw.add_vertex(Vector3(pt.x,.337,pt.y))
 draw.generate_tangents()
 var surface=part(draw.commit(),Vector3(.012,0,0),water,tub)
 surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 # Broken chalk lines along the inside of the copper.
 for sign_z in [-1,1]:
  for j in range(57):
   if rng.randf()<.17:continue
   ball(Vector3(-.607+j*.022,.366+rng.randf_range(-.001,.001),.2363*sign_z),Vector3(.024,rng.randf_range(.00055,.0025),.0029),"88634b",tub)
 for j in range(24):
  var node=Node3D.new()
  tub.add_child(node)
  var origin=Vector3(rng.randf_range(-.52,.52),.338,rng.randf_range(-.135,.135))
  var curl=rng.randf_range(.26,.95)
  for k in range(5):
   board(Vector3((k-2)*.004,0,.002*curl*pow(k-2,2)),Vector3(.005,.00027,.00047),"2a201a",node).rotation.y=-atan((k-2)*curl)
  hairs.append([node,origin,rng.randf_range(0,6.28)])
 for j in range(9):
  var steam=FX.material(FX.VAPOUR)
  steam.set_shader_parameter("seed",float(j*13))
  var p=panel(Vector3(-.535+.134*j,.67,.124*sin(j)),Vector2(.54,.68),steam,tub)
  p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  vapor.append(steam)
 view("Private bath",Vector3(x-.20,1.73,3.28),Vector3(x,.926,.36),48)
 view("Brass and enamel",Vector3(x+1.16,1.346,1.54),Vector3(x+1.42,1.386,.07),42)
 view("Privacy bolt",Vector3(x+1.656,1.077,.382),Vector3(x+1.759,1.026,.131),26)
 view("Hot water",Vector3(x+.66,1.20,1.49),Vector3(x+.182,.333,.463),34)
 view("Steam on silver",Vector3(x+.198,1.36,1.24),Vector3(x-.088,1.25,.146),54)
 view("Bath rules",Vector3(x-.522,1.419,.623),Vector3(x-.444,1.46,.012),35)
 view("New peg",Vector3(x+.285,1.977,.51),Vector3(x+.105,2.02,.015),23)
 view("Waterline",Vector3(x-.065,.70,.815),Vector3(x,.394,.28),28)
func heating():
 var stove=item("bath_heater",Vector3(9,0,.462))
 stove_sound=audio_at(Vector3(9,.439,.78),true)
 item("heater_badge",Vector3(0,.476,.244),0,stove)
 door=stove.get_node("fire_door")
 damper=item("damper_wheel",Vector3(.133,.003,.028),0,door)
 var ember=StandardMaterial3D.new()
 ember.albedo_color=Color("9e3211")
 ember_mat=ember
 ember.emission_enabled=true
 ember.emission=Color("ff470a")
 for j in range(18):
  ball(Vector3(rng.randf_range(-.099,.099),.259+rng.randf_range(0,.022),.218+rng.randf_range(-.017,.012)),Vector3(.046,rng.randf_range(.022,.042),.035),ember,stove)
 fire=OmniLight3D.new()
 fire.position=Vector3(0,.332,.261)
 fire.light_color=Color("ff7022")
 fire.omni_range=.617
 stove.add_child(fire)
 var tank=item("cold_water_tank",Vector3(10.31,0,.689))
 drips=FX.material(FX.BEADS)
 var skin=CylinderMesh.new()
 skin.top_radius=.501
 skin.bottom_radius=.542
 skin.height=1.19
 skin.cap_top=false
 skin.cap_bottom=false
 skin.radial_segments=56
 var condensation=part(skin,Vector3(0,.599,0),drips,tank)
 condensation.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 view("Heater room",Vector3(9.68,1.36,3.12),Vector3(9.573,.767,.585),40)
 view("Firebox",Vector3(9.316,.462,1.53),Vector3(9,.356,.696),39)
 # A few larger drops catch the key light as they follow the taper.
 var dew=StandardMaterial3D.new()
 dew.albedo_color=Color(.43,.46,.38,.66)
 dew.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 dew.roughness=.085
 dew.metallic=.71
 var dot=StandardMaterial3D.new()
 dot.albedo_color=Color("fbf4de")
 dot.emission_enabled=true
 dot.emission=Color("bdaf8f")
 for i in 62:
  var w=rng.randf_range(.0027,.0055)
  var drop=ball(Vector3.ZERO,Vector3(w,w*1.64,w*.74),dew,tank)
  drop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  ball(Vector3(.14,.205,.282),Vector3(.225,.145,.19),dot,drop).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var a=rng.randf_range(-.53,.914)
  drop.rotation.y=a
  beads.append([drop,a,rng.randf(),rng.randf_range(.018,.073),rng.randf_range(.08,1.02),rng.randf_range(.088,.172)])
 view("Cold tank",Vector3(10.52,.865,1.655),Vector3(10.374,.755,1.186),29)
func pick_owner(index):
 if is_instance_valid(patron):
  patron.position=cubby
  patron.rotation.y=patrons[owner_index][2]
 owner_index=posmod(index,patrons.size())
 patron=patrons[owner_index][0]
 cubby=patrons[owner_index][1]
func select_view(v):
 current=posmod(v,order.size())
 var f=frames[order[current]]
 if not scripted and order[current]=="A cold room":heat=0.
 elif not scripted and order[current]=="Private bath":heat=1.
 for pair in repairs:
  var handle=pair[0].name=="mug_liveryman"
  var showing=order[current]==("Mended handle" if handle else "Chipped rim")
  pair[0].position=customer_target if showing else pair[1]
  pair[0].rotation.y=PI if showing and handle else pair[2]
 cam.position=f[0]
 cam.look_at(f[1])
 cam.fov=f[2]
 if hud:
  hud.text="%02d   %s     |     ← →   views    ↑ ↓   regular    M   mug     B   bolt     C   case     D   damper     F   fire     H   heat     Space   pause     Tab   hide"%[current+1,order[current]]
  hud.text+="\n"+str(patrons[owner_index][3])+("   ·   on marble" if client else "   ·   in cabinet") if order[current] not in ["Mended handle","Chipped rim"] else ""
func _ready():
 rng.seed=1879
 var args=OS.get_cmdline_user_args()
 path=ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir()
 if args.size():path=args[0]
 lab=path.get_base_dir()
 previous=lab.path_join("barber_bathhouse")
 assets=path.path_join("assets")
 add_child(world)
 ready_camera()
 paint_wall(0.,4.5)
 paint_wall(5.,5.)
 paint_wall(9.6,4.2)
 counter()
 add_regulars()
 add_chair()
 baths()
 heating()
 view("Mended handle",Vector3(-.422,.982,.481),Vector3(-.536,.916,.362),25)
 view("Chipped rim",Vector3(-.426,1.026,.428),Vector3(-.522,.939,.322),27)
 view("Shears and soap",Vector3(.37,1.26,.295),Vector3(.263,.874,.177),36)
 view("The vent",Vector3(9.145,.399,1.161),Vector3(9,.341,.699),36)
 view("Floating hair",Vector3(5.164,.665,.784),Vector3(5.053,.338,.52),31)
 view("A cold room",Vector3(5.198,1.36,1.24),Vector3(4.912,1.25,.146),54)
 var ui=CanvasLayer.new()
 add_child(ui)
 hud=Label.new()
 ui.add_child(hud)
 hud.position=Vector2(14,12)
 hud.add_theme_color_override("font_color",Color("fff6dd"))
 hud.add_theme_color_override("font_outline_color",Color("191511"))
 hud.add_theme_constant_override("outline_size",5)
 select_view(0)
 if args.size()>1:
  hud.hide()
  scripted=true
  call_deferred("render",args[1])
func _input(e):
 if scripted or not e is InputEventKey or not e.pressed or e.echo:return
 match e.keycode:
  KEY_RIGHT:select_view(current+1)
  KEY_LEFT:select_view(current-1)
  KEY_UP,KEY_DOWN:
   pick_owner(owner_index+(1 if e.keycode==KEY_DOWN else -1))
   client=true
   select_view(0)
  KEY_M:
   client=not client
   select_view(0 if client else order.find("The regulars"))
  KEY_B:locked=not locked;select_view(order.find("Privacy bolt"))
  KEY_C:case_open=not case_open;select_view(order.find("The velvet case"))
  KEY_D:damper_open=not damper_open;select_view(order.find("Firebox"))
  KEY_F:door_open=not door_open;select_view(order.find("Firebox"))
  KEY_H:heat=1.-heat;select_view(order.find("Steam on silver"))
  KEY_TAB:hud.visible=not hud.visible
  KEY_SPACE:running=not running
  KEY_ESCAPE:get_tree().quit()
func _process(delta):
 if scripted or not running or not is_instance_valid(clock):return
 advance(delta)
func advance(step):
 t+=step
 var seconds=10*3600.+9*60.+t
 clock.get_node("Minute").rotation.z=-TAU*seconds/3600.
 clock.get_node("Hour").rotation.z=-TAU*seconds/43200.
 var beat=floori(t/.553)
 clock.get_node("Seconds").rotation.z=-TAU*beat*.553/60.
 for name in ["PendulumRod","PendulumBob","PendulumSpring","PendulumNut"]:
  clock.get_node(name).rotation.z=deg_to_rad(4.2)*sin(t*TAU/1.106)
 if beat!=lastbeat:
  lastbeat=beat
  timer.pitch_scale=.93 if beat%2 else 1.
  if not scripted:timer.play()
 if t>=next_pop:
  next_pop=t+rng.randf_range(1.3,5.7)
  stove_sound.pitch_scale=rng.randf_range(.65,1.18)
  if heat>.1 and not scripted:stove_sound.play()
 var flow=heat*(1. if damper_open else .34)
 ember_mat.emission_energy_multiplier=flow*(.63+.17*sin(t*6.))
 ember_mat.albedo_color=Color("281f1b").lerp(Color("902307"),flow)
 fire.light_energy=flow*(1.35+.18*sin(t*16.)+.24*sin(t*7.))
 door.rotation.y=move_toward(door.rotation.y,-1.38 if door_open else 0.,step*1.77)
 damper.rotation.z=move_toward(damper.rotation.z,0. if damper_open else PI/6,step*1.36)
 bolt.position.x=move_toward(bolt.position.x,0. if locked else -.024,step*.09)
 for key in ["lid","silk"]:
  var n=box_lid.get_node(key)
  n.rotation.x=move_toward(n.rotation.x,0. if case_open else PI/2.,step*2.36)
 prized_tool.position.y=.8835-.0132*box_lid.get_node("lid").rotation.x/(PI/2.)
 if order[current] not in ["Mended handle","Chipped rim"]:
  patron.position=customer_target if client else cubby
 elif patron.name not in ["mug_miner","mug_liveryman"]:patron.position=cubby
 fog=move_toward(fog,flow,step*.085)
 fog_mat.set_shader_parameter("fog",fog)
 drips.set_shader_parameter("elapsed",t)
 for b in beads:
  var phase=fposmod(b[2]+t*b[3],1.)
  var y=b[4]+b[5]*(1.-phase*phase)
  var r=.5402-.03455*y
  b[0].position=Vector3(r*sin(b[1]),y,r*cos(b[1]))
  b[0].visible=phase>.025 and phase<.978
 water.set_shader_parameter("elapsed",t)
 for s in vapor:
  s.set_shader_parameter("heat",flow)
  s.set_shader_parameter("elapsed",t)
 for h in hairs:
  h[0].position=h[1]+Vector3(.032*sin(t*.28+h[2]),.0001*sin(t*2.),.016*cos(t*.43+h[2]))
  h[0].rotation.y=h[2]+.3*t+.16*sin(t+h[2])
func render(dst):
 advance(1.)
 for i in order.size():
  select_view(i)
  client=order[i] in ["Tuttle's place","Cash Bell's counter"]
  door_open=order[i]=="Firebox"
  if order[i]=="A cold room":
   heat=0.
   advance(15.)
  advance(1.3)
  for j in 3:await get_tree().process_frame
  await RenderingServer.frame_post_draw
  var file="view_%02d.jpg"%i
  var err=get_viewport().get_texture().get_image().save_jpg(dst.path_join(file),.943)
  print("VIEW ",file," ",order[i]," ",err)
 select_view(0)
 heat=1.
 advance(15.)
 client=true
 locked=true
 door_open=true
 damper_open=false
 case_open=false
 advance(2.)
 assert(patron.position.distance_to(customer_target)<.0001 and not patron.position.is_equal_approx(cubby))
 assert(door.rotation.y< -1.3 and damper.rotation.z>.51 and abs(bolt.position.x)<.0001)
 assert(box_lid.get_node("lid").rotation.x>1.56)
 assert(fog>.75 and hairs.size()==24 and vapor.size()==9 and beads.size()==62)
 var first_drop=beads[0][0].position
 var first_curl=hairs[0][0].position
 var first_hand=clock.get_node("Minute").rotation.z
 assert(timer.stream.data.size()>100 and stove_sound.stream.data.size()>100)
 heat=0.
 client=false
 advance(15.)
 assert(first_drop!=beads[0][0].position and first_curl!=hairs[0][0].position)
 assert(first_hand!=clock.get_node("Minute").rotation.z)
 assert(fog<.01 and patron.position.is_equal_approx(cubby) and fire.light_energy==0.)
 assert(patrons.size()==16)
 for j in 16:
  pick_owner(j)
  client=true
  advance(.05)
  for slot in patrons:
   var expected=customer_target if slot[0]==patron else slot[1]
   assert(slot[0].position.distance_to(expected)<.00001)
  client=false
  advance(.05)
  assert(patron.position.distance_to(cubby)<.00001)
 print("ROSTER PASS 16 of 16, each returned to its own slot")
 print("DEMO PASS ",order.size()," views, controls, fog, water, mug state")
 get_tree().quit()
func _exit_tree():
 for m in models.values():m.free()
