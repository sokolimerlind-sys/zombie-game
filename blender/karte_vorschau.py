# Baut die Teile der Roblox-Karte (JSON aus Lune) in Blender nach und rendert Vorschauen.
# Nur Layout-Vorschau: Roblox rendert Materialien und Licht anders.
import bpy, json, math, os, sys
from mathutils import Matrix, Vector
OUT=os.environ["OUT"]; MODE=os.environ.get("MODE","top"); ROOM=os.environ.get("ROOM","")
parts=json.load(open(os.environ["JSON"]))
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
A=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
def mesh_cube():
    me=bpy.data.meshes.new("w")
    v=[(x*.5,y*.5,z*.5) for x in(-1,1) for y in(-1,1) for z in(-1,1)]
    f=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]
    me.from_pydata(v,[],f); return me
def mesh_cyl(n=20):
    me=bpy.data.meshes.new("z")
    v=[];f=[]
    for i in range(n):
        a=2*math.pi*i/n
        v+= [(-.5,.5*math.cos(a),.5*math.sin(a)),(.5,.5*math.cos(a),.5*math.sin(a))]
    for i in range(n):
        j=(i+1)%n; f.append((2*i,2*j,2*j+1,2*i+1))
    f.append(tuple(2*i for i in range(n))[::-1]); f.append(tuple(2*i+1 for i in range(n)))
    me.from_pydata(v,[],f); return me
def mesh_ball(): 
    bpy.ops.mesh.primitive_uv_sphere_add(radius=.5,segments=16,ring_count=8); o=bpy.context.object; me=o.data; bpy.data.objects.remove(o); return me
cube,cyl=mesh_cube(),mesh_cyl()
ball=mesh_ball()
def mat(kind):
    m=bpy.data.materials.new(kind); m.use_nodes=True
    nt=m.node_tree; b=nt.nodes["Principled BSDF"]
    info=nt.nodes.new("ShaderNodeObjectInfo")
    nt.links.new(info.outputs["Color"],b.inputs["Base Color"])
    if kind=="neon":
        nt.links.new(info.outputs["Color"],b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value=6
    elif kind=="glass":
        b.inputs["Alpha"].default_value=.35; b.inputs["Roughness"].default_value=.05
    elif kind=="metal":
        b.inputs["Metallic"].default_value=.7; b.inputs["Roughness"].default_value=.38
    elif kind=="soft":
        b.inputs["Roughness"].default_value=.9
    else:
        b.inputs["Roughness"].default_value=.55
    return m
M={k:mat(k) for k in("neon","glass","metal","soft","base")}
M["flame"]=mat("neon"); M["flame"].node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value=14
M["flame"].node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value=.55
KIND={"Neon":"neon","Glass":"glass","Metal":"metal","DiamondPlate":"metal","CorrodedMetal":"metal","Fabric":"soft","Concrete":"soft","WoodPlanks":"soft","Wood":"soft","Slate":"soft","Rubber":"soft","Grass":"soft"}
def lin(c): return tuple((x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4) for x in c)
cx,cz=float(os.environ.get("CX","30")),float(os.environ.get("CZ","0"))
for p in parts:
    x,y,z=p["p"]
    if MODE=="top":
        if y>15.5 or p["n"] in("Decke","Deckenloch","Sturz","Regen","Fensterlicht","Kabel","Leitung","Kontakt"): continue
    else:
        if abs(x-cx)>40 or abs(z-cz)>40: continue
    if p["n"]=="Brandherd":
        if MODE=="top": continue
        k=p["s"][0]/1.6; import random; rr=random.Random(int(x*7+z*3))
        for n in range(9):
            fo=bpy.data.objects.new("Flamme",ball); h=(2.4+rr.random()*3.4)*k
            fo.scale=((.8+rr.random()*.9)*k,(.8+rr.random()*.9)*k,h)
            fo.location=(x+rr.uniform(-.7,.7)*k,-z+rr.uniform(-.7,.7)*k,y-.6*k+h*.5)
            fo["kind"]="flame"; fo.color=(1,.35+rr.random()*.25,.06,1); bpy.context.collection.objects.link(fo)
        ld=bpy.data.lights.new("F","POINT"); ld.color=(1,.5,.18); ld.energy=float(os.environ.get("LP","120"))*90*k; ld.shadow_soft_size=1.5
        lo=bpy.data.objects.new("F",ld); lo.location=(x,-z,y+1.5*k); bpy.context.collection.objects.link(lo)
        continue
    me={"Block":cube,"Cylinder":cyl,"Ball":ball}.get(p["sh"],cube)
    o=bpy.data.objects.new(p["n"],me)
    r=p["r"]; R=Matrix(((r[0],r[1],r[2]),(r[3],r[4],r[5]),(r[6],r[7],r[8])))
    Rb=A@R@A.transposed()
    S=Matrix.Diagonal(Vector((p["s"][0],p["s"][2],p["s"][1]))) # roblox X,Z,Y in blender local frame (x,-z,y)
    # lokale Achsen: roblox local (x,y,z) -> blender local (x,-z,y): use A in local frame too
    L=A@R@Matrix.Diagonal(Vector(p["s"]))@A.transposed()
    mw=L.to_4x4(); mw.translation=Vector((x,-z,y))
    o.matrix_world=mw
    kind=KIND.get(p["m"],"base")
    if p["t"]>.3 and kind!="neon": kind="glass"
    o["kind"]=kind
    o.color=(*lin(p["c"]),1)
    bpy.context.collection.objects.link(o)
    if p.get("l") and MODE!="top":
        l=p["l"]; ld=bpy.data.lights.new("L","POINT")
        ld.color=lin(l[:3]); ld.energy=float(os.environ.get("LP","120"))*l[3]*(l[4]/20)**2; ld.shadow_soft_size=1
        lo=bpy.data.objects.new("L",ld); lo.location=(x,-z,y-.6); bpy.context.collection.objects.link(lo)
# Materialzuweisung über Objekt-Slots (Mesh wird geteilt)
for o in bpy.data.objects:
    if o.type=="MESH":
        if not o.material_slots: pass
for me in (cube,cyl,ball):
    me.materials.append(M["base"])
for o in bpy.data.objects:
    if o.type=="MESH" and "kind" in o:
        o.material_slots[0].link="OBJECT"
        o.material_slots[0].material=M[o["kind"]]
for p,o in zip([p for p in parts],[]): pass
world=bpy.data.worlds.new("W"); sc.world=world; world.use_nodes=True
bg=world.node_tree.nodes["Background"]
sc.render.engine="CYCLES"; sc.cycles.device="CPU"
sc.cycles.use_denoising=True
sc.view_settings.view_transform="AgX"
cam=bpy.data.cameras.new("C"); co=bpy.data.objects.new("C",cam); bpy.context.collection.objects.link(co); sc.camera=co
if MODE=="top":
    bg.inputs[0].default_value=(.02,.025,.03,1); bg.inputs[1].default_value=1
    sun=bpy.data.lights.new("S","SUN"); sun.energy=3.2; sun.angle=.2
    so=bpy.data.objects.new("S",sun); so.rotation_euler=(math.radians(25),math.radians(10),0); bpy.context.collection.objects.link(so)
    cam.type="ORTHO"; cam.ortho_scale=float(os.environ.get("OS","330"))
    co.location=(cx,-cz,300); co.rotation_euler=(0,0,0)
    sc.render.resolution_x,sc.render.resolution_y=1300,1600
    sc.cycles.samples=int(os.environ.get("SPP","24"))
    import json as J
    for lab in J.loads(os.environ.get("LABELS","[]")):
        cu=bpy.data.curves.new("T","FONT"); cu.body=lab[2]; cu.size=lab[3]; cu.align_x="CENTER"; cu.align_y="CENTER"
        t=bpy.data.objects.new("T",cu); t.location=(lab[0],-lab[1],22); bpy.context.collection.objects.link(t)
        m=bpy.data.materials.new("tm"); m.use_nodes=True; nb=m.node_tree.nodes["Principled BSDF"]
        col=lab[4]; nb.inputs["Emission Color"].default_value=(*lin(col),1); nb.inputs["Emission Strength"].default_value=2.5; nb.inputs["Base Color"].default_value=(*lin(col),1)
        cu.materials.append(m)
else:
    bg.inputs[0].default_value=(.01,.012,.016,1); bg.inputs[1].default_value=1
    ex,ey,ez,tx,ty,tz=[float(v) for v in os.environ["VIEW"].split(",")]
    co.location=(ex,-ez,ey); d=Vector((tx-ex,-(tz-ez),ty-ey))
    co.rotation_euler=d.to_track_quat("-Z","Y").to_euler()
    cam.lens=float(os.environ.get("LENS","16"))
    sc.render.resolution_x,sc.render.resolution_y=1280,720
    sc.cycles.samples=int(os.environ.get("SPP","48"))
    sc.view_settings.exposure=float(os.environ.get("EXP","0"))
sc.render.filepath=OUT
bpy.ops.render.render(write_still=True)
print("ok",len(bpy.data.objects))
