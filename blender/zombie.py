# Baut einen realistischen Zombie aus dem MakeHuman-Basismesh (CC0):
# Körperform (Targets), Skelett (163 Knochen), Gewichte, Kleidung, Materialien, Pose, Render.
import bpy, bmesh, json, math, random, sys, os
HIER = os.path.dirname(os.path.abspath(__file__)) if '__file__' in globals() else os.path.join(os.getcwd(), 'blender')
from mathutils import Vector, Matrix, Euler

MH = os.path.join(HIER, 'makehuman')
OUT = sys.argv[sys.argv.index('--')+1] if '--' in sys.argv else os.path.join(HIER, 'szenen')
os.makedirs(OUT, exist_ok=True)
random.seed(13)
bpy.ops.wm.read_factory_settings(use_empty=True)

def conv(v):  # MakeHuman: Y oben, Dezimeter -> Blender: Z oben, Meter
    return Vector((v[0]*.1, -v[2]*.1, v[1]*.1))

# ---------- OBJ lesen ----------
verts, uvs, faces = [], [], []
group = None
KEEP = {'body': 'skin', 'helper-l-eye': 'eye', 'helper-r-eye': 'eye',
        'helper-upper-teeth': 'teeth', 'helper-lower-teeth': 'teeth', 'helper-tongue': 'mouth'}
for line in open(MH+'/base.obj'):
    if line.startswith('v '):
        verts.append([float(x) for x in line.split()[1:4]])
    elif line.startswith('vt '):
        uvs.append([float(x) for x in line.split()[1:3]])
    elif line.startswith('g '):
        group = line.split()[1]
    elif line.startswith('f ') and group in KEEP:
        f = []
        for c in line.split()[1:]:
            p = c.split('/')
            f.append((int(p[0])-1, int(p[1])-1 if len(p) > 1 and p[1] else -1))
        faces.append((KEEP[group], f))

# ---------- Körperform: alter, abgemagerter Mann ----------
def target(name, w):
    for line in open(f'{MH}/t/{name}.target'):
        if line[0] in '#\n':
            continue
        p = line.split()
        i = int(p[0])
        verts[i][0] += float(p[1])*w; verts[i][1] += float(p[2])*w; verts[i][2] += float(p[3])*w
target('universal-male-old-minmuscle-minweight', 1.0)
target('caucasian-male-old', 1.0)

# ---------- Mesh bauen (alle Indizes bleiben erhalten) ----------
co = [conv(v) for v in verts]
mesh = bpy.data.meshes.new('Zombie')
mesh.from_pydata(co, [], [[a for a, _ in f] for _, f in faces])
mats = {}
for name in ['skin', 'eye', 'teeth', 'mouth']:
    mats[name] = bpy.data.materials.new(name)
    mesh.materials.append(mats[name])
order = list(mats)
uvl = mesh.uv_layers.new(name='UV')
li = 0
for pi, (kind, f) in enumerate(faces):
    poly = mesh.polygons[pi]
    poly.material_index = order.index(kind)
    poly.use_smooth = True
    for k, (_, t) in enumerate(f):
        if t >= 0:
            uvl.data[poly.loop_start+k].uv = uvs[t]
body = bpy.data.objects.new('Zombie', mesh)
bpy.context.scene.collection.objects.link(body)

# ---------- Zombie-Verformung: eingefallene Wangen, tiefe Augenhöhlen ----------
def joint(name):
    idx = skel['joints'][name]
    return sum((co[i] for i in idx), Vector())/len(idx)
skel = json.load(open(MH+'/default.mhskel'))
head_c = joint('head____tail')*.35 + joint('head____head')*.65
eyeL, eyeR = joint('eye.L____head'), joint('eye.R____head')
for i, v in enumerate(mesh.vertices):
    p = v.co
    for e, s in ((eyeL, 1), (eyeR, -1)):
        # Wangen unter dem Auge nach innen
        cheek = e + Vector((s*.012, -.005, -.045))
        d = (p-cheek).length
        if d < .03:
            p.x -= s*.006*(1-d/.03)**2
        # Augenhöhle leicht vertieft (Brauenbogen bleibt)
        d = (p-(e+Vector((0, -.006, .004)))).length
        if d < .022 and p.y < e.y:
            p.y += .003*(1-d/.022)
mesh.update()

# ---------- Skelett ----------
arm = bpy.data.armatures.new('Rig')
rig = bpy.data.objects.new('Rig', arm)
bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='EDIT')
for name, b in skel['bones'].items():
    eb = arm.edit_bones.new(name)
    eb.head = joint(b['head']); eb.tail = joint(b['tail'])
    if (eb.tail-eb.head).length < 1e-4:
        eb.tail = eb.head+Vector((0, 0, .01))
for name, b in skel['bones'].items():
    if b['parent']:
        arm.edit_bones[name].parent = arm.edit_bones[b['parent']]
bpy.ops.object.mode_set(mode='OBJECT')

# ---------- Gewichte ----------
W = json.load(open(MH+'/default_weights.mhw'))['weights']
n = len(mesh.vertices)
for bone, lst in W.items():
    vg = body.vertex_groups.new(name=bone)
    for i, w in lst:
        if i < n:
            vg.add([i], w, 'REPLACE')
mod = body.modifiers.new('Rig', 'ARMATURE'); mod.object = rig
body.parent = rig

# ---------- Lose Hilfsvertices entfernen ----------
bm = bmesh.new(); bm.from_mesh(mesh)
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
bm.to_mesh(mesh); bm.free()

# ---------- Kleidung: Patientenhemd und Hose aus der Körperoberfläche ----------
def garment(name, test, push, color, tear, smooth=0):
    bm = bmesh.new(); bm.from_mesh(mesh)
    bm.verts.ensure_lookup_table()
    sk = [f for f in bm.faces if f.material_index == 0 and all(test(v.co) for v in f.verts)]
    keep = set(sk)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f not in keep], context='FACES')
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    rnd = random.Random(len(name))
    # Anatomie glätten: Stoff liegt nicht in jeder Muskelrille
    for _ in range(smooth):
        bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.normal_update()
    for v in bm.verts:
        v.co += v.normal*(push+.006*math.sin(v.co.z*70+v.co.x*40)+.003*rnd.random())
        v.co.z -= .01*max(0, 1-(v.co.z-knee)/.5)
    # Risse: ein paar Flächen am Saum entfernen
    bm.faces.ensure_lookup_table()
    holes = [f for f in bm.faces if tear(f.calc_center_median()) and rnd.random() < .55]
    bmesh.ops.delete(bm, geom=holes, context='FACES')
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    m = bpy.data.materials.new(name); me.materials.append(m)
    ob.parent = rig
    # Gewichte vom Körper übernehmen
    for vg in body.vertex_groups: ob.vertex_groups.new(name=vg.name)
    dt = ob.modifiers.new('Gewichte', 'DATA_TRANSFER'); dt.object = body
    dt.use_vert_data = True; dt.data_types_verts = {'VGROUP_WEIGHTS'}
    dt.layers_vgroup_select_src = 'ALL'; dt.layers_vgroup_select_dst = 'NAME'
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.modifier_apply(modifier='Gewichte')
    am = ob.modifiers.new('Rig', 'ARMATURE'); am.object = rig
    sol = ob.modifiers.new('Dicke', 'SOLIDIFY'); sol.thickness = .0025; sol.offset = 1
    return ob, m

hip = joint('pelvis.L____head').z
knee = joint('lowerleg01.L____head').z
shoulder = joint('upperarm01.L____head')
neck = joint('neck01____head').z
gown, gownMat = garment('Hemd', lambda p: p.z > knee+.12 and p.z < neck-.015 and
                        (abs(p.x) < abs(shoulder.x)+.16 or p.z > shoulder.z-.2),
                        .028, None, lambda c: c.z < knee+.2 or abs(c.x) > abs(shoulder.x)+.13, 6)
pants, pantsMat = garment('Hose', lambda p: p.z < hip+.06 and p.z > knee-.22 and abs(p.x) < .25,
                          .016, None, lambda c: c.z < knee-.15, 3)

# Oberlippe leicht hochgezogen (Zähne frei), Unterlippe etwas zurück
for v in mesh.vertices:
    c_ = v.co
    if abs(c_.x) < .03 and c_.y < -.134 and .7155 < c_.z < .734:
        f_ = (1-abs(c_.x)/.03)*(1-(c_.z-.7155)/.0185)
        c_.z += .0032*f_; c_.y += .0015*f_
    if abs(c_.x) < .03 and c_.y < -.134 and .698 < c_.z < .7155:
        f_ = (1-abs(c_.x)/.03)*(1-(.7155-c_.z)/.0175)
        c_.z -= .0015*f_
mesh.update()
# ---------- Zähne: einzelne, vergilbte Zähne statt des Hilfsgitters ----------
gH, gJ = body.vertex_groups['head'], body.vertex_groups['jaw']
bm = bmesh.new(); bm.from_mesh(mesh)
bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index == 2], context='FACES')
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
bm.to_mesh(mesh); bm.free()
tb = bmesh.new(); tuv = tb.loops.layers.uv.new('UV'); upper_verts = set()
rt = random.Random(5)
for upper in (True, False):
    y0, y1, a, n = (-.1398, -.088, .032, 14) if upper else (-.1362, -.087, .03, 14)
    for k in range(n):
        s_ = (k+.5)/n*2-1; th = s_*1.32; side = abs(s_)
        x = a*math.sin(th)/math.sin(1.32); y = y0+(y1-y0)*(1-math.cos(th))/(1-math.cos(1.32))
        if rt.random() < .14: continue                      # fehlender Zahn
        w = .0068+.0032*side; d = .0055+.004*side
        h = (.0125 if side < .45 else .0095)*(.55 if rt.random() < .12 else 1)*(1 if upper else .85)
        zc = (.7095+h/2) if upper else (.7085-h/2)
        g = bmesh.ops.create_icosphere(tb, subdivisions=1, radius=.5)
        vs = g['verts']; ang = math.atan2(math.cos(th)*a, math.sin(th)*(y1-y0)*1.0) if False else -th
        Rm = Matrix.Rotation(ang, 3, 'Z') @ Matrix.Rotation(rt.uniform(-.12, .12), 3, 'X')
        for v in vs:
            v.co = Rm @ Vector((v.co.x*w, v.co.y*d, v.co.z*h)) + Vector((x, y, zc))
            if upper: upper_verts.add(v)
for f in tb.faces:
    f.material_index = 0; f.smooth = True
    for l in f.loops:
        l[tuv].uv = (.68+.058*(l.vert.co.x/.075+.5), .878+.04*min(1, max(0, (l.vert.co.z-.69)/.05)))
teeth_me = bpy.data.meshes.new('Zaehne'); up_idx = [v.index for v in tb.verts if v in upper_verts]
tb.verts.index_update(); up_idx = [v.index for v in tb.verts if v in upper_verts]
tb.to_mesh(teeth_me); tb.free()
teeth = bpy.data.objects.new('Zaehne', teeth_me); bpy.context.scene.collection.objects.link(teeth)
teeth_me.materials.append(mats['teeth']); teeth.parent = rig
vh = teeth.vertex_groups.new(name='head'); vj = teeth.vertex_groups.new(name='jaw')
upset = set(up_idx)
vh.add([i for i in range(len(teeth_me.vertices)) if i in upset], 1, 'REPLACE')
vj.add([i for i in range(len(teeth_me.vertices)) if i not in upset], 1, 'REPLACE')
teeth.modifiers.new('Rig', 'ARMATURE').object = rig

# ---------- Haare: dünne, graue Haarkarten (Alpha-Textur), Glatze oben ----------
TEXOUT = os.path.join(HIER, '..', 'assets', 'modelle', 'zombie-patient'); os.makedirs(TEXOUT, exist_ok=True)
def hair_texture(path, S=512):
    import numpy as np
    r = np.random.default_rng(3)
    col = np.zeros((S, S, 3)); al = np.zeros((S, S))
    vv = np.arange(S)/S
    for _ in range(110):
        x0 = r.uniform(0, S); amp = r.uniform(1, 6); fr = r.uniform(2, 7); ph = r.uniform(0, 6.3)
        tip = r.uniform(.45, 1.0); th = r.uniform(.6, 1.6)
        c = np.array([.86, .84, .78])*r.uniform(.7, 1.1) if r.random() > .2 else np.array([.42, .4, .36])
        xs = x0+amp*np.sin(vv*fr+ph)+r.uniform(-8, 8)*vv**2
        for yi in range(S):
            if vv[yi] > tip: break
            fade = min(1, (tip-vv[yi])/.15)*min(1, vv[yi]/.04+.3)
            for xi in range(int(xs[yi]-2), int(xs[yi]+3)):
                cov = max(0, 1-abs(xi-xs[yi])/th)*fade
                xm = xi % S
                if cov > al[yi, xm]:
                    al[yi, xm] = cov; col[yi, xm] = np.minimum(1, c*(.7+.3*vv[yi]))
    img = bpy.data.images.new('Haar', S, S, alpha=True)
    px = np.dstack([col, al]).astype(np.float32)          # Zeile 0 = Wurzel (v=0)
    img.pixels.foreach_set(px.ravel()); img.filepath_raw = path; img.file_format = 'PNG'; img.save()
    return img
hair_img = hair_texture(os.path.join(TEXOUT, 'haar_farbe.png'))
hc = joint('head____head')*.45+joint('head____tail')*.55
eyeZ, eyeY = (eyeL.z+eyeR.z)/2, (eyeL.y+eyeR.y)/2
hidx = gH.index
roots = []
for p in mesh.polygons:
    if p.material_index != 0: continue
    c = p.center; nn = p.normal
    wh = sum(g.weight for vi in p.vertices for g in mesh.vertices[vi].groups if g.group == hidx)/len(p.vertices)
    if wh < .85 or c.z < eyeZ-.035 or c.y < eyeY+.05 or nn.z < -.35: continue
    if abs(c.x) > .062 and c.z < eyeZ+.035 and c.y < -.005: continue        # Ohren frei
    top = c.z > hc.z+.03 and c.y < hc.y+.03
    dens = .12 if top else (1.0 if c.z < hc.z+.02 else .5)
    cnt = dens*p.area/.00004; cnt = int(cnt)+(rt.random() < cnt % 1)
    for _ in range(cnt):
        q = c.lerp(mesh.vertices[rt.choice(p.vertices)].co, rt.random()*.8)
        roots.append((q, nn.copy(), top))
hb = bmesh.new(); huv = hb.loops.layers.uv.new('UV')
down = Vector((0, 0, -1)); back = Vector((0, 1, 0))
for c, nn, top in roots:
    L = rt.uniform(.05, .09) if top else rt.uniform(.03, .06)
    flow = (back*.75+down*.25) if top else (down*.8+back*.35+Vector((rt.uniform(-.2, .2), 0, 0)))
    d = (flow-nn*flow.dot(nn)).normalized()
    wa = nn.cross(d).normalized(); W = rt.uniform(.014, .024)
    r0 = (c-hc).length; pts = []
    for k in range(4):
        t = k/3
        q = c+nn*(.0015+.003*t)+d*L*t+down*L*.3*t*t
        rq = (q-hc).length
        if rq < r0+.001: q = hc+(q-hc)*(r0+.001)/rq
        pts.append(q)
    u0 = rt.uniform(0, .75)
    for side in (1, -1):                                  # doppelseitig
        row = []
        for k, q in enumerate(pts):
            ww = W*(1-.35*k/3)
            row.append((hb.verts.new(q-wa*ww/2), hb.verts.new(q+wa*ww/2), k/3))
        for k in range(3):
            a0, b0, v0 = row[k]; a1, b1, v1 = row[k+1]
            quad = (a0, b0, b1, a1) if side > 0 else (b0, a0, a1, b1)
            f = hb.faces.new(quad); f.smooth = True
            uvs_ = ((u0, v0), (u0+.25, v0), (u0+.25, v1), (u0, v1)) if side > 0 else ((u0+.25, v0), (u0, v0), (u0, v1), (u0+.25, v1))
            for l, uvv in zip(f.loops, uvs_): l[huv].uv = uvv
hair_me = bpy.data.meshes.new('Haare'); hb.to_mesh(hair_me); hb.free()
hair = bpy.data.objects.new('Haare', hair_me); bpy.context.scene.collection.objects.link(hair)
hair.parent = rig; hv = hair.vertex_groups.new(name='head'); hv.add(list(range(len(hair_me.vertices))), 1, 'REPLACE')
hair.modifiers.new('Rig', 'ARMATURE').object = rig
hairMat = bpy.data.materials.new('Haar'); hair_me.materials.append(hairMat)

# Bartstoppeln-Zone (grau, Kinn, Wangen, Oberlippe) im Alpha-Kanal der Zonenfarbe


# ---------- Materialien ----------
def nodes(m):
    m.use_nodes = True
    nt = m.node_tree
    for nd in list(nt.nodes):
        if nd.type != 'OUTPUT_MATERIAL': nt.nodes.remove(nd)
    return nt, nt.nodes['Material Output']

def bsdf(nt, out):
    b = nt.nodes.new('ShaderNodeBsdfPrincipled'); nt.links.new(b.outputs[0], out.inputs[0]); return b

# Zonen als Vertexfarbe: Augenringe, Blut um Mund und Hals, Biss am Hals, dunkle Fingerspitzen
zone = mesh.color_attributes.new('Zone', 'FLOAT_COLOR', 'POINT')
mouth = joint('jaw____tail')
bite = joint('neck02____head')+Vector((.045, -.03, 0))
wound = min((v.co for v in mesh.vertices), key=lambda q: (q-(eyeR+Vector((-.012, -.02, .055)))).length).copy()
fingertips = [joint(f'finger{k}-3.{s}____tail') for k in range(1, 6) for s in 'LR']
for i, v in enumerate(mesh.vertices):
    p = v.co
    socket = max(0, 1-min((p-eyeL).length, (p-eyeR).length)/.028)
    blood = max(0, 1-(p-mouth).length/.06)*(1 if p.z < mouth.z+.01 else .3)
    blood = max(blood, max(0, 1-(p-bite).length/.05), max(0, 1-(p-wound).length/.022))
    drip = max(0, 1-abs(p.x-bite.x)/.02)*(1 if bite.z-.25 < p.z < bite.z else 0)*(.5+.5*math.sin(p.z*60))
    tips = max(max(0, 1-(p-t).length/.025) for t in fingertips)
    bz = 0.0
    if p.y < head_c.y-.035 and eyeZ-.115 < p.z < eyeZ-.042 and mesh.vertices[i].groups and (p-mouth).length > .016:
        bz = min(1, max(0, 1-abs(p.x)/.075)*3)*min(1, (eyeZ-.042-p.z)/.02)
    zone.data[i].color = (socket, min(1, blood+drip*.6), tips, bz)

def skin_material(m):
    nt, out = nodes(m)
    b = bsdf(nt, out)
    L = nt.links.new
    tex = nt.nodes.new('ShaderNodeTexCoord')
    attr = nt.nodes.new('ShaderNodeAttribute'); attr.attribute_name = 'Zone'
    sep = nt.nodes.new('ShaderNodeSeparateColor'); L(attr.outputs['Color'], sep.inputs[0])
    # Fleckige, blasse Haut
    mott = nt.nodes.new('ShaderNodeTexNoise'); mott.inputs['Scale'].default_value = 18; mott.inputs['Detail'].default_value = 8
    L(tex.outputs['Object'], mott.inputs['Vector'])
    ramp = nt.nodes.new('ShaderNodeValToRGB'); L(mott.outputs['Fac'], ramp.inputs[0])
    ramp.color_ramp.elements[0].color = (.16, .15, .12, 1); ramp.color_ramp.elements[0].position = .35
    ramp.color_ramp.elements[1].color = (.26, .24, .2, 1); ramp.color_ramp.elements[1].position = .7
    e = ramp.color_ramp.elements.new(.5); e.color = (.22, .17, .17, 1)
    blot = nt.nodes.new('ShaderNodeTexNoise'); blot.inputs['Scale'].default_value = 3.2; blot.inputs['Detail'].default_value = 3
    L(tex.outputs['Object'], blot.inputs['Vector'])
    br = nt.nodes.new('ShaderNodeValToRGB'); L(blot.outputs['Fac'], br.inputs[0])
    br.color_ramp.elements[0].position = .38; br.color_ramp.elements[0].color = (.19, .18, .1, 1)
    br.color_ramp.elements[1].position = .66; br.color_ramp.elements[1].color = (.15, .085, .11, 1)
    bmx = nt.nodes.new('ShaderNodeMix'); bmx.data_type = 'RGBA'; bmx.inputs['Factor'].default_value = .55
    L(ramp.outputs['Color'], bmx.inputs[6]); L(br.outputs['Color'], bmx.inputs[7])
    # Adern
    vein = nt.nodes.new('ShaderNodeTexWave'); vein.wave_type = 'RINGS'; vein.inputs['Scale'].default_value = 5
    vein.inputs['Distortion'].default_value = 30; vein.inputs['Detail'].default_value = 6
    L(tex.outputs['Object'], vein.inputs['Vector'])
    vr = nt.nodes.new('ShaderNodeValToRGB'); L(vein.outputs['Fac'], vr.inputs[0])
    vr.color_ramp.elements[0].position = .0; vr.color_ramp.elements[0].color = (1, 1, 1, 1)
    vr.color_ramp.elements[1].position = .06; vr.color_ramp.elements[1].color = (0, 0, 0, 1)
    vmix = nt.nodes.new('ShaderNodeMix'); vmix.data_type = 'RGBA'; vmix.blend_type = 'MULTIPLY'
    L(vr.outputs['Color'], vmix.inputs['Factor']); vmix.inputs['Factor'].default_value = .4
    L(bmx.outputs[2], vmix.inputs[6]); vmix.inputs[7].default_value = (.3, .42, .5, 1)
    vfac = nt.nodes.new('ShaderNodeMath'); vfac.operation = 'MULTIPLY'; vfac.inputs[1].default_value = .22
    L(vr.outputs['Color'], vfac.inputs[0]); L(vfac.outputs[0], vmix.inputs['Factor'])
    # Augenringe
    sock = nt.nodes.new('ShaderNodeMix'); sock.data_type = 'RGBA'
    L(sep.outputs[0], sock.inputs['Factor']); L(vmix.outputs[2], sock.inputs[6]); sock.inputs[7].default_value = (.05, .02, .025, 1)
    # Dunkle Fingerspitzen
    tip = nt.nodes.new('ShaderNodeMix'); tip.data_type = 'RGBA'
    L(sep.outputs[2], tip.inputs['Factor']); L(sock.outputs[2], tip.inputs[6]); tip.inputs[7].default_value = (.04, .025, .02, 1)
    # Blut mit Rauschen ausfransen
    bn = nt.nodes.new('ShaderNodeTexNoise'); bn.inputs['Scale'].default_value = 60
    L(tex.outputs['Object'], bn.inputs['Vector'])
    bm_ = nt.nodes.new('ShaderNodeMath'); bm_.operation = 'MULTIPLY'; L(sep.outputs[1], bm_.inputs[0]); L(bn.outputs['Fac'], bm_.inputs[1])
    bc = nt.nodes.new('ShaderNodeMath'); bc.operation = 'GREATER_THAN'; bc.inputs[1].default_value = .22; L(bm_.outputs[0], bc.inputs[0])
    bl = nt.nodes.new('ShaderNodeMix'); bl.data_type = 'RGBA'
    L(bc.outputs[0], bl.inputs['Factor']); L(tip.outputs[2], bl.inputs[6])
    clot = nt.nodes.new('ShaderNodeMix'); clot.data_type = 'RGBA'; L(bn.outputs['Fac'], clot.inputs['Factor'])
    clot.inputs[6].default_value = (.11, .008, .006, 1); clot.inputs[7].default_value = (.018, .003, .002, 1)
    L(clot.outputs[2], bl.inputs[7])
    st = nt.nodes.new('ShaderNodeTexNoise'); st.inputs['Scale'].default_value = 2600; L(tex.outputs['Object'], st.inputs['Vector'])
    sm = nt.nodes.new('ShaderNodeMath'); sm.operation = 'MULTIPLY'; L(attr.outputs['Alpha'], sm.inputs[0]); L(st.outputs['Fac'], sm.inputs[1])
    sg = nt.nodes.new('ShaderNodeMath'); sg.operation = 'GREATER_THAN'; sg.inputs[1].default_value = .42; L(sm.outputs[0], sg.inputs[0])
    sf = nt.nodes.new('ShaderNodeMath'); sf.operation = 'MULTIPLY'; sf.inputs[1].default_value = .7; L(sg.outputs[0], sf.inputs[0])
    stub = nt.nodes.new('ShaderNodeMix'); stub.data_type = 'RGBA'; L(sf.outputs[0], stub.inputs['Factor'])
    L(bl.outputs[2], stub.inputs[6]); stub.inputs[7].default_value = (.33, .32, .3, 1)
    L(stub.outputs[2], b.inputs['Base Color'])
    # Rauheit: Blut glänzt feucht, Haut matt-speckig
    rr = nt.nodes.new('ShaderNodeMapRange'); L(bc.outputs[0], rr.inputs[0])
    rr.inputs[3].default_value = .52; rr.inputs[4].default_value = .2
    L(rr.outputs[0], b.inputs['Roughness'])
    b.inputs['Subsurface Weight'].default_value = .12
    b.inputs['Subsurface Radius'].default_value = (1, .35, .25)
    b.inputs['Subsurface Scale'].default_value = .004
    # Poren und Falten
    pore = nt.nodes.new('ShaderNodeTexNoise'); pore.inputs['Scale'].default_value = 900; L(tex.outputs['Object'], pore.inputs['Vector'])
    wr = nt.nodes.new('ShaderNodeTexNoise'); wr.inputs['Scale'].default_value = 140; wr.inputs['Detail'].default_value = 4
    L(tex.outputs['Object'], wr.inputs['Vector'])
    add = nt.nodes.new('ShaderNodeMath'); add.operation = 'ADD'; L(pore.outputs['Fac'], add.inputs[0]); L(wr.outputs['Fac'], add.inputs[1])
    bump = nt.nodes.new('ShaderNodeBump'); bump.inputs['Strength'].default_value = .1; bump.inputs['Distance'].default_value = .0006
    wb = nt.nodes.new('ShaderNodeMath'); wb.operation = 'MULTIPLY_ADD'; L(bm_.outputs[0], wb.inputs[0]); wb.inputs[1].default_value = 2.5
    L(add.outputs[0], wb.inputs[2]); L(wb.outputs[0], bump.inputs['Height']); L(bump.outputs[0], b.inputs['Normal'])

def cloth_material(m, base, dirt):
    nt, out = nodes(m)
    b = bsdf(nt, out); L = nt.links.new
    tex = nt.nodes.new('ShaderNodeTexCoord')
    weave = nt.nodes.new('ShaderNodeTexWave'); weave.inputs['Scale'].default_value = 600; L(tex.outputs['Object'], weave.inputs['Vector'])
    grime = nt.nodes.new('ShaderNodeTexNoise'); grime.inputs['Scale'].default_value = 7; grime.inputs['Detail'].default_value = 10
    L(tex.outputs['Object'], grime.inputs['Vector'])
    gr = nt.nodes.new('ShaderNodeValToRGB'); L(grime.outputs['Fac'], gr.inputs[0])
    gr.color_ramp.elements[0].position = .45; gr.color_ramp.elements[0].color = base
    gr.color_ramp.elements[1].position = .75; gr.color_ramp.elements[1].color = dirt
    blood = nt.nodes.new('ShaderNodeTexNoise'); blood.inputs['Scale'].default_value = 3.5; blood.inputs['Detail'].default_value = 12
    L(tex.outputs['Object'], blood.inputs['Vector'])
    bt = nt.nodes.new('ShaderNodeMath'); bt.operation = 'GREATER_THAN'; bt.inputs[1].default_value = .64; L(blood.outputs['Fac'], bt.inputs[0])
    mx = nt.nodes.new('ShaderNodeMix'); mx.data_type = 'RGBA'; L(bt.outputs[0], mx.inputs['Factor'])
    L(gr.outputs['Color'], mx.inputs[6]); mx.inputs[7].default_value = (.12, .01, .008, 1)
    L(mx.outputs[2], b.inputs['Base Color'])
    b.inputs['Roughness'].default_value = .88
    b.inputs['Sheen Weight'].default_value = .4
    bump = nt.nodes.new('ShaderNodeBump'); bump.inputs['Strength'].default_value = .25; bump.inputs['Distance'].default_value = .0004
    L(weave.outputs['Fac'], bump.inputs['Height']); L(bump.outputs[0], b.inputs['Normal'])

skin_material(mats['skin'])
nt, out = nodes(mats['eye']); b = bsdf(nt, out); b.inputs['Base Color'].default_value = (.55, .5, .38, 1); b.inputs['Roughness'].default_value = .05
b.inputs['Coat Weight'].default_value = 1
nt, out = nodes(mats['teeth']); b = bsdf(nt, out); b.inputs['Base Color'].default_value = (.52, .43, .27, 1); b.inputs['Roughness'].default_value = .25
nt, out = nodes(mats['mouth']); b = bsdf(nt, out); b.inputs['Base Color'].default_value = (.12, .02, .02, 1); b.inputs['Roughness'].default_value = .3
nt, out = nodes(hairMat); b = bsdf(nt, out)
ht = nt.nodes.new('ShaderNodeTexImage'); ht.image = hair_img
nt.links.new(ht.outputs['Color'], b.inputs['Base Color']); nt.links.new(ht.outputs['Alpha'], b.inputs['Alpha'])
b.inputs['Roughness'].default_value = .55; b.inputs['Coat Weight'].default_value = .0
cloth_material(gownMat, (.16, .23, .25, 1), (.07, .07, .05, 1))
cloth_material(pantsMat, (.1, .11, .12, 1), (.04, .035, .03, 1))

# ---------- Pose: vorgebeugt, Arme ausgestreckt, Kopf schief, Kiefer offen ----------
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='POSE')
def turn(name, axis, deg):
    pb = rig.pose.bones[name]
    bpy.context.view_layer.update()
    h = pb.head.copy()
    R = Matrix.Translation(h) @ Matrix.Rotation(math.radians(deg), 4, axis) @ Matrix.Translation(-h)
    pb.matrix = R @ pb.matrix
    bpy.context.view_layer.update()
POSE = json.loads(os.environ.get('POSE', '[]')) or [
    ['spine03', 'X', 14], ['spine01', 'X', 6], ['neck01', 'X', -18], ['head', 'Y', 16], ['head', 'X', -6],
    ['jaw', 'X', 16],
    ['upperleg01.R', 'X', 18], ['lowerleg01.R', 'X', -30], ['upperleg01.L', 'X', -8],
    ['clavicle.L', 'X', 10], ['clavicle.R', 'X', 6]]
for name, ax, deg in POSE:
    if name in rig.pose.bones and ax in 'XYZ': turn(name, ax, deg)
def aim(name, d):
    pb = rig.pose.bones[name]
    bpy.context.view_layer.update()
    h = pb.head.copy(); cur = (pb.tail-pb.head).normalized()
    q = cur.rotation_difference(Vector(d).normalized())
    pb.matrix = Matrix.Translation(h) @ q.to_matrix().to_4x4() @ Matrix.Translation(-h) @ pb.matrix
    bpy.context.view_layer.update()
AIM = [['upperarm01.L', (.32, -.92, -.12)], ['lowerarm01.L', (.12, -.97, .05)],
       ['upperarm01.R', (-.2, -.78, -.55)], ['lowerarm01.R', (-.05, -.9, -.35)]]
for name, d in AIM: aim(name, d)
# Finger gekrümmt
for s in 'LR':
    for k in range(2, 6):
        for j in (1, 2, 3):
            n = f'finger{k}-{j}.{s}'
            if n in rig.pose.bones: turn(n, 'X', 22+j*8)
bpy.ops.object.mode_set(mode='OBJECT')

# Kopfposition für die Kamera merken
bpy.context.view_layer.update()
hp = rig.matrix_world @ rig.pose.bones['head'].head
bpy.context.scene['kopf'] = list(hp)
bpy.ops.wm.save_as_mainfile(filepath=OUT+'/zombie.blend')
print('zaehne', len(teeth_me.polygons), 'haarkarten', len(roots), 'haar-polys', len(hair_me.polygons))
print('verts', len(mesh.vertices), 'faces', len(mesh.polygons), 'bones', len(arm.bones))
