"""Original Academy grimoire and courtyard furnishings. Blender 5, Z up."""
from pathlib import Path
import bpy
import math
out = Path(__file__).resolve().parents[2] / "godot/assets/models/lesson_artifacts"
bpy.ops.wm.read_factory_settings(use_empty=True)

def mat(name, color, metal=0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    shader = m.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Roughness"].default_value = .38 if metal else .65
    m.use_backface_culling = True
    return m

gold = mat("Brass", (.96,.51,.08), .45)
purple = mat("Embossed leather", (.14,.026,.32))
paper = mat("Parchment", (1,.83,.51))
ink = mat("Ink", (.12,.05,.22))
gem = mat("Moonstone", (.03,.84,.83), .25)
stone = mat("Marble", (.83,.72,.56))

def piece(name, loc, size, material, sides=0, bevel=.015, parent=None):
    if sides:
        bpy.ops.mesh.primitive_cylinder_add(vertices=sides, radius=.5, depth=1)
    else:
        bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.object
    o.name = name
    o.parent = parent
    o.location = loc
    o.dimensions = size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.data.materials.append(material)
    if bevel:
        b = o.modifiers.new("Round edges","BEVEL")
        b.width = bevel
        b.segments = 2
        bpy.ops.object.modifier_apply(modifier=b.name)
    return o

def save(name):
    bpy.ops.export_scene.gltf(filepath=str(out/(name+".glb")),export_format="GLB",export_animations=False)

bpy.ops.object.empty_add(location=(-.36,0,.075))
lid=bpy.context.object
lid.name="HingedCover"
piece("Back",(0,0,-.078),(.80,1.05,.055),purple)
piece("Leaves",(0,0,0),(.73,.97,.116),paper)
piece("Spine",(-.38,0,0),(.15,.16,1.04),purple,16).rotation_euler.x=math.pi/2
for y in [-.42,-.33,0,.33,.42]:
    piece("Binding",(-.38,y,0),(.17,.18,.037),gold,16).rotation_euler.x=math.pi/2
piece("Cover",(.36,0,0),(.79,1.05,.045),purple,parent=lid)
for side in [-1,1]:
    piece("Frame",(.36+side*.33,0,.029),(.022,.94,.018),gold,parent=lid)
    piece("Frame",(.36,side*.46,.029),(.67,.022,.018),gold,parent=lid)
    for x in [.07,.65]:
        piece("Corner",(x,side*.42,.038),(.15,.15,.022),gold,4,parent=lid)
for r,z,m in [(.57,.043,gold),(.46,.057,ink),(.32,.08,gem)]:
    piece("Seal",(.36,0,z),(r,r,.05),m,8,parent=lid)
for i in range(10):
    piece("Script",(.005,-.36+i*.077,.06),(.50+.09*math.sin(i*3),.015,.003),ink,bevel=0)
save("functions")
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete()
for z,w,h,m in [(.08,2.4,.28,stone),(.26,2.1,.1,gold),(.55,1.87,.55,purple),(.83,2.12,.08,gold),(.95,2.42,.16,stone)]:
    piece("Table",(0,0,z),(w,w*.62,h),m,8)
for side in (-1,1):
    for y in [-1.25,1.65]:
        x=side*2.7
        for z,w,h,m in [(.1,.94,.45,stone),(.38,.74,.15,gold),(1.85,.56,2.82,stone),(3.23,.66,.15,gold),(3.43,.93,.27,stone),(3.64,.8,.16,purple)]:
            piece("Pillar",(x,y,z),(w,w,h),m,12)
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,location=(x,y,4.02))
        o=bpy.context.object
        o.scale=(.25,.25,.48)
        o.data.materials.append(gem)
    for i in range(3):
        x,y,h=side*(.78+.07*i),-.22+i*.18,.22+i*.08
        piece("Wax",(x,y,1.03+h*.5),(.1,.1,h),paper,10)
        piece("Fire",(x,y,1.1+h),(.07,.07,.14),gold,6)
    for i in range(4):
        for dz,h,m in [(0,.14,purple if i%2 else ink),(.07,.10,paper)]:
            o=piece("Folio",(side*1.52,.42,.08+i*.15+dz),(.65,.47,h),m)
            o.rotation_euler.z=side*math.sin(i)*.27
piece("Architrave",(0,1.65,3.54),(5.5,.51,.44),purple)
for z in [3.33,3.76]:
    piece("Crown",(0,1.65,z),(5.85,.57,.07),gold)
# Merge by finish to keep the hall inexpensive.
for material in [purple,ink,paper,stone,gold,gem]:
    bpy.ops.object.select_all(action="DESELECT")
    group=[o for o in bpy.context.scene.objects if o.active_material==material]
    for o in group: o.select_set(True)
    bpy.context.view_layer.objects.active=group[0]
    bpy.ops.object.join()
save("spell_hall")
