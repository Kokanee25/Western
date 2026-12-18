extends Node3D
var geo={}
var pine
var paint
var wound
var floor_mat
var cam
var caption
var footer
var tag
var sounds={}
var capture=false
var rng=RandomNumberGenerator.new()

func texture(file):
 var img=Image.new()
 img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://"+file+".bin"))
 img.generate_mipmaps()
 return ImageTexture.create_from_image(img)

func mat(col,tx=null):
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(col)
 m.albedo_texture=tx
 m.roughness=.83
 return m

func load_art():
 var doc=GLTFDocument.new()
 var state=GLTFState.new()
 var status=doc.append_from_buffer(FileAccess.get_file_as_bytes("res://intact.bin"),"",state)
 assert(status==OK)
 var root=doc.generate_scene(state)
 for child in root.find_children("*","MeshInstance3D",true,false):
  geo[str(child.name)]=child.mesh
 root.free()
 paint=geo.pole.surface_get_material(0)
 pine=mat("c9bbac",texture("pine"))
 floor_mat=texture("timber")
 var f=FileAccess.open("res://splits.bin",FileAccess.READ)
 while f.get_position()<f.get_length():
  var key=f.get_buffer(16).get_string_from_ascii().strip_edges()
  var mesh=ArrayMesh.new()
  for group in 2:
   var count=f.get_32()
   if count==0:continue
   var buf=f.get_buffer(count*32).to_float32_array()
   var pos=PackedVector3Array()
   var nor=PackedVector3Array()
   var uv=PackedVector2Array()
   for i in range(0,buf.size(),8):
    pos.append(Vector3(buf[i],buf[i+1],buf[i+2]))
    nor.append(Vector3(buf[i+3],buf[i+4],buf[i+5]))
    uv.append(Vector2(buf[i+6],buf[i+7]))
   var arr=[]
   arr.resize(Mesh.ARRAY_MAX)
   arr[Mesh.ARRAY_VERTEX]=pos
   arr[Mesh.ARRAY_NORMAL]=nor
   arr[Mesh.ARRAY_TEX_UV]=uv
   mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
   mesh.surface_set_material(mesh.get_surface_count()-1,[paint,pine][group])
  geo[key]=mesh
 print("GEOMETRY ",geo.keys())
 assert(geo.size()==23)
 wound=ShaderMaterial.new()
 var shader=Shader.new()
 shader.code="""
shader_type spatial;
uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : filter_linear_mipmap;
uniform vec3 marks[6];
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 vec3 c=texture(colour,UV).rgb;
 float rough=texture(orm,UV).g;
 for(int i=0;i<6;i++){
  vec3 d=local-marks[i];
  if(length(d)<0.128 && marks[i].y>0.0){
   vec2 v=vec2(d.x*marks[i].z-d.z*marks[i].x,d.y*.0762)/.0762;
   float r=length(v*vec2(1.0,.63));
   float splinter=.003*sin(1360.0*v.x+37.0*v.y)+.0024*sin(v.y*305.0+v.x*929.0)+.0018*sin(v.y*450.0);
   float crack=abs(v.x+.002*sin(73.0*v.y)+.0007*cos(382.0*v.y));
   float edge=r+splinter;
   if(edge<.0135 || (crack<.0016*(1.0-abs(v.y)*9.0))){
    c=vec3(.66,.368,.127)*(.78+splinter*40.0+v.y*17.0);
    if(r<.007+splinter*.27 || (crack<.00072 && r>.0135)) c=vec3(.039,.016,.005)*(.44+r*131.0);
    rough=.91;
   }
  }
 }
 ALBEDO=c;
 ROUGHNESS=rough;
}"""
 wound.shader=shader
 wound.set_shader_parameter("colour",paint.albedo_texture)
 wound.set_shader_parameter("orm",paint.roughness_texture)
 for key in ["shot","crack","thump","chip","rattle"]:
  var snd=AudioStreamWAV.new()
  snd.format=AudioStreamWAV.FORMAT_16_BITS
  snd.mix_rate=24000
  snd.data=FileAccess.get_file_as_bytes("res://"+key+".pcm")
  sounds[key]=snd

func play_fx(key,volume=0.0,speed=1.0):
 if DisplayServer.get_name()=="headless":return
 var a=AudioStreamPlayer.new()
 add_child(a)
 a.stream=sounds[key]
 a.volume_db=volume
 a.pitch_scale=speed
 a.finished.connect(a.queue_free)
 a.play()

func draw_mesh(parent,mesh,pos):
 var obj=MeshInstance3D.new()
 obj.mesh=mesh
 obj.position=pos
 parent.add_child(obj)
 return obj

func block(pos,size,material):
 var shape=BoxMesh.new()
 shape.size=size
 var visual=draw_mesh(self,shape,pos)
 visual.material_override=material
 return visual

func solid(pos,size):
 var body=StaticBody3D.new()
 var box=BoxShape3D.new()
 box.size=size
 var col=CollisionShape3D.new()
 col.shape=box
 body.add_child(col)
 body.position=pos
 add_child(body)
 return body

func build_set():
 cam=Camera3D.new()
 add_child(cam)
 cam.near=.025
 cam.far=48
 cam.current=true
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("b0a18b")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("d1daed")
 env.ambient_light_energy=.69
 var world=WorldEnvironment.new()
 world.environment=env
 add_child(world)
 var sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-39,-40,0)
 sun.light_color=Color("ffe0b2")
 sun.light_energy=1.01
 sun.shadow_enabled=true
 sun.shadow_bias=.035
 sun.directional_shadow_max_distance=13
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 add_child(sun)
 var deck=solid(Vector3(0,-.15,0),Vector3(36,.30,22))
 deck.name="Boardwalk"
 var dark=mat("30261e")
 block(Vector3(0,-.09,0),Vector3(36,.09,18),dark)
 var iron=mat("514239")
 for i in range(-54,55):
  var pl=mat(["cbbea7","c6b9a3","d9c8a9","b8b6a6","dbcdb9"][rng.randi_range(0,4)],floor_mat)
  pl.uv1_offset=Vector3(rng.randf(),rng.randf(),0)
  pl.uv1_scale=Vector3(.78,2.3,1)
  var x=i*.178
  block(Vector3(x,-.026,0),Vector3(.174,.052,14),pl)
  if abs(i)<30:
   for j in [-1.15,1.48]:
    block(Vector3(x+.048,.0004,j),Vector3(.011,.001,.011),iron)
 var trim=mat("38483f",floor_mat)
 var cream=mat("d6c499",floor_mat)
 var shadow=mat("212626")
 var glass=mat("414c4b")
 glass.roughness=.28
 solid(Vector3(0,2.25,-2.25),Vector3(30,4.5,.16))
 for i in range(24):
  block(Vector3(0,.09+i*.18,-2.25),Vector3(26,.179,.144),cream).rotation_degrees.x=4
 for i in range(-4,5):
  var x=i*2.48-.54
  block(Vector3(x,1.81,-2.13),Vector3(2.28,2.22,.15),trim)
  block(Vector3(x,1.82,-2.04),Vector3(2.08,2.02,.04),glass if i%2==0 else shadow)
  for j in range(-1,2):
   block(Vector3(x+j*.518,1.82,-2),Vector3(.036,2.04,.048),trim)
   block(Vector3(x,1.82+j*.505,-1.998),Vector3(2.08,.038,.05),trim)
  block(Vector3(x,.707,-2.02),Vector3(2.36,.105,.29),trim)
  block(Vector3(x+1.24,2.05,-2.068),Vector3(.14,4.1,.24),trim)
 for h in [.06,.23,.53,2.95,3.19]:
  block(Vector3(0,h,-2.105),Vector3(25,.078,.22),trim)
 # Overhead fascia and narrow rails throw oblique shadows across the wall.
 for z in [-1.67,-.2]:
  block(Vector3(0,3.3,z),Vector3(25,.14,.14),dark)
 var ui=CanvasLayer.new()
 add_child(ui)
 var backing=ColorRect.new()
 backing.position=Vector2(27,25)
 backing.size=Vector2(318,73)
 backing.color=Color("17201ef2")
 ui.add_child(backing)
 var stripe=ColorRect.new()
 stripe.position=Vector2(27,25)
 stripe.size=Vector2(4,73)
 stripe.color=Color("cfa568")
 ui.add_child(stripe)
 tag=label(ui,Vector2(46,32),14,Color("e5b675"))
 caption=label(ui,Vector2(45,51),25,Color("fcf1df"))
 footer=label(ui,Vector2(30,672),17,Color("fff5e3"))
 footer.add_theme_color_override("font_outline_color",Color("1d201a"))
 footer.add_theme_constant_override("outline_size",5)

func label(parent,at,sz,col):
 var t=Label.new()
 t.position=at
 t.add_theme_font_size_override("font_size",sz)
 t.add_theme_color_override("font_color",col)
 parent.add_child(t)
 return t
