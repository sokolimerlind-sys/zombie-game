import bpy, math, sys, os
HIER = os.path.dirname(os.path.abspath(__file__)) if '__file__' in globals() else os.path.join(os.getcwd(), 'blender')
from mathutils import Vector
OUT = os.path.join(HIER, 'szenen')
SRC = os.environ.get('SRC', 'zombie')            # 'zombie' = Kino-Modell, 'zombie_spiel' = Roblox-Modell
PRE = '' if SRC == 'zombie' else 'spiel_'
bpy.ops.wm.open_mainfile(filepath=OUT+'/'+SRC+'.blend')
if SRC != 'zombie':                                # Pose vom Kino-Modell übernehmen (gleiche Knochennamen)
    with bpy.data.libraries.load(OUT+'/zombie.blend') as (src, dst): dst.objects = ['Rig']
    orig = dst.objects[0]; game = bpy.data.objects['ZombiePatient']
    for pb in game.pose.bones:
        if pb.name in orig.pose.bones: pb.matrix_basis = orig.pose.bones[pb.name].matrix_basis.copy()
sc=bpy.context.scene
sc.render.engine='CYCLES'; sc.cycles.device='CPU'
sc.cycles.samples=int(os.environ.get('SAMPLES','96')); sc.cycles.use_denoising=True
sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'
sc.view_settings.exposure=float(os.environ.get('EXPO','0'))
w=sc.world or bpy.data.worlds.new('W'); sc.world=w; w.use_nodes=True
w.node_tree.nodes['Background'].inputs[0].default_value=(.004,.006,.009,1)
def mat(name,col,rough):
    m=bpy.data.materials.new(name);m.use_nodes=True;b=m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=col;b.inputs['Roughness'].default_value=rough;return m
bpy.ops.mesh.primitive_plane_add(size=20,location=(0,0,-0.85));fl=bpy.context.object;fl.data.materials.append(mat('Boden',(.025,.028,.03,1),.18))
bpy.ops.mesh.primitive_plane_add(size=20,location=(0,1.6,0),rotation=(math.pi/2,0,0));bpy.context.object.data.materials.append(mat('Wand',(.035,.045,.045,1),.85))
def area(loc,rot,energy,col,size):
    bpy.ops.object.light_add(type='AREA',location=loc,rotation=rot);l=bpy.context.object;l.data.energy=energy;l.data.color=col;l.data.size=size;return l
area((0.3,-0.6,1.6),(math.radians(25),0,0),22,(.82,.92,1),.6)      # kalte Neonröhre oben vorne
area((-1.2,1.0,0.9),(math.radians(-70),math.radians(-40),0),38,(1,.2,.12),.35)  # rotes Notlicht von hinten
area((1.4,-.6,0.3),(math.radians(80),0,math.radians(60)),2.5,(.6,.75,1),1)
cam=bpy.data.objects.new('Cam',bpy.data.cameras.new('Cam'));sc.collection.objects.link(cam);sc.camera=cam
def shot(name,loc,at,lens,res):
    cam.location=loc;d=Vector(at)-Vector(loc);cam.rotation_euler=d.to_track_quat('-Z','Y').to_euler();cam.data.lens=lens
    sc.render.resolution_x,sc.render.resolution_y=res;sc.render.filepath=OUT+'/'+PRE+name+'.png';bpy.ops.render.render(write_still=True)
which=os.environ.get('SHOTS','full,face').split(',')
if 'full' in which: shot('voll',(0.55,-2.9,0.35),(0,0,-0.05),45,(864,1152))
if 'face' in which:
    k=Vector(sc['kopf'])+Vector((0,-.03,.035))
    shot('gesicht',k+Vector((.16,-.55,.03)),k,70,(864,1080))
