# Beispielszene: verlassener Krankenhausflur mit CC0-Texturen (ambientCG) und dem Zombie
import bpy, math, random, os
HIER = os.path.dirname(os.path.abspath(__file__)) if '__file__' in globals() else os.path.join(os.getcwd(), 'blender')
from mathutils import Vector, Euler
random.seed(7)
TEX = os.path.join(HIER, '..', 'assets', 'texturen')
OUT = os.path.join(HIER, 'szenen')
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
L = 18.0; W = 2.8; H = 2.9   # Länge, Breite, Höhe in Metern

def pbr(name, folder, scale=1.0, tint=None, wet=False, metal=False):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; N = nt.nodes; Lk = nt.links.new
    b = N['Principled BSDF']
    tc = N.new('ShaderNodeTexCoord'); mp = N.new('ShaderNodeMapping')
    mp.inputs['Scale'].default_value = (scale, scale, scale)
    Lk(tc.outputs['Object'], mp.inputs['Vector'])
    def img(kind, color=False):
        p = f'{TEX}/{folder}/{folder}_1K-JPG_{kind}.jpg'
        if not os.path.exists(p): return None
        t = N.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(p)
        t.projection = 'BOX'; t.projection_blend = .25
        if not color: t.image.colorspace_settings.name = 'Non-Color'
        Lk(mp.outputs['Vector'], t.inputs['Vector']); return t
    c = img('Color', True); r = img('Roughness'); n = img('NormalGL'); me = img('Metalness')
    col = c.outputs['Color']
    if tint:
        mx = N.new('ShaderNodeMix'); mx.data_type = 'RGBA'; mx.blend_type = 'MULTIPLY'
        mx.inputs['Factor'].default_value = 1; Lk(col, mx.inputs[6]); mx.inputs[7].default_value = tint; col = mx.outputs[2]
    rough = r.outputs['Color']
    if wet:
        # Pfützen: Rauschmaske macht Stellen dunkel und spiegelnd
        nz = N.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value = .45; nz.inputs['Detail'].default_value = 6
        Lk(tc.outputs['Object'], nz.inputs['Vector'])
        rp = N.new('ShaderNodeValToRGB'); Lk(nz.outputs['Fac'], rp.inputs[0])
        rp.color_ramp.elements[0].position = .5; rp.color_ramp.elements[1].position = .56
        mr = N.new('ShaderNodeMix'); mr.data_type = 'FLOAT'; Lk(rp.outputs['Color'], mr.inputs['Factor'])
        Lk(rough, mr.inputs[2]); mr.inputs[3].default_value = .03; rough = mr.outputs[0]
        md = N.new('ShaderNodeMix'); md.data_type = 'RGBA'; md.blend_type = 'MULTIPLY'
        Lk(rp.outputs['Color'], md.inputs['Factor']); Lk(col, md.inputs[6]); md.inputs[7].default_value = (.35, .37, .4, 1); col = md.outputs[2]
    Lk(col, b.inputs['Base Color']); Lk(rough, b.inputs['Roughness'])
    nm = N.new('ShaderNodeNormalMap'); Lk(n.outputs['Color'], nm.inputs['Color']); Lk(nm.outputs[0], b.inputs['Normal'])
    if me: Lk(me.outputs['Color'], b.inputs['Metallic'])
    return m

def box(name, loc, size, mat, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=rot)
    o = bpy.context.object; o.name = name; o.scale = (size[0]/2, size[1]/2, size[2]/2)
    bpy.ops.object.transform_apply(scale=True)
    if mat: o.data.materials.append(mat)
    return o
def cyl(name, loc, r, depth, mat, rot=(0, 0, 0), v=24):
    bpy.ops.mesh.primitive_cylinder_add(vertices=v, radius=r, depth=depth, location=loc, rotation=rot)
    o = bpy.context.object; o.name = name
    if mat: o.data.materials.append(mat)
    bpy.ops.object.shade_smooth(); return o
def emit(name, col, strength):
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = col; b.inputs['Emission Color'].default_value = col
    b.inputs['Emission Strength'].default_value = strength; return m

floor = pbr('Boden', 'Tiles054', 1.1, (.85, .88, .86, 1), wet=True)
tiles = pbr('Wandfliesen', 'Tiles133B', 1.3, (.8, .86, .84, 1))
plaster = pbr('Putz', 'PaintedPlaster012', .55, (.62, .7, .66, 1))
ceil = pbr('Decke', 'Concrete046', .4, (.5, .5, .5, 1))
rust = pbr('Rost', 'Metal021', 1.2, metal=True)
cloth = pbr('Stoff', 'Fabric030', 3.0, (.7, .75, .72, 1))
dark = bpy.data.materials.new('Schwarz'); dark.use_nodes = True
dark.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.01, .01, .012, 1)

# Rohbau
box('Boden', (0, L/2, -.05), (W, L, .1), floor)
box('Decke', (0, L/2, H+.05), (W, L, .1), ceil)
for s in (-1, 1):
    x = s*(W/2+.05)
    box('Fliesen', (x, L/2, .65), (.1, L, 1.3), tiles)
    box('Putz', (x, L/2, 1.3+(H-1.3)/2), (.1, L, H-1.3), plaster)
    box('Fliesenkante', (x-s*.06, L/2, 1.31), (.03, L, .04), rust)
    # Handlauf
    cyl('Handlauf', (x-s*.11, L/2, .92), .025, L, rust, rot=(math.pi/2, 0, 0))
# Türöffnungen (dunkle Nachbarräume), eine Tür steht halb offen
for y, s in ((4.2, -1), (9.5, 1), (13.0, -1)):
    x = s*(W/2+.02)
    box('Türloch', (x, y, 1.05), (.14, 1.15, 2.1), dark)
    box('Zarge', (x-s*.05, y, 2.14), (.06, 1.3, .1), rust)
    for d in (-1, 1): box('Zarge', (x-s*.05, y+d*.62, 1.05), (.06, .08, 2.1), rust)
door = box('Tür', (W/2-.45, 9.5-.25, 1.05), (.05, 1.1, 2.05), plaster, rot=(0, 0, math.radians(-55)))
# Endwand mit Fenster, draußen Mondlicht
box('Endwand', (0, L+.05, H/2), (W, .1, H), plaster)
win = box('Fenster', (0, L, 1.75), (1.5, .02, 1.2), emit('Mond', (.35, .5, .8, 1), 2.5))
for i in (-1, 0, 1): box('Gitter', (i*.5, L-.03, 1.75), (.04, .04, 1.25), rust)
bpy.ops.object.light_add(type='AREA', location=(0, L+.4, 1.8), rotation=(math.radians(90), 0, 0))
moon = bpy.context.object; moon.data.energy = 280; moon.data.color = (.55, .7, 1); moon.data.size = 1.4
moon.rotation_euler = (math.radians(-78), 0, 0)
# Rohre unter der Decke
for k, (x, z, r) in enumerate(((-1.05, H-.18, .07), (-.82, H-.14, .045), (1.1, H-.2, .05))):
    cyl('Rohr', (x, L/2, z), r, L, rust, rot=(math.pi/2, 0, 0))
# Neonröhren: eine an, eine kaputt, eine flackert schwach
tube = emit('Röhre', (.85, .95, 1, 1), 18); weak = emit('Schwach', (.85, .95, 1, 1), 2.5); off = emit('Aus', (.2, .22, .22, 1), 0)
for y, m, energy in ((2.5, tube, 55), (6.6, weak, 22), (11.5, off, 0), (16.0, tube, 40)):
    box('Leuchte', (0, y, H-.04), (.35, 1.3, .07), rust)
    for dx in (-.08, .08): cyl('Neon', (dx, y, H-.09), .016, 1.2, m, rot=(math.pi/2, 0, 0), v=12)
    if energy:
        bpy.ops.object.light_add(type='AREA', location=(0, y, H-.12)); l = bpy.context.object
        l.data.shape = 'RECTANGLE'; l.data.size = .3; l.data.size_y = 1.2; l.data.energy = energy; l.data.color = (.8, .92, 1)
# Heruntergefallene Deckenplatte und Loch
box('Deckenloch', (.5, 7.2, H-.005), (.6, .6, .02), dark)
box('Platte', (.35, 7.0, .03), (.6, .6, .02), ceil, rot=(.04, .1, .6))
box('Platte', (.75, 7.6, 1.9), (.58, .6, .02), ceil, rot=(math.radians(62), .2, .1))
# Kabel hängen herab
for dx in (.3, .55):
    bpy.ops.curve.primitive_bezier_curve_add(location=(0, 0, 0)); c = bpy.context.object
    sp = c.data.splines[0]; sp.bezier_points[0].co = (dx, 7.2, H); sp.bezier_points[1].co = (dx+.1, 7.35, H-.9-dx)
    for bp in sp.bezier_points: bp.handle_left_type = bp.handle_right_type = 'AUTO'
    c.data.bevel_depth = .008; c.data.materials.append(dark)
# Rote Notbeleuchtung über der hinteren Tür
box('Notlicht', (-W/2+.12, 13.0, 2.35), (.06, .3, .1), emit('Rot', (1, .05, .02, 1), 25))
bpy.ops.object.light_add(type='POINT', location=(-W/2+.3, 13.0, 2.3)); rl = bpy.context.object
rl.data.energy = 25; rl.data.color = (1, .12, .06); rl.data.shadow_soft_size = .05
# Krankenbett (Rolltrage) schräg an der Wand, verschmutzte Matratze
gx, gy = .75, 5.4
box('Trage', (gx, gy, .62), (.7, 1.95, .06), rust, rot=(0, 0, .25))
box('Matratze', (gx, gy, .72), (.66, 1.9, .14), cloth, rot=(0, .06, .25))
for dx in (-.3, .3):
    for dy in (-.85, .85):
        p = Vector((dx, dy, 0)); p.rotate(Euler((0, 0, .25)))
        cyl('Bein', (gx+p.x, gy+p.y, .3), .015, .6, rust)
        cyl('Rolle', (gx+p.x, gy+p.y, .05), .045, .03, dark, rot=(0, math.pi/2, 0))
# Papier und Schmutz am Boden
paper = bpy.data.materials.new('Papier'); paper.use_nodes = True
paper.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.55, .55, .5, 1)
for i in range(40):
    box('Papier', (random.uniform(-1.2, 1.2), random.uniform(.5, L-1), .003), (.21, .29, .002), paper, rot=(0, 0, random.uniform(0, 6.3)))
# Nebel im Flur
bpy.ops.mesh.primitive_cube_add(location=(0, L/2, H/2)); fog = bpy.context.object
fog.scale = (W/2-.01, L/2, H/2-.01); fm = bpy.data.materials.new('Nebel'); fm.use_nodes = True
fn = fm.node_tree.nodes; fn.remove(fn['Principled BSDF'])
vs = fn.new('ShaderNodeVolumePrincipled'); vs.inputs['Density'].default_value = .022; vs.inputs['Color'].default_value = (.7, .75, .8, 1)
fm.node_tree.links.new(vs.outputs[0], fn['Material Output'].inputs['Volume']); fog.data.materials.append(fm)

# Zombie aus zombie.blend anhängen
with bpy.data.libraries.load(OUT+'/zombie.blend') as (src, dst):
    dst.objects = [n for n in src.objects]
for o in dst.objects:
    if o is not None: sc.collection.objects.link(o)
rig = bpy.data.objects['Rig']
rig.location = (-.3, 5.9, .83); rig.rotation_euler = (0, 0, math.radians(14))

# Kamera aus Spielersicht, leicht gekippt
cam = bpy.data.objects.new('Kamera', bpy.data.cameras.new('Kamera')); sc.collection.objects.link(cam); sc.camera = cam
cam.location = (.35, -.6, 1.62); cam.data.lens = 22
d = Vector((-.15, 9, 1.35))-cam.location; cam.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler(); cam.rotation_euler.y += math.radians(-2)
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = int(os.environ.get('SAMPLES', '64'))
sc.cycles.use_denoising = True; sc.cycles.volume_step_rate = 4; sc.cycles.max_bounces = 6
sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'
sc.view_settings.exposure = float(os.environ.get('EXPO', '-0.1'))
w = bpy.data.worlds.new('W'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (0, 0, 0, 1)
bpy.ops.wm.save_as_mainfile(filepath=OUT+'/flur.blend')
def shot(name, loc, at, lens, res):
    cam.location = loc; cam.data.lens = lens
    d = Vector(at)-cam.location; cam.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.filepath = OUT+'/'+name+'.png'; bpy.ops.render.render(write_still=True)
which = os.environ.get('SHOTS', 'weit,nah').split(',')
if 'weit' in which: shot('flur', (.35, -.6, 1.62), (-.15, 9, 1.35), 22, (1600, 900))
if 'nah' in which:
    bpy.context.view_layer.update()
    k = rig.matrix_world @ rig.pose.bones['head'].head
    shot('flur_nah', (k.x+.55, k.y-1.9, k.z-.05), (k.x, k.y, k.z-.25), 30, (900, 1200))
