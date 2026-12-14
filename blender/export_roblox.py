# Macht aus blender/szenen/zombie.blend ein Roblox-taugliches Paket:
#   - Ruheposition, Skelett auf ~70 Spielknochen reduziert (Gesicht/Zunge/Zehen zusammengelegt)
#   - Zähne in den Körper übernommen, Kleidung geschlossen (Solidify angewendet)
#   - Texturen gebacken (Farbe, Normal, Rauheit, 1024 px) aus den prozeduralen Materialien
#   - Polygone reduziert (jedes Teil < 20 000 Dreiecke), max. 4 Knochen je Vertex
#   - Export: assets/modelle/zombie-patient/zombie_patient.fbx + PNG-Texturen
# Aufruf (aus dem Repo-Ordner): python blender/export_roblox.py   (bpy 5.x) oder blender -b -P ...
import bpy, os, math, sys
HIER = os.path.dirname(os.path.abspath(__file__)) if '__file__' in globals() else os.path.join(os.getcwd(), 'blender')
from mathutils import Matrix
SRC = os.path.join(HIER, 'szenen', 'zombie.blend')
OUT = os.path.join(HIER, '..', 'assets', 'modelle', 'zombie-patient')
RES = int(os.environ.get('RES', '1024'))
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=SRC)
sc = bpy.context.scene
rig = bpy.data.objects['Rig']; body = bpy.data.objects['Zombie']
teeth = bpy.data.objects['Zaehne']; gown = bpy.data.objects['Hemd']; pants = bpy.data.objects['Hose']; hair = bpy.data.objects['Haare']

def activate(ob, *others):
    if bpy.context.object and bpy.context.object.mode != 'OBJECT':
        bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.object.select_all(action='DESELECT')
    for o in (ob,)+others: o.select_set(True)
    bpy.context.view_layer.objects.active = ob

# ---------- 1. Ruheposition ----------
for pb in rig.pose.bones: pb.matrix_basis = Matrix()
bpy.context.view_layer.update()

# ---------- 2. Spielskelett ----------
KEEP = {'root', 'spine01', 'spine02', 'spine03', 'spine04', 'spine05', 'neck01', 'neck02', 'neck03', 'head', 'jaw',
        'eye.L', 'eye.R'}
for s in 'LR':
    KEEP |= {f'{n}.{s}' for n in ('pelvis', 'upperleg01', 'upperleg02', 'lowerleg01', 'lowerleg02', 'foot', 'toe1-1',
                                  'clavicle', 'shoulder01', 'upperarm01', 'upperarm02', 'lowerarm01', 'lowerarm02', 'wrist')}
    KEEP |= {f'finger{k}-{j}.{s}' for k in range(1, 6) for j in (1, 2, 3)}
def target(name):
    b = rig.data.bones[name]
    while b.name not in KEEP: b = b.parent
    return b.name
merge = {b.name: target(b.name) for b in rig.data.bones if b.name not in KEEP}
# Zungen- und Unterlippenknochen hängen am Kiefer, Zehen am Fuß: über die Elternkette automatisch richtig.

# ---------- 3. Zähne in den Körper, Kleidung schließen ----------
for ob in (body, teeth, gown, pants, hair):
    for m in list(ob.modifiers):
        if m.type == 'ARMATURE': ob.modifiers.remove(m)
activate(gown); bpy.ops.object.modifier_apply(modifier='Dicke')
activate(pants); bpy.ops.object.modifier_apply(modifier='Dicke')
activate(body, teeth); bpy.ops.object.join()

def merge_groups(ob):
    vg = ob.vertex_groups
    for src, dst in merge.items():
        if src not in vg: continue
        s, d = vg[src], vg.get(dst) or vg.new(name=dst)
        for v in ob.data.vertices:
            for g in v.groups:
                if g.group == s.index and g.weight > 0:
                    d.add([v.index], g.weight, 'ADD')
        vg.remove(s)
for ob in (body, gown, pants, hair): merge_groups(ob)

activate(rig); bpy.ops.object.mode_set(mode='EDIT')
for name in merge: rig.data.edit_bones.remove(rig.data.edit_bones[name])
bpy.ops.object.mode_set(mode='OBJECT')
print('Knochen:', len(rig.data.bones))

# ---------- 4. Texturen backen (volle Auflösung, Ruheposition) ----------
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'
sc.cycles.samples = int(os.environ.get('BAKESAMPLES', '16'))
sc.render.bake.margin = 8
def bake_set(ob, prefix):
    imgs = {}
    for kind in ('farbe', 'normal', 'rauheit'):
        img = bpy.data.images.new(f'{prefix}_{kind}', RES, RES, alpha=False)
        if kind != 'farbe': img.colorspace_settings.name = 'Non-Color'
        imgs[kind] = img
    for kind, btype in (('farbe', 'DIFFUSE'), ('rauheit', 'ROUGHNESS'), ('normal', 'NORMAL')):
        nodes_ = []
        for m in ob.data.materials:
            nt = m.node_tree
            n = nt.nodes.new('ShaderNodeTexImage'); n.image = imgs[kind]
            nt.nodes.active = n; nodes_.append((nt, n))
        activate(ob)
        if btype == 'DIFFUSE':
            bpy.ops.object.bake(type='DIFFUSE', pass_filter={'COLOR'}, use_clear=True)
        else:
            bpy.ops.object.bake(type=btype, use_clear=True)
        for nt, n in nodes_: nt.nodes.remove(n)
        p = os.path.join(OUT, f'{prefix}_{kind}.png')
        imgs[kind].filepath_raw = p; imgs[kind].file_format = 'PNG'; imgs[kind].save()
        print('gebacken', p)
    return imgs
baked = {}
if os.environ.get('NOBAKE') != '1':
    baked['koerper'] = bake_set(body, 'koerper')
    baked['hemd'] = bake_set(gown, 'hemd')
    baked['hose'] = bake_set(pants, 'hose')

# ---------- 5. Polygone reduzieren, Gewichte begrenzen ----------
def tris(ob): return sum(len(p.vertices)-2 for p in ob.data.polygons)
LIMIT = 19000
for ob in (body, gown, pants, hair):
    t = tris(ob)
    if t > LIMIT:
        d = ob.modifiers.new('Weniger', 'DECIMATE'); d.ratio = (LIMIT*.97)/t
        activate(ob); bpy.ops.object.modifier_apply(modifier='Weniger')
    tr = ob.modifiers.new('Dreiecke', 'TRIANGULATE'); activate(ob); bpy.ops.object.modifier_apply(modifier='Dreiecke')
    activate(ob)
    bpy.ops.object.vertex_group_limit_total(group_select_mode='ALL', limit=4)
    bpy.ops.object.vertex_group_normalize_all(group_select_mode='ALL', lock_active=False)
    print(ob.name, 'Dreiecke', tris(ob), 'Vertices', len(ob.data.vertices))
    am = ob.modifiers.new('Rig', 'ARMATURE'); am.object = rig

# ---------- 6. Spielmaterialien (nur Bildtexturen, wie SurfaceAppearance) ----------
def game_material(ob, name, imgs=None, color=None, alpha=None):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = nt.nodes['Principled BSDF']
    if imgs:
        c = nt.nodes.new('ShaderNodeTexImage'); c.image = imgs['farbe']; nt.links.new(c.outputs[0], b.inputs['Base Color'])
        r = nt.nodes.new('ShaderNodeTexImage'); r.image = imgs['rauheit']; nt.links.new(r.outputs[0], b.inputs['Roughness'])
        n = nt.nodes.new('ShaderNodeTexImage'); n.image = imgs['normal']
        nm = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(n.outputs[0], nm.inputs['Color']); nt.links.new(nm.outputs[0], b.inputs['Normal'])
    if alpha:
        c = nt.nodes.new('ShaderNodeTexImage'); c.image = alpha
        nt.links.new(c.outputs['Color'], b.inputs['Base Color']); nt.links.new(c.outputs['Alpha'], b.inputs['Alpha'])
        b.inputs['Roughness'].default_value = .6
    ob.data.materials.clear(); ob.data.materials.append(m)
    for p in ob.data.polygons: p.material_index = 0
if baked:
    game_material(body, 'Koerper', baked['koerper'])
    game_material(gown, 'Hemd', baked['hemd'])
    game_material(pants, 'Hose', baked['hose'])
    hair_img = bpy.data.images.load(os.path.join(OUT, 'haar_farbe.png'))
    game_material(hair, 'Haare', alpha=hair_img)

# ---------- 7. Export ----------
body.name = 'Koerper'; gown.name = 'Hemd'; pants.name = 'Hose'; hair.name = 'Haare'; rig.name = 'ZombiePatient'
for ob in list(sc.objects):
    if ob not in (rig, body, gown, pants, hair): bpy.data.objects.remove(ob)
activate(rig, body, gown, pants, hair)
fbx = os.path.join(OUT, 'zombie_patient.fbx')
bpy.ops.export_scene.fbx(filepath=fbx, use_selection=True, object_types={'ARMATURE', 'MESH'},
                         add_leaf_bones=False, use_armature_deform_only=False, bake_anim=False,
                         mesh_smooth_type='FACE', path_mode='STRIP', axis_forward='-Z', axis_up='Y',
                         apply_scale_options='FBX_SCALE_ALL', global_scale=1.0)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HIER, 'szenen', 'zombie_spiel.blend'))
print('FBX', fbx, os.path.getsize(fbx)//1024, 'KB')
