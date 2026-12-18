extends SceneTree
var cam:Camera3D
var folder
var model
func _initialize():
 call_deferred("show_case")
func lamp(rot,energy,col,shadows=false):
 var light=DirectionalLight3D.new()
 light.rotation_degrees=rot
 light.light_color=Color(col)
 light.light_energy=energy
 light.shadow_enabled=shadows
 light.directional_shadow_max_distance=15
 light.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 light.shadow_bias=.09
 light.shadow_normal_bias=1.7
 light.shadow_blur=2.
 root.add_child(light)
func show_case():
 var args=OS.get_cmdline_user_args()
 var e=Environment.new()
 e.background_mode=Environment.BG_SKY
 e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 e.ambient_light_color=Color("e2e0de")
 e.ambient_light_energy=.32
 var sky=Sky.new()
 var mat=ProceduralSkyMaterial.new()
 mat.sky_top_color=Color("686868")
 mat.sky_horizon_color=Color("8a8a8a")
 mat.ground_horizon_color=Color("8a8a8a")
 mat.ground_bottom_color=Color("404040")
 mat.sun_angle_max=0.
 sky.sky_material=mat
 e.sky=sky
 var w=WorldEnvironment.new()
 w.environment=e
 root.add_child(w)
 lamp(Vector3(-34,-38,0),.40,"fff6ea",true)
 lamp(Vector3(-16,60,0),.17,"e2ebff")
 lamp(Vector3(-22,156,0),.31,"ffefd9")
 var plane=MeshInstance3D.new()
 var ground=PlaneMesh.new()
 ground.size=Vector2(150,150)
 var surface=ShaderMaterial.new()
 var sh=Shader.new()
 sh.code="""
shader_type spatial;
render_mode unshaded;
varying vec2 plane_coords;
uniform vec2 footprint; uniform float span; uniform vec2 mid;
void vertex(){plane_coords=VERTEX.xz;}
void fragment(){
 vec2 p=(plane_coords-mid)/span;
 float contact=length(max(abs(p)-footprint/span,vec2(0.0)));
 float value=.54+.15*exp(-.18*dot(p,p))-.14*exp(-3.0*dot(p,p));
 value-=.062*exp(-contact*18.0);
 ALBEDO=vec3(value);
}"""
 surface.shader=sh
 ground.material=surface
 plane.mesh=ground
 root.add_child(plane)
 cam=Camera3D.new()
 cam.near=.02
 cam.far=110
 root.add_child(cam)
 cam.current=true
 var matfloor=surface
 screen=SubViewport.new()
 screen.size=Vector2i(1260,1050)
 screen.msaa_3d=Viewport.MSAA_4X
 screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(screen)
 root.remove_child(cam)
 screen.add_child(cam)
 cam.current=true
 cam.near=.007
 var path0=args[0].get_base_dir().path_join("CashDetails")
 var files=args.slice(1)
 if files.size()==0:files=DirAccess.get_directories_at(path0)
 for key in files:
  folder=path0.path_join(key)
  if not FileAccess.file_exists(folder.path_join("dimensions.json")):continue
  var manifest=JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("dimensions.json")))
  for i in manifest.counts.size():
   var path=folder.path_join(key+("_LOD1" if i else "")+".glb")
   var doc=GLTFDocument.new()
   var state=GLTFState.new()
   if doc.append_from_file(path,state)!=OK:
    printerr("IMPORT FAILED ",key)
    quit(2)
    return
   var inst=doc.generate_scene(state)
   var parts=inst.find_children("*","MeshInstance3D",true,false)
   var m=parts[0].get_active_material(0)
   var count=0
   var ok=parts.size()==manifest.parts.size() and m.albedo_texture.get_width()==manifest.atlas and m.roughness_texture.get_width()==manifest.atlas and m.metallic_texture!=null and m.ao_enabled
   var bb=AABB()
   var init=true
   for p in parts:
    var box=p.transform*p.get_aabb()
    bb=box if init else bb.merge(box)
    init=false
    ok=ok and p.get_active_material(0)==m and manifest.parts.has(str(p.name))
    var grain=manifest.parts[str(p.name)]
    if grain!="":ok=ok and p.get_child_count()>0 and str(p.get_child(0).name).begins_with("Grain_"+grain)
    count+=p.mesh.surface_get_array_index_len(0)/3
   print("GODOT ",key," LOD",i," ",count," ",bb.size," ",ok and count==manifest.counts[i])
   if not ok or count!=manifest.counts[i]:
    quit(3)
    return
   if i:
    inst.free()
   else:
    model=inst
    bounds=bb
  root.add_child(model)
  folder=folder.path_join("previews")
  var ctr=bounds.get_center()
  var maxsize=bounds.size[bounds.size.max_axis_index()]
  plane.position.y=bounds.position.y
  matfloor.set_shader_parameter("footprint",Vector2(bounds.size.x,bounds.size.z)*.39)
  matfloor.set_shader_parameter("mid",Vector2(ctr.x,ctr.z))
  matfloor.set_shader_parameter("span",maxsize)
  var flat=key in ["dime","dip_pen","shears","shave_ticket","bath_receipt","appointment_book","hair_brush","cutting_comb","pocket_comb","alum_block","duckboard","hair_sweep","ring_saucer","wedding_band","copper_rivets","shaving_soap","folded_towels","cup_staples"]
  var hang=key in ["hair_clipping","bath_notice","bath_number_1","bath_number_2","privacy_bolt","braces","enamel_hook","damper_wheel","heater_badge","pencil_names","brass_nail","chair_fittings"]
  plane.rotation.x=PI/2 if hang else 0.
  plane.position=Vector3(0,0,-.001) if hang else Vector3(0,bounds.position.y,0)
  if hang:
   matfloor.set_shader_parameter("footprint",Vector2(bounds.size.x,bounds.size.y)*.36)
  screen.size=Vector2i(730,900) if bounds.size.y>1.22*bounds.size.x else Vector2i(970,720)
  var focus=ctr
  if key in ["hair_oil","bay_rum","hair_tonic","florida_water"]:focus=Vector3(0,bounds.size.y*.34,bounds.size.z*.49)
  if key=="braces":focus.y=-.065
  if key=="appointment_book":focus=Vector3(.042,.018,0)
  if key=="shears":focus.x=-.031
  if key=="velvet_case":focus=Vector3(.045,.036,-.02)
  if key=="copper_rivets":focus=Vector3(.09,.45,.242)
  if key=="duckboard":focus=Vector3(.14,.056,.167)
  if key=="rudd_mug":focus.z=.044
  if "razor" in key:focus=Vector3(.034,.016,.002)
  for k in 2:await process_frame
  for d in [1,3,10]:
   await shot("front",d,ctr,0,0)
   if hang:plane.visible=false
   await shot("side",d,ctr,90,0)
   plane.visible=true
   await shot("three_quarter",d,ctr,30,47 if flat else 12)
   if "razor" in key:model.find_child("blade",true,false).rotation.z=PI
   if "razor" in key:focus=Vector3(.078,.011,.002)
   await shot("close",d,focus,8,84 if flat else 5,maxsize*(.18 if "razor" in key or key=="copper_rivets" else .55))
   if "razor" in key:model.find_child("blade",true,false).rotation.z=0
  if flat:await shot("top",1,ctr,0,89)
  if "razor" in key:
   model.find_child("blade",true,false).rotation.z=PI
   await shot("open",1,Vector3(.054,.014,0),0,2,.232)
  print("VIEWS ",key)
  root.remove_child(model)
  model.free()
 quit()
var bounds:AABB
var screen:SubViewport
func shot(key,d,aim,yaw,tilt,detail=0.0):
 var a=deg_to_rad(yaw)
 var b=deg_to_rad(tilt)
 cam.position=aim+d*Vector3(sin(a)*cos(b),sin(b),cos(a)*cos(b))
 cam.look_at(aim)
 var aspect=float(screen.size.x)/screen.size.y
 var tangent=0.
 for i in 8:
  var p=cam.to_local(bounds.get_endpoint(i))
  tangent=max(tangent,abs(p.x/p.z)/aspect,abs(p.y/p.z))
 if detail==0:
  tangent=max(tangent,bounds.size[bounds.size.max_axis_index()]/d*.28)
  tangent*=1.105 if d!=10 else 2.32
 else:tangent=detail/(2*d)
 cam.set_frustum(tangent*.2*d,Vector2.ZERO,.1*d,110.)
 await process_frame
 await RenderingServer.frame_post_draw
 var img=screen.get_texture().get_image()
 var result=img.save_png(folder.path_join(key+"_"+str(d)+"m.png"))
 if result!=OK:printerr("FAILED ",folder)
