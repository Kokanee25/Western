extends RefCounted
## `try doorkick on` (#2091): part of ChatGPT's "Door Kick 08" (the Studio's `experiment/door-kick`,
## DoorKick/DoorKick08/weathering.gd; made by ChatGPT), ported: its numbers and method kept, its capture, trailer
## cameras and measurements' printing left out. A layer over the game's own DoorKick (which still
## decides the hold, the bar's snap and the way in); driven by TryDoorKick (`g`).

# Local detail on the cabin's actual brace and the inside jambs.
# Dust and the tiny loose fasteners are visual only.
var g
var world
var face
var rng=RandomNumberGenerator.new()
var pins=[]
var dust=[]
var iron
var rust
var puff
var origin
var strength=0.
var ejected=0
var clouds=0
var floor_y

func setup(game,fx):
	g=game
	world=fx.root
	face=fx.face
	rng.seed=26409
	origin=g.leaf.kick.face_point(.5,0.)
	floor_y=origin.y
	origin.y+=g.leaf.kick.hold_v()
	iron=StandardMaterial3D.new()
	iron.albedo_color=Color.html("645044")
	iron.metallic=.57
	iron.roughness=.48
	rust=StandardMaterial3D.new()
	rust.albedo_color=Color.html("38241a")
	rust.roughness=.94
	# On the diagonal brace the local X axis follows the grain.
	for m in g.leaf.members:
		if "brace0" in String(m.member_id):
			for x in [-.59,-.265,.11,.29,.51]:
				pin(m,Vector3(x,.013 if x<0 else -.007,m.size.z*.5),absf(x)<.4)
	# Nail heads at the inner edges of the jamb, above and below the bar.
	for s in [-1,1]:
		for h in [-.096,.103]:
			pin(g.act.shack,g.act.shack.to_local(origin+Vector3(.517*s,h,.088)),s<0)
	var image=Image.create(64,64,false,Image.FORMAT_RGBA8)
	var noise=FastNoiseLite.new()
	noise.seed=138
	noise.frequency=.105
	for y in 64:
		for x in 64:
			var d=Vector2(x-31.5,y-31.5).length()/31.
			var a=pow(maxf(0.,1.-d*d),2.)*clampf(.59+.72*noise.get_noise_2d(x,y),.15,1.)
			image.set_pixel(x,y,Color(1,1,1,a))
	image.generate_mipmaps()
	puff=StandardMaterial3D.new()
	puff.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	puff.billboard_keep_scale=true
	puff.albedo_texture=ImageTexture.create_from_image(image)
	puff.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.cull_mode=BaseMaterial3D.CULL_DISABLED

func bolt(parent,r,length,z,metal):
	var cylinder=CylinderMesh.new()
	cylinder.radial_segments=7
	cylinder.rings=1
	cylinder.top_radius=r*.88
	cylinder.bottom_radius=r
	cylinder.height=length
	var mi=MeshInstance3D.new()
	mi.mesh=cylinder
	mi.material_override=metal
	parent.add_child(mi)
	mi.position.z=z
	mi.rotation.x=PI*.5

func pin(m,at,loose):
	var support=Node3D.new()
	m.add_child(support)
	support.position=at
	bolt(support,.012,.002,0.,rust)
	var nail=Node3D.new()
	support.add_child(nail)
	bolt(nail,.0032,.067,-.031,iron)
	bolt(nail,.009,.006,.004,iron)
	pins.append([nail,loose,rng.randf_range(.8,1.17),false,Vector3.ZERO,Vector3.ZERO])

func cloud(at,speed,radius,alpha,life):
	var node=MeshInstance3D.new()
	node.mesh=QuadMesh.new()
	node.material_override=puff.duplicate()
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(node)
	node.global_position=at
	var mat=node.material_override
	mat.albedo_color=Color(.98,.82,.58,0.)
	dust.append([node,speed,radius,alpha,life,0.,mat])
	clouds+=1

func hit(count,burst):
	strength=clampf(g.leaf.kick.hold,0.,1.)
	if burst:
		for row in pins:
			if not row[1]:continue
			var nail=row[0]
			nail.reparent(world,true)
			row[3]=true
			row[4]=Vector3(rng.randf_range(-2.2,2.5),rng.randf_range(-.75,2.2),rng.randf_range(5.5,10.))
			row[5]=Vector3(17.,rng.randf_range(-22.,22.),8.)
			ejected+=1
	for i in (31 if burst else 3+count):
		var spot=origin+Vector3(rng.randf_range(-.44,.44),rng.randf_range(.46,.88),.18)
		if i%3==1:spot=origin+Vector3(-.445,rng.randf_range(-.86,.8),.2)
		if i%3==2:spot=origin+Vector3(-.19+rng.randf_range(-.07,.07),rng.randf_range(-.08,.08),.24)
		var v=Vector3(rng.randf_range(-.81,.81),rng.randf_range(-.78,.21),rng.randf_range(.8,3.4))
		if burst:cloud(spot,v,rng.randf_range(.34,.81),rng.randf_range(.10,.21),rng.randf_range(.48,1.21))
		else:cloud(spot,v*.28,rng.randf_range(.11,.28),.025+.028*strength,.44)
	if burst:
		# Fine dust suspended in the light just behind the broken bar.
		for i in 82:
			var at=origin+Vector3(rng.randf_range(-.48,.48),rng.randf_range(-.62,.82),rng.randf_range(.12,.59))
			cloud(at,Vector3(rng.randf_range(-.41,.41),rng.randf_range(-.44,.24),rng.randf_range(.45,1.77)),rng.randf_range(.005,.019),.84,rng.randf_range(.3,1.08))

func step(dt):
	for row in pins:
		var nail=row[0]
		if not row[1] or not is_instance_valid(nail):continue
		if row[3]:
			row[4].y-=9.81*dt
			nail.global_position+=row[4]*dt
			nail.rotation+=row[5]*dt
			if nail.global_position.y<floor_y or nail.global_position.z>origin.z+4.:
				nail.queue_free()
				row[1]=false
		else:
			var target=.034*row[2]*strength*strength
			nail.position.z=move_toward(nail.position.z,target,.26*dt)
			nail.rotation.y=-nail.position.z*6.
	for i in range(dust.size()-1,-1,-1):
		var row=dust[i]
		row[5]+=dt
		var age=row[5]/row[4]
		var node=row[0]
		if age>=1.:
			node.queue_free()
			dust.remove_at(i)
			continue
		node.global_position+=row[1]*dt
		row[1]*=exp(-dt*2.9)
		row[1].y-=.31*dt
		node.scale=Vector3.ONE*row[2]*(.2+.8*sqrt(age))
		var light=Color(.92,.81,.68).lerp(Color(1.,.9,.72),float(g.leaf.kick.burst))
		light.a=row[3]*smoothstep(0.,.07,age)*(1.-smoothstep(.2,1.,age))
		row[6].albedo_color=light


func free_all():
	for row in pins:
		if is_instance_valid(row[0]):
			var support=row[0].get_parent() if not row[3] else row[0]
			support.queue_free()
	for row in dust:
		if is_instance_valid(row[0]):row[0].queue_free()
