"""Build the original lesson artifacts using Blender in background mode."""
from math import cos, sin, tau, pi
from pathlib import Path
import bpy
import bmesh

OUT = Path(__file__).resolve().parents[2] / "assets/source/lesson_artifacts"
OUT.mkdir(parents=True, exist_ok=True)

def mat(name, rgb, metal=0, rough=.42, glow=0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = (*rgb, 1)
    p.inputs['Metallic'].default_value = metal
    p.inputs['Roughness'].default_value = rough
    p.inputs['Emission Color'].default_value = (*rgb, 1)
    p.inputs['Emission Strength'].default_value = glow
    return m

def finish(name, material, bevel=0):
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(material)
    if bevel:
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        mod = obj.modifiers.new('Rounded edges', 'BEVEL')
        mod.width, mod.segments = bevel, 3
        obj.modifiers.new('Weighted normals', 'WEIGHTED_NORMAL')
    return obj

def box(name, at, size, material, bevel=.025):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at)
    bpy.context.object.scale = size
    return finish(name, material, bevel)

def disk(name, at, radius, depth, material, vertices=24, front=False):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=at,
                                        rotation=(pi/2, 0, 0) if front else (0, 0, 0))
    return finish(name, material, .017)

def rock(name, at, size, material, subdivision=1):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdivision, radius=1, location=at)
    bpy.context.object.scale = size
    return finish(name, material)

def line(name, points, radius, material):
    curve = bpy.data.curves.new(name, 'CURVE')
    curve.dimensions, curve.bevel_depth, curve.bevel_resolution = '3D', radius, 2
    spline = curve.splines.new('POLY')
    spline.points.add(len(points)-1)
    for vertex, point in zip(spline.points, points):
        vertex.co = (*point, 1)
    obj = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(obj)
    curve.materials.append(material)

def ring(name, at, radius, thickness, material, front=False):
    bpy.ops.mesh.primitive_torus_add(major_segments=24, minor_segments=8, location=at,
                                    major_radius=radius, minor_radius=thickness,
                                    rotation=(pi/2, 0, 0) if front else (0,0,0))
    return finish(name, material)

def solid(name, points, thickness, material):
    n = len(points)
    verts = [(x, y + depth, z) for depth in (-thickness/2, thickness/2) for x,y,z in points]
    faces = [tuple(reversed(range(n))), tuple(range(n, 2*n))]
    faces += [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bevel = obj.modifiers.new('Cut edges', 'BEVEL')
    bevel.width, bevel.segments = .022, 3
    obj.data.materials.append(material)
    return obj

def save(name):
    bpy.ops.object.select_all(action='DESELECT')
    curves = [obj for obj in bpy.context.scene.objects if obj.type == 'CURVE']
    if curves:
        for obj in curves:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = curves[0]
        bpy.ops.object.convert(target='MESH')
    bpy.ops.export_scene.gltf(filepath=str(OUT / (name + '.glb')), export_format='GLB', export_apply=True)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
gold = mat('Brushed gold', (.61,.32,.073), .76)
slate = mat('Midnight slate', (.072,.053,.13), .13)
violet = mat('Runic amethyst', (.51,.12,.92), .22, .25, 1.65)
cyan = mat('Arcane ink', (.10,.49,.93), .18, .26, 1.30)
paper = mat('Vellum', (.91,.68,.39), 0, .66)
copper = mat('Patinated copper', (.61,.23,.087), .65)
ember = mat('Furnace amber', (1,.23,.025), .25, .26, 1.8)
wood = mat('Dark carved walnut', (.22,.085,.025), 0, .56)
leaf = mat('Jade leaves', (.038,.42,.18), .19, .40, .25)
starlight = mat('Starlight', (.25,.60,1), .30, .30, 1.7)
lamp = mat('Firefly lantern amber', (1,.66,.08), .08, .27, 1.6)

rock('Irregular rune stone', (0,0,0), (.56,.24,.68), slate, 2)
for z in (-.35,0,.33):
    line('Engraved lit rune', [(-.22,-.225,z-.10),(0,-.249,z+.12),(.22,-.225,z-.10),(0,-.25,z-.15),(-.22,-.225,z-.10)], .022, violet)
for x,z in [(-.25,.25),(.25,-.25)]:
    rock('Amethyst shard', (x,-.19,z), (.09,.055,.16), violet)
save('portal')

for side in (-1,1):
    cover = box('Leather cover with rounded edge', (side*.30,0,-.075), (.64,.78,.095), slate)
    cover.rotation_euler.y = side*-.20
    for level in range(5):
        page = box('Layered vellum leaf', (side*.30,0,-.015+level*.019), (.57-level*.013,.72,.027), paper, .014)
        page.rotation_euler.y = side*-.21
    for row in range(5):
        y = -.27+row*.12
        line('Written spell', [(side*.11,y,.09),(side*.24,y,.126),(side*(.35+.03*(row%2)),y,.15)], .012, cyan)
line('Gold spine', [(0,-.42,-.06),(0,.42,-.06)], .053, gold)
save('library')

heart = [(0,-.05,-.62),(-.49,-.05,-.15),(-.54,-.05,.14),(-.40,-.05,.40),(-.17,-.05,.42),(0,-.05,.25),(.17,-.05,.42),(.40,-.05,.40),(.54,-.05,.14),(.49,-.05,-.15)]
solid('Forged heart casing', heart, .30, copper)
for x,z,r in [(-.21,.13,.15),(.20,.13,.17),(0,-.20,.12)]:
    disk('Machined gear plate',(x,-.23,z),r,.075,gold,16,True)
    for i in range(10):
        a = i*tau/10
        tooth=box('Gear tooth',(x+cos(a)*r,-.234,z+sin(a)*r),(.075,.079,.065),copper,.012)
        tooth.rotation_euler.y=-a
    disk('Glowing hub',(x,-.278,z),r*.44,.027,ember,16,True)
save('robot')

ring('Carved key bow',(0,0,.35),.24,.058,wood,True)
ring('Jade inlay',(0,-.043,.35),.19,.018,leaf,True)
box('Wooden shaft',(0,0,-.11),(.14,.15,.65),wood)
for x,z in [(.15,-.29),(.12,-.43)]:
    box('Carved key wards',(x,0,z),(.23,.14,.12),wood)
for i in range(6):
    side = (-1)**i
    b = rock('Leaf', (side*.12,-.066,-.28+i*.115), (.15,.043,.071), leaf, 2)
    b.rotation_euler.y = side*.64
save('forest')

star = [((.59 if i%2==0 else .27)*sin(i*pi/5),0,(.59 if i%2==0 else .27)*cos(i*pi/5)) for i in range(10)]
solid('Faceted star crystal', star, .24, starlight)
ring('Astral brass frame',(0,0,0),.66,.018,gold,True)
for i in range(5):
    a=i*tau/5
    rock('Silver star accent',(.66*sin(a),0,.66*cos(a)),(.062,.04,.062), gold)
save('loops')

for z in (-.40,.33):
    disk('Brass lantern casing',(0,0,z),.34,.10,gold,8)
    ring('Lantern trim',(0,0,z+.065),.29,.032,copper)
for i in range(8):
    a=i*tau/8
    line('Cage rib',[(.31*cos(a),.31*sin(a),-.40),(.33*cos(a),.33*sin(a),0),(.31*cos(a),.31*sin(a),.33)],.026,gold)
for i in range(13):
    a=i*2.39
    rock('Captured firefly',(.19*cos(a),.19*sin(a),-.29+(i%7)*.09),(.045,.045,.045),lamp)
ring('Suspension handle',(0,0,.48),.17,.029,gold,True)
save('while')

for z,r,d,m in [(.11,1.43,.22,slate),(.48,1.12,.54,slate),(.75,1.18,.12,gold),(.85,1.27,.12,slate)]:
    disk('Octagonal crystal pedestal',(0,0,z),r,d,m,8)
for i in range(8):
    a=i*tau/8
    rock('Pedestal inset',(1.03*cos(a),1.03*sin(a),.63),(.15,.15,.24),violet)
ring('Pedestal rune circle',(0,0,.92),.99,.034,violet)
save('arrays')

