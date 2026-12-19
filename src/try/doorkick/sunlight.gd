extends RefCounted
## `try doorkick on` (#2091): part of ChatGPT's "Door Kick 08" (the Studio's `experiment/door-kick`,
## DoorKick/DoorKick08/sunlight.gd; made by ChatGPT), ported: its numbers and method kept, its capture, trailer
## cameras and measurements' printing left out. A layer over the game's own DoorKick (which still
## decides the hold, the bar's snap and the way in); driven by TryDoorKick (`g`).

const SLOPE=Vector2(.56,-.45)
const N=470
const SPREAD=4
var anchor
var sheets
var mat
var last_key=-1
var epoch
var impulse=-2000
var hits=0
var specks
var pool=[]
var rows=[]
var kept={}
var light_area=0.

func setup(g,boards):
	epoch=Engine.get_physics_frames()
	anchor=Node3D.new()
	g.world.add_child(anchor)
	sheets=MeshInstance3D.new()
	anchor.add_child(sheets)
	var shader=load("res://src/try/doorkick/shaft.gdshader")
	mat=ShaderMaterial.new()
	mat.shader=shader
	var noise=FastNoiseLite.new()
	noise.seed=318
	noise.frequency=.031
	mat.set_shader_parameter("dust_field",ImageTexture.create_from_image(noise.get_seamless_image(128,128)))
	mat.set_shader_parameter("slope",SLOPE)
	sheets.material_override=mat
	sheets.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheets.custom_aabb=AABB(Vector3(-1,-1,0),Vector3(3,4,2))
	setup_motes(g)
	step(g,boards)

func setup_motes(g):
	var rng=RandomNumberGenerator.new()
	rng.seed=4501
	specks=MultiMeshInstance3D.new()
	anchor.add_child(specks)
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=QuadMesh.new()
	mm.instance_count=N
	specks.multimesh=mm
	var material=g.stage.wood.weathering.puff.duplicate() if g.stage.wood.weathering else StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale=true
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color=Color(1.,.855,.565)
	specks.material_override=material
	specks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in N:
		var seam=2 if i%5>=2 else i%5
		var h=rng.randf_range(.55,1.43)
		pool.append([seam,h,rng.randf_range(.03,1.13),rng.randf_range(-.059,.059),rng.randf_range(0.,TAU),rng.randf_range(.002,.008),rng.randf_range(.22,.98)])

## The port's: a seam shape's sheets are built once and kept (a kick's ring runs through many).
func rebuild(g,boards):
	last_key=boards.key
	if kept.has(last_key):
		rows=kept[last_key][0]
		sheets.mesh=kept[last_key][1]
		return
	rows=[]
	light_area=0.
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 50:
		var h=j*.04
		var line=boards.profile(h)
		var spans=[]
		for i in 3:
			var a=line.edges[i].y
			var b=line.edges[i+1].x
			var x=g.leaf.width*.5-(a+b)*.5
			var width=maxf(.0,b-a)
			var depth=.016+boards.amount*.03*sin(PI*h/1.96)
			spans.append(Vector3(x,width,depth))
			if h>.29 and h<1.67 and absf(h-1.064)>.065 and absf(h-(.98-1.7*x))>.085:
				light_area+=width*.04
		rows.append(spans)
	for i in 3:
		for lane in [-1.,-.5,0.,.5,1.]:
			for j in range(7,42):
				for c in [0,1,2,2,1,3]:
					var row=j+int(c/2)
					var span=rows[row][i]
					var d=1.5*(c%2)
					st.set_uv(Vector2(d,row*.04))
					st.set_uv2(Vector2(span.y*1000.,lane))
					st.add_vertex(Vector3(span.x,row*.04,span.z+d*.0001))
	sheets.mesh=st.commit()
	kept[last_key]=[rows,sheets.mesh]

## One more shape's sheets built ahead (`boards` put back as it was); true once all are.
func warm(g,boards):
	for k in boards.STEPS+1:
		if kept.has(k):continue
		var was=[boards.key,boards.amount,rows,sheets.mesh]
		boards.key=k
		boards.amount=k/float(boards.STEPS)
		rebuild(g,boards)
		boards.key=was[0]
		boards.amount=was[1]
		rows=was[2]
		sheets.mesh=was[3]
		last_key=boards.key
		return false
	return true

func step(g,boards):
	var tick=Engine.get_physics_frames()
	var door=g.leaf.kick
	if door.kicks!=hits:
		hits=door.kicks
		impulse=tick
	if boards.key!=last_key:rebuild(g,boards)
	var t=(tick-epoch)/60.
	var age=(tick-impulse)/60.
	var stir=exp(-age*2.5)
	var release=1.-smoothstep(.0,.115,age) if door.burst else 1.
	anchor.visible=release>.001
	if not anchor.visible:return
	var axis=g.act.shack.global_basis
	var center=g.act.shack.global_transform*(g.leaf.hinge+g.leaf.dir_at(g.leaf.deg)*g.leaf.width*.5)
	center.y=g.act.shack.global_position.y+g.leaf.y0
	anchor.global_transform=Transform3D(axis*Basis(Vector3.UP,deg_to_rad(g.leaf.deg)),center)
	mat.set_shader_parameter("clock_s",t)
	mat.set_shader_parameter("stir",stir)
	mat.set_shader_parameter("release",release)
	var mm=specks.multimesh
	# The port's: a quarter of the motes a tick (each moves 15 times a second), for the frame budget:
	# all 470 a tick cost ~1 ms in script. Promoted, their drift belongs in a shader.
	for i in range(tick%SPREAD,pool.size(),SPREAD):
		var r=pool[i]
		var phase=r[4]+t*r[6]*1.83
		var h=r[1]+.039*sin(phase)+.084*age*stir
		var d=r[2]+.055*cos(phase*.87)+.15*age*stir
		var offset=r[3]+sin(phase*1.21)*.025
		var span=rows[clampi(roundi(h/.04),0,rows.size()-1)][r[0]]
		var x=span.x
		var aperture=clampf((span.y-.0025)/.026,0.,1.)
		var radius=span.y*.5+d*(.013+.03*aperture)
		var v=Vector3(x+SLOPE.x*d+offset,h+SLOPE.y*d,span.z+d)
		var intensity=1.-smoothstep(.32*radius,radius,absf(offset))
		intensity*=smoothstep(.05,.087,absf(h-1.064))*smoothstep(.06,.132,absf(h-(.98-1.70*x)))
		intensity*=clampf(.12+aperture*1.8,0.,1.)*r[6]*release
		if intensity<.005 or v.y<0.:
			mm.set_instance_color(i,Color(0,0,0,0))
			continue
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*r[5]),v))
		mm.set_instance_color(i,Color(1.,1.,1.,intensity))


func free_all():
	if is_instance_valid(anchor):anchor.queue_free()
