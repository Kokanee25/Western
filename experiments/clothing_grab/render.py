"""Re-light the actual Godot study vertex stream in Blender. Run from the lab directory."""
import bpy,sys,math,struct,os
import numpy as np
from mathutils import Vector
from pathlib import Path
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
s.render.engine='CYCLES'
s.cycles.device='CPU'
s.cycles.samples=4
s.cycles.use_denoising=False
s.cycles.max_bounces=2
s.render.resolution_x=800
s.render.resolution_y=600
s.render.resolution_percentage=100
s.render.use_persistent_data=True
s.render.image_settings.file_format='PNG'
s.world=bpy.data.worlds.new('world')
s.world.color=(.27,.34,.41)
def point(o,pos,target):
    o.location=pos
    o.rotation_euler=(Vector(target)-Vector(pos)).to_track_quat('-Z','Y').to_euler()
cam=bpy.data.cameras.new('cam')
ob=bpy.data.objects.new('cam',cam)
s.collection.objects.link(ob)
s.camera=ob
cam.lens=48
cam.clip_start=.01
point(ob,(-.034,.021,.411),(-.034,-.012,0))
ob.rotation_euler.rotate_axis('Z',math.pi)
for pos,color,energy,size in [((-.36,.42,.22),(1,.80,.58),7.5,.29),((.34,.12,.21),(.66,.80,1),3,.25),((-.02,-.18,.41),(1,.74,.6),1.6,.25)]:
    light=bpy.data.lights.new('soft','AREA')
    light.energy=energy
    light.color=color
    light.size=size
    o=bpy.data.objects.new('soft',light)
    s.collection.objects.link(o)
    point(o,pos,(-.04,0,0))
mats=[]
for i,col in enumerate(['3a4649','293139','763f24','29272a','d2b896','dfc7a2','692319','aa7536','37231d']):
    m=bpy.data.materials.new('m')
    m.use_nodes=True
    nt=m.node_tree
    def node(t):return nt.nodes.new('ShaderNode'+t)
    def link(a,b):nt.links.new(a,b)
    bs=nt.nodes.get('Principled BSDF')
    rgb=tuple((int(col[k:k+2],16)/255)**2.2 for k in (0,2,4))
    bs.inputs['Base Color'].default_value=(*rgb,1)
    bs.inputs['Roughness'].default_value=.49 if i==2 else .81
    if i==7:bs.inputs['Metallic'].default_value=.66
    if i not in [7,8]:
        tex=node('TexCoord')
        noise=node('TexNoise')
        noise.inputs['Scale'].default_value=740 if i!=2 else 480
        noise.inputs['Detail'].default_value=2
        link(tex.outputs['Object'],noise.inputs['Vector'])
        bump=node('Bump')
        bump.inputs['Strength'].default_value=.38 if i!=2 else .22
        bump.inputs['Distance'].default_value=.00049
        link(noise.outputs['Fac'],bump.inputs['Height'])
        link(bump.outputs[0],bs.inputs['Normal'])
        ramp=node('ValToRGB')
        for v,f in zip(ramp.color_ramp.elements,[.48,1.62]):
            v.color=(*[a*f for a in rgb],1)
        link(noise.outputs[0],ramp.inputs[0])
        link(ramp.outputs[0],bs.inputs['Base Color'])
    mats.append(m)
obs=[]
Path('out/render').mkdir(exist_ok=True)
for a in sys.argv[sys.argv.index('--')+1:]:
    frame=int(a)
    with open(f'out/{frame:04d}.dat','rb') as f:
        cnt=struct.unpack('<I',f.read(4))[0]
        for j in range(cnt):
            mat,n,k=struct.unpack('<III',f.read(12))
            v=np.frombuffer(f.read(12*n),'<f4')
            ix=np.frombuffer(f.read(4*k),'<i4')
            if j>=len(obs):
                mesh=bpy.data.meshes.new('study')
                mesh.from_pydata(v.reshape((-1,3)).tolist(),[],ix.reshape((-1,3)).tolist())
                mesh.materials.append(mats[mat])
                mesh.polygons.foreach_set('use_smooth',np.ones(k//3,dtype=bool))
                o=bpy.data.objects.new(str(j),mesh)
                s.collection.objects.link(o)
                obs.append(o)
                if j>=11 and mat!=7:
                    mod=o.modifiers.new('finish','SUBSURF')
                    mod.render_levels=1
                if j in range(1,5):
                    mod=o.modifiers.new('edge','SOLIDIFY')
                    mod.thickness=.002
                    mod=o.modifiers.new('welt','BEVEL')
                    mod.width=.0008
                    mod.segments=2
            else:
                mesh=obs[j].data
                mesh.vertices.foreach_set('co',v)
                mesh.update()
    s.render.filepath=str(Path('out/render').absolute()/f'{frame:04d}.png')
    bpy.ops.render.render(write_still=True)
